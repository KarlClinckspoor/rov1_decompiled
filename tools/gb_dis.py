#!/usr/bin/env python3
"""Trace-disassemble Runes of Virtue into RGBDS source and prove the source reproduces the ROM.

    python3 tools/gb_dis.py [--rom baserom.gb] [--check] [--write]

--check  emit the source in memory and assemble it again with the in-repo encoder (tools/sm83.py); every byte must match
--write  also write src/bank_NN.asm, assets/ (data regions, extracted from your ROM, git-ignored) and build/ reports

Code is found by recursive descent from the reset and interrupt vectors, the entry point and seeds.csv, following every
jump, call and recognised jump table. Bytes not reached as code are emitted as INCBIN of the user's own ROM.

Banks: MBC2, 8 banks. The game selects a bank with `ld a, N` / `ld [$2100], a`, written inline, so the tracer follows
which bank is mapped along each path. Code in bank N that jumps or calls $4000-$7fff stays in bank N; code in bank 0
goes to the bank it last selected, or, if that is unknown, to the one bank where the target decodes as a routine
(otherwise it stays a number and is listed in build/cross_bank_unresolved.tsv).

Inputs (all optional, '#' lines are comments):
  labels.csv   bank,addr,name,comment   names (addr = CPU address in hex)
  seeds.csv    bank,addr,comment        extra code entry points
  ptables.csv  bank,addr,count,target_bank,kind,comment   tables of 16-bit pointers (kind = code or data)
  nocode.csv   bank,addr,comment        addresses never to treat as code
  bcptrs.csv   bank,addr                `ld bc, imm16` values that are pointers (BC is usually a length)
  data.csv     bank,start,end,comment     known data (graphics, tables): the table and orphan heuristics skip it
  refs.csv     bank,addr,target_bank,base,comment   overrides for the `ld rr, imm16` at bank:addr: target_bank
                                        '-' = a plain value, not a pointer; with base, the operand is written
                                        `Label(base) + offset`, so it doesn't split the data at base
  coverage.csv bank,addr                instruction starts executed at run time (tools/coverage.py): traced first,
                                        and they settle which bank a bank-0 call into $4000+ reaches

Design follows tools/gb_dis.py of Painter Momopie (https://github.com/Tenome/Painter-Momopi-Decompilation, MIT,
Copyright (c) 2026 Michael), rewritten for this ROM. See tools/THIRD_PARTY.md.
"""
import argparse, csv, hashlib, os, re, shutil, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sm83

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BANK = 0x4000
SHA1 = "8d911cbbc6bd1518a85282def7f01d3add16e596"
VECTORS = [0x00, 0x40, 0x48, 0x50, 0x58, 0x60, 0x100]   # rst $08-$38 hold $ff: the game never uses rst
CODE_BANKS = {0, 1, 2, 3, 7}                             # banks searched for routines nothing calls directly
BRANCH = ("jr", "jru", "jp", "jpu", "call")
TERM = ("retu", "jpu", "jru", "jpind")
MEMCPY_HELPERS = {0x01A0, 0x01A9}                        # take a data pointer in HL/DE


def off(bank, addr):
    return addr if addr < BANK else bank * BANK + (addr - BANK)


def read_csv(name):
    path = os.path.join(ROOT, name)
    rows = []
    if os.path.exists(path):
        for r in csv.reader(l for l in open(path, encoding="utf-8") if l.strip() and not l.startswith("#")):
            if r and r[0] != "bank":
                rows.append([x.strip() for x in r])
    return rows


