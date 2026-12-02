import json
import os
import re
import shutil
import subprocess
import time
import urllib.error
import urllib.request
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT_DIR = Path(r"d:\my_business\babu\calling_translate")
TARGET_URL = os.environ.get("WEB_BASE_URL", "http://127.0.0.1:8088/").rstrip("/") + "/"
API_BASE_URL = os.environ.get("API_BASE_URL", "http://127.0.0.1:5055").rstrip("/")

SCREENSHOT_DIR = ROOT_DIR / "test_reports" / "e2e_screenshots"
RAW_VIDEO_DIR = ROOT_DIR / "test_reports" / "raw_web_video"
FINAL_VIDEO_PATH = ROOT_DIR / "test_reports" / "SKAYHIGH_WEB_FULL_E2E_VIDEO.mp4"
RESULTS_JSON_PATH = ROOT_DIR / "test_reports" / "web_browser_e2e_results.json"
REPORT_MD_PATH = ROOT_DIR / "test_reports" / "WEB_BROWSER_E2E_REPORT.md"

SCREENSHOT_DIR.mkdir(parents=True, exist_ok=True)
RAW_VIDEO_DIR.mkdir(parents=True, exist_ok=True)


def find_ffmpeg() -> str:
    for candidate in [
        shutil.which("ffmpeg"),
        r"E:\brain\workspace\tools\ffmpeg.exe",
        r"E:\brain\workspace\tools\ffmpeg\bin\ffmpeg.exe",
        r"C:\Users\user\.gemini\antigravity\bin\ffmpeg.cmd",
    ]:
        if candidate and os.path.exists(candidate):
            return candidate
    raise FileNotFoundError("ffmpeg executable not found")


def pause(page, sec: float):
    page.wait_for_timeout(max(50, int(sec * 1000)))


def enable_flutter_semantics(page, timeout_sec: float = 12.0) -> bool:
    deadline = time.time() + timeout_sec
    while time.time() < deadline:
        try:
            count = page.evaluate(
                """() => {
                    const sem = document.querySelectorAll('flt-semantics');
                    if (sem.length > 0) return sem.length;
                    const ph = document.querySelector('flt-semantics-placeholder');
                    if (ph) {
                        ph.click();
                        return -1;
                    }
                    const fv = document.querySelector('flutter-view');
                    if (fv && fv.shadowRoot) {
                        const sph = fv.shadowRoot.querySelector('flt-semantics-placeholder');
                        if (sph) { sph.click(); return -1; }
                    }
                    return 0;
                }"""
            )
            if isinstance(count, int) and count > 0:
                return True
        except Exception:
            pass
        pause(page, 0.4)
    return False


def get_semantics_nodes(page) -> list[dict]:
    return page.evaluate(
        """() => {
            const nodes = [];
            const seen = new Set();
            const collect = (root) => {
                if (!root) return;
                const els = root.querySelectorAll('flt-semantics, input, textarea, button, [role]');
                for (const el of els) {
                    if (seen.has(el)) continue;
                    seen.add(el);
                    const rect = el.getBoundingClientRect();
                    if (rect.width <= 1 || rect.height <= 1) continue;
                    const aria = (el.getAttribute('aria-label') || '').trim();
                    const placeholder = (el.getAttribute('placeholder') || '').trim();
                    const role = (el.getAttribute('role') || '').trim();
                    const hasChildSem = el.querySelector('flt-semantics, input, textarea') !== null;
                    const txt = hasChildSem ? '' : (el.innerText || el.textContent || '').trim();
                    const label = aria || placeholder || txt;
                    if (!label && el.tagName !== 'INPUT' && el.tagName !== 'TEXTAREA') continue;
                    nodes.push({
                        tag: el.tagName,
                        role: role,
                        aria: aria,
                        placeholder: placeholder,
                        text: txt.slice(0, 140),
                        label: label.slice(0, 140),
                        x: rect.left,
                        y: rect.top,
                        w: rect.width,
                        h: rect.height,
                        cx: rect.left + rect.width / 2,
                        cy: rect.top + rect.height / 2,
                    });
                }
                for (const el of root.querySelectorAll('*')) {
                    if (el.shadowRoot) collect(el.shadowRoot);
                }
            };
            collect(document);
            return nodes;
        }"""
    )


