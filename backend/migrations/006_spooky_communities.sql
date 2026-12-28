-- Spooky public communities: creation, membership, and community conversations.
CREATE TABLE IF NOT EXISTS public.spooky_communities (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 name varchar(60) NOT NULL,
 slug varchar(48) NOT NULL UNIQUE,
 description varchar(280) NOT NULL DEFAULT '',
 category varchar(40) NOT NULL DEFAULT 'General',
 created_by uuid NOT NULL REFERENCES public.spooky_profiles(user_id) ON DELETE CASCADE,
 created_at timestamptz NOT NULL DEFAULT now(),
 updated_at timestamptz NOT NULL DEFAULT now(),
 CONSTRAINT spooky_communities_name_check CHECK (char_length(trim(name)) BETWEEN 3 AND 60),
 CONSTRAINT spooky_communities_slug_check CHECK (slug ~ '^[a-z0-9][a-z0-9-]{2,47}$'),
 CONSTRAINT spooky_communities_description_check CHECK (char_length(description) <= 280),
 CONSTRAINT spooky_communities_category_check CHECK (char_length(trim(category)) BETWEEN 2 AND 40)
);
CREATE INDEX IF NOT EXISTS spooky_communities_created_idx ON public.spooky_communities(created_at DESC);
CREATE INDEX IF NOT EXISTS spooky_communities_category_idx ON public.spooky_communities(category,created_at DESC);

CREATE TABLE IF NOT EXISTS public.spooky_community_members (
 community_id uuid NOT NULL REFERENCES public.spooky_communities(id) ON DELETE CASCADE,
 user_id uuid NOT NULL REFERENCES public.spooky_profiles(user_id) ON DELETE CASCADE,
 role text NOT NULL DEFAULT 'member' CHECK(role IN ('owner','moderator','member')),
 joined_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(community_id,user_id)
);
CREATE INDEX IF NOT EXISTS spooky_community_members_user_idx ON public.spooky_community_members(user_id,joined_at DESC);

