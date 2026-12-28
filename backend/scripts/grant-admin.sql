-- Replace the placeholder with the email address of the account that should own Spooky moderation.
-- Run as the Neon database owner after that account has registered.
INSERT INTO public.spooky_admins(user_id,role)
SELECT id,'owner'
FROM neon_auth."user"
WHERE lower(email)=lower('YOUR_ADMIN_EMAIL@example.com')
ON CONFLICT(user_id) DO UPDATE SET role='owner';
-- Confirm exactly one account is provisioned:
SELECT u.email,a.role,a.created_at
FROM public.spooky_admins a
JOIN neon_auth."user" u ON u.id=a.user_id;