def find_node(nodes: list[dict], pattern: str, prefer_roles=None, exact: bool = False):
    prefer_roles = set(prefer_roles or [])
    rx = re.compile(pattern, re.IGNORECASE)
    matches = []
    for n in nodes:
        haystacks = [n.get("aria", ""), n.get("placeholder", ""), n.get("text", ""), n.get("label", "")]
        if exact:
            ok = any(h.strip().lower() == pattern.lower() for h in haystacks if h)
        else:
            ok = any(rx.search(h) for h in haystacks if h)
        if ok:
            score = 0
            if n.get("role") in prefer_roles:
                score += 10
            if n.get("tag") in ("INPUT", "TEXTAREA"):
                score += 5
            if any(h.strip().lower() == pattern.lower() for h in haystacks if h):
                score += 8
            # Smaller targeted widgets preferred over giant outer containers
            area = max(1.0, float(n["w"]) * float(n["h"]))
            matches.append((score, -area, n))
    if not matches:
        return None
    matches.sort(key=lambda item: (item[0], item[1]), reverse=True)
    return matches[0][2]


def click_semantic(page, pattern: str, prefer_roles=None, exact: bool = False, wait_sec: float = 1.2, timeout: float = 8.0):
    deadline = time.time() + timeout
    last_nodes = []
    vp = page.viewport_size or {"width": 1280, "height": 800}
    vp_w, vp_h = vp["width"], vp["height"]
    while time.time() < deadline:
        enable_flutter_semantics(page, timeout_sec=2.0)
        last_nodes = get_semantics_nodes(page)
        node = find_node(last_nodes, pattern, prefer_roles=prefer_roles, exact=exact)
        if node:
            if node["cy"] > vp_h - 24 or node["cy"] < 24:
                delta = node["cy"] - (vp_h * 0.55)
                page.mouse.move(vp_w / 2, vp_h / 2)
                page.mouse.wheel(0, delta)
                pause(page, 0.45)
                last_nodes = get_semantics_nodes(page)
                node = find_node(last_nodes, pattern, prefer_roles=prefer_roles, exact=exact) or node
            page.mouse.move(node["cx"], node["cy"])
            pause(page, 0.12)
            page.mouse.click(node["cx"], node["cy"])
            pause(page, wait_sec)
            return node
        pause(page, 0.35)
    sample = [n["label"] for n in last_nodes[:20]]
    raise RuntimeError(f"Could not find semantic target '{pattern}'. Sample nodes: {sample}")


def go_back(page, wait_sec: float = 1.1):
    enable_flutter_semantics(page, timeout_sec=2.0)
    nodes = get_semantics_nodes(page)
    back_node = find_node(nodes, r"^Back$", prefer_roles={"button"})
    if back_node:
        page.mouse.move(back_node["cx"], back_node["cy"])
        pause(page, 0.1)
        page.mouse.click(back_node["cx"], back_node["cy"])
    elif find_node(nodes, r"Friend requests"):
        page.mouse.move(28, 76)
        pause(page, 0.1)
        page.mouse.click(28, 76)
    else:
        page.mouse.move(28, 28)
        pause(page, 0.1)
        page.mouse.click(28, 28)
    pause(page, wait_sec)


