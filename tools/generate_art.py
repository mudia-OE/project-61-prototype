"""Generate the original, tiny pixel-art test set for Visual Prototype 0.2.

Requires Pillow only when regenerating assets; Godot uses the checked-in PNGs.
"""

from pathlib import Path
from PIL import Image, ImageDraw
import random

ROOT = Path(__file__).resolve().parents[1] / "assets"
CHAR = ROOT / "characters"
TILE = ROOT / "tiles"
PROP = ROOT / "props"
for folder in (CHAR, TILE, PROP):
    folder.mkdir(parents=True, exist_ok=True)


def put(img, name, folder):
    img.save(folder / name)


def character(age, direction, frame):
    im = Image.new("RGBA", (16, 24))
    d = ImageDraw.Draw(im)
    outline = "#212431"
    skin = "#b98766" if age != "old" else "#b5947d"
    hair = "#272735" if age != "old" else "#c9c4b9"
    coat = {"young": "#9c603c", "old": "#40556a", "clerk": "#59705c"}[age]
    trim = {"young": "#e3b368", "old": "#a4b9bc", "clerk": "#d2bd8b"}[age]
    stance = -1 if frame == 1 else 1 if frame == 2 else 0
    # Feet and asymmetrical gait establish direction at a tiny scale.
    d.rectangle((4 + stance, 19, 6 + stance, 22), fill=outline)
    d.rectangle((9 - stance, 19, 11 - stance, 22), fill=outline)
    d.rectangle((3, 9, 12, 19), fill=outline)
    if age == "old":
        d.polygon([(3, 11), (12, 11), (13, 20), (2, 20)], fill=coat)
        d.rectangle((4, 12, 11, 18), fill=coat)
        d.line((8, 12, 8, 18), fill=trim)
        d.rectangle((2, 11, 3, 17), fill="#b5a4a0")
        d.line((13, 13, 14, 22), fill="#c9b789", width=1)  # cane
    elif age == "clerk":
        d.rectangle((3, 10, 12, 18), fill=coat)
        d.rectangle((7, 10, 8, 18), fill=trim)
        d.rectangle((2, 13, 4, 16), fill="#7e5e3e")
        d.rectangle((12, 13, 14, 17), fill="#d7c38c")  # ledger
    else:
        d.rectangle((3, 10, 12, 18), fill=coat)
        d.rectangle((4, 11, 11, 14), fill="#ad754b")
        d.line((5, 10, 10, 18), fill=trim)
        d.rectangle((11, 12, 14, 18), fill="#584735")  # satchel
    # Same face/hair cues across ages; different posture and silhouette.
    head_y = 4 if age != "old" else 5
    d.rectangle((4, head_y, 11, head_y + 7), fill=outline)
    d.rectangle((5, head_y + 1, 10, head_y + 6), fill=skin)
    d.rectangle((4, head_y, 11, head_y + 2), fill=hair)
    if age == "old":
        d.rectangle((4, head_y + 3, 5, head_y + 5), fill=hair)
        d.rectangle((10, head_y + 3, 11, head_y + 5), fill=hair)
    if direction == 0:  # down
        d.point((6, head_y + 4), fill=outline)
        d.point((9, head_y + 4), fill=outline)
        d.line((7, head_y + 6, 8, head_y + 6), fill="#80533e")
    elif direction == 1:  # left
        d.point((5, head_y + 4), fill=outline)
        d.rectangle((10, head_y + 2, 11, head_y + 5), fill=hair)
    elif direction == 2:  # right
        d.point((10, head_y + 4), fill=outline)
        d.rectangle((4, head_y + 2, 5, head_y + 5), fill=hair)
    else:  # back
        d.rectangle((5, head_y + 2, 10, head_y + 6), fill=hair)
        d.line((4, 13, 11, 13), fill=trim)
    if age == "old":
        d.rectangle((3, 18, 12, 20), fill="#38434f")
    full = im.resize((32, 48), Image.Resampling.NEAREST)
    detail = ImageDraw.Draw(full)
    if age == "young":
        detail.line((9, 23, 18, 35), fill="#d9b383", width=1)
        detail.rectangle((23, 30, 25, 33), fill="#d8c5a3")
        detail.line((8, 38, 10, 38), fill="#c48452", width=1)
    elif age == "old":
        detail.line((9, 29, 10, 36), fill="#8296a0", width=1)
        detail.line((22, 28, 21, 37), fill="#8296a0", width=1)
        detail.line((10, 16, 12, 17), fill="#765b53", width=1)
        detail.line((20, 16, 22, 17), fill="#765b53", width=1)
        detail.line((27, 28, 28, 43), fill="#dfd1ab", width=1)
    else:
        detail.rectangle((25, 30, 27, 33), fill="#e6d7ad")
        detail.line((8, 28, 12, 28), fill="#b5c39f", width=1)
    return full


