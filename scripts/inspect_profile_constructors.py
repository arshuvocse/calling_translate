import os

screens_dir = r"d:\my_business\babu\calling_translate\flutter_apps\voice_translator_app\lib\src\screens\profile"
files = [
    'contact_basic_info_screen.dart',
    'detailed_about_screen.dart',
    'edit_profile_screen.dart',
    'social_links_screen.dart'
]

for f in files:
    p = os.path.join(screens_dir, f)
    with open(p, 'r', encoding='utf-8') as fp:
        lines = fp.readlines()
    print(f"=== {f} ===")
    for i, line in enumerate(lines[:35]):
        if any(k in line for k in ['class ', 'const ', 'final ', '({', 'required']):
            print(f"  L{i+1}: {line.strip()}")
