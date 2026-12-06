#!/usr/bin/env python3
"""Editable forms of the game's data: area maps as text, graphics sheets as PNG. Both live in the git-ignored
assets/ folder, because they are your ROM's data.

    python3 tools/assets_build.py extract   # assets/bank_*/*.bin -> assets/maps/*.txt, assets/gfx/*.png
    python3 tools/assets_build.py build     # the editable files -> the .bin pieces src/ INCBINs (default)
    python3 tools/assets_build.py check     # build in memory and compare with assets.txt's SHA-1s

`make` runs `build` before assembling; it rewrites a .bin only when its content changes.

Maps (docs/FORMATS.md section 2): one file per area, assets/maps/<set>_<area>.txt. Each area set is one piece
(4:$4000, 5:$4000, 6:$4000), the areas packed in order, followed by nothing; the set's length table is the start of
another piece and `build` writes the lengths into it. The table has one entry fewer than the set has areas: an
area's data runs to the next area's start, and the last area runs to the end of the piece. (The byte where its
entry would be is the first byte of what follows: the talk pointer table in bank 4, the first talk record in bank 6.)
An area with length 0 shares the next area's data: its file says `alias`.
The map bit stream is re-encoded the way the original was: slot 0-2 in 2 bits, otherwise %11 + 4 bits, padded
with zero bits (all 264 areas with data come out byte-identical).

Graphics (gfx.csv): layout `frames` = 16x16 frames of 64 bytes (tiles top-left, bottom-left, top-right,
bottom-right), layout `tiles` = plain 8x8 tiles (the fonts); laid out `columns` per row, as 8-bit grayscale PNG: white, light grey, dark grey, black = colours 0-3. The reader
takes any non-interlaced 8-bit grey/RGB/palette PNG and maps each pixel to the nearest of the four greys.
"""
import csv, hashlib, os, struct, sys, zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rov_maps   # noqa: E402

# set: (bank, map piece, length-table piece, number of areas)
MAPSETS = {0: (4, "assets/bank_04/4000.bin", "assets/bank_04/69a4_AreaLengthsSet0.bin", 0x56),
           1: (5, "assets/bank_05/4000.bin", "assets/bank_05/7c4b_AreaLengthsSet1.bin", 0x66),
           2: (6, "assets/bank_06/4000.bin", "assets/bank_06/7ad9_AreaLengthsTwoPlayer.bin", 0x52)}
SHADES = (255, 170, 85, 0)


def rd(path):
    return open(os.path.join(ROOT, path), "rb").read()


def wr(path, data, quiet=False):
    """Write only when the content changes, so make stays incremental. Returns True if written."""
    full = os.path.join(ROOT, path)
    if os.path.exists(full) and open(full, "rb").read() == data:
        return False
    os.makedirs(os.path.dirname(full), exist_ok=True)
    open(full, "wb").write(data)
    if not quiet:
        print(f"  wrote {path}")
    return True


# ---------- maps ----------
def split_areas(piece, lengths):
    """Slices of the piece per area: length 0 = alias (empty), the last area runs to the end of the piece."""
    out, p = [], 0
    for i, n in enumerate(lengths):
        if i == len(lengths) - 1:
            n = len(piece) - p
        out.append(piece[p:p + n])
        p += n
    return out


def parse_area(blob):
    """The raw bytes of one area -> its fields; the map as slot indices."""
    b0, b1 = blob[0], blob[1]
    p, ns = 2, (b0 & 7) + 9
    slots = list(blob[p:p + ns]); p += ns
    recs = [list(blob[p + 5 * i:p + 5 * i + 5]) for i in range(b0 >> 4)]; p += 5 * (b0 >> 4)
    lists = []
    for count in ((b1 & 15) + 1, b1 >> 4):
        lists.append([(blob[p + 2 * i], blob[p + 2 * i + 1]) for i in range(count)]); p += 2 * count
    bits, idx = rov_maps.Bits(blob + b"\0", p), []
    for _ in range(256):
        i = bits.read(2)
        idx.append(bits.read(4) if i == 3 else i)
    return {"flag": b0 >> 3 & 1, "slots": slots, "records": recs, "lists": lists, "map": idx}


