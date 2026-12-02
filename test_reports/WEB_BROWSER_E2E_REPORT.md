# Web Browser Full-Process E2E & Video QA Report

**Web URL:** `http://127.0.0.1:8088/`
**API URL:** `http://127.0.0.1:5055`
**Timestamp:** `2026-12-02T22:51:09Z`
**Overall Verdict:** **PASS**
**Walkthrough Video:** `test_reports/SKAYHIGH_WEB_FULL_E2E_VIDEO.mp4` (2.27 MB)
**Test User Cleanup:** `CLEANED (HTTP 200)`

## 1. Multi-Viewport Responsive Checks

| Viewport | Resolution | HTTP | Load (ms) | Semantics | Nodes | Console Err | Page Err | HTTP>=400 | Status |
|---|---|---:|---:|:---:|---:|---:|---:|---:|:---:|
| Mobile | `375x812` | 200 | 619.2 | True | 9 | 0 | 0 | 0 | PASS |
| Tablet | `768x1024` | 200 | 539.8 | True | 9 | 0 | 0 | 0 | PASS |
| Desktop | `1440x900` | 200 | 681.1 | True | 9 | 0 | 0 | 0 | PASS |

## 2. Full-Process Recorded E2E Steps (1280x800)

| # | Step | Status | Details | Screenshot |
|---:|---|:---:|---|---|
| 1 | Load Auth Screen | PASS | Auth Screen rendered with Semantics | `test_reports/e2e_screenshots/flow_01_auth.png` |
| 2 | Register Mode & 193-Country Picker | PASS | Selected Bangladesh (+880) | `test_reports/e2e_screenshots/flow_02_country_selected.png` |
| 3 | Live User Registration (SQL + JWT) | PASS | email=webqa_1796230166@skayhigh.test, reg_200=True | `test_reports/e2e_screenshots/flow_03_home_feed.png` |
| 4 | Create Normal Post | PASS | POST /api/posts status=True | `test_reports/e2e_screenshots/flow_04_post_created.png` |
| 5 | Session & Feed Reload Persistence | PASS | JWT session survived hard page reload | `test_reports/e2e_screenshots/flow_05_after_reload.png` |
| 6 | AI Voice Translate Studio | PASS | 1-on-1 AI Call directory opened | `test_reports/e2e_screenshots/flow_06_ai_studio.png` |
| 7 | Live AI Interpreter Translation (BN -> EN) | PASS | Live /api/Calls/translate-text 200=True | `test_reports/e2e_screenshots/flow_07_live_interpreter.png` |
| 8 | AI Rooms & Spaces | PASS | Conference & Audio Rooms tab rendered | `test_reports/e2e_screenshots/flow_08_ai_rooms.png` |
| 9 | Shorts Feed Tab | PASS | Shorts vertical feed tab rendered | `test_reports/e2e_screenshots/flow_09_shorts.png` |
| 10 | User Profile Tab | PASS | Profile loaded for Web QA Engineer | `test_reports/e2e_screenshots/flow_10_profile.png` |
| 11 | Route: Live | PASS | Matched 'Go Live|No active live streams'=True | `test_reports/e2e_screenshots/flow_11_live_hub.png` |
| 12 | Route: Friends | PASS | Matched 'Your friends|Suggestions'=True | `test_reports/e2e_screenshots/flow_12_friends.png` |
| 13 | Route: Video | PASS | Matched 'Trending|Drama|Video'=True | `test_reports/e2e_screenshots/flow_13_video_feed.png` |
| 14 | Route: Market | PASS | Matched 'Marketplace|Buy|Popular Categories'=True | `test_reports/e2e_screenshots/flow_14_marketplace.png` |
| 15 | Route: Deal | PASS | Matched 'Escrow|New Deal|Connect'=True | `test_reports/e2e_screenshots/flow_15_secure_deal.png` |
| 16 | Route: Messages | PASS | Matched 'Direct Chat|MeshConnect|Locked Chats'=True | `test_reports/e2e_screenshots/flow_16_messages.png` |
| 17 | Route: Settings | PASS | Settings screen opened | `test_reports/e2e_screenshots/flow_17_settings.png` |
| 18 | Settings Dark Mode Toggle | PASS | Switched to Dark Theme | `test_reports/e2e_screenshots/flow_18_settings_dark.png` |
| 19 | Settings -> Blocked Users | PASS | Blocked Users subscreen rendered | `test_reports/e2e_screenshots/flow_19_blocked_users.png` |
| 20 | Settings Light Mode Toggle | PASS | Switched back to Light Theme | `test_reports/e2e_screenshots/flow_20_settings_light.png` |
| 21 | More Menu Sheet | PASS | App menu shortcuts sheet opened | `test_reports/e2e_screenshots/flow_21_more_menu.png` |

## 3. Runtime Error Gate
- **Console Errors:** 0
- **Uncaught Page Exceptions:** 0
- **HTTP >= 400 Responses:** 0
- **Observed Backend API / SignalR Calls:** 61
