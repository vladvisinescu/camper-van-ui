#!/usr/bin/env python3
"""Export simplified menu PNGs; --detailed rebuilds the first version (Pillow, dev only)."""
import argparse
from collections import deque
import hashlib
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
DOCS = ROOT / "docs/menu-icons-20261029"
SOURCE = DOCS / "camper-menu-icons-concept-v1.png"
SOURCE_SHA256 = "988d2ec1c20d93f0c0cc1e585e469a754e9863526fc712aa8b9a2777c9c94cd3"
OUTPUT = ROOT / "common/media/textures/CamperVanUI/Menu"
ICONS = {
    "camper": (20, 175, 610, 590),
    "enter": (630, 120, 1050, 610),
    "equipment": (1090, 195, 1575, 590),
    "microwave": (1600, 220, 2155, 595),
}
LABELS = ["Camper Van UI", "Enter camper", "Camper equipment", "Microwave"]


def extract(source, box):
    master = source.crop(box).convert("RGBA")
    pixels = master.load()
    w, h = master.size
    # Only remove the connected blue-charcoal presentation backdrop. Black
    # contours and enclosed cabin/windows remain original opaque source pixels.
    def background(x, y):
        r, g, b, _ = pixels[x, y]
        return 19 <= r <= 35 and 28 <= g <= 46 and 42 <= b <= 60 and b-g >= 7 and g-r >= 6
    queue = deque((x, y) for x in range(w) for y in (0, h-1))
    queue.extend((x, y) for y in range(h) for x in (0, w-1))
    visited = set()
    while queue:
        x, y = queue.popleft()
        if (x, y) in visited:
            continue
        visited.add((x, y))
        if not background(x, y):
            continue
        pixels[x, y] = (*pixels[x, y][:3], 0)
        for nx, ny in ((x-1, y), (x+1, y), (x, y-1), (x, y+1)):
            if 0 <= nx < w and 0 <= ny < h:
                queue.append((nx, ny))
    bounds = master.getbbox()
    assert bounds and bounds[0] > 0 and bounds[1] > 0 and bounds[2] < w and bounds[3] < h, (box, bounds)
    return master, bounds


