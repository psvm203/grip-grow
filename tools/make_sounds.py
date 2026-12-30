"""귀한 인형, 피버 타임, 손님, 풍선처럼 축하하는 소리를 만든다. python tools/make_sounds.py [이름 ...]

배경음악과 어울리게 모두 다장조로 맞추고, 오르골과 종소리를 쓴다. 결과는 assets/audio/이름.ogg에 저장한다.
"""
import os
import sys

import numpy as np
import soundfile

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(5)


def freq(note):
    return 440 * 2 ** ((note - 69) / 12)


def times(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def bell(note, seconds=1.2, bright=1.0):
    """오르골. 높은 배음이 먼저 사라진다."""
    t = times(seconds)
    f = freq(note)
    tone = np.sin(2 * np.pi * f * t) * np.exp(-t * 4) + 0.4 * bright * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t * 9) + 0.18 * bright * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 18)
    return tone * np.minimum(1, t * 600)


def pluck(note, seconds=0.6):
    t = times(seconds)
    f = freq(note)
    wave = sum(np.sin(2 * np.pi * f * k * t) / k for k in (1, 2, 3, 4))
    return wave * np.exp(-t * 7) * np.minimum(1, t * 300) * 0.6


def brass(note, seconds):
    """부드러운 나팔. 살짝 벌어지는 두 음을 겹친다."""
    t = times(seconds)
    f = freq(note)
    body = np.zeros_like(t)
    for detune in (0.997, 1.003):
        for k in range(1, 7):
            body += np.sin(2 * np.pi * f * detune * k * t + 0.3 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t * 3)) / k ** (1.25 + 0.7 * np.exp(-t * 14))
    envelope = np.minimum(1, t * 45) * np.minimum(1, (t[-1] - t) * 14)
    return body * envelope * 0.28


def noise(seconds, decay, smooth=1):
    t = times(seconds)
    raw = rng.normal(size=len(t) + smooth)
    raw = np.convolve(raw, np.ones(smooth) / smooth, "same")[:len(t)]
    return raw * np.exp(-t * decay)


def shimmer(seconds, low=84, high=103, count=26):
    """반짝이는 별가루: 높은 종소리를 흩뿌린다."""
    out = np.zeros(int((seconds + 0.6) * RATE))
    scale = [n for n in range(low, high) if n % 12 in (0, 2, 4, 7, 9)]
    for i in range(count):
        at = int((i / count) ** 0.8 * seconds * RATE)
        sound = bell(int(rng.choice(scale)), 0.5, 0.4) * (0.35 + 0.4 * rng.random()) * (1 - i / count * 0.6)
        out[at:at + len(sound)] += sound[:len(out) - at]
    return out


def sweep(start, end, seconds, curve=1.0):
    t = times(seconds)
    f = start * (end / start) ** ((t / seconds) ** curve)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE)


def mix(length, *layers):
    """layers는 (시작 초, 소리, 크기)."""
    out = np.zeros(int(length * RATE))
    for start, sound, gain in layers:
        at = int(start * RATE)
        end = min(len(out), at + len(sound))
        out[at:end] += sound[:end - at] * gain
    tail = int(0.03 * RATE)
    out[-tail:] *= np.linspace(1, 0, tail)
    return out


def echo(sound, delay=0.16, gain=0.28, count=3):
    out = np.concatenate([sound, np.zeros(int(delay * count * RATE))])
    for i in range(1, count + 1):
        at = int(delay * i * RATE)
        out[at:at + len(sound)] += sound * gain ** i
    return out


def fanfare_new():
    """처음 만난 인형: 솔-도-미."""
    return echo(mix(0.95, (0, bell(79, 0.5), 0.6), (0.09, bell(84, 0.5), 0.7), (0.18, bell(88, 0.8), 0.9), (0.18, bell(91, 0.8), 0.45)))


def fanfare_rare():
    """귀한 인형: 짧은 나팔과 종."""
    layers = [(0, brass(67, 0.12), 0.8), (0.13, brass(67, 0.12), 0.8), (0.26, brass(72, 0.16), 0.9), (0.43, brass(76, 0.62), 0.8), (0.43, brass(72, 0.62), 0.6), (0.43, brass(67, 0.62), 0.5)]
    layers += [(0.43 + i * 0.05, bell(n, 0.9), 0.5) for i, n in enumerate((84, 88, 91, 96))]
    return echo(mix(1.5, *layers), gain=0.2)


