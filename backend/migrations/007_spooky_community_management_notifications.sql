-- Community member management and persistent in-app community notifications.
CREATE TABLE IF NOT EXISTS public.spooky_notifications (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), recipient_id uuid NOT NULL REFERENCES public.spooky_profiles(user_id) ON DELETE CASCADE,
 actor_id uuid REFERENCES public.spooky_profiles(user_id) ON DELETE SET NULL, community_id uuid REFERENCES public.spooky_communities(id) ON DELETE CASCADE,
 notification_type text NOT NULL CHECK(notification_type IN ('community_join','community_post','community_moderator')),
 title varchar(100) NOT NULL, body varchar(240) NOT NULL DEFAULT '', created_at timestamptz NOT NULL DEFAULT now(), read_at timestamptz
);
CREATE INDEX IF NOT EXISTS spooky_notifications_recipient_idx ON public.spooky_notifications(recipient_id,created_at DESC);
CREATE INDEX IF NOT EXISTS spooky_notifications_unread_idx ON public.spooky_notifications(recipient_id,created_at DESC) WHERE read_at IS NULL;
CREATE OR REPLACE FUNCTION public.spooky_community_members_list(p_community_id uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_role text; v_result jsonb;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 SELECT role INTO v_role FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=auth.uid();
 IF v_role IS NULL THEN RAISE EXCEPTION 'Join this community to view its members.'; END IF;
 SELECT COALESCE(jsonb_agg(to_jsonb(x) ORDER BY CASE x.role WHEN 'owner' THEN 0 WHEN 'moderator' THEN 1 ELSE 2 END,x.joined_at),'[]'::jsonb) INTO v_result
 FROM (SELECT m.user_id,m.role,m.joined_at,p.username,p.display_name,p.avatar_key FROM public.spooky_community_members m JOIN public.spooky_profiles p ON p.user_id=m.user_id WHERE m.community_id=p_community_id) x;
 RETURN v_result;
END $$;
CREATE OR REPLACE FUNCTION public.spooky_community_set_role(p_community_id uuid,p_user_id uuid,p_role text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_actor_role text; v_target_role text;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 SELECT role INTO v_actor_role FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=auth.uid();
 SELECT role INTO v_target_role FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=p_user_id;
 IF v_actor_role IS DISTINCT FROM 'owner' THEN RAISE EXCEPTION 'Only the community owner can manage moderators.'; END IF;
 IF v_target_role IS NULL THEN RAISE EXCEPTION 'Member not found.'; END IF;
 IF p_user_id=auth.uid() OR v_target_role='owner' THEN RAISE EXCEPTION 'The owner role cannot be changed here.'; END IF;
 IF p_role NOT IN ('moderator','member') THEN RAISE EXCEPTION 'Choose a valid member role.'; END IF;
 UPDATE public.spooky_community_members SET role=p_role WHERE community_id=p_community_id AND user_id=p_user_id;
 IF p_role='moderator' AND v_target_role<>'moderator' THEN
  INSERT INTO public.spooky_notifications(recipient_id,actor_id,community_id,notification_type,title,body)
  SELECT p_user_id,auth.uid(),p_community_id,'community_moderator','You are now a moderator','You have been given moderator access in '||c.name||'.' FROM public.spooky_communities c WHERE c.id=p_community_id;
 END IF;
 RETURN jsonb_build_object('updated',true,'role',p_role);
END $$;
CREATE OR REPLACE FUNCTION public.spooky_community_remove_member(p_community_id uuid,p_user_id uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_actor_role text; v_target_role text;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 SELECT role INTO v_actor_role FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=auth.uid();
 SELECT role INTO v_target_role FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=p_user_id;
 IF v_actor_role NOT IN ('owner','moderator') THEN RAISE EXCEPTION 'Only community moderators can remove members.'; END IF;
 IF v_target_role IS NULL THEN RAISE EXCEPTION 'Member not found.'; END IF;
 IF v_target_role='owner' OR p_user_id=auth.uid() THEN RAISE EXCEPTION 'You cannot remove the owner or yourself.'; END IF;
 IF v_actor_role='moderator' AND v_target_role<>'member' THEN RAISE EXCEPTION 'Moderators can only remove regular members.'; END IF;
 DELETE FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=p_user_id;
 RETURN jsonb_build_object('removed',true);
END $$;
CREATE OR REPLACE FUNCTION public.spooky_notifications_list(p_limit integer DEFAULT 40) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 RETURN COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.created_at DESC) FROM (
  SELECT n.id,n.notification_type,n.title,n.body,n.community_id,n.created_at,n.read_at,c.name AS community_name,p.username AS actor_username
  FROM public.spooky_notifications n LEFT JOIN public.spooky_communities c ON c.id=n.community_id LEFT JOIN public.spooky_profiles p ON p.user_id=n.actor_id
  WHERE n.recipient_id=auth.uid() ORDER BY n.created_at DESC LIMIT LEAST(GREATEST(COALESCE(p_limit,40),1),80)
 ) x),'[]'::jsonb);
