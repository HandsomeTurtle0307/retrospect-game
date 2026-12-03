"""程序化合成家场景的窗外/楼道环境音。

设计原则：
  · 全部是"隔着一层窗/一堵墙"听到的：远景低通、轻回声、音量压低；
  · 人声/叫卖只保留音节轮廓和共振峰，刻意听不清内容；
  · 循环层首尾做等功率交叉淡化，接缝不出现"咔"；
  · 不用可辨识的旋律或纯正弦提示音。

用法：
    python tools/gen_ambience.py            # 生成全部
    python tools/gen_ambience.py traffic    # 只生成某一项（名字见 TARGETS）

输出：assets/audio/ambience/
    amb_traffic_loop.wav      远处车流（持续低频）
    amb_cicada_loop.wav       蝉鸣（白天）
    amb_cricket_loop.wav      蟋蟀（夜晚）
    sfx_scooter_pass.wav      电动车驶过 + 刹车
    sfx_upstairs_steps.wav    楼上脚步（隔天花）
"""

from __future__ import annotations

import sys
import wave
from pathlib import Path

import numpy as np

SR = 22050
SEED = 20261202
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "ambience"
RNG = np.random.default_rng(SEED)


# ---------------- 基础工具 ----------------

def noise(n: int, seed: int) -> np.ndarray:
    return np.random.default_rng(seed).standard_normal(n)


def spectral(x: np.ndarray, shape) -> np.ndarray:
    """对 1D/2D 信号做频域整形，shape(freqs)->mask。"""
    n = x.shape[0]
    spec = np.fft.rfft(x, axis=0)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    mask = shape(freqs)
    if x.ndim > 1:
        mask = mask[:, None]
    return np.fft.irfft(spec * mask, n=n, axis=0)


def band(x: np.ndarray, lo: float | None, hi: float | None, order: int = 2) -> np.ndarray:
    def shape(f: np.ndarray) -> np.ndarray:
        m = np.ones_like(f)
        if lo is not None and lo > 0:
            m *= 1.0 / (1.0 + (lo / np.maximum(f, 1e-6)) ** (2 * order))
        if hi is not None and hi > 0:
            m *= 1.0 / (1.0 + (f / hi) ** (2 * order))
        return m

    return spectral(x, shape)


def env_slow(n: int, period: float, lo: float, hi: float, seed: int) -> np.ndarray:
    r = np.random.default_rng(seed)
    count = max(3, int(n / SR / period) + 1)
    points = r.uniform(lo, hi, count)
    return np.interp(np.linspace(0, count - 1, n), np.arange(count), points)


def echo(x: np.ndarray, taps=((0.16, 0.32), (0.31, 0.15))) -> np.ndarray:
    y = x.copy()
    for delay, gain in taps:
        d = int(delay * SR)
        if d <= 0 or d >= len(x):
            continue
        y[d:] += x[:-d] * gain
    return y


def pan_mono(x: np.ndarray, pan) -> np.ndarray:
    """把单声道按时间变化的 pan(-1..1) 铺成等功率立体声。"""
    p = np.asarray(pan, dtype=np.float64)
    if p.ndim == 0:
        p = np.full(len(x), float(p))
    angle = (p + 1.0) * np.pi / 4.0
    return np.stack([x * np.cos(angle), x * np.sin(angle)], axis=1)


def fade_edges(x: np.ndarray, ms: float = 12.0) -> np.ndarray:
    n = max(1, int(ms / 1000.0 * SR))
    if x.ndim > 1:
        x[:n] *= np.linspace(0, 1, n)[:, None]
        x[-n:] *= np.linspace(1, 0, n)[:, None]
    else:
        x[:n] *= np.linspace(0, 1, n)
        x[-n:] *= np.linspace(1, 0, n)
    return x


# 五个元音的共振峰（F1, F2, F3），用来做"人声"的声道形状
VOWELS = [
    (700.0, 1200.0, 2600.0),   # a
    (500.0, 1800.0, 2500.0),   # e
    (320.0, 2200.0, 3000.0),   # i
    (520.0, 900.0, 2400.0),    # o
    (360.0, 700.0, 2300.0),    # u
]


