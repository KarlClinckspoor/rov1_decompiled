#!/usr/bin/env python3
"""Decode the talk texts (people and signs) of Runes of Virtue.

    python3 tools/rov_text.py [--json build/talk.json] [baserom.gb]

Format (docs/FORMATS.md, section 6):
  pointers  4:$69F9, one word per talk id; ids below $12 point into bank 4, the others into bank 6 (from the RoV DX
            notes; the decoded names and texts confirm it). The table ends where the dictionary starts.
  dictionary  right after the pointers: zero-terminated strings for codes $05, $06, ... (" the ", "mushroom", ...)
  record    portrait byte, speaker name (zero-terminated; $9C $8C inside it is kept as a control), then entries:
            key byte (the cell the speaker stands on, $FF = anywhere), control bytes, $01, text, $00.
            Every string's first byte is its key, even one that prints as a character; the header runs up to
            the first $01 in the first 4 bytes, if there is one (a bare $FF key may be followed by the text at
            once). A key followed by $04 starts a progress message: every string after it in the record is one
            of its alternatives and has no key (Lord British's message for each rune recovered)
  text      printable ASCII, '|' = apostrophe, codes $05+ = dictionary words, other bytes below $20 or $80 and up
            are controls (shown as {xx})
"""
import argparse, json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABLE = 0x69F9


def off(bank, addr):
    return addr if addr < 0x4000 else bank * 0x4000 + addr - 0x4000


def load(rom):
    ptrs, a = [], TABLE
    # the dictionary begins with " the "; the table runs up to it
    dict_at = rom.index(b" the \x00mushroom\x00", off(4, TABLE)) - 4 * 0x4000 + 0x4000
    while a < dict_at:
        ptrs.append(rom[off(4, a)] | rom[off(4, a) + 1] << 8)
        a += 2
    words, o = [], off(4, dict_at)
    for _ in range(64):
        e = rom.index(b"\x00", o)
        words.append(rom[o:e].decode("latin-1"))
        o = e + 1
        if rom[o] < 0x20:          # a record starts with a portrait byte, not a letter: the dictionary has ended
            break
    return ptrs, words, dict_at


def text(raw, words):
    s = []
    for c in raw:
        if 5 <= c < 5 + len(words):
            s.append(words[c - 5])
        elif c == ord("|"):
            s.append("'")
        elif 0x20 <= c < 0x7F:
            s.append(chr(c))
        else:
            s.append("{%02x}" % c)
    return "".join(s)


def records(rom):
    ptrs, words, dict_at = load(rom)
    # a record starts where a pointer points and a zero byte (or the dictionary) comes before it: ids $19 and $1B
    # point into the middle of other strings and are unused
    first = {4: min(ptrs[:0x12]), 6: 0x7B2A}   # bank 6's records follow the two-player length table (FORMATS.md 1)
    starts = sorted({(b, p) for i, p in enumerate(ptrs) for b in [4 if i < 0x12 else 6]
                     if p == first[b] or (p > first[b] and rom[off(b, p) - 1] == 0)})
    out = []
    for i, p in enumerate(ptrs):
        bank = 4 if i < 0x12 else 6
        if (bank, p) not in starts:
            out.append({"id": i, "bank": bank, "addr": p, "unused": True, "portrait": None, "name": "", "entries": []})
            continue
        o = off(bank, p)
        later = [off(b, q) for b, q in starts if b == bank and q > p]
        end = min(later) if later else off(bank, 0x8000)
        portrait = rom[o]
        e = rom.index(b"\x00", o + 1)
        name = text(rom[o + 1:e], words).replace("{9c}{8c}", " ")
        o = e + 1
        entries = []
        while o < end:
            e = rom.find(b"\x00", o, end)
            if e < 0:
                break
            raw = rom[o:e]
            k = raw.find(b"\x01", 1, 4)       # a header: key and control bytes, then $01 (the key itself may be $01)
            if any(x["header"] and x["header"][1:2] == [4] for x in entries):
                head, body = None, raw           # an alternative of the progress message before (no key)
            elif k >= 0:
                head, body = list(raw[:k]), raw[k + 1:]
            else:                                # a key with no controls: the text follows at once
                head, body = list(raw[:1]), raw[1:]
            entries.append({"header": head, "text": text(body, words)})
            o = e + 1
        out.append({"id": i, "bank": bank, "addr": p, "portrait": portrait, "name": name, "entries": entries})
    return out, words


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom", nargs="?", default=os.path.join(ROOT, "baserom.gb"))
    ap.add_argument("--json")
    a = ap.parse_args()
    rom = open(a.rom, "rb").read()
    recs, words = records(rom)
    print(f"{len(recs)} talk records, {len(words)} dictionary words: {words}")
    for r in recs:
        if r.get("unused"):
            print(f"{r['id']:02x} {r['bank']}:{r['addr']:04x} unused (points into the middle of another string)")
            continue
        print(f"{r['id']:02x} {r['bank']}:{r['addr']:04x} portrait {r['portrait']:02x} {r['name']!r}: {len(r['entries'])} entries")
        for e in r["entries"][:4]:
            h = "  +" if e["header"] is None else "[" + " ".join("%02x" % c for c in e["header"]) + "]"
            print(f"     {h} {e['text'][:110]}")
    if a.json:
        json.dump(recs, open(a.json, "w"), indent=1)


if __name__ == "__main__":
    main()
