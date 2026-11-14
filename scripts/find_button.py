from PIL import Image

im = Image.open(r"C:\Users\user\.gemini\antigravity\brain\94aa6ba7-02de-4bf5-9f70-e21cd5ee643e\after_connect.png")
width, height = im.size
print(f"Image dimensions: {width} x {height}")

# Find pixels that have high blue/purple content typical of the button
# Purple in AppTheme: ~ (124, 58, 237) or similar
button_pixels = []
for y in range(600, 850):
    for x in range(100, 440):
        r, g, b, *rest = im.getpixel((x, y))
        # Button is purple/violet: r in [100..180], g in [40..100], b in [200..255]
        if r > 100 and b > 180 and g < 120:
            button_pixels.append((x, y))

if button_pixels:
    min_x = min(p[0] for p in button_pixels)
    max_x = max(p[0] for p in button_pixels)
    min_y = min(p[1] for p in button_pixels)
    max_y = max(p[1] for p in button_pixels)
    print(f"Button bounding box: x=[{min_x}, {max_x}], y=[{min_y}, {max_y}]")
    print(f"Button center: x={(min_x+max_x)//2}, y={(min_y+max_y)//2}")
else:
    print("No matching pixels found. Sample pixels at col 270:")
    for y in range(650, 750, 10):
        print(f"y={y}: {im.getpixel((270, y))}")
