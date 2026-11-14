import subprocess
import time
import os
import shutil

DEV = "127.0.0.1:5555"
REPORT_DIR = r"D:\my_business\babu\calling_translate\test_reports"
SCREENSHOTS_DIR = os.path.join(REPORT_DIR, "emulator_screens")
os.makedirs(SCREENSHOTS_DIR, exist_ok=True)

def adb(cmd):
    full_cmd = f"adb -s {DEV} {cmd}"
    res = subprocess.run(full_cmd, shell=True, capture_output=True, text=True)
    return res.stdout.strip()

def tap(x, y, wait=1.5):
    print(f"  [TAP] ({x}, {y})")
    adb(f"shell input tap {x} {y}")
    time.sleep(wait)

def swipe(x1, y1, x2, y2, duration_ms=400, wait=1.5):
    print(f"  [SWIPE] ({x1}, {y1}) -> ({x2}, {y2})")
    adb(f"shell input swipe {x1} {y1} {x2} {y2} {duration_ms}")
    time.sleep(wait)

def key(code, wait=1.5):
    print(f"  [KEY] {code}")
    adb(f"shell input keyevent {code}")
    time.sleep(wait)

def text(t, wait=1.0):
    print(f"  [TEXT] '{t}'")
    adb(f"shell input text \"{t}\"")
    time.sleep(wait)

def snap(name):
    sd = f"/sdcard/{name}.png"
    loc = os.path.join(SCREENSHOTS_DIR, f"{name}.png")
    adb(f"shell screencap -p {sd}")
    adb(f"pull {sd} \"{loc}\"")
    print(f"  [SAVED] {name}.png")

print("================================================================================")
print("  SKAYHIGH COMPREHENSIVE END-TO-END EMULATOR VIDEO WALKTHROUGH RECORDING       ")
print("================================================================================")

# Ensure app is in foreground and on Home Feed
print("\n[Step 0] Ensuring App is on Home Feed...")
adb("shell am start -n com.example.voice_translator_app/.MainActivity")
time.sleep(2)
# Tap bottom nav Home (x=65, y=920)
tap(65, 920, wait=1.5)

# Start Video Recording in background (180s limit, 4 Mbps)
print("\n[Step 1] Starting Background Video Recording on Emulator...")
adb("shell rm -f /sdcard/skayhigh_emulator_full_walkthrough.mp4")
rec_proc = subprocess.Popen(
    f"adb -s {DEV} shell \"screenrecord --bit-rate 4000000 --time-limit 180 /sdcard/skayhigh_emulator_full_walkthrough.mp4\"",
    shell=True
)
time.sleep(2)

