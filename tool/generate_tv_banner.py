#!/usr/bin/env python3
"""Generate Android TV banner assets from assets/icons/foreground.png."""

import math
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOREGROUND_PATH = os.path.join(ROOT, "assets", "icons", "foreground.png")

FONT_BOLD = "/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf"
FONT_REG = "/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf"

WIDTH, HEIGHT = 1280, 720

PRIMES = [
    ("2", (0x00, 0xB4, 0xD8)),
    ("3", (0x06, 0xD6, 0xA0)),
    ("5", (0xFF, 0xD1, 0x66)),
    ("7", (0xEF, 0x47, 0x6F)),
    ("11", (0x9D, 0x4E, 0xDD)),
    ("13", (0xF7, 0x25, 0x85)),
]


def make_gradient_background(width: int, height: int) -> Image.Image:
    bg = Image.new("RGBA", (width, height))
    pixels = bg.load()
    c0 = (0x22, 0x06, 0x38)  # Deep purple left
    c1 = (0x38, 0x0C, 0x59)  # Icon purple center
    c2 = (0x53, 0x16, 0x82)  # Rich violet right
    for y in range(height):
        ty = y / (height - 1)
        for x in range(width):
            tx = x / (width - 1)
            t = 0.72 * tx + 0.28 * (1.0 - ty)
            if t < 0.5:
                u = t * 2.0
                r = int(c0[0] + (c1[0] - c0[0]) * u)
                g = int(c0[1] + (c1[1] - c0[1]) * u)
                b = int(c0[2] + (c1[2] - c0[2]) * u)
            else:
                u = (t - 0.5) * 2.0
                r = int(c1[0] + (c2[0] - c1[0]) * u)
                g = int(c1[1] + (c2[1] - c1[1]) * u)
                b = int(c1[2] + (c2[2] - c1[2]) * u)
            pixels[x, y] = (r, g, b, 255)
    return bg


def draw_triangle_waves(canvas: Image.Image) -> None:
    overlay = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    wave_specs = [
        (2, 575, 42, (0x00, 0xB4, 0xD8, 42), 4),
        (3, 610, 36, (0x06, 0xD6, 0xA0, 38), 4),
        (5, 645, 30, (0xFF, 0xD1, 0x66, 32), 3),
    ]
    for period_mult, base_y, amp, color, stroke in wave_specs:
        pts = []
        period_px = 120 * period_mult
        for x in range(0, WIDTH + 4, 4):
            phase = (x % period_px) / period_px
            tri = abs(2.0 * phase - 1.0)
            y = base_y - tri * amp
            pts.append((x, y))
        draw.line(pts, fill=color, width=stroke, joint="curve")
    canvas.alpha_composite(overlay)


def draw_medallion(canvas: Image.Image) -> None:
    fg = Image.open(FOREGROUND_PATH).convert("RGBA")
    medallion_size = 500
    fg = fg.resize((medallion_size, medallion_size), Image.Resampling.LANCZOS)

    # Subtle radial glow behind medallion
    glow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    cx, cy = 310, HEIGHT // 2
    r = 250
    gdraw.ellipse(
        (cx - r, cy - r, cx + r, cy + r),
        fill=(0x9D, 0x4E, 0xDD, 85),
    )
    glow = glow.filter(ImageFilter.GaussianBlur(radius=45))
    canvas.alpha_composite(glow)

    x = cx - medallion_size // 2
    y = cy - medallion_size // 2
    canvas.alpha_composite(fg, (x, y))


def draw_typography_and_pills(canvas: Image.Image) -> None:
    draw = ImageDraw.Draw(canvas)
    title_font = ImageFont.truetype(FONT_BOLD, 142)
    subtitle_font = ImageFont.truetype(FONT_BOLD, 66)
    pill_font = ImageFont.truetype(FONT_BOLD, 40)

    text_x = 580
    title_y = 148
    subtitle_y = 308

    # Soft drop shadow for legibility at 320x180
    shadow_offset = 4
    draw.text(
        (text_x + shadow_offset, title_y + shadow_offset),
        "SIEVE",
        font=title_font,
        fill=(0x12, 0x03, 0x20, 180),
    )
    draw.text(
        (text_x, title_y),
        "SIEVE",
        font=title_font,
        fill=(0xFB, 0xF7, 0xFF, 255),
    )

    draw.text(
        (text_x + 3, subtitle_y + 3),
        "of Eratosthenes",
        font=subtitle_font,
        fill=(0x12, 0x03, 0x20, 170),
    )
    draw.text(
        (text_x, subtitle_y),
        "of Eratosthenes",
        font=subtitle_font,
        fill=(0xD4, 0xC2, 0xFC, 255),
    )

    # Row of prime factor badges (composited for dark-glass contrast)
    pill_overlay = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    pdraw = ImageDraw.Draw(pill_overlay)
    pill_y = 445
    pill_h = 72
    pill_w = 88
    pill_gap = 18
    cur_x = text_x

    for label, rgb in PRIMES:
        rect = (cur_x, pill_y, cur_x + pill_w, pill_y + pill_h)
        fill_rgba = (rgb[0], rgb[1], rgb[2], 64)
        border_rgba = (rgb[0], rgb[1], rgb[2], 245)
        pdraw.rounded_rectangle(
            rect, radius=20, fill=fill_rgba, outline=border_rgba, width=4
        )
        bbox = pdraw.textbbox((0, 0), label, font=pill_font)
        tw = bbox[2] - bbox[0]
        th = bbox[3] - bbox[1]
        tx = cur_x + (pill_w - tw) / 2 - bbox[0]
        ty = pill_y + (pill_h - th) / 2 - bbox[1]
        pdraw.text((tx, ty), label, font=pill_font, fill=(0xFF, 0xFF, 0xFF, 255))
        cur_x += pill_w + pill_gap

    canvas.alpha_composite(pill_overlay)


def main() -> None:
    canvas = make_gradient_background(WIDTH, HEIGHT)
    draw_triangle_waves(canvas)
    draw_medallion(canvas)
    draw_typography_and_pills(canvas)

    master_rgb = canvas.convert("RGB")

    outputs = [
        (os.path.join(ROOT, "play_store_images", "tv_banner.png"), (1280, 720)),
        (
            os.path.join(
                ROOT,
                "android",
                "app",
                "src",
                "main",
                "res",
                "drawable-xhdpi",
                "tv_banner.png",
            ),
            (320, 180),
        ),
        (
            os.path.join(
                ROOT,
                "android",
                "app",
                "src",
                "main",
                "res",
                "drawable-xxhdpi",
                "tv_banner.png",
            ),
            (480, 270),
        ),
        (
            os.path.join(
                ROOT,
                "android",
                "app",
                "src",
                "main",
                "res",
                "drawable-xxxhdpi",
                "tv_banner.png",
            ),
            (640, 360),
        ),
    ]

    for path, size in outputs:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        img = (
            master_rgb
            if size == (WIDTH, HEIGHT)
            else master_rgb.resize(size, Image.Resampling.LANCZOS)
        )
        img.save(path, format="PNG", optimize=True)
        print(f"Wrote {path} ({size[0]}x{size[1]})")


if __name__ == "__main__":
    main()
