"""Renders the island and the boulder as moonlit terrain: python art/bake_rocks.py

The island carries art/buildings.png and art/dwelling.png (stairs, dock and
boat), transparent renders of the SVG drawings at PIXELS_PER_UNIT. All lengths are units of that drawing.
"""

from dataclasses import dataclass
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, grey_opening, zoom
from scipy.spatial import cKDTree

ART = Path(__file__).parent
SCENE = ART.parent / "assets/scene"

PIXELS_PER_UNIT = 6
OVERSAMPLING = 2
SAMPLES_PER_UNIT = PIXELS_PER_UNIT * OVERSAMPLING

# The camera looks slightly down, so depth lifts a point on the screen.
CAMERA_TILT = 0.13

MOON_DIRECTION = np.array([-0.62, 0.62, 0.48]) / np.linalg.norm([-0.62, 0.62, 0.48])
MOON_COLOR = np.array([0.80, 0.90, 1.12])
SKY_COLOR = np.array([0.20, 0.27, 0.42])
LAMP_COLOR = np.array([1.0, 0.66, 0.32])
SHADOW_SLOPE = 0.95

# Wind and water round the broken edges over this length.
WORN_EDGE = 0.13


@dataclass
class Terrain:
    """Heights on a grid: rows run from the front to the back, columns to the right."""

    x: np.ndarray
    depth: np.ndarray
    height: np.ndarray
    grass: np.ndarray


def noise(shape: tuple[int, int], cell: tuple[float, float], seed: int) -> np.ndarray:
    """Smooth noise from 0 to 1 with cells of the given size in samples."""
    rows, columns = (int(np.ceil(n / c)) + 3 for n, c in zip(shape, cell))
    grid = np.random.default_rng(seed).random((rows, columns)).astype(np.float32)
    smooth = zoom(grid, (cell[0], cell[1]), order=3, mode="nearest", grid_mode=True)
    return np.clip(smooth[: shape[0], : shape[1]], 0, 1)


def fractal(shape: tuple[int, int], cell: float, seed: int, octaves: int = 5) -> np.ndarray:
    total, weight, amplitude = np.zeros(shape, np.float32), 0.0, 1.0
    for octave in range(octaves):
        size = max(cell / 2**octave, 1.5)
        total += amplitude * noise(shape, (size, size), seed + octave)
        weight += amplitude
        amplitude *= 0.5
    return total / weight


def facets(x: np.ndarray, y: np.ndarray, cell: float, seed: int) -> np.ndarray:
    """Broken faces: every Voronoi cell is a plane with its own tilt, about -1 to 1."""
    random = np.random.default_rng(seed)
    low = np.array([x.min(), y.min()]) - cell
    high = np.array([x.max(), y.max()]) + cell
    count = int(np.prod((high - low) / cell))
    centres = random.uniform(low, high, (count, 2))
    tilts = random.normal(0, 0.75, (count, 2))
    offsets = random.uniform(-0.3, 0.3, count)
    points = np.stack([x.ravel(), y.ravel()], axis=1)
    nearest = cKDTree(centres).query(points, workers=4)[1]
    planes = ((points - centres[nearest]) / cell * tilts[nearest]).sum(axis=1)
    return (planes + offsets[nearest]).reshape(x.shape).astype(np.float32)


def smoothstep(low: float, high: float, value: np.ndarray) -> np.ndarray:
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def without_needles(height: np.ndarray) -> np.ndarray:
    """Removes peaks that are thinner than a real stone could be."""
    stone = 2 * SAMPLES_PER_UNIT + 1
    return np.minimum(height, grey_opening(height, (stone, stone)) + 0.8)


def grid(left: float, right: float, front: float, back: float) -> tuple[np.ndarray, np.ndarray]:
    columns = np.arange(left, right, 1 / SAMPLES_PER_UNIT, dtype=np.float32)
    rows = np.arange(front, back, 1 / SAMPLES_PER_UNIT, dtype=np.float32)
    x, depth = np.meshgrid(columns, rows)
    return x, depth


