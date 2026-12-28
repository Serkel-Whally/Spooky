-- Spooky persistent social layer. Run after 001_spooky_profiles.sql.
CREATE TABLE IF NOT EXISTS public.spooky_posts (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 author_id uuid NOT NULL REFERENCES public.spooky_profiles(user_id) ON DELETE CASCADE,
 body varchar(1000) NOT NULL,
 topic varchar(40) NOT NULL DEFAULT 'General',
 is_confession boolean NOT NULL DEFAULT false,
 created_at timestamptz NOT NULL DEFAULT now(),
 updated_at timestamptz NOT NULL DEFAULT now(),
 deleted_at timestamptz,
 CONSTRAINT spooky_posts_body_nonempty CHECK (char_length(trim(body)) BETWEEN 1 AND 1000),
 CONSTRAINT spooky_posts_topic_nonempty CHECK (char_length(trim(topic)) BETWEEN 1 AND 40)
);
CREATE INDEX IF NOT EXISTS spooky_posts_feed_idx ON public.spooky_posts (created_at DESC) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS spooky_posts_author_idx ON public.spooky_posts (author_id, created_at DESC) WHERE deleted_at IS NULL;

CREATE TABLE IF NOT EXISTS public.spooky_comments (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 post_id uuid NOT NULL REFERENCES public.spooky_posts(id) ON DELETE CASCADE,
 author_id uuid NOT NULL REFERENCES public.spooky_profiles(user_id) ON DELETE CASCADE,
 body varchar(500) NOT NULL,
 created_at timestamptz NOT NULL DEFAULT now(),
 CONSTRAINT spooky_comments_body_nonempty CHECK (char_length(trim(body)) BETWEEN 1 AND 500)
);
CREATE INDEX IF NOT EXISTS spooky_comments_post_idx ON public.spooky_comments (post_id, created_at ASC);

CREATE TABLE IF NOT EXISTS public.spooky_reactions (
 post_id uuid NOT NULL REFERENCES public.spooky_posts(id) ON DELETE CASCADE,
 user_id uuid NOT NULL REFERENCES public.spooky_profiles(user_id) ON DELETE CASCADE,
 created_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY (post_id, user_id)
);
CREATE TABLE IF NOT EXISTS public.spooky_follows (
 follower_id uuid NOT NULL REFERENCES public.spooky_profiles(user_id) ON DELETE CASCADE,
 following_id uuid NOT NULL REFERENCES public.spooky_profiles(user_id) ON DELETE CASCADE,
 created_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY (follower_id, following_id),
 CONSTRAINT spooky_follows_no_self CHECK (follower_id <> following_id)
);
CREATE INDEX IF NOT EXISTS spooky_follows_following_idx ON public.spooky_follows (following_id, created_at DESC);

CREATE OR REPLACE FUNCTION public.spooky_get_profile() RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,auth AS $$
DECLARE v_profile jsonb; v_user neon_auth."user"%ROWTYPE; v_name text; v_username text;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 SELECT * INTO v_user FROM neon_auth."user" WHERE id=auth.uid();
 v_name:=COALESCE(v_user.name,'Spooky user');
 v_username:=CASE WHEN v_name ~ '^[a-zA-Z0-9_]{3,20}$' THEN v_name ELSE 'spooky_'||left(replace(auth.uid()::text,'-',''),10) END;
 INSERT INTO public.spooky_profiles(user_id,username,display_name) VALUES(auth.uid(),v_username,left(v_name,40)) ON CONFLICT(user_id) DO NOTHING;
 SELECT to_jsonb(p) INTO v_profile FROM public.spooky_profiles p WHERE p.user_id=auth.uid();
 RETURN v_profile;
END $$;

