import os

path = r"C:\Users\user\.gemini\antigravity\brain\94aa6ba7-02de-4bf5-9f70-e21cd5ee643e\.system_generated\steps\5253\output.txt"
with open(path, 'r', encoding='utf-8', errors='ignore') as f:
    lines = f.readlines()

print("=== LINES 155-185 ===")
for l in lines[155:185]:
    print(l, end="")

print("\n=== LINES 530-560 ===")
for l in lines[530:560]:
    print(l, end="")
