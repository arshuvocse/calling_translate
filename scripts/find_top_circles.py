from PIL import Image

im = Image.open(r"C:\Users\user\.gemini\antigravity\brain\94aa6ba7-02de-4bf5-9f70-e21cd5ee643e\now_home.png")
# Find grey circles at top: color ~(241, 245, 249)
for x in [310, 365, 420, 460, 520, 530]:
    for y in range(20, 90, 5):
        pix = im.getpixel((x, y))[:3]
        if pix == (241, 245, 249):
            print(f"Circle at x={x}, y={y}")
            break
