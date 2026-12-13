#!/usr/bin/env python3
"""Neo Geo C ROM pairs <-> Neo Geo CD .SPR tiles.

Usage:
  spr_match.py convert C_ODD C_EVEN OUT.spr      C ROM pair (MAME c1/c2, c3/c4, ...) -> .SPR order
  spr_match.py match OUT.csv C1 C2 [C3 C4 ...] -- FILE.SPR [FILE.SPR ...]

Format (C, checked on Sengoku 2: every tile of the 7 .SPR files is found in the C ROMs):
for each 16-bit word index i, the .SPR holds 4 bytes: c_odd[2i+1], c_odd[2i], c_even[2i+1], c_even[2i].
A 16x16 sprite tile is 128 bytes in both forms. `match` writes, for every .SPR tile, the MVS tile number
(index in the C ROM space, pairs taken in the order given) and prints per-file counts.
"""
import csv, os, sys
import numpy as np


def to_spr(a, b):
    a = np.frombuffer(a, np.uint8).reshape(-1, 2)[:, ::-1]
    b = np.frombuffer(b, np.uint8).reshape(-1, 2)[:, ::-1]
    return np.hstack([a, b]).ravel().tobytes()


def main():
    if sys.argv[1] == "convert":
        a, b, out = sys.argv[2:5]
        open(out, "wb").write(to_spr(open(a, "rb").read(), open(b, "rb").read()))
        return
    if sys.argv[1] != "match":
        sys.exit(__doc__)
    out = sys.argv[2]
    sep = sys.argv.index("--")
    crom, sprs = sys.argv[3:sep], sys.argv[sep + 1:]
    big = b"".join(to_spr(open(crom[i], "rb").read(), open(crom[i + 1], "rb").read())
                   for i in range(0, len(crom), 2))
    tiles = {}
    for i in range(0, len(big), 128):
        tiles.setdefault(big[i:i + 128], i // 128)
    used = set()
    with open(out, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["file", "spr_tile", "mvs_tile"])
        for s in sprs:
            d = open(s, "rb").read()
            miss = 0
            for k in range(len(d) // 128):
                t = tiles.get(d[k * 128:(k + 1) * 128])
                miss += t is None
                if t is not None:
                    used.add(t)
                w.writerow([os.path.basename(s), k, "" if t is None else t])
            print(f"{os.path.basename(s):12} tiles {len(d) // 128:6}  not in C ROMs {miss}")
    print(f"MVS tiles {len(big) // 128}, distinct {len(tiles)}, used by the .SPR files {len(used)}")


if __name__ == "__main__":
    main()
