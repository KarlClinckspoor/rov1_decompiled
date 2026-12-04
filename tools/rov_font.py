#!/usr/bin/env python3
"""Export the game's text font: which 8x8 tile each character is drawn with, as the game's own routine decides.

    python3 tools/rov_font.py [--png build/font.png] [--json build/font.json] [baserom.gb]

Format (docs/FORMATS.md section 8). The character routine (0:$0205) turns a character code into a VRAM tile:
  ' ' -> $00 (blank); '0'-'9' -> $e8-$f1; ':' -> $f6; 'A' -> $f2; 'B' -> $f3;
  '.' '?' ',' '!' -> $5b $5c $5d $5e, then like every other code below $61: + $5d  (so $b8 $b9 $ba $bb);
  codes $61 and up (a-z, and '|', the game's apostrophe) -> code - $21; other codes -> code + $5d ('C'-'Z' -> $a0-$b7).
The tiles come from three blocks the game copies into VRAM:
  FontLower 3:$6280, 28 tiles -> tile $40 (0:$034A)     FontUpper 3:$60C0, 28 tiles -> tile $a0 (0:$2CE2)
  FontHud   3:$49C0, 20 tiles -> tile $e4 (L_00_182B)
A character whose tile falls outside these blocks (e.g. '#', '%') has no glyph: the game never prints it in text.

The atlas is 16 x 6 cells of 8x8 pixels for codes $20-$7f in order, 4 greys (white = colour 0); characters
without a glyph are left blank. The JSON lists, per printable code, its tile and whether it has a glyph.
"""
import argparse, json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rov_maps import tile_px, write_png   # noqa: E402

BLOCKS = [(0x40, 3, 0x6280, 28), (0xA0, 3, 0x60C0, 28), (0xE4, 3, 0x49C0, 20)]   # first tile, bank, addr, tiles
SHADES = (255, 170, 85, 0)


def char_tile(c):
    """The VRAM tile the character routine (0:$0205) writes for code c."""
    if c == 0x20:
        return 0x00
    if 0x30 <= c <= 0x39:
        return c + 0xB8
    if c == 0x3A:
        return 0xF6
    if c == 0x41:
        return 0xF2
    if c == 0x42:
        return 0xF3
    c = {0x2E: 0x5B, 0x3F: 0x5C, 0x21: 0x5E, 0x2C: 0x5D}.get(c, c)   # then falls through to the general rule
    return (c - 0x21) & 0xFF if c >= 0x61 else (c + 0x5D) & 0xFF


def tile_data(rom, t):
    """16 bytes of VRAM tile t from the font blocks, or None. Tile $00 (the blank) is empty."""
    if t == 0:
        return bytes(16)
    for first, bank, addr, n in BLOCKS:
        if first <= t < first + n:
            o = bank * 0x4000 + addr - 0x4000 + 16 * (t - first)
            return rom[o:o + 16]
    return None


def font(rom):
    out = {}
    for c in range(0x20, 0x7F):
        t = char_tile(c)
        out[c] = (t, tile_data(rom, t))
    return out


def atlas(rom, scale=1):
    img = [[SHADES[0]] * (16 * 8 * scale) for _ in range(6 * 8 * scale)]
    for c, (t, data) in font(rom).items():
        if data is None:
            continue
        ox, oy = (c - 0x20) % 16 * 8, (c - 0x20) // 16 * 8
        for y in range(8):
            for x in range(8):
                v = SHADES[tile_px(data, x, y)]
                for yy in range(scale):
                    for xx in range(scale):
                        img[(oy + y) * scale + yy][(ox + x) * scale + xx] = v
    return img


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom", nargs="?", default=os.path.join(ROOT, "baserom.gb"))
    ap.add_argument("--png", default=os.path.join(ROOT, "build", "font.png"))
    ap.add_argument("--json")
    ap.add_argument("--scale", type=int, default=1)
    a = ap.parse_args()
    rom = open(a.rom, "rb").read()
    os.makedirs(os.path.dirname(a.png), exist_ok=True)
    write_png(a.png, atlas(rom, a.scale))
    f = font(rom)
    have = "".join(chr(c) for c, (t, d) in f.items() if d is not None)
    print(f"{len(have)} characters with a glyph: {have}")
    print(f"without: {''.join(chr(c) for c, (t, d) in f.items() if d is None)}")
    if a.json:
        json.dump({"cell": 8, "columns": 16, "first": 0x20,
                   "chars": {chr(c): {"tile": t, "glyph": d is not None} for c, (t, d) in f.items()}},
                  open(a.json, "w"), indent=1)


if __name__ == "__main__":
    main()
