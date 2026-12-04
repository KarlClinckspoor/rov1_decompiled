#!/usr/bin/env python3
"""Compare a built ROM with the original: python3 tools/check_rom.py build/rov1.gb [baserom.gb]"""
import hashlib, os, sys

WANT = "8d911cbbc6bd1518a85282def7f01d3add16e596"
built = open(sys.argv[1], "rb").read()
got = hashlib.sha1(built).hexdigest()
if got == WANT:
    print(f"OK: {sys.argv[1]} is byte-identical to Ultima - Runes of Virtue (USA) ({got})")
    sys.exit(0)
print(f"MISMATCH: {got} != {WANT}")
orig = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "..", "baserom.gb")
if os.path.exists(orig):
    o = open(orig, "rb").read()
    d = [i for i in range(min(len(o), len(built))) if o[i] != built[i]]
    if d:
        print(f"{len(d)} differing bytes; first at file offset ${d[0]:05x} (bank {d[0] // 0x4000}, "
              f"${d[0] % 0x4000 + (0x4000 if d[0] >= 0x4000 else 0):04x})")
    else:
        print(f"sizes differ: {len(built)} vs {len(o)}")
sys.exit(1)
