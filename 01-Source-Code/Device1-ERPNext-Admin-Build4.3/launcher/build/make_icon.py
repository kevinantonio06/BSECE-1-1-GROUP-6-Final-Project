from PIL import Image, ImageDraw
import sys

SIZE = 512
img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

# rounded square background, subtle vertical gradient
top, bot = (24, 32, 48), (12, 16, 26)
for y in range(SIZE):
    t = y / (SIZE - 1)
    c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)) + (255,)
    d.line([(0, y), (SIZE, y)], fill=c)

# punch rounded corners
mask = Image.new("L", (SIZE, SIZE), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, SIZE - 1, SIZE - 1], radius=96, fill=255)
img.putalpha(mask)

d = ImageDraw.Draw(img)
# accent ring
d.rounded_rectangle([18, 18, SIZE - 19, SIZE - 19], radius=80, outline=(0, 200, 190, 90), width=6)

# play triangle
cx, cy, s = SIZE * 0.53, SIZE * 0.5, SIZE * 0.30
d.polygon([(cx - s * 0.55, cy - s), (cx - s * 0.55, cy + s), (cx + s * 0.95, cy)],
          fill=(0, 224, 210, 255))

# three dots under it, like a status row
for i, x in enumerate((0.36, 0.50, 0.64)):
    col = (0, 224, 210, 255) if i == 0 else (90, 100, 115, 255)
    d.ellipse([SIZE * x - 12, SIZE * 0.84, SIZE * x + 12, SIZE * 0.84 + 24], fill=col)

out = sys.argv[1] if len(sys.argv) > 1 else "Launcher.ico"
img.save(out, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
img.save(out.replace(".ico", ".png"))
print("wrote", out)