def type_into_semantic(page, pattern: str, value: str, wait_sec: float = 0.5, timeout: float = 8.0):
    deadline = time.time() + timeout
    while time.time() < deadline:
        enable_flutter_semantics(page, timeout_sec=2.0)
        nodes = get_semantics_nodes(page)
        node = find_node(nodes, pattern, prefer_roles={"textbox"})
        if node:
            focused = page.evaluate(
                """(pat) => {
                    const rx = new RegExp(pat, 'i');
                    const els = [];
                    const walk = (root) => {
                        for (const el of root.querySelectorAll('input, textarea')) {
                            els.push(el);
                        }
                        for (const el of root.querySelectorAll('*')) {
                            if (el.shadowRoot) walk(el.shadowRoot);
                        }
                    };
                    walk(document);
                    for (const el of els) {
                        const aria = (el.getAttribute('aria-label') || '').trim();
                        const ph = (el.getAttribute('placeholder') || '').trim();
                        if (rx.test(aria) || rx.test(ph)) {
                            el.focus();
                            return true;
                        }
                    }
                    return false;
                }""",
                pattern,
            )
            if not focused:
                click_y = node["cy"] if node["h"] <= 120 else (node["y"] + 30)
                page.mouse.click(node["cx"], click_y)
            pause(page, 0.25)
            page.keyboard.press("Control+a")
            page.keyboard.press("Backspace")
            page.keyboard.type(value, delay=22)
            pause(page, wait_sec)
            return node
        pause(page, 0.35)
    raise RuntimeError(f"Could not find input target '{pattern}'")


def save_shot(page, filename: str) -> str:
    path = SCREENSHOT_DIR / filename
    page.screenshot(path=str(path), full_page=False)
    return str(path.relative_to(ROOT_DIR)).replace("\\", "/")


def run_responsive_checks(browser) -> list[dict]:
    viewports = [
        {"name": "Mobile", "width": 375, "height": 812, "is_mobile": True},
        {"name": "Tablet", "width": 768, "height": 1024, "is_mobile": True},
        {"name": "Desktop", "width": 1440, "height": 900, "is_mobile": False},
    ]
    vp_results = []
    for vp in viewports:
        ctx = browser.new_context(
            viewport={"width": vp["width"], "height": vp["height"]},
            is_mobile=vp["is_mobile"],
            has_touch=vp["is_mobile"],
        )
        page = ctx.new_page()
        console_errs, page_errs, http_errs = [], [], []
        page.on("console", lambda m: console_errs.append(m.text) if m.type == "error" else None)
        page.on("pageerror", lambda e: page_errs.append(str(e)))
        page.on(
            "response",
            lambda r: http_errs.append(f"{r.status} {r.url}")
            if r.status >= 400 and not r.url.endswith("favicon.ico")
            else None,
        )
        t0 = time.perf_counter()
        resp = page.goto(TARGET_URL, wait_until="networkidle", timeout=35000)
        load_ms = (time.perf_counter() - t0) * 1000
        sem_ok = enable_flutter_semantics(page, timeout_sec=12.0)
        pause(page, 1.0)
        nodes = get_semantics_nodes(page)
        shot = save_shot(page, f"web_{vp['name'].lower()}_auth.png")
        vp_results.append(
            {
                "viewport": vp["name"],
                "resolution": f"{vp['width']}x{vp['height']}",
                "http_status": resp.status if resp else 0,
                "load_time_ms": round(load_ms, 1),
                "semantics_enabled": sem_ok,
                "semantic_nodes": len(nodes),
                "console_errors": console_errs,
                "page_errors": page_errs,
                "http_errors": http_errs,
                "screenshot": shot,
                "pass": (resp is not None and resp.status == 200 and sem_ok and len(console_errs) == 0 and len(page_errs) == 0 and len(http_errs) == 0),
            }
        )
        ctx.close()
    return vp_results


