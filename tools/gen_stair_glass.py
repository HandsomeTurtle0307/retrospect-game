from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

out = Path("assets/textures/stair")
out.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(21)
size = 512

# 轻微灰尘/老化底纹
low = rng.normal(0.0, 1.0, (size, size)).astype(np.float32)
low = np.asarray(Image.fromarray(((low - low.min()) / (np.ptp(low) + 1e-6) * 255).astype(np.uint8))
                 .filter(ImageFilter.GaussianBlur(18)), dtype=np.float32) / 255.0
streak = np.linspace(0.0, 1.0, size, dtype=np.float32)[None, :, None]
noise = rng.normal(0.0, 0.018, (size, size, 1)).astype(np.float32)

base = np.array([0.74, 0.78, 0.80], dtype=np.float32)
rgb = base[None, None, :] + (low[:, :, None] - 0.5) * 0.12 + noise
rgb[:, :, 0] -= 0.02
rgb = np.clip(rgb, 0, 1)
alpha = np.clip(0.45 + (low - 0.5) * 0.10, 0.34, 0.58)
rgba = np.concatenate([rgb * 255.0, alpha[:, :, None] * 255.0], axis=2).astype(np.uint8)
Image.fromarray(rgba, mode="RGBA").save(out / "glass_dust_albedo.png", optimize=True)

normal = np.zeros((size, size, 3), dtype=np.float32)
normal[:, :, 0] = 0.5 + (low - 0.5) * 0.08 + rng.normal(0, 0.006, (size, size))
normal[:, :, 1] = 0.5 + (streak - 0.5) * 0.04
normal[:, :, 2] = 1.0
normal = np.clip(normal * 255.0, 0, 255).astype(np.uint8)
Image.fromarray(normal, mode="RGB").save(out / "glass_dust_normal.png", optimize=True)

rough = 0.28 + (low - 0.5) * 0.18 + (streak[:, :, 0] - 0.5) * 0.05
rough = np.clip(rough, 0.18, 0.52)
rough = (rough * 255.0).astype(np.uint8)
Image.fromarray(rough, mode="L").save(out / "glass_dust_roughness.png", optimize=True)

print("WROTE", out)
for p in sorted(out.iterdir()):
    print(p.name, p.stat().st_size)
