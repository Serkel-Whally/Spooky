# Spooky

**Be yourself. Stay unknown.**

Spooky is an anonymous-first social network built around pseudonymous identity, thoughtful conversations, interest-based communities, and user safety.

## Mobile app

The first client is a Flutter application targeting Android and iOS. It includes onboarding, email/password account screens, session restoration, sign-out, a dark-first feed, Explore, post composition, Activity, and a profile view.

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
- `POST /reports` submits a report for a post, comment, or member.
- `DELETE /posts/:id` soft-deletes a post owned by the signed-in member.

The function validates the Better Auth session cookie, obtains a short-lived Managed Auth JWT, then calls the Neon Data API. Database operations run through SQL RPC functions that use `auth.uid()` and enforce the caller identity server-side. The app does not send a trusted user ID for writes.

The Data API is enabled for the `spooky` database with the Managed Auth provider. Its URL and the Auth URL are public service endpoints; database credentials are not embedded in the Flutter app.

## Database migrations

- `backend/migrations/001_spooky_profiles.sql` — persistent member profiles and case-insensitive unique usernames.
- `backend/migrations/002_spooky_social.sql` — posts, comments, reactions, follows, and authenticated SQL RPC functions.
- `backend/migrations/003_spooky_safety.sql` — reports, blocks, block-aware feed filtering, and interaction safeguards.

All three migrations have been applied to the Neon `main` branch.

## Current limitations and verification

- The profile screen is not yet fully wired to load and save the persisted profile; the backend profile endpoints are available.
- Report submission and account blocking are implemented in the API and mobile post menu. Blocked members are filtered from feeds, mutual follows are removed, and follow/reaction/comment actions between blocked accounts are rejected.
- The report queue is stored for moderators, but a protected moderator dashboard, review actions, appeals, automated moderation, rate limiting, and mute controls are not yet implemented. The new API source is committed, but its attempted Neon Function deployment failed; the live API is still on deployment 7 and does not yet expose the new safety routes.
- Email verification is disabled in the development auth configuration. Enable it and add the verification-code flow before public launch.
- Google OAuth is not yet wired to native Flutter callback/deep-link handling.
- Password reset UI and deep-link handling are not implemented.
- The 18+ checkbox is a self-declaration, not verified age assurance.
- Neon Function deployment 7 is the last confirmed active deployment. Deployment 9 failed during packaging, so reporting and blocking are not yet available through the live API. Each authenticated request initializes the caller's public profile if it does not exist yet. Safety tables and authenticated RPC permissions were confirmed in Neon.
- A live authenticated API round-trip and a device-level sign-up/post/comment/reaction test have not been completed from this environment because external DNS resolution is unavailable here.
- Flutter/Dart are not installed in this environment, so `flutter analyze`, `flutter test`, and Android/iOS builds have not been run.

## Identity and safety

Members are represented publicly by a chosen pseudonymous name. Pseudonymity is not absolute anonymity: Spooky retains an accountable platform identity and must provide reporting, moderation, appeals, and privacy controls before public launch.