for age in ("young", "old"):
    sheet = Image.new("RGBA", (96, 192))
    for direction in range(4):
        for frame in range(3):
            sheet.alpha_composite(character(age, direction, frame), (frame * 32, direction * 48))
    put(sheet, f"{age}_walk.png", CHAR)
put(character("clerk", 0, 0), "clerk.png", CHAR)


PALETTES = {
    "past": {
        "stone": (189, 161, 123), "mortar": (102, 84, 67), "road": (148, 117, 85),
        "grass": (105, 115, 77), "wall": (166, 137, 102), "roof": (102, 84, 67),
        "wood": (92, 63, 46), "glass": (170, 183, 163), "leaf": (76, 101, 58),
    },
    "present": {
        "stone": (120, 138, 149), "mortar": (54, 67, 79), "road": (82, 99, 110),
        "grass": (70, 92, 85), "wall": (133, 150, 160), "roof": (54, 67, 79),
        "wood": (71, 86, 96), "glass": (112, 155, 168), "leaf": (62, 86, 79),
    },
}


def tile(era, kind):
    c = PALETTES[era]
    im = Image.new("RGBA", (32, 32), c["stone"])
    d = ImageDraw.Draw(im)
    rng = random.Random(f"{era}-{kind}")
    if kind == "pavement":
        for x in (0, 16):
            for y in (0, 16):
                d.rectangle((x, y, x + 15, y + 15), outline=c["mortar"], width=1)
                d.line((x + 2, y + 12, x + 6, y + 12), fill=tuple(min(255, v + 13) for v in c["stone"]))
    elif kind == "road":
        d.rectangle((0, 0, 31, 31), fill=c["road"])
        for y in (2, 14, 26):
            d.line((0, y, 31, y), fill=c["mortar"])
        for x, y in ((8, 2), (22, 14), (11, 26)):
            d.line((x, y, x, y + 11), fill=c["mortar"])
    elif kind == "grass":
        d.rectangle((0, 0, 31, 31), fill=c["grass"])
        for _ in range(24):
            x, y = rng.randrange(32), rng.randrange(32)
            d.line((x, y, x + 1, y - 3), fill=c["leaf"])
    elif kind == "wall":
        d.rectangle((0, 0, 31, 31), fill=c["wall"])
        for y in (0, 10, 20, 30):
            d.line((0, y, 31, y), fill=c["mortar"])
        for row, y in enumerate((0, 10, 20)):
            for x in ((8, 24) if row % 2 else (0, 16)):
                d.line((x, y, x, y + 9), fill=c["mortar"])
        if era == "present":
            d.line((23, 3, 21, 12, 26, 20), fill="#617078", width=1)
    elif kind == "roof":
        d.rectangle((0, 0, 31, 31), fill=c["roof"])
        for y in range(2, 32, 7):
            d.line((0, y, 31, y), fill=tuple(max(0, v - 15) for v in c["roof"]))
            d.line((4, y + 1, 28, y + 1), fill=tuple(min(255, v + 17) for v in c["roof"]))
    elif kind == "window":
        d.rectangle((0, 0, 31, 31), fill=c["wall"])
        d.rectangle((5, 3, 27, 30), fill=c["wood"])
        d.rectangle((8, 6, 24, 25), fill=c["glass"])
        d.line((16, 6, 16, 25), fill=c["wood"], width=2)
        d.line((8, 17, 24, 17), fill=c["wood"], width=2)
        d.rectangle((4, 26, 28, 29), fill=c["mortar"])
    elif kind == "door":
        d.rectangle((0, 0, 31, 31), fill=c["wall"])
        d.rectangle((5, 1, 26, 31), fill=c["mortar"])
        d.rectangle((8, 3, 23, 31), fill=c["wood"])
        d.rectangle((10, 6, 20, 14), outline="#b49b77" if era == "past" else "#9cadb1")
        d.ellipse((20, 20, 22, 22), fill="#e5c56f")
    elif kind == "soil":
        d.rectangle((0, 0, 31, 31), fill=tuple(max(0, v - 24) for v in c["road"]))
        for _ in range(20):
            x, y = rng.randrange(32), rng.randrange(32)
            d.point((x, y), fill=c["mortar"])
    elif kind == "trim":
        d.rectangle((0, 0, 31, 31), fill=c["wall"])
        d.rectangle((0, 0, 31, 4), fill=c["mortar"])
        d.rectangle((0, 25, 31, 31), fill=c["mortar"])
        d.line((0, 8, 31, 8), fill="#d5b585" if era == "past" else "#9aabb1", width=2)
    if kind in ("pavement", "road", "wall", "roof", "soil"):
        base = c["stone"] if kind == "pavement" else c["road"] if kind in ("road", "soil") else c["wall"] if kind == "wall" else c["roof"]
        light = tuple(min(255, v + 20) for v in base)
        shade = tuple(max(0, v - 20) for v in base)
        for _ in range(22 if kind in ("road", "soil") else 12):
            x, y = rng.randrange(31), rng.randrange(31)
            d.line((x, y, x + rng.randrange(1, 3), y), fill=light if rng.randrange(2) else shade)
        if kind in ("road", "pavement"):
            d.line((4, 22, 7, 19, 12, 20), fill=shade, width=1)
        if kind == "wall" and era == "present":
            d.point((2, 25), fill="#465c55")
            d.point((3, 25), fill="#465c55")
    return im


