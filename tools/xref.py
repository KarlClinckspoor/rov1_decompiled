#!/usr/bin/env python3
"""Call graph and RAM cross-reference for the traced disassembly (PLAN-NAMING.md step A1).

    python3 -I tools/xref.py                 # write build/xref.tsv: one row per routine
    python3 -I tools/xref.py 0:064a          # one routine: callers, callees, RAM, and its source lines
    python3 -I tools/xref.py --ram d135      # every routine that reads or writes $D135
    python3 -I tools/xref.py --order         # work order: leaves first, most-called first within that

Uses tools/gb_dis.py's tracer, so the routine list is exactly the global code labels of src/.
RAM accesses are the absolute ones (`ld a, [$d135]`, `ldh [$ff8e], a`); indirect [hl]/[bc]/[de]
accesses are counted but not resolved. IO registers ($ff00-$ff7f) are listed apart from RAM.
"""
import argparse, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gb_dis

ROOT = gb_dis.ROOT
ABS = re.compile(r"\[\$([0-9a-f]{4})\]")
HIGH = re.compile(r"\[\$ff([0-9a-f]{2})\]")


def routine_map(rom):
    """(bank, addr) -> (name, size, insn count) for every global code label, plus addr -> owner."""
    funcs = {}
    for b, a, sz in rom.functions():
        funcs[(b, a)] = [rom.name(b, a), sz, 0]
    owner = {}
    for (b, a), (nm, sz, _) in funcs.items():
        q = a
        while (b, q) in rom.insns and q < a + sz:
            owner[(b, q)] = (b, a)
            funcs[(b, a)][2] += 1
            q += rom.insns[(b, q)][0]
    return funcs, owner


def accesses(rom, owner):
    """Per routine: ram_r, ram_w, io_r, io_w (sets of addresses), indirect count, ROM data refs."""
    acc = {k: dict(rr=set(), rw=set(), ir=set(), iw=set(), ind=0, data=set()) for k in owner.values()}
    for (b, pc), (n, kind, tgt, tb) in rom.insns.items():
        k = owner.get((b, pc))
        if k is None:
            continue
        a = acc[k]
        text = gb_dis.sm83.decode(rom.data, pc, gb_dis.off(b, pc))[1]
        if kind in ("call", "jp", "jpu", "jr", "jru") and tb is not None and (tb, tgt) in acc:
            continue                                    # a branch, not a memory access
        dest = text.split(",")[0]
        for m in ABS.finditer(text):
            v = int(m[1], 16)
            if v < 0xC000:
                continue
            write = m.start() < len(dest)
            if v >= 0xFF00 and v < 0xFF80:
                a["iw" if write else "ir"].add(v)
            elif v >= 0xC000:
                a["rw" if write else "rr"].add(v)
        for m in HIGH.finditer(text):
            v = 0xFF00 + int(m[1], 16)
            write = m.start() < len(dest)
            if v < 0xFF80:
                a["iw" if write else "ir"].add(v)
            else:
                a["rw" if write else "rr"].add(v)
        if re.search(r"\[(hl|bc|de|c)([+-])?\]", text):
            a["ind"] += 1
        op = rom.data[gb_dis.off(b, pc)]
        if op in (0x01, 0x11, 0x21) and tb is not None and (tb, tgt) in rom.targets \
                and rom.targets[(tb, tgt)] == "data":
            a["data"].add((tb, tgt))
    return acc


def edges(rom, owner):
    """callers/callees between routines (calls and tail jumps; internal branches stay inside)."""
    callers = {k: set() for k in owner.values()}
    callees = {k: set() for k in owner.values()}
    for (b, pc), (n, kind, tgt, tb) in rom.insns.items():
        if kind not in ("call", "jp", "jpu", "jr", "jru") or tb is None:
            continue
        src, dst = owner.get((b, pc)), (tb, tgt)
        if src is None or dst not in callees or src == dst:
            continue
        callees[src].add(dst)
        callers[dst].add(src)
    return callers, callees


def fmt_addr(k):
    return f"{k[0]}:{k[1]:04x}"


def fmt_set(s, rom=None):
    return " ".join(sorted(fmt_addr(k) + (f"({rom.name(*k)})" if rom else "") for k in s))


def load(rompath):
    rom = gb_dis.Rom(rompath)
    rom.trace()
    funcs, owner = routine_map(rom)
    acc = accesses(rom, owner)
    callers, callees = edges(rom, owner)
    return rom, funcs, owner, acc, callers, callees