def fanfare_shiny():
    """반짝이 인형: 별가루가 쏟아지고 나팔이 울린다."""
    layers = [(0, shimmer(1.7), 0.42), (0, sweep(500, 2600, 0.32, 0.7) * np.linspace(0, 1, int(0.32 * RATE)), 0.12)]
    layers += [(0.3 + i * 0.075, bell(n, 0.7), 0.6) for i, n in enumerate((72, 76, 79, 84, 88, 91))]
    for note, gain in ((60, 0.5), (67, 0.6), (72, 0.7), (76, 0.7), (84, 0.35)):
        layers.append((0.78, brass(note, 1.05), gain))
    return echo(mix(2.3, *layers), 0.2, 0.25)


def fever_start():
    """점점 치솟다가 터지는 소리."""
    rise = sweep(180, 1500, 0.62, 1.4) * np.linspace(0.1, 1, int(0.62 * RATE)) ** 1.5
    layers = [(0, rise, 0.2), (0, noise(0.62, -3.0, 3) * 0.1, 0.35), (0.62, noise(0.5, 9, 2), 0.24), (0.62, shimmer(1.0), 0.36)]
    layers += [(i * 0.075, pluck(n), 0.5) for i, n in enumerate((60, 64, 67, 72, 76, 79, 84, 88))]
    for note, gain in ((48, 0.7), (60, 0.6), (67, 0.7), (72, 0.7), (76, 0.7), (79, 0.6)):
        layers.append((0.62, brass(note, 0.85), gain))
    return echo(mix(1.8, *layers), 0.18, 0.22)


def fever_end():
    return echo(mix(1.0, *[(i * 0.11, bell(n, 0.7, 0.5), 0.6) for i, n in enumerate((84, 79, 76, 72))]), gain=0.3)


def order_come():
    """가게 문에 달린 종."""
    return echo(mix(1.3, (0, bell(88, 1.0), 0.8), (0.24, bell(84, 1.1), 0.8), (0.0, bell(100, 0.3), 0.2), (0.24, bell(96, 0.3), 0.2)), 0.2, 0.2)


def order_done():
    layers = [(i * 0.09, pluck(n, 0.5), 0.6) for i, n in enumerate((72, 76, 79))]
    layers += [(0.27, bell(84, 1.0), 0.8), (0.27, bell(88, 1.0), 0.6), (0.4, bell(91, 1.0), 0.7), (0.3, shimmer(0.6, count=12), 0.3)]
    return echo(mix(1.4, *layers), gain=0.22)


def balloon_come():
    """풍선이 두둥실 떠오르는 소리."""
    t = times(0.9)
    float_up = np.sin(2 * np.pi * np.cumsum(320 + 260 * t / 0.9 + 26 * np.sin(2 * np.pi * 6 * t)) / RATE) * np.minimum(1, t * 12) * np.minimum(1, (0.9 - t) * 5)
    return echo(mix(1.3, (0, float_up, 0.24), (0.1, bell(76, 0.6, 0.5), 0.4), (0.3, bell(79, 0.6, 0.5), 0.45), (0.5, bell(83, 0.8, 0.5), 0.5)), gain=0.25)


def balloon_pop():
    snap = noise(0.12, 45)
    thump = sweep(420, 90, 0.16) * np.exp(-times(0.16) * 18)
    return echo(mix(1.2, (0, snap, 0.55), (0, thump, 0.9), (0.06, shimmer(0.7, count=18), 0.5), (0.07, bell(84, 0.8), 0.5), (0.15, bell(91, 0.8), 0.5)), gain=0.2)


def creak():
    """꽉 쥔 손에서 인형이 미끄러지는 소리."""
    t = times(0.42)
    f = 520 - 240 * t / 0.42 + 40 * np.sin(2 * np.pi * 21 * t)
    squeak = np.sign(np.sin(2 * np.pi * np.cumsum(f) / RATE)) * 0.35 + np.sin(2 * np.pi * np.cumsum(f * 2.02) / RATE) * 0.4
    squeak = np.convolve(squeak, np.ones(9) / 9, "same")
    gate = 0.55 + 0.45 * np.sin(2 * np.pi * 17 * t)
    return squeak * gate * np.minimum(1, t * 40) * np.minimum(1, (0.42 - t) * 12) * 0.8