def glottal_source(n: int, f0_start: float, f0_end: float, seed: int) -> np.ndarray:
    """声带脉冲：带抖动的锯齿波，提供人声的基频与谐波。"""
    r = np.random.default_rng(seed)
    t = np.linspace(0.0, 1.0, n)
    f0 = np.interp(t, [0.0, 0.25, 0.7, 1.0],
                   [f0_start, f0_start * 1.02, f0_end * 1.05, f0_end])
    jitter = 1.0 + 0.012 * band(noise(n, seed + 1), 1.0, 40.0, order=2)
    phase = 2.0 * np.pi * np.cumsum(f0 * jitter) / SR
    saw = 2.0 * (phase / (2.0 * np.pi) - np.floor(phase / (2.0 * np.pi))) - 1.0
    return band(saw, 70.0, 4200.0, order=2)


def formant_vowel(n: int, f0_start: float, f0_end: float, formants, seed: int,
                  breath: float = 0.06) -> np.ndarray:
    """声带源 + 三个共振峰 + 一点气声：不是噪声摩擦，而是有基频的"人声"。"""
    src = glottal_source(n, f0_start, f0_end, seed)
    out = np.zeros(n)
    for index, (center, width, gain) in enumerate(
            [(formants[0], 110.0, 1.0), (formants[1], 170.0, 0.55),
             (formants[2], 230.0, 0.3)]):
        out += band(src, center - width, center + width, order=2) * gain
    out += band(noise(n, seed + 2), 400.0, 3500.0, order=2) * breath
    return out


def voice_syllable(dur: float, f0: float, seed: int) -> np.ndarray:
    """一个带元音滑动（双元音）的音节，比固定共振峰更像说话。"""
    r = np.random.default_rng(seed)
    n = max(1, int(dur * SR))
    split = max(1, int(n * 0.55))
    v1 = VOWELS[int(r.integers(0, len(VOWELS)))]
    v2 = VOWELS[int(r.integers(0, len(VOWELS)))]
    f0s = f0 * r.uniform(0.92, 1.08)
    f0e = f0 * r.uniform(0.80, 1.00)
    a = formant_vowel(split, f0s, (f0s + f0e) * 0.5, v1, seed, breath=r.uniform(0.04, 0.09))
    b = formant_vowel(n - split, (f0s + f0e) * 0.5, f0e, v2, seed + 1,
                      breath=r.uniform(0.04, 0.09))
    x = np.zeros(n + split)
    x[:split] += a
    x[split:split + len(b)] += b
    x = x[:n]
    t = np.arange(n) / SR
    x *= np.minimum(1.0, t / 0.012) * np.exp(-t * 2.2)
    if r.random() < 0.36:
        cn = int(0.026 * SR)
        con = band(noise(cn, seed + 7), 700.0, 3200.0, order=2) * np.hanning(cn)
        x[:cn] += con * 0.35
    if r.random() < 0.2:
        cn = int(0.02 * SR)
        con = band(noise(cn, seed + 8), 900.0, 3600.0, order=2) * np.hanning(cn)
        x[-cn:] += con * 0.2
    return x


def loopify(x: np.ndarray, fade: float = 1.5) -> np.ndarray:
    """把尾巴的"未来"样本等功率淡化进开头，得到无缝循环。

    x 长度 = 循环长度 + fade；返回值长度 = 循环长度。
    """
    n = int(fade * SR)
    length = x.shape[0] - n
    body = x[:length].copy()
    head = body[:n].copy()
    future = x[length:length + n].copy()
    t = np.linspace(0.0, np.pi / 2.0, n)
    if x.ndim > 1:
        t = t[:, None]
    body[:n] = head * np.sin(t) + future * np.cos(t)
    return body


