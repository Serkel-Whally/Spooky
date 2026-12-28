-- Harden community member removal: explicitly reject callers without a community role.
CREATE OR REPLACE FUNCTION public.spooky_community_remove_member(p_community_id uuid,p_user_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE v_actor_role text; v_target_role text;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Unauthorized'; END IF;
 SELECT role INTO v_actor_role FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=auth.uid();
 SELECT role INTO v_target_role FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=p_user_id;
 IF v_actor_role IS NULL OR v_actor_role NOT IN ('owner','moderator') THEN RAISE EXCEPTION 'Only community moderators can remove members.'; END IF;
 IF v_target_role IS NULL THEN RAISE EXCEPTION 'Member not found.'; END IF;
 IF v_target_role='owner' OR p_user_id=auth.uid() THEN RAISE EXCEPTION 'You cannot remove the owner or yourself.'; END IF;
 IF v_actor_role='moderator' AND v_target_role<>'member' THEN RAISE EXCEPTION 'Moderators can only remove regular members.'; END IF;
 DELETE FROM public.spooky_community_members WHERE community_id=p_community_id AND user_id=p_user_id;
 RETURN jsonb_build_object('removed',true);
END $$;
REVOKE ALL ON FUNCTION public.spooky_community_remove_member(uuid,uuid) FROM PUBLIC,anonymous;
GRANT EXECUTE ON FUNCTION public.spooky_community_remove_member(uuid,uuid) TO authenticated;
