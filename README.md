# Spooky

**Be yourself. Stay unknown.**

Spooky is an anonymous-first social network built around pseudonymous identity, thoughtful conversations, interest-based communities, and user safety.

## Mobile app

The first client is a Flutter application targeting Android and iOS. It includes onboarding, email/password account screens, session restoration, sign-out, a dark-first feed, live Explore search, topic discovery and topic feeds, post composition, Activity, and a profile view.

## Run locally

1. Install the Flutter SDK (stable channel).
2. Run `flutter pub get`.
3. Run `flutter analyze`.
4. Run `flutter test`.
5. Run `flutter run` on an Android or iOS device/emulator.

## Authentication and backend

Spooky uses Neon Managed Better Auth for email/password authentication. Session cookies are stored with Flutter Secure Storage.

The Neon Function `profileapi` is the authenticated application API:
- `GET /profile` loads or initializes the signed-in user's public profile.
- `PUT /profile` updates the signed-in user's username, display name, bio, and avatar key.
- `GET /posts?feed=for-you|following|trending|latest` loads persistent feed posts.
- `POST /posts` publishes a text post.
- `GET /posts/:id/comments` and `POST /posts/:id/comments` load and add replies.
- `PUT /posts/:id/reaction` toggles a reaction.
- `PUT /users/:id/follow` follows or unfollows a member.
- `PUT /users/:id/block` blocks or unblocks a member and removes mutual follows.
- `GET /blocks` lists accounts blocked by the signed-in member.
- `GET /explore/search?q=...` searches public member profiles and post text, excluding blocked accounts.
- `GET /topics` lists active discussion topics and post counts.
- `GET /topics/feed?topic=...` loads conversations for a selected topic.
- `GET /communities?q=...` searches public communities and returns membership state and member counts.
- `POST /communities` creates a public community; its creator becomes the owner.
- `PUT /communities/:id/membership` joins or leaves a community.
- `GET /communities/:id/posts` loads a member-only community feed.
- `POST /communities/:id/posts` publishes a conversation for community members.
- `GET /communities/:id/members` lists members for community members.
- `PUT /communities/:id/members/:userId` lets owners grant or remove moderator status.
- `DELETE /communities/:id/members/:userId` lets owners/moderators remove eligible members.
- `GET /notifications` returns the signed-in member's persistent community activity.
- `PUT /notifications/read` marks one notification or all notifications as read.
- `POST /reports` submits a report for a post, comment, or member.
- `POST /admin/login` signs in through Neon Auth and returns a short-lived bearer token.
- `GET /admin/session`, `/admin/overview`, and `/admin/reports?status=open|reviewing|resolved|dismissed|all` provide protected moderation data.
- `PUT /admin/reports/:id` updates report status; `PUT /admin/content/:type/:id` removes or restores a post/comment.
- `DELETE /posts/:id` soft-deletes a post owned by the signed-in member.

The function validates the Better Auth session cookie, obtains a short-lived Managed Auth JWT, then calls the Neon Data API. Database operations run through SQL RPC functions that use `auth.uid()` and enforce the caller identity server-side. The app does not send a trusted user ID for writes.

The Data API is enabled for the `spooky` database with the Managed Auth provider. Its URL and the Auth URL are public service endpoints; database credentials are not embedded in the Flutter app.

## Database migrations

- `backend/migrations/001_spooky_profiles.sql` — persistent member profiles and case-insensitive unique usernames.
- `backend/migrations/002_spooky_social.sql` — posts, comments, reactions, follows, and authenticated SQL RPC functions.
- `backend/migrations/003_spooky_safety.sql` — reports, blocks, block-aware feed filtering, and interaction safeguards.
- `backend/migrations/004_spooky_admin_moderation.sql` — admin roles, report queue, moderation audit log, content moderation states, and admin-only RPCs.
- `backend/migrations/005_spooky_explore.sql` — authenticated people/post search, topic discovery, and topic feeds.
- `backend/migrations/006_spooky_communities.sql` — public communities, owner/member records, community posts, and authenticated community RPCs.
- `backend/migrations/007_spooky_community_management_notifications.sql` — member management, role permissions, and persistent in-app community notifications.
- `backend/migrations/008_spooky_community_moderation_guard.sql` — explicit authorization guard for community member removal.
- `backend/scripts/grant-admin.sql` — owner account provisioning template (replace the email placeholder and run as database owner).

All eight migrations have been applied to the Neon `main` branch.

## Current limitations and verification

- Explore now uses live search, topic feeds, and community discovery backed by authenticated database functions.
- Communities support creation, public joining/leaving, member counts, and member-only community conversation feeds. Owners can appoint moderators; owners and moderators can remove eligible members. Community joins, new community posts, and moderator appointments generate in-app notifications.
- Report submission and account blocking are implemented in the API and mobile post menu. Blocked members are filtered from feeds, mutual follows are removed, and follow/reaction/comment actions between blocked accounts are rejected.
- The report queue and moderation audit trail are persistent. A separate static admin dashboard is scaffolded in `admin/`; deploy it with that directory as the project root. Admin login is gated by the database `spooky_admins` table, and report/content RPCs independently enforce that role.
- Before the first moderator can sign in, create the owner account in Neon Auth and run `backend/scripts/grant-admin.sql` as the database owner with that account's email. Do not give admin access to an unverified account.
- Communities are public-only; private membership requests and ownership transfer are not yet implemented. Push notifications are not configured; activity is currently in-app.
- Appeals, automated moderation, rate limiting, and mute controls are not yet implemented.
- Email verification is disabled in the development auth configuration. Enable it and add the verification-code flow before public launch.
- Google OAuth is not yet wired to native Flutter callback/deep-link handling.
- Password reset UI and deep-link handling are not implemented.
- The 18+ checkbox is a self-declaration, not verified age assurance.
- Neon Function deployment 19 is the active completed deployment, built from the current `main` version of `backend/profile-api/index.mjs`. It includes the community member-management and in-app notification routes, alongside Explore, communities, report, block, and protected moderation routes. Deployment 18 failed its bundle-load check; deployment 19 completed successfully after correcting the route patterns. Each authenticated request initializes the caller's public profile if it does not exist yet. Community management and notification RPC permissions were verified: authenticated users can execute them, anonymous users cannot.
- A live authenticated API round-trip and a device-level sign-up/post/comment/reaction/search test have not been completed from this environment because external DNS resolution is unavailable here.
- Flutter/Dart are not installed in this environment, so `flutter analyze`, `flutter test`, and Android/iOS builds have not been run.

## Identity and safety

Members are represented publicly by a chosen pseudonymous name. Pseudonymity is not absolute anonymity: Spooky retains an accountable platform identity and must provide reporting, moderation, appeals, and privacy controls before public launch.