def save(name: str, x: np.ndarray, stereo: bool = True, target_rms: float | None = None) -> Path:
    x = np.asarray(x, dtype=np.float64)
    if stereo and x.ndim == 1:
        x = np.stack([x, x], axis=1)
    if not stereo and x.ndim > 1:
        x = x.mean(axis=1)
    if target_rms is not None:
        cur = float(np.sqrt((x ** 2).mean()))
        x = x / max(cur, 1e-9) * target_rms
        peak = float(np.max(np.abs(x))) if x.size else 1.0
        if peak > 0.95:
            x *= 0.95 / peak
    else:
        peak = float(np.max(np.abs(x))) if x.size else 1.0
        x = x / max(peak, 1e-9) * 0.5
    pcm = (np.clip(x, -1.0, 1.0) * 32767.0).astype("<i2")
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1 if x.ndim == 1 else 2)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())
    return path


# ---------------- 持续层 ----------------

def traffic(length: float = 24.0) -> np.ndarray:
    """远处车流：布朗噪声低频底 + 偶发的远处驶过。"""
    n = int((length + 2.0) * SR)
    out = np.zeros((n, 2))
    for ch in range(2):
        r = np.random.default_rng(100 + ch)
        brown = np.cumsum(r.standard_normal(n))
        brown -= np.linspace(brown[0], brown[-1], n)
        brown = band(brown, 28.0, 180.0, order=2)
        brown *= env_slow(n, 9.5, 0.55, 1.0, 110 + ch)
        # 中频一层：低频在笔记本/小喇叭上几乎听不见，留一点 150~650Hz 的"车流层"
        mid = band(r.standard_normal(n), 150.0, 650.0, order=2)
        mid *= env_slow(n, 11.0, 0.35, 0.8, 130 + ch)
        brown /= max(np.sqrt((brown ** 2).mean()), 1e-9)
        mid /= max(np.sqrt((mid ** 2).mean()), 1e-9)
        out[:, ch] = brown * 0.6 + mid * 0.4
    # 远处车辆：低频车身 + 轮胎噪声，从左或右掠过
    for k, (start, dur, gain) in enumerate([(2.5, 5.0, 0.42), (11.0, 6.0, 0.35), (19.5, 4.5, 0.3)]):
        i0 = int(start * SR)
        ln = int(dur * SR)
        if i0 + ln >= n:
            continue
        t = np.linspace(0, np.pi, ln)
        swell = np.sin(t) ** 2 * gain
        road = band(noise(ln, 200 + k), 140.0, 900.0, order=2) * swell
        direction = -1.0 if k % 2 == 0 else 1.0
        pan = np.linspace(-0.55 * direction, 0.55 * direction, ln)
        out[i0:i0 + ln] += pan_mono(road, pan)
    out = band(out, 22.0, 1200.0, order=1)
    out *= env_slow(n, 13.0, 0.82, 1.0, 120)[:, None]
    return loopify(out)


def wind_leaves(length: float = 24.0) -> np.ndarray:
    """风吹树叶：底噪 + 大量高频"叶片摩擦"颗粒，避免一团闷噪声。"""
    n = int((length + 2.0) * SR)
    out = np.zeros((n, 2))
    for ch in range(2):
        r = np.random.default_rng(300 + ch)
        gust = env_slow(n, 6.5, 0.15, 1.0, 310 + ch)
        bed = band(r.standard_normal(n), 300.0, 4200.0, order=2) * 0.32
        air = band(r.standard_normal(n), 4200.0, 9000.0, order=2) * 0.10
        grains = np.zeros(n)
        count = int(length * 48)
        for _ in range(count):
            pos = int(r.integers(0, max(1, n - 1)))
            ln = int(r.uniform(0.004, 0.018) * SR)
            if pos + ln >= n:
                continue
            grain = band(noise(ln, int(r.integers(0, 1 << 30))), 1800.0, 8500.0, order=2)
            grains[pos:pos + ln] += grain * np.hanning(ln) * r.uniform(0.12, 1.0) * gust[pos]
        out[:, ch] = (bed + air) * gust + grains
    out = band(out, 180.0, 9000.0, order=2)
    return loopify(out)


