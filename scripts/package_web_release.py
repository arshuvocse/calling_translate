import os
import re
import shutil
import zipfile

WEB_VERSION = "20261120a"

KILL_SWITCH_SW = """// Self-unregistering kill-switch service worker to purge stale caches on Mobile Chrome
self.addEventListener('install', function () {
  self.skipWaiting();
});
self.addEventListener('activate', function (event) {
  event.waitUntil(
    caches.keys().then(function (keys) {
      return Promise.all(keys.map(function (k) { return caches.delete(k); }));
    }).then(function () {
      return self.registration.unregister();
    }).then(function () {
      return self.clients.matchAll({ type: 'window' });
    }).then(function (clients) {
      clients.forEach(function (client) {
        try { client.navigate(client.url); } catch (_) {}
      });
    })
  );
});
"""


def _harden_web_output(web_dir: str) -> None:
    # 1. Always ship kill-switch service worker instead of empty file
    sw_path = os.path.join(web_dir, "flutter_service_worker.js")
    with open(sw_path, "w", encoding="utf-8") as f:
        f.write(KILL_SWITCH_SW)

    # 2. Strip serviceWorkerSettings and version main.dart.js in flutter_bootstrap.js
    bootstrap_path = os.path.join(web_dir, "flutter_bootstrap.js")
    if os.path.exists(bootstrap_path):
        with open(bootstrap_path, "r", encoding="utf-8") as f:
            bootstrap = f.read()
        bootstrap = re.sub(
            r'serviceWorkerSettings\s*:\s*\{[^}]*\}\s*,?',
            '',
            bootstrap,
        )
        bootstrap = bootstrap.replace(
            '"mainJsPath":"main.dart.js"',
            f'"mainJsPath":"main.dart.js?v={WEB_VERSION}"',
        )
        with open(bootstrap_path, "w", encoding="utf-8") as f:
            f.write(bootstrap)


def package_web():
    workspace = r"D:\my_business\babu\calling_translate"
    web_dir = os.path.join(workspace, "flutter_apps", "voice_translator_app", "build", "web")
    zip_dest = os.path.join(workspace, "SkayHigh_Web_Release.zip")
    
    if not os.path.exists(web_dir):
        print(f"Error: web build directory not found at {web_dir}")
        return

    _harden_web_output(web_dir)
        
    print(f"Zipping {web_dir} -> {zip_dest}...")
    if os.path.exists(zip_dest):
        os.remove(zip_dest)
        
    with zipfile.ZipFile(zip_dest, 'w', zipfile.ZIP_DEFLATED) as zipf:
        for root, dirs, files in os.walk(web_dir):
            for file in files:
                file_path = os.path.join(root, file)
                rel_path = os.path.relpath(file_path, web_dir)
                zipf.write(file_path, rel_path)
                
    zip_size_mb = os.path.getsize(zip_dest) / (1024 * 1024)
    print(f"Project Web zip created: {zip_dest} ({zip_size_mb:.2f} MB)")
    
    # Copy to Desktop
    desktop_targets = [
        r"C:\Users\user\OneDrive\Desktop",
        r"C:\Users\user\Desktop"
    ]
    
    for dt in desktop_targets:
        if os.path.exists(dt):
            target_zip = os.path.join(dt, "SkayHigh_Web_Release.zip")
            shutil.copy2(zip_dest, target_zip)
            print(f"Copied to Desktop: {target_zip} ({zip_size_mb:.2f} MB)")
            
            target_folder = os.path.join(dt, "SkayHigh_Web")
            shutil.copytree(web_dir, target_folder, dirs_exist_ok=True)
            print(f"Copied Web directory to Desktop: {target_folder}")

if __name__ == "__main__":
    package_web()

