"""程序化合成雨声（多档雨量 + 室内隔窗 + 远处）。

用法：
    python tools/gen_audio.py            # 生成全部预设
    python tools/gen_audio.py medium     # 只生成某一档
输出：
    assets/audio/amb_rain_light.wav      小雨
    assets/audio/amb_rain_medium.wav     中雨（基准）
    assets/audio/amb_rain_heavy.wav      大雨
    assets/audio/amb_rain_storm.wav      暴雨
    assets/audio/amb_rain_window.wav     隔窗的中雨（闷、近场）
    assets/audio/amb_rain_far.wav        远处下雨（听得出是雨，但不近）

音色原则：
  · 雨点不能用正弦音 —— 那是"玻璃珠敲击"，清脆且扎耳。
    真实雨点是宽带噪声的短促冲击，所以这里用**带通噪声脉冲**做水滴。
  · 中高频只留一点点"空气感"，主要能量压在中低频，避免变成白噪。
  · 不做 tanh 饱和，饱和会给瞬态加谐波，听起来更"亮"更刺。
"""

from __future__ import annotations

import sys
import wave
from pathlib import Path

import numpy as np

SR = 44100
SECONDS = 8.0
FADE = 1.0  # 交叉淡化时长，做无缝循环用
SEED = 20261130
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"

BASE: dict = {
    "hiss": 1.00,           # 雨幕主体（RMS 归一化后的相对响度）
    "rumble": 0.20,         # 低频厚度（给多了就成了"风"）
    "air": 0.45,            # 8kHz 附近的水汽感
    "lfo": 0.22,            # 缓慢起伏幅度（0=死平）
    "body_center": 2800.0,  # 雨幕重心：雨的核心在 1-5kHz
    "body_width": 1.05,     # 放宽，才有"沙沙"而不是"呼呼"
    "shelf": 7000.0,        # 柔和高频滚降的拐点
    "low_gain": 0.10,
    "drop_density": 85.0,   # 每秒雨点数
    "drop_center": (1500.0, 4500.0),  # 雨点带通中心频率范围
    "drop_gain": (0.30, 0.85),
    "drop_decay": (14.0, 34.0),  # 越小 = 衰减越快 = 越"点状"
    "lp": None,             # 整体低通截止（隔窗/远处用）
}

PRESETS: dict[str, dict] = {
    # 小雨：几乎只有稀疏的独立雨滴，雨幕近乎为零
    "light": dict(BASE, hiss=0.02, rumble=0.005, air=0.0, lfo=0.05,
                  body_center=2000.0, low_gain=0.0,
                  drop_density=1.2, drop_gain=(1.20, 2.20), drop_decay=(18.0, 40.0),
                  drop_center=(700.0, 2600.0)),
    # 中雨：基准，雨点可数
    "medium": dict(BASE, hiss=0.85, rumble=0.12, air=0.38, lfo=0.18,
                   body_center=2600.0, low_gain=0.08,
                   drop_density=55.0, drop_gain=(0.42, 0.95), drop_decay=(14.0, 34.0)),
    # 大雨：明显变沉，雨点开始连成片
    "heavy": dict(BASE, hiss=1.10, rumble=0.24, air=0.34, lfo=0.24,
                  body_center=1900.0, low_gain=0.18,
                  drop_density=130.0, drop_gain=(0.32, 0.80), drop_decay=(9.0, 24.0)),
    # 暴雨：暗、厚、连着响，雨点几乎糊成雨幕
    "storm": dict(BASE, hiss=1.40, rumble=0.40, air=0.26, lfo=0.30,
                  body_center=1400.0, low_gain=0.28,
                  drop_density=240.0, drop_gain=(0.28, 0.70), drop_decay=(6.0, 16.0)),
    # 室内隔窗：高频被玻璃吃掉一半，但雨点仍要能听出来
    "window": dict(BASE, hiss=1.05, rumble=0.22, air=0.10, lfo=0.18,
                   body_center=2200.0, low_gain=0.14,
                   drop_density=75.0, drop_gain=(0.35, 0.80), drop_decay=(12.0, 28.0),
                   drop_center=(800.0, 2600.0), lp=2800.0, shelf=2800.0),
    # 远处：雨幕为主，低沉、没有近处的水滴
    "far": dict(BASE, hiss=1.00, rumble=0.30, air=0.12, lfo=0.16,
                body_center=1800.0, low_gain=0.20,
                drop_density=40.0, drop_gain=(0.22, 0.55), drop_decay=(10.0, 24.0),
                drop_center=(900.0, 2600.0), lp=3600.0, shelf=3600.0),
}

FILENAMES = {
    "light": "amb_rain_light.wav",
    "medium": "amb_rain_medium.wav",
    "heavy": "amb_rain_heavy.wav",
    "storm": "amb_rain_storm.wav",
    "window": "amb_rain_window.wav",
    "far": "amb_rain_far.wav",
}


def make_rng() -> np.random.Generator:
    return np.random.default_rng(SEED)


def spectral_noise(n: int, shape_fn, rng: np.random.Generator) -> np.ndarray:
    white = rng.normal(0.0, 1.0, n)
    spectrum = np.fft.rfft(white)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    spectrum *= shape_fn(freqs)
    out = np.fft.irfft(spectrum, n)
    # 按 RMS 归一化：低频窄带的成分不会因为"峰值小、能量大"而压过宽带雨幕
    return out / max(np.sqrt((out ** 2).mean()), 1e-9)


