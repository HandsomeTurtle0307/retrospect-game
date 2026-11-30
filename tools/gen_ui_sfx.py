"""程序化合成界面音效（悬停 / 点击 / 确认 / 返回）。

用法：
    python tools/gen_ui_sfx.py
输出：
    assets/audio/ui/hover.wav    悬停：极短的高频轻响，音量要压得很低
    assets/audio/ui/click.wav    点击：瞬态 + 一点低频"实物感"
    assets/audio/ui/confirm.wav  确认：两个音高上行
    assets/audio/ui/back.wav     返回：音高下行，比点击更闷

设计参考（无畏契约一类的现代射击游戏 UI）：干燥、无混响、瞬态干净、
带一点点音高滑动。听起来是"电子做的，但有重量"，而不是"叮"的铃声。
"""

from pathlib import Path
import wave

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "ui"
rng = np.random.default_rng(20261130)


def env_exp(n: int, rate: float, attack_ms: float = 1.0) -> np.ndarray:
    t = np.arange(n) / SR
    a = np.minimum(1.0, t / max(attack_ms / 1000.0, 1e-5))
    return a * np.exp(-t * rate)


def band_noise(n: int, center: float, width: float) -> np.ndarray:
    """带通噪声脉冲：瞬态用，去掉低频糊味。"""
    noise = rng.normal(0.0, 1.0, n)
    spec = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    spec *= np.exp(-((freqs - center) ** 2) / (2 * width ** 2))
    out = np.fft.irfft(spec, n)
    return out / max(np.abs(out).max(), 1e-9)


def tone(n: int, freq_start: float, freq_end: float, decay: float) -> np.ndarray:
    """带轻微滑音的正弦：给声音一点"方向感"，不至于像死板的哔声。"""
    t = np.arange(n) / SR
    freq = np.linspace(freq_start, freq_end, n)
    phase = 2 * np.pi * np.cumsum(freq) / SR
    return np.sin(phase) * env_exp(n, decay, 2.0)


def build(kind: str) -> np.ndarray:
    if kind == "hover":
        n = int(0.045 * SR)
        tick = band_noise(n, 3400.0, 900.0) * env_exp(n, 120.0, 0.8)
        body = tone(n, 1500.0, 1300.0, 90.0) * 0.25
        sig = tick * 0.9 + body

    elif kind == "click":
        n = int(0.100 * SR)
        tick = band_noise(n, 2600.0, 1100.0) * env_exp(n, 95.0, 0.8)
        body = tone(n, 620.0, 430.0, 42.0) * 0.55
        air = band_noise(n, 7000.0, 2500.0) * env_exp(n, 150.0, 0.4) * 0.25
        sig = tick * 0.8 + body + air

    elif kind == "confirm":
        n = int(0.180 * SR)
        first = np.zeros(n)
        second = np.zeros(n)
        n1 = int(0.070 * SR)
        n2 = int(0.110 * SR)
        first[:n1] = tone(n1, 520.0, 500.0, 55.0) * 0.7
        first[:n1] += band_noise(n1, 3000.0, 1200.0) * env_exp(n1, 110.0) * 0.5
        second[:n2] = tone(n2, 780.0, 740.0, 46.0) * 0.6
        second[:n2] += band_noise(n2, 3600.0, 1400.0) * env_exp(n2, 100.0) * 0.4
        offset = int(0.055 * SR)
        second = np.roll(second, offset)
        second[:offset] = 0.0
        sig = first + second

    elif kind == "back":
        n = int(0.130 * SR)
        tick = band_noise(n, 2200.0, 900.0) * env_exp(n, 110.0, 0.9)
        body = tone(n, 430.0, 300.0, 38.0) * 0.6
        sig = tick * 0.7 + body

    else:
        raise ValueError(kind)

    # 收尾：两端强制淡出，避免爆音
    fade = int(0.004 * SR)
    sig[:fade] *= np.linspace(0.0, 1.0, fade)
    sig[-fade:] *= np.linspace(1.0, 0.0, fade)
    sig = sig / max(np.abs(sig).max(), 1e-9)
    return sig


def write(path: Path, sig: np.ndarray) -> None:
    pcm = (sig * 32767.0 * 0.85).astype("<i2")
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for kind in ("hover", "click", "confirm", "back"):
        sig = build(kind)
        path = OUT / f"{kind}.wav"
        write(path, sig)
        print(f"{path.name:12s} 时长 {len(sig)/SR*1000:5.1f}ms  峰值 {np.abs(sig).max():.2f}")


if __name__ == "__main__":
    main()