def cicada(length: float = 20.0) -> np.ndarray:
    """蝉：带噪声 + 80~110Hz 振翅调制 + 慢起伏，不用纯音。"""
    n = int((length + 2.0) * SR)
    out = np.zeros(n)
    for k, (f0, am_rate, level) in enumerate([(4700.0, 82.0, 0.9), (5600.0, 96.0, 0.7), (6400.0, 74.0, 0.5)]):
        r = np.random.default_rng(400 + k)
        carrier = band(r.standard_normal(n), f0 - 650.0, f0 + 850.0, order=2)
        am = 0.55 + 0.45 * np.sin(2 * np.pi * am_rate * np.arange(n) / SR + r.uniform(0, 6.28))
        swell = env_slow(n, 4.5 + k, 0.08, 1.0, 410 + k)
        out += carrier * am * swell * level
    out = band(out, 3200.0, 7800.0, order=2)
    return loopify(fade_edges(out))


def cricket(length: float = 20.0) -> np.ndarray:
    """蟋蟀：带通噪声的短脉冲串，多只、不同节奏与方位。"""
    n = int((length + 2.0) * SR)
    out = np.zeros(n)
    for k, (f0, level, chirp_gap) in enumerate([(4300.0, 0.7, 0.85), (3900.0, 0.5, 1.25), (4700.0, 0.4, 1.6)]):
        r = np.random.default_rng(500 + k)
        carrier = band(r.standard_normal(n), f0 - 260.0, f0 + 360.0, order=2)
        env = np.zeros(n)
        i = int(r.uniform(0.0, chirp_gap) * SR)
        while i < n:
            for _ in range(int(r.integers(3, 6))):
                ln = int(0.024 * SR)
                if i + ln >= n:
                    break
                env[i:i + ln] += np.hanning(ln) * r.uniform(0.7, 1.0)
                i += ln + int(0.014 * SR)
            i += int(chirp_gap * SR * r.uniform(0.75, 1.35))
        out += carrier * env * level
    # 很轻的夜间空气底
    out += band(noise(n, 590), 120.0, 900.0, order=1) * 0.03
    return loopify(fade_edges(out))


def voice_far(length: float = 30.0) -> np.ndarray:
    """远处人声：声带基频 + 共振峰的音节，只保留"说话"的轮廓，听不清内容。"""
    n = int((length + 2.0) * SR)
    out = np.zeros((n, 2))
    for k in range(9):
        r = np.random.default_rng(600 + k)
        pan = r.uniform(-0.8, 0.8)
        f0_base = r.uniform(105.0, 190.0)
        i = int(r.uniform(0.0, 2.0) * SR)
        while i < n:
            syllables = int(r.integers(2, 7))
            for _ in range(syllables):
                dur = r.uniform(0.085, 0.23)
                ln = int(dur * SR)
                if i + ln >= n:
                    break
                syl = voice_syllable(dur, f0_base * r.uniform(0.92, 1.1),
                                     int(r.integers(0, 1 << 30)))
                out[i:i + ln] += pan_mono(syl * r.uniform(0.45, 0.9), pan)
                i += ln + int(r.uniform(0.035, 0.12) * SR)
            i += int(r.uniform(0.8, 2.8) * SR)
        # 偶尔一声呼唤：两个长元音，音高上扬，仍然没有词
        for _ in range(int(r.integers(1, 3))):
            start = int(r.uniform(2.0, length - 2.5) * SR)
            ln = int(0.55 * SR)
            if start + ln >= n:
                continue
            vowel = VOWELS[int(r.integers(0, len(VOWELS)))]
            call = formant_vowel(ln, f0_base * 1.1, f0_base * 1.45, vowel,
                                 int(r.integers(0, 1 << 30)), breath=0.05)
            call *= np.hanning(ln) * 0.5
            out[start:start + ln] += pan_mono(call, pan * 0.8)
    # 一层极低的"人群底噪"，把孤单的声部粘成熙熙攘攘
    bed = band(noise(n, 690), 180.0, 1400.0, order=2) * 0.035
    out += np.stack([bed, bed], axis=1)
    out = band(out, 100.0, 2000.0, order=2)
    out = echo(out, ((0.16, 0.32), (0.32, 0.18), (0.54, 0.1)))
    return loopify(fade_edges(out))


# ---------------- 一次性事件 ----------------

