"""把 Poly Haven 的 CC0 贴图调成项目需要的色调（统一亮度 + 降饱和）。

这些贴图本身偏棕/偏黄，直接上会让整个画面变成褐色调，与"发白、梦核"的基调冲突。
不修改法线与粗糙度，只重写漫反射，并另存为 _graded.jpg（原图保留，便于对比与回溯）。

用法：python tools/prep_textures.py
"""

from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent / "assets" / "textures" / "polyhaven"

# 目标：亮度（0-1 均值）、饱和度倍数、对比度压缩系数（越小越"平"）
# 目标：亮度、饱和度倍数、对比度压缩、暖色偏移（R 倍率, B 倍率）
LOOK = {
    # 地板：住了很多年的木地板，颜色发深、有磨损感
    "brown_planks_05": (0.46, 0.72, 0.70, (1.07, 0.90)),
    # 墙面：泛黄的旧乳胶漆，保留一点不均匀
    "beige_wall_001": (0.80, 0.38, 0.42, (1.05, 0.88)),
    "curly_teddy_natural": (0.82, 0.45, 0.55, (1.03, 0.95)),
    "interior_tiles": (0.80, 0.32, 0.55, (1.02, 0.96)),
}


def grade(path: Path, target_lum: float, sat_mul: float, contrast: float,
		warm: tuple = (1.0, 1.0)) -> None:
    img = Image.open(path).convert("RGB")
    a = np.asarray(img).astype(np.float32) / 255.0

    # 顺序很重要：先压对比 → 再定亮度 → 最后降饱和。
    # 反过来做的话，压对比会把亮度又拉回 0.5，怎么调都发灰。
    a = 0.5 + (a - 0.5) * contrast

    lum = a.mean()
    if lum > 1e-4:
        a *= target_lum / lum
    a = np.clip(a, 0, 1)

    gray = a.mean(axis=2, keepdims=True)
    a = gray + (a - gray) * sat_mul
    # 暖色偏移：老房子的白墙不会真的是白的，会往黄里走
    a[..., 0] *= warm[0]
    a[..., 2] *= warm[1]
    a = np.clip(a, 0, 1)

    out = path.with_name(path.stem + "_graded.jpg")
    Image.fromarray((a ** (1 / 2.2) * 255).astype(np.uint8)).save(out, quality=92)
    print(f"  {path.parent.name}/{out.name}  亮度 {a.mean():.2f}")


def main() -> None:
    for name, (lum, sat, contrast, warm) in LOOK.items():
        src = ROOT / name / "diff.jpg"
        if src.exists():
            grade(src, lum, sat, contrast, warm)
        else:
            print(f"  跳过 {name}（缺失 diff.jpg）")


if __name__ == "__main__":
    main()
