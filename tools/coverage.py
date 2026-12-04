#!/usr/bin/env python3
"""Runtime coverage: play Runes of Virtue headless in tools/emu.py and record which ROM bytes run as code.

    python3 tools/coverage.py [--areas all|18,19,...] [--walk FRAMES] [--seed N]

Route: title, champion select (Shamino), initials, intro text, the overworld. From there, for every area id in both
area sets (flag $D13E = 0: $00-$55, flag 1: $00-$65), the overworld's first warp (the castle door north of the start
cell) is pointed at that area (RAM $C561, the warp list at $C560 holds 16 (cell, area) pairs; the method comes from
the RoV DX notes) and the player walks into it, then wanders with random buttons for --walk frames.

Writes coverage.csv (bank,addr of every executed instruction start in ROM, committed: addresses only, no game data)
and build/reads.tsv (ROM bytes read as data, bank addr, compressed into ranges). gb_dis.py uses coverage.csv as seeds.
"""
import argparse, copy, multiprocessing, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from emu import GB, BTN

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INTRO = [(700, None), (60, "start"), (120, None), (60, "start"), (120, None), (60, "a"), (120, None),
         (60, "start"), (300, None), (60, "start"), (300, None), (60, "a"), (300, None)]


def play(gb, steps):
    for n, b in steps:
        for i in range(n):
            gb.joy = BTN[b] if b and i < 6 else 0
            gb.run_frame()


def wander(gb, frames, rng):
    keys = ["up", "down", "left", "right", "up", "down", "left", "right", "a", "b", "start", "select"]
    f = 0
    while f < frames:
        k, n = rng.choice(keys), rng.randint(4, 40)
        for i in range(n):
            gb.joy = BTN[k] if k not in ("start", "select") or i < 4 else 0
            gb.run_frame()
        f += n
        if k in ("start", "select"):        # menus: close them again
            for _ in range(30):
                gb.joy = 0
                gb.run_frame()
            gb.joy = BTN["b"]
            for _ in range(6):
                gb.run_frame()
            f += 36


def visit(start, todo, walk, seed):
    rng = random.Random(seed)
    cov, reads = set(), set()
    for flag, area in todo:
        g = copy.deepcopy(start)
        g.coverage, g.reads = set(), set()
        g.wr(0xC561, area)
        g.wr(0xD13E, flag)
        for _ in range(40):
            g.joy = BTN["up"]
            g.run_frame()
        g.joy = 0
        play(g, [(200, None)])
        got = (g.rd(0xD13E), g.rd(0xD12F))
        try:
            wander(g, walk, rng)
        except RuntimeError as e:                         # an illegal opcode: the game crashed in this area
            print(f"  {flag}/{area:02x}: {e}", flush=True)
        new = len(g.coverage - cov)
        cov |= g.coverage
        reads |= g.reads
        print(f"area {flag}/{area:02x}: arrived in {got[0]}/{got[1]:02x}, +{new} instructions", flush=True)
    return cov, reads


def ranges(cells):
    out = []
    for b, a in sorted(cells):
        if out and out[-1][0] == b and out[-1][2] == a:
            out[-1][2] = a + 1
        else:
            out.append([b, a, a + 1])
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--rom", default=os.path.join(ROOT, "baserom.gb"))
    ap.add_argument("--areas", default="all")
    ap.add_argument("--walk", type=int, default=900)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) - 1))
    a = ap.parse_args()
    rng = random.Random(a.seed)
    gb = GB(open(a.rom, "rb").read())
    gb.coverage, gb.reads = set(), set()
    play(gb, INTRO)
    if gb.rd(0xD12F) != 0x02 or gb.rd(0xC560) != 0x86:
        sys.exit(f"intro did not reach the overworld start (area {gb.rd(0xD12F):02x}, warp {gb.rd(0xC560):02x})")
    start = copy.deepcopy(gb)
    if a.areas == "all":
        todo = [(0, i) for i in range(0x56)] + [(1, i) for i in range(0x66)]
    else:
        todo = [(int(x[0]), int(x[1:], 16)) if len(x) == 3 else (0, int(x, 16)) for x in a.areas.split(",")]
    cov, reads = set(gb.coverage), set(gb.reads)
    chunks = [todo[i::a.jobs] for i in range(a.jobs)]
    with multiprocessing.Pool(a.jobs) as pool:
        for c, r in pool.starmap(visit, [(start, ch, a.walk, a.seed + i) for i, ch in enumerate(chunks)]):
            cov |= c
            reads |= r
    rom_cov = sorted((b, pc) for b, pc in cov if pc < 0x8000)
    with open(os.path.join(ROOT, "coverage.csv"), "w", newline="\n") as f:
        f.write("# bank,addr -- instruction starts executed in tools/emu.py by tools/coverage.py (addresses only)\nbank,addr\n")
        for b, pc in rom_cov:
            f.write(f"{b},{pc:04x}\n")
    os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
    with open(os.path.join(ROOT, "build", "reads.tsv"), "w", newline="\n") as f:
        f.write("bank\tstart\tend\n")
        for b, s, e in ranges(reads):
            f.write(f"{b}\t{s:04x}\t{e:04x}\n")
    print(f"{len(rom_cov)} instruction starts in ROM; {len(reads)} ROM bytes read as data")


if __name__ == "__main__":
    main()