class Rom:
    def __init__(self, path):
        self.data = open(path, "rb").read()
        if hashlib.sha1(self.data).hexdigest() != SHA1:
            raise SystemExit(f"{path} is not Ultima - Runes of Virtue (USA), SHA-1 {SHA1}")
        self.nbanks = len(self.data) // BANK
        self.names, self.comments = {}, {}
        for r in read_csv("labels.csv"):
            k = (int(r[0]), int(r[1], 16))
            if r[2] in self.names.values():
                raise SystemExit(f"labels.csv: the name {r[2]} is used twice")
            self.names[k] = r[2]
            if len(r) > 3 and r[3]:
                self.comments[k] = r[3]
        self.seeds = [(int(r[0]), int(r[1], 16)) for r in read_csv("seeds.csv")]
        self.cov = {(int(r[0]), int(r[1], 16)) for r in read_csv("coverage.csv")}   # executed in tools/emu.py
        self.nocode = {(int(r[0]), int(r[1], 16)) for r in read_csv("nocode.csv")}
        self.bcptrs = {(int(r[0]), int(r[1], 16)) for r in read_csv("bcptrs.csv")}
        self.refs = {(int(r[0]), int(r[1], 16)): (None if r[2] == "-" else int(r[2]),
                                                   int(r[3], 16) if len(r) > 3 and r[3] else None)
                     for r in read_csv("refs.csv")}
        self.data_ranges = [(int(r[0]), int(r[1], 16), int(r[2], 16)) for r in read_csv("data.csv")]
        self.ptables = [(int(r[0]), int(r[1], 16), int(r[2]), int(r[3]), r[4]) for r in read_csv("ptables.csv")]
        self.consts = {}
        for inc in ("hardware.inc", "constants.inc"):
            p = os.path.join(ROOT, "src", inc)
            if os.path.exists(p):
                for ln in open(p, encoding="utf-8"):
                    m = re.match(r"\s*DEF\s+(\w+)\s+EQU\s+\$([0-9a-fA-F]+)", ln)
                    if m:
                        self.consts[m[1]] = int(m[2], 16)
        self.by_value = {}
        for k, v in self.consts.items():
            self.by_value.setdefault(v, k)
        self.insns = {}       # (bank, pc) -> (length, kind, target, target_bank)
        self.code_bytes = set()
        self.targets = {}     # (bank, addr) -> 'code' | 'data'
        self.dwords = {}      # (bank, addr) -> (target_bank, target): table words
        self.unresolved = {}  # target -> set of (bank, pc) that reach it from bank 0 with the bank unknown
        self.assets = {}

    # ---------- tracing ----------
    def word(self, b, a):
        o = off(b, a)
        return self.data[o] | self.data[o + 1] << 8

    def resolve(self, b, t, mapped):
        """Bank of the code or data at CPU address t, seen from code in bank b with `mapped` selected (None = unknown)."""
        if t < BANK:
            return 0
        if t >= 0x8000:
            return None
        if b != 0:
            return b
        return mapped

    def run(self, work):
        while work:
            bank, pc, mapped = work.pop()
            la = None                     # value of the last `ld a, n8`, if it was the previous instruction
            while 0 <= pc < 0x8000:
                b = 0 if pc < BANK else bank
                if b != 0:
                    mapped = b
                key = (b, pc)
                if key in self.insns or key in self.nocode and key not in self.targets:
                    break
                o = off(b, pc)
                if o >= len(self.data) or self.data[o] == 0xFF:   # $ff is padding, never rst $38
                    break
                n, text, kind, tgt = sm83.decode(self.data, pc, o)
                if text is None or any((b, pc + i) in self.code_bytes for i in range(n)):
                    break
                tb = None
                op = self.data[o]
                if kind in BRANCH and tgt is not None:
                    tb = self.resolve(b, tgt, mapped)
                    if tb is not None:
                        self.targets[(tb, tgt)] = "code"
                        work.append((tb, tgt, mapped))
                    elif tgt < 0x8000:
                        self.unresolved.setdefault(tgt, set()).add(key)
                elif op in (0x01, 0x11, 0x21):
                    v = self.data[o + 1] | self.data[o + 2] << 8
                    tgt, tb = v, self.resolve(b, v, mapped)
                    if key in self.refs:
                        tb = self.refs[key][0]
                self.insns[key] = (n, kind, tgt, tb)
                self.code_bytes.update((b, pc + i) for i in range(n))
                if op == 0xEA and self.data[o + 1] == 0x00 and self.data[o + 2] == 0x21:
                    mapped = la                                  # ld [$2100], a
                la = self.data[o + 1] if op == 0x3E else None
                if kind in TERM:
                    break
                pc += n

    def plausible(self, b, start):
        """Does untraced data at (b, start) look like a routine: 3+ clean instructions ending in ret/jp/jr?"""
        if (b, start) in self.nocode:
            return False
        pc, o, count, nops = start, off(b, start), 0, 0
        while count < 80:
            if (b, pc) in self.insns:
                return count >= 3
            if o + 3 > len(self.data) or (b, pc) in self.code_bytes or self.data[o] == 0xFF:
                return False
            n, text, kind, tg = sm83.decode(self.data, pc, o)
            op = self.data[o]
            if text is None or kind == "rst" or op in (0x10, 0x08):  # no rst, stop or ld [a16], sp in this game
                return False
            nops = nops + 1 if op == 0 else 0
            if nops > 1 or count == 0 and op == 0:
                return False
            w = self.data[o + 1] | self.data[o + 2] << 8
            if op == 0xEA and w < 0x8000 and w != 0x2100:               # stores only go to RAM or the bank register
                return False
            if kind in BRANCH:
                if tg >= 0x8000 or tg < 0x150 and tg not in VECTORS:
                    return False
                tb = 0 if tg < BANK else b
                if tb == b or tb == 0:
                    if (tb, tg) in self.code_bytes and (tb, tg) not in self.insns:
                        return False
            pc += n
            o += n
            count += 1
            if kind in TERM:
                return count >= 3
        return False

    def try_run(self, b, a, mapped=None):
        """Trace (b, a); keep it only if every new branch lands on an instruction start."""
        snap = (dict(self.insns), set(self.code_bytes), dict(self.targets), dict(self.dwords),
                {k: set(v) for k, v in self.unresolved.items()})
        self.targets[(b, a)] = "code"
        self.run([(b, a, mapped)])
        for key in set(self.insns) - set(snap[0]):
            n, kind, tg, tb = self.insns[key]
            if kind in BRANCH:
                if tg >= 0x8000 or tg < 0x150 and tg not in VECTORS:
                    return self.rollback(snap)
                if tb is not None and (tb, tg) not in self.insns:
                    return self.rollback(snap)
        return True

    def rollback(self, snap):
        self.insns, self.code_bytes, self.targets, self.dwords, self.unresolved = snap
        return False

    def guess_bank(self, t):
        ok = [b for b in range(1, self.nbanks) if self.decodes_to_end(b, t)]
        return ok[0] if len(ok) == 1 else None

    def decodes_to_end(self, b, t):
        pc, o = t, off(b, t)
        for _ in range(32):
            if o + 3 > len(self.data) or self.data[o] == 0xFF:
                return False
            n, text, kind, tg = sm83.decode(self.data, pc, o)
            if text is None or kind == "rst":
                return False
            if kind in TERM:
                return True
            pc += n
            o += n
        return False

    def cov_banks(self):
        """Bank-0 branches into $4000+ whose bank is unknown: if the target ran in exactly one bank, it is that bank."""
        for key, (n, kind, tgt, tb) in list(self.insns.items()):
            if key[0] == 0 and tb is None and tgt is not None and BANK <= tgt < 0x8000 and kind in BRANCH:
                hit = [b for b in range(1, self.nbanks) if (b, tgt) in self.cov]
                if len(hit) == 1:
                    self.insns[key] = (n, kind, tgt, hit[0])
                    self.targets[(hit[0], tgt)] = "code"
                    self.unresolved.get(tgt, set()).discard(key)

    def resolve_cross(self):
        """Bank-0 calls into $4000+ with the bank unknown: take the one bank where the target decodes as a routine."""
        found = 0
        for t in sorted(self.unresolved):
            b = self.guess_bank(t)
            if b is None or (b, t) in self.insns:
                continue
            if (b, t) not in self.code_bytes and self.try_run(b, t, b):
                found += 1
        return found

    def orphan_scan(self):
        """Routines nothing calls directly: code that starts right after a terminator in a code bank."""
        cands = set()
        for (b, pc), (n, kind, tgt, tb) in self.insns.items():
            if kind in TERM and (b, pc + n) not in self.code_bytes:
                cands.add((b, pc + n))
        for (b, a) in self.dwords:
            if (b, a + 2) not in self.code_bytes:
                cands.add((b, a + 2))
        # coverage can trace an orphan before this scan runs (dispatch-table entries, jp hl): its start
        # then sits in code_bytes already, so find executed starts whose predecessor is a terminator
        for (b, a) in self.cov:
            if (b, a) in self.targets or (b, a) not in self.insns:
                continue
            for n in (1, 2, 3):
                p = self.insns.get((b, a - n))
                if p and p[0] == n and p[1] in TERM:
                    cands.add((b, a))
                    break
        found = 0
        for b, a in sorted(cands):
            if b not in CODE_BANKS or not ((a < BANK) if b == 0 else (BANK <= a < 2 * BANK)) or self.known_data(b, a):
                continue
            if (b, a) in self.insns:                      # already traced: an executed post-terminator start
                self.targets[(b, a)] = "code"
                found += 1
            elif self.plausible(b, a) and self.try_run(b, a):
                found += 1
        return found

    def known_data(self, b, a):
        return any(b == db and s <= a < e for db, s, e in self.data_ranges)

    def table_scan(self):
        """Runs of 3+ words that all point at code in the same bank: jump tables (dispatched through jp hl)."""
        found = 0
        for b in sorted(CODE_BANKS):
            lo, hi = (0x150, BANK) if b == 0 else (BANK, 2 * BANK)
            a = lo
            while a + 1 < hi:
                if (b, a) in self.code_bytes or (b, a + 1) in self.code_bytes or self.known_data(b, a):
                    a += 1
                    continue
                chain, q = [], a
                while q + 1 < hi and (b, q) not in self.code_bytes and (b, q + 1) not in self.code_bytes:
                    t = self.word(b, q)
                    tb = 0 if t < BANK else b
                    if not (0x150 <= t < (BANK if b == 0 else 0x8000)):
                        break
                    if (tb, t) in self.insns and self.targets.get((tb, t)) == "code":
                        chain.append((q, tb, t))
                    elif (tb, t) not in self.code_bytes and self.plausible(tb, t):
                        chain.append((q, tb, t))
                    else:
                        break
                    q += 2
                known = sum(1 for _, tb, t in chain if (tb, t) in self.insns)
                if len(chain) >= 3 and len({t for _, _, t in chain}) >= 3 and known >= 1:
                    snap = (dict(self.insns), set(self.code_bytes), dict(self.targets), dict(self.dwords),
                            {k: set(v) for k, v in self.unresolved.items()})
                    if all((tb, t) in self.insns or self.try_run(tb, t, b if b else None) for _, tb, t in chain):
                        for q2, tb, t in chain:
                            self.dwords[(b, q2)] = (tb, t)
                            self.code_bytes.update({(b, q2), (b, q2 + 1)})
                            self.targets[(tb, t)] = "code"
                        found += 1
                        a = chain[-1][0] + 2
                        continue
                    self.rollback(snap)
                a += 1
        return found

    def pointer_tables(self):
        for b, a, n, tbank, kind in self.ptables:
            for i in range(n):
                q = a + 2 * i
                t = self.word(b, q)
                tb = 0 if t < BANK else (tbank or b)
                self.dwords[(b, q)] = (tb, t) if t < 0x8000 else (None, t)
                self.code_bytes.update({(b, q), (b, q + 1)})
                if t < 0x8000:
                    if kind == "code":
                        self.seeds.append((tb, t))
                    elif (tb, t) not in self.code_bytes:
                        self.targets.setdefault((tb, t), "data")

    def data_labels(self):
        """Label ROM data that code loads with `ld de/hl, imm16` (and `ld bc` when listed in bcptrs.csv)."""
        for (b, pc), (n, kind, tgt, tb) in sorted(self.insns.items()):
            op = self.data[off(b, pc)]
            if op not in (0x01, 0x11, 0x21) or tb is None or not (0x150 <= tgt < 0x8000):
                continue
            if op == 0x01 and (tb, tgt) not in self.bcptrs:
                continue
            if (b, pc) in self.refs and self.refs[(b, pc)][1] is not None:
                continue
            if (tb, tgt) in self.code_bytes or (tb, tgt) in self.targets:
                continue
            self.targets[(tb, tgt)] = "data"

    def trace(self):
        self.pointer_tables()
        for b, a in self.seeds:
            self.targets[(b, a)] = "code"
        self.run([(b, a, b or None) for b, a in sorted(self.cov, reverse=True)])   # what really ran comes first
        self.run([(0, v, None) for v in VECTORS] + [(b, a, b or None) for b, a in self.seeds])
        self.cov_banks()
        while self.resolve_cross() or self.orphan_scan() or self.table_scan():
            pass
        self.data_labels()
        for k in [(0, v) for v in VECTORS] + [(b, 0 if b == 0 else BANK) for b in range(self.nbanks)]:
            if k not in self.targets:                    # every routine scope needs a global label above it
                self.targets[k] = "code" if k in self.insns else "data"
        self.classify_labels()

    # ---------- labels ----------
    def classify_labels(self):
        """Branch targets used only from inside one routine become RGBDS local labels (.L_bb_aaaa)."""
        roots = set(self.names) | set(self.seeds) | {(0, v) for v in VECTORS}
        roots |= {v for v in self.dwords.values() if v[0] is not None}
        branch = {}
        for (b, pc), (n, kind, tgt, tb) in self.insns.items():
            if tb is None:
                continue
            if kind == "call" or kind not in BRANCH:
                roots.add((tb, tgt))
            elif tb != b:
                roots.add((tb, tgt))
            else:
                branch.setdefault((tb, tgt), []).append((b, pc))
        cands = {k for k, v in self.targets.items() if v == "code" and k in self.insns}
        glob = {k for k in cands if k in roots or k not in branch}
        glob |= {k for k, v in self.targets.items() if v == "data"} | set(self.names)
        glob |= {(b, 0 if b == 0 else BANK) for b in range(self.nbanks)}
        changed = True
        while changed:
            changed = False
            by_bank = {}
            for (b, a) in glob:
                if self.names.get((b, a), "").startswith("."):
                    continue                    # a named local label does not split its routine's scope
                by_bank.setdefault(b, []).append(a)
            for v in by_bank.values():
                v.sort()
            import bisect
            def owner(b, x):
                lst = by_bank[b]
                i = bisect.bisect_right(lst, x)
                return lst[i - 1] if i else -1
            for k in sorted(cands - glob):
                if any(owner(b, pc) != owner(k[0], k[1]) for (b, pc) in branch.get(k, [])):
                    glob.add(k)
                    changed = True
        self.local = cands - glob

    def name(self, b, a):
        if (b, a) in self.names:
            return self.names[(b, a)]
        if (b, a) in self.local:
            return f".L_{b:02x}_{a:04x}"
        return f"{'D' if self.targets.get((b, a)) == 'data' else 'L'}_{b:02x}_{a:04x}"

    def ref(self, tb, t):
        if tb is None or t >= 0x8000 or ((tb, t) not in self.targets and (tb, t) not in self.names):
            return f"${t:04x}"
        nm = self.name(tb, t)
        if nm.startswith("."):
            # RGBDS local labels belong to the preceding global label: qualify cross-scope references
            ow = self._local_owner.get((tb, t))
            if ow is not None and ow != self._cur_scope:
                return f"{ow}.{nm[1:]}"
        return nm

    # ---------- output ----------
    def emit(self, bank):
        base, start = bank * BANK, (0 if bank == 0 else BANK)
        end = start + BANK
        self._local_owner, self._cur_scope = {}, ""
        scope = ""
        for pc in range(start, end):
            k = (bank, pc)
            if (k in self.names or k in self.targets) and (
                    k in self.insns or k in self.dwords or k not in self.code_bytes):
                nm = self.name(bank, pc)
                if nm.startswith("."):
                    self._local_owner[(bank, pc)] = scope
                else:
                    scope = nm
        out = ['INCLUDE "src/hardware.inc"', 'INCLUDE "src/constants.inc"', ""]
        out.append('SECTION "bank00", ROM0[$0000]' if bank == 0 else f'SECTION "bank{bank:02x}", ROMX[$4000], BANK[{bank}]')
        out.append("")
        visited = set()
        pc = start
        while pc < end:
            key = (bank, pc)
            if key in self.names or key in self.targets:
                visited.add(key)
                nm = self.name(bank, pc)
                cm = f"  ; {self.comments[key]}" if key in self.comments else ""
                out.append(f"{nm}:{cm}" if nm.startswith(".") else f"{nm}::{cm}")
                if not nm.startswith("."):
                    self._cur_scope = nm
            if key in self.dwords:
                tb, t = self.dwords[key]
                out.append("    dw " + self.ref(tb, t))
                pc += 2
                continue
            if key in self.insns:
                n, kind, tgt, tb = self.insns[key]
                o = base + pc - start
                op = self.data[o]
                _, text, _, _ = sm83.decode(self.data, pc, o, (lambda t: self.ref(tb, t)) if kind in BRANCH else None)
                if op in (0x01, 0x11, 0x21) and tgt is not None and tgt >= 0xC000 and tgt in self.by_value:
                    text = text.rsplit("$", 1)[0] + self.by_value[tgt]       # RAM address loaded as a pointer
                elif op in (0x01, 0x11, 0x21) and key in self.refs and self.refs[key][1] is not None:
                    bs = self.refs[key][1]
                    text = text.rsplit("$", 1)[0] + f"{self.name(tb, bs)} + ${tgt - bs:04x}"
                elif op in (0x01, 0x11, 0x21) and tb is not None:
                    if op != 0x01 or (tb, tgt) in self.bcptrs:
                        if self.targets.get((tb, tgt)) == "data" or (tb, tgt) in self.names:
                            text = text.rsplit("$", 1)[0] + self.ref(tb, tgt)
                if kind not in BRANCH:       # memory operands get register / variable names
                    text = re.sub(r"\[\$([0-9a-f]{4})\]",
                                  lambda m: "[" + self.by_value.get(int(m[1], 16), m[0][1:-1]) + "]", text)
                out.append("    " + text)
                pc += n
                continue
            q = pc + 1
            while (q < end and (bank, q) not in self.insns and (bank, q) not in self.targets
                   and (bank, q) not in self.names and (bank, q) not in self.dwords):
                q += 1
            tag = self.names.get((bank, pc))
            path = f"assets/bank_{bank:02x}/{pc:04x}" + (f"_{tag}" if tag else "") + ".bin"
            self.assets[path] = self.data[base + pc - start:base + q - start]
            out.append(f'    INCBIN "{path}"')
            pc = q
        for (b, a), nm in sorted(self.names.items()):
            if b == bank and (b, a) not in visited:
                print(f"WARNING: label {nm} at {b}:{a:04x} is not at an emitted address (mid-instruction?)",
                      file=sys.stderr)
        return "\n".join(out) + "\n"

    def functions(self):
        starts = sorted(k for k, v in self.targets.items() if v == "code" and k in self.insns and k not in self.local
                        and not self.names.get(k, "").startswith("."))   # named local labels are not routines
        res = []
        for i, (b, a) in enumerate(starts):
            nxt = starts[i + 1][1] if i + 1 < len(starts) and starts[i + 1][0] == b else 1 << 20
            q = a
            while (b, q) in self.insns and q < nxt:
                q += self.insns[(b, q)][0]
            res.append((b, a, q - a))
        return res