def encode_area(a):
    ns, nr, (la, lb) = len(a["slots"]), len(a["records"]), a["lists"]
    if not (9 <= ns <= 16 and nr <= 15 and 1 <= len(la) <= 16 and len(lb) <= 15):
        raise ValueError(f"limits: 9-16 slots ({ns}), 0-15 records ({nr}), 1-16 pairs in list A ({len(la)}), "
                         f"0-15 in list B ({len(lb)})")
    out = bytearray([(ns - 9) | a["flag"] << 3 | nr << 4, (len(la) - 1) | len(lb) << 4])
    out += bytes(a["slots"])
    for r in a["records"]:
        out += bytes(r)
    for lst in (la, lb):
        for c, v in lst:
            out += bytes([c, v])
    bits = []
    for i in a["map"]:
        if not 0 <= i < ns:
            raise ValueError(f"map uses slot {i:x}, the area has {ns} slots")
        bits += [i >> 1 & 1, i & 1] if i < 3 else [1, 1, i >> 3 & 1, i >> 2 & 1, i >> 1 & 1, i & 1]
    bits += [0] * (-len(bits) % 8)
    out += bytes(int("".join(map(str, bits[k:k + 8])), 2) for k in range(0, len(bits), 8))
    return bytes(out)


def area_text(s, n, a):
    L = [f"# Runes of Virtue, area set {s} area {n:02x} (docs/FORMATS.md section 2). Edit, then run make.",
         "# Bytes are hex. Text after ';' or '#' is ignored."]
    if a is None:
        return "\n".join(L + ["alias   ; length 0: shares the next area's data", ""])
    L.append(f"flag {a['flag']}   ; header bit 3: objects placed by triggers use creature/tile list B")
    L.append("slots " + " ".join(f"{v:02x}" for v in a["slots"])
             + "   ; graphic (bits 0-5), flag (bit 6), bit 7 = the marked slot")
    L.append("records   ; triggers: key, b1, v1, b2, v2 (FORMATS.md section 5)")
    L += ["  " + " ".join(f"{x:02x}" for x in r) for r in a["records"]]
    for name, lst in zip(("listA", "listB"), a["lists"]):
        L.append(f"{name}   ; pairs cell, value: value < $80 = warp to that area, else object (value & $7f)")
        for c, v in lst:
            what = f"warp to area {v:02x}" if v < 0x80 else f"object {v & 0x7f:02x}"
            L.append(f"  {c:02x} {v:02x}   ; {what}")
    L.append("map   ; 16 rows of 16 cells, each the slot index 0-f")
    L += ["  " + "".join(f"{i:x}" for i in a["map"][16 * r:16 * r + 16]) for r in range(16)]
    return "\n".join(L + [""])


def parse_text(txt, where):
    a = {"flag": 0, "slots": [], "records": [], "lists": [[], []], "map": []}
    alias, sect = False, None
    for ln in txt.splitlines():
        s = ln.split(";")[0].split("#")[0].strip()
        if not s:
            continue
        w = s.split()
        try:
            if w[0] == "alias":
                alias = True
            elif w[0] == "flag":
                a["flag"] = int(w[1]) & 1
            elif w[0] == "slots":
                a["slots"] = [int(x, 16) for x in w[1:]]
            elif w[0] in ("records", "listA", "listB", "map"):
                sect = w[0]
            elif sect == "records":
                a["records"].append([int(x, 16) for x in w])
                if len(w) != 5:
                    raise ValueError("a record has 5 bytes")
            elif sect in ("listA", "listB"):
                a["lists"][sect == "listB"].append((int(w[0], 16), int(w[1], 16)))
            elif sect == "map":
                row = "".join(w)
                if len(row) != 16:
                    raise ValueError("a map row has 16 cells")
                a["map"] += [int(ch, 16) for ch in row]
            else:
                raise ValueError(f"unexpected {w[0]!r}")
        except (ValueError, IndexError) as e:
            raise SystemExit(f"{where}: {ln.strip()!r}: {e}")
    if not alias and len(a["map"]) != 256:
        raise SystemExit(f"{where}: the map has {len(a['map']) // 16} rows, not 16")
    return None if alias else a