def scooter() -> np.ndarray:
    """低速电动车：低频电机嗡鸣 + 齿轮细啸 + 轮胎噪声，不是警报器。"""
    n = int(7.0 * SR)
    t = np.arange(n) / SR
    # 电机基频只在 220~320Hz 之间轻微起伏，不做长距离扫频
    freq = np.interp(t, [0.0, 1.8, 3.4, 5.0, 7.0], [225.0, 305.0, 285.0, 250.0, 230.0])
    phase = 2 * np.pi * np.cumsum(freq) / SR
    motor = np.sin(phase) + 0.35 * np.sin(2 * phase) + 0.15 * np.sin(3 * phase)
    motor *= 0.85 + 0.15 * np.sin(2 * np.pi * 43.0 * t)
    motor *= np.interp(t, [0, 1.7, 3.6, 7.0], [0.04, 0.55, 0.42, 0.03])
    # 齿轮高频细啸：带噪声而不是纯音
    gear = band(noise(n, 702), 900.0, 2100.0, order=2)
    gear *= (0.6 + 0.4 * np.sin(2 * np.pi * 57.0 * t)) \
        * np.interp(t, [0, 1.7, 3.6, 7.0], [0.02, 0.18, 0.14, 0.01])
    road = band(noise(n, 700), 120.0, 1000.0, order=2)
    road *= np.interp(t, [0, 1.8, 3.6, 7.0], [0.02, 0.45, 0.3, 0.02])
    tire = band(noise(n, 703), 1500.0, 4200.0, order=2)
    tire *= np.interp(t, [0, 1.8, 3.6, 7.0], [0.01, 0.12, 0.09, 0.01])
    brake = np.zeros(n)
    i0 = int(4.15 * SR)
    ln = int(0.5 * SR)
    if i0 + ln < n:
        bt = np.arange(ln) / SR
        squeal = band(noise(ln, 701), 2300.0, 4800.0, order=2)
        am = 0.55 + 0.45 * np.sin(2 * np.pi * 29.0 * bt)
        brake[i0:i0 + ln] = squeal * am * np.exp(-bt * 10.0) * 0.35
    x = motor * 0.55 + gear + road * 0.4 + tire + brake
    pan = np.interp(t, [0, 1.8, 3.5, 7.0], [-0.65, -0.25, 0.35, 0.7])
    out = pan_mono(x, pan)
    out = band(out, 80.0, 5200.0, order=2)
    return echo(out, ((0.19, 0.22), (0.38, 0.1)))


def dog_bark() -> np.ndarray:
    """远处狗吠：声带脉冲快速下滑 + 口腔共振，不是正弦鼓点。"""
    n = int(4.2 * SR)
    out = np.zeros(n)
    for k, start in enumerate([0.3, 1.0, 1.8]):
        i0 = int(start * SR)
        ln = int(0.24 * SR)
        t = np.arange(ln) / SR
        f0 = 235.0 + k * 15.0
        bark = formant_vowel(ln, f0, f0 * 0.55, VOWELS[0], 800 + k, breath=0.14)
        bark += band(noise(ln, 810 + k), 180.0, 2600.0, order=2) * np.exp(-t * 18.0) * 0.45
        bark *= 0.72 + 0.28 * np.sin(2 * np.pi * 31.0 * t)
        bark = np.tanh(3.2 * bark)
        bark *= (1.0 - np.exp(-t * 220.0)) * np.exp(-t * 14.0)
        out[i0:i0 + ln] += bark * (0.95 - k * 0.12)
    out = band(out, 120.0, 2800.0, order=2)
    return echo(out, ((0.24, 0.35), (0.47, 0.16)))


