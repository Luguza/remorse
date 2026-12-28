"""Composes the lullaby and the sound of the sea: python art/bake_sound.py

Both are loops: a sound that rings past the end continues at the start.
Notes are MIDI numbers, times are seconds unless a name says beats.
"""

import wave
from pathlib import Path

import numpy as np

ASSETS = Path(__file__).parent.parent / "assets" / "scene"
SAMPLE_RATE = 22050

BEATS_PER_BAR = 3
BEAT = 60 / 72
KEY_TONE_HERTZ = 650.0
KEY_TONE_NOTE = 76  # The music is tuned so that the Morse tone is its E.

# Bass, fifth and tenth of each bar's chord.
G, G_OVER_B, A_MINOR = (43, 50, 59), (47, 55, 62), (45, 52, 60)
B_MINOR, C, D, E_MINOR = (47, 54, 62), (48, 55, 64), (50, 57, 66), (52, 59, 67)
CHORDS = [
    G, E_MINOR, C, D, G, E_MINOR, A_MINOR, D,
    G, B_MINOR, C, G_OVER_B, A_MINOR, D, G, G,
    C, D, B_MINOR, E_MINOR, C, G_OVER_B, A_MINOR, D,
    G, E_MINOR, C, D, E_MINOR, C, D, G,
]  # fmt: skip

# The melody of each bar as (note, beats).
MELODY = [
    [(71, 2), (74, 1)], [(71, 3)], [(67, 1), (69, 1), (71, 1)], [(69, 3)],
    [(71, 2), (74, 1)], [(79, 2), (76, 1)], [(76, 1), (72, 2)], [(69, 3)],
    [(71, 2), (74, 1)], [(78, 2), (74, 1)], [(76, 3)], [(74, 2), (71, 1)],
    [(72, 1), (71, 1), (69, 1)], [(66, 2), (69, 1)], [(67, 3)], [],
    [(76, 2), (79, 1)], [(78, 2), (74, 1)], [(74, 3)], [(71, 3)],
    [(76, 1), (74, 1), (72, 1)], [(71, 2), (67, 1)], [(69, 2), (72, 1)], [(69, 3)],
    [(71, 2), (74, 1)], [(71, 3)], [(67, 1), (69, 1), (71, 1)], [(74, 2), (69, 1)],
    [(67, 2), (71, 1)], [(76, 2), (74, 1)], [(71, 1), (69, 1), (66, 1)], [(67, 3)],
]  # fmt: skip

SEA_SECONDS = 40
SWELL_COUNT = 7


def frequency(note: float) -> float:
    return KEY_TONE_HERTZ * 2 ** ((note - KEY_TONE_NOTE) / 12)


def add_wrapped(track: np.ndarray, sound: np.ndarray, start: float) -> None:
    """Adds [sound]; what passes the end of the loop lands at its start."""
    positions = (int(start * SAMPLE_RATE) + np.arange(len(sound))) % track.shape[1]
    np.add.at(track[0], positions, sound[:, 0])
    np.add.at(track[1], positions, sound[:, 1])


def panned(sound: np.ndarray, right: float) -> np.ndarray:
    return np.stack([sound * np.cos(right * np.pi / 2), sound * np.sin(right * np.pi / 2)], axis=1)


def felt_piano(note: float, loudness: float, random: np.random.Generator) -> np.ndarray:
    """A soft hammer on two strings that are not quite in tune."""
    seconds = np.arange(int(5.0 * SAMPLE_RATE)) / SAMPLE_RATE
    pitch = frequency(note)
    ring = 2.4 * 2 ** ((60 - note) / 24)
    sound = np.zeros_like(seconds)
    for partial in range(1, 9):
        partial_pitch = partial * pitch * np.sqrt(1 + 0.0004 * partial**2)
        if partial_pitch > 0.45 * SAMPLE_RATE:
            break
        strength = np.exp(-0.8 * (partial - 1)) * np.exp(-partial_pitch / 2600)
        decay = np.exp(-seconds * (0.7 + 0.45 * partial) / ring)
        for detune in (-0.0005, 0.0006):
            phase = random.uniform(0, 2 * np.pi)
            sound += strength * decay * np.sin(2 * np.pi * partial_pitch * (1 + detune) * seconds + phase)
    attack = 1 - np.exp(-seconds / 0.007)
    release = np.clip((seconds[-1] - seconds) / 0.8, 0, 1)
    return panned(loudness * sound * attack * release, right=0.35 + (note - 43) / 100)


