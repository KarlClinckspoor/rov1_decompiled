#!/usr/bin/env python3
"""Validate and merge the naming lanes' proposals into labels.csv (PLAN-NAMING.md Phase B integration).

    python3 -I tools/merge_names.py            # report: per-lane counts, conflicts, invalid rows
    python3 -I tools/merge_names.py --apply    # append the valid, unconflicted rows to labels.csv

Checks each proposed row: the address is a routine start, a tracer local label or a data target; the name is
unused (labels.csv and the other proposals); the name is not a guess (Unk/Maybe); the comment is non-empty.
Rows two lanes propose for the same address are reported as conflicts and NOT applied: the integrator decides.
After --apply: regenerate (gb_dis.py --write), make compare, make check, progress.py.
"""
import argparse, csv, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gb_dis

ROOT = gb_dis.ROOT


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--lanes", help="comma-separated lane ids to merge (default: all proposed-*.csv); "
                                   "only merge lanes whose agent has completed")
    ap.add_argument("--rom", default=os.path.join(ROOT, "baserom.gb"))
    a = ap.parse_args()
    lanes = set(a.lanes.split(",")) if a.lanes else None
    rom = gb_dis.Rom(a.rom)
    rom.trace()
    starts = {(b, ad) for b, ad, _ in rom.functions()}
    interior = set()
    for b, ad, sz in rom.functions():
        q = ad
        while (b, q) in rom.insns and q < ad + sz:
            interior.add((b, q))
            q += rom.insns[(b, q)][0]
    valid = starts | rom.local | {k for k, v in rom.targets.items() if v == "data"}
    taken = set(rom.names.values())
    rows, problems, by_addr = [], [], {}
    for path in sorted(os.listdir(os.path.join(ROOT, "names"))):
        if not path.startswith("proposed-") or not path.endswith(".csv"):
            continue
        lane = path[len("proposed-"):-len(".csv")]
        if lanes is not None and lane not in lanes:
            continue
        n = 0
        with open(os.path.join(ROOT, "names", path), newline="") as f:
            for r in csv.DictReader(f):
                n += 1
                try:
                    k = (int(r["bank"]), int(r["addr"], 16))
                except (KeyError, ValueError):
                    problems.append(f"{lane}: bad row {r}")
                    continue
                name, comment = (r.get("name") or "").strip(), (r.get("comment") or "").strip()
                if k in rom.names:
                    problems.append(f"{lane}: {k[0]}:{k[1]:04x} is already named {rom.names[k]}")
                elif name.startswith("."):
                    if k not in interior and k not in rom.local:
                        problems.append(f"{lane}: local {name} at {k[0]}:{k[1]:04x} is not inside a routine")
                    elif name in taken:
                        problems.append(f"{lane}: name {name} already used")
                    elif not comment:
                        problems.append(f"{lane}: {k[0]}:{k[1]:04x} {name} has no comment")
                    elif k in by_addr:
                        problems.append(f"conflict: {k[0]}:{k[1]:04x} proposed by {by_addr[k][0]} and {lane}")
                    else:
                        by_addr[k] = (lane, name)
                        rows.append((k, name, comment, lane))
                        taken.add(name)
                elif k not in valid and not (k not in rom.code_bytes
                                             and (k[1] < 0x4000 if k[0] == 0 else 0x4000 <= k[1] < 0x8000)):
                    problems.append(f"{lane}: {k[0]}:{k[1]:04x} is not a routine/local/data label")
                elif name in taken:
                    problems.append(f"{lane}: name {name} already used")
                elif name.startswith(("Unk", "Maybe")) or not name:
                    problems.append(f"{lane}: {name!r} is not a real name")
                elif not comment:
                    problems.append(f"{lane}: {k[0]}:{k[1]:04x} {name} has no comment")
                elif k in by_addr:
                    problems.append(f"conflict: {k[0]}:{k[1]:04x} proposed by {by_addr[k][0]} and {lane}")
                else:
                    by_addr[k] = (lane, name)
                    rows.append((k, name, comment, lane))
                    taken.add(name)
        print(f"{lane}: {n} rows")
    for p in problems:
        print(" ", p)
    print(f"{len(rows)} applicable rows, {len(problems)} problems")
    if a.apply:
        if problems:
            sys.exit("fix the problems first (conflicts: decide which lane's name wins, drop the other row)")
        with open(os.path.join(ROOT, "labels.csv"), "a", newline="") as f:
            for k, name, comment, lane in rows:
                f.write(f"{k[0]},{k[1]:04x},{name},{comment}\n")
        print(f"appended {len(rows)} rows to labels.csv; now: gb_dis.py --write, make compare, make check, progress.py")


if __name__ == "__main__":
    main()
