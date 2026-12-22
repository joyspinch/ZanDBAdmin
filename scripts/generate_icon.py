#!/usr/bin/env python3
"""Generate warm-toned commercial macOS/Windows icons for ZanDBAdmin."""

from __future__ import annotations

import math
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"

SUPERSAMPLE = 2048
FINAL_SIZE = 1024


def squircle_mask(size: int, margin: float, radius_ratio: float = 0.225, n: float = 4.6) -> Image.Image:
    """Create a smooth macOS-style superellipse mask using supersampled polygon/contour."""
    mask = Image.new("L", (size, size), 0)
    cx = size / 2.0
    cy = size / 2.0
    half = (size / 2.0) - margin
    pts = []
    steps = 720
    # Superellipse |x/a|^n + |y/b|^n = 1 closely approximates Apple's continuous corner squircle
    for i in range(steps):
        t = (2.0 * math.pi * i) / steps
        ct = math.cos(t)
        st = math.sin(t)
        x = cx + math.copysign(abs(ct) ** (2.0 / n), ct) * half
        y = cy + math.copysign(abs(st) ** (2.0 / n), st) * half
        pts.append((x, y))
    draw = ImageDraw.Draw(mask)
    draw.polygon(pts, fill=255)
    return mask


def lerp_color(c1: tuple[int, int, int], c2: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(round(c1[0] + (c2[0] - c1[0]) * t)),
        int(round(c1[1] + (c2[1] - c1[1]) * t)),
        int(round(c1[2] + (c2[2] - c1[2]) * t)),
    )


def make_warm_gradient(size: int) -> Image.Image:
    """Render a smooth sunlit amber -> tangerine -> burnt terracotta diagonal gradient."""
    # Render at 512x512 then bicubic upscale for speed and silky smoothness
    gs = 512
    img = Image.new("RGB", (gs, gs))
    px = img.load()

    c_tl = (249, 174, 62)   # sunlit honey gold
    c_mid = (229, 108, 43)  # warm tangerine
    c_br = (168, 48, 25)    # roasted terracotta

    for y in range(gs):
        ny = y / (gs - 1)
        for x in range(gs):
            nx = x / (gs - 1)
            t = 0.56 * ny + 0.44 * nx
            if t < 0.52:
                u = t / 0.52
                r, g, b = lerp_color(c_tl, c_mid, u)
            else:
                u = (t - 0.52) / 0.48
                r, g, b = lerp_color(c_mid, c_br, u)

            # Soft sunlit radial glow near upper-left
            dx = nx - 0.24
            dy = ny - 0.16
            d2 = dx * dx + dy * dy
            glow = math.exp(-d2 / 0.20) * 0.26
            r = min(255, int(r + (255 - r) * glow))
            g = min(255, int(g + (236 - g) * glow))
            b = min(255, int(b + (175 - b) * glow))

            # Subtle deep bottom-right warmth
            dx2 = nx - 0.85
            dy2 = ny - 0.88
            d2b = dx2 * dx2 + dy2 * dy2
            shade = math.exp(-d2b / 0.22) * 0.18
            r = max(0, int(r * (1.0 - shade)))
            g = max(0, int(g * (1.0 - shade * 1.15)))
            b = max(0, int(b * (1.0 - shade * 1.10)))

            px[x, y] = (r, g, b)

    return img.resize((size, size), Image.Resampling.BICUBIC).convert("RGBA")


def horizontal_cylinder_fill(
    w: int,
    h: int,
    c_left: tuple[int, int, int],
    c_peak: tuple[int, int, int],
    c_mid: tuple[int, int, int],
    c_right: tuple[int, int, int],
) -> Image.Image:
    """Create a horizontally shaded metallic/ivory cylinder body gradient."""
    strip = Image.new("RGB", (w, 1))
    px = strip.load()
    for x in range(w):
        t = x / max(1, w - 1)
        if t < 0.24:
            col = lerp_color(c_left, c_peak, t / 0.24)
        elif t < 0.58:
            col = lerp_color(c_peak, c_mid, (t - 0.24) / 0.34)
        else:
            col = lerp_color(c_mid, c_right, (t - 0.58) / 0.42)
        px[x, 0] = col
    return strip.resize((w, h), Image.Resampling.BILINEAR).convert("RGBA")