def make_drop_templates(rng: np.random.Generator, cfg: dict, count: int = 16) -> list:
    """预生成若干"雨点"模板：带通噪声 + 快速但平缓的衰减包络。

    用噪声而不是正弦，是为了得到"啪嗒"而不是"叮"。
    """
    templates = []
    for _ in range(count):
        length = int(rng.uniform(0.005, 0.022) * SR)
        noise = rng.normal(0.0, 1.0, length)
        spec = np.fft.rfft(noise)
        freqs = np.fft.rfftfreq(length, 1.0 / SR)
        center = rng.uniform(*cfg["drop_center"])
        width = center * rng.uniform(0.45, 0.75)
        spec *= np.exp(-((freqs - center) ** 2) / (2 * width ** 2))
        # 强制高通 500Hz：短脉冲会向低频泄漏，密度一高就变成"车碾水坑"的闷响
        spec *= (freqs ** 2) / (freqs ** 2 + 500.0 ** 2)
        burst = np.fft.irfft(spec, length)
        burst -= burst.mean()

        t = np.linspace(0.0, 1.0, length)
        attack = np.minimum(1.0, t * 60.0)           # 约 1ms 起音，短促但不咔
        decay = np.exp(-t * rng.uniform(*cfg["drop_decay"]))
        burst = burst / max(np.abs(burst).max(), 1e-9) * attack * decay
        templates.append(burst)
    return templates


def build_channel(n: int, cfg: dict, rng: np.random.Generator) -> np.ndarray:
    def rain_shape(f: np.ndarray) -> np.ndarray:
        body = np.exp(-((np.log(np.maximum(f, 20.0)) - np.log(cfg["body_center"])) ** 2)
                      / (2 * cfg["body_width"] ** 2))
        low = np.exp(-((np.log(np.maximum(f, 20.0)) - np.log(260.0)) ** 2) / (2 * 0.8 ** 2))
        top = cfg["air"] * np.exp(-((f - 6000.0) ** 2) / (2 * 2200.0 ** 2))
        mix = body + cfg["low_gain"] * low + top
        # 柔性高频滚降：不是硬切，只是让 8k 以上逐渐退场
        return mix / (1.0 + (f / cfg["shelf"]) ** 2)

    hiss = spectral_noise(n, rain_shape, rng)
    rumble = spectral_noise(
        n, lambda f: np.exp(-((f - 110.0) ** 2) / (2 * 70.0 ** 2)), rng
    )

    drops = np.zeros(n)
    templates = make_drop_templates(rng, cfg)
    count = int(cfg["drop_density"] * SECONDS * 1.5)
    for _ in range(count):
        template = templates[int(rng.integers(0, len(templates)))]
        length = template.size
        start = int(rng.integers(0, n - 1))
        piece = template * rng.uniform(*cfg["drop_gain"])
        # 越界绕回开头，保证循环点不出现被截断的"咔"
        if start + length <= n:
            drops[start:start + length] += piece
        else:
            head = n - start
            drops[start:] += piece[:head]
            drops[: length - head] += piece[head:]

    lfo = (1.0 - cfg["lfo"]) + cfg["lfo"] * np.sin(
        2 * np.pi * np.arange(n) / SR / rng.uniform(6.0, 11.0)
    )

    mixed = hiss * cfg["hiss"] * lfo + rumble * cfg["rumble"] + drops

    if cfg["lp"] is not None:
        spec = np.fft.rfft(mixed)
        freqs = np.fft.rfftfreq(n, 1.0 / SR)
        spec *= 1.0 / (1.0 + (freqs / cfg["lp"]) ** 2)
        mixed = np.fft.irfft(spec, n)

    return mixed


def crossfade_loop(signal: np.ndarray, fade_len: int) -> np.ndarray:
    body = signal[:-fade_len].copy()
    tail = signal[-fade_len:]
    curve = np.linspace(0.0, np.pi / 2, fade_len)
    body[:fade_len] = body[:fade_len] * np.sin(curve) ** 2 + tail * np.cos(curve) ** 2
    return body


def render(name: str) -> Path:
    cfg = PRESETS[name]
    total = int(SR * (SECONDS + FADE))
    left = crossfade_loop(build_channel(total, cfg, make_rng()), int(SR * FADE))
    right = crossfade_loop(build_channel(total, cfg, make_rng()), int(SR * FADE))

    stereo = np.stack([left, right], axis=1)
    stereo = stereo / max(np.abs(stereo).max(), 1e-9) * 0.72  # 留 3dB headroom
    pcm = (stereo * 32767.0).astype("<i2")

    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / FILENAMES[name]
    with wave.open(str(path), "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())
    return path


def report(path: Path) -> str:
    with wave.open(str(path), "rb") as f:
        frames = f.getnframes()
        data = np.frombuffer(f.readframes(frames), dtype="<i2")
        data = data.reshape(-1, 2).astype(np.float64) / 32768.0
    mono = data.mean(axis=1)
    step = float(np.abs(np.diff(mono)).mean())
    seam = float(abs(mono[0] - mono[-1]))
    spec = np.abs(np.fft.rfft(mono))
    freqs = np.fft.rfftfreq(len(mono), 1.0 / SR)
    centroid = float((freqs * spec).sum() / (spec.sum() + 1e-12))
    rms = float(np.sqrt((mono ** 2).mean()))
    low_energy = float(spec[freqs < 200.0].sum() / (spec.sum() + 1e-12))
    return (f"{path.name:26s} RMS {rms:.3f} | 重心 {centroid:5.0f}Hz | "
            f"<200Hz {low_energy:4.0%} | 接缝 {seam:.3f}/相邻 {step:.3f}")


def main() -> None:
    targets = sys.argv[1:] or list(PRESETS)
    for name in targets:
        if name not in PRESETS:
            print(f"未知预设：{name}，可选 {', '.join(PRESETS)}")
            continue
        print(report(render(name)))


if __name__ == "__main__":
    main()