def maps_extract():
    for s, (bank, piece, tpiece, count) in MAPSETS.items():
        lengths = list(rd(tpiece)[:count - 1]) + [None]
        for n, blob in enumerate(split_areas(rd(piece), lengths)):
            a = parse_area(blob) if blob else None
            if a is not None and encode_area(a) != blob:
                raise SystemExit(f"set {s} area {n:02x}: re-encoding differs; not extracted")
            wr(f"assets/maps/{s}_{n:02x}.txt", area_text(s, n, a).encode(), quiet=True)
    print("  wrote assets/maps/*.txt (one per area)")


def maps_build(out):
    for s, (bank, piece, tpiece, count) in MAPSETS.items():
        blobs, lengths = [], []
        for n in range(count):
            path = f"assets/maps/{s}_{n:02x}.txt"
            a = parse_text(rd(path).decode(), path)
            try:
                blob = b"" if a is None else encode_area(a)
            except ValueError as e:
                raise SystemExit(f"{path}: {e}")
            blobs.append(blob)
            if n < count - 1:
                lengths.append(len(blob))
            if len(blob) > 255 and n < count - 1:
                raise SystemExit(f"{path}: the area is {len(blob)} bytes; at most 255 fit the length table")
        data, old = b"".join(blobs), rd(piece)
        if len(data) != len(old):
            raise SystemExit(f"area set {s}: the maps take {len(data)} bytes, the space is {len(old)} "
                             f"(the data after it sits at fixed addresses until src/ is edited by hand)")
        out[piece] = data
        out[tpiece] = bytes(lengths) + out.get(tpiece, rd(tpiece))[count - 1:]


# ---------- talk text ----------
TEXT = "assets/text/talk.txt"
# bank: (piece, its CPU address, where the text starts in it)
TEXTBANKS = {4: ("assets/bank_04/69a4_AreaLengthsSet0.bin", 0x69A4, 0x69F9),
             6: ("assets/bank_06/7ad9_AreaLengthsTwoPlayer.bin", 0x7AD9, 0x7B2A)}
PTRS = 0x69F9          # the talk pointer table in bank 4; the dictionary follows it


def esc(raw, words):
    out = []
    for c in raw:
        if 5 <= c < 5 + len(words):
            out.append("[" + words[c - 5] + "]")
        elif 0x20 <= c < 0x7F and chr(c) not in '[]{}"':
            out.append(chr(c))
        else:
            out.append("{%02x}" % c)
    return '"' + "".join(out) + '"'


def unesc(s, words, where):
    if len(s) < 2 or s[0] != '"' or s[-1] != '"':
        raise SystemExit(f"{where}: a string must be in double quotes: {s}")
    s, out, i = s[1:-1], bytearray(), 0
    while i < len(s):
        if s[i] == "{":
            out.append(int(s[i + 1:i + 3], 16)); i += 4
        elif s[i] == "[":
            j = s.index("]", i)
            if s[i + 1:j] not in words:
                raise SystemExit(f"{where}: [{s[i + 1:j]}] is not a dictionary word")
            out.append(5 + words.index(s[i + 1:j])); i = j + 1
        else:
            out.append(ord(s[i])); i += 1
    if 0 in out:
        raise SystemExit(f"{where}: {{00}} ends a string; put the rest on a new line")
    return bytes(out)


def bank_pieces(b, base):
    """The INCBIN pieces of bank b from CPU address base to the end of the bank, in address order.
    Named data labels split a bank into several pieces; the text tools work on the joined image."""
    rows = []
    for ln in open(os.path.join(ROOT, "assets.txt"), encoding="utf-8"):
        p = ln.split()
        if len(p) == 4 and p[0].startswith(f"assets/bank_{b:02x}/"):
            a = int(p[0].split("/")[2][:4], 16)
            if a >= base:
                rows.append((a, p[0]))
    rows.sort()
    out, expect = [], base
    for a, path in rows:
        if a != expect:
            raise SystemExit(f"assets_build: bank {b} pieces not contiguous at {a:04x}")
        blob = rd(path)
        out.append((path, a, blob))
        expect = a + len(blob)
    if expect != 0x8000:
        raise SystemExit(f"assets_build: bank {b} pieces end at {expect:04x}, not 8000")
    return out