def draw_cylinder_tier(
    canvas: Image.Image,
    cx: float,
    top_y: float,
    width: float,
    body_h: float,
    ry: float,
    is_top: bool = False,
    led_color: tuple[int, int, int, int] | None = None,
) -> None:
    """Draw a crisp 3D warm-ivory database cylinder disc with soft shadow & rim light."""
    size = canvas.size[0]
    rx = width / 2.0
    left = cx - rx
    right = cx + rx
    bot_y = top_y + body_h

    # Soft cast shadow beneath each tier
    shadow_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow_layer)
    sh_off = size * 0.022
    sd.ellipse(
        [left + width * 0.02, bot_y - ry + sh_off, right - width * 0.02, bot_y + ry + sh_off * 1.45],
        fill=(88, 22, 8, 120),
    )
    shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(radius=size * 0.022))
    canvas.alpha_composite(shadow_layer)

    # Body mask (rectangle + bottom ellipse)
    body_mask = Image.new("L", (size, size), 0)
    bmd = ImageDraw.Draw(body_mask)
    bmd.rectangle([left, top_y, right, bot_y], fill=255)
    bmd.ellipse([left, bot_y - ry, right, bot_y + ry], fill=255)

    # Horizontal warm pearl/ivory shading for body
    grad = horizontal_cylinder_fill(
        int(math.ceil(width)) + 4,
        int(math.ceil(body_h + ry * 2)) + 4,
        c_left=(226, 198, 168),
        c_peak=(255, 250, 240),
        c_mid=(245, 226, 200),
        c_right=(196, 157, 122),
    )
    body_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    body_layer.paste(grad, (int(left) - 2, int(top_y) - 2))
    body_layer.putalpha(body_mask)
    canvas.alpha_composite(body_layer)

    # Subtle bottom-edge warm darkening on body curve
    rim_shade = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    rsd = ImageDraw.Draw(rim_shade)
    rsd.arc(
        [left + 2, bot_y - ry + 2, right - 2, bot_y + ry - 2],
        start=6,
        end=174,
        fill=(140, 88, 52, 95),
        width=max(2, int(size * 0.004)),
    )
    canvas.alpha_composite(rim_shade)

    # Top elliptical cap
    cap_mask = Image.new("L", (size, size), 0)
    cmd = ImageDraw.Draw(cap_mask)
    cmd.ellipse([left, top_y - ry, right, top_y + ry], fill=255)

    # Vertical slight gradient for top face
    cap_w = int(math.ceil(width)) + 4
    cap_h = int(math.ceil(ry * 2)) + 4
    cap_grad = Image.new("RGB", (1, cap_h))
    cgp = cap_grad.load()
    for y in range(cap_h):
        t = y / max(1, cap_h - 1)
        if is_top:
            cgp[0, y] = lerp_color((255, 252, 245), (240, 219, 192), t)
        else:
            cgp[0, y] = lerp_color((248, 232, 210), (218, 186, 154), t)
    cap_grad_img = cap_grad.resize((cap_w, cap_h), Image.Resampling.BILINEAR).convert("RGBA")

    cap_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    cap_layer.paste(cap_grad_img, (int(left) - 2, int(top_y - ry) - 2))
    cap_layer.putalpha(cap_mask)
    canvas.alpha_composite(cap_layer)

    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)

    if is_top:
        # Subtle warm-gold inner accent ring on the top platter
        inset_x = width * 0.095
        inset_y = ry * 0.28
        od.ellipse(
            [left + inset_x, top_y - ry + inset_y, right - inset_x, top_y + ry - inset_y],
            fill=(248, 224, 188, 210),
            outline=(232, 162, 68, 180),
            width=max(2, int(size * 0.006)),
        )
        # Crisp glossy highlight along top inner rim
        od.arc(
            [left + size * 0.004, top_y - ry + size * 0.004, right - size * 0.004, top_y + ry - size * 0.004],
            start=190,
            end=350,
            fill=(255, 255, 255, 220),
            width=max(2, int(size * 0.0065)),
        )
    else:
        # Subtle recessed groove shadow where upper cylinder sits
        od.ellipse(
            [left + width * 0.03, top_y - ry * 0.90, right - width * 0.03, top_y + ry * 0.65],
            fill=(132, 64, 30, 68),
        )

    # Crisp subtle top rim bevel
    od.arc(
        [left + 2, top_y - ry + 2, right - 2, top_y + ry - 2],
        start=5,
        end=175,
        fill=(255, 252, 246, 210),
        width=max(2, int(size * 0.0045)),
    )

    # Precision status indicator dot on front-left curve of each tier
    if led_color is not None:
        dot_r = size * 0.015
        dot_cx = cx - rx * 0.56
        dot_cy = top_y + ry * 0.72 + body_h * 0.42
        # Tiny recessed ring
        od.ellipse(
            [dot_cx - dot_r * 1.32, dot_cy - dot_r * 1.32, dot_cx + dot_r * 1.32, dot_cy + dot_r * 1.32],
            fill=(146, 78, 42, 70),
        )
        od.ellipse(
            [dot_cx - dot_r, dot_cy - dot_r, dot_cx + dot_r, dot_cy + dot_r],
            fill=led_color,
        )
        # Tiny specular glint inside dot
        od.ellipse(
            [dot_cx - dot_r * 0.45, dot_cy - dot_r * 0.45, dot_cx + dot_r * 0.05, dot_cy + dot_r * 0.05],
            fill=(255, 252, 235, 200),
        )

    canvas.alpha_composite(overlay)


