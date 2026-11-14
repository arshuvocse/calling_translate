import os
import re

screens_dir = r"d:\my_business\babu\calling_translate\flutter_apps\voice_translator_app\lib\src\screens"
test_file = r"d:\my_business\babu\calling_translate\flutter_apps\voice_translator_app\test\all_screens_comprehensive_smoke_test.dart"

with open(test_file, 'r', encoding='utf-8') as f:
    test_content = f.read()

all_screen_files = []
for root, dirs, files in os.walk(screens_dir):
    for f in files:
        if f.endswith('.dart'):
            rel = os.path.relpath(os.path.join(root, f), screens_dir).replace('\\', '/')
            all_screen_files.append(rel)

print(f"Total screen files: {len(all_screen_files)}")

widgets = {}
for sf in sorted(all_screen_files):
    full_path = os.path.join(screens_dir, sf)
    with open(full_path, 'r', encoding='utf-8', errors='ignore') as f:
        code = f.read()
    found = re.findall(r'class\s+([A-Z][A-Za-z0-9_]*)\s+extends\s+(?:StatelessWidget|StatefulWidget)', code)
    # Filter public widgets (not starting with _)
    public_widgets = [w for w in found if not w.startswith('_')]
    widgets[sf] = public_widgets

total_widgets = sum(len(w) for w in widgets.values())
print(f"Total public screen widgets: {total_widgets}")

tested = []
not_tested = []

for sf, w_list in sorted(widgets.items()):
    for w in w_list:
        if f"testScreen(tester" in test_content and w in test_content:
            tested.append((sf, w))
        else:
            not_tested.append((sf, w))

print(f"Tested in all_screens_comprehensive_smoke_test: {len(tested)}")
print(f"Not explicitly tested: {len(not_tested)}")
for sf, w in not_tested:
    print(f"  MISSING: {sf} -> {w}")
