#!/usr/bin/env python3
"""Decode every area map of Runes of Virtue from the ROM, the way the area loader (bank 0 $2607) does, and render them.

    python3 tools/rov_maps.py [--png] [--json build/maps.json] [baserom.gb]

Format (docs/FORMATS.md, section 2; all addresses checked against the loader's code):
  sets      set 0 (flag $D13E = 0): areas in bank 4, length table 4:$69A4
            set 1 (flag $D13E = 1): areas in bank 5, length table 5:$7C4B
            set 2 (two-player game, $C511 != 0): areas in bank 6, length table 6:$7AD9, areas $00-$51
            each table has one entry fewer than the set has areas: the last area runs to the end of the maps, and
            the byte after the table belongs to what follows (talk pointers, a talk record)
            area n starts at $4000 + the sum of the lengths of areas 0..n-1 (one byte each)
  header    byte 0: bits 0-2 = number of graphic slots - 9; bit 3 -> $C55C; bits 4-7 = number of 5-byte records
            byte 1: bits 0-3 = pairs in the first list - 1; bits 4-7 = pairs in the second list
  slots     (byte0 & 7) + 9 bytes -> HRAM $FFA0.. (or $FFB0..): the area's metatile graphics; bit 7 marks a slot
            (its index * 4 -> $C53B) and is cleared; bits 0-5 = graphic, bit 6 = a flag kept in the cell
  records   (byte0 >> 4) x 5 bytes -> $C750: triggers (key, b1, v1, b2, v2). When the cell value the game checks
            (values $80+ reduced to bit 6) equals key, every such record applies (0:$15C3): for each pair, v = $7F
            does nothing, v >= $80 places object v & $7F at cell b, otherwise every cell holding value b becomes v
  pairs     two lists of (byte, byte); a pair whose second byte has bit 7 clear is a warp (cell, area) -> $C560,
            otherwise an object (cell, type | $80) -> $C5C0
  map       one byte primes the bit reader, then 256 cells, row-major 16 x 16, MSB-first bits:
            2 bits = slot index 0-2, or 3 followed by 4 bits = slot index 0-15; the cell byte is the slot's graphic
Graphics: graphic g (cell & $3f) is 4 tiles (64 bytes) at 1:$689B + 64 g, laid out top-left, bottom-left, top-right,
bottom-right. In the surface areas listed at 1:$7E8B (set 0), 1:$7E98 (set 1) and 1:$7E95 (set 2), a graphic that
appears in the list at 1:$7E74 (zero-terminated) at position i is drawn from 1:$789B + 64 i instead.
"""
import argparse, json, os, struct, sys, zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SETS = {0: (4, 0x69A4, 0x56), 1: (5, 0x7C4B, 0x66), 2: (6, 0x7AD9, 0x52)}   # bank, length table, valid areas
SURFACE = {0: 0x7E8B, 1: 0x7E98, 2: 0x7E95}


def off(bank, addr):
    return addr if addr < 0x4000 else bank * 0x4000 + addr - 0x4000


class Bits:
    def __init__(self, data, pos):
        self.data, self.pos, self.byte, self.left = data, pos + 1, data[pos], 8

    def read(self, n):
        v = 0
        for _ in range(n):
            v = v << 1 | (self.byte >> 7)
            self.byte = (self.byte << 1) & 0xFF
            self.left -= 1
            if self.left == 0:
                self.byte, self.left = self.data[self.pos], 8
                self.pos += 1
        return v


def area_offsets(rom, s, count):
    bank, table, _ = SETS[s]
    a, out = 0x4000, []
    for i in range(count):
        out.append(off(bank, a))
        a += rom[off(bank, table) + i]
    return out


def decode(rom, s, n):
    bank, table, _ = SETS[s]
    o = area_offsets(rom, s, n + 1)[n]
    length = rom[off(bank, table) + n]
    p = o
    b0, b1 = rom[p], rom[p + 1]
    p += 2
    nslots = (b0 & 7) + 9
    slots, marked = [], None
    for i in range(nslots):
        v = rom[p + i]
        if v & 0x80:
            marked, v = i, v & 0x7F
        slots.append(v)
    p += nslots
    records = [list(rom[p + 5 * i:p + 5 * i + 5]) for i in range(b0 >> 4)]
    p += 5 * (b0 >> 4)
    warps, objects = [], []
    for group, count in enumerate(((b1 & 15) + 1, b1 >> 4)):
        for _ in range(count):
            cell, v = rom[p], rom[p + 1]
            if v & 0x80:
                objects.append(classify(rom, cell, v & 0x7F, group))
            else:
                warps.append({"cell": cell, "area": v})
            p += 2
    bits = Bits(rom, p)
    cells = []
    for _ in range(256):
        i = bits.read(2)
        if i == 3:
            i = bits.read(4)
        cells.append(slots[i] if i < len(slots) else 0xFF)
    used = bits.pos - o - (1 if bits.left == 8 else 0)   # the reader fetches one byte ahead after the last bit
    triggers = []
    for r in records:
        changes = []
        for b, v in ((r[1], r[2]), (r[3], r[4])):
            if v == 0x7F:
                continue
            if v & 0x80:     # place an object; its table is chosen by header bit 3, not by list (0:$0D3D)
                changes.append({"do": "object", **classify(rom, b, v & 0x7F, b0 >> 3 & 1)})
            else:            # every cell holding value b becomes value v
                changes.append({"do": "replace", "from": b, "to": v})
        triggers.append({"key": r[0], "changes": changes})
    return {"set": s, "area": n, "offset": o, "length": length, "used": used, "flag_c55c": b0 >> 3 & 1,
            "slots": slots, "marked_slot": marked, "records": records, "triggers": triggers,
            "warps": warps, "objects": objects, "cells": cells}


