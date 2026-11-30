"""程序化生成可无缝平铺的墙面纹理（albedo + normal）。

用法：
    python tools/gen_textures.py
输出：
    assets/textures/wall_plaster_albedo.png
    assets/textures/wall_plaster_normal.png
    assets/textures/_preview_wall.png   (2x2 拼接预览，用于检查接缝)

设计意图：低饱和、没有明显"恐怖"符号，靠灰尘、水痕、颗粒传达"长期被潮气
侵蚀"的日常感。噪声全部用周期性值噪声(value noise)，采样越过边界时回绕，
保证四边严格无缝。
"""

from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 1024
SEED = 20261130
OUT = Path(__file__).resolve().parent.parent / "assets" / "textures"

rng = np.random.default_rng(SEED)


def _smooth(t: np.ndarray) -> np.ndarray:
    return t * t * (3.0 - 2.0 * t)


def value_noise(size: int, cx: int, cy: int) -> np.ndarray:
    """周期性格点噪声：在 cx*cy 的格子上取随机值，双线性+平滑插值放大到 size。"""
    grid = rng.random((cy, cx))
    ys = np.arange(size) * cy / size
    xs = np.arange(size) * cx / size
    y0 = np.floor(ys).astype(int)
    x0 = np.floor(xs).astype(int)
    ty = _smooth(ys - y0)[:, None]
    tx = _smooth(xs - x0)[None, :]

    y0 %= cy
    x0 %= cx
    y1 = (y0 + 1) % cy
    x1 = (x0 + 1) % cx

    c00 = grid[np.ix_(y0, x0)]
    c10 = grid[np.ix_(y1, x0)]
    c01 = grid[np.ix_(y0, x1)]
    c11 = grid[np.ix_(y1, x1)]

    top = c00 * (1 - tx) + c01 * tx
    bottom = c10 * (1 - tx) + c11 * tx
    return top * (1 - ty) + bottom * ty


def fbm(size: int, base: int = 3, octaves: int = 6, gain: float = 0.5) -> np.ndarray:
    acc = np.zeros((size, size))
    amp, total = 1.0, 0.0
    cells = base
    for _ in range(octaves):
        acc += value_noise(size, cells, cells) * amp
        total += amp
        amp *= gain
        cells *= 2
    return acc / total


def normalize(a: np.ndarray) -> np.ndarray:
    a = a - a.min()
    return a / max(a.max(), 1e-9)


# ---------- 高度场 ----------
coarse = fbm(SIZE, base=2, octaves=4)          # 大尺度的墙不平等
fine = fbm(SIZE, base=32, octaves=4, gain=0.4)  # 细腻的起伏
grain = rng.random((SIZE, SIZE))                # 沙粒

height = normalize(coarse * 0.45 + fine * 0.45 + grain * 0.10)

# ---------- 潮气水痕：竖直拉长的带 ----------
streak = value_noise(SIZE, cx=14, cy=2)   # 竖向条带
streak = _smooth(normalize(streak)) ** 2.0  # 让它更"局部"
breakup = fbm(SIZE, base=6, octaves=3)
damp = np.clip((streak * 0.65 + breakup * 0.35 - 0.55) * 2.4, 0, 1)

# ---------- 颜色 ----------
albedo = np.zeros((SIZE, SIZE, 3))
# 底色：偏冷的旧墙漆
albedo[..., 0] = 0.735
albedo[..., 1] = 0.715
albedo[..., 2] = 0.665

# 大面积的老化不均（有的墙更黄/更脏）
patch = fbm(SIZE, base=2, octaves=3)
albedo *= (0.84 + 0.22 * patch)[..., None]

# 高度细节的明暗（很轻，主要交给光照）
albedo *= (0.94 + 0.10 * fine + 0.04 * grain)[..., None]

# 水痕：压暗 + 偏灰绿
damp_tint = np.array([0.50, 0.525, 0.47])
albedo = albedo * (1 - damp[..., None] * 0.55) + damp_tint * (damp[..., None] * 0.55)

# 极细的色噪，避免死板
albedo += (rng.random((SIZE, SIZE, 1)) - 0.5) * 0.02
albedo = np.clip(albedo, 0, 1)

# ---------- 法线 ----------
gy, gx = np.gradient(height * 4.0)
nx, ny, nz = -gx, -gy, np.ones_like(height)
length = np.sqrt(nx**2 + ny**2 + nz**2)
normal = np.stack([nx / length, ny / length, nz / length], axis=-1) * 0.5 + 0.5

# ---------- 输出 ----------
OUT.mkdir(parents=True, exist_ok=True)
srgb = (albedo ** (1 / 2.2) * 255).astype(np.uint8)
Image.fromarray(srgb, "RGB").save(OUT / "wall_plaster_albedo.png")
Image.fromarray((normal * 255).astype(np.uint8), "RGB").save(
    OUT / "wall_plaster_normal.png"
)

# 2x2 拼接预览：接缝处如果出现明显的十字线，说明平铺有问题
tiled = np.tile(srgb, (2, 2, 1))
Image.fromarray(tiled, "RGB").resize((1024, 1024), Image.LANCZOS).save(
    OUT / "_preview_wall.png"
)

for p in ("wall_plaster_albedo.png", "wall_plaster_normal.png", "_preview_wall.png"):
    print("written:", OUT / p)
