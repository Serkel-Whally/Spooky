-- Spooky safety layer. Run after 002_spooky_social.sql.
CREATE TABLE IF NOT EXISTS public.spooky_blocks (
 blocker_id uuid NOT NULL REFERENCES public.spooky_profiles(user_id) ON DELETE CASCADE,
 blocked_id uuid NOT NULL REFERENCES public.spooky_profiles(user_id) ON DELETE CASCADE,
 created_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(blocker_id,blocked_id), CHECK(blocker_id<>blocked_id)
);
CREATE INDEX IF NOT EXISTS spooky_blocks_blocked_idx ON public.spooky_blocks(blocked_id,blocker_id);
CREATE TABLE IF NOT EXISTS public.spooky_reports (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 reporter_id uuid NOT NULL REFERENCES public.spooky_profiles(user_id) ON DELETE CASCADE,
 target_type text NOT NULL CHECK(target_type IN ('post','comment','user')),
 target_id uuid NOT NULL,
 reason text NOT NULL CHECK(reason IN ('harassment','hate','violence','sexual_content','spam','self_harm','other')),
 details varchar(500) NOT NULL DEFAULT '',
 status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','reviewing','resolved','dismissed')),
 reviewed_by uuid REFERENCES public.spooky_profiles(user_id) ON DELETE SET NULL,
 reviewed_at timestamptz, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS spooky_reports_one_open_per_target ON public.spooky_reports(reporter_id,target_type,target_id) WHERE status IN ('open','reviewing');
CREATE INDEX IF NOT EXISTS spooky_reports_queue_idx ON public.spooky_reports(status,created_at DESC);
CREATE OR REPLACE FUNCTION public.spooky_set_block(p_user_id uuid,p_active boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF p_user_id=auth.uid() OR NOT EXISTS(SELECT 1 FROM public.spooky_profiles WHERE user_id=p_user_id) THEN RAISE EXCEPTION 'User not found'; END IF;
 IF p_active THEN
  INSERT INTO public.spooky_blocks(blocker_id,blocked_id) VALUES(auth.uid(),p_user_id) ON CONFLICT DO NOTHING;
  DELETE FROM public.spooky_follows WHERE (follower_id=auth.uid() AND following_id=p_user_id) OR (follower_id=p_user_id AND following_id=auth.uid());
 ELSE DELETE FROM public.spooky_blocks WHERE blocker_id=auth.uid() AND blocked_id=p_user_id; END IF;
 RETURN jsonb_build_object('blocked',COALESCE(p_active,false));
END $$;
CREATE OR REPLACE FUNCTION public.spooky_list_blocks() RETURNS jsonb LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog AS $$
 SELECT COALESCE(jsonb_agg(jsonb_build_object('user_id',p.user_id,'username',p.username,'display_name',p.display_name,'created_at',b.created_at) ORDER BY b.created_at DESC),'[]'::jsonb)
 FROM public.spooky_blocks b JOIN public.spooky_profiles p ON p.user_id=b.blocked_id WHERE b.blocker_id=auth.uid()
$$;
CREATE OR REPLACE FUNCTION public.spooky_create_report(p_target_type text,p_target_id uuid,p_reason text,p_details text DEFAULT '') RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_id uuid;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF p_target_type NOT IN ('post','comment','user') OR p_reason NOT IN ('harassment','hate','violence','sexual_content','spam','self_harm','other') THEN RAISE EXCEPTION 'Choose a valid report category'; END IF;
 IF char_length(COALESCE(p_details,''))>500 THEN RAISE EXCEPTION 'Details must be 500 characters or fewer'; END IF;
 IF p_target_type='post' AND NOT EXISTS(SELECT 1 FROM public.spooky_posts WHERE id=p_target_id AND deleted_at IS NULL) THEN RAISE EXCEPTION 'Post not found'; END IF;
 IF p_target_type='comment' AND NOT EXISTS(SELECT 1 FROM public.spooky_comments WHERE id=p_target_id) THEN RAISE EXCEPTION 'Comment not found'; END IF;
 IF p_target_type='user' AND (p_target_id=auth.uid() OR NOT EXISTS(SELECT 1 FROM public.spooky_profiles WHERE user_id=p_target_id)) THEN RAISE EXCEPTION 'User not found'; END IF;
 INSERT INTO public.spooky_reports(reporter_id,target_type,target_id,reason,details) VALUES(auth.uid(),p_target_type,p_target_id,p_reason,trim(COALESCE(p_details,'')))
 ON CONFLICT(reporter_id,target_type,target_id) WHERE status IN ('open','reviewing') DO UPDATE SET reason=EXCLUDED.reason,details=EXCLUDED.details RETURNING id INTO v_id;
 RETURN jsonb_build_object('submitted',true,'report_id',v_id);
END $$;
CREATE OR REPLACE FUNCTION public.spooky_feed(p_feed text DEFAULT 'for-you',p_limit integer DEFAULT 40) RETURNS jsonb LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog AS $$
 SELECT COALESCE(jsonb_agg(to_jsonb(x) ORDER BY CASE WHEN p_feed='trending' THEN x.reaction_count END DESC NULLS LAST,x.created_at DESC),'[]'::jsonb)
 FROM (
  SELECT p.id,p.author_id,pr.username,pr.display_name,pr.avatar_key,p.body,p.topic,p.is_confession,p.created_at,
   (SELECT count(*)::int FROM public.spooky_comments c WHERE c.post_id=p.id) comment_count,
   (SELECT count(*)::int FROM public.spooky_reactions r WHERE r.post_id=p.id) reaction_count,
   EXISTS(SELECT 1 FROM public.spooky_reactions r WHERE r.post_id=p.id AND r.user_id=auth.uid()) is_reacted,
   EXISTS(SELECT 1 FROM public.spooky_follows f WHERE f.follower_id=auth.uid() AND f.following_id=p.author_id) is_following,
   (p.author_id=auth.uid()) is_mine
  FROM public.spooky_posts p JOIN public.spooky_profiles pr ON pr.user_id=p.author_id
  WHERE p.deleted_at IS NULL
   AND (p_feed<>'following' OR p.author_id=auth.uid() OR EXISTS(SELECT 1 FROM public.spooky_follows f WHERE f.follower_id=auth.uid() AND f.following_id=p.author_id))
   AND NOT EXISTS(SELECT 1 FROM public.spooky_blocks b WHERE (b.blocker_id=auth.uid() AND b.blocked_id=p.author_id) OR (b.blocker_id=p.author_id AND b.blocked_id=auth.uid()))
  ORDER BY CASE WHEN p_feed='trending' THEN (SELECT count(*) FROM public.spooky_reactions r WHERE r.post_id=p.id) END DESC NULLS LAST,p.created_at DESC
  LIMIT LEAST(GREATEST(COALESCE(p_limit,40),1),50)
 ) x
$$;
CREATE OR REPLACE FUNCTION public.spooky_set_follow(p_user_id uuid,p_active boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF p_user_id=auth.uid() OR NOT EXISTS(SELECT 1 FROM public.spooky_profiles WHERE user_id=p_user_id) THEN RAISE EXCEPTION 'User not found'; END IF;
 IF EXISTS(SELECT 1 FROM public.spooky_blocks WHERE (blocker_id=auth.uid() AND blocked_id=p_user_id) OR (blocker_id=p_user_id AND blocked_id=auth.uid())) THEN RAISE EXCEPTION 'This action is unavailable for this account'; END IF;
 IF p_active THEN INSERT INTO public.spooky_follows(follower_id,following_id) VALUES(auth.uid(),p_user_id) ON CONFLICT DO NOTHING;
 ELSE DELETE FROM public.spooky_follows WHERE follower_id=auth.uid() AND following_id=p_user_id; END IF;
 RETURN jsonb_build_object('following',COALESCE(p_active,false));
END $$;
CREATE OR REPLACE FUNCTION public.spooky_set_reaction(p_post_id uuid,p_active boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_count int; v_author uuid;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 SELECT author_id INTO v_author FROM public.spooky_posts WHERE id=p_post_id AND deleted_at IS NULL;
 IF v_author IS NULL THEN RAISE EXCEPTION 'Post not found'; END IF;
 IF EXISTS(SELECT 1 FROM public.spooky_blocks WHERE (blocker_id=auth.uid() AND blocked_id=v_author) OR (blocker_id=v_author AND blocked_id=auth.uid())) THEN RAISE EXCEPTION 'This action is unavailable for this account'; END IF;
 IF p_active THEN INSERT INTO public.spooky_reactions(post_id,user_id) VALUES(p_post_id,auth.uid()) ON CONFLICT DO NOTHING;
 ELSE DELETE FROM public.spooky_reactions WHERE post_id=p_post_id AND user_id=auth.uid(); END IF;
 SELECT count(*)::int INTO v_count FROM public.spooky_reactions WHERE post_id=p_post_id;
 RETURN jsonb_build_object('active',COALESCE(p_active,false),'reactionCount',v_count);
END $$;
CREATE OR REPLACE FUNCTION public.spooky_add_comment(p_post_id uuid,p_body text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_comment public.spooky_comments%ROWTYPE; v_result jsonb; v_author uuid;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF char_length(trim(COALESCE(p_body,''))) NOT BETWEEN 1 AND 500 THEN RAISE EXCEPTION 'Comments must contain 1–500 characters'; END IF;
 SELECT author_id INTO v_author FROM public.spooky_posts WHERE id=p_post_id AND deleted_at IS NULL;
 IF v_author IS NULL THEN RAISE EXCEPTION 'Post not found'; END IF;
 IF EXISTS(SELECT 1 FROM public.spooky_blocks WHERE (blocker_id=auth.uid() AND blocked_id=v_author) OR (blocker_id=v_author AND blocked_id=auth.uid())) THEN RAISE EXCEPTION 'This action is unavailable for this account'; END IF;
 INSERT INTO public.spooky_comments(post_id,author_id,body) VALUES(p_post_id,auth.uid(),trim(p_body)) RETURNING * INTO v_comment;
 SELECT jsonb_build_object('id',v_comment.id,'body',v_comment.body,'created_at',v_comment.created_at,'username',pr.username,'display_name',pr.display_name,'avatar_key',pr.avatar_key) INTO v_result FROM public.spooky_profiles pr WHERE pr.user_id=auth.uid();
 RETURN v_result;
END $$;
GRANT EXECUTE ON FUNCTION public.spooky_set_block(uuid,boolean),public.spooky_list_blocks(),public.spooky_create_report(text,uuid,text,text) TO authenticated;
REVOKE ALL ON FUNCTION public.spooky_set_block(uuid,boolean),public.spooky_list_blocks(),public.spooky_create_report(text,uuid,text,text) FROM PUBLIC,anonymous;
