#!/usr/bin/env python3
"""Say what the disassembler made of addresses: python3 tools/where.py 0:1323 1:4b45 ...
(code start / inside code / table word / data, and the label that owns it)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gb_dis

rom = gb_dis.Rom(os.path.join(gb_dis.ROOT, "baserom.gb"))
rom.trace()
for arg in sys.argv[1:]:
    b, a = arg.split(":")
    b, a = int(b, 16), int(a, 16)
    k = (0 if a < 0x4000 else b, a)
    owner = max((x for x in list(rom.targets) + list(rom.names) if x[0] == k[0] and x[1] <= a), key=lambda x: x[1], default=None)
    what = ("code start" if k in rom.insns else "inside an instruction" if k in rom.code_bytes and not k in rom.dwords
            else "table word" if k in rom.dwords else "data (not traced)")
    print(f"{arg}: {what}; owner {rom.name(*owner) if owner else '-'}")