def squeeze():
    """꽉 쥐어 붙잡는 소리: 말랑한 뽁과 맑은 종."""
    puff = sweep(240, 620, 0.11) * np.exp(-times(0.11) * 10)
    return mix(0.7, (0, puff, 1.0), (0, noise(0.05, 60, 2), 0.3), (0.05, bell(84, 0.6), 0.5), (0.11, bell(88, 0.55), 0.55))


def trophy():
    """트로피를 받을 때: 빰빠밤 하고 올라가 길게 울리는 화음."""
    parts = []
    for start, note, gain in ((0, 67, 0.6), (0.13, 67, 0.5), (0.26, 72, 0.7), (0.42, 71, 0.5), (0.55, 74, 0.7)):
        parts += [(start, bell(note, 0.7), gain), (start, bell(note + 12, 0.5), gain * 0.35)]
    for i, note in enumerate((72, 76, 79, 84)):
        parts.append((0.78 + i * 0.03, bell(note, 1.7), 0.6))
    parts.append((0.8, shimmer(1.2, count=26), 0.5))
    return echo(mix(2.6, *parts), gain=0.22)


def giggle():
    """숨은 인형이 킥킥 웃는 소리."""
    layers = []
    for i, (start, f) in enumerate(((0, 820), (0.11, 900), (0.22, 840), (0.33, 960), (0.44, 860))):
        t = times(0.085)
        tone = 2 * np.pi * np.cumsum(f * (1.18 - 0.36 * t / 0.085)) / RATE
        voice = np.sin(tone) + 0.45 * np.sin(2 * tone) + 0.2 * np.sin(3 * tone)
        layers.append((start, voice * np.sin(np.pi * t / 0.085) ** 0.7, 0.8 - i * 0.07))
    return echo(mix(0.8, *layers), 0.09, 0.15, 2)


def hello():
    """숨은 인형을 찾았을 때: 까르르 튀어 오르는 소리."""
    layers = [(i * 0.07, bell(n, 0.6), 0.6) for i, n in enumerate((79, 84, 88, 91))]
    return echo(mix(1.3, (0, sweep(300, 1100, 0.22) * np.exp(-times(0.22) * 6), 0.6), *layers, (0.25, shimmer(0.6, count=14), 0.35)), gain=0.2)


def clap():
    """구경꾼들의 짝짝짝."""
    layers = []
    for hand in range(5):
        beat = rng.uniform(0.15, 0.2)
        start = rng.uniform(0, 0.12)
        for i in range(int((1.5 - start) / beat)):
            hit = noise(0.05, 90, int(rng.integers(3, 7)))
            fade = min(1.0, (1.7 - i * beat) * 1.2)
            layers.append((start + i * beat + rng.uniform(-0.012, 0.012) + 0.012, hit, rng.uniform(0.5, 0.9) * fade))
    return echo(mix(1.7, *layers), 0.05, 0.18, 2)


def rattle():
    """선물 상자가 덜컹거리는 소리."""
    layers = []
    for i in range(3):
        start = 0.18 + i * 0.19
        for k, (offset, f) in enumerate(((0, 230), (0.07, 190))):
            t = times(0.09)
            knock = np.sin(2 * np.pi * np.cumsum(f * (1 + i * 0.16) * (1.25 - 2.2 * t)) / RATE) * np.exp(-t * 42)
            layers += [(start + offset, knock, 0.8), (start + offset, noise(0.05, 80, 5), 0.3), (start + offset, bell(88 + i * 3 + k * 2, 0.25), 0.12)]
    return echo(mix(1.0, (0, sweep(260, 620, 0.12) * np.exp(-times(0.12) * 10), 0.4), *layers), 0.05, 0.12, 2)


def bell_ding():
    """판매대의 종: 땡 하고 맑게 울린다."""
    layers = [(0, noise(0.02, 120), 0.35)]
    for note, gain, length in ((91, 0.8, 1.6), (98, 0.35, 1.1), (103, 0.2, 0.8), (110, 0.1, 0.5)):
        layers.append((0, bell(note, length), gain))
    layers.append((0.16, bell(91, 1.4), 0.3))
    return echo(mix(1.8, *layers), 0.06, 0.12, 2)


def wheel_tick():
    """돌림판의 바늘이 못에 톡 걸리는 소리."""
    t = times(0.09)
    body = np.sin(2 * np.pi * (900 + 700 * np.exp(-t * 160)) * t) * np.exp(-t * 75)
    return mix(0.09, (0, body, 0.8), (0, noise(0.02, 260), 0.35))