def craggy(x: np.ndarray, depth: np.ndarray, seed: int, scale: float) -> np.ndarray:
    """Rock relief of large blocks, broken stones and small chips."""
    bend = 7 * scale * SAMPLES_PER_UNIT
    warp_x = 5 * scale * (fractal(x.shape, bend, seed, 4) - 0.5)
    warp_depth = 5 * scale * (fractal(x.shape, bend, seed + 20, 4) - 0.5)
    px, pd = x + warp_x, depth + warp_depth
    relief = scale * (
        4.6 * facets(px, pd, 15 * scale, seed)
        + 2.5 * facets(px, pd, 6.5 * scale, seed + 1)
        + 1.1 * facets(px, pd, 2.6 * scale, seed + 2)
        + 1.2 * (fractal(x.shape, 3 * scale * SAMPLES_PER_UNIT, seed + 3) - 0.5)
    )
    return gaussian_filter(relief, WORN_EDGE * SAMPLES_PER_UNIT)


def island() -> Terrain:
    x, depth = grid(-20, 260, -52, 40)
    coast = 1 + 0.42 * (fractal(x.shape, 34 * SAMPLES_PER_UNIT, 7) - 0.5) * 2
    centred = np.where(x < 116, (x - 116) / 116, (x - 116) / 112)
    distance = np.hypot(centred, depth / 44) / coast
    crags = craggy(x, depth, 11, 1.0)

    plateau = 28 + 3.0 * (fractal(x.shape, 40 * SAMPLES_PER_UNIT, 31) - 0.5)
    shelf = 9 + 0.8 * crags
    cliff = smoothstep(0.80, 0.50, distance + 0.032 * crags)
    beach = smoothstep(1.02, 0.80, distance + 0.03 * crags)
    height = shelf * beach + (plateau - 9) * cliff + 0.85 * crags * beach * (1 - 0.75 * cliff)
    height -= 5 * smoothstep(0.94, 1.12, distance)

    height = without_needles(height)

    level = smoothstep(0.62, 0.46, distance + 0.10 * (fractal(x.shape, 9 * SAMPLES_PER_UNIT, 41) - 0.5))
    patches = smoothstep(0.50, 0.62, fractal(x.shape, 11 * SAMPLES_PER_UNIT, 43))
    ledges = patches * smoothstep(14, 19, height) * 0.9
    grass = np.maximum(level, ledges)
    blades = noise(x.shape, (6, 3.2), 51) * (0.4 + 1.2 * fractal(x.shape, 5 * SAMPLES_PER_UNIT, 53))
    bushes = smoothstep(0.60, 0.74, fractal(x.shape, 8 * SAMPLES_PER_UNIT, 57, 3)) * level
    ground = height * (1 - level) + level * (plateau + 0.10 * crags)
    height = ground + grass * (1.5 * blades + 0.3) + 2.6 * bushes * (0.6 + 0.6 * blades)
    return Terrain(x, depth, height, grass)


def boulder() -> Terrain:
    x, depth = grid(0, 70, -20, 20)
    distance = np.hypot((x - 34) / 29, depth / 17)
    crags = craggy(x, depth, 71, 0.75)
    core = np.hypot((x - 31) / 23, depth / 15) + 0.05 * crags
    slanted_top = 25 - 0.42 * np.abs(x - 25) + 0.25 * depth
    block = np.minimum(slanted_top, 62 * np.clip(1 - core, 0, 1))
    shoulder = 9 * smoothstep(1.02, 0.6, distance) - 1.5
    height = np.maximum(block, shoulder) + 1.5 * crags * smoothstep(1.05, 0.7, distance)
    height = without_needles(height)
    height -= 5 * smoothstep(0.92, 1.1, distance)
    return Terrain(x, depth, height, np.zeros_like(height))


