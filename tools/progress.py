#!/usr/bin/env python3
"""progress.py: progress card (docs/progress.svg) and numbers (docs/progress.json).

Runes of Virtue is hand-written SM83 assembly, so there is no compiler output to match: src/ already rebuilds the
ROM byte for byte (`make compare`). What is left is reading it, so, as in u2 and u3, the card counts routines. One
tile is one routine of src/ (a global code label, `Name::`, whose first line is an instruction), in bank order and
by address within a bank, and its status is:

  matched  the routine has a real name (from labels.csv), not the tracer's `L_bb_aaaa`
  attempt  the routine has no name yet, but ran in the emulator (coverage.csv), so it can be studied there
  open     no name, and the coverage run never reached it
  aside    reserved for code that is not the game's own: none

The percentage is matched / (matched + attempt + open). The JSON also counts ROM bytes: data (INCBINed regions,
assets.txt), code (the rest), and data blocks with a real name. The script reads only the repository (no ROM).

    python3 tools/progress.py            # writes docs/progress.svg and docs/progress.json
    python3 tools/progress.py --check    # exit 1 if the committed files are stale

Card layout from u3-decompiled's tools/progress.py.
"""
import argparse, csv, json, os, re, sys
from html import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAME = 'rov1_decompiled'
BANKS = 8
CAPTION = 'Function map: 1 routine per tile, banks 0 to 7, by address'
COLORS = dict(matched='#2a8c3c', attempt='#b8860b', open='#64748b', aside='#3b5b8a')
HEADLINE = 'routines named'
LABELS = dict(matched='Named', attempt='Unnamed, ran in emulator', open='Unnamed, not reached', aside='Aside')
AUTO = re.compile(r'^[LD]_([0-9a-f]{2})_([0-9a-f]{4})$')
GLOBAL = re.compile(r'^([A-Za-z_]\w*)::')
DATA_LINE = ('INCBIN', 'db ', 'dw ', 'ds ')


def named_addrs():
    out = {}
    with open(os.path.join(ROOT, 'labels.csv'), newline='') as f:
        for r in csv.DictReader(f):
            out[(int(r['bank']), r['name'])] = int(r['addr'], 16)
    return out


def ran():
    out = set()
    with open(os.path.join(ROOT, 'coverage.csv'), newline='') as f:
        for line in f:
            p = line.strip().split(',')
            if len(p) == 2 and p[0].isdigit():
                out.add((int(p[0]), int(p[1], 16)))
    return out


def labels(bank):
    """(name, is_code) for each global label of src/bank_NN.asm, in source order."""
    with open(os.path.join(ROOT, 'src', 'bank_%02x.asm' % bank), encoding='utf-8') as f:
        lines = f.read().split('\n')
    out = []
    for i, l in enumerate(lines):
        m = GLOBAL.match(l)
        if not m:
            continue
        nxt = next((x.strip() for x in lines[i + 1:i + 4] if x.strip() and not x.strip().startswith(';')), '')
        out.append((m.group(1), not (nxt.startswith(DATA_LINE) or m.group(1).startswith('D_'))))
    return out


def classify():
    names, done = named_addrs(), ran()
    flat, data = [], []
    for bank in range(BANKS):
        rows = []
        for n, code in labels(bank):
            m = AUTO.match(n)
            addr = int(m.group(2), 16) if m else names.get((bank, n), 0)
            if not code:
                data.append(dict(bank=bank, addr=addr, name=n, named=not m))
                continue
            real = not m and not n.startswith(('Unk', 'Maybe'))   # a guess is not a name (PLAN-NAMING A5)
            status = 'matched' if real else 'attempt' if (bank, addr) in done else 'open'
            rows.append(dict(bank=bank, addr=addr, name=n, status=status))
        flat += sorted(rows, key=lambda r: r['addr'])
    return flat, data


def rom_bytes(data):
    total, incbin = BANKS * 0x4000, 0
    with open(os.path.join(ROOT, 'assets.txt')) as f:
        for line in f:
            p = line.split()
            if len(p) == 4 and not line.startswith('#'):
                incbin += int(p[2])
    return dict(total=total, data=incbin, code=total - incbin,
                data_blocks=len(data), data_blocks_named=sum(d['named'] for d in data))


def summary(rows):
    c = {k: 0 for k in COLORS}
    for r in rows:
        c[r['status']] += 1
    total = c['matched'] + c['attempt'] + c['open']
    return dict(c, total=total, percent=round(100.0 * c['matched'] / total, 1) if total else 100.0)


