"""반복되는 배경음악을 가게마다 하나씩, 그리고 제목 화면과 피버 타임의 음악을 만든다.

python tools/make_music.py [이름...]   이름을 주지 않으면 모두 만든다.
"""
import os
import sys

import numpy as np
import soundfile

RATE = 32000
FOLDER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")


def freq(note):
    return 440 * 2 ** ((note - 69) / 12)


def times(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def soft(t, attack, release=0.02):
    """처음과 끝이 툭 끊기지 않게 한다."""
    return np.minimum(1, t * attack) * np.minimum(1, (t[-1] - t) / release)


# ------------------------------------------------------------------ 악기
def box(note, seconds=1.8):
    """오르골"""
    t, f = times(seconds), freq(note)
    tone = np.sin(2 * np.pi * f * t) * np.exp(-t * 3.2) + 0.35 * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t * 8) + 0.12 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 16)
    return tone * soft(t, 400)


def marimba(note, seconds=0.9):
    t, f = times(seconds), freq(note)
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 6) + 0.25 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 22)) * soft(t, 300)


def pluck(note, seconds=0.7):
    """줄을 뜯는 소리(피치카토). 높은 배음일수록 먼저 사라진다."""
    t, f = times(seconds), freq(note)
    tone = sum(np.sin(2 * np.pi * f * k * t) / k ** 1.5 * np.exp(-t * (5 + 3.2 * k)) for k in range(1, 7))
    return tone * soft(t, 500)


def square(note, seconds, duty=0.5, decay=3.0):
    """오락실 기계의 네모난 소리. 귀가 아프지 않게 높은 배음은 뺀다."""
    t, f = times(seconds), freq(note)
    count = max(1, min(14, int(RATE * 0.42 / f)))
    tone = sum(2 / (np.pi * k) * np.sin(np.pi * k * duty) * np.cos(2 * np.pi * f * k * t) for k in range(1, count + 1))
    return tone * np.exp(-t * decay) * soft(t, 300)


def triangle(note, seconds, decay=1.0):
    t, f = times(seconds), freq(note)
    tone = sum((-1) ** k * np.sin(2 * np.pi * f * (2 * k + 1) * t) / (2 * k + 1) ** 2 for k in range(5))
    return tone * np.exp(-t * decay) * soft(t, 200)


def epiano(note, seconds=1.6):
    """전기 피아노"""
    t, f = times(seconds), freq(note)
    bell = np.sin(2 * np.pi * f * 7 * t) * np.exp(-t * 14) * 0.9
    return np.sin(2 * np.pi * f * t + bell + 0.5 * np.sin(2 * np.pi * f * t) * np.exp(-t * 3)) * np.exp(-t * 2.4) * soft(t, 260) * (1 + 0.12 * np.sin(2 * np.pi * 5.2 * t))


def flute(note, seconds):
    t, f = times(seconds), freq(note)
    wave = np.sin(2 * np.pi * f * t + 0.16 * np.sin(2 * np.pi * 5.0 * t) * np.minimum(1, t * 3))
    return (wave + 0.22 * np.sin(4 * np.pi * f * t) + 0.06 * np.sin(6 * np.pi * f * t)) * soft(t, 24, 0.09)


def accordion(note, seconds):
    """살짝 어긋난 두 소리가 떨리는 손풍금"""
    t, f = times(seconds), freq(note)
    tone = sum(np.sin(2 * np.pi * f * k * (1 + detune) * t) / k ** 1.3 for k in range(1, 6) for detune in (-0.0022, 0.0022))
    return tone * 0.5 * soft(t, 30, 0.08)


def glass(note, seconds=2.6):
    """우주에 울리는 유리 소리"""
    t, f = times(seconds), freq(note)
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 1.6) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 3.4) + 0.15 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 7)) * soft(t, 90)


def bubble(note):
    """보글 하고 올라오는 물방울"""
    t, f = times(0.16), freq(note)
    return np.sin(2 * np.pi * f * (t + 2.2 * t ** 2)) * np.exp(-t * 22) * soft(t, 300)


def bass(note, seconds):
    t, f = times(seconds), freq(note)
    return (np.sin(2 * np.pi * f * t) + 0.2 * np.sin(4 * np.pi * f * t)) * np.exp(-t * 1.8) * soft(t, 120, 0.025)