CREATE OR REPLACE FUNCTION public.spooky_update_profile(p_username text,p_display_name text,p_bio text,p_avatar_key text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,auth AS $$
DECLARE v_profile jsonb; BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF p_username !~ '^[a-zA-Z0-9_]{3,20}$' THEN RAISE EXCEPTION 'Username must be 3–20 characters using letters, numbers or underscores'; END IF;
 IF char_length(COALESCE(p_display_name,''))>40 OR char_length(COALESCE(p_bio,''))>160 OR COALESCE(p_avatar_key,'') !~ '^[a-zA-Z0-9_]{3,80}$' THEN RAISE EXCEPTION 'Some profile details are invalid'; END IF;
 UPDATE public.spooky_profiles SET username=p_username,display_name=COALESCE(p_display_name,''),bio=COALESCE(p_bio,''),avatar_key=p_avatar_key,updated_at=now() WHERE user_id=auth.uid();
 IF NOT FOUND THEN RAISE EXCEPTION 'Profile not found'; END IF;
 SELECT to_jsonb(p) INTO v_profile FROM public.spooky_profiles p WHERE p.user_id=auth.uid();
 RETURN v_profile;
END $$;

CREATE OR REPLACE FUNCTION public.spooky_feed(p_feed text DEFAULT 'for-you', p_limit integer DEFAULT 40) RETURNS jsonb LANGUAGE sql SECURITY DEFINER SET search_path=public,auth AS $$
 SELECT COALESCE(jsonb_agg(to_jsonb(x) ORDER BY CASE WHEN p_feed='trending' THEN x.reaction_count END DESC NULLS LAST, x.created_at DESC), '[]'::jsonb)
 FROM (
   SELECT p.id,p.author_id,pr.username,pr.display_name,pr.avatar_key,p.body,p.topic,p.is_confession,p.created_at,
     (SELECT count(*)::int FROM public.spooky_comments c WHERE c.post_id=p.id) AS comment_count,
     (SELECT count(*)::int FROM public.spooky_reactions r WHERE r.post_id=p.id) AS reaction_count,
     EXISTS(SELECT 1 FROM public.spooky_reactions r WHERE r.post_id=p.id AND r.user_id=auth.uid()) AS is_reacted,
     EXISTS(SELECT 1 FROM public.spooky_follows f WHERE f.follower_id=auth.uid() AND f.following_id=p.author_id) AS is_following,
     (p.author_id=auth.uid()) AS is_mine
   FROM public.spooky_posts p JOIN public.spooky_profiles pr ON pr.user_id=p.author_id
   WHERE p.deleted_at IS NULL AND (p_feed <> 'following' OR p.author_id=auth.uid() OR EXISTS(SELECT 1 FROM public.spooky_follows f WHERE f.follower_id=auth.uid() AND f.following_id=p.author_id))
   ORDER BY CASE WHEN p_feed='trending' THEN (SELECT count(*) FROM public.spooky_reactions r WHERE r.post_id=p.id) END DESC NULLS LAST, p.created_at DESC\n   LIMIT LEAST(GREATEST(COALESCE(p_limit,40),1),50)
 ) x
$$;

CREATE OR REPLACE FUNCTION public.spooky_create_post(p_body text,p_topic text,p_is_confession boolean DEFAULT false) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,auth AS $$
DECLARE v_id uuid; BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF char_length(trim(COALESCE(p_body,''))) NOT BETWEEN 1 AND 1000 THEN RAISE EXCEPTION 'Posts must contain 1–1,000 characters'; END IF;
 IF char_length(trim(COALESCE(p_topic,''))) NOT BETWEEN 1 AND 40 THEN RAISE EXCEPTION 'Choose a valid topic'; END IF;
 INSERT INTO public.spooky_posts(author_id,body,topic,is_confession) VALUES(auth.uid(),trim(p_body),trim(p_topic),COALESCE(p_is_confession,false)) RETURNING id INTO v_id;
 RETURN (SELECT to_jsonb(x) FROM (SELECT p.id,p.author_id,pr.username,pr.display_name,pr.avatar_key,p.body,p.topic,p.is_confession,p.created_at,0::int AS comment_count,0::int AS reaction_count,false AS is_reacted FROM public.spooky_posts p JOIN public.spooky_profiles pr ON pr.user_id=p.author_id WHERE p.id=v_id) x);
END $$;

CREATE OR REPLACE FUNCTION public.spooky_set_reaction(p_post_id uuid,p_active boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,auth AS $$
DECLARE v_count int; BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.spooky_posts WHERE id=p_post_id AND deleted_at IS NULL) THEN RAISE EXCEPTION 'Post not found'; END IF;
 IF p_active THEN INSERT INTO public.spooky_reactions(post_id,user_id) VALUES(p_post_id,auth.uid()) ON CONFLICT DO NOTHING;
 ELSE DELETE FROM public.spooky_reactions WHERE post_id=p_post_id AND user_id=auth.uid(); END IF;
 SELECT count(*)::int INTO v_count FROM public.spooky_reactions WHERE post_id=p_post_id;
 RETURN jsonb_build_object('active',COALESCE(p_active,false),'reactionCount',v_count);
END $$;

CREATE OR REPLACE FUNCTION public.spooky_list_comments(p_post_id uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,auth AS $$
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.spooky_posts WHERE id=p_post_id AND deleted_at IS NULL) THEN RAISE EXCEPTION 'Post not found'; END IF;
 RETURN COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.created_at ASC) FROM (SELECT c.id,c.body,c.created_at,pr.username,pr.display_name,pr.avatar_key FROM public.spooky_comments c JOIN public.spooky_profiles pr ON pr.user_id=c.author_id WHERE c.post_id=p_post_id ORDER BY c.created_at ASC LIMIT 100) x),'[]'::jsonb);