for era in PALETTES:
    for kind in ("pavement", "road", "grass", "wall", "roof", "window", "door", "soil", "trim"):
        put(tile(era, kind), f"{era}_{kind}.png", TILE)


def prop(kind, era="past"):
    c = PALETTES[era]
    im = Image.new("RGBA", (48, 48))
    d = ImageDraw.Draw(im)
    dark = "#27323a" if era == "present" else "#3b3028"
    if kind == "bench":
        d.rectangle((5, 28, 43, 34), fill=c["wood"], outline=dark)
        d.rectangle((7, 18, 41, 24), fill=c["wood"], outline=dark)
        d.line((10, 34, 10, 44), fill=dark, width=3)
        d.line((38, 34, 38, 44), fill=dark, width=3)
    elif kind == "lamp":
        d.line((24, 12, 24, 46), fill=dark, width=4)
        d.polygon([(17, 10), (20, 3), (28, 3), (31, 10), (28, 18), (20, 18)], fill="#eed3a0" if era == "past" else "#a2c7cc", outline=dark)
        d.line((14, 46, 34, 46), fill=dark, width=3)
    elif kind == "sign":
        d.line((24, 10, 24, 47), fill=dark, width=3)
        d.rectangle((3, 5, 45, 26), fill=c["wood"], outline=dark, width=2)
        d.line((7, 12, 39, 12), fill="#e6cfaa" if era == "past" else "#b1c7c8", width=2)
        d.line((10, 18, 34, 18), fill="#e6cfaa" if era == "past" else "#b1c7c8", width=2)
    elif kind == "crate":
        d.rectangle((5, 12, 42, 43), fill=c["wood"], outline=dark, width=2)
        d.line((6, 13, 41, 42), fill=dark, width=2)
        d.line((41, 13, 6, 42), fill=dark, width=2)
    elif kind == "plant":
        d.ellipse((6, 2, 29, 29), fill=c["leaf"])
        d.ellipse((19, 0, 43, 28), fill=c["grass"])
        d.line((24, 13, 24, 42), fill=c["wood"], width=3)
        d.polygon([(14, 30), (34, 30), (30, 46), (18, 46)], fill=c["wall"], outline=dark)
    elif kind == "desk":
        d.rectangle((4, 18, 44, 30), fill=c["wood"], outline=dark, width=2)
        d.rectangle((7, 30, 11, 45), fill=dark)
        d.rectangle((37, 30, 41, 45), fill=dark)
        d.rectangle((14, 13, 31, 18), fill="#d0bd91")
    return im


for era in PALETTES:
    for kind in ("bench", "lamp", "sign", "crate", "plant", "desk"):
        put(prop(kind, era), f"{era}_{kind}.png", PROP)


def artifact(genuine):
    im = Image.new("RGBA", (32, 40))
    d = ImageDraw.Draw(im)
    if genuine:
        d.polygon([(3, 2), (29, 2), (28, 37), (17, 32), (4, 38)], fill="#d1bc9c", outline="#483d4d")
        d.line((5, 5, 27, 5), fill="#f1dfba", width=2)
    else:
        d.rectangle((2, 4, 29, 35), fill="#a69b89", outline="#443e45", width=2)
        d.rectangle((5, 7, 26, 32), outline="#c6b89e")
    # A distinctive diamond with a split stem, readable at game scale.
    d.polygon([(16, 8), (25, 20), (16, 30), (7, 20)], fill="#60378a" if genuine else "#694f75")
    d.polygon([(16, 12), (21, 20), (16, 26), (11, 20)], fill="#8954b0" if genuine else "#92759d")
    d.line((16, 15, 16, 25), fill="#b58bd3", width=2)
    d.point((16, 20), fill="#38234f")
    return im


put(artifact(True), "caste_i_original.png", PROP)
put(artifact(False), "caste_i_replica.png", PROP)

print("Generated 2 character sheets, 1 NPC, 18 tiles, 12 props, and 2 artifacts")
