from PIL import Image

im = Image.open(r"C:\Users\user\.gemini\antigravity\brain\94aa6ba7-02de-4bf5-9f70-e21cd5ee643e\create_modal.png")
for y in range(870, 950, 5):
    print(f"y={y}: {im.getpixel((270, y))}")
