-- Spooky administrator and moderation workflow. Apply after 003_spooky_safety.sql.
CREATE TABLE IF NOT EXISTS public.spooky_admins (
 user_id uuid PRIMARY KEY REFERENCES neon_auth."user"(id) ON DELETE CASCADE,
 role text NOT NULL DEFAULT 'moderator' CHECK(role IN ('moderator','admin','owner')),
 created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.spooky_moderation_audit (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 moderator_id uuid NOT NULL REFERENCES neon_auth."user"(id) ON DELETE RESTRICT,
 action text NOT NULL,
 target_type text NOT NULL CHECK(target_type IN ('post','comment','report')),
 target_id uuid NOT NULL,
 note varchar(500) NOT NULL DEFAULT '',
 created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.spooky_posts ADD COLUMN IF NOT EXISTS moderation_status text NOT NULL DEFAULT 'visible' CHECK(moderation_status IN ('visible','removed'));
ALTER TABLE public.spooky_comments ADD COLUMN IF NOT EXISTS moderation_status text NOT NULL DEFAULT 'visible' CHECK(moderation_status IN ('visible','removed'));
CREATE INDEX IF NOT EXISTS spooky_reports_created_idx ON public.spooky_reports(created_at DESC);
CREATE INDEX IF NOT EXISTS spooky_posts_moderation_idx ON public.spooky_posts(moderation_status,created_at DESC);
CREATE OR REPLACE FUNCTION public.spooky_is_admin() RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog AS $$
 SELECT EXISTS(SELECT 1 FROM public.spooky_admins WHERE user_id=auth.uid())
$$;
CREATE OR REPLACE FUNCTION public.spooky_admin_overview() RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
BEGIN
 IF NOT public.spooky_is_admin() THEN RAISE EXCEPTION 'Forbidden'; END IF;
 RETURN jsonb_build_object(
  'users',(SELECT count(*) FROM neon_auth."user"),
  'posts',(SELECT count(*) FROM public.spooky_posts WHERE moderation_status='visible' AND deleted_at IS NULL),
  'comments',(SELECT count(*) FROM public.spooky_comments WHERE moderation_status='visible'),
  'open_reports',(SELECT count(*) FROM public.spooky_reports WHERE status IN ('open','reviewing')),
  'blocked_relationships',(SELECT count(*) FROM public.spooky_blocks)
 );
END $$;
CREATE OR REPLACE FUNCTION public.spooky_admin_list_reports(p_status text DEFAULT 'open',p_limit integer DEFAULT 50) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_result jsonb;
BEGIN
 IF NOT public.spooky_is_admin() THEN RAISE EXCEPTION 'Forbidden'; END IF;
 SELECT COALESCE(jsonb_agg(to_jsonb(x) ORDER BY x.created_at DESC),'[]'::jsonb) INTO v_result
 FROM (
  SELECT r.id,r.reporter_id,r.target_type,r.target_id,r.reason,r.details,r.status,r.created_at,
   reporter.username reporter_username,
   CASE WHEN r.target_type='post' THEN (SELECT left(p.body,500) FROM public.spooky_posts p WHERE p.id=r.target_id)
        WHEN r.target_type='comment' THEN (SELECT left(c.body,500) FROM public.spooky_comments c WHERE c.id=r.target_id)
        WHEN r.target_type='user' THEN (SELECT pr.username FROM public.spooky_profiles pr WHERE pr.user_id=r.target_id) END target_preview,
   CASE WHEN r.target_type='post' THEN (SELECT p.author_id FROM public.spooky_posts p WHERE p.id=r.target_id)
        WHEN r.target_type='comment' THEN (SELECT c.author_id FROM public.spooky_comments c WHERE c.id=r.target_id)
        ELSE r.target_id END target_author_id
  FROM public.spooky_reports r LEFT JOIN public.spooky_profiles reporter ON reporter.user_id=r.reporter_id
  WHERE p_status='all' OR r.status=p_status
  ORDER BY r.created_at DESC LIMIT LEAST(GREATEST(COALESCE(p_limit,50),1),100)
 ) x;
 RETURN v_result;
END $$;
CREATE OR REPLACE FUNCTION public.spooky_admin_review_report(p_report_id uuid,p_status text,p_note text DEFAULT '') RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v public.spooky_reports%ROWTYPE;
BEGIN
 IF NOT public.spooky_is_admin() THEN RAISE EXCEPTION 'Forbidden'; END IF;
 IF p_status NOT IN ('reviewing','resolved','dismissed') THEN RAISE EXCEPTION 'Invalid report status'; END IF;
 IF char_length(COALESCE(p_note,''))>500 THEN RAISE EXCEPTION 'Note must be 500 characters or fewer'; END IF;
 UPDATE public.spooky_reports SET status=p_status,reviewed_by=auth.uid(),reviewed_at=now() WHERE id=p_report_id RETURNING * INTO v;
 IF NOT FOUND THEN RAISE EXCEPTION 'Report not found'; END IF;
 INSERT INTO public.spooky_moderation_audit(moderator_id,action,target_type,target_id,note) VALUES(auth.uid(),'report_'||p_status,'report',p_report_id,trim(COALESCE(p_note,'')));
 RETURN jsonb_build_object('id',v.id,'status',v.status);
END $$;
CREATE OR REPLACE FUNCTION public.spooky_admin_moderate_content(p_target_type text,p_target_id uuid,p_status text,p_note text DEFAULT '') RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_author uuid; v_post_id uuid;
BEGIN
 IF NOT public.spooky_is_admin() THEN RAISE EXCEPTION 'Forbidden'; END IF;
 IF p_target_type NOT IN ('post','comment') OR p_status NOT IN ('visible','removed') THEN RAISE EXCEPTION 'Invalid moderation action'; END IF;
 IF char_length(COALESCE(p_note,''))>500 THEN RAISE EXCEPTION 'Note must be 500 characters or fewer'; END IF;
 IF p_target_type='post' THEN
  UPDATE public.spooky_posts SET moderation_status=p_status,deleted_at=CASE WHEN p_status='removed' THEN COALESCE(deleted_at,now()) ELSE NULL END,updated_at=now() WHERE id=p_target_id RETURNING author_id INTO v_author;
 ELSE
  UPDATE public.spooky_comments SET moderation_status=p_status WHERE id=p_target_id RETURNING author_id,post_id INTO v_author,v_post_id;
 END IF;
 IF v_author IS NULL THEN RAISE EXCEPTION 'Content not found'; END IF;
 INSERT INTO public.spooky_moderation_audit(moderator_id,action,target_type,target_id,note) VALUES(auth.uid(),'content_'||p_status,p_target_type,p_target_id,trim(COALESCE(p_note,'')));
 RETURN jsonb_build_object('target_type',p_target_type,'target_id',p_target_id,'status',p_status);
END $$;
CREATE OR REPLACE FUNCTION public.spooky_feed(p_feed text DEFAULT 'for-you',p_limit integer DEFAULT 40) RETURNS jsonb LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog AS $$
 SELECT COALESCE(jsonb_agg(to_jsonb(x) ORDER BY CASE WHEN p_feed='trending' THEN x.reaction_count END DESC NULLS LAST,x.created_at DESC),'[]'::jsonb)
 FROM (
  SELECT p.id,p.author_id,pr.username,pr.display_name,pr.avatar_key,p.body,p.topic,p.is_confession,p.created_at,
   (SELECT count(*)::int FROM public.spooky_comments c WHERE c.post_id=p.id AND c.moderation_status='visible') comment_count,
   (SELECT count(*)::int FROM public.spooky_reactions r WHERE r.post_id=p.id) reaction_count,
   EXISTS(SELECT 1 FROM public.spooky_reactions r WHERE r.post_id=p.id AND r.user_id=auth.uid()) is_reacted,
   EXISTS(SELECT 1 FROM public.spooky_follows f WHERE f.follower_id=auth.uid() AND f.following_id=p.author_id) is_following,
   (p.author_id=auth.uid()) is_mine
  FROM public.spooky_posts p JOIN public.spooky_profiles pr ON pr.user_id=p.author_id
  WHERE p.deleted_at IS NULL AND p.moderation_status='visible'
   AND (p_feed<>'following' OR p.author_id=auth.uid() OR EXISTS(SELECT 1 FROM public.spooky_follows f WHERE f.follower_id=auth.uid() AND f.following_id=p.author_id))
   AND NOT EXISTS(SELECT 1 FROM public.spooky_blocks b WHERE (b.blocker_id=auth.uid() AND b.blocked_id=p.author_id) OR (b.blocker_id=p.author_id AND b.blocked_id=auth.uid()))
  ORDER BY CASE WHEN p_feed='trending' THEN (SELECT count(*) FROM public.spooky_reactions r WHERE r.post_id=p.id) END DESC NULLS LAST,p.created_at DESC
  LIMIT LEAST(GREATEST(COALESCE(p_limit,40),1),50)
 ) x
$$;
CREATE OR REPLACE FUNCTION public.spooky_list_comments(p_post_id uuid) RETURNS jsonb LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog AS $$
 SELECT COALESCE(jsonb_agg(jsonb_build_object('id',c.id,'body',c.body,'created_at',c.created_at,'author_id',c.author_id,'username',p.username,'display_name',p.display_name,'avatar_key',p.avatar_key) ORDER BY c.created_at),'[]'::jsonb)
 FROM public.spooky_comments c JOIN public.spooky_profiles p ON p.user_id=c.author_id
 WHERE c.post_id=p_post_id AND c.moderation_status='visible'
$$;
GRANT EXECUTE ON FUNCTION public.spooky_is_admin(),public.spooky_admin_overview(),public.spooky_admin_list_reports(text,integer),public.spooky_admin_review_report(uuid,text,text),public.spooky_admin_moderate_content(text,uuid,text,text) TO authenticated;
REVOKE ALL ON FUNCTION public.spooky_is_admin(),public.spooky_admin_overview(),public.spooky_admin_list_reports(text,integer),public.spooky_admin_review_report(uuid,text,text),public.spooky_admin_moderate_content(text,uuid,text,text) FROM PUBLIC,anonymous;