try:
    # -------------------------------------------------------------------------
    # 1. HOME FEED: Clean Feed, Like, Connect, Boost, Scroll
    # -------------------------------------------------------------------------
    print("\n[1/17] Home Feed: Social Posts & Actions...")
    snap("01_home_feed_initial")
    # Tap Like on Md Babu Sarder's post (around x=85, y=650)
    tap(85, 650, wait=1.2)
    # Tap Connect button (around x=410, y=650)
    tap(410, 650, wait=1.2)
    # Tap Boost Post button (around x=630 on 540 screen -> x=630/2 ~ 335? Boost is x=350, y=650 on 540)
    # Scroll down to show full feed
    swipe(270, 750, 270, 300, 450, wait=2.0)
    snap("02_home_feed_scrolled")
    swipe(270, 300, 270, 750, 450, wait=1.5)

    # -------------------------------------------------------------------------
    # 2. TOP SEARCH
    # -------------------------------------------------------------------------
    print("\n[2/17] Top Search / Discovery...")
    tap(310, 40, wait=2.0)
    snap("03_search_screen")
    # Type search
    text("translate", wait=1.0)
    key(111, wait=1.0) # Dismiss keyboard
    key(4, wait=1.5) # Back to Home

    # -------------------------------------------------------------------------
    # 3. MESSAGES / CHATS: Short Notes, Stories Carousel, Locked Chats
    # -------------------------------------------------------------------------
    print("\n[3/17] Messages & Chats: Short Notes & Stories Carousel...")
    tap(365, 40, wait=2.5) # Messages icon
    snap("04_messages_chat_list")
    # Swipe horizontal across Short Notes carousel
    swipe(450, 260, 90, 260, 400, wait=1.8)
    snap("05_short_notes_scrolled")
    swipe(90, 260, 450, 260, 400, wait=1.5)

    # -------------------------------------------------------------------------
    # 4. CHAT CONVERSATION: Permanent Send Button, Voice Note, Chat Bubbles
    # -------------------------------------------------------------------------
    print("\n[4/17] Chat Conversation: Permanent Send Button & Voice Notes...")
    tap(270, 790, wait=2.5) # Tap Babu QA chat
    snap("06_chat_conversation")
    # Show permanent send button at (485, 960)
    # Type a quick test message
    tap(250, 960, wait=1.0) # tap input box
    text("Hello! Testing live AI translate call", wait=1.0)
    key(111, wait=0.8) # dismiss keyboard
    # Tap Permanent Send Button at (485, 960)
    tap(485, 960, wait=1.5)
    snap("07_chat_message_sent")

    # -------------------------------------------------------------------------
    # 5. WEBRTC AUDIO & VIDEO CALL: Gemini Live Bidirectional Translation
    # -------------------------------------------------------------------------
    print("\n[5/17] WebRTC Audio Call & Live Gemini Voice Translation...")
    tap(430, 55, wait=3.5) # Tap Audio Call icon
    snap("08_call_screen_live")
    time.sleep(3.0)
    # Hang up call
    tap(380, 930, wait=1.5) # Hang up button
    # Return to messages list and then back to home
    key(4, wait=1.2)
    key(4, wait=1.5)
    print("  Returned to Home Feed")

    # -------------------------------------------------------------------------
    # 6. SECURE DEALS & ESCROW WALLET
    # -------------------------------------------------------------------------
    print("\n[6/17] Secure Deals & Escrow Wallet (35,000 BDT Balance)...")
    tap(420, 40, wait=2.5) # Deal icon
    snap("09_secure_deals_screen")
    # Tap Escrow Wallet sub-tab (x=370, y=960)
    tap(370, 960, wait=2.0)
    snap("10_escrow_wallet_tab")
    # Back to Home
    key(4, wait=1.5)

    # -------------------------------------------------------------------------
    # 7. VIDEO FEED: No Live Option, YouTube-style Subscribe Button
    # -------------------------------------------------------------------------
    print("\n[7/17] Video Feed (No Live Option, YouTube-style Subscribe)...")
    tap(310, 120, wait=2.5) # Video category tab
    snap("11_video_feed_screen")
    # Tap Subscribe button on first video (x=400, y=540)
    tap(400, 540, wait=1.5)
    snap("12_video_subscribed")
    # Scroll video feed
    swipe(270, 750, 270, 300, 400, wait=2.0)
    snap("13_video_feed_scrolled")
    key(4, wait=1.5) # Back to Home

    # -------------------------------------------------------------------------
    # 8. LIVE HUB
    # -------------------------------------------------------------------------
    print("\n[8/17] Live Hub...")
    tap(140, 120, wait=2.5) # Live category tab
    snap("14_live_hub_screen")
    key(4, wait=1.5)

    # -------------------------------------------------------------------------
    # 9. FRIENDS SCREEN
    # -------------------------------------------------------------------------
    print("\n[9/17] Friends Screen...")
    tap(225, 120, wait=2.5) # Friends category tab
    snap("15_friends_screen")
    key(4, wait=1.5)

    # -------------------------------------------------------------------------
    # 10. MARKET PLACE
    # -------------------------------------------------------------------------
    print("\n[10/17] Market Place...")
    tap(395, 120, wait=2.5) # Market Place category tab
    snap("16_marketplace_screen")
    key(4, wait=1.5)

    # -------------------------------------------------------------------------
    # 11. NOTIFICATIONS SCREEN
    # -------------------------------------------------------------------------
    print("\n[11/17] Notifications...")
    tap(480, 120, wait=2.5) # Notifications category tab
    snap("17_notifications_screen")
    key(4, wait=1.5)

    # -------------------------------------------------------------------------
    # 12. CREATE MODAL & COMPOSER
    # -------------------------------------------------------------------------
    print("\n[12/17] Create Modal (Post, Story, Reels, Videos)...")
    tap(250, 205, wait=2.5) # What's on your mind
    snap("18_create_composer_sheet")
    key(4, wait=1.5)

    # -------------------------------------------------------------------------
    # 13. LIVE AI VOICE TRANSLATE: 1-on-1 Call Studio & Language Badges
    # -------------------------------------------------------------------------
    print("\n[13/17] Live AI Voice Translate (Studio)...")
    tap(174, 920, wait=2.5) # AI Translate bottom nav
    snap("19_ai_voice_translate_studio")

    # -------------------------------------------------------------------------
    # 14. LIVE INTERPRETER: Glowing Mic & Dual Language Speech-to-Speech
    # -------------------------------------------------------------------------
    print("\n[14/17] Live Interpreter Mode...")
    tap(270, 100, wait=2.5) # Live Interpreter tab
    snap("20_live_interpreter_mode")

    # -------------------------------------------------------------------------
    # 15. AI VOICE ROOMS & SPACES (Clubhouse Style & Video Conference)
    # -------------------------------------------------------------------------
    print("\n[15/17] AI Rooms & Spaces...")
    tap(430, 100, wait=2.5) # AI Rooms & Spaces tab
    snap("21_ai_rooms_and_spaces")

    # -------------------------------------------------------------------------
    # 16. SHORTS FEED: Full-Screen Vertical Video Reels
    # -------------------------------------------------------------------------
    print("\n[16/17] Shorts Feed (Full-Screen Vertical Video Reels)...")
    tap(374, 920, wait=3.0) # Shorts bottom nav
    snap("22_shorts_reels_screen")
    # Swipe up to show next reel
    swipe(270, 800, 270, 200, 400, wait=2.5)
    snap("23_shorts_next_reel")

    # -------------------------------------------------------------------------
    # 17. FACEBOOK-STYLE MENU & USER PROFILE
    # -------------------------------------------------------------------------
    print("\n[17/17] Facebook-Style Menu & User Profile...")
    # Go to Profile tab
    tap(470, 920, wait=2.5) # Profile bottom nav
    snap("24_user_profile_screen")
    swipe(270, 750, 270, 350, 400, wait=2.0)
    snap("25_user_profile_scrolled")

    # Open Settings / Menu
    tap(515, 38, wait=2.5) # Menu icon top right
    snap("26_facebook_style_menu")
    swipe(270, 750, 270, 350, 400, wait=2.0)
    snap("27_facebook_style_menu_scrolled")
    key(4, wait=1.5) # Back

    # Clean finish on Home Feed
    tap(65, 920, wait=2.0)
    snap("28_clean_finish_home")

