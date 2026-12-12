#!/usr/bin/env python3
# Ersetzt die App-Icons durch ein schwarzes Quadrat mit weißem „Xalo“ oben rechts.
import os, subprocess, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SET = os.path.join(ROOT, "ios-app/Assets.xcassets/AppIcon.appiconset")
FONT = "/System/Library/Fonts/Supplemental/Arial Black.ttf"

def make(size):
    img = Image.new("RGB", (size, size), (0, 0, 0))
    draw = ImageDraw.Draw(img)
    font_size = int(size * 0.26)
    try:
        font = ImageFont.truetype(FONT, font_size)
    except OSError:
        font = ImageFont.load_default()
    text = "Xalo"
    box = draw.textbbox((0, 0), text, font=font)
    w, h = box[2] - box[0], box[3] - box[1]
    margin = int(size * 0.08)
    x = size - w - margin - box[0]
    y = margin - box[1]
    draw.text((x, y), text, font=font, fill=(255, 255, 255))
    return img

def main():
    import json
    contents = json.load(open(os.path.join(SET, "Contents.json")))
    done = set()
    for entry in contents["images"]:
        name = entry["filename"]
        if name in done:
            continue
        done.add(name)
        px = entry["size"].split("x")[0]
        scale = entry.get("scale", "1x").rstrip("x")
        pixels = round(float(px) * float(scale))
        make(pixels).save(os.path.join(SET, name), "PNG")
    print(f"{len(done)} Icons geschrieben")

if __name__ == "__main__":
    sys.exit(main())