def text_extract():
    pieces = {b: b"".join(bl for _, _, bl in bank_pieces(b, base)) for b, (p, base, start) in TEXTBANKS.items()}
    mem = lambda b, a: pieces[b][a - TEXTBANKS[b][1]]   # noqa: E731
    p4, base4 = pieces[4], TEXTBANKS[4][1]
    d = p4.index(b" the \x00mushroom\x00") + base4          # the dictionary
    ptrs = [p4[a - base4] | p4[a - base4 + 1] << 8 for a in range(PTRS, d, 2)]
    words, o = [], d - base4
    while p4[o] >= 0x20:
        e = p4.index(b"\x00", o)
        words.append(p4[o:e].decode("latin-1")); o = e + 1
    first = {4: o + base4, 6: TEXTBANKS[6][2]}
    banks = {i: 4 if i < 0x12 else 6 for i in range(len(ptrs))}
    L = ["# Runes of Virtue talk texts (docs/FORMATS.md section 6). Edit, then run make.",
         "# Strings are zero-terminated in the game; one per line here. [word] = a dictionary code ($05 + its",
         "# position; in menus such a byte may be a control instead), {xx} = any other byte ({ff} key, {01} start of",
         "# text, ...), | = apostrophe. Records may grow or shrink: the pointers follow, $ff padding fills the bank.",
         "# A record is its portrait byte, the speaker's name, then the strings (FORMATS.md section 6).",
         "dictionary"] + ["  " + esc(w.encode("latin-1"), []) for w in words]
    # a record start: pointed at, and right after a zero byte (id $1B points into the middle of a string)
    starts = {b: sorted({p for i, p in enumerate(ptrs) if banks[i] == b and p >= first[b]
                         and (p == first[b] or mem(b, p - 1) == 0)}) for b in (4, 6)}
    L.append("pointers   ; talk ids 00-%02x in order: a record name, or a raw address" % (len(ptrs) - 1))
    for i, p in enumerate(ptrs):
        L.append(f"  {banks[i]}_{p:04x}" if p in starts[banks[i]] else f"  ${p:04x}   ; points at no record start")
    for b in (4, 6):
        piece, base = pieces[b], TEXTBANKS[b][1]
        if starts[b][0] != first[b]:
            raise SystemExit(f"bank {b}: the records don't start right after what comes before them")
        L.append(f"bank {b}")
        for k, st in enumerate(starts[b]):
            end = starts[b][k + 1] if k + 1 < len(starts[b]) else base + len(piece)
            raw = piece[st - base:end - base]
            if k + 1 == len(starts[b]):
                raw = raw[:raw.rindex(b"\x00") + 1]
                tail = piece[st - base + len(raw):]
            if raw[-1] != 0:
                raise SystemExit(f"bank {b}: record {st:04x} doesn't end with a zero byte")
            L.append(f"record {b}_{st:04x}")
            L.append(f"  portrait {raw[0]:02x}")
            L += ["  " + esc(x, words) for x in raw[1:-1].split(b"\x00")]
        if tail.strip(b"\xff"):
            raise SystemExit(f"bank {b}: the bytes after the last record aren't $ff padding")
        L.append(f"pad ff   ; to the end of bank {b} ({len(tail)} bytes now)")
    wr(TEXT, "\n".join(L + [""]).encode())


