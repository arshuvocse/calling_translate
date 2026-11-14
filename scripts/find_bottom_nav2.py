from PIL import Image

im = Image.open(r"C:\Users\user\.gemini\antigravity\brain\94aa6ba7-02de-4bf5-9f70-e21cd5ee643e\now_home.png")
ys = [y for y in range(900, 960) if im.getpixel((174, y))[0] < 240]
if ys:
    print('y range for x=174:', min(ys), max(ys))
else:
    print('No y found')
