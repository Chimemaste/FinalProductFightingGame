#!/usr/bin/env python3
"""
Scan all fighter spritesheets, compute tight bounding boxes
of non-transparent pixels per frame, output JSON keyed by
texture name (without .png extension).
Applies user-specified SHIFTS to each texture.
"""
import json, os
from PIL import Image

ASSETS = "/Users/dfxu/claude_deepseek/projects/fighting_game/assets/sprites/characters"
OUT = "/Users/dfxu/claude_deepseek/projects/fighting_game/fighters/rects.json"

SHEETS = [
    ("AchillesIdle.png", 1, 1),
    ("AchillesRPunchSpritesheet.png", 4, 2),
    ("ErlangShenIdle.png", 1, 1),
    ("ErlangShenRPunchSpritesheet.png", 4, 2),
]

# Per-texture shifts applied to all frames in that texture
SHIFTS = {
    "AchillesIdle": {"x": 298.0, "y": 0.0},
    "AchillesRPunchSpritesheet": {"x": 3000.0, "y": 0.0},
    "ErlangShenIdle": {"x": -1200.0, "y": 0.0},
    "ErlangShenRPunchSpritesheet": {"x": -1800.0, "y": 0.0},
}

def compute_bbox(img):
    arr = img.load()
    w, h = img.size
    min_x, min_y = w, h
    max_x, max_y = -1, -1
    for y in range(h):
        for x in range(w):
            r, g, b, a = arr[x, y]
            if a > 0:
                if x < min_x: min_x = x
                if x > max_x: max_x = x
                if y < min_y: min_y = y
                if y > max_y: max_y = y
    return min_x, min_y, max_x, max_y

data = {}

for filename, hf, vf in SHEETS:
    path = os.path.join(ASSETS, filename)
    key = filename.replace(".png", "")
    shift = SHIFTS.get(key, {"x": 0.0, "y": 0.0})
    img = Image.open(path).convert("RGBA")
    sw, sh = img.size
    fw, fh = sw // hf, sh // vf
    print(f"{filename} -> '{key}'  shift x={shift['x']} y={shift['y']}")

    data[key] = {}
    for row in range(vf):
        for col in range(hf):
            idx = row * hf + col
            frame = img.crop((col * fw, row * fh, (col + 1) * fw, (row + 1) * fh))
            bbox = compute_bbox(frame)
            if bbox[0] < bbox[2] and bbox[1] < bbox[3]:
                sx = bbox[0] - fw / 2.0 + shift["x"]
                sy = bbox[1] - fh / 2.0 + shift["y"]
                sw2 = bbox[2] - bbox[0]
                sh2 = bbox[3] - bbox[1]
            else:
                sx, sy, sw2, sh2 = -fw / 2.0 + shift["x"], -fh / 2.0 + shift["y"], fw, fh
            data[key][str(idx)] = {"x": round(sx, 1), "y": round(sy, 1), "w": round(sw2, 1), "h": round(sh2, 1)}
            print(f"  frame {idx}: ({data[key][str(idx)]['x']}, {data[key][str(idx)]['y']}) {data[key][str(idx)]['w']}x{data[key][str(idx)]['h']}")

with open(OUT, "w") as f:
    json.dump(data, f, indent=2)
print(f"\nWrote {OUT}")
