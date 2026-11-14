import os
import shutil
import zipfile

def package_web():
    workspace = r"D:\my_business\babu\calling_translate"
    web_dir = os.path.join(workspace, "flutter_apps", "voice_translator_app", "build", "web")
    zip_dest = os.path.join(workspace, "SkayHigh_Web_Release.zip")
    
    if not os.path.exists(web_dir):
        print(f"Error: web build directory not found at {web_dir}")
        return
        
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
            if os.path.exists(target_folder):
                shutil.rmtree(target_folder)
            shutil.copytree(web_dir, target_folder)
            print(f"Copied Web directory to Desktop: {target_folder}")

if __name__ == "__main__":
    package_web()
