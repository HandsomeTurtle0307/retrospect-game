"""程序化合成主菜单音乐 —— lo-fi / jazz-hop 风格（约 44 秒无缝循环）。

用法：
    python tools/gen_music.py
输出：
    assets/audio/music/menu_theme.wav

参考的是一种"氛围"：温暖的电钢琴、略摇摆的鼓、唱针噪声、克制的低音 ——
类似 Otokaze 那一类日系 lo-fi hip-hop 的织体。
**旋律与和声进行都是原创**，不复制任何现成曲目的乐句（版权问题，
而且这个项目是 GPL，没必要在素材上留隐患）。

规格：88 BPM / 16 小节 / 4-4 拍 / 八分音符带 swing
结构：
    第 1-2 小节   电钢琴 + 低音，鼓还没进
    第 3-12 小节  鼓组 + 主旋律（F 大调五声）
    第 13-16 小节 旋律离场，回到电钢琴与噪声，接回开头
"""

from pathlib import Path
import wave

import numpy as np

SR = 32000
BPM = 88.0
BEAT = 60.0 / BPM
BAR = BEAT * 4
BARS = 16
SECONDS = BAR * BARS
FADE = 2.5
SWING = 0.16
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "music"

NOTES = {
    "F1": 43.65, "C2": 65.41, "D2": 73.42, "F2": 87.31, "G2": 98.00, "A2": 110.00,
    "Bb2": 116.54, "C3": 130.81, "D3": 146.83, "F3": 174.61, "G3": 196.00, "A3": 220.00,
    "Bb3": 233.08, "E4": 329.63, "C4": 261.63, "D4": 293.66, "F4": 349.23, "G4": 392.00, "A4": 440.00,
    "Bb4": 466.16, "C5": 523.25, "D5": 587.33, "F5": 698.46,
}

# 每两小节一个和弦（F 大调，全部 maj7 / m7 / 9，没有半音摩擦）
CHORDS = [
    (["F2", "C3", "A3", "C4", "G4"], "F2"),      # Fmaj9
    (["D2", "A2", "F3", "A3", "C4"], "D2"),      # Dm7
    (["G2", "D3", "Bb3", "D4", "F4"], "G2"),     # Gm7
    (["C3", "G3", "Bb3", "D4", "E4"], "C3"),     # C9
    (["F2", "C3", "A3", "C4", "G4"], "F2"),      # Fmaj9
    (["Bb2", "F3", "D4", "F4", "A4"], "Bb2"),    # Bbmaj7
    (["G2", "D3", "Bb3", "D4", "F4"], "G2"),     # Gm7
    (["C3", "G3", "Bb3", "D4", "E4"], "C3"),     # C9
]

# 主旋律：（起始拍, 音名, 时值拍）
MELODY = [
    (16.0, "C5", 1.5), (17.5, "A4", 0.5), (18.0, "G4", 1.0), (19.0, "F4", 1.0),
    (20.0, "G4", 1.0), (21.0, "A4", 1.0), (22.0, "C5", 2.0),
    (24.0, "D5", 1.5), (25.5, "C5", 0.5), (26.0, "A4", 2.0),
    (28.0, "F4", 1.0), (29.0, "G4", 1.0), (30.0, "A4", 2.0),
    (32.0, "C5", 1.0), (33.0, "D5", 1.0), (34.0, "C5", 1.0), (35.0, "A4", 1.0),
    (36.0, "G4", 2.0), (38.0, "F4", 2.0),
    (40.0, "A4", 1.5), (41.5, "G4", 0.5), (42.0, "F4", 2.0),
    (44.0, "C4", 4.0),
]


def freq(name: str) -> float:
    return NOTES[name]


def n_samples(seconds: float) -> int:
    return int(seconds * SR)


def swing_time(beat: float) -> float:
    """反拍八分音符往后推一点，得到 swing 律动。"""
    pos = beat % 1.0
    if abs(pos - 0.5) < 0.01:
        return (beat - pos + 0.5 + SWING) * BEAT
    return beat * BEAT


def wrap_add(target: np.ndarray, buf: np.ndarray, start: int, gain: float = 1.0) -> None:
    n = len(target)
    end = start + len(buf)
    if end <= n:
        target[start:end] += buf * gain
    else:
        head = n - start
        target[start:] += buf[:head] * gain
        target[: end - n] += buf[head:] * gain


