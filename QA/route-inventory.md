# QA Route & Module Inventory

Generated: 2026-12-02
Environments Tested:
- **Backend API (Isolated Local):** `http://127.0.0.1:5055` + Local SQL Server `localhost\VoiceTranslatorDb`
- **Backend API (Production Read-Only Health):** `https://livetracking.amarthikanaa.com/swagger/v1/swagger.json` (GET only, no mutations)
- **Flutter Web (Playwright Chromium):** `http://127.0.0.1:8088/` (`API_BASE_URL=http://127.0.0.1:5055`)
- **Android Build:** `flutter build apk --debug --no-pub --dart-define=API_BASE_URL=http://127.0.0.1:5055`

## 1. Web UI Routes & Shell Navigation
| Route / Control | Entry Path | Status | Verification Evidence |
|---|---|---|---|
| Auth Screen (Desktop `1440x900`) | `/` | PASS | Playwright load `665.4ms`, HTTP `200`, `0` console/page errors (`QA/screenshots/web_desktop_auth.png`) |
| Auth Screen (Tablet `768x1024`) | `/` | PASS | Playwright load `533.7ms`, HTTP `200`, `0` console/page errors (`QA/screenshots/web_tablet_auth.png`) |
| Auth Screen (Mobile `375x812`) | `/` | PASS | Playwright load `649.1ms`, HTTP `200`, `0` console/page errors (`QA/screenshots/web_mobile_auth.png`) |
| Register Tab & Account Creation | Auth -> `Register` -> `Create Galaxy Account` | PASS | Real SQL row created via `/api/auth/register` (`HTTP 200`), persisted across reload (`SESSION SURVIVED RELOAD: True`) |
| Home Feed & Composer | Rail `Home Tab 1 of 4` | PASS | Post created & persisted (`50` API calls tracked, `QA/screenshots/web_home_feed.png`) |
| AI Voice Translate Shell | Rail `AI Translate Tab 2 of 4` | PASS | Rendered `14` semantic nodes (`bn-BD ⇄ en-US`, `1-on-1 AI Call`, `QA/screenshots/web_rail_ai.png`) |
| Shorts Video Feed | Rail `Shorts Tab 3 of 4` | PASS | Rendered real empty state (`No short videos yet`, `QA/screenshots/web_rail_shorts.png`) |
| User Profile | Rail `Profile Tab 4 of 4` | PASS | Rendered real zeroed counts & user data (`62` semantic nodes, `QA/screenshots/web_rail_profile.png`) |
| Live Broadcast Hub | Header `Live` | PASS | Rendered real empty state (`No active live streams right now`), removed 16 fake streams (`QA/screenshots/web_route_live.png`) |
| Friends & Nearby | Header `Friends` | PASS | Rendered `Friends`, `Suggestions`, `Friend Near By` with no deleted users (`QA/screenshots/web_route_friends.png`) |
| Video Feed & Upload | Header `Video` | PASS | Rendered filters & video controls (`QA/screenshots/web_route_video.png`) |
| Marketplace Hub | Header `Market` | PASS | Rendered Buy/Sell/My Ads/Categories (`QA/screenshots/web_route_market.png`) |
| SecureDeal Escrow Hub | Header `Deal` | PASS | Rendered Escrow wallet balance (`৳18.30`) with valid JWT & `0` `401` errors (`QA/screenshots/web_route_deal.png`) |
| Messages & MeshConnect | Header `Messages` | PASS | Rendered Direct Chat, MeshConnect, Locked Chats (`QA/screenshots/web_route_messages.png`) |
| Settings & Dark Theme Toggle | Header `Settings` -> `Dark` | PASS | Theme radio toggle switched cleanly (`QA/screenshots/web_settings_dark.png`) |
| Settings -> Blocked Users | Settings -> `Blocked Users` | PASS | Rendered `/api/socialrelations/blocked` empty/real state (`QA/screenshots/web_settings_blocked.png`) |
| Settings -> Post Reach | Settings -> `Post Reach` | PASS | Rendered real zeroed overview metrics |

## 2. Backend API & SignalR Modules (`192` OpenAPI Paths)
- `/swagger/v1/swagger.json` (`192` paths documented) — PASS (`200`)
- `/api/Auth/register`, `/api/Auth/login` — PASS (`200`, deactivated -> `401`)
- `/api/mesh/stats` — PASS (`401` unauth, `200` with JWT + real display name)
- `/api/Admin/dashboard` — PASS (`403` RBAC rejection for standard users)
- `/api/Users/settings` (GET/PUT), `/api/Users/activity-log`, `/api/Users/change-password`, `/api/Users/me` (DELETE) — PASS (`200`)
- `/api/SocialRelations/follow`, `/following`, `/followers`, `/block`, `/blocked` — PASS (`200`)
- `/api/LiveStreamChat` — PASS (`200`, isolated per `StreamId` in `tbltrans_LiveStreamChats`)
- `/api/Communities` (GET/POST + stored procedures) — PASS (`200`)
- `/api/Marketplace/listings` — PASS (`200`)
- `/api/Rooms` & SignalR `/hubs/calls/negotiate` — PASS (`200`)
- `/api/Translate` (`""` boundary + EN->BN, BN->EN, ES->EN, HI->EN, AR->EN) — PASS (`200`)

## 3. Android Emulator / Real Device Routes
- **Status:** BLOCKED in current non-elevated Windows host environment (no hardware hypervisor driver for Android AVD and LDPlayer 9 stopped after launch). Android widget/unit tests (`164/164`) and Android debug APK compilation (`flutter build apk --debug`) succeeded; live Android UI automation remains unverified on a booted device/emulator.