def svg(flat):
    s = summary(flat)
    n = len(flat)
    W, PAD = 840, 20
    inner = W - 2 * PAD
    cols = 1
    for cols_try in range(20, 200):      # square tiles of at least 11 px
        if inner / cols_try < 11:
            break
        cols = cols_try
    cell = inner / cols
    top = 160
    H = int(top + -(-n // cols) * cell + 22)
    out = []
    a = out.append
    a('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" '
      'font-family="Roboto, Helvetica, Arial, sans-serif" role="img" aria-label="%s">'
      % (W, H, W, H, escape('Decompilation progress: %d of %d %s' % (s['matched'], s['total'], HEADLINE))))
    a('<rect width="%d" height="%d" rx="14" fill="#0f172a"/>' % (W, H))
    a('<text x="%d" y="38" font-size="21" fill="#ffffff">Decompilation progress</text>' % PAD)
    a('<text x="%d" y="38" font-size="15" fill="#ffffff" text-anchor="end">%s</text>' % (W - PAD, escape(NAME)))
    a('<text x="%d" y="62" font-size="15" fill="#e5e7eb">%s / %s %s (%.1f%%)</text>'
      % (PAD, format(s['matched'], ','), format(s['total'], ','), HEADLINE, s['percent']))
    a('<rect x="%d" y="74" width="%d" height="18" rx="5" fill="#334155"/>' % (PAD, inner))
    if s['total'] and s['matched']:
        a('<rect x="%d" y="74" width="%.2f" height="18" rx="5" fill="%s"/>'
          % (PAD, inner * s['matched'] / s['total'], COLORS['matched']))
    for x, k in zip([PAD, 170, 400, 628], ['matched', 'attempt', 'open', 'aside']):
        a('<rect x="%d" y="104" width="10" height="10" fill="%s"/>' % (x, COLORS[k]))
        a('<text x="%d" y="113" font-size="12" fill="#e5e7eb">%s: %s</text>' % (x + 14, LABELS[k], format(s[k], ',')))
    a('<text x="%d" y="140" font-size="11" fill="#e5e7eb">%s</text>' % (PAD, escape(CAPTION)))
    for i, r in enumerate(flat):
        x, y = PAD + (i % cols) * cell, top + (i // cols) * cell
        a('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" fill="%s" stroke="#0f172a" stroke-width="1">'
          '<title>bank %d %04X %s (%s)</title></rect>'
          % (x, y, cell, cell, COLORS[r['status']], r['bank'], r['addr'], escape(r['name']), r['status']))
    a('</svg>')
    return '\n'.join(out) + '\n'


def lint():
    """labels.csv: no duplicate names, every named row carries a comment (PLAN-NAMING A5)."""
    problems, seen = [], {}
    with open(os.path.join(ROOT, 'labels.csv'), newline='') as f:
        for r in csv.DictReader(f):
            name = r['name'].strip()
            if name in seen:
                problems.append(f"duplicate name {name} ({seen[name]} and {r['bank']}:{r['addr']})")
            seen[name] = f"{r['bank']}:{r['addr']}"
            if not (r.get('comment') or '').strip():
                problems.append(f"{r['bank']}:{r['addr']} {name} has no comment")
    return problems


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--check', action='store_true')
    args = ap.parse_args()
    problems = lint()
    if problems:
        print('labels.csv lint:', *problems, sep='\n  ')
        sys.exit(1)
    flat, data = classify()
    result = {}
    for bank in range(BANKS):
        rows = [r for r in flat if r['bank'] == bank]
        if rows:
            result['bank_%02x' % bank] = summary(rows)
    result['all'] = summary(flat)
    result['bytes'] = rom_bytes(data)
    js = json.dumps(result, indent=1) + '\n'
    paths = {os.path.join(ROOT, 'docs', 'progress.json'): js, os.path.join(ROOT, 'docs', 'progress.svg'): svg(flat)}
    if args.check:
        stale = [p for p, t in paths.items() if not os.path.exists(p) or open(p, encoding='utf-8', newline='').read().replace('\r\n', '\n') != t]
        if stale:
            print('stale:', *stale)
            sys.exit(1)
        return
    for p, t in paths.items():
        with open(p, 'w', encoding='utf-8', newline='\n') as f:
            f.write(t)
    for k, r in result.items():
        if k != 'bytes':
            print('%-8s named %3d  ran %3d  open %3d  -> %.1f%% of %d' % (k, r['matched'], r['attempt'], r['open'], r['percent'], r['total']))
    b = result['bytes']
    print('bytes: %d code, %d data in %d blocks (%d named)' % (b['code'], b['data'], b['data_blocks'], b['data_blocks_named']))


if __name__ == '__main__':
    main()