def pad(notes, seconds, attack=1.6):
    t = times(seconds)
    envelope = np.minimum(1, t * attack) * np.minimum(1, (t[-1] - t) * attack)
    return sum(np.sin(2 * np.pi * freq(n) * t + 0.06 * np.sin(2 * np.pi * 4.5 * t)) for n in notes) * envelope / len(notes)


def shaker(rng, seconds=0.07, decay=60):
    t = times(seconds)
    return np.diff(rng.normal(size=len(t) + 1)) * np.exp(-t * decay)


def kick():
    t = times(0.24)
    return np.sin(2 * np.pi * (46 * t + 62 * (1 - np.exp(-t * 34)) / 34 * 2)) * np.exp(-t * 15) * soft(t, 600)


def snare(rng):
    t = times(0.18)
    return (np.diff(rng.normal(size=len(t) + 1)) * 0.5 * np.exp(-t * 26) + np.sin(2 * np.pi * 190 * t) * 0.5 * np.exp(-t * 30)) * soft(t, 800)


def clap(rng):
    t = times(0.2)
    burst = sum(np.exp(-np.maximum(0, t - late) * 60) * (t >= late) for late in (0.0, 0.012, 0.024))
    return np.diff(rng.normal(size=len(t) + 1)) * burst * 0.34 * soft(t, 900)