def resize(master, bounds, size=64):
    art = master.crop(bounds)
    scale = (size-4) / max(art.size)
    dimensions = tuple(max(1, round(v*scale)) for v in art.size)
    # Premultiplied alpha keeps background RGB out of the filtered edges.
    art = art.convert("RGBa").resize(dimensions, Image.Resampling.LANCZOS).convert("RGBA")
    result = Image.new("RGBA", (size, size))
    result.paste(art, ((size-dimensions[0])//2, (size-dimensions[1])//2))
    assert result.getchannel("A").getextrema() == (0, 255)
    return result


def export_detailed():
    assert hashlib.sha256(SOURCE.read_bytes()).hexdigest() == SOURCE_SHA256, "Original concept changed"
    source = Image.open(SOURCE).convert("RGB")
    OUTPUT.mkdir(parents=True, exist_ok=True)
    (DOCS / "masters").mkdir(exist_ok=True)
    manifest = {"source": str(SOURCE.relative_to(ROOT)),
                "source_sha256": hashlib.sha256(SOURCE.read_bytes()).hexdigest(),
                "method": "connected exterior alpha removal; proportional premultiplied-alpha Lanczos; 64px; 2px padding",
                "icons": []}
    preview = Image.new("RGB", (1120, 410), "#1b2426")
    draw = ImageDraw.Draw(preview)
    font = ImageFont.load_default(size=17)
    draw.text((20, 16), "Actual exported textures / offline preview", fill="#ede5ce", font=font)
    draw.text((20, 360), "64px textures, 32px reduction, 3x pixel magnification. Same original artwork at every size.", fill="#c7c9b6", font=font)
    for i, ((name, box), label) in enumerate(zip(ICONS.items(), LABELS)):
        master, bounds = extract(source, box)
        master_path = DOCS / "masters" / (name + ".png")
        master.save(master_path)
        texture = resize(master, bounds)
        path = OUTPUT / (name + ".png")
        texture.save(path)
        # The exporter changes alpha only before resizing; no redrawing.
        assert master.convert("RGB").tobytes() == source.crop(box).tobytes()
        manifest["icons"].append({"path": str(path.relative_to(ROOT)),
            "master": str(master_path.relative_to(ROOT)), "source_box": box,
            "art_bounds": bounds, "size": list(texture.size),
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest()})
        cx = 140 + i*280
        preview.paste(texture, (cx-32, 56), texture)
        thumb = texture.convert("RGBa").resize((32, 32), Image.Resampling.LANCZOS).convert("RGBA")
        preview.paste(thumb, (cx-16, 134), thumb)
        enlarged = texture.resize((192, 192), Image.Resampling.NEAREST)
        preview.paste(enlarged, (cx-96, 165), enlarged)
        draw.text((cx, 385), label, fill="#ede5ce", font=font, anchor="mm")
        print(name, bounds, texture.getbbox())
    preview.save(DOCS / "runtime-textures-preview.png")
    (DOCS / "textures.json").write_text(json.dumps(manifest, indent=2) + "\n")


def export_simplified():
    hashes = json.loads((DOCS / "simplified-source-hashes.json").read_text())
    manifest = {"variant": "simplified-v2", "prompt_set": "docs/menu-icons-20261029/simplified-prompts.json",
                "method": "normalize alpha below 8 to 0 and above 247 to 255; proportional nearest-neighbor to 32px grid with 1px padding; 2x nearest-neighbor to 64px",
                "icons": []}
    OUTPUT.mkdir(parents=True, exist_ok=True)
    preview = Image.new("RGB", (1120, 560), "#1b2426")
    draw = ImageDraw.Draw(preview)
    font = ImageFont.load_default(size=17)
    small = ImageFont.load_default(size=15)
    draw.text((20, 15), "Simplified menu textures / before and after", fill="#ede5ce", font=font)
    for text, y in [("Before / 64px", 103), ("Simplified / 64px", 199),
                    ("Simplified / 32px", 280), ("32px / enlarged", 398)]:
        draw.text((15, y), text, fill="#c7c9b6", font=small)
    for i, ((name, _), label) in enumerate(zip(ICONS.items(), LABELS)):
        source_path = DOCS / "simplified-masters" / (name + ".png")
        assert hashlib.sha256(source_path.read_bytes()).hexdigest() == hashes[name], "Simplified master changed"
        master = Image.open(source_path).convert("RGBA")
        assert master.getchannel("A").getextrema() == (0, 255)
        # Normalize tiny alpha noise at both extremes, retaining the real
        # antialiased edge and the original RGB. Generated fills can be 254.
        alpha = master.getchannel("A").point(lambda a: 0 if a < 8 else (255 if a > 247 else a))
        master.putalpha(alpha)
        bounds = alpha.getbbox()
        assert bounds
        art = master.crop(bounds)
        scale = 30 / max(art.size)
        dimensions = tuple(max(1, round(v*scale)) for v in art.size)
        art = art.resize(dimensions, Image.Resampling.NEAREST)
        small_texture = Image.new("RGBA", (32, 32))
        small_texture.paste(art, ((32-dimensions[0])//2, (32-dimensions[1])//2))
        # A 32px logical grid gives the simplified symbols crisp two-pixel
        # blocks in the 64px menu texture, without filtered miniature detail.
        texture = small_texture.resize((64, 64), Image.Resampling.NEAREST)
        path = OUTPUT / (name + ".png")
        texture.save(path)
        manifest["icons"].append({"path": str(path.relative_to(ROOT)),
            "master": str(source_path.relative_to(ROOT)), "master_sha256": hashes[name],
            "art_bounds": bounds, "size": list(texture.size),
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest()})
        cx = 260 + i*240
        draw.text((cx, 53), label, fill="#ede5ce", font=font, anchor="mm")
        before = Image.open(DOCS / "runtime-v1" / (name + ".png")).convert("RGBA")
        preview.paste(before, (cx-32, 80), before)
        preview.paste(texture, (cx-32, 176), texture)
        thumb = small_texture
        preview.paste(thumb, (cx-16, 272), thumb)
        enlarged = thumb.resize((192, 192), Image.Resampling.NEAREST)
        preview.paste(enlarged, (cx-96, 326), enlarged)
        print(name, bounds, texture.getbbox())
    draw.text((20, 535), "Offline texture preview. Original detailed artwork remains saved separately.", fill="#c7c9b6", font=small)
    preview.save(DOCS / "runtime-textures-preview-v2.png")
    (DOCS / "textures.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--detailed", action="store_true", help="Explicitly restore the initial detailed runtime textures")
    args = parser.parse_args()
    export_detailed() if args.detailed else export_simplified()