def whistle():
    """뽑기 대회의 시작과 끝을 알리는 호루라기."""
    layers = []
    for start, length in ((0, 0.14), (0.2, 0.42)):
        t = times(length)
        f = 2350 + 110 * np.sign(np.sin(2 * np.pi * 34 * t)) + 60 * np.sin(2 * np.pi * 5 * t)
        tone = np.sin(2 * np.pi * np.cumsum(f) / RATE) + 0.25 * np.sin(4 * np.pi * np.cumsum(f) / RATE)
        breath = noise(length, 0.5, 2) * 0.12
        layers.append((start, (tone * 0.7 + breath) * np.minimum(1, t * 90) * np.minimum(1, (length - t) * 45), 0.8))
    return echo(mix(0.9, *layers), 0.05, 0.14, 2)


def step_slipper():
    """슬리퍼: 찰싹 끌리는 발소리."""
    return mix(0.2, (0, noise(0.07, 60, 6), 0.8), (0.055, noise(0.06, 85, 2), 0.55), (0, sweep(190, 110, 0.07) * np.exp(-times(0.07) * 40), 0.5))


def step_sneaker():
    """운동화: 통통 튀고 살짝 뽀득거리는 발소리."""
    t = times(0.05)
    squeak = np.sin(2 * np.pi * np.cumsum(1500 + 900 * t / 0.05) / RATE) * np.sin(np.pi * t / 0.05) ** 2
    return mix(0.2, (0, sweep(260, 120, 0.09) * np.exp(-times(0.09) * 38), 0.9), (0, noise(0.04, 110, 8), 0.5), (0.03, squeak, 0.1))


def band(seconds, low, high, seed):
    """이음매 없이 되풀이되는 바람 소리. low~high(Hz)만 남긴다."""
    count = int(seconds * RATE)
    source = np.random.default_rng(seed)
    spectrum = np.zeros(count // 2 + 1, complex)
    f = np.fft.rfftfreq(count, 1 / RATE)
    shape = np.exp(-(np.log(np.maximum(f, 1) / np.sqrt(low * high)) / (0.5 * np.log(high / low))) ** 2)
    spectrum[:] = shape * np.exp(2j * np.pi * source.random(len(f)))
    raw = np.fft.irfft(spectrum, count)
    return raw / np.abs(raw).max()


def step_skate():
    """스케이트: 스윽 미끄러지는 소리."""
    t = times(0.34)
    glide = band(0.34, 2600, 6800, 3)[:len(t)] * np.sin(np.pi * np.minimum(1, t / 0.34) ** 0.6) ** 2
    return mix(0.36, (0, glide, 0.9), (0, bell(96, 0.12), 0.05))


def ride_roll():
    """킥보드 바퀴가 구르는 소리. 되풀이해서 튼다."""
    seconds = 1.6
    t = times(seconds)
    body = band(seconds, 180, 700, 5) * 0.8 + band(seconds, 1400, 3600, 6) * 0.22
    beat = 0.78 + 0.22 * np.sin(2 * np.pi * 10 * t / seconds)
    return body[:len(t)] * beat


def ride_jet():
    """제트부츠가 부웅 떠서 나아가는 소리. 되풀이해서 튼다."""
    seconds = 1.6
    t = times(seconds)
    hum = sum(np.sin(2 * np.pi * round(f * seconds) / seconds * t) * g for f, g in ((92, 0.5), (138, 0.34), (184, 0.25), (277, 0.12)))
    air = band(seconds, 700, 2600, 8) * 0.5
    wave = 0.85 + 0.15 * np.sin(2 * np.pi * 6 * t / seconds)
    return (hum * 0.6 + air[:len(t)]) * wave


SOUNDS = [fanfare_new, fanfare_rare, fanfare_shiny, fever_start, fever_end, order_come, order_done, balloon_come, balloon_pop, creak, squeeze, trophy, giggle, hello, clap, rattle, bell_ding, whistle, wheel_tick,
          step_slipper, step_sneaker, step_skate, ride_roll, ride_jet]

if __name__ == "__main__":
    for maker in SOUNDS:
        if len(sys.argv) > 1 and maker.__name__ not in sys.argv[1:]:
            continue
        sound = maker()
        sound = sound / np.abs(sound).max() * 0.85
        path = os.path.join(OUT, maker.__name__ + ".ogg")
        soundfile.write(path, sound.astype(np.float32), RATE, format="OGG", subtype="VORBIS")
        print(maker.__name__, round(len(sound) / RATE, 2), "초", os.path.getsize(path), "바이트")
