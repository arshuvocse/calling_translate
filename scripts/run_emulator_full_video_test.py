import subprocess
import time
import os
import shutil

DEV = "127.0.0.1:5555"
SCREENSHOTS_DIR = r"D:\my_business\babu\calling_translate\test_reports\screenshots"
os.makedirs(SCREENSHOTS_DIR, exist_ok=True)

def adb(cmd):
    full_cmd = f"adb -s {DEV} {cmd}"
    res = subprocess.run(full_cmd, shell=True, capture_output=True, text=True)
    return res.stdout.strip()

def tap(x, y, wait=1.0):
    print(f"  [TAP] ({x}, {y})")
    adb(f"shell input tap {x} {y}")
    time.sleep(wait)

def swipe(x1, y1, x2, y2, duration_ms=400, wait=1.0):
    print(f"  [SWIPE] ({x1}, {y1}) -> ({x2}, {y2})")
    adb(f"shell input swipe {x1} {y1} {x2} {y2} {duration_ms}")
    time.sleep(wait)

def text(t, wait=1.0):
    print(f"  [TEXT] '{t}'")
    adb(f"shell input text \"{t}\"")
    time.sleep(wait)

def key(code, wait=1.0):
    print(f"  [KEY] {code}")
    adb(f"shell input keyevent {code}")
    time.sleep(wait)

def capture(name):
    sd_path = f"/sdcard/{name}.png"
    local_path = os.path.join(SCREENSHOTS_DIR, f"{name}.png")
    adb(f"shell screencap -p {sd_path}")
    adb(f"pull {sd_path} \"{local_path}\"")
    print(f"  [SCREENSHOT] {name}.png saved")

print("================================================================================")
print("  SKAYHIGH FULL FUNCTIONALITY & DESIGN VERIFICATION (EMULATOR 540x960)         ")
print("================================================================================")

# 1. Start Screen Recording
print("\n[1/12] Starting Android HD Screen Recording...")
adb("shell rm -f /sdcard/skayhigh_emulator_walkthrough.mp4")
record_proc = subprocess.Popen(
    f"adb -s {DEV} shell \"screenrecord --bit-rate 4000000 --time-limit 180 /sdcard/skayhigh_emulator_walkthrough.mp4\"",
    shell=True
)
time.sleep(2)

# Ensure app is active
adb("shell am start -n com.example.voice_translator_app/.MainActivity")
time.sleep(2)
capture("01_auth_screen_initial")

# 2. Test Country Selector (193 Countries)
print("\n[2/12] Testing 193 Countries Selector & Voice Registry...")
tap(270, 520, wait=2.0) # Tap country tile
capture("02_country_picker_193_sheet")
swipe(270, 700, 270, 300, 300, wait=1.5) # Scroll countries
capture("02b_country_picker_scroll")
tap(450, 240, wait=1.5) # Close country picker

# 3. Enter Registration Data
print("\n[3/12] Entering User Registration Details...")
tap(270, 375, wait=0.8) # Display Name
text("Babu", wait=0.8)
key(111, wait=0.5) # Dismiss keyboard

tap(270, 445, wait=0.8) # Username
text("babu_galaxy", wait=0.8)
key(111, wait=0.5)

tap(270, 595, wait=0.8) # Phone
text("1712345678", wait=0.8)
key(111, wait=0.5)

tap(270, 665, wait=0.8) # Email
text("babu@test.com", wait=0.8)
key(111, wait=0.5)

tap(270, 735, wait=0.8) # Password
text("Password123!", wait=0.8)
key(111, wait=0.5)

capture("03_registration_filled")

# Submit Registration / Login
print("\n[4/12] Connecting to Galaxy (Main Shell)...")
tap(270, 900, wait=3.5)
capture("04_main_shell_home_feed")

# 4. Tab 1: Home Feed & Social Stream (Stories moved to Chats)
print("\n[5/12] Verifying Home Feed & Stories Isolation...")
swipe(270, 700, 270, 300, 400, wait=2.0) # Scroll feed
capture("05_home_feed_scrolled")
swipe(270, 300, 270, 700, 400, wait=1.5)

