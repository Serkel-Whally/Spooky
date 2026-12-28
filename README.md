# Spooky

**Be yourself. Stay unknown.**

Spooky is an anonymous-first social network designed around pseudonymous identity, thoughtful conversations, interest-based communities, and strong user safety.

## Mobile app

The first client is a Flutter application targeting Android and iOS. The current frontend includes a dark-first interface, onboarding, sign-in/sign-up screens, pseudonymous username validation, a sample feed, explore, post composition, activity, and profile screens.

## Run locally

1. Install the Flutter SDK (stable channel).
2. Run `flutter pub get`.
3. Run `flutter run` on an Android or iOS device/emulator.

## Current implementation status

Onboarding and authentication UI are implemented, including client-side validation and an 18+ confirmation for registration. **Authentication is not connected**: account creation, sign-in, password recovery, Google OAuth, identity persistence, and backend APIs require a configured authentication service. The existing feed and profile content remains local sample data. Do not treat the current form as a working account system.

## Identity and safety

- Members are represented publicly by a chosen username.
- Email and password fields are intended for private account access and must be handled by a secure auth provider.
- Pseudonymity is not absolute anonymity; the platform must remain accountable for abuse and safety.
- Age confirmation in this prototype is a UI acknowledgement, not verified age assurance.