class Track:
    """끝을 넘어가는 소리를 처음으로 이어 붙여 끊김 없이 반복되는 음악"""

    def __init__(self, bpm, bars, beats=4, seed=11):
        self.beat = 60 / bpm
        self.bars, self.beats = bars, beats
        self.length = int(round(bars * beats * self.beat * RATE))
        self.sound = np.zeros((self.length, 2))
        self.rng = np.random.default_rng(seed)

    def add(self, start, sound, gain, pan=0.0):
        index = (int(start * self.beat * RATE) + np.arange(len(sound))) % self.length
        np.add.at(self.sound[:, 0], index, sound * gain * (1 - pan) ** 0.5)
        np.add.at(self.sound[:, 1], index, sound * gain * (1 + pan) ** 0.5)

    def echo(self, beats, gain, times_=3):
        """좌우로 오가는 메아리. 반복되는 이음매에서도 끊기지 않는다."""
        wet = np.zeros_like(self.sound)
        for i in range(1, times_ + 1):
            late = np.roll(self.sound, int(beats * i * self.beat * RATE), axis=0)
            wet += (late[:, ::-1] if i % 2 else late) * gain ** i
        self.sound += wet

    def save(self, name, loudness=0.13):
        """가게마다 음량이 다르게 들리지 않도록 평균 크기를 맞춘다."""
        sound = self.sound - self.sound.mean(axis=0)
        sound *= loudness / np.sqrt((sound ** 2).mean())
        sound = np.tanh(sound * 1.05) / 1.05
        path = os.path.join(FOLDER, "music_%s.ogg" % name)
        # 한꺼번에 쓰면 libsndfile이 멈추는 일이 있어 나누어 쓴다.
        with soundfile.SoundFile(path, "w", RATE, 2, format="OGG", subtype="VORBIS") as file:
            for i in range(0, len(sound), 16384):
                file.write(sound[i:i + 16384].astype("float32"))
        print("%s %.1f초, 가장 큰 소리 %.2f, %dKB" % (name, self.length / RATE, np.abs(sound).max(), os.path.getsize(path) // 1024))


C, AM, F, G, EM, DM = (48, [60, 64, 67]), (45, [57, 60, 64]), (41, [57, 60, 65]), (43, [55, 59, 62]), (40, [55, 59, 64]), (38, [57, 62, 65])


def sing(track, melody, play):
    """melody: 두 마디마다 [(박, 음), ...]. play(시작 박, 음, 다음 음까지의 박)"""
    span = track.beats * 2
    for part, notes in enumerate(melody):
        for i, (beat, note) in enumerate(notes):
            after = notes[i + 1][0] if i + 1 < len(notes) else span
            play(part * span + beat, note, after - beat)


# ------------------------------------------------------------------ 골목: 오르골과 마림바
def alley():
    track = Track(100, 16)
    melody = [
        [(0, 76), (1, 79), (1.5, 76), (2, 74), (3, 72), (4, 69), (5, 72), (5.5, 74), (6, 76)],
        [(0, 77), (1, 76), (1.5, 74), (2, 72), (3, 74), (4, 74), (5, 71), (6, 67), (7, 71)],
        [(0, 76), (0.5, 79), (1, 84), (2, 83), (3, 79), (4, 76), (5, 79), (6, 76), (7, 74)],
        [(0, 72), (1, 74), (1.5, 76), (2, 77), (3, 76), (4, 74), (5.5, 76), (6, 74)],
        [(0, 81), (1, 79), (1.5, 76), (2, 76), (3, 72), (4, 71), (5, 74), (6, 76)],
        [(0, 77), (0.5, 79), (1, 81), (2, 79), (3, 77), (4, 76), (5, 72), (6, 79), (7, 76)],
        [(0, 74), (1, 77), (1.5, 76), (2, 74), (3, 69), (4, 72), (5, 76), (6, 81)],
        [(0, 81), (1, 79), (2, 77), (3, 76), (4, 74), (5, 71), (6, 74), (7, 79)],
    ]
    for bar, (root, notes) in enumerate([C, AM, F, G, C, EM, F, G, AM, EM, F, C, DM, AM, F, G]):
        start = bar * 4
        track.add(start, bass(root, 0.96), 0.30)
        track.add(start + 2, bass(root + (7 if bar % 2 else 0), 0.96), 0.24)
        track.add(start, pad(notes, 2.4), 0.10)
        for i, step in enumerate((0, 1, 2, 1, 0, 2, 1, 2)):
            track.add(start + i * 0.5, marimba(notes[step]), 0.13, 0.35 if i % 2 else -0.35)
        for i in range(8):
            track.add(start + i * 0.5, shaker(track.rng), 0.012 if i % 2 == 0 else 0.022, 0.2)

    def play(start, note, _beats):
        track.add(start, box(note), 0.20, -0.1)
        track.add(start + 0.75, box(note), 0.045, 0.5)
    sing(track, melody, play)
    track.save("alley")


# ------------------------------------------------------------------ 오락실: 네모난 전자음
def arcade():
    track = Track(132, 16, seed=13)
    AMI, FMA, CMA, GMA, DMI, EMA = (45, [69, 72, 76]), (41, [65, 69, 72]), (48, [67, 72, 76]), (43, [67, 71, 74]), (38, [65, 69, 74]), (40, [64, 68, 71])
    melody = [
        [(0, 76), (0.5, 81), (1, 84), (1.5, 83), (2, 81), (3, 76), (4, 77), (4.5, 81), (5, 84), (6, 83), (6.5, 81), (7, 77)],
        [(0, 79), (0.5, 84), (1, 88), (2, 86), (2.5, 84), (3, 79), (4, 83), (5, 79), (5.5, 81), (6, 83), (7, 86)],
        [(0, 88), (0.5, 86), (1, 84), (1.5, 81), (2, 84), (3, 81), (4, 81), (4.5, 79), (5, 77), (6, 81), (7, 84)],
        [(0, 83), (0.5, 84), (1, 86), (2, 83), (3, 79), (4, 80), (5, 83), (5.5, 86), (6, 88)],
        [(0, 81), (0.75, 81), (1.5, 81), (2, 84), (3, 88), (4, 86), (4.75, 84), (5.5, 81), (6, 77)],
        [(0, 79), (0.75, 79), (1.5, 79), (2, 84), (3, 88), (4, 91), (5, 88), (6, 86), (7, 83)],
        [(0, 86), (0.5, 84), (1, 81), (2, 77), (2.5, 81), (3, 86), (4, 84), (4.5, 83), (5, 81), (6, 76)],
        [(0, 77), (0.5, 79), (1, 81), (2, 84), (3, 83), (4, 80), (5, 76), (5.5, 80), (6, 83), (7, 86)],
    ]
    for bar, (root, notes) in enumerate([AMI, FMA, CMA, GMA, AMI, FMA, GMA, EMA, AMI, FMA, CMA, GMA, DMI, AMI, FMA, EMA]):
        start = bar * 4
        for i in range(8):
            track.add(start + i * 0.5, triangle(root + (12 if i % 2 else 0), 0.2, 4.0), 0.30)
        for i in range(16):
            track.add(start + i * 0.25, square(notes[(0, 1, 2, 1)[i % 4]] + (12 if i % 8 >= 4 else 0), 0.1, 0.25, 12.0), 0.055, 0.45 if i % 2 else -0.45)
        for beat in (0, 2, 2.5) if bar % 2 else (0, 2):
            track.add(start + beat, kick(), 0.42)
        for beat in (1, 3):
            track.add(start + beat, snare(track.rng), 0.20)
        for i in range(8):
            track.add(start + i * 0.5, shaker(track.rng, 0.04, 120), 0.018, 0.25)

    def play(start, note, beats):
        track.add(start, square(note, min(beats, 1.5) * track.beat * 0.92, 0.5, 2.2), 0.12, -0.12)
        track.add(start + 0.5, square(note, min(beats, 1.0) * track.beat * 0.8, 0.25, 4.0), 0.03, 0.6)
    sing(track, melody, play)
    track.save("arcade")


# ------------------------------------------------------------------ 쇼핑몰: 느긋한 보사노바
def mall():
    track = Track(92, 16, seed=14)
    FM7, EM7, DM7, G7, CM7, A7, BBM7 = (41, [57, 60, 64, 69]), (40, [55, 59, 62, 67]), (38, [57, 60, 65, 69]), (43, [53, 59, 64, 65]), (36, [55, 59, 64, 67]), (45, [55, 61, 64, 67]), (46, [57, 62, 65, 69])
    melody = [
        [(0, 81), (1.5, 79), (2, 76), (3.5, 74), (4, 76), (6, 71)],
        [(0, 74), (0.5, 76), (1, 77), (2.5, 81), (3, 79), (4.5, 76), (5, 77), (6, 74)],
        [(0, 76), (1.5, 79), (2, 83), (3.5, 81), (4, 79), (5.5, 76), (6, 73)],
        [(0, 74), (0.5, 77), (1.5, 81), (3, 79), (4, 77), (5, 74), (5.5, 71), (6, 74)],
        [(0, 84), (1.5, 81), (2, 79), (3, 76), (4, 79), (5.5, 74), (6, 71), (7, 74)],
        [(0, 77), (1, 81), (1.5, 84), (3, 83), (4, 79), (5, 77), (6, 76)],
        [(0, 74), (1.5, 77), (2, 82), (3.5, 81), (4, 79), (5, 77), (6, 73), (7, 76)],
        [(0, 77), (0.5, 76), (1, 74), (2, 69), (3, 71), (4, 72), (6, 67)],
    ]
    chords = [FM7, EM7, DM7, G7, CM7, A7, DM7, G7, FM7, EM7, DM7, CM7, BBM7, A7, G7, CM7]
    for bar, (root, notes) in enumerate(chords):
        start = bar * 4
        for beat, note, length in ((0, root, 1.4), (1.5, root + 7, 0.5), (2, root + 7, 1.4), (3.5, root, 0.5)):
            track.add(start + beat, bass(note, length * track.beat), 0.32)
        for beat in (0, 1, 2.5, 3.5) if bar % 2 == 0 else (0.5, 1.5, 2, 3):
            for i, note in enumerate(notes):
                track.add(start + beat + i * 0.015, epiano(note, 0.7), 0.075, -0.4 + 0.2 * i)
        for i in range(16):
            track.add(start + i * 0.25, shaker(track.rng, 0.05, 80), (0.016, 0.006, 0.011, 0.006)[i % 4], 0.35)
        # 보사노바의 테 두드리는 소리
        for beat in (0, 1.5, 3) if bar % 2 == 0 else (1, 2.5):
            track.add(start + beat, marimba(86, 0.08), 0.09, -0.35)

    def play(start, note, beats):
        track.add(start, flute(note, min(beats, 2.0) * track.beat * 0.95), 0.13, 0.12)
        track.add(start, epiano(note, 1.2), 0.07, -0.2)
    sing(track, melody, play)
    track.save("mall")


# ------------------------------------------------------------------ 수족관: 물결치는 하프와 물방울
def aqua():
    track = Track(76, 24, 3, seed=21)
    F7, D7, BB7, C7, A7, G7 = (41, [60, 64, 69, 72]), (38, [57, 60, 65, 69]), (46, [57, 62, 65, 69]), (36, [58, 64, 67, 72]), (45, [55, 60, 64, 67]), (43, [58, 62, 65, 69])
    # 두 마디(여섯 박)에 한 마디의 노래. 물속처럼 길게 늘어뜨린다.
    melody = [
        [(0, 81), (2, 84), (3, 79), (5, 77)], [(0, 76), (1, 77), (2, 81), (3, 74)],
        [(0, 77), (2, 82), (3, 81), (4.5, 79), (5, 77)], [(0, 79), (3, 76), (4, 79), (5, 84)],
        [(0, 88), (2, 86), (3, 84), (5, 81)], [(0, 79), (1, 81), (2, 84), (3, 81), (5, 76)],
        [(0, 77), (1.5, 81), (2, 86), (3, 84), (5, 82)], [(0, 81), (1, 79), (2, 76), (3, 77)],
        [(0, 86), (2, 82), (3, 81), (5, 77)], [(0, 84), (2, 81), (3, 79), (4, 76), (5, 72)],
        [(0, 74), (1, 77), (2, 81), (3, 82), (4, 81), (5, 77)], [(0, 79), (2, 76), (3, 77)],
    ]
    chords = [F7, F7, A7, D7, BB7, BB7, C7, C7, F7, F7, A7, D7, G7, BB7, C7, F7, BB7, BB7, F7, D7, G7, BB7, C7, F7]
    for bar, (root, notes) in enumerate(chords):
        start = bar * 3
        track.add(start, bass(root, 1.9), 0.26)
        track.add(start, pad([root + 12] + notes, 3.5 * track.beat, 0.8), 0.24, -0.15)
        # 밀려왔다 나가는 하프
        for i, step in enumerate((0, 1, 2, 3, 2, 1)):
            track.add(start + i * 0.5, pluck(notes[step] + (12 if i in (3, 4) else 0), 1.1), 0.15 if i else 0.19, -0.5 + 0.2 * i)
        track.add(start + 1.5, pad([note + 12.03 for note in notes[1:]], 2.2 * track.beat, 1.1), 0.07, 0.4)
        # 보글보글 올라오는 물방울
        if bar % 2:
            for i in range(3):
                track.add(start + 1.2 + i * 0.22 + track.rng.random() * 0.1, bubble(76 + i * 4 + track.rng.integers(3)), 0.07, track.rng.uniform(-0.7, 0.7))

    def play(start, note, beats):
        track.add(start, glass(note, 2.4), 0.11, 0.1)
        track.add(start, flute(note - 12, min(beats, 2.4) * track.beat * 0.95), 0.075, -0.15)
    sing(track, melody, play)
    track.echo(0.5, 0.26)
    track.save("aqua")


# ------------------------------------------------------------------ 과자나라: 첼레스타와 통통 튀는 피치카토
def candy():
    track = Track(122, 16, seed=22)
    up = 3
    D, BM, GG, A, EM7 = (50, [62, 66, 69]), (47, [59, 62, 66]), (43, [59, 62, 67]), (45, [57, 61, 64]), (40, [59, 64, 67])
    melody = [
        [(0, 78), (0.5, 81), (1.5, 78), (2, 74), (3, 76), (4, 78), (4.5, 76), (5, 74), (6, 71)],
        [(0, 71), (0.5, 74), (1.5, 79), (2, 78), (3, 76), (4, 73), (5, 76), (6, 69), (7, 73)],
        [(0, 78), (0.5, 81), (1.5, 86), (2, 85), (3, 81), (4, 83), (5, 81), (5.5, 78), (6, 74)],
        [(0, 79), (0.5, 78), (1, 76), (2, 74), (3, 76), (4, 73), (6, 74), (6.5, 76), (7, 78)],
        [(0, 79), (1, 83), (1.5, 81), (2, 79), (3, 74), (4, 78), (5, 81), (5.5, 78), (6, 74)],
        [(0, 76), (1, 79), (1.5, 78), (2, 76), (3, 71), (4, 73), (5, 76), (6, 81), (7, 79)],
        [(0, 78), (0.5, 79), (1, 81), (2, 86), (3, 81), (4, 83), (4.5, 81), (5, 79), (6, 78), (7, 74)],
        [(0, 76), (0.5, 78), (1, 79), (2, 76), (3, 73), (4, 74), (6, 74)],
    ]
    for bar, (root, notes) in enumerate([D, BM, GG, A, D, BM, EM7, A, GG, D, EM7, A, D, GG, A, D]):
        start = bar * 4
        for beat, note in ((0, root), (2, root + 7), (3, root + 12)):
            track.add(start + beat, pluck(note + up, 0.5), 0.34, -0.1)
        for beat in (1, 2.5, 3):
            for i, note in enumerate(notes):
                track.add(start + beat + i * 0.02, pluck(note + 12 + up, 0.4), 0.11, 0.3 - 0.25 * i)
        track.add(start, pad([note + up for note in notes], 4 * track.beat), 0.08)
        # 설탕 가루가 반짝이듯 구르는 첼레스타
        for i, step in enumerate((0, 2, 1, 2, 0, 2, 1, 2)):
            track.add(start + i * 0.5 + (0.09 if i % 2 else 0), box(notes[step] + 24 + up, 0.5), 0.045, 0.55 if i % 2 else -0.55)
        for i in range(8):
            track.add(start + i * 0.5 + (0.09 if i % 2 else 0), shaker(track.rng, 0.06, 70), 0.012 if i % 2 == 0 else 0.022, -0.3)

    def play(start, note, beats):
        track.add(start, box(note + up, 1.3), 0.19, 0.05)
        track.add(start, box(note + 12 + up, 0.8), 0.05, 0.4)
        track.add(start, pluck(note + up, 0.6), 0.10, -0.2)
        if beats >= 1:
            track.add(start + 0.5, flute(note + up - 12, 0.3 * track.beat), 0.05, 0.3)
    sing(track, melody, play)
    track.save("candy")


# ------------------------------------------------------------------ 제목 화면: 골목의 노래를 온 가게가 함께 부르듯 넉넉하게
def title():
    track = Track(104, 24, seed=23)
    up = 3
    melody = [
        [(0, 76), (1, 79), (1.5, 76), (2, 74), (3, 72), (4, 69), (5, 72), (5.5, 74), (6, 76)],
        [(0, 77), (1, 76), (1.5, 74), (2, 72), (3, 74), (4, 74), (5, 71), (6, 67), (7, 71)],
        [(0, 76), (0.5, 79), (1, 84), (2, 83), (3, 79), (4, 76), (5, 79), (6, 76), (7, 74)],
        [(0, 72), (1, 74), (1.5, 76), (2, 77), (3, 76), (4, 74), (5.5, 76), (6, 74)],
        [(0, 81), (1, 79), (1.5, 76), (2, 76), (3, 72), (4, 71), (5, 74), (6, 76)],
        [(0, 77), (0.5, 79), (1, 81), (2, 79), (3, 77), (4, 76), (5, 72), (6, 79), (7, 76)],
        [(0, 74), (1, 77), (1.5, 76), (2, 74), (3, 69), (4, 72), (5, 76), (6, 81)],
        [(0, 81), (1, 79), (2, 77), (3, 76), (4, 74), (5, 71), (6, 74), (7, 79)],
        [(0, 84), (1.5, 83), (2, 79), (3, 76), (4, 81), (5.5, 79), (6, 76)],
        [(0, 77), (1.5, 81), (2, 84), (3, 83), (4, 79), (6, 74), (7, 76)],
        [(0, 84), (1.5, 88), (2, 86), (3, 83), (4, 84), (5, 81), (6, 76), (7, 79)],
        [(0, 81), (1, 79), (2, 77), (3, 74), (4, 72), (6, 72)],
    ]
    chords = [C, AM, F, G, C, EM, F, G, AM, EM, F, C, DM, AM, F, G, C, AM, F, G, C, AM, F, C]
    for bar, (root, notes) in enumerate(chords):
        start, full = bar * 4, bar >= 8
        track.add(start, bass(root + up, 1.4), 0.32)
        track.add(start + 2.5, bass(root + 7 + up, 0.7), 0.22)
        track.add(start, pad([note + up for note in notes] + [root + 12 + up], 4.3 * track.beat, 1.0), 0.26, -0.1)
        for i, step in enumerate((0, 1, 2, 1, 0, 2, 1, 2)):
            track.add(start + i * 0.5, pluck(notes[step] + 12 + up, 0.6), 0.085, 0.45 if i % 2 else -0.45)
        for beat in (0, 1.5, 2.5):
            for i, note in enumerate(notes):
                track.add(start + beat + i * 0.012, epiano(note + up, 0.8), 0.055, -0.3 + 0.3 * i)
        for i in range(8):
            track.add(start + i * 0.5, shaker(track.rng, 0.06, 70), 0.010 if i % 2 == 0 else 0.020, 0.25)
        if full:
            for beat in (0, 2):
                track.add(start + beat, kick(), 0.24)
            for beat in (1, 3):
                track.add(start + beat, clap(track.rng), 0.10, 0.1)

    def play(start, note, beats):
        track.add(start, box(note + up, 1.6), 0.17, -0.1)
        track.add(start + 0.75, box(note + up, 1.0), 0.035, 0.5)
        # 둘째 절부터 피리와 손풍금이 함께 부른다.
        if start >= 32:
            track.add(start, flute(note + up, min(beats, 1.6) * track.beat * 0.92), 0.075, 0.2)
        if start >= 64:
            track.add(start, accordion(note - 12 + up, min(beats, 1.6) * track.beat * 0.9), 0.045, -0.3)
    sing(track, melody, play)
    track.save("title")


# ------------------------------------------------------------------ 놀이공원: 회전목마의 왈츠
def park():
    track = Track(168, 32, 3, seed=15)
    GG, EMI, CC, DD, AMI, BB = (43, [67, 71, 74]), (40, [67, 71, 76]), (36, [67, 72, 76]), (38, [66, 69, 74]), (45, [64, 69, 72]), (47, [66, 71, 75])
    melody = [
        [(0, 79), (1, 83), (2, 86), (3, 91), (5, 90)], [(0, 88), (1, 86), (2, 83), (3, 86)],
        [(0, 84), (1, 88), (2, 91), (3, 88), (5, 84)], [(0, 81), (1, 83), (2, 84), (3, 78), (4, 81), (5, 74)],
        [(0, 79), (1, 83), (2, 86), (3, 91), (5, 95)], [(0, 93), (1, 91), (2, 88), (3, 83)],
        [(0, 84), (1, 83), (2, 81), (3, 86), (4, 84), (5, 78)], [(0, 79), (3, 79), (4, 78), (5, 79)],
        [(0, 88), (2, 87), (3, 88), (5, 91)], [(0, 90), (1, 88), (2, 87), (3, 83)],
        [(0, 84), (2, 83), (3, 84), (5, 88)], [(0, 86), (1, 84), (2, 83), (3, 79)],
        [(0, 81), (1, 84), (2, 88), (3, 93), (5, 91)], [(0, 88), (1, 86), (2, 83), (3, 79)],
        [(0, 84), (1, 83), (2, 81), (3, 81), (4, 83), (5, 78)], [(0, 79), (3, 86)],
    ]
    chords = [GG, GG, EMI, GG, CC, CC, AMI, DD, GG, GG, EMI, EMI, CC, DD, GG, GG, EMI, EMI, BB, EMI, CC, CC, GG, GG, AMI, AMI, EMI, GG, AMI, DD, GG, GG]
    for bar, (root, notes) in enumerate(chords):
        start = bar * 3
        track.add(start, bass(root, 0.42), 0.36)
        for beat in (1, 2):
            for i, note in enumerate(notes):
                track.add(start + beat, accordion(note, 0.2), 0.07, -0.35 + 0.3 * i)
        track.add(start, shaker(track.rng, 0.09, 40), 0.016, 0.3)
        track.add(start + 2, shaker(track.rng, 0.05, 90), 0.012, 0.3)
        # 회전목마의 종소리
        if bar % 2 == 0:
            for i, note in enumerate(notes):
                track.add(start + i, box(note + 24, 0.8), 0.045, 0.5)

    def play(start, note, beats):
        track.add(start, accordion(note, min(beats, 3.0) * track.beat * 0.9), 0.11, 0.05)
        track.add(start, box(note, 1.2), 0.13, -0.15)
    sing(track, melody, play)
    track.save("park")


# ------------------------------------------------------------------ 우주: 둥둥 떠다니는 유리 소리
def space():
    track = Track(84, 16, seed=16)
    AB, FMI, DB, EB, CMI, BBM = (44, [60, 63, 67, 72]), (41, [60, 65, 68, 72]), (37, [60, 65, 68, 73]), (39, [58, 63, 67, 70]), (36, [58, 63, 67, 72]), (46, [61, 65, 68, 73])
    melody = [
        [(0, 87), (1.5, 84), (3, 82), (4, 79), (6, 75)], [(0, 77), (1, 80), (2, 84), (4, 82), (6, 79), (7, 82)],
        [(0, 84), (1.5, 87), (3, 91), (4, 89), (5.5, 87), (6, 84)], [(0, 85), (1, 84), (2, 80), (4, 82), (6, 75)],
        [(0, 80), (1.5, 84), (3, 87), (4, 86), (6, 82)], [(0, 84), (1, 82), (2, 80), (4, 77), (5, 80), (6, 84)],
        [(0, 85), (1.5, 89), (3, 92), (4, 91), (5.5, 87), (6, 84)], [(0, 82), (1, 80), (2, 79), (4, 80), (6, 80)],
    ]
    chords = [AB, CMI, DB, EB, FMI, CMI, DB, EB, AB, EB, FMI, FMI, DB, CMI, BBM, AB]
    for bar, (root, notes) in enumerate(chords):
        start = bar * 4
        track.add(start, pad([root + 12] + notes, 4.4 * track.beat, 0.9), 0.30, -0.2)
        track.add(start, pad([note + 12.04 for note in notes], 4.4 * track.beat, 0.7), 0.13, 0.35)
        track.add(start, bass(root, 2.2), 0.30)
        track.add(start + 2.5, bass(root + 7, 1.0), 0.16)
        for i in range(8):
            track.add(start + i * 0.5, glass(notes[(0, 2, 1, 3, 2, 1, 3, 2)[i]] + 12, 1.0), 0.045, 0.55 if i % 2 else -0.55)
        track.add(start, kick(), 0.20)
        track.add(start + 2, shaker(track.rng, 0.2, 18), 0.010, 0.4)

    def play(start, note, _beats):
        track.add(start, glass(note), 0.15)
    sing(track, melody, play)
    track.echo(0.75, 0.32)
    track.save("space")


# ------------------------------------------------------------------ 피버 타임: 신나는 디스코
def fever():
    track = Track(140, 16, seed=17)
    CC, GG, AMI, FF, EMI, DMI = (36, [64, 67, 72]), (43, [62, 67, 71]), (45, [64, 69, 72]), (41, [65, 69, 72]), (40, [64, 67, 71]), (38, [65, 69, 74])
    melody = [
        [(0, 84), (0.5, 84), (1, 88), (1.5, 91), (2.5, 88), (3, 84), (4, 83), (4.5, 83), (5, 86), (5.5, 91), (6.5, 86), (7, 83)],
        [(0, 81), (0.5, 81), (1, 84), (1.5, 88), (2.5, 84), (3, 81), (4, 81), (4.5, 84), (5, 89), (5.5, 88), (6, 86), (7, 84)],
        [(0, 84), (0.5, 84), (1, 88), (1.5, 91), (2.5, 88), (3, 91), (4, 95), (4.5, 93), (5, 91), (5.5, 86), (6.5, 88), (7, 91)],
        [(0, 93), (0.5, 91), (1, 88), (1.5, 84), (2.5, 81), (3, 84), (4, 86), (4.5, 88), (5, 89), (5.5, 91), (6, 95), (7, 91)],
        [(0, 89), (0.75, 89), (1.5, 88), (2, 86), (3, 84), (4, 83), (4.75, 83), (5.5, 84), (6, 86), (7, 91)],
        [(0, 88), (0.75, 88), (1.5, 86), (2, 83), (3, 79), (4, 81), (4.75, 81), (5.5, 83), (6, 84), (7, 88)],
        [(0, 89), (0.75, 89), (1.5, 91), (2, 93), (3, 96), (4, 95), (4.75, 95), (5.5, 93), (6, 91), (7, 88)],
        [(0, 89), (0.5, 88), (1, 86), (1.5, 84), (2, 86), (3, 89), (4, 91), (4.5, 91), (5, 91), (5.5, 93), (6, 95), (7, 95)],
    ]
    for bar, (root, notes) in enumerate([CC, GG, AMI, FF, CC, GG, AMI, GG, FF, GG, EMI, AMI, FF, EMI, DMI, GG]):
        start = bar * 4
        for i in range(8):
            track.add(start + i * 0.5, square(root + (12 if i % 2 else 0), 0.19, 0.5, 5.0), 0.19)
        for beat in range(4):
            track.add(start + beat, kick(), 0.46)
            track.add(start + beat + 0.5, shaker(track.rng, 0.11, 34), 0.040, 0.2)
        for beat in (1, 3):
            track.add(start + beat, clap(track.rng), 0.42)
        for beat in (0.5, 1.5, 2.25, 3.5):
            for i, note in enumerate(notes):
                track.add(start + beat, square(note, 0.12, 0.3, 9.0), 0.055, -0.45 + 0.4 * i)
        for i in range(16):
            track.add(start + i * 0.25, box(notes[i % 3] + (24 if i % 8 < 4 else 12), 0.3), 0.035, 0.5 if i % 2 else -0.5)

    def play(start, note, beats):
        track.add(start, square(note, min(beats, 1.0) * track.beat * 0.9, 0.4, 2.4), 0.10, -0.1)
        track.add(start, box(note, 0.9), 0.17, 0.1)
    sing(track, melody, play)
    track.save("fever", 0.15)


ALL = {"title": title, "alley": alley, "arcade": arcade, "mall": mall, "aqua": aqua, "park": park, "candy": candy, "space": space, "fever": fever}
for name in sys.argv[1:] or ALL:
    ALL[name]()
