"""Paints every app icon from the scene art: python art/bake_icons.py"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

PROJECT = Path(__file__).parent.parent
SCENE = PROJECT / "assets/scene"
ANDROID_RESOURCES = PROJECT / "android/app/src/main/res"
WEB = PROJECT / "web"

# Android adaptive icons are 108 dp wide, but launchers show only the middle 72 dp.
CANVAS = 1080
VISIBLE_SHARE = 72 / 108
MASKABLE_SHARE = 0.8

TOWER_BOX = (680, 10, 880, 540)
LAMP_IN_ART = (780, 172)
TOWER_SCALE = 1.7
LAMP = (430, 520)

BEAM_ANGLE = np.radians(-32)
BEAM_SPREAD = 0.30
LAMP_COLOR = np.array([255, 210, 122])
SIGNAL_COLOR = (255, 243, 208, 255)

LAUNCHER_DP = 48
ADAPTIVE_DP = 108
DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def paint_sky() -> Image.Image:
    sky = Image.open(SCENE / "sky.webp").convert("RGB")
    milky_way = sky.crop((200, 250, 1100, 1150))
    return milky_way.resize((CANVAS, CANVAS), Image.Resampling.LANCZOS)


def add_lamp_light(sky: Image.Image) -> Image.Image:
    y, x = np.mgrid[0:CANVAS, 0:CANVAS]
    dx, dy = x - LAMP[0], y - LAMP[1]
    along = dx * np.cos(BEAM_ANGLE) + dy * np.sin(BEAM_ANGLE)
    across = -dx * np.sin(BEAM_ANGLE) + dy * np.cos(BEAM_ANGLE)
    half_width = 40 + np.maximum(along, 0) * BEAM_SPREAD
    beam = np.exp(-2.4 * (across / half_width) ** 2) * np.clip(along / 60, 0, 1)
    halo = np.exp(-np.hypot(dx, dy) / 130)
    light = 0.45 * beam + 0.6 * halo
    lit = np.asarray(sky) + light[..., None] * LAMP_COLOR
    return Image.fromarray(np.clip(lit, 0, 255).astype(np.uint8)).convert("RGBA")


def along_beam(distance: float) -> tuple[float, float]:
    return (
        LAMP[0] + distance * np.cos(BEAM_ANGLE),
        LAMP[1] + distance * np.sin(BEAM_ANGLE),
    )


def paint_signals() -> Image.Image:
    """A dot and a dash that fly along the beam."""
    signals = Image.new("RGBA", (CANVAS, CANVAS), (*SIGNAL_COLOR[:3], 0))
    draw = ImageDraw.Draw(signals)
    radius = 27
    dot, dash_start, dash_end = along_beam(185), along_beam(275), along_beam(375)
    draw.line([dash_start, dash_end], fill=SIGNAL_COLOR, width=2 * radius)
    for cx, cy in (dot, dash_start, dash_end):
        draw.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), fill=SIGNAL_COLOR)
    glow = signals.filter(ImageFilter.GaussianBlur(16))
    return Image.alpha_composite(glow, signals)


def paint_foreground() -> Image.Image:
    tower = Image.open(SCENE / "lighthouse.png").convert("RGBA").crop(TOWER_BOX)
    size = (round(tower.width * TOWER_SCALE), round(tower.height * TOWER_SCALE))
    corner = (
        round(LAMP[0] - (LAMP_IN_ART[0] - TOWER_BOX[0]) * TOWER_SCALE),
        round(LAMP[1] - (LAMP_IN_ART[1] - TOWER_BOX[1]) * TOWER_SCALE),
    )
    foreground = paint_signals()
    tower_layer = Image.new("RGBA", foreground.size)
    tower_layer.paste(tower.resize(size, Image.Resampling.LANCZOS), corner)
    return Image.alpha_composite(foreground, tower_layer)


def save_middle(image: Image.Image, share: float, pixels: int, path: Path) -> None:
    margin = CANVAS * (1 - share) / 2
    box = (margin, margin, CANVAS - margin, CANVAS - margin)
    path.parent.mkdir(exist_ok=True)
    image.resize((pixels, pixels), Image.Resampling.LANCZOS, box=box).save(path)


background = add_lamp_light(paint_sky())
foreground = paint_foreground()
icon = Image.alpha_composite(background, foreground).convert("RGB")

for density, scale in DENSITIES.items():
    folder = ANDROID_RESOURCES / f"mipmap-{density}"
    launcher_pixels, adaptive_pixels = round(LAUNCHER_DP * scale), round(ADAPTIVE_DP * scale)
    save_middle(icon, VISIBLE_SHARE, launcher_pixels, folder / "ic_launcher.png")
    save_middle(background.convert("RGB"), 1, adaptive_pixels, folder / "ic_launcher_background.png")
    save_middle(foreground, 1, adaptive_pixels, folder / "ic_launcher_foreground.png")

for pixels in (192, 512):
    save_middle(icon, VISIBLE_SHARE, pixels, WEB / f"icons/Icon-{pixels}.png")
    save_middle(icon, MASKABLE_SHARE, pixels, WEB / f"icons/Icon-maskable-{pixels}.png")
save_middle(icon, VISIBLE_SHARE, 48, WEB / "favicon.png")
