"""Paints the night sky texture: python art/bake_sky.py assets/scene/sky.webp"""

import sys

import numpy as np
from PIL import Image

WIDTH, HEIGHT = 1400, 1600
random = np.random.default_rng(12)


def smooth_noise(cells_x: int, cells_y: int) -> np.ndarray:
    grid = Image.fromarray(random.random((cells_y, cells_x)).astype(np.float32))
    return np.asarray(grid.resize((WIDTH, HEIGHT), Image.Resampling.BICUBIC))


def cloud_noise(cells_x: int, cells_y: int, octaves: int = 6) -> np.ndarray:
    layers = [smooth_noise(cells_x * 2**i, cells_y * 2**i) / 2**i for i in range(octaves)]
    total = np.sum(layers, axis=0)
    return (total - total.min()) / (total.max() - total.min())


def smoothstep(low: float, high: float, values: np.ndarray) -> np.ndarray:
    t = np.clip((values - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def color(hex_code: str) -> np.ndarray:
    return np.array([int(hex_code[i : i + 2], 16) / 255 for i in (0, 2, 4)])


y, x = np.mgrid[0:HEIGHT, 0:WIDTH].astype(np.float32)
y, x = y / HEIGHT, x / WIDTH

stops = [0, 0.35, 0.7, 0.9, 1]
colors = np.array([color(c) for c in ("050817", "0a1431", "142752", "28456f", "46648a")])
sky = np.stack([np.interp(y, stops, colors[:, channel]) for channel in range(3)], axis=-1)

# Milky Way: a bright band with warm core and dark dust lanes.
warp = cloud_noise(3, 3) - 0.5
across = (y - (0.78 - 0.85 * x)) / 1.31 + 0.16 * warp
band = np.exp(-((across / 0.13) ** 2))
core = np.exp(-((across / 0.05) ** 2))
texture = cloud_noise(6, 7)
dust = smoothstep(0.5, 0.72, cloud_noise(7, 8)) * np.exp(-((across / 0.075) ** 2))
fade = smoothstep(1.0, 0.55, y)
glow = band * (0.25 + 0.95 * texture**1.6) * fade
sky += glow[..., None] * color("4a5f9c") * 0.55
sky += (core * texture**2 * fade)[..., None] * color("d9a7a0") * 0.30
sky *= 1 - 0.38 * (dust * fade)[..., None]

# Stars: many faint, few bright, denser inside the band.
star_field = np.zeros((HEIGHT, WIDTH, 3))
tints = np.array([color(c) for c in ("ffffff", "cfe0ff", "a9c6ff", "ffe9cf", "ffd2a8")])
for _ in range(16000):
    star_x, star_y = random.random(2)
    row, column = int(star_y * (HEIGHT - 1)), int(star_x * (WIDTH - 1))
    if random.random() > 0.22 + 0.78 * band[row, column]:
        continue
    brightness = min(1.0, 0.10 / (random.random() + 0.06) ** 0.75)
    star_field[row, column] += tints[random.integers(len(tints))] * brightness
for _ in range(95):
    row, column = random.integers(14, int(HEIGHT * 0.93)), random.integers(14, WIDTH - 14)
    size = random.uniform(0.7, 1.7)
    dy, dx = np.mgrid[-14:15, -14:15]
    distance = np.hypot(dx, dy)
    halo = np.exp(-((distance / size) ** 2)) + 0.13 * np.exp(-distance / (2.4 * size))
    star_field[row - 14 : row + 15, column - 14 : column + 15] += (
        halo[..., None] * tints[random.integers(len(tints))] * random.uniform(0.6, 1)
    )
sky += star_field * smoothstep(1.0, 0.8, y)[..., None] * (1 - 0.6 * dust[..., None])

# Low clouds, lit along their upper edge.
banks = cloud_noise(4, 14)
height_mask = np.exp(-(((y - 0.9) / 0.10) ** 2))
density = smoothstep(0.46, 0.74, banks) * height_mask
below = np.pad(density, ((0, 9), (0, 0)), mode="edge")[9:]
edge = np.clip(density - below, 0, 1)
sky = sky * (1 - 0.72 * density[..., None]) + density[..., None] * color("1b2b4d") * 0.72
sky += edge[..., None] * color("8fa6cf") * 0.9

sky += random.normal(0, 0.006, sky.shape)
pixels = (np.clip(sky, 0, 1) * 255).astype(np.uint8)
Image.fromarray(pixels).save(sys.argv[1], quality=90, method=6)
