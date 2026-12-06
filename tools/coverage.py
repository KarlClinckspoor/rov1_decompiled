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


def force_call(g, bank, addr):
    """Call a routine from the main loop's halt (as tools/probe.py --force). The caller keeps playing.
    Used for screens the normal route never reaches (ending, two-player-only screens)."""
    for _ in range(200000):
        g.tick()
        if g.halted:
            break
    g.halted = False
    g.push(g.pc)
    g.pc = addr
    if addr >= 0x4000:
        g.bank = bank


def scenarios(start, walk, seed):
    """States the area walk never reaches: title variants, menus, shops, death, ending, save, two-player.
    Each starts from a copy of the overworld state (or a fresh boot for the title variants)."""
    rng = random.Random(seed + 9000)
    cov = set()
    _play, _wander = globals()["play"], globals()["wander"]   # the safe wrappers below shadow these names

    def play(g, steps):        # a forced state can crash: keep the coverage gathered so far
        try:
            _play(g, steps)
        except RuntimeError as e:
            print(f"  scenario crash: {e}", flush=True)

    def wander(g, frames, rng=rng):
        try:
            _wander(g, frames, rng)
        except RuntimeError as e:
            print(f"  scenario crash: {e}", flush=True)

    # title variants: every champion, every difficulty, initials cycled with a/b/up/down
    for champ in range(4):
        for diff in range(3):
            g = GB(open(os.path.join(ROOT, "baserom.gb"), "rb").read())
            g.coverage = set()
            steps = [(700, None), (60, "start"), (60, None)]
            steps += [(10, "left")] * champ + [(60, None)]
            steps += [(60, "start"), (60, None)]
            steps += [(6, "a"), (6, "b"), (6, "up"), (6, "down"), (60, None)]
            steps += [(60, "start"), (60, None)]
            steps += [(10, "up")] * diff + [(60, None)]
            steps += [(60, "start"), (300, None), (60, "a"), (200, None)]
            play(g, steps)
            cov.update(g.coverage)
            wander(g, 200, rng)
            cov.update(g.coverage)

    g = copy.deepcopy(start)
    # menus: start and select screens, navigated and cancelled
    for btn in ("start", "select"):
        for nav in (("down", "a"), ("up", "a"), ("down", "down", "a"), ("a",), ("b",)):
            g2 = copy.deepcopy(g)
            g2.coverage = set()
            play(g2, [(30, btn), (30, None)])
            for k in nav:
                play(g2, [(6, k), (20, None)])
            play(g2, [(60, None), (6, "b"), (60, None), (6, "b"), (60, None)])
            cov.update(g2.coverage)
    # shops: walk around and talk (a) in every shop area
    for flag, area in ((0, 0x1D), (0, 0x1E), (0, 0x20), (0, 0x21), (1, 0x0F), (1, 0x45)):
        g2 = copy.deepcopy(start)
        g2.coverage = set()
        g2.wr(0xC561, area)
        g2.wr(0xD13E, flag)
        play(g2, [(40, "up"), (200, None)])
        wander(g2, walk, rng)
        cov.update(g2.coverage)
    # death: low HP in a dungeon, wait to be killed, then the death screen and Lord British
    g2 = copy.deepcopy(start)
    g2.coverage = set()
    g2.wr(0xC561, 0x18)
    g2.wr(0xD13E, 0)
    play(g2, [(40, "up"), (200, None)])
    g2.wr(0xD127, 1)
    play(g2, [(2500, None)])
    wander(g2, 600, rng)
    cov.update(g2.coverage)
    # ending: all runes recovered, then the castle; and the ending screen forced directly
    g2 = copy.deepcopy(start)
    g2.coverage = set()
    g2.wr(0xD135, 0xFF)
    g2.wr(0xC561, 0x00)
    play(g2, [(40, "up"), (200, None)])
    wander(g2, walk, rng)
    cov.update(g2.coverage)
    g2 = copy.deepcopy(start)
    g2.coverage = set()
    force_call(g2, 7, 0x4A2A)
    wander(g2, 900, rng)
    cov.update(g2.coverage)
    # two-player: the link handshake needs real-hardware timing jitter (see docs/HANDOFF.md), so force the
    # negotiated state: wTwoPlayer=$80, role $C510=$81 (master), then enter the two-player main loop
    g2 = copy.deepcopy(start)
    g2.coverage = set()
    g2.wr(0xC511, 0x80)
    g2.wr(0xC510, 0x81)
    g2.wr(0xC7EA, 0x80)
    force_call(g2, 1, 0x4000)
    wander(g2, 1500, rng)
    cov.update(g2.coverage)
    g2 = copy.deepcopy(start)
    g2.coverage = set()
    g2.wr(0xC511, 0x80)
    g2.wr(0xC510, 0x80)
    force_call(g2, 0, 0x14BD)
    wander(g2, 600, rng)
    cov.update(g2.coverage)
    return cov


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
    ap.add_argument("--scenarios", action="store_true",
                    help="also play the title variants, menus, shops, death, ending and forced two-player states")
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
    if a.scenarios:
        n0 = len(cov)
        cov |= scenarios(start, a.walk, a.seed)
        print(f"scenarios: +{len(cov) - n0} instruction starts")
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