def shade(terrain: Terrain, lamps: list[tuple[float, float, float, float]], seed: int) -> np.ndarray:
    """Colour of every grid point; a lamp is x, depth, height and reach."""
    height, shape = terrain.height, terrain.height.shape
    slope_depth, slope_x = np.gradient(height, 1 / SAMPLES_PER_UNIT)
    normal = np.stack([-slope_x, np.ones_like(height), slope_depth], axis=-1)
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)

    ramp = height + SHADOW_SLOPE * terrain.x
    shadow_depth = np.maximum.accumulate(ramp, axis=1) - ramp
    lit = 1 - 0.88 * smoothstep(0.15, 2.2, shadow_depth)
    moon = np.clip(normal @ MOON_DIRECTION, 0, 1) * lit

    hollow = gaussian_filter(height, 1.3 * SAMPLES_PER_UNIT) - height
    crevice = gaussian_filter(height, 0.35 * SAMPLES_PER_UNIT) - height
    open_sky = np.clip(1 - 0.20 * hollow, 0.25, 1.15) * np.clip(1 - 0.75 * crevice, 0.35, 1.3)
    open_sky *= 0.55 + 0.45 * normal[..., 1]

    tone = fractal(shape, 16 * SAMPLES_PER_UNIT, seed)[..., None]
    grain = fractal(shape, 0.9 * SAMPLES_PER_UNIT, seed + 9, 3)[..., None]
    rock = np.array([0.19, 0.20, 0.23]) * (1 - tone) + np.array([0.40, 0.35, 0.31]) * tone
    lichen = smoothstep(0.56, 0.68, fractal(shape, 6 * SAMPLES_PER_UNIT, seed + 15))[..., None]
    rock = rock * (1 - 0.35 * lichen) + np.array([0.36, 0.37, 0.24]) * 0.35 * lichen
    rock *= 0.62 + 0.76 * grain
    streaks = noise(shape, (7, 2.6), seed + 19)[..., None]
    meadow = np.array([0.13, 0.20, 0.12]) * (0.45 + 1.1 * streaks) * (0.7 + 0.6 * tone)
    grass = terrain.grass[..., None]
    surface = rock * (1 - grass) + meadow * grass

    waterline = height + 2.4 * (fractal(shape, 5 * SAMPLES_PER_UNIT, seed + 25) - 0.5)
    wet = smoothstep(4.6, 2.2, waterline)[..., None]
    surface *= 1 - 0.58 * wet

    light = 1.25 * moon[..., None] * MOON_COLOR + open_sky[..., None] * SKY_COLOR
    for lamp_x, lamp_depth, lamp_height, reach in lamps:
        away = np.sqrt((terrain.x - lamp_x) ** 2 + (terrain.depth - lamp_depth) ** 2 + (height - lamp_height) ** 2)
        light = light + (0.9 * np.exp(-away / reach) * open_sky)[..., None] * LAMP_COLOR
    half_way = MOON_DIRECTION + np.array([0, 0.1, 1])
    half_way /= np.linalg.norm(half_way)
    gloss = np.clip(normal @ half_way, 0, 1) ** 26 * lit
    return surface * light + (0.34 * gloss[..., None] * wet) * MOON_COLOR


def project(terrain: Terrain, colour: np.ndarray, waterline: float, size: tuple[int, int]) -> Image.Image:
    """Looks at the terrain from the front; [waterline] is the screen height of depth 0."""
    width, height = size[0] * SAMPLES_PER_UNIT, size[1] * SAMPLES_PER_UNIT
    lift = terrain.height + CAMERA_TILT * terrain.depth
    lift = np.where(terrain.height > 0, lift, -1e3)
    skyline = np.maximum.accumulate(lift, axis=0)
    levels = waterline - (np.arange(height) + 0.5) / SAMPLES_PER_UNIT
    picture = np.zeros((height, width, 4), np.float32)
    last_row = len(skyline) - 1
    for column in range(min(width, skyline.shape[1])):
        row = np.searchsorted(skyline[:, column], levels)
        shore = np.argmax(terrain.height[:, column] > 0)
        bottom = CAMERA_TILT * terrain.depth[shore, column]
        solid = (row <= last_row) & (levels >= bottom) & (terrain.height[shore, column] > 0)
        picture[solid, column, :3] = colour[row[solid], column]
        picture[solid, column, 3] = 1
    picture[..., :3] *= weathering(picture.shape[:2])[..., None]
    add_foam(picture, terrain, levels)
    image = Image.fromarray((np.clip(tone_curve(picture), 0, 1) * 255).astype(np.uint8))
    return image.resize((size[0] * PIXELS_PER_UNIT, size[1] * PIXELS_PER_UNIT), Image.Resampling.BOX)


def weathering(shape: tuple[int, int]) -> np.ndarray:
    """Stains and layers on the faces that the camera sees."""
    grain = fractal(shape, 1.1 * SAMPLES_PER_UNIT, 101, 3)
    layers = noise(shape, (0.9 * SAMPLES_PER_UNIT, 9 * SAMPLES_PER_UNIT), 103)
    stains = fractal(shape, 14 * SAMPLES_PER_UNIT, 105, 3)
    return (0.74 + 0.40 * grain) * (0.82 + 0.28 * layers) * (0.66 + 0.56 * stains)