# ---------- round trip with the in-repo encoder ----------
def assemble(rom, sources):
    consts = rom.consts
    labels = {}

    def unname(s):
        s = re.sub(r"\[([A-Za-z_]\w*)\]", lambda m: f"[${consts[m[1]]:04x}]" if m[1] in consts else m[0], s)
        return re.sub(r", ([a-z]\w*)$", lambda m: f", ${consts[m[1]]:04x}" if m[1] in consts else m[0], s)

    def lookup(t):
        if " + " in t:
            a, b = t.split(" + ")
            return lookup(a) + lookup(b)
        if t.startswith("$"):
            return int(t[1:], 16)
        return labels[t]

    def lines(bank):
        scope = ""
        for ln in sources[bank].splitlines():
            s = ln.split(";")[0].rstrip()
            if not s or s.startswith(("SECTION", "INCLUDE")):
                continue
            yield s

    def full(name, scope):
        return scope + name if name.startswith(".") else name

    for bank in range(rom.nbanks):
        pc, scope = (0 if bank == 0 else BANK), ""
        for s in lines(bank):
            if s.endswith(":"):
                nm = s.rstrip(":")
                if not nm.startswith("."):
                    scope = nm
                labels[full(nm, scope)] = pc
            elif s.startswith("    dw "):
                pc += 2
            elif s.startswith("    INCBIN"):
                pc += len(rom.assets[s.split('"')[1]])
            else:
                pc += len(sm83.encode(unname(s.strip()), pc, lambda t: 0))
    built = []
    for bank in range(rom.nbanks):
        pc, scope, out = (0 if bank == 0 else BANK), "", bytearray()
        for s in lines(bank):
            if s.endswith(":"):
                nm = s.rstrip(":")
                if not nm.startswith("."):
                    scope = nm
                continue
            res = lambda t, sc=scope: lookup(full(t, sc))
            if s.startswith("    dw "):
                t = res(s[7:].strip())
                v = bytes([t & 0xFF, t >> 8])
            elif s.startswith("    INCBIN"):
                v = rom.assets[s.split('"')[1]]
            else:
                v = sm83.encode(unname(s.strip()), pc, res)
            out += v
            pc += len(v)
        built.append(bytes(out))
    return built


