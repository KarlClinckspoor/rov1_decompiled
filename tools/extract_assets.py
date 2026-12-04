#!/usr/bin/env python3
"""Extract assets/ (the data regions src/ INCBINs) from your own ROM, using assets.txt. Checks every piece's SHA-1.

    python3 tools/extract_assets.py [baserom.gb]
"""
import hashlib, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHA1 = "8d911cbbc6bd1518a85282def7f01d3add16e596"
rom = open(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "baserom.gb"), "rb").read()
if hashlib.sha1(rom).hexdigest() != SHA1:
    sys.exit(f"not Ultima - Runes of Virtue (USA): expected SHA-1 {SHA1}")
n = 0
for ln in open(os.path.join(ROOT, "assets.txt"), encoding="utf-8"):
    if ln.startswith("#") or not ln.strip():
        continue
    path, o, length, sha = ln.split()
    blob = rom[int(o, 16):int(o, 16) + int(length)]
    if hashlib.sha1(blob).hexdigest() != sha:
        sys.exit(f"{path}: checksum mismatch")
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    open(full, "wb").write(blob)
    n += 1
print(f"extracted {n} files into assets/")
