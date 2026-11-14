import os
import shutil

src = r"D:\my_business\babu\calling_translate\flutter_apps\voice_translator_app\build\app\outputs\flutter-apk\app-release.apk"
dest_root = r"D:\my_business\babu\calling_translate\SkayHigh_Release.apk"

if not os.path.exists(src):
    print(f"Error: Source APK not found at {src}")
    exit(1)

shutil.copy2(src, dest_root)
print(f"Root APK: {dest_root} ({os.path.getsize(dest_root)/1024/1024:.2f} MB)")

targets = [
    r"C:\Users\user\OneDrive\Desktop\SkayHigh_Release.apk",
    r"C:\Users\user\Desktop\SkayHigh_Release.apk"
]

for t in targets:
    try:
        parent = os.path.dirname(t)
        if os.path.exists(parent):
            shutil.copy2(src, t)
            print(f"Copied to: {t} ({os.path.getsize(t)/1024/1024:.2f} MB)")
    except Exception as e:
        print(f"Could not copy to {t}: {e}")