def roundtrip(rom, sources):
    ok = True
    for bank, out in enumerate(assemble(rom, sources)):
        want = rom.data[bank * BANK:(bank + 1) * BANK]
        if out != want:
            ok = False
            i = next((i for i, (x, y) in enumerate(zip(out, want)) if x != y), min(len(out), len(want)))
            print(f"bank {bank}: MISMATCH at +{i:#x} (length {len(out)} vs {len(want)})")
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--rom", default=os.path.join(ROOT, "baserom.gb"))
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    rom = Rom(a.rom)
    rom.trace()
    src = [rom.emit(b) for b in range(rom.nbanks)]
    code = len(rom.code_bytes)
    per = {b: sum(1 for (bb, _) in rom.code_bytes if bb == b) for b in range(rom.nbanks)}
    unres = sorted(t for t, v in rom.unresolved.items() if v and not any((b, t) in rom.insns for b in range(1, rom.nbanks)))
    missed = sorted(k for k in rom.cov if k not in rom.insns)
    if missed:
        print(f"WARNING: {len(missed)} executed instruction starts are not code in the output, e.g. "
              + " ".join(f"{b}:{a:04x}" for b, a in missed[:8]))
    print(f"{code} of {len(rom.data)} bytes traced as code or tables ({100 * code / len(rom.data):.1f}%), "
          f"{len(rom.functions())} routines; per bank: " + " ".join(f"{b}:{per[b]}" for b in per)
          + f"; {len(unres)} bank-0 targets in $4000+ with the bank unknown")
    ok = True
    if a.check or a.write:
        ok = roundtrip(rom, src)
        print("round trip:", "OK, the source reproduces every byte" if ok else "FAILED")
    if a.write and ok:
        for b, s in enumerate(src):
            open(os.path.join(ROOT, "src", f"bank_{b:02x}.asm"), "w", newline="\n").write(s)
        shutil.rmtree(os.path.join(ROOT, "assets"), ignore_errors=True)
        for path, blob in rom.assets.items():
            full = os.path.join(ROOT, path)
            os.makedirs(os.path.dirname(full), exist_ok=True)
            open(full, "wb").write(blob)
        with open(os.path.join(ROOT, "assets.txt"), "w", newline="\n") as f:
            f.write("# path offset length sha1 -- data regions INCBINed by src/, extracted from your ROM by tools/extract_assets.py\n")
            for path, blob in sorted(rom.assets.items()):
                b, a = int(path.split("/")[1][5:], 16), int(path.split("/")[2][:4], 16)
                f.write(f"{path} {off(b, a):05x} {len(blob)} {hashlib.sha1(blob).hexdigest()}\n")
        os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
        with open(os.path.join(ROOT, "build", "functions.tsv"), "w", newline="\n") as f:
            f.write("bank\taddr\tsize\tname\n")
            for b, ad, sz in rom.functions():
                f.write(f"{b}\t{ad:04x}\t{sz}\t{rom.name(b, ad)}\n")
        with open(os.path.join(ROOT, "build", "cross_bank_unresolved.tsv"), "w", newline="\n") as f:
            f.write("target\tfrom (bank:pc)\n")
            for t in unres:
                f.write(f"{t:04x}\t" + " ".join(f"{b}:{p:04x}" for b, p in sorted(rom.unresolved[t])) + "\n")
        print(f"wrote src/bank_*.asm and {len(rom.assets)} asset files (assets/ is git-ignored: it is your ROM's data)")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
