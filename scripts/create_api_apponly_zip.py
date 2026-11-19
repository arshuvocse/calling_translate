import os
import zipfile

src = r"D:\my_business\babu\calling_translate\publish_output"
dst = r"D:\my_business\babu\calling_translate\All_Publish_AppOnly.zip"

count = 0
with zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED) as z:
    for root, dirs, files in os.walk(src):
        for f in files:
            if f.lower().startswith("appsettings"):
                print(f"Skipping config file: {f}")
                continue
            full = os.path.join(root, f)
            rel = os.path.relpath(full, src)
            z.write(full, rel)
            count += 1

print(f"Created {dst} with {count} files ({os.path.getsize(dst)/1024/1024:.2f} MB)")