END $$;
CREATE OR REPLACE FUNCTION public.spooky_notifications_mark_read(p_notification_id uuid DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 UPDATE public.spooky_notifications SET read_at=now() WHERE recipient_id=auth.uid() AND read_at IS NULL AND (p_notification_id IS NULL OR id=p_notification_id);
 RETURN jsonb_build_object('updated',true);
END $$;
CREATE OR REPLACE FUNCTION public.spooky_community_join(p_community_id uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_owner uuid; v_name text; v_inserted integer;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 SELECT created_by,name INTO v_owner,v_name FROM public.spooky_communities WHERE id=p_community_id;
 IF v_owner IS NULL THEN RAISE EXCEPTION 'Community not found'; END IF;
 INSERT INTO public.spooky_community_members(community_id,user_id,role) VALUES(p_community_id,auth.uid(),'member') ON CONFLICT(community_id,user_id) DO NOTHING;
 GET DIAGNOSTICS v_inserted=ROW_COUNT;
 IF v_inserted>0 AND v_owner<>auth.uid() THEN INSERT INTO public.spooky_notifications(recipient_id,actor_id,community_id,notification_type,title,body) VALUES(v_owner,auth.uid(),p_community_id,'community_join','Someone joined your community','A new member joined '||v_name||'.'); END IF;
 RETURN jsonb_build_object('joined',true);
END $$;
CREATE OR REPLACE FUNCTION public.spooky_community_create_post(p_community_id uuid,p_body text,p_topic text DEFAULT 'General',p_is_confession boolean DEFAULT false) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_id uuid; v_name text;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=auth.uid()) THEN RAISE EXCEPTION 'Join this community before posting.'; END IF;
 IF char_length(trim(COALESCE(p_body,''))) NOT BETWEEN 1 AND 1000 THEN RAISE EXCEPTION 'Posts must contain 1–1,000 characters'; END IF;
 IF char_length(trim(COALESCE(p_topic,''))) NOT BETWEEN 1 AND 40 THEN RAISE EXCEPTION 'Choose a valid topic'; END IF;
 SELECT name INTO v_name FROM public.spooky_communities WHERE id=p_community_id;
 INSERT INTO public.spooky_posts(author_id,body,topic,is_confession,community_id) VALUES(auth.uid(),trim(p_body),trim(p_topic),COALESCE(p_is_confession,false),p_community_id) RETURNING id INTO v_id;
 INSERT INTO public.spooky_notifications(recipient_id,actor_id,community_id,notification_type,title,body)
 SELECT m.user_id,auth.uid(),p_community_id,'community_post','New community conversation',left(CASE WHEN COALESCE(p_is_confession,false) THEN 'A member shared a confession in ' ELSE 'A member posted in ' END||v_name||'.',240)
 FROM public.spooky_community_members m WHERE m.community_id=p_community_id AND m.user_id<>auth.uid()
 AND NOT EXISTS(SELECT 1 FROM public.spooky_blocks b WHERE (b.blocker_id=m.user_id AND b.blocked_id=auth.uid()) OR (b.blocker_id=auth.uid() AND b.blocked_id=m.user_id));
 RETURN (SELECT to_jsonb(x) FROM (SELECT p.id,p.author_id,pr.username,pr.display_name,pr.avatar_key,p.body,p.topic,p.is_confession,p.created_at,0::int AS comment_count,0::int AS reaction_count,false AS is_reacted,false AS is_following,true AS is_mine FROM public.spooky_posts p JOIN public.spooky_profiles pr ON pr.user_id=p.author_id WHERE p.id=v_id) x);
END $$;
REVOKE ALL ON FUNCTION public.spooky_community_members_list(uuid),public.spooky_community_set_role(uuid,uuid,text),public.spooky_community_remove_member(uuid,uuid),public.spooky_notifications_list(integer),public.spooky_notifications_mark_read(uuid),public.spooky_community_join(uuid),public.spooky_community_create_post(uuid,text,text,boolean) FROM PUBLIC,anonymous;
GRANT EXECUTE ON FUNCTION public.spooky_community_members_list(uuid),public.spooky_community_set_role(uuid,uuid,text),public.spooky_community_remove_member(uuid,uuid),public.spooky_notifications_list(integer),public.spooky_notifications_mark_read(uuid),public.spooky_community_join(uuid),public.spooky_community_create_post(uuid,text,text,boolean) TO authenticated;