def text_build(out):
    words, ptrs, recs, bank, sect = [], [], {4: [], 6: []}, None, None
    for n, ln in enumerate(rd(TEXT).decode("latin-1").splitlines(), 1):
        s, where = ln.strip(), f"{TEXT}:{n}"
        if not s or s.startswith("#"):
            continue
        if not s.startswith('"'):
            s = s.split(";")[0].strip()
        w = s.split()
        if w[0] in ("dictionary", "pointers"):
            sect = w[0]
        elif w[0] == "bank":
            bank, sect = int(w[1]), "bank"
        elif w[0] == "record":
            recs[bank].append([w[1], None, []])
        elif w[0] == "portrait":
            recs[bank][-1][1] = int(w[1], 16)
        elif w[0] == "pad":
            pass
        elif sect == "dictionary":
            words.append(unesc(s, [], where).decode("latin-1"))
        elif sect == "pointers":
            ptrs.append(w[0])
        elif sect == "bank" and recs[bank]:
            recs[bank][-1][2].append(unesc(s, words, where))
        else:
            raise SystemExit(f"{where}: unexpected line")
    if len(ptrs) != 30 or len(words) != 14:
        raise SystemExit(f"{TEXT}: there must be 30 pointers and 14 dictionary words (the code knows the counts)")
    addr, body = {}, {}
    dict_bytes = b"".join(x.encode("latin-1") + b"\0" for x in words)
    for b in (4, 6):
        piece, base, start = TEXTBANKS[b]
        a = start + (2 * len(ptrs) + len(dict_bytes) if b == 4 else 0)
        blob = bytearray()
        for name, portrait, strings in recs[b]:
            addr[name] = a + len(blob)
            blob += bytes([portrait]) + b"".join(x + b"\0" for x in strings)
        body[b] = blob
    table = bytearray()
    for p in ptrs:
        v = int(p[1:], 16) if p.startswith("$") else addr.get(p)
        if v is None:
            raise SystemExit(f"{TEXT}: pointer {p} names no record")
        table += bytes([v & 0xFF, v >> 8])
    for b in (4, 6):
        piece, base, start = TEXTBANKS[b]
        parts = bank_pieces(b, base)
        old = b"".join(bl for _, _, bl in parts)
        data = (bytes(table) + dict_bytes if b == 4 else b"") + bytes(body[b])
        room = len(old) - (start - base)
        if len(data) > room:
            raise SystemExit(f"{TEXT}: bank {b}'s text is {len(data) - room} bytes too long for the bank")
        new = old[:start - base] + data + b"\xff" * (room - len(data))
        for path, a, blob in parts:
            out[path] = new[a - base:a - base + len(blob)]


# ---------- graphics ----------
def gfx_entries():
    with open(os.path.join(ROOT, "gfx.csv"), encoding="utf-8") as f:
        for r in csv.reader(l for l in f if l.strip() and not l.startswith("#")):
            if r[0] != "path":
                yield r[0].strip(), r[1].strip(), int(r[2]), (r[3].strip() if len(r) > 3 and r[3].strip() else "frames")


# layout -> (cell size in pixels, the order of its 8x8 tiles)
LAYOUTS = {"frames": (16, ((0, 0), (0, 1), (1, 0), (1, 1))), "tiles": (8, ((0, 0),))}