def tone_curve(picture: np.ndarray) -> np.ndarray:
    result = picture.copy()
    result[..., :3] = np.clip(picture[..., :3], 0, None) ** (1 / 1.2)
    return result


def add_foam(picture: np.ndarray, terrain: Terrain, levels: np.ndarray) -> None:
    """Broken white water where the front of the rock meets the sea."""
    columns = picture.shape[1]
    above = terrain.height > 0
    has_shore = above.any(axis=0)
    shore = CAMERA_TILT * terrain.depth[np.argmax(above, axis=0), np.arange(columns)]
    shore = np.interp(np.arange(columns), np.flatnonzero(has_shore), shore[has_shore])
    shore = gaussian_filter(shore, 0.5 * SAMPLES_PER_UNIT)
    distance = levels[:, None] - shore[None, :]
    churn = noise(distance.shape, (0.8 * SAMPLES_PER_UNIT, 3 * SAMPLES_PER_UNIT), 91)
    churn = 0.6 * churn + 0.4 * fractal(distance.shape, 1.2 * SAMPLES_PER_UNIT, 93, 3)
    swash = 0.4 + 1.9 * fractal(distance.shape, 12 * SAMPLES_PER_UNIT, 97, 3)
    band = np.exp(-((distance / (0.62 * swash)) ** 2)) * smoothstep(0.30, 0.62, churn)
    alpha = np.clip(0.8 * band, 0, 1) * gaussian_filter(has_shore.astype(np.float32), 8)
    foam = np.array([0.46, 0.56, 0.70])
    solid = picture[..., 3]
    total = alpha + solid * (1 - alpha)
    mixed = foam * alpha[..., None] + picture[..., :3] * (solid * (1 - alpha))[..., None]
    picture[..., :3] = mixed / np.maximum(total, 1e-4)[..., None]
    picture[..., 3] = total


def with_buildings(ground: Image.Image) -> Image.Image:
    """Stands the buildings in the grass, with their shadow on the ground."""
    buildings = Image.open(ART / "buildings.png").convert("RGBA")
    ground_pixels = np.asarray(ground).astype(np.float32)
    solid = np.asarray(buildings)[..., 3].astype(np.float32) / 255
    shadow = gaussian_filter(np.roll(solid, (6, 26), axis=(0, 1)), (4, 14))
    ground_pixels[..., :3] *= (1 - 0.5 * np.clip(shadow, 0, 1))[..., None]
    shaded = Image.fromarray(ground_pixels.astype(np.uint8))
    scene = Image.alpha_composite(shaded, buildings)

    # Tufts in front of the walls hide the straight lower edges.
    rows, columns = solid.shape
    y = (np.arange(rows) + 0.5)[:, None] / PIXELS_PER_UNIT
    x = np.arange(columns)[None, :] / PIXELS_PER_UNIT - 20
    base = np.where(x < 132, 90.4, 87.2)
    tips = base - 2.6 * noise((1, columns), (1, 3.0), 5) * (0.5 + noise((1, columns), (1, 24), 6))
    in_front = smoothstep(-0.2, 0.3, y - tips) * (solid > 0)
    shade_of_blade = 0.55 + 0.75 * noise((rows, columns), (9, 3), 8)
    tuft_color = np.array([36, 52, 46]) * shade_of_blade[..., None]
    pixels = np.asarray(scene).astype(np.float32)
    pixels[..., :3] += (tuft_color - pixels[..., :3]) * in_front[..., None]
    return Image.fromarray(np.clip(pixels, 0, 255).astype(np.uint8))


def bake_island() -> None:
    terrain = island()
    lamps = [(108, -4, 40, 15), (145, -8, 33, 6), (161, -8, 33, 6)]
    ground = project(terrain, shade(terrain, lamps, 61), waterline=119.0, size=(280, 136))
    dwelling = Image.open(ART / "dwelling.png").convert("RGBA")
    Image.alpha_composite(with_buildings(ground), dwelling).save(SCENE / "lighthouse.png")


def bake_boulder() -> None:
    terrain = boulder()
    project(terrain, shade(terrain, [], 81), waterline=37.6, size=(70, 46)).save(SCENE / "boulder.png")


if __name__ == "__main__":
    bake_island()
    bake_boulder()