ALTER TABLE public.spooky_posts ADD COLUMN IF NOT EXISTS community_id uuid REFERENCES public.spooky_communities(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS spooky_posts_community_idx ON public.spooky_posts(community_id,created_at DESC) WHERE deleted_at IS NULL;

CREATE OR REPLACE FUNCTION public.spooky_communities_list(p_query text DEFAULT '',p_limit integer DEFAULT 30)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_query text := trim(COALESCE(p_query,'')); v_result jsonb;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 SELECT COALESCE(jsonb_agg(to_jsonb(x) ORDER BY x.member_count DESC,x.created_at DESC),'[]'::jsonb) INTO v_result
 FROM (
  SELECT c.id,c.name,c.slug,c.description,c.category,c.created_by,c.created_at,
   count(m.user_id)::int AS member_count,
   EXISTS(SELECT 1 FROM public.spooky_community_members mine WHERE mine.community_id=c.id AND mine.user_id=auth.uid()) AS is_member,
   (SELECT mine.role FROM public.spooky_community_members mine WHERE mine.community_id=c.id AND mine.user_id=auth.uid()) AS my_role
  FROM public.spooky_communities c
  LEFT JOIN public.spooky_community_members m ON m.community_id=c.id
  WHERE v_query='' OR c.name ILIKE '%'||v_query||'%' OR c.description ILIKE '%'||v_query||'%' OR c.category ILIKE '%'||v_query||'%'
  GROUP BY c.id
  ORDER BY count(m.user_id) DESC,c.created_at DESC
  LIMIT LEAST(GREATEST(COALESCE(p_limit,30),1),50)
 ) x;
 RETURN v_result;
END $$;

CREATE OR REPLACE FUNCTION public.spooky_community_create(p_name text,p_slug text,p_description text DEFAULT '',p_category text DEFAULT 'General')
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_id uuid; v_name text:=trim(COALESCE(p_name,'')); v_slug text:=lower(trim(COALESCE(p_slug,''))); v_category text:=trim(COALESCE(p_category,'General'));
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF char_length(v_name) NOT BETWEEN 3 AND 60 OR char_length(COALESCE(p_description,''))>280 OR char_length(v_category) NOT BETWEEN 2 AND 40 THEN RAISE EXCEPTION 'Check the community name, description, and category.'; END IF;
 IF v_slug !~ '^[a-z0-9][a-z0-9-]{2,47}$' THEN RAISE EXCEPTION 'Community link must use 3–48 lowercase letters, numbers, or hyphens.'; END IF;
 INSERT INTO public.spooky_communities(name,slug,description,category,created_by)
 VALUES(v_name,v_slug,trim(COALESCE(p_description,'')),v_category,auth.uid()) RETURNING id INTO v_id;
 INSERT INTO public.spooky_community_members(community_id,user_id,role) VALUES(v_id,auth.uid(),'owner');
 RETURN (SELECT jsonb_build_object('id',c.id,'name',c.name,'slug',c.slug,'description',c.description,'category',c.category,'created_by',c.created_by,'created_at',c.created_at,'member_count',1,'is_member',true,'my_role','owner') FROM public.spooky_communities c WHERE c.id=v_id);
END $$;

CREATE OR REPLACE FUNCTION public.spooky_community_join(p_community_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.spooky_communities WHERE id=p_community_id) THEN RAISE EXCEPTION 'Community not found'; END IF;
 INSERT INTO public.spooky_community_members(community_id,user_id,role) VALUES(p_community_id,auth.uid(),'member') ON CONFLICT(community_id,user_id) DO NOTHING;
 RETURN jsonb_build_object('joined',true);
END $$;

CREATE OR REPLACE FUNCTION public.spooky_community_leave(p_community_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_role text;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 SELECT role INTO v_role FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=auth.uid();
 IF v_role IS NULL THEN RAISE EXCEPTION 'You are not a member of this community'; END IF;
 IF v_role='owner' THEN RAISE EXCEPTION 'Community owners cannot leave until ownership is transferred.'; END IF;
 DELETE FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=auth.uid();
 RETURN jsonb_build_object('left',true);
END $$;

CREATE OR REPLACE FUNCTION public.spooky_community_feed(p_community_id uuid,p_limit integer DEFAULT 40)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.spooky_communities WHERE id=p_community_id) THEN RAISE EXCEPTION 'Community not found'; END IF;
 RETURN COALESCE((
  SELECT jsonb_agg(to_jsonb(x) ORDER BY x.created_at DESC) FROM (
   SELECT p.id,p.author_id,pr.username,pr.display_name,pr.avatar_key,p.body,p.topic,p.is_confession,p.created_at,
    (SELECT count(*)::int FROM public.spooky_comments c WHERE c.post_id=p.id) AS comment_count,
    (SELECT count(*)::int FROM public.spooky_reactions r WHERE r.post_id=p.id) AS reaction_count,
    EXISTS(SELECT 1 FROM public.spooky_reactions r WHERE r.post_id=p.id AND r.user_id=auth.uid()) AS is_reacted,
    EXISTS(SELECT 1 FROM public.spooky_follows f WHERE f.follower_id=auth.uid() AND f.following_id=p.author_id) AS is_following,
    (p.author_id=auth.uid()) AS is_mine
   FROM public.spooky_posts p JOIN public.spooky_profiles pr ON pr.user_id=p.author_id
   WHERE p.community_id=p_community_id AND p.deleted_at IS NULL
    AND EXISTS(SELECT 1 FROM public.spooky_community_members m WHERE m.community_id=p_community_id AND m.user_id=auth.uid())
    AND NOT EXISTS(SELECT 1 FROM public.spooky_blocks b WHERE (b.blocker_id=auth.uid() AND b.blocked_id=p.author_id) OR (b.blocker_id=p.author_id AND b.blocked_id=auth.uid()))
   ORDER BY p.created_at DESC LIMIT LEAST(GREATEST(COALESCE(p_limit,40),1),50)
  ) x
 ),'[]'::jsonb);
END $$;

CREATE OR REPLACE FUNCTION public.spooky_community_create_post(p_community_id uuid,p_body text,p_topic text DEFAULT 'General',p_is_confession boolean DEFAULT false)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_id uuid;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=auth.uid()) THEN RAISE EXCEPTION 'Join this community before posting.'; END IF;
 IF char_length(trim(COALESCE(p_body,''))) NOT BETWEEN 1 AND 1000 THEN RAISE EXCEPTION 'Posts must contain 1–1,000 characters'; END IF;
 IF char_length(trim(COALESCE(p_topic,''))) NOT BETWEEN 1 AND 40 THEN RAISE EXCEPTION 'Choose a valid topic'; END IF;
 INSERT INTO public.spooky_posts(author_id,body,topic,is_confession,community_id)
 VALUES(auth.uid(),trim(p_body),trim(p_topic),COALESCE(p_is_confession,false),p_community_id) RETURNING id INTO v_id;
 RETURN (SELECT to_jsonb(x) FROM (
  SELECT p.id,p.author_id,pr.username,pr.display_name,pr.avatar_key,p.body,p.topic,p.is_confession,p.created_at,
   0::int AS comment_count,0::int AS reaction_count,false AS is_reacted,false AS is_following,true AS is_mine
  FROM public.spooky_posts p JOIN public.spooky_profiles pr ON pr.user_id=p.author_id WHERE p.id=v_id
 ) x);
END $$;

REVOKE ALL ON FUNCTION public.spooky_communities_list(text,integer),public.spooky_community_create(text,text,text,text),public.spooky_community_join(uuid),public.spooky_community_leave(uuid),public.spooky_community_feed(uuid,integer),public.spooky_community_create_post(uuid,text,text,boolean) FROM PUBLIC,anonymous;
GRANT EXECUTE ON FUNCTION public.spooky_communities_list(text,integer),public.spooky_community_create(text,text,text,text),public.spooky_community_join(uuid),public.spooky_community_leave(uuid),public.spooky_community_feed(uuid,integer),public.spooky_community_create_post(uuid,text,text,boolean) TO authenticated;
