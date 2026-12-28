-- Search and topic discovery for Spooky.
CREATE OR REPLACE FUNCTION public.spooky_explore_search(p_query text, p_limit integer DEFAULT 20)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_query text := trim(COALESCE(p_query,'')); v_users jsonb; v_posts jsonb;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF char_length(v_query) < 2 OR char_length(v_query) > 80 THEN
   RAISE EXCEPTION 'Search must contain 2–80 characters';
 END IF;
 SELECT COALESCE(jsonb_agg(to_jsonb(x)), '[]'::jsonb) INTO v_users FROM (
   SELECT p.user_id,p.username,p.display_name,p.bio,p.avatar_key,
     EXISTS(SELECT 1 FROM public.spooky_follows f WHERE f.follower_id=auth.uid() AND f.following_id=p.user_id) AS is_following
   FROM public.spooky_profiles p
   WHERE p.user_id<>auth.uid()
     AND (p.username ILIKE '%'||v_query||'%' OR p.display_name ILIKE '%'||v_query||'%')
     AND NOT EXISTS(SELECT 1 FROM public.spooky_blocks b WHERE (b.blocker_id=auth.uid() AND b.blocked_id=p.user_id) OR (b.blocker_id=p.user_id AND b.blocked_id=auth.uid()))
   ORDER BY CASE WHEN lower(p.username)=lower(v_query) THEN 0 ELSE 1 END,p.username
   LIMIT LEAST(GREATEST(COALESCE(p_limit,20),1),30)
 ) x;
 SELECT COALESCE(jsonb_agg(to_jsonb(x) ORDER BY x.created_at DESC), '[]'::jsonb) INTO v_posts FROM (
   SELECT p.id,p.author_id,pr.username,pr.display_name,pr.avatar_key,p.body,p.topic,p.is_confession,p.created_at,
     (SELECT count(*)::int FROM public.spooky_comments c WHERE c.post_id=p.id) AS comment_count,
     (SELECT count(*)::int FROM public.spooky_reactions r WHERE r.post_id=p.id) AS reaction_count,
     EXISTS(SELECT 1 FROM public.spooky_reactions r WHERE r.post_id=p.id AND r.user_id=auth.uid()) AS is_reacted,
     EXISTS(SELECT 1 FROM public.spooky_follows f WHERE f.follower_id=auth.uid() AND f.following_id=p.author_id) AS is_following,
     (p.author_id=auth.uid()) AS is_mine
   FROM public.spooky_posts p JOIN public.spooky_profiles pr ON pr.user_id=p.author_id
   WHERE p.deleted_at IS NULL AND p.body ILIKE '%'||v_query||'%'
     AND NOT EXISTS(SELECT 1 FROM public.spooky_blocks b WHERE (b.blocker_id=auth.uid() AND b.blocked_id=p.author_id) OR (b.blocker_id=p.author_id AND b.blocked_id=auth.uid()))
   ORDER BY p.created_at DESC LIMIT LEAST(GREATEST(COALESCE(p_limit,20),1),30)
 ) x;
 RETURN jsonb_build_object('users',v_users,'posts',v_posts);
END $$;

CREATE OR REPLACE FUNCTION public.spooky_explore_topics()
RETURNS jsonb LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog AS $$
 SELECT COALESCE(jsonb_agg(to_jsonb(x) ORDER BY x.post_count DESC,x.topic), '[]'::jsonb)
 FROM (
   SELECT p.topic,count(*)::int AS post_count
   FROM public.spooky_posts p
   JOIN public.spooky_profiles pr ON pr.user_id=p.author_id
   WHERE p.deleted_at IS NULL
     AND NOT EXISTS(SELECT 1 FROM public.spooky_blocks b WHERE (b.blocker_id=auth.uid() AND b.blocked_id=p.author_id) OR (b.blocker_id=p.author_id AND b.blocked_id=auth.uid()))
   GROUP BY p.topic ORDER BY count(*) DESC,p.topic LIMIT 20
 ) x
$$;

CREATE OR REPLACE FUNCTION public.spooky_topic_feed(p_topic text,p_limit integer DEFAULT 40)
RETURNS jsonb LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog AS $$
 SELECT COALESCE(jsonb_agg(to_jsonb(x) ORDER BY x.created_at DESC),'[]'::jsonb)
 FROM (
   SELECT p.id,p.author_id,pr.username,pr.display_name,pr.avatar_key,p.body,p.topic,p.is_confession,p.created_at,
     (SELECT count(*)::int FROM public.spooky_comments c WHERE c.post_id=p.id) AS comment_count,
     (SELECT count(*)::int FROM public.spooky_reactions r WHERE r.post_id=p.id) AS reaction_count,
     EXISTS(SELECT 1 FROM public.spooky_reactions r WHERE r.post_id=p.id AND r.user_id=auth.uid()) AS is_reacted,
     EXISTS(SELECT 1 FROM public.spooky_follows f WHERE f.follower_id=auth.uid() AND f.following_id=p.author_id) AS is_following,
     (p.author_id=auth.uid()) AS is_mine
   FROM public.spooky_posts p JOIN public.spooky_profiles pr ON pr.user_id=p.author_id
   WHERE p.deleted_at IS NULL AND lower(p.topic)=lower(p_topic)
     AND NOT EXISTS(SELECT 1 FROM public.spooky_blocks b WHERE (b.blocker_id=auth.uid() AND b.blocked_id=p.author_id) OR (b.blocker_id=p.author_id AND b.blocked_id=auth.uid()))
   ORDER BY p.created_at DESC LIMIT LEAST(GREATEST(COALESCE(p_limit,40),1),50)
 ) x
$$;

REVOKE ALL ON FUNCTION public.spooky_explore_search(text,integer),public.spooky_explore_topics(),public.spooky_topic_feed(text,integer) FROM PUBLIC,anonymous;
GRANT EXECUTE ON FUNCTION public.spooky_explore_search(text,integer),public.spooky_explore_topics(),public.spooky_topic_feed(text,integer) TO authenticated;