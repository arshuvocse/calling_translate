from PIL import Image

im = Image.open(r"C:\Users\user\.gemini\antigravity\brain\94aa6ba7-02de-4bf5-9f70-e21cd5ee643e\now_home.png")
w, h = im.size
print(f"Size: {w} x {h}")

# Find icons in y=920..970
# Print average x for non-white clusters in bottom bar
colored = []
for x in range(w):
    for y in range(920, 960):
        r, g, b = im.getpixel((x, y))[:3]
        if r < 240 or g < 240 or b < 240:
            colored.append((x, y))

# Group into clusters along x
xs = [p[0] for p in colored]
# Split into 5 regions
bins = {}
for x in xs:
    b = x // 100
    bins.setdefault(b, []).append(x)

for b, cluster in sorted(bins.items()):
    print(f"Cluster in bin {b}: x range [{min(cluster)}, {max(cluster)}], center={sum(cluster)//len(cluster)}")
