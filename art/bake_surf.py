"""Renders a wave that breaks on a rock as a sheet of frames: python art/bake_surf.py

Each wave rolls in, throws up droplets and mist, and leaves foam that dissolves.
Lengths are scene units, times are seconds. lib/scene/surf.dart plays the sheet.
"""

from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom

SHEET = Path(__file__).parent.parent / "assets" / "scene" / "surf.webp"

FRAME_WIDTH, FRAME_HEIGHT = 44, 26
WATERLINE = 20
PIXELS_PER_UNIT = 5
FRAMES_PER_WAVE = 40
WAVES = 3
COLUMNS = 8
WAVE_SECONDS = 3.2
IMPACT = 0.55

GRAVITY = 17.0
JETS = 11
DROPLETS_PER_JET = 420
BLUR_STEPS = 8

THIN_FOAM = np.array([0.42, 0.54, 0.72])
THICK_FOAM = np.array([0.80, 0.88, 0.98])


def smoothstep(low: float, high: float, value: np.ndarray) -> np.ndarray:
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def cloud(random: np.random.Generator, cell: tuple[float, float]) -> np.ndarray:
    """Soft noise from 0 to 1 over one frame; [cell] is the blob height and width."""
    shape = np.array([FRAME_HEIGHT, FRAME_WIDTH]) * PIXELS_PER_UNIT
    result = np.zeros(shape)
    for octave, weight in enumerate((0.55, 0.30, 0.15)):
        cells = np.ceil(shape / PIXELS_PER_UNIT / np.array(cell) * 2**octave).astype(int) + 2
        blobs = zoom(random.random(cells), shape / (cells - 1.0) * 1.05, order=3)
        result += weight * blobs[: shape[0], : shape[1]]
    return np.clip(result, 0, 1)


class Droplets:
    """Water thrown up in uneven jets where the wave meets the rock."""

    def __init__(self, random: np.random.Generator) -> None:
        jet_x = random.normal(0, 5.5, JETS)
        jet_speed = random.uniform(8, 21, JETS) * np.exp(-((jet_x / 11) ** 2))
        jet_lean = jet_x * 0.045 + random.normal(0, 0.13, JETS)
        jet_delay = np.abs(jet_x) * 0.022 + random.uniform(0, 0.10, JETS)
        jet = np.repeat(np.arange(JETS), DROPLETS_PER_JET)
        count = len(jet)
        speed = jet_speed[jet] * random.beta(2.2, 1.5, count) * 1.15
        angle = jet_lean[jet] + random.normal(0, 0.15, count)
        self.start = IMPACT + jet_delay[jet] + random.exponential(0.09, count)
        self.x = jet_x[jet] + random.normal(0, 1.0, count)
        self.speed_x = speed * np.sin(angle)
        self.speed_up = speed * np.cos(angle)
        self.weight = random.gamma(0.8, 1.0, count)

    def density(self, seconds: float, shutter: float) -> np.ndarray:
        shape = (FRAME_HEIGHT * PIXELS_PER_UNIT, FRAME_WIDTH * PIXELS_PER_UNIT)
        picture = np.zeros(shape)
        for step in range(BLUR_STEPS):
            age = seconds + shutter * step / BLUR_STEPS - self.start
            up = self.speed_up * age - GRAVITY / 2 * age**2
            column = ((self.x + self.speed_x * age + FRAME_WIDTH / 2) * PIXELS_PER_UNIT).astype(int)
            row = ((WATERLINE - up) * PIXELS_PER_UNIT).astype(int)
            flying = (age > 0) & (up > -0.3)
            flying &= (column >= 0) & (column < shape[1]) & (row >= 0) & (row < shape[0])
            np.add.at(picture, (row[flying], column[flying]), self.weight[flying] / BLUR_STEPS)
        return picture


def wave_frames(seed: int) -> list[np.ndarray]:
    random = np.random.default_rng(seed)
    droplets = Droplets(random)
    lace, ragged, holes = cloud(random, (0.9, 3.2)), cloud(random, (2, 6)), cloud(random, (2.5, 3.5))
    rows, columns = lace.shape
    x = (np.arange(columns) + 0.5)[None, :] / PIXELS_PER_UNIT - FRAME_WIDTH / 2
    y = (np.arange(rows) + 0.5)[:, None] / PIXELS_PER_UNIT - WATERLINE
    shutter = WAVE_SECONDS / FRAMES_PER_WAVE
    mist = np.zeros_like(lace)
    frames = []
    for index in range(FRAMES_PER_WAVE):
        seconds = index * shutter
        since_impact = seconds - IMPACT
        fresh = droplets.density(seconds, shutter)
        spray = gaussian_filter(fresh, 0.55) * 0.9 + gaussian_filter(fresh, 2.0) * 0.45
        mist = 0.90 * np.roll(mist, 1, axis=1) + 0.12 * gaussian_filter(fresh, 7)
        veil = mist * (0.5 + holes)

        # The crest rolls in from the open sea, which is lower in the picture.
        approach = np.clip(seconds / IMPACT, 0, 1)
        crest_y = 3.6 * (1 - approach) ** 1.3 + 0.010 * x**2 * (1 - approach) + 1.6 * (ragged - 0.5)
        crest_width = 5 + 7 * approach
        crest = np.exp(-(((y - crest_y) / (0.35 + 0.35 * approach)) ** 2)) * np.exp(-((x / crest_width) ** 4))
        crest *= smoothstep(0.30, 0.62, lace) * approach * np.exp(-4 * max(since_impact, 0))

        # Then the foam slides back and tears open into lace.
        foam = 0.0
        if since_impact > 0:
            spread = 1 - np.exp(-2.6 * since_impact)
            reach = 7 + 9 * spread
            depth = 0.7 + 2.6 * spread * (0.6 + 0.8 * ragged)
            sheet = np.exp(-((x / reach) ** 4)) * smoothstep(-0.7, 0.1, y) * (1 - smoothstep(0.5, 1.0, y / depth))
            tear = 0.22 + 0.36 * since_impact / (WAVE_SECONDS - IMPACT)
            foam = sheet * smoothstep(tear, tear + 0.22, lace) * smoothstep(0, 0.15, np.array(since_impact))
        fading = 1 - smoothstep(0.72, 0.98, np.array(seconds / WAVE_SECONDS))
        thickness = (spray + 0.9 * veil + 1.3 * crest + 1.0 * foam) * fading
        frames.append(coloured(thickness, x, y))
    return frames


def coloured(thickness: np.ndarray, x: np.ndarray, y: np.ndarray) -> np.ndarray:
    border = smoothstep(0, 3, FRAME_WIDTH / 2 - np.abs(x)) * smoothstep(0, 2, y + WATERLINE)
    alpha = 0.92 * (1 - np.exp(-thickness)) * border
    colour = THIN_FOAM + (THICK_FOAM - THIN_FOAM) * smoothstep(0.1, 0.9, alpha)[..., None]
    return np.dstack([colour, alpha])


def bake() -> None:
    frames = [frame for wave in range(WAVES) for frame in wave_frames(seed=wave + 1)]
    lines = [np.hstack(frames[start : start + COLUMNS]) for start in range(0, len(frames), COLUMNS)]
    pixels = (np.vstack(lines) * 255).round().astype(np.uint8)
    Image.fromarray(pixels).save(SHEET, quality=88, method=4)


if __name__ == "__main__":
    bake()