def source_lines(bank, name, addr=None):
    """The routine's lines from src/bank_NN.asm, up to the next global label.
    src/ may still carry the tracer's name for a freshly labelled routine: try both."""
    path = os.path.join(ROOT, "src", f"bank_{bank:02x}.asm")
    names = [name] + ([f"L_{bank:02x}_{addr:04x}"] if addr is not None else [])
    out, on = [], False
    for ln in open(path, encoding="utf-8"):
        if re.match(r"^[A-Za-z_]\w*::", ln):
            if on:
                break
            on = any(ln.startswith(n + "::") for n in names)
        if on:
            out.append(ln.rstrip())
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("target", nargs="?", help="bank:addr of a routine, or --ram ADDR")
    ap.add_argument("--ram", help="hex address: who reads/writes it")
    ap.add_argument("--order", action="store_true", help="work order: leaves first, most-called first")
    ap.add_argument("--rom", default=os.path.join(ROOT, "baserom.gb"))
    a = ap.parse_args()
    rom, funcs, owner, acc, callers, callees = load(a.rom)

    if a.ram:
        v = int(a.ram, 16)
        for k in sorted(funcs):
            r = "R" if v in acc[k]["rr"] or v in acc[k]["ir"] else ""
            w = "W" if v in acc[k]["rw"] or v in acc[k]["iw"] else ""
            if r or w:
                print(f"{fmt_addr(k)} {funcs[k][0]:24s} {r}{w}")
        return

    if a.target:
        b, ad = a.target.split(":")
        k = (int(b), int(ad, 16))
        if k not in funcs:
            sys.exit(f"{a.target} is not a routine start")
        nm, sz, ni = funcs[k]
        print(f"{fmt_addr(k)} {nm}  {sz} bytes, {ni} instructions, "
              f"{'ran in coverage' if any((k[0], x) in rom.cov for x in range(k[1], k[1] + sz)) else 'NOT reached'}")
        print("callers:", fmt_set(callers[k], rom) or "-")
        print("callees:", fmt_set(callees[k], rom) or "-")
        for tag, key in (("RAM read", "rr"), ("RAM write", "rw"), ("IO read", "ir"), ("IO write", "iw")):
            if acc[k][key]:
                print(f"{tag}:", " ".join(f"${v:04x}" for v in sorted(acc[k][key])))
        if acc[k]["ind"]:
            print(f"indirect [hl]/[bc]/[de] accesses: {acc[k]['ind']}")
        if acc[k]["data"]:
            print("ROM data:", fmt_set(acc[k]["data"], rom))
        print()
        print("\n".join(source_lines(k[0], nm, k[1])))
        return

    rows = []
    for k in sorted(funcs):
        nm, sz, ni = funcs[k]
        reached = any((k[0], x) in rom.cov for x in range(k[1], k[1] + sz))
        rows.append((k, nm, sz, ni, reached, callers[k], callees[k], acc[k]))
    if a.order:
        rows.sort(key=lambda r: (len(r[6]) > 0, -len(r[5]), r[0]))
        for k, nm, sz, ni, reached, cr, ce, ac in rows:
            print(f"{fmt_addr(k)} {nm:24s} {ni:4d} insns  callers {len(cr):2d}  callees {len(ce):2d}  "
                  f"{'ran' if reached else 'NOT reached'}")
        return
    os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
    with open(os.path.join(ROOT, "build", "xref.tsv"), "w", newline="\n") as f:
        f.write("bank\taddr\tname\tbytes\tinsns\treached\tcallers\tcallees\tram_r\tram_w\tio_r\tio_w\tindirect\tdata\n")
        for k, nm, sz, ni, reached, cr, ce, ac in rows:
            hexs = lambda s: " ".join(f"{v:04x}" for v in sorted(s))
            f.write(f"{k[0]}\t{k[1]:04x}\t{nm}\t{sz}\t{ni}\t{int(reached)}\t"
                    f"{fmt_set(cr)}\t{fmt_set(ce)}\t{hexs(ac['rr'])}\t{hexs(ac['rw'])}\t"
                    f"{hexs(ac['ir'])}\t{hexs(ac['iw'])}\t{ac['ind']}\t{fmt_set(ac['data'])}\n")
    print(f"wrote build/xref.tsv ({len(rows)} routines)")


if __name__ == "__main__":
    main()
