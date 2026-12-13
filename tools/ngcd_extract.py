#!/usr/bin/env python3
"""Extract the files of a Neo Geo CD data track (raw MODE1/2352 .bin) to a folder.

Usage: ngcd_extract.py TRACK01.bin OUTDIR [LISTING.csv]

Reads the ISO 9660 primary volume descriptor at sector 16, walks every directory and writes each
file to OUTDIR. The listing (CSV) has one line per file: path, first sector (LBA), size, SHA-1,
and the sector count, so that the track can be rebuilt and every file found again in it.
"""
import csv, hashlib, os, struct, sys

SYNC = bytes([0x00] + [0xFF] * 10 + [0x00])
RAW = 2352


def sector(img, lba):
    s = img[lba * RAW:(lba + 1) * RAW]
    if len(s) != RAW or s[:12] != SYNC:
        raise ValueError(f"sector {lba}: no sync pattern")
    if s[15] != 1:
        raise ValueError(f"sector {lba}: mode {s[15]}, expected 1")
    return s[16:16 + 2048]


def read_extent(img, lba, size):
    out = bytearray()
    n = (size + 2047) // 2048
    for i in range(n):
        out += sector(img, lba + i)
    return bytes(out[:size])


def records(data):
    pos = 0
    while pos < len(data):
        ln = data[pos]
        if ln == 0:  # records do not cross sector boundaries: skip to the next sector
            pos = (pos // 2048 + 1) * 2048
            continue
        r = data[pos:pos + ln]
        lba = struct.unpack_from("<I", r, 2)[0]
        size = struct.unpack_from("<I", r, 10)[0]
        flags = r[25]
        nl = r[32]
        name = r[33:33 + nl]
        yield name, lba, size, flags
        pos += ln


def walk(img, lba, size, prefix, out):
    for name, flba, fsize, flags in records(read_extent(img, lba, size)):
        if name in (b"\x00", b"\x01"):
            continue
        n = name.decode("ascii").split(";")[0]
        path = f"{prefix}{n}"
        if flags & 2:
            walk(img, flba, fsize, path + "/", out)
        else:
            out.append((path, flba, fsize))


def main():
    track, outdir = sys.argv[1], sys.argv[2]
    listing = sys.argv[3] if len(sys.argv) > 3 else None
    img = open(track, "rb").read()
    pvd = sector(img, 16)
    if pvd[1:6] != b"CD001":
        sys.exit("no ISO 9660 volume descriptor at sector 16")
    root = pvd[156:156 + 34]
    rlba, rsize = struct.unpack_from("<I", root, 2)[0], struct.unpack_from("<I", root, 10)[0]
    print(f"volume {pvd[40:72].decode('ascii').strip()!r}, {len(img) // RAW} sectors")
    files = []
    walk(img, rlba, rsize, "", files)
    os.makedirs(outdir, exist_ok=True)
    rows = []
    for path, lba, size in sorted(files, key=lambda f: f[1]):
        data = read_extent(img, lba, size)
        dst = os.path.join(outdir, path)
        os.makedirs(os.path.dirname(dst) or outdir, exist_ok=True)
        open(dst, "wb").write(data)
        rows.append((path, lba, size, hashlib.sha1(data).hexdigest(), (size + 2047) // 2048))
        print(f"{path:16} lba {lba:6} size {size:8}")
    if listing:
        with open(listing, "w", newline="") as f:
            w = csv.writer(f)
            w.writerow(["path", "lba", "size", "sha1", "sectors"])
            w.writerows(rows)


if __name__ == "__main__":
    main()
