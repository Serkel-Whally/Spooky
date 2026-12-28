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

## Authentication

The app is connected to a dedicated Neon Managed Better Auth project in AWS Europe (Frankfurt). Email/password sign-up and sign-in call the Better Auth API. Session cookies are stored with Flutter Secure Storage and sent with subsequent requests. The app checks the saved session on launch and exposes sign-out from the profile.

The sign-up username is currently stored in Better Auth's persistent `name` field and displayed as the public Spooky identity. A separate profile service with globally unique username enforcement, profile editing, and user-owned content is still required.

### Not yet enabled or verified

- Email verification is currently disabled in the development auth configuration; enable it and add the verification-code flow before public launch.
- Google OAuth is configured as a shared provider at the auth service, but the native Flutter OAuth redirect/deep-link flow is not implemented.
- Password reset UI and deep-link handling are not implemented.
- No real-user end-to-end sign-up/sign-in test has been performed from an Android/iOS build.
- Flutter analysis and tests have not been run in this environment.

The 18+ checkbox is a self-declaration, not verified age assurance. The current feed, notifications, and post content remain local sample data; publishing, moderation, and social graph APIs are not connected.

## Identity and safety

- Members are represented publicly by a chosen pseudonymous name.
- Email and password are private account credentials; never expose them in public profile data.
- Pseudonymity is not absolute anonymity. The platform must remain accountable for abuse and safety.
