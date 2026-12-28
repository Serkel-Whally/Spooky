# Spooky Admin

Standalone, dependency-free moderation dashboard source. Deploy this directory as a static site (for example, a Vercel project with root directory `admin`). Configure the admin API's CORS allowlist to the deployed dashboard origin before production use.

## Setup
1. Create a Spooky account using Neon Auth.
2. Run `backend/scripts/grant-admin.sql` as the Neon database owner after replacing the email placeholder with the exact administrator email.
3. Deploy the latest `profileapi` function source (deployment 14 is active).
4. Open the admin site and sign in with that account. The UI stores the session JWT in tab-scoped session storage and clears it when signing out. The dashboard sends it as a bearer token; moderator RPCs still enforce roles in the database.

## Features
- Admin-only login check (authorization enforced by database RPCs, not the UI).
- Overview counts for members, visible posts/comments, open reports.
- Report queue filters and actions (reviewing, resolve, dismiss).
- Remove reported posts/comments with an audit entry.

The API must be deployed with `/admin/login`, `/admin/session`, `/admin/overview`, `/admin/reports`, and `/admin/content/:type/:id` routes. Never grant an admin role to an unverified account.