def build_master_icon() -> Image.Image:
    s = SUPERSAMPLE
    canvas = Image.new("RGBA", (s, s), (0, 0, 0, 0))

    # macOS grid margin: ~100px per side at 1024 -> ~200px at 2048
    margin = s * 0.088
    mask = squircle_mask(s, margin=margin, n=4.5)

    # Soft outer drop shadow (classic macOS icon elevation)
    shadow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    sh_mask = squircle_mask(s, margin=margin, n=4.5)
    shadow_solid = Image.new("RGBA", (s, s), (92, 32, 10, 95))
    shadow.paste(shadow_solid, (0, int(s * 0.024)), sh_mask)
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=s * 0.028))
    canvas.alpha_composite(shadow)

    # Main warm gradient squircle body
    bg = make_warm_gradient(s)

    # Inner soft highlight ring + subtle rim border inside the squircle
    rim = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rim)
    stroke_w = int(s * 0.012)
    outer_m = margin + stroke_w * 0.5
    # Top-left warm specular sheen
    pts_top = []
    half = (s / 2.0) - outer_m
    cx = cy = s / 2.0
    for i in range(360):
        t = (2.0 * math.pi * i) / 360.0
        ct, st = math.cos(t), math.sin(t)
        x = cx + math.copysign(abs(ct) ** (2.0 / 4.5), ct) * half
        y = cy + math.copysign(abs(st) ** (2.0 / 4.5), st) * half
        pts_top.append((x, y))
    rd.line(pts_top + [pts_top[0]], fill=(255, 240, 204, 62), width=max(4, int(s * 0.008)))
    rim = rim.filter(ImageFilter.GaussianBlur(radius=s * 0.003))
    bg.alpha_composite(rim)

    # Subtle ambient glow circle directly behind the database stack
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gr = s * 0.30
    gd.ellipse([cx - gr, cy - gr * 1.05, cx + gr, cy + gr * 0.95], fill=(255, 224, 148, 65))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=s * 0.085))
    bg.alpha_composite(glow)

    # Apply squircle mask to background
    bg_masked = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    bg_masked.paste(bg, (0, 0), mask)
    canvas.alpha_composite(bg_masked)

    # Draw 3-tier warm ivory database stack (bottom to top)
    db_w = s * 0.49
    ry = s * 0.088
    body_h = s * 0.118
    step = s * 0.162
    base_top_y = cy - step - body_h * 0.42 + s * 0.008

    # Soft global dark shadow behind stack
    stack_sh = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ssd = ImageDraw.Draw(stack_sh)
    ssd.ellipse(
        [cx - db_w * 0.50, base_top_y + step * 2 + body_h - ry * 0.2,
         cx + db_w * 0.50, base_top_y + step * 2 + body_h + ry * 1.65],
        fill=(78, 18, 6, 115),
    )
    stack_sh = stack_sh.filter(ImageFilter.GaussianBlur(radius=s * 0.036))
    canvas.alpha_composite(stack_sh)

    # Bottom tier
    draw_cylinder_tier(
        canvas, cx, base_top_y + step * 2, db_w, body_h, ry,
        is_top=False, led_color=(217, 102, 42, 235),
    )
    # Middle tier
    draw_cylinder_tier(
        canvas, cx, base_top_y + step, db_w, body_h, ry,
        is_top=False, led_color=(236, 134, 48, 240),
    )
    # Top tier
    draw_cylinder_tier(
        canvas, cx, base_top_y, db_w, body_h, ry,
        is_top=True, led_color=(247, 168, 56, 245),
    )

    return canvas.resize((FINAL_SIZE, FINAL_SIZE), Image.Resampling.LANCZOS)