END $$;

CREATE OR REPLACE FUNCTION public.spooky_add_comment(p_post_id uuid,p_body text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,auth AS $$
DECLARE v_comment public.spooky_comments%ROWTYPE; v_result jsonb; BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF char_length(trim(COALESCE(p_body,''))) NOT BETWEEN 1 AND 500 THEN RAISE EXCEPTION 'Comments must contain 1–500 characters'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.spooky_posts WHERE id=p_post_id AND deleted_at IS NULL) THEN RAISE EXCEPTION 'Post not found'; END IF;
 INSERT INTO public.spooky_comments(post_id,author_id,body) VALUES(p_post_id,auth.uid(),trim(p_body)) RETURNING * INTO v_comment;
 SELECT jsonb_build_object('id',v_comment.id,'body',v_comment.body,'created_at',v_comment.created_at,'username',pr.username,'display_name',pr.display_name,'avatar_key',pr.avatar_key) INTO v_result FROM public.spooky_profiles pr WHERE pr.user_id=auth.uid();
 RETURN v_result;
END $$;

CREATE OR REPLACE FUNCTION public.spooky_set_follow(p_user_id uuid,p_active boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,auth AS $$
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF p_user_id=auth.uid() THEN RAISE EXCEPTION 'You cannot follow yourself'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.spooky_profiles WHERE user_id=p_user_id) THEN RAISE EXCEPTION 'User not found'; END IF;
 IF p_active THEN INSERT INTO public.spooky_follows(follower_id,following_id) VALUES(auth.uid(),p_user_id) ON CONFLICT DO NOTHING;
 ELSE DELETE FROM public.spooky_follows WHERE follower_id=auth.uid() AND following_id=p_user_id; END IF;
 RETURN jsonb_build_object('following',COALESCE(p_active,false));
END $$;

CREATE OR REPLACE FUNCTION public.spooky_delete_post(p_post_id uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,auth AS $$
DECLARE v_count int; BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 UPDATE public.spooky_posts SET deleted_at=now() WHERE id=p_post_id AND author_id=auth.uid() AND deleted_at IS NULL;
 GET DIAGNOSTICS v_count=ROW_COUNT;
 IF v_count=0 THEN RAISE EXCEPTION 'Post not found or you do not own it'; END IF;
 RETURN jsonb_build_object('deleted',true);
END $$;

GRANT USAGE ON SCHEMA public TO authenticated;
GRANT EXECUTE ON FUNCTION public.spooky_get_profile(), public.spooky_update_profile(text,text,text,text), public.spooky_feed(text,integer), public.spooky_create_post(text,text,boolean), public.spooky_set_reaction(uuid,boolean), public.spooky_list_comments(uuid), public.spooky_add_comment(uuid,text), public.spooky_set_follow(uuid,boolean), public.spooky_delete_post(uuid) TO authenticated;

-- RPCs execute with the function owner's rights; lock down default PUBLIC execution.
ALTER FUNCTION public.spooky_get_profile() SET search_path = pg_catalog;
ALTER FUNCTION public.spooky_update_profile(text,text,text,text) SET search_path = pg_catalog;
ALTER FUNCTION public.spooky_feed(text,integer) SET search_path = pg_catalog;
ALTER FUNCTION public.spooky_create_post(text,text,boolean) SET search_path = pg_catalog;
ALTER FUNCTION public.spooky_set_reaction(uuid,boolean) SET search_path = pg_catalog;
ALTER FUNCTION public.spooky_list_comments(uuid) SET search_path = pg_catalog;
ALTER FUNCTION public.spooky_add_comment(uuid,text) SET search_path = pg_catalog;
ALTER FUNCTION public.spooky_set_follow(uuid,boolean) SET search_path = pg_catalog;
ALTER FUNCTION public.spooky_delete_post(uuid) SET search_path = pg_catalog;
REVOKE ALL ON FUNCTION public.spooky_get_profile(), public.spooky_update_profile(text,text,text,text), public.spooky_feed(text,integer), public.spooky_create_post(text,text,boolean), public.spooky_set_reaction(uuid,boolean), public.spooky_list_comments(uuid), public.spooky_add_comment(uuid,text), public.spooky_set_follow(uuid,boolean), public.spooky_delete_post(uuid) FROM PUBLIC, anonymous;
GRANT EXECUTE ON FUNCTION public.spooky_get_profile(), public.spooky_update_profile(text,text,text,text), public.spooky_feed(text,integer), public.spooky_create_post(text,text,boolean), public.spooky_set_reaction(uuid,boolean), public.spooky_list_comments(uuid), public.spooky_add_comment(uuid,text), public.spooky_set_follow(uuid,boolean), public.spooky_delete_post(uuid) TO authenticated;