def corridor_steps() -> np.ndarray:
    n = int(7.0 * SR)
    out = np.zeros(n)
    r = np.random.default_rng(900)
    i = int(0.4 * SR)
    for step in range(9):
        ln = int(0.10 * SR)
        if i + ln >= n:
            break
        t = np.arange(ln) / SR
        thump = np.sin(2 * np.pi * r.uniform(82.0, 112.0) * t) * np.exp(-t * 34.0)
        click = band(noise(ln, 910 + step), 700.0, 2800.0, order=2) * np.exp(-t * 70.0)
        out[i:i + ln] += (thump * 0.8 + click * 0.5) * (1.0 - step * 0.04)
        i += int(r.uniform(0.46, 0.58) * SR)
    pan = np.interp(np.arange(n) / SR, [0, 3.0, 5.0, 7.0], [-0.45, -0.15, 0.35, 0.5])
    out = pan_mono(out, pan)
    out = band(out, 70.0, 1800.0, order=2)
    return echo(out, ((0.14, 0.2),))


def upstairs_steps() -> np.ndarray:
    n = int(8.0 * SR)
    out = np.zeros(n)
    r = np.random.default_rng(920)
    i = int(0.5 * SR)
    for step in range(7):
        ln = int(0.14 * SR)
        if i + ln >= n:
            break
        t = np.arange(ln) / SR
        thump = np.sin(2 * np.pi * r.uniform(58.0, 76.0) * t) * np.exp(-t * 22.0)
        creak = band(noise(ln, 930 + step), 180.0, 620.0, order=2) * np.exp(-t * 12.0) * 0.25
        out[i:i + ln] += thump * 0.9 + creak
        i += int(r.uniform(0.62, 0.78) * SR)
    out = band(out, 40.0, 700.0, order=2)
    return echo(out, ((0.2, 0.25),))


def home_door() -> np.ndarray:
    """家门开关：短促的把手/门闩、短吱呀、低频闷响；不要拖行的长噪声。"""
    n = int(3.2 * SR)
    out = np.zeros(n)
    r = np.random.default_rng(980)

    def click(at: float, gain: float, lo: float = 1100.0) -> None:
        i = int(at * SR)
        ln = int(0.05 * SR)
        if i + ln >= n:
            return
        tt = np.arange(ln) / SR
        out[i:i + ln] += band(noise(ln, int(r.integers(0, 1 << 30))), lo, 3800.0, order=2) \
            * np.exp(-tt * 70.0) * gain

    def creak(at: float, dur: float, gain: float, lo: float, hi: float, rate: float) -> None:
        i = int(at * SR)
        ln = int(dur * SR)
        if i + ln >= n:
            return
        tt = np.arange(ln) / SR
        body = band(noise(ln, int(r.integers(0, 1 << 30))), lo, hi, order=2)
        body *= (0.55 + 0.45 * np.sin(2 * np.pi * rate * tt)) * np.hanning(ln)
        out[i:i + ln] += body * gain

    def thud(at: float, dur: float, gain: float) -> None:
        i = int(at * SR)
        ln = int(dur * SR)
        if i + ln >= n:
            return
        tt = np.arange(ln) / SR
        body = band(noise(ln, int(r.integers(0, 1 << 30))), 55.0, 210.0, order=2) * np.exp(-tt * 22.0)
        body += np.sin(2 * np.pi * 68.0 * tt) * np.exp(-tt * 26.0) * 0.5
        out[i:i + ln] += body * gain

    # 开门：把手 -> 短门轴声 -> 轻碰
    click(0.12, 0.55)
    click(0.19, 0.28, 700.0)
    creak(0.3, 0.2, 0.42, 500.0, 1700.0, 3.8)
    thud(0.62, 0.3, 0.5)

    # 关门：门闩 -> 短门轴声 -> 闷响 -> 落锁
    click(1.42, 0.4, 900.0)
    creak(1.52, 0.16, 0.34, 450.0, 1500.0, 4.6)
    thud(1.95, 0.36, 0.75)
    click(2.2, 0.5, 800.0)
    click(2.27, 0.22, 1800.0)

    out = band(out, 45.0, 3600.0, order=2)
    return echo(out, ((0.15, 0.2), (0.31, 0.09)))


