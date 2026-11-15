import os
import shutil
import zipfile

def package_publish():
    workspace = r"D:\my_business\babu\calling_translate"
    publish_dir = os.path.join(workspace, "publish_output")
    zip_dest = os.path.join(workspace, "All_Publish.zip")
    
    # Ensure logs directory
    os.makedirs(os.path.join(publish_dir, "logs"), exist_ok=True)
    
    # Create zip file
    print(f"Zipping {publish_dir} -> {zip_dest}...")
    if os.path.exists(zip_dest):
        os.remove(zip_dest)
        
    with zipfile.ZipFile(zip_dest, 'w', zipfile.ZIP_DEFLATED) as zipf:
        for root, dirs, files in os.walk(publish_dir):
            for file in files:
                file_path = os.path.join(root, file)
                rel_path = os.path.relpath(file_path, publish_dir)
                zipf.write(file_path, rel_path)
                
    zip_size_mb = os.path.getsize(zip_dest) / (1024 * 1024)
    print(f"Project zip created: {zip_dest} ({zip_size_mb:.2f} MB)")
    
    # Copy to Desktop
    desktop_onedrive = r"C:\Users\user\OneDrive\Desktop"
    desktop_regular = r"C:\Users\user\Desktop"
    desktop_target = desktop_onedrive if os.path.exists(desktop_onedrive) else desktop_regular
    
    desktop_zip = os.path.join(desktop_target, "All_Publish.zip")
    shutil.copy2(zip_dest, desktop_zip)
    print(f"Copied to Desktop: {desktop_zip}")
    
    desktop_folder = os.path.join(desktop_target, "All_Publish")
    try:
        shutil.copytree(publish_dir, desktop_folder, dirs_exist_ok=True)
        print(f"Copied published folder to Desktop: {desktop_folder}")
    except Exception as e:
        print(f"Note copying folder to Desktop: {e}")
    
    # Also update SkayHigh_Api_Update.zip in workspace root
    update_zip = os.path.join(workspace, "SkayHigh_Api_Update.zip")
    shutil.copy2(zip_dest, update_zip)
    print(f"Updated SkayHigh_Api_Update.zip: {update_zip}")

    print("\nSUCCESS: All_Publish ready for deployment!")

if __name__ == "__main__":
    package_publish()