def generate_icns(master: Image.Image, out_path: Path) -> None:
    """Build macOS .icns directly via Pillow (avoids iconutil sandbox quirks)."""
    master.save(out_path, format="ICNS")

def generate_ico(master: Image.Image, out_path: Path) -> None:
    """Build multi-resolution Windows .ico (16/24/32/48/64/128/256 px)."""
    # Slight trim for Windows ICO so the squircle fills Windows taskbar cleanly
    sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
    master.save(out_path, format="ICO", sizes=sizes)


def make_preview_sheet(master: Image.Image, out_path: Path) -> None:
    """Create a light + dark background preview strip for visual inspection."""
    w, h = 920, 320
    sheet = Image.new("RGBA", (w, h), (245, 243, 240, 255))
    draw = ImageDraw.Draw(sheet)
    # Right half dark dock preview
    draw.rectangle([w // 2, 0, w, h], fill=(32, 28, 26, 255))

    # Left: large + small icons on light background
    sheet.alpha_composite(master.resize((220, 220), Image.Resampling.LANCZOS), (36, 50))
    y = 70
    x = 288
    for sz in (128, 64, 32, 16):
        sheet.alpha_composite(master.resize((sz, sz), Image.Resampling.LANCZOS), (x, y))
        x += sz + 14 if sz < 128 else 0
        if sz == 128:
            y = 216
            x = 288

    # Right: large + small icons on dark background
    sheet.alpha_composite(master.resize((220, 220), Image.Resampling.LANCZOS), (w // 2 + 36, 50))
    y = 70
    x = w // 2 + 288
    for sz in (128, 64, 32, 16):
        sheet.alpha_composite(master.resize((sz, sz), Image.Resampling.LANCZOS), (x, y))
        x += sz + 14 if sz < 128 else 0
        if sz == 128:
            y = 216
            x = w // 2 + 288

    sheet.convert("RGB").save(out_path, "PNG")


def main() -> None:
    ASSETS.mkdir(parents=True, exist_ok=True)
    master = build_master_icon()
    png_path = ASSETS / "icon.png"
    icns_path = ASSETS / "ZanDBAdmin.icns"
    ico_path = ASSETS / "ZanDBAdmin.ico"
    master.save(png_path, "PNG")
    generate_icns(master, icns_path)
    generate_ico(master, ico_path)

    preview_path = Path("/tmp/zandbadmin_icon_preview.png")
    make_preview_sheet(master, preview_path)
    print(f"Generated:\n  {png_path} ({png_path.stat().st_size} bytes)\n  {icns_path} ({icns_path.stat().st_size} bytes)\n  {ico_path} ({ico_path.stat().st_size} bytes)\n  {preview_path}")


if __name__ == "__main__":
    main()