def frames_to_rows(data, cols, layout="frames"):
    size, order = LAYOUTS[layout]
    nb = 16 * len(order)
    n = len(data) // nb
    rows_f = (n + cols - 1) // cols
    img = [[SHADES[0]] * (cols * size) for _ in range(rows_f * size)]
    for f in range(n):
        ox, oy = (f % cols) * size, (f // cols) * size
        for k, (tx, ty) in enumerate(order):
            t = data[nb * f + 16 * k:nb * f + 16 * k + 16]
            for y in range(8):
                for x in range(8):
                    img[oy + ty * 8 + y][ox + tx * 8 + x] = SHADES[rov_maps.tile_px(t, x, y)]
    return img


def rows_to_frames(img, cols, n, layout="frames"):
    size, order = LAYOUTS[layout]

    def colour(v):
        return min(range(4), key=lambda i: abs(SHADES[i] - v))
    out = bytearray()
    for f in range(n):
        ox, oy = (f % cols) * size, (f // cols) * size
        for tx, ty in order:
            for y in range(8):
                lo = hi = 0
                for x in range(8):
                    c = colour(img[oy + ty * 8 + y][ox + tx * 8 + x])
                    lo |= (c & 1) << (7 - x)
                    hi |= (c >> 1) << (7 - x)
                out += bytes([lo, hi])
    return bytes(out)


def png_write(img):
    raw = b"".join(b"\0" + bytes(r) for r in img)

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", len(img[0]), len(img), 8, 0, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def png_read(data, where):
    """Any non-interlaced 8-bit grey, grey+alpha, RGB, RGBA or palette PNG -> rows of grey levels."""
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise SystemExit(f"{where}: not a PNG")
    p, idat, pal = 8, b"", None
    while p < len(data):
        n, t = struct.unpack(">I4s", data[p:p + 8])
        d = data[p + 8:p + 8 + n]
        if t == b"IHDR":
            w, h, depth, ctype, _, _, inter = struct.unpack(">IIBBBBB", d)
        elif t == b"PLTE":
            pal = [d[i:i + 3] for i in range(0, len(d), 3)]
        elif t == b"IDAT":
            idat += d
        p += 12 + n
    if depth != 8 or inter:
        raise SystemExit(f"{where}: save it as an 8-bit, non-interlaced PNG")
    bpp = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ctype]
    raw, stride, prev, rows = zlib.decompress(idat), w * bpp, bytearray(w * bpp), []
    for y in range(h):
        ft, line = raw[y * (stride + 1)], bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for i in range(stride):
            a = line[i - bpp] if i >= bpp else 0
            b, c = prev[i], prev[i - bpp] if i >= bpp else 0
            pr = a if ft == 1 else b if ft == 2 else (a + b) // 2 if ft == 3 else 0
            if ft == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                pr = a if pa <= pb and pa <= pc else b if pb <= pc else c
            line[i] = (line[i] + pr) & 0xFF
        prev = line
        px = []
        for x in range(w):
            v = line[x * bpp:x * bpp + bpp]
            if ctype == 3:
                v = pal[v[0]]
            px.append(v[0] if ctype in (0, 4) else (299 * v[0] + 587 * v[1] + 114 * v[2]) // 1000)
        rows.append(px)
    return rows


def gfx_extract():
    for path, name, cols, layout in gfx_entries():
        wr(f"assets/gfx/{name}.png", png_write(frames_to_rows(rd(path), cols, layout)))


def gfx_build():
    out = {}
    for path, name, cols, layout in gfx_entries():
        size, order = LAYOUTS[layout]
        n = len(rd(path)) // (16 * len(order))
        png = f"assets/gfx/{name}.png"
        img = png_read(rd(png), png)
        if len(img[0]) != cols * size or len(img) < (n + cols - 1) // cols * size:
            raise SystemExit(f"{png}: expected {cols * size} pixels wide and {(n + cols - 1) // cols * size} high")
        out[path] = rows_to_frames(img, cols, n, layout)
    return out


# ---------- main ----------
def build_all():
    out = {}
    text_build(out)      # the talk text fills the length-table pieces after the tables
    maps_build(out)
    out.update(gfx_build())
    return out


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "build"
    if not os.path.isdir(os.path.join(ROOT, "assets", "text")) and cmd != "extract":
        sys.exit("no assets/text: run `make assets` first")
    if cmd == "extract":
        maps_extract()
        text_extract()
        gfx_extract()
    elif cmd == "build":
        n = sum(wr(p, d) for p, d in build_all().items())
        print(f"assets: {n} piece(s) rebuilt" if n else "assets: up to date")
    elif cmd == "check":
        want = {}
        for ln in open(os.path.join(ROOT, "assets.txt"), encoding="utf-8"):
            if not ln.startswith("#") and ln.strip():
                p, _, _, sha = ln.split()
                want[p] = sha
        bad = [p for p, d in build_all().items() if hashlib.sha1(d).hexdigest() != want.get(p)]
        print("check: the editable assets rebuild every piece byte for byte" if not bad else f"differ: {bad}")
        sys.exit(1 if bad else 0)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
