from pathlib import Path

import numpy as np

W, H = 2048, 1024
OUT = Path("assets/hdri/dusk_retrospect_2k.hdr")
OUT.parent.mkdir(parents=True, exist_ok=True)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def hash3(ix, iy, iz, seed):
    n = (ix.astype(np.int64) * 374761393
         + iy.astype(np.int64) * 668265263
         + iz.astype(np.int64) * 2147483647
         + seed * 1442695041)
    n = (n ^ (n >> 13)) * 1274126177
    n = n ^ (n >> 16)
    return (n & 0xFFFFFF).astype(np.float32) / 16777215.0


def noise3(p, seed):
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3.0 - 2.0 * f)
    x0, y0, z0 = i[..., 0], i[..., 1], i[..., 2]
    x1, y1, z1 = x0 + 1, y0 + 1, z0 + 1
    n000 = hash3(x0, y0, z0, seed)
    n100 = hash3(x1, y0, z0, seed)
    n010 = hash3(x0, y1, z0, seed)
    n110 = hash3(x1, y1, z0, seed)
    n001 = hash3(x0, y0, z1, seed)
    n101 = hash3(x1, y0, z1, seed)
    n011 = hash3(x0, y1, z1, seed)
    n111 = hash3(x1, y1, z1, seed)
    nx00 = n000 * (1 - f[..., 0]) + n100 * f[..., 0]
    nx10 = n010 * (1 - f[..., 0]) + n110 * f[..., 0]
    nx01 = n001 * (1 - f[..., 0]) + n101 * f[..., 0]
    nx11 = n011 * (1 - f[..., 0]) + n111 * f[..., 0]
    nxy0 = nx00 * (1 - f[..., 1]) + nx10 * f[..., 1]
    nxy1 = nx01 * (1 - f[..., 1]) + nx11 * f[..., 1]
    return nxy0 * (1 - f[..., 2]) + nxy1 * f[..., 2]


def fbm3(p, seed):
    total = np.zeros(p.shape[:2], dtype=np.float32)
    amp = 0.55
    freq = 1.0
    for i in range(3):
        total += noise3(p * freq, seed + i * 17) * amp
        amp *= 0.5
        freq *= 2.03
    return total


u = (np.arange(W, dtype=np.float32) + 0.5) / W
v = (np.arange(H, dtype=np.float32) + 0.5) / H
lon = (u * 2.0 - 1.0) * np.pi
lat = (0.5 - v) * np.pi
cl = np.cos(lat)[:, None]
sl = np.sin(lat)[:, None]
x = cl * np.sin(lon)[None, :]
y = np.repeat(sl, W, axis=1)
z = cl * np.cos(lon)[None, :]
dirs = np.stack([x, y, z], axis=-1).astype(np.float32)

ycl = np.clip(dirs[..., 1], 0.0, 1.0)
horizon = np.array([0.40, 0.27, 0.20], dtype=np.float32)
mid = np.array([0.19, 0.24, 0.31], dtype=np.float32)
zenith = np.array([0.07, 0.105, 0.18], dtype=np.float32)

col = (horizon[None, None, :]
       + (mid - horizon) * smoothstep(0.0, 0.26, ycl)[..., None]
       + (zenith - mid) * smoothstep(0.18, 0.82, ycl)[..., None])

# 太阳位于南偏西的低空，只做克制的暖光，不铺满整条地平线。
sun_dir = np.array([-0.24, 0.14, 0.962], dtype=np.float32)
sun_dir /= np.linalg.norm(sun_dir)
sun_dot = np.clip(dirs @ sun_dir, 0.0, 1.0)
sun_side = np.clip(dirs[..., 0] * sun_dir[0] + dirs[..., 2] * sun_dir[2], 0.0, 1.0)
warm = np.exp(-ycl * 12.0) * (sun_side ** 3)
col += np.array([0.28, 0.12, 0.038], dtype=np.float32) * warm[..., None] * 1.15

# 薄云：两层不同尺度的平滑噪声，接近地平线时变薄、变暖。
cloud_offset = np.array([11.3, 3.7, 7.1], dtype=np.float32)
hi = fbm3(dirs * np.array([10.0, 26.0, 10.0], dtype=np.float32) + cloud_offset, 7)
lo = fbm3(dirs * np.array([21.0, 48.0, 21.0], dtype=np.float32) + cloud_offset * 1.8, 23)
density = smoothstep(0.46, 0.68, hi * 0.65 + lo * 0.35)
density *= smoothstep(0.025, 0.15, ycl)
density *= 1.0 - smoothstep(0.62, 0.90, ycl)
density = np.clip(density, 0.0, 1.0)

cloud_cool = np.array([0.28, 0.30, 0.34], dtype=np.float32)
cloud_warm = np.array([0.52, 0.40, 0.32], dtype=np.float32)
cloud_lit = cloud_cool + (cloud_warm - cloud_cool) * np.clip(0.25 + sun_side * 0.65, 0.0, 1.0)[..., None]
alpha = density[..., None] * 0.36
col = col * (1.0 - alpha) + cloud_lit * alpha

# 小太阳圆盘与柔和光晕；远处不夸张。
disc = smoothstep(0.99955, 0.99988, sun_dot)
glow = sun_dot ** 180.0 * 0.16 + sun_dot ** 24.0 * 0.035
col += np.array([1.0, 0.73, 0.48], dtype=np.float32) * (disc * 1.4 + glow)[..., None]

# 地平线以下压暗，窗外不会出现亮白地面。
below = smoothstep(-0.04, 0.01, dirs[..., 1])
col *= below[..., None]
col += np.array([0.09, 0.075, 0.065], dtype=np.float32) * (1.0 - below[..., None])
col = np.maximum(col, 0.0)

# Radiance RGBE（RLE）写出。
rgbe = np.zeros((H, W, 4), dtype=np.uint8)
rgb = col
maxc = np.max(rgb, axis=-1)
exp = np.floor(np.log2(np.maximum(maxc, 1e-8))) + 1.0
scale = 256.0 / np.exp2(exp)
rgbe[..., :3] = np.clip(rgb * scale[..., None], 0, 255).astype(np.uint8)
rgbe[..., 3] = np.clip(exp + 128.0, 0, 255).astype(np.uint8)


def rle_channel(values):
    out = bytearray()
    i = 0
    n = len(values)
    while i < n:
        run = 1
        while i + run < n and run < 127 and values[i + run] == values[i]:
            run += 1
        if run >= 4:
            out.extend((128 + run, int(values[i])))
            i += run
        else:
            start = i
            i += run
            while i < n and (i - start) < 128:
                if i + 3 < n and values[i] == values[i + 1] == values[i + 2] == values[i + 3]:
                    break
                i += 1
            out.append(i - start)
            out.extend(int(x) for x in values[start:i])
    return out


with OUT.open("wb") as f:
    f.write(b"#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n")
    f.write(f"-Y {H} +X {W}\n".encode("ascii"))
    for row in range(H):
        f.write(bytes((2, 2, W >> 8, W & 255)))
        for c in range(4):
            f.write(rle_channel(rgbe[row, :, c]))
print("WROTE", OUT, OUT.stat().st_size)