def warm_pad(note: float, length: float, random: np.random.Generator) -> np.ndarray:
    """Slow strings: a few voices that drift against each other."""
    seconds = np.arange(int((length + 1.6) * SAMPLE_RATE)) / SAMPLE_RATE
    swell = np.clip(seconds / 1.4, 0, 1) * np.clip((seconds[-1] - seconds) / 1.6, 0, 1)
    swell = np.sin(swell * np.pi / 2) ** 2
    result = np.zeros((len(seconds), 2))
    for right in (0.15, 0.5, 0.85):
        pitch = frequency(note) * (1 + random.normal(0, 0.0018))
        vibrato = 0.6 * np.sin(2 * np.pi * random.uniform(0.15, 0.4) * seconds + random.uniform(0, 6))
        phase = 2 * np.pi * pitch * seconds + vibrato
        sound = sum(np.sin(partial * phase) / partial**2.3 for partial in range(1, 6))
        result += panned(sound * swell, right)
    return result


def with_hall(track: np.ndarray, random: np.random.Generator) -> np.ndarray:
    """Adds the echo of a warm room, going round the loop."""
    seconds = np.arange(int(2.8 * SAMPLE_RATE)) / SAMPLE_RATE
    response = random.normal(size=(2, len(seconds))) * np.exp(-seconds / 0.55) * np.clip(seconds / 0.02, 0, 1)
    size = track.shape[1]
    pitch = np.fft.rfftfreq(size, 1 / SAMPLE_RATE)
    spectrum = np.fft.rfft(response, size) / (1 + (pitch / 1500) ** 2)
    spectrum *= pitch**2 / (pitch**2 + 180**2)
    echo = np.fft.irfft(np.fft.rfft(track) * spectrum, size)
    return track + 0.38 * echo * np.std(track) / np.std(echo)


def lullaby() -> np.ndarray:
    random = np.random.default_rng(7)
    bar_seconds = BEATS_PER_BAR * BEAT
    track = np.zeros((2, int(len(CHORDS) * bar_seconds * SAMPLE_RATE)))
    for bar, (chord, melody) in enumerate(zip(CHORDS, MELODY, strict=True)):
        bar_start = bar * bar_seconds
        for beat, (note, loudness) in enumerate(zip(chord, (0.34, 0.20, 0.23), strict=True)):
            start = bar_start + beat * BEAT + abs(random.normal(0, 0.012))
            add_wrapped(track, felt_piano(note, loudness * random.uniform(0.85, 1.1), random), start)
        for note in chord:
            add_wrapped(track, 0.022 * warm_pad(note + 12 * (note < 48), bar_seconds, random), bar_start)
        beat = 0
        for note, beats in melody:
            start = bar_start + beat * BEAT + 0.015 + abs(random.normal(0, 0.014))
            add_wrapped(track, felt_piano(note, 0.42 * random.uniform(0.85, 1.1), random), start)
            beat += beats
    return with_hall(track, random)


def coloured_noise(random: np.random.Generator, low: float, high: float, tilt: float) -> np.ndarray:
    """Looping noise between two pitches; a higher [tilt] sounds darker."""
    size = SEA_SECONDS * SAMPLE_RATE
    pitch = np.maximum(np.fft.rfftfreq(size, 1 / SAMPLE_RATE), 1)
    shape = pitch**-tilt / (1 + (low / pitch) ** 4) / (1 + (pitch / high) ** 4)
    noise = np.fft.irfft(np.fft.rfft(random.normal(size=(2, size))) * shape, size)
    return noise / np.std(noise)


def sea() -> np.ndarray:
    """Gentle swells: each one gathers, washes ashore and trickles back."""
    random = np.random.default_rng(11)
    size = SEA_SECONDS * SAMPLE_RATE
    seconds = np.arange(size) / SAMPLE_RATE
    wash, trickle = np.zeros(size), np.zeros(size)
    for swell in range(SWELL_COUNT):
        peak = (swell + random.uniform(-0.22, 0.22)) * SEA_SECONDS / SWELL_COUNT
        since_peak = (seconds - peak + SEA_SECONDS / 2) % SEA_SECONDS - SEA_SECONDS / 2
        loudness = random.uniform(0.55, 1.0)
        fading = np.where(since_peak < 0, 1.3, 2.1)
        wash += loudness * np.exp(-((since_peak / fading) ** 2))
        trickle += loudness * np.exp(-(((since_peak - 1.5) / 1.7) ** 2))
    depths = coloured_noise(random, 45, 260, tilt=0.8)
    surf = coloured_noise(random, 320, 1300, tilt=0.5)
    foam = coloured_noise(random, 1400, 5200, tilt=0.6)
    return 0.20 * depths + (0.12 + 0.70 * wash) * surf + (0.02 + 0.16 * trickle) * foam


def save(name: str, track: np.ndarray) -> None:
    samples = (np.tanh(track / np.abs(track).max() * 1.1) / np.tanh(1.1) * 0.9 * 32767).astype("<i2")
    with wave.open(str(ASSETS / name), "wb") as file:
        file.setnchannels(2)
        file.setsampwidth(2)
        file.setframerate(SAMPLE_RATE)
        file.writeframes(samples.T.tobytes())


if __name__ == "__main__":
    save("lullaby.wav", lullaby())
    save("sea.wav", sea())