# ---------------- 乐器 ----------------

def rhodes(name: str, seconds: float, rng: np.random.Generator) -> np.ndarray:
    length = n_samples(seconds)
    t = np.arange(length) / SR
    f0 = freq(name)
    wobble = 1.0 + 0.0022 * np.sin(2 * np.pi * 5.1 * t + rng.uniform(0, 6.28))
    phase = 2 * np.pi * np.cumsum(f0 * wobble) / SR
    voice = np.sin(phase) + 0.30 * np.sin(2 * phase) + 0.09 * np.sin(3 * phase)
    env = np.minimum(1.0, t / 0.012) * np.exp(-t * 1.05)
    env *= np.minimum(1.0, np.maximum(0.0, (seconds - t) / 0.35))
    return voice * env


def bass(name: str, seconds: float) -> np.ndarray:
    length = n_samples(seconds)
    t = np.arange(length) / SR
    f0 = freq(name) / 2.0
    voice = np.sin(2 * np.pi * f0 * t) + 0.26 * np.sin(4 * np.pi * f0 * t)
    env = np.minimum(1.0, t / 0.02) * np.exp(-t * 1.5)
    env *= np.minimum(1.0, np.maximum(0.0, (seconds - t) / 0.25))
    return voice * env


def kick() -> np.ndarray:
    length = n_samples(0.26)
    t = np.arange(length) / SR
    sweep = 95.0 * np.exp(-t * 22.0) + 42.0
    return np.sin(2 * np.pi * np.cumsum(sweep) / SR) * np.exp(-t * 13.0) * np.minimum(1.0, t / 0.004)


def brush(rng: np.random.Generator, seconds: float = 0.14) -> np.ndarray:
    length = n_samples(seconds)
    noise = rng.normal(0.0, 1.0, length)
    spec = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(length, 1.0 / SR)
    spec *= np.exp(-((freqs - 3200.0) ** 2) / (2 * 2200.0 ** 2))
    body = np.fft.irfft(spec, length)
    body /= max(np.abs(body).max(), 1e-9)
    env = np.minimum(1.0, np.arange(length) / SR / 0.006) * np.exp(-np.arange(length) / SR * 26.0)
    return body * env


def hat(rng: np.random.Generator) -> np.ndarray:
    length = n_samples(0.05)
    noise = rng.normal(0.0, 1.0, length)
    spec = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(length, 1.0 / SR)
    spec *= np.exp(-((freqs - 8500.0) ** 2) / (2 * 2500.0 ** 2))
    out = np.fft.irfft(spec, length)
    out /= max(np.abs(out).max(), 1e-9)
    return out * np.exp(-np.arange(length) / SR * 110.0)


def vinyl(n: int, rng: np.random.Generator) -> np.ndarray:
    hiss = rng.normal(0.0, 1.0, n) * 0.006
    spec = np.fft.rfft(hiss)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    spec *= np.sqrt(freqs / (freqs + 900.0))
    hiss = np.fft.irfft(spec, n)

    clicks = np.zeros(n)
    for _ in range(int(SECONDS * 7)):
        at = int(rng.uniform(0, n - 200))
        clicks[at:at + 120] += rng.normal(0.0, 1.0, 120) * np.exp(-np.arange(120) / 25.0) * 0.05
    return hiss + clicks


# ---------------- 编曲 ----------------