def classify(rom, cell, t, group):
    """An object (cell, type) from list A (group 0) or B (group 1), as EnterArea's object loop (0:$272C) treats it.
    cell $ff = a random free cell. Types < $48: creatures, 9-byte templates at 1:$55AF (A) / 1:$580A (B), byte 0 =
    how many, byte 1 = sprite graphic, byte 5 bit 7 set = a person whose talk id is bits 0-6. $48-$67: placed tiles (chests, doors, ladders, wells, webs, ...): the metatile
    graphic from 1:$5533 (A) / 1:$5553 (B) is put into a free graphic slot (16 and up) and the cell is pointed at it,
    keeping the cell's bit 6 (0:$276B); the cell must hold graphic 0 or $0A, else a random cell is taken.
    $68 and up: a shop price (BCD at 1:$55A1 + type - $68) drawn under the cell."""
    o = {"cell": cell, "type": t, "group": "AB"[group], "random_cell": cell == 0xFF}
    if t < 0x48:
        tpl = off(1, (0x55AF if group == 0 else 0x580A) + 9 * t)
        o.update(kind="creature", count=rom[tpl], sprite=rom[tpl + 1], template=list(rom[tpl:tpl + 9]))
        if rom[tpl + 5] & 0x80:               # a person: byte 5 bits 0-6 = talk id (tools/rov_text.py)
            o.update(kind="person", talk=rom[tpl + 5] & 0x7F)
    elif t < 0x68:
        o.update(kind="tile", index=t - 0x48, graphic=rom[off(1, (0x5533 if group == 0 else 0x5553) + t - 0x48)])
    else:
        b = rom[off(1, 0x55A1 + t - 0x68)]
        o.update(kind="price", price=(b >> 4) * 10 + (b & 15))
    return o


def surface_list(rom, s):
    o, out = off(1, SURFACE[s]), []
    while rom[o] != 0xFF:
        out.append(rom[o])
        o += 1
    return out


def graphic(rom, g, surface):
    g &= 0x3F
    if surface:
        o = off(1, 0x7E74)
        lst = []
        while rom[o]:
            lst.append(rom[o])
            o += 1
        if g in lst:
            return rom[off(1, 0x789B) + 64 * lst.index(g):][:64]
    return rom[off(1, 0x689B) + 64 * g:][:64]


def tile_px(t16, x, y):
    lo, hi = t16[2 * y], t16[2 * y + 1]
    return ((hi >> (7 - x)) & 1) << 1 | ((lo >> (7 - x)) & 1)


def render(rom, area, surface):
    shades = (255, 170, 85, 0)
    img = [[0] * 256 for _ in range(256)]
    cells = list(area["cells"])
    for ob in area["objects"]:
        if ob["kind"] == "tile" and not ob["random_cell"]:
            cells[ob["cell"]] = ob["graphic"]
    for c, v in enumerate(cells):
        cy, cx = c >> 4, c & 15
        if v == 0xFF:
            continue
        g = graphic(rom, v, surface)
        for k, (tx, ty) in enumerate(((0, 0), (0, 1), (1, 0), (1, 1))):
            t = g[16 * k:16 * k + 16]
            for y in range(8):
                for x in range(8):
                    img[cy * 16 + ty * 8 + y][cx * 16 + tx * 8 + x] = shades[tile_px(t, x, y)]
    return img


def write_png(path, img):
    raw = b"".join(b"\0" + bytes(row) for row in img)

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", len(img[0]), len(img), 8, 0, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom", nargs="?", default=os.path.join(ROOT, "baserom.gb"))
    ap.add_argument("--png", action="store_true", help="render build/maps/<set>_<area>.png")
    ap.add_argument("--json", help="write the decoded areas as JSON")
    a = ap.parse_args()
    rom = open(a.rom, "rb").read()
    out = []
    for s, (bank, table, count) in SETS.items():
        if count is None:
            continue
        surf = set(surface_list(rom, s))
        for n in range(count):
            ar = decode(rom, s, n)
            if n == count - 1:        # no table entry of its own (FORMATS.md section 1)
                ar["length"] = ar["used"]
            ar["surface"] = n in surf
            out.append(ar)
            if ar["used"] > ar["length"]:
                print(f"set {s} area {n:02x}: decoding used {ar['used']} bytes, the table says {ar['length']}")
            if a.png:
                os.makedirs(os.path.join(ROOT, "build", "maps"), exist_ok=True)
                write_png(os.path.join(ROOT, "build", "maps", f"{s}_{n:02x}.png"), render(rom, ar, ar["surface"]))
    print(f"decoded {len(out)} areas; bytes used == table length in "
          f"{sum(1 for x in out if x['used'] == x['length'])}, fewer in {sum(1 for x in out if x['used'] < x['length'])}")
    if a.json:
        json.dump(out, open(a.json, "w"), indent=0)


if __name__ == "__main__":
    main()
