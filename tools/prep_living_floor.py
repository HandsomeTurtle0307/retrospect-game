"""从 ambientCG WoodFloor051（CC0）派生客餐厅浅橡木地板贴图。

原始 albedo 偏中等蜂蜜色；这里只做调亮、降饱和和轻微暖中性平衡，
保留原始木纹与拼缝，不重绘纹理。
"""
from pathlib import Path

import numpy as np
from PIL import Image

SRC = Path("assets/textures/pbr/WoodFloor051/albedo.jpg")
OUT = Path("assets/textures/wood/living_oak_ambientcg.png")
OUT.parent.mkdir(parents=True, exist_ok=True)

rgb = np.asarray(Image.open(SRC).convert("RGB"), dtype=np.float32)
# 降饱和：向亮度靠拢，避免原图的蜂蜜橙偏
luma = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
rgb = rgb * 0.58 + luma[:, :, None] * 0.42
# 调亮，抬一点暗部；保持自然对比
rgb = np.clip(rgb * 1.34 + 8.0, 0.0, 255.0)
# 轻微暖中性平衡：略提红，不压绿，略收蓝
rgb[:, :, 0] *= 1.015
rgb[:, :, 2] *= 0.985
rgb = np.clip(rgb, 0.0, 255.0).astype(np.uint8)

Image.fromarray(rgb, mode="RGB").save(OUT, optimize=True)
print("WROTE", OUT, "size", OUT.stat().st_size)
print("MEAN", rgb.reshape(-1, 3).mean(axis=0))