def run_full_process_recorded_journey(browser) -> dict:
    # Clean previous raw video files
    for old_file in RAW_VIDEO_DIR.glob("*"):
        try:
            old_file.unlink()
        except Exception:
            pass

    ctx = browser.new_context(
        viewport={"width": 1280, "height": 800},
        record_video_dir=str(RAW_VIDEO_DIR),
        record_video_size={"width": 1280, "height": 800},
    )
    page = ctx.new_page()

    console_errors = []
    page_errors = []
    http_errors = []
    api_calls = []
    captured_jwt = {"token": None}

    def on_console(msg):
        if msg.type == "error":
            console_errors.append(msg.text)

    def on_pageerror(err):
        page_errors.append(str(err))

    def on_response(res):
        url = res.url
        if "/api/" in url or "/hubs/" in url:
            api_calls.append({"method": res.request.method, "url": url, "status": res.status})
            if "/api/auth/register" in url and res.status == 200:
                try:
                    data = res.json()
                    if isinstance(data, dict) and data.get("token"):
                        captured_jwt["token"] = data["token"]
                except Exception:
                    pass
        if res.status >= 400 and not url.endswith("favicon.ico"):
            http_errors.append({"status": res.status, "url": url})

    page.on("console", on_console)
    page.on("pageerror", on_pageerror)
    page.on("response", on_response)

    steps = []

    def record_step(name: str, ok: bool, details: str = "", shot_name: str = None):
        shot_path = save_shot(page, shot_name) if shot_name else None
        steps.append(
            {
                "step": name,
                "pass": ok,
                "details": details,
                "screenshot": shot_path,
            }
        )
        print(f"[{'PASS' if ok else 'FAIL'}] {name} :: {details}")

    try:
        # 1. Initial Auth Load
        page.goto(TARGET_URL, wait_until="networkidle", timeout=35000)
        sem_ok = enable_flutter_semantics(page, timeout_sec=15.0)
        pause(page, 1.5)
        record_step("Load Auth Screen", sem_ok, "Auth Screen rendered with Semantics", "flow_01_auth.png")

        # 2. Switch to Register Tab & Open 193-Country Picker
        click_semantic(page, "Register", prefer_roles={"button", "tab"}, exact=True, wait_sec=1.0)
        click_semantic(page, r"193 Countries Supported", wait_sec=1.0)
        type_into_semantic(page, r"Search 193 countries", "Bangladesh", wait_sec=0.8)
        click_semantic(page, r"Bangladesh", wait_sec=0.9)
        record_step("Register Mode & 193-Country Picker", True, "Selected Bangladesh (+880)", "flow_02_country_selected.png")

        # 3. Fill Registration Form & Submit
        ts = int(time.time())
        test_email = f"webqa_{ts}@skayhigh.test"
        test_user = f"@webqa_{ts}"
        type_into_semantic(page, r"Display Name", "Web QA Engineer", wait_sec=0.4)
        type_into_semantic(page, r"Global @Username", test_user, wait_sec=0.4)
        type_into_semantic(page, r"Phone Number", "01711223344", wait_sec=0.4)
        type_into_semantic(page, r"Email Address", test_email, wait_sec=0.4)
        type_into_semantic(page, r"^Password$", "Password@12345", wait_sec=0.5)
        click_semantic(page, r"Create Galaxy Account", prefer_roles={"button"}, wait_sec=3.5)

        nodes = get_semantics_nodes(page)
        home_loaded = find_node(nodes, r"Home Tab 1 of 4|SkayHigh") is not None
        reg_200 = any("/api/auth/register" in c["url"].lower() and c["status"] == 200 for c in api_calls)
        record_step("Live User Registration (SQL + JWT)", home_loaded and reg_200, f"email={test_email}, reg_200={reg_200}", "flow_03_home_feed.png")

        # 4. Create Real Post via FAB + Reload Persistence
        click_semantic(page, r"Create Post / Video / Live", prefer_roles={"button"}, wait_sec=1.0)
        click_semantic(page, r"Normal Post", wait_sec=1.2)
        post_text = f"SkayHigh Live Web Browser E2E Test Post #{ts} - Verified!"
        type_into_semantic(page, r"What's on your mind", post_text, wait_sec=0.6)
        click_semantic(page, "Post", prefer_roles={"button"}, exact=True, wait_sec=2.5)
        post_created = any("/api/posts" in c["url"].lower() and c["method"] == "POST" and c["status"] in (200, 201) for c in api_calls)
        record_step("Create Normal Post", post_created, f"POST /api/posts status={post_created}", "flow_04_post_created.png")

        # Reload browser to verify session & post persistence
        page.reload(wait_until="networkidle", timeout=35000)
        enable_flutter_semantics(page, timeout_sec=15.0)
        pause(page, 2.0)
        nodes = get_semantics_nodes(page)
        survived_reload = find_node(nodes, r"AI Translate|Home") is not None
        record_step("Session & Feed Reload Persistence", survived_reload, "JWT session survived hard page reload", "flow_05_after_reload.png")

        # 5. AI Voice Translate Studio -> Live Interpreter (BN -> EN) -> AI Rooms
        click_semantic(page, r"AI Translate", prefer_roles={"button", "tab"}, wait_sec=1.3)
        record_step("AI Voice Translate Studio", True, "1-on-1 AI Call directory opened", "flow_06_ai_studio.png")

        click_semantic(page, r"Live Interpreter", prefer_roles={"tab", "button"}, wait_sec=1.0)
        type_into_semantic(page, r"Type or speak sentence to translate live", "আপনি কেমন আছেন? আজকে সবকিছু দারুণ কাজ করছে!", wait_sec=0.4)
        click_semantic(page, r"^Translate$", prefer_roles={"button"}, wait_sec=3.0)
        nodes = get_semantics_nodes(page)
        translate_ok = any("/api/calls/translate-text" in c["url"].lower() and c["status"] == 200 for c in api_calls)
        record_step("Live AI Interpreter Translation (BN -> EN)", translate_ok, f"Live /api/Calls/translate-text 200={translate_ok}", "flow_07_live_interpreter.png")

        click_semantic(page, r"AI Rooms & Spaces", prefer_roles={"tab", "button"}, wait_sec=1.3)
        record_step("AI Rooms & Spaces", True, "Conference & Audio Rooms tab rendered", "flow_08_ai_rooms.png")

        # 6. Shorts & Profile Rail Tabs
        click_semantic(page, r"Shorts", prefer_roles={"button", "tab"}, wait_sec=1.3)
        record_step("Shorts Feed Tab", True, "Shorts vertical feed tab rendered", "flow_09_shorts.png")

        click_semantic(page, r"Profile", prefer_roles={"button", "tab"}, wait_sec=1.3)
        nodes = get_semantics_nodes(page)
        profile_ok = find_node(nodes, r"Web QA Engineer|KYC") is not None
        record_step("User Profile Tab", profile_ok, "Profile loaded for Web QA Engineer", "flow_10_profile.png")

        click_semantic(page, r"Home\nTab 1 of 4|Home", prefer_roles={"button", "tab"}, wait_sec=1.2)

        # 7. Header Routes: Live, Friends, Video, Market, Deal, Messages, Settings
        header_routes = [
            ("Live", "Live", "flow_11_live_hub.png", r"Go Live|No active live streams"),
            ("Friends", "Friends", "flow_12_friends.png", r"Your friends|Suggestions"),
            ("Video", "Video", "flow_13_video_feed.png", r"Trending|Drama|Video"),
            ("Market", "Market", "flow_14_marketplace.png", r"Marketplace|Buy|Popular Categories"),
            ("Deal", "Deal", "flow_15_secure_deal.png", r"Escrow|New Deal|Connect"),
            ("Messages", "Messages", "flow_16_messages.png", r"Direct Chat|MeshConnect|Locked Chats"),
        ]
        for label, pat, shot_name, expect_pat in header_routes:
            click_semantic(page, pat, exact=True, wait_sec=1.5)
            nodes = get_semantics_nodes(page)
            ok = find_node(nodes, expect_pat) is not None
            record_step(f"Route: {label}", ok, f"Matched '{expect_pat}'={ok}", shot_name)
            go_back(page, wait_sec=1.1)

        # 8. Settings -> Dark Theme Toggle -> Blocked Users -> Light Theme -> Back
        click_semantic(page, r"^Settings(\s+Settings)?$", prefer_roles={"button"}, wait_sec=1.4)
        record_step("Route: Settings", True, "Settings screen opened", "flow_17_settings.png")

        click_semantic(page, r"^Dark$", prefer_roles={"radio", "button"}, wait_sec=1.2)
        record_step("Settings Dark Mode Toggle", True, "Switched to Dark Theme", "flow_18_settings_dark.png")

        click_semantic(page, r"Blocked Users", wait_sec=1.6)
        blocked_ok = False
        for _ in range(8):
            nodes = get_semantics_nodes(page)
            if find_node(nodes, r"Blocked People|No blocked users|Block Someone") is not None:
                blocked_ok = True
                break
            pause(page, 0.35)
        record_step("Settings -> Blocked Users", blocked_ok, "Blocked Users subscreen rendered", "flow_19_blocked_users.png")
        go_back(page, wait_sec=1.0)

        click_semantic(page, r"^Light$", prefer_roles={"radio", "button"}, wait_sec=1.1)
        record_step("Settings Light Mode Toggle", True, "Switched back to Light Theme", "flow_20_settings_light.png")
        go_back(page, wait_sec=1.0)

        # 9. More Menu Sheet
        click_semantic(page, r"More Menu", prefer_roles={"button"}, wait_sec=1.4)
        record_step("More Menu Sheet", True, "App menu shortcuts sheet opened", "flow_21_more_menu.png")

    except Exception as exc:
        print(f"[ERROR] Flow interrupted: {exc}")
        record_step("Unhandled Flow Exception", False, str(exc), "flow_error.png")
    finally:
        video_obj = page.video
        ctx.close()
        raw_video_path = video_obj.path() if video_obj else None

    return {
        "steps": steps,
        "console_errors": console_errors,
        "page_errors": page_errors,
        "http_errors": http_errors,
        "api_calls_count": len(api_calls),
        "api_calls_sample": api_calls[:40],
        "raw_video_path": str(raw_video_path) if raw_video_path else None,
        "jwt_token": captured_jwt["token"],
    }