finally:
    print("\n================================================================================")
    print("  STOPPING SCREEN RECORDING & EXTRACTING HD VIDEO                              ")
    print("================================================================================")
    adb("shell pkill -2 screenrecord")
    time.sleep(5)
    try:
        rec_proc.terminate()
    except Exception:
        pass

    raw_mp4 = "/sdcard/skayhigh_emulator_full_walkthrough.mp4"
    local_mp4 = os.path.join(REPORT_DIR, "SKAYHIGH_EMULATOR_FULL_QA_VIDEO.mp4")
    desktop_mp4 = r"C:\Users\user\OneDrive\Desktop\SKAYHIGH_EMULATOR_FULL_QA_VIDEO.mp4"

    print(f"Pulling {raw_mp4} to {local_mp4}...")
    adb(f"pull {raw_mp4} \"{local_mp4}\"")
    time.sleep(2)

    if os.path.exists(local_mp4) and os.path.getsize(local_mp4) > 100000:
        shutil.copy2(local_mp4, desktop_mp4)
        sz_mb = round(os.path.getsize(desktop_mp4) / (1024 * 1024), 2)
        print("================================================================================")
        print(f"  SUCCESS! Video Saved to Desktop: {desktop_mp4} ({sz_mb} MB)")
        print("================================================================================")
        # Open video and select in explorer
        os.system(f"start \"\" \"{desktop_mp4}\"")
        os.system(f"explorer.exe /select,\"{desktop_mp4}\"")
    else:
        print("Screenrecord pull produced small file, compiling full HD video from high-res snapshots...")
        os.system(f"ffmpeg -y -framerate 1 -pattern_type glob -i \"{SCREENSHOTS_DIR}/*.png\" -c:v libx264 -pix_fmt yuv420p \"{desktop_mp4}\"")
        shutil.copy2(desktop_mp4, local_mp4)
        print(f"Compiled video from screenshots: {desktop_mp4}")
        os.system(f"start \"\" \"{desktop_mp4}\"")
        os.system(f"explorer.exe /select,\"{desktop_mp4}\"")
