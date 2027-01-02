#!/usr/bin/env python3
"""Reduce duplicate / in-between frames of Sparrow (PNG + XML) atlases.

Frame names and frame counts are kept, so character JSON fps, frame indices and
hardcoded UI animations keep working. A removed drawing is replaced by pointing
its XML entry at the previous drawing, then the PNG is repacked without it.

  python tools/reduce_frames.py BOYFRIEND.xml                 # idle/dance, 24 -> 12 fps look
  python tools/reduce_frames.py BOYFRIEND.xml --anims sing    # other animations
  python tools/reduce_frames.py menu.xml --all --step 1       # only merge identical drawings

Originals are never changed: results go to --out (default: reduced/).
Needs Pillow: pip install pillow
"""
import argparse
import hashlib
import io
import math
import os
import re
import struct
import sys
import zlib
import xml.etree.ElementTree as ET

from PIL import Image

PADDING = 2


def animation_of(name):
    return re.sub(r"\d+$", "", name)


def rect_of(sub):
    return tuple(int(float(sub.get(k))) for k in ("x", "y", "width", "height"))


def hold_frames(subs, filters, step):
    """Make each animation keep only every `step`-th drawing. Returns how many entries changed."""
    groups = {}
    for sub in subs:
        groups.setdefault(animation_of(sub.get("name")), []).append(sub)

    changed = 0
    matched = []
    for anim, frames in groups.items():
        if filters and not any(f in anim.lower() for f in filters):
            continue
        matched.append(anim.strip())
        frames.sort(key=lambda s: s.get("name"))
        for i, sub in enumerate(frames):
            source = frames[i - i % step]
            if source is sub or source.attrib == {**sub.attrib, "name": source.get("name")}:
                continue
            name = sub.get("name")
            sub.attrib.clear()
            sub.attrib.update(source.attrib)
            sub.set("name", name)
            changed += 1
    return changed, matched


def save_png(atlas, path):
    """Pillow filters every row, which often bloats flat sprite art, so also try unfiltered rows."""
    buffer = io.BytesIO()
    atlas.save(buffer, "PNG", optimize=True)
    raw = atlas.tobytes()
    row = atlas.width * 4
    lines = b"".join(b"\0" + raw[i:i + row] for i in range(0, len(raw), row))

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    header = struct.pack(">IIBBBBB", atlas.width, atlas.height, 8, 6, 0, 0, 0)
    unfiltered = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(lines, 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as file:
        file.write(min(unfiltered, buffer.getvalue(), key=len))


def repack(image, subs):
    """Pack only the drawings still referenced; identical pixels are stored once."""
    drawings = {}  # key -> cropped image
    keys = []
    for sub in subs:
        x, y, w, h = rect_of(sub)
        crop = image.crop((x, y, x + w, y + h))
        key = (w, h, hashlib.sha1(crop.tobytes()).hexdigest())
        drawings.setdefault(key, crop)
        keys.append(key)

    order = sorted(drawings, key=lambda k: (-k[1], -k[0], k[2]))
    area = sum((w + PADDING) * (h + PADDING) for w, h, _ in order)
    widest = max(w for w, _, _ in order) + PADDING

    # shelf packing: try a few widths and keep the smallest atlas
    best = None
    # never make either side longer than the original's longest side
    limit = max(image.size)
    widths = [int(math.sqrt(area) * f) for f in (1.0, 1.15, 1.3, 1.5, 1.75, 2.0)] + [limit]
    for width in widths:
        width = max(widest, min(width, limit))
        x = y = shelf = used = 0
        places = {}
        for key in order:
            w, h = key[0] + PADDING, key[1] + PADDING
            if x + w > width:
                x, y, shelf = 0, y + shelf, 0
            places[key] = (x, y)
            x += w
            used = max(used, x)
            shelf = max(shelf, h)
        size = (used, y + shelf)
        if max(size) > limit:
            continue
        if best is None or size[0] * size[1] < best[0][0] * best[0][1]:
            best = (size, places)

    if best is None:
        return None, None
    size, places = best
    atlas = Image.new("RGBA", size, (0, 0, 0, 0))
    for key, position in places.items():
        atlas.paste(drawings[key], position)
    return atlas, [places[k] for k in keys]


def process(xml_path, out_dir, filters, step):
    tree = ET.parse(xml_path)
    root = tree.getroot()
    subs = root.findall("SubTexture")
    if not subs:
        raise ValueError("not a Sparrow atlas (no SubTexture entries)")

    folder = os.path.dirname(os.path.abspath(xml_path))
    png_name = os.path.basename(root.get("imagePath") or "")
    png_path = os.path.join(folder, png_name)
    if not png_name or not os.path.isfile(png_path):
        png_name = os.path.splitext(os.path.basename(xml_path))[0] + ".png"
        png_path = os.path.join(folder, png_name)
    image = Image.open(png_path).convert("RGBA")

    changed, matched = hold_frames(subs, filters, step)
    atlas, positions = repack(image, subs)

    before = image.width * image.height
    if atlas is not None:
        after = atlas.width * atlas.height
    if atlas is None or after >= before:
        print(f"{xml_path}: nothing to gain, skipped")
        return

    for sub, (x, y) in zip(subs, positions):
        sub.set("x", str(x))
        sub.set("y", str(y))

    os.makedirs(out_dir, exist_ok=True)
    out_png = os.path.join(out_dir, png_name)
    out_xml = os.path.join(out_dir, os.path.basename(xml_path))
    for source, target in ((png_path, out_png), (xml_path, out_xml)):
        if os.path.exists(target) and os.path.samefile(source, target):
            raise ValueError("--out must not be the folder of the original files")
    save_png(atlas, out_png)
    tree.write(out_xml, encoding="utf-8", xml_declaration=True)

    saved = (before - after) * 4 / 1048576
    print(f"{xml_path}: {changed} frames now reuse an earlier drawing")
    print(f"  animations: {', '.join(matched) or 'none matched (identical drawings merged only)'}")
    print(f"  atlas: {image.width}x{image.height} -> {atlas.width}x{atlas.height}, about {saved:.1f} MB less VRAM")
    old_kb, new_kb = os.path.getsize(png_path) // 1024, os.path.getsize(out_png) // 1024
    print(f"  PNG file: {old_kb} KB -> {new_kb} KB")
    if new_kb > old_kb:
        print("  note: uses less memory but downloads bigger; compress it with oxipng or pngquant")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("xml", nargs="+", help="Sparrow XML files (the PNG must be next to each)")
    parser.add_argument("--anims", default="idle,danc", help="comma separated parts of animation names")
    parser.add_argument("--all", action="store_true", help="apply to every animation")
    parser.add_argument("--step", type=int, default=2, help="keep 1 of every N drawings (2 = 24 -> 12 fps)")
    parser.add_argument("--out", default="reduced", help="output folder")
    args = parser.parse_args()
    if args.step < 1:
        parser.error("--step must be 1 or more")

    filters = [] if args.all else [a.strip().lower() for a in args.anims.split(",") if a.strip()]
    failed = False
    for path in args.xml:
        try:
            process(path, args.out, filters, args.step)
        except (OSError, ValueError, TypeError, ET.ParseError) as error:
            print(f"{path}: {error}", file=sys.stderr)
            failed = True
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