def car_horn() -> np.ndarray:
    """远处汽车喇叭：一长一短的双音，多谐波 + 轻微失真 + 道路回声。"""
    n = int(3.2 * SR)
    out = np.zeros(n)
    for start, dur, gain in [(0.25, 0.55, 0.55), (1.15, 0.30, 0.42)]:
        i0 = int(start * SR)
        ln = int(dur * SR)
        t = np.arange(ln) / SR
        horn = np.zeros(ln)
        for h in range(1, 11):
            horn += (np.sin(2 * np.pi * 335.0 * h * t) / h
                     + 0.9 * np.sin(2 * np.pi * 415.0 * h * t) / h)
        horn *= 1.0 + 0.008 * np.sin(2 * np.pi * 5.0 * t)
        horn = np.tanh(1.6 * horn)
        attack = np.minimum(1.0, t / 0.01)
        release = np.clip((dur - t) / 0.07, 0.0, 1.0)
        click = band(noise(ln, int(990 + start * 100)), 900.0, 3200.0, order=2) \
            * np.exp(-t * 150.0) * 0.25
        out[i0:i0 + ln] += (horn * 0.32 + click) * attack * release * gain
    out = band(out, 220.0, 3600.0, order=2)
    return echo(pan_mono(out, -0.25), ((0.24, 0.35), (0.49, 0.16)))


def vendor_call() -> np.ndarray:
    """远处小贩叫卖：三个上扬音节 + 廉价扩音器的带通/失真，只有人声轮廓。"""
    n = int(6.0 * SR)
    out = np.zeros(n)
    r = np.random.default_rng(985)
    for start in [0.5, 3.1]:
        i0 = int(start * SR)
        for idx, dur in enumerate([0.3, 0.22, 0.42]):
            ln = int(dur * SR)
            if i0 + ln >= n:
                break
            f0 = [255.0, 285.0, 330.0][idx]
            syl = voice_syllable(dur, f0, int(r.integers(0, 1 << 30)))
            out[i0:i0 + ln] += syl * [0.7, 0.65, 0.8][idx]
            i0 += ln + int(0.07 * SR)
    out = band(out, 320.0, 2100.0, order=2)
    out = np.tanh(out * 1.5)
    out = echo(out, ((0.26, 0.42), (0.52, 0.2), (0.79, 0.09)))
    return pan_mono(out, -0.4)


# ---------------- 输出与自检 ----------------

def report(path: Path) -> str:
    with wave.open(str(path), "rb") as f:
        frames = f.getnframes()
        channels = f.getnchannels()
        data = np.frombuffer(f.readframes(frames), dtype="<i2").astype(np.float64) / 32768.0
    data = data.reshape(-1, channels)
    mono = data.mean(axis=1)
    peak = float(np.max(np.abs(data)))
    rms = float(np.sqrt((mono ** 2).mean()))
    seam = float(abs(mono[0] - mono[-1]))
    step = float(np.abs(np.diff(mono)).mean())
    spec = np.abs(np.fft.rfft(mono))
    freqs = np.fft.rfftfreq(len(mono), 1.0 / SR)
    centroid = float((freqs * spec).sum() / (spec.sum() + 1e-12))
    low = float(spec[freqs < 200.0].sum() / (spec.sum() + 1e-12))
    return (f"{path.name:26s} {len(mono)/SR:5.1f}s | peak {peak:.2f} | RMS {rms:.3f} | "
            f"seam {seam:.3f}/step {step:.3f} | centroid {centroid:5.0f}Hz | <200Hz {low:4.0%}")


TARGETS = {
    "traffic": lambda: save("amb_traffic_loop", traffic(), stereo=True, target_rms=0.09),
    "cicada": lambda: save("amb_cicada_loop", cicada(), stereo=False, target_rms=0.09),
    "cricket": lambda: save("amb_cricket_loop", cricket(), stereo=False, target_rms=0.09),
    "scooter": lambda: save("sfx_scooter_pass", fade_edges(scooter()), stereo=True),
    "upstairs": lambda: save("sfx_upstairs_steps", fade_edges(upstairs_steps()), stereo=False),
}


def main() -> None:
    targets = sys.argv[1:] or list(TARGETS)
    for name in targets:
        if name not in TARGETS:
            print(f"未知目标：{name}，可选 {', '.join(TARGETS)}")
            continue
        path = TARGETS[name]()
        print(report(path))


if __name__ == "__main__":
    main()
