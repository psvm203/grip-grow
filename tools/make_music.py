"""반복되는 배경음악(오르골과 마림바)을 만든다. python tools/make_music.py"""
import os
import wave

import numpy as np

RATE = 32000
BPM = 100
BEAT = 60 / BPM
BARS = 16
LENGTH = int(BARS * 4 * BEAT * RATE)
track = np.zeros((LENGTH, 2))
rng = np.random.default_rng(11)


def freq(note):
    return 440 * 2 ** ((note - 69) / 12)


def add(start, sound, gain, pan=0.0):
    """끝을 넘어가는 소리는 처음으로 이어 붙여 끊김 없이 반복되게 한다."""
    index = (int(start * BEAT * RATE) + np.arange(len(sound))) % LENGTH
    np.add.at(track[:, 0], index, sound * gain * (1 - pan) ** 0.5)
    np.add.at(track[:, 1], index, sound * gain * (1 + pan) ** 0.5)


def box(note, seconds=1.8):
    t = np.arange(int(seconds * RATE)) / RATE
    f = freq(note)
    tone = np.sin(2 * np.pi * f * t) * np.exp(-t * 3.2) + 0.35 * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t * 8) + 0.12 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 16)
    return tone * np.minimum(1, t * 400)


def marimba(note, seconds=0.9):
    t = np.arange(int(seconds * RATE)) / RATE
    f = freq(note)
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 6) + 0.25 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 22)) * np.minimum(1, t * 300)


def bass(note, beats):
    t = np.arange(int(beats * BEAT * RATE)) / RATE
    f = freq(note)
    return (np.sin(2 * np.pi * f * t) + 0.2 * np.sin(4 * np.pi * f * t)) * np.exp(-t * 1.8) * np.minimum(1, t * 120) * np.minimum(1, (t[-1] - t) * 40)


def pad(notes, beats):
    t = np.arange(int(beats * BEAT * RATE)) / RATE
    envelope = np.minimum(1, t * 1.6) * np.minimum(1, (t[-1] - t) * 1.6)
    return sum(np.sin(2 * np.pi * freq(n) * t + 0.6 * np.sin(2 * np.pi * 4.5 * t) * 0.1) for n in notes) * envelope / len(notes)


def shaker():
    t = np.arange(int(0.07 * RATE)) / RATE
    noise = np.diff(rng.normal(size=len(t) + 1))
    return noise * np.exp(-t * 60)


C, AM, F, G, EM, DM = (48, [60, 64, 67]), (45, [57, 60, 64]), (41, [57, 60, 65]), (43, [55, 59, 62]), (40, [55, 59, 64]), (38, [57, 62, 65])
chords = [C, AM, F, G, C, EM, F, G, AM, EM, F, C, DM, AM, F, G]
melody = [  # (박, 음) 두 마디 단위의 짧은 가락
    [(0, 76), (1, 79), (1.5, 76), (2, 74), (3, 72), (4, 69), (5, 72), (5.5, 74), (6, 76)],
    [(0, 77), (1, 76), (1.5, 74), (2, 72), (3, 74), (4, 74), (5, 71), (6, 67), (7, 71)],
    [(0, 76), (0.5, 79), (1, 84), (2, 83), (3, 79), (4, 76), (5, 79), (6, 76), (7, 74)],
    [(0, 72), (1, 74), (1.5, 76), (2, 77), (3, 76), (4, 74), (5.5, 76), (6, 74)],
    [(0, 81), (1, 79), (1.5, 76), (2, 76), (3, 72), (4, 71), (5, 74), (6, 76)],
    [(0, 77), (0.5, 79), (1, 81), (2, 79), (3, 77), (4, 76), (5, 72), (6, 79), (7, 76)],
    [(0, 74), (1, 77), (1.5, 76), (2, 74), (3, 69), (4, 72), (5, 76), (6, 81)],
    [(0, 81), (1, 79), (2, 77), (3, 76), (4, 74), (5, 71), (6, 74), (7, 79)],
]
for bar, (root, notes) in enumerate(chords):
    start = bar * 4
    add(start, bass(root, 1.6), 0.30)
    add(start + 2, bass(root + (7 if bar % 2 else 0), 1.6), 0.24)
    add(start, pad(notes, 4), 0.10)
    for i, step in enumerate((0, 1, 2, 1, 0, 2, 1, 2)):
        add(start + i * 0.5, marimba(notes[step]), 0.13, 0.35 if i % 2 else -0.35)
    for i in range(8):
        add(start + i * 0.5, shaker(), 0.012 if i % 2 == 0 else 0.022, 0.2)
for part, notes in enumerate(melody):
    for beat, note in notes:
        add(part * 8 + beat, box(note), 0.20, -0.1)
        add(part * 8 + beat + 0.75, box(note), 0.045, 0.5)

track /= np.abs(track).max() / 0.82
path = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "music.wav")
with wave.open(path, "wb") as file:
    file.setnchannels(2)
    file.setsampwidth(2)
    file.setframerate(RATE)
    file.writeframes((track * 32767).astype("<i2").tobytes())
print(os.path.abspath(path), LENGTH / RATE, "초")