def build(n: int, rng: np.random.Generator) -> np.ndarray:
    mix = np.zeros(n)

    for index, (voicing, _b) in enumerate(CHORDS):
        bar = index * 2
        for offset in (0.0, 1.5, 2.5):
            at = bar * 4 + offset
            # 跳过和弦最低音：那一层交给贝斯，避免 120-500Hz 堆成一团
            for note_name in voicing[1:]:
                wrap_add(mix, rhodes(note_name, 2.6, rng), n_samples(swing_time(at)), 0.062)

    for index, (_voicing, bass_name) in enumerate(CHORDS):
        bar = index * 2
        fifth = freq(bass_name) * 1.5
        wrap_add(mix, bass(bass_name, 1.5), n_samples(bar * 4 * BEAT), 0.22)
        wrap_add(mix, bass(bass_name, 1.0), n_samples(swing_time(bar * 4 + 2.5)), 0.16)
        quick_len = n_samples(0.35)
        quick = np.sin(2 * np.pi * fifth * np.arange(quick_len) / SR) * np.exp(
            -np.arange(quick_len) / SR * 9.0) * 0.10
        wrap_add(mix, quick, n_samples((bar * 4 + 3.0) * BEAT), 0.6)

    for bar in range(2, BARS):
        for beat_at in (0.0, 2.5):
            wrap_add(mix, kick(), n_samples((bar * 4 + beat_at) * BEAT), 0.42)
        for beat_at in (1.0, 3.0):
            wrap_add(mix, brush(rng), n_samples((bar * 4 + beat_at) * BEAT), 0.28)
        for step in range(8):
            at = bar * 4 + step * 0.5
            gain = 0.22 if step % 2 == 0 else 0.13
            wrap_add(mix, hat(rng), n_samples(swing_time(at)), gain)

    for beat_at, name, beats in MELODY:
        length = beats * BEAT + 0.9
        count = n_samples(length)
        t = np.arange(count) / SR
        f0 = freq(name)
        vibrato = 1.0 + 0.004 * np.sin(2 * np.pi * 5.2 * t)
        phase = 2 * np.pi * np.cumsum(f0 * vibrato) / SR
        voice = np.sin(phase) + 0.22 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase)
        env = np.minimum(1.0, t / 0.03) * np.exp(-t * 0.9)
        env *= np.minimum(1.0, np.maximum(0.0, (length - t) / 0.4))
        wrap_add(mix, voice * env, n_samples(swing_time(beat_at)), 0.16)

    # 空气层：让画面听起来"有空间"，不是干贴的
    air = rng.normal(0.0, 1.0, n)
    air_spec = np.fft.rfft(air)
    air_freqs = np.fft.rfftfreq(n, 1.0 / SR)
    air_spec *= np.exp(-((air_freqs - 4200.0) ** 2) / (2 * 2600.0 ** 2))
    air = np.fft.irfft(air_spec, n)
    mix += air / max(np.abs(air).max(), 1e-9) * 0.012

    mix += vinyl(n, rng)

    spec = np.fft.rfft(mix.astype(np.float32))
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    spec *= (1.0 + 0.9 * (freqs / (freqs + 2500.0))) / (1.0 + (freqs / 11000.0) ** 2)
    spec *= 1.0 - np.exp(-((freqs / 40.0) ** 2))
    mix = np.fft.irfft(spec, n).astype(np.float32)
    del spec

    return mix


def crossfade_loop(signal: np.ndarray, fade_len: int) -> np.ndarray:
    body = signal[:-fade_len].copy()
    tail = signal[-fade_len:]
    curve = np.linspace(0.0, np.pi / 2, fade_len)[:, None]
    body[:fade_len] = body[:fade_len] * np.sin(curve) ** 2 + tail * np.cos(curve) ** 2
    return body


def main() -> None:
    n = n_samples(SECONDS + FADE)
    left = build(n, np.random.default_rng(20261130))
    right = build(n, np.random.default_rng(20261131))

    stereo = np.stack([left, right], axis=1)
    stereo = stereo / max(np.abs(stereo).max(), 1e-9) * 0.72
    stereo = crossfade_loop(stereo, n_samples(FADE))

    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / "menu_theme.wav"
    pcm = (stereo * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())

    mono = stereo.mean(axis=1)
    win = n_samples(4)
    levels = [float(np.sqrt((mono[i:i + win] ** 2).mean())) for i in range(0, len(mono) - win, win)]
    print(f"written: {path}")
    print(f"{SECONDS:.1f}s / {BARS} 小节 / {BPM:.0f} BPM | RMS {np.sqrt((mono ** 2).mean()):.3f}")
    print(f"4s 窗 RMS {min(levels):.3f}–{max(levels):.3f} | "
          f"接缝 {abs(mono[0] - mono[-1]):.4f}（相邻样本差 {np.abs(np.diff(mono)).mean():.4f}）")


if __name__ == "__main__":
    main()