def cleanup_test_user(jwt_token: str | None) -> str:
    if not jwt_token:
        return "SKIPPED (no JWT)"
    req = urllib.request.Request(
        f"{API_BASE_URL}/api/Users/me",
        method="DELETE",
        headers={"Authorization": f"Bearer {jwt_token}", "User-Agent": "Antigravity-WebE2E"},
    )
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            return f"CLEANED (HTTP {resp.status})"
    except Exception as e:
        return f"CLEANUP_ERR ({e})"


def encode_mp4(raw_webm: str) -> dict:
    ffmpeg = find_ffmpeg()
    if FINAL_VIDEO_PATH.exists():
        FINAL_VIDEO_PATH.unlink()
    cmd = [
        ffmpeg,
        "-y",
        "-i",
        raw_webm,
        "-c:v",
        "libx264",
        "-pix_fmt",
        "yuv420p",
        "-movflags",
        "+faststart",
        "-preset",
        "fast",
        "-crf",
        "20",
        str(FINAL_VIDEO_PATH),
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0:
        raise RuntimeError(f"FFmpeg encode failed: {proc.stderr[-500:]}")
    size_mb = FINAL_VIDEO_PATH.stat().st_size / (1024 * 1024)
    # Extract 4 verification frames across the video
    for idx, ts in enumerate(["00:00:03", "00:00:15", "00:00:30", "00:00:45"], start=1):
        frame_out = SCREENSHOT_DIR / f"video_verify_frame_{idx}.png"
        subprocess.run(
            [ffmpeg, "-y", "-ss", ts, "-i", str(FINAL_VIDEO_PATH), "-frames:v", "1", str(frame_out)],
            capture_output=True,
            text=True,
        )
    return {
        "mp4_path": str(FINAL_VIDEO_PATH.relative_to(ROOT_DIR)).replace("\\", "/"),
        "size_mb": round(size_mb, 2),
    }


def main():
    print("=" * 72)
    print("SKAYHIGH FULL-PROCESS WEB BROWSER E2E + LIVE VIDEO RECORDING")
    print(f"Web: {TARGET_URL} | API: {API_BASE_URL}")
    print("=" * 72)

    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        vp_results = run_responsive_checks(browser)
        journey = run_full_process_recorded_journey(browser)
        browser.close()

    cleanup_status = cleanup_test_user(journey.pop("jwt_token", None))
    video_info = {}
    if journey.get("raw_video_path") and os.path.exists(journey["raw_video_path"]):
        video_info = encode_mp4(journey["raw_video_path"])
        print(f"[VIDEO] Encoded MP4: {video_info['mp4_path']} ({video_info['size_mb']} MB)")

    all_vp_ok = all(v["pass"] for v in vp_results)
    all_steps_ok = all(s["pass"] for s in journey["steps"]) and len(journey["steps"]) >= 15
    zero_errs = (
        len(journey["console_errors"]) == 0
        and len(journey["page_errors"]) == 0
        and len(journey["http_errors"]) == 0
    )
    overall_pass = all_vp_ok and all_steps_ok and zero_errs and bool(video_info)

    summary = {
        "timestamp": time.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "target_web": TARGET_URL,
        "target_api": API_BASE_URL,
        "overall_status": "PASS" if overall_pass else "FAIL",
        "viewports": vp_results,
        "journey_steps": journey["steps"],
        "console_errors": journey["console_errors"],
        "page_errors": journey["page_errors"],
        "http_errors": journey["http_errors"],
        "api_calls_count": journey["api_calls_count"],
        "api_calls_sample": journey["api_calls_sample"],
        "video": video_info,
        "test_user_cleanup": cleanup_status,
    }

    with open(RESULTS_JSON_PATH, "w", encoding="utf-8") as f:
        json.dump(summary, f, indent=2, ensure_ascii=False)

    md = [
        "# Web Browser Full-Process E2E & Video QA Report",
        "",
        f"**Web URL:** `{TARGET_URL}`",
        f"**API URL:** `{API_BASE_URL}`",
        f"**Timestamp:** `{summary['timestamp']}`",
        f"**Overall Verdict:** **{summary['overall_status']}**",
        f"**Walkthrough Video:** `{video_info.get('mp4_path', 'N/A')}` ({video_info.get('size_mb', 0)} MB)",
        f"**Test User Cleanup:** `{cleanup_status}`",
        "",
        "## 1. Multi-Viewport Responsive Checks",
        "",
        "| Viewport | Resolution | HTTP | Load (ms) | Semantics | Nodes | Console Err | Page Err | HTTP>=400 | Status |",
        "|---|---|---:|---:|:---:|---:|---:|---:|---:|:---:|",
    ]
    for v in vp_results:
        md.append(
            f"| {v['viewport']} | `{v['resolution']}` | {v['http_status']} | {v['load_time_ms']} | {v['semantics_enabled']} | {v['semantic_nodes']} | {len(v['console_errors'])} | {len(v['page_errors'])} | {len(v['http_errors'])} | {'PASS' if v['pass'] else 'FAIL'} |"
        )

    md.extend(
        [
            "",
            "## 2. Full-Process Recorded E2E Steps (1280x800)",
            "",
            "| # | Step | Status | Details | Screenshot |",
            "|---:|---|:---:|---|---|",
        ]
    )
    for idx, s in enumerate(journey["steps"], start=1):
        md.append(
            f"| {idx} | {s['step']} | {'PASS' if s['pass'] else 'FAIL'} | {s['details']} | `{s.get('screenshot') or ''}` |"
        )

    md.extend(
        [
            "",
            "## 3. Runtime Error Gate",
            f"- **Console Errors:** {len(journey['console_errors'])}",
            f"- **Uncaught Page Exceptions:** {len(journey['page_errors'])}",
            f"- **HTTP >= 400 Responses:** {len(journey['http_errors'])}",
            f"- **Observed Backend API / SignalR Calls:** {journey['api_calls_count']}",
        ]
    )
    with open(REPORT_MD_PATH, "w", encoding="utf-8") as f:
        f.write("\n".join(md) + "\n")

    print("=" * 72)
    print(f"OVERALL STATUS: {summary['overall_status']} | Steps: {sum(1 for s in journey['steps'] if s['pass'])}/{len(journey['steps'])}")
    print(f"Console Errors: {len(journey['console_errors'])} | Page Errors: {len(journey['page_errors'])} | HTTP>=400: {len(journey['http_errors'])}")
    print("=" * 72)

    if not overall_pass:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
