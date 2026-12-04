from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

out = Path("assets/ui/interact_circle.png")
out.parent.mkdir(parents=True, exist_ok=True)
size = 128
img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
draw = ImageDraw.Draw(img)
# 白色实心圆，外缘留一点透明，避免硬边
draw.ellipse((6, 6, size - 7, size - 7), fill=(255, 255, 255, 255))
img.save(out, optimize=True)
print("WROTE", out, out.stat().st_size)
