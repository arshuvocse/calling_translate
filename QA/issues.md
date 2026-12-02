# QA Defect & Resolution Ledger

## Fixed Defects Verified in Live Testing

1. **EF Core Startup Crash on JSON Default (`DatabaseInitializer.cs:2083`)**
   - **Symptom:** Backend startup threw `System.FormatException` inside `ExecuteSqlRawAsync` due to unescaped `{}` in `SpecsJson NVARCHAR(MAX) NOT NULL DEFAULT '{}'`.
   - **Root Cause:** `ExecuteSqlRawAsync` formats arguments using composite string formatting, treating `{}` as format placeholders.
   - **Fix:** Escaped braces to `DEFAULT '{{}}'` and verified local API startup (`http://127.0.0.1:5055`) + `28/28` live API/DB checks.

2. **Communities Endpoints HTTP 500 Missing Stored Procedures (`DatabaseInitializer.cs`)**
   - **Symptom:** `GET /api/Communities` and `POST /api/Communities` returned HTTP 500 (`Could not find stored procedure 'dbo.sp_trans_GetDiscoverCommunities'`).
   - **Root Cause:** `05_setup_community_group_system.sql` tables and stored procedures were not created during `DatabaseInitializer.InitializeAsync()`.
   - **Fix:** Added idempotent creation for `tbltrans_Communities`, `tbltrans_CommunityGroups`, `tbltrans_CommunityMembers`, `tbltrans_CommunityAnnouncements`, and all 9 community stored procedures (with zero fake seed rows). Verified `GET` & `POST /api/Communities` -> HTTP `200`.

3. **Deleted Users Leaked in Users / Nearby Endpoints (`UsersController.cs:24, 71`)**
   - **Symptom:** Soft-deleted/deactivated test accounts (`"Deleted User"`) appeared in `GET /api/Users` and `GET /api/Users/nearby`.
   - **Fix:** Filtered `.Where(x => !x.IsDeactivated && x.DisplayName != "Deleted User")` in both queries. Verified in live Web Friends screen and API.

4. **Console 404 on Empty Channel Lookup & Fake Fallback Avatars (`ChannelsController.cs`, `api_client.dart`)**
   - **Symptom:** Opening Video / Home triggered a `404` console error for `/api/Channels/my-channel` when the signed-in user had not created a channel yet.
   - **Fix:** Returned `NoContent()` (`204`) from `GetMyChannel`, removed hardcoded `pravatar.cc`/`unsplash.com` fallbacks in `ChannelsController`, and handled `204` / empty body in `ApiClient.fetchMyChannel`.

5. **Console 401 on Unauthenticated / Missing Token Wallet Sync (`secure_deal_shell_screen.dart`, `creator_escrow_flow_screen.dart`, `api_client.dart`)**
   - **Symptom:** Playwright detected a `401 http://127.0.0.1:5055/api/exchange/wallet` console error when opening Deal/Exchange screens without an active JWT.
   - **Fix:** Passed `AppState` JWT `token` into `syncWithBackend` / `fetchExchangeWallet`, guarded UI callers against null/empty/`demo-` tokens, while preserving direct `MockClient` test compatibility in `dynamic_api_db_integration_test.dart` (`164/164` tests pass, `0` console/HTTP `>=400` errors on all 10 live Web routes).

6. **Fake Demo Data, Stock `pravatar.cc` URLs & Label/UI Polishing (`flutter_apps/voice_translator_app/`)**
   - **Symptom:** `LiveHubScreen` showed 16 fabricated streams, `UserProfileScreen` / `UserProfileDetails` / `DealManagerService` contained fake XP/percentages/counts and `pravatar.cc` avatars, `auth_screen.dart` duplicated a `⚡` glyph next to `Icons.bolt`, and `home_feed_screen.dart` had wrapped `'Market\nPlace'` text and icon buttons without explicit Semantics/tooltips.
   - **Fix:** Removed fabricated stream/count/avatar defaults, added real empty states (`No active live streams right now`), added `Settings` & `More Menu` Semantics/tooltips, cleaned `'Market'` label, and verified visually + semantically in Playwright.

7. **CORS Console Error on Menu Avatar (`facebook_style_menu_screen.dart:68`)**
   - **Symptom:** Opening `FacebookStyleMenuScreen` (More Menu) in Flutter Web fired an `XMLHttpRequest` to `https://i.pravatar.cc/150?u=<userId>`, producing 2 browser console errors (`blocked by CORS policy` + `net::ERR_FAILED`).
   - **Fix:** Replaced hardcoded `i.pravatar.cc` URL with sanitized `user?.avatarUrl` and a shared `_buildAvatarImage` helper rendering clean user initials/icon fallbacks when no avatar URL is set. Rebuilt `build/web` and verified `21/21` Playwright steps with `0` console errors.

## Open Environmental Blockers (Not Product Bugs)

- **BLOCKED-ENV-01 — Android Emulator Hypervisor / LDPlayer Unavailable:**
  - `emulator -avd Antigravity_Light_API30` fails because Windows hardware acceleration (`Android Emulator hypervisor driver`) is not installed in this non-elevated session; `ldconsole.exe` stops immediately and ADB connection `127.0.0.1:5555` is refused (`10061`).
  - **Impact:** Live Android UI E2E could not be executed on a booted device/emulator. Automated Dart widget/unit tests (`164/164`) and Android debug APK build cover compilation and UI logic verification.
- **BLOCKED-ENV-02 — Paperclip Control Plane Offline:**
  - `PAPERCLIP_API_URL` and `PAPERCLIP_COMPANY_ID` are unset (`http://localhost:3100` inactive).
