# Spooky

**Be yourself. Stay unknown.**

Spooky is an anonymous-first social network designed around pseudonymous identity, thoughtful conversations, interest-based communities, and strong user safety.

## Mobile app

The first client is a Flutter application targeting Android and iOS. The current frontend includes onboarding, email/password account screens, session restoration, sign-out, a dark-first feed, Explore, post composition, Activity, and a profile view.

## Run locally

1. Install the Flutter SDK (stable channel).
2. Run `flutter pub get`.
3. Run `flutter analyze`.
4. Run `flutter test`.
5. Run `flutter run` on an Android or iOS device/emulator.

## Authentication and profiles

The app uses Neon Managed Better Auth for email/password authentication. Session cookies are stored with Flutter Secure Storage.

A Neon Function named `profileapi` provides the authenticated profile API:
- `GET /` returns the signed-in user's profile and creates the initial profile row when needed.
- `PUT /` updates the username, display name, bio, and avatar key.
- The function validates the Better Auth session by forwarding the caller's session cookie to the Better Auth `get-session` endpoint. The caller cannot submit a user ID to choose whose profile is changed.
- Usernames are case-insensitively unique in PostgreSQL. A collision returns HTTP 409.
- Profile rows reference `neon_auth.user(id)` and are removed when the auth user is deleted.

The profile API is deployed and its latest active Neon Functions deployment completed successfully (deployment 4). The deployment bundle must include both `index.mjs` and `package.json` at the ZIP root so the `pg` dependency is installed.

API URL:
`https://br-wild-glitter-bh9mvml5-profileapi.compute.c-10.eu-central-1.aws.neon.tech/`

The SQL migration is in `backend/migrations/001_spooky_profiles.sql`; the function source is in `backend/profile-api/`. The Flutter profile screen loads persisted profile data and the Edit Profile screen saves changes through the API.

### Not yet enabled or verified

- Email verification is currently disabled in the development auth configuration; enable it and add the verification-code flow before public launch.
- Google OAuth is configured as a shared provider at the auth service, but the native Flutter OAuth redirect/deep-link flow is not implemented.
- Password reset UI and deep-link handling are not implemented.
- No real-user end-to-end sign-up/sign-in/profile-save test has been performed from an Android/iOS build.
- Flutter analysis, tests, and Android/iOS builds have not been run in this environment.
- The 18+ checkbox is a self-declaration, not verified age assurance.
- Feed posts, notifications, follows, and moderation remain local sample data; publishing and social graph APIs are not connected.

## Identity and safety

- Members are represented publicly by a chosen pseudonymous name.
- Email and password are private account credentials; never expose them in public profile data.
- Pseudonymity is not absolute anonymity. The platform must remain accountable for abuse and safety.