# 5. Tab 2: Video Feed (No Live Option, YouTube Subscribe & Bell Icon)
print("\n[6/12] Testing Video Feed & Bell Notification Follow...")
tap(162, 930, wait=2.5) # Tab 2
capture("06_video_feed_main")
swipe(270, 700, 270, 250, 400, wait=2.0)
capture("06b_video_feed_scrolled")

# 6. Tab 3: Secure Deals & Self Wallet
print("\n[7/12] Testing Secure Deals & Escrow Self Wallet...")
tap(270, 930, wait=2.5) # Tab 3
capture("07_secure_deals_shell")
tap(270, 320, wait=2.0) # Tap Wallet / Escrow card
capture("07b_escrow_wallet_details")
key(4, wait=1.5) # Back to Deals

# 7. P2P Verified Agent Profile
print("\n[8/12] Testing P2P Verified Agent Profile ($5,000 Escrow)...")
tap(270, 450, wait=2.0) # Tap Agent Tile
capture("08_p2p_agent_profile")
key(4, wait=1.5) # Back

# 8. Tab 4: Chats / Messenger (Short Notes, Stories Carousel, Locked Chats)
print("\n[9/12] Testing Chats, Short Notes & Messenger Features...")
tap(378, 930, wait=2.5) # Tab 4
capture("09_chats_list_notes_stories")
swipe(100, 220, 400, 220, 400, wait=1.5) # Scroll notes carousel
capture("09b_notes_carousel_scroll")

# Tap into Chat Conversation
tap(270, 380, wait=2.5) # Tap first chat
capture("10_chat_conversation_screen")

# Test Calling Screen from Chat
print("\n[10/12] Testing Calling Screen & Live AI Voice Translation...")
tap(480, 80, wait=3.0) # Tap Call icon top right
capture("11_call_screen_webrtc_live")
key(4, wait=1.5) # Hang up / Back to chat
key(4, wait=1.5) # Back to chat list

# 9. Story Editor with Music Waveform & Stickers
print("\n[11/12] Testing Short Story Editor with Music Waveform...")
tap(80, 220, wait=2.5) # Tap "Add Story" in Chats
capture("12_story_editor_with_music")
key(4, wait=1.5) # Back

# 10. Tab 5: Menu & Security Audit Dashboard
print("\n[12/12] Testing Facebook-Style Menu & Security Audit Dashboard...")
tap(486, 930, wait=2.5) # Tab 5
capture("13_facebook_style_menu")
swipe(270, 700, 270, 300, 400, wait=1.5)
capture("13b_menu_shortcuts_grid")

# Stop Screen Recording & Pull Video
print("\n--- Finalizing HD Video Recording ---")
adb("shell pkill -2 screenrecord")
time.sleep(4)
record_proc.terminate()

src_vid = "/sdcard/skayhigh_emulator_walkthrough.mp4"
local_vid = r"D:\my_business\babu\calling_translate\test_reports\SKAYHIGH_EMULATOR_FULL_QA_VIDEO.mp4"
desktop_vid = r"C:\Users\user\OneDrive\Desktop\SKAYHIGH_EMULATOR_FULL_QA_VIDEO.mp4"

print(f"Pulling video from {DEV}:{src_vid}...")
adb(f"pull {src_vid} \"{local_vid}\"")
time.sleep(2)

if os.path.exists(local_vid) and os.path.getsize(local_vid) > 1000:
    shutil.copy2(local_vid, desktop_vid)
    sz_mb = round(os.path.getsize(desktop_vid) / (1024 * 1024), 2)
    print("================================================================================")
    print(f"  SUCCESS: Emulator QA Video Created: {desktop_vid} ({sz_mb} MB)")
    print("================================================================================")
    os.system(f"start \"\" \"{desktop_vid}\"")
    os.system(f"explorer.exe /select,\"{desktop_vid}\"")
else:
    print("Screenrecord pull failed, compiling screenshot video via ffmpeg...")
    os.system(f"ffmpeg -y -framerate 0.8 -pattern_type glob -i \"{SCREENSHOTS_DIR}/*.png\" -c:v libx264 -pix_fmt yuv420p \"{desktop_vid}\"")
    if os.path.exists(desktop_vid):
        print(f"Compiled video from screenshots: {desktop_vid}")
        os.system(f"start \"\" \"{desktop_vid}\"")

