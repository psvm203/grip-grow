"""음악 묶음 'Urban Dreams'에서 고른 곡을 게임의 배경음악으로 바꾼다.

python tools/make_bgm.py [이름...]   이름을 주지 않으면 모두 만든다.

원본 WAV는 프로젝트의 'urban dreams' 폴더에 둔다. 원본과 만든 곡은 저장소에 올리지 않는다(.gitignore).
만든 곡이 없으면 게임은 tools/make_music.py로 만든 음악을 튼다.
"""
import os
import struct
import sys

import numpy as np
import soundfile

RATE = 44100
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SOURCE = os.path.join(ROOT, "urban dreams")
FOLDER = os.path.join(ROOT, "assets", "urban_dreams")
# 이름: (파일, 크기(LUFS), 쓰는 길이(초)). 길이가 None이면 끝까지 쓴다. 크기는 make_music.py의 음악과 같게 맞춘다.
TUNES = {
    # 골목: 드럼 없이 느긋한 힙합
    "alley": ("WAV_JD-YouScratchMyBack-nodrums-loopable-85BPM-Cm.WAV", -15.2, None),
    # 문방구: 가볍게 걷는 펑크
    "stationery": ("WAV_JD-CityStrut-loopable-120BPM-Dm.WAV", -15.2, None),
    # 오락실: 로봇 펑크
    "arcade": ("WAV_JD-Robofunk-CircleOfLife-instrumental-loopable-120BPM-Dm.WAV", -15.2, None),
    # 쇼핑몰: 세련된 일렉트로닉. 반복용 파일은 끝의 2박이 잘려 박자가 어긋나므로 전체 판에서 64마디를 쓴다.
    "mall": ("WAV_JD-ElectricElegance-fulllength-114BPM-Bbm.WAV", -15.2, 64 * 4 * 60 / 114),
    # 놀이공원: 들뜬 하우스
    "park": ("WAV_JD-JumpUp_JadeBluHouseinstrumental_-loopable-128BPM-Gm.WAV", -15.2, None),
    # 우주: 반짝이는 신시사이저
    "space": ("WAV_JD-SpaceCandy-fullversion-loopable.WAV", -15.2, None),
    # 피버 타임: 늘 처음부터 틀므로 첫 박부터 힘찬 곡
    "fever": ("WAV_BR-TakeMeOver-32bars-loopable-132BPM-Dm.WAV", -12.8, None),
}


def read(name):
    """WAV의 소리. 뒤에 붙은 태그 때문에 libsndfile이 열지 못해 직접 읽는다."""
    path = os.path.join(SOURCE, name)
    size = os.path.getsize(path)
    with open(path, "rb") as file:
        file.seek(12)
        while file.tell() < size - 8:
            kind, length = struct.unpack("<4sI", file.read(8))
            if kind == b"fmt ":
                form = struct.unpack("<HHIIHH", file.read(16))
                if (form[0], form[1], form[2], form[5]) != (1, 2, RATE, 16):
                    raise ValueError("%s: 44.1kHz 16비트 스테레오가 아니다" % name)
                file.seek(length - 16 + length % 2, 1)
            elif kind == b"data":
                length = min(length, size - file.tell())
                return np.frombuffer(file.read(length // 4 * 4), "<i2").reshape(-1, 2) / 32768
            else:
                file.seek(length + length % 2, 1)
    raise ValueError("%s: 소리가 없다" % name)


def loudness(sound):
    """귀에 들리는 크기(LUFS, ITU-R BS.1770)."""
    # 계수는 48kHz의 것이지만 44.1kHz에서도 차이가 작고, 곡끼리 견주기에는 충분하다.
    z = np.exp(-2j * np.pi * np.fft.rfftfreq(len(sound)))
    shelf = (1.53512485958697 - 2.69169618940638 * z + 1.19839281085285 * z ** 2) / (1 - 1.69065929318241 * z + 0.73248077421585 * z ** 2)
    high = (1 - 2 * z + z ** 2) / (1 - 1.99004745483398 * z + 0.99007225036621 * z ** 2)
    heard = np.fft.irfft(np.fft.rfft(sound, axis=0) * (shelf * high)[:, None], len(sound), axis=0)
    total = np.concatenate([[0], np.cumsum((heard ** 2).sum(axis=1))])
    span, step = int(0.4 * RATE), int(0.1 * RATE)
    power = (total[span::step] - total[:-span:step]) / span
    level = lambda p: -0.691 + 10 * np.log10(p + 1e-12)
    power = power[level(power) > -70]
    return level(power[level(power) > level(power.mean()) - 10].mean())


def make(name):
    source, target, seconds = TUNES[name]
    sound = read(source)
    if seconds:
        sound = sound[:round(seconds * RATE)].copy()
    sound = sound * 10 ** ((target - loudness(sound)) / 20)
    # 끝에서 처음으로 돌아갈 때 툭 소리가 나지 않게 아주 짧게 줄인다. 첫 박은 무뎌지지 않게 둔다.
    out, into = int(0.008 * RATE), int(0.0008 * RATE)
    sound[-out:] *= np.cos(np.linspace(0, np.pi / 2, out))[:, None] ** 2
    sound[:into] *= np.linspace(0, 1, into)[:, None]
    peak = np.abs(sound).max()
    if peak > 0.98:
        raise ValueError("%s: 소리가 찌그러진다(%.2f)" % (name, peak))
    path = os.path.join(FOLDER, name + ".ogg")
    # 한꺼번에 쓰면 libsndfile이 멈추는 일이 있어 나누어 쓴다.
    with soundfile.SoundFile(path, "w", RATE, 2, format="OGG", subtype="VORBIS") as file:
        for i in range(0, len(sound), 16384):
            file.write(sound[i:i + 16384].astype("float32"))
    print("%s %.1f초, 가장 큰 소리 %.2f, %dKB (%s)" % (name, len(sound) / RATE, peak, os.path.getsize(path) // 1024, source))


if __name__ == "__main__":
    os.makedirs(FOLDER, exist_ok=True)
    # Godot이 원본까지 가져와 실행 파일에 담지 않게 한다.
    open(os.path.join(SOURCE, ".gdignore"), "a").close()
    for tune in sys.argv[1:] or TUNES:
        make(tune)
