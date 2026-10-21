"""png.py: reads screenshots for scripts/test-ui, with only Python's standard library.

  png.py pixel PNG X Y               prints the colour at (X, Y) as #RRGGBB
  png.py bbox PNG #RRGGBB X0 Y0 [X1 Y1]
                                     prints "x0 y0 x1 y1" (inclusive) of the pixels of that
                                     colour inside the box from (X0, Y0) to (X1, Y1), by
                                     default to the image's far corner, or "none"

grim writes 8-bit RGB or RGBA PNGs without interlacing, which is all this decodes.
"""
import struct
import sys
import zlib


def load(path):
    """Returns (width, height, bytes per pixel, rows) of a non-interlaced 8-bit PNG."""
    data = open(path, "rb").read()
    pos = 8
    chunks = []
    while pos < len(data):
        length, kind = struct.unpack(">I4s", data[pos:pos + 8])
        chunks.append((kind, data[pos + 8:pos + 8 + length]))
        pos += 12 + length
    header = dict(chunks)[b"IHDR"]
    width, height, depth, colour_type = struct.unpack(">IIBB", header[:10])
    if depth != 8 or colour_type not in (2, 6) or header[12] != 0:
        sys.exit(f"png.py: unsupported PNG (depth {depth}, colour type {colour_type})")
    bpp = 4 if colour_type == 6 else 3
    stride = width * bpp
    raw = zlib.decompress(b"".join(body for kind, body in chunks if kind == b"IDAT"))
    rows = []
    prev = bytearray(stride)
    i = 0
    for _ in range(height):
        kind = raw[i]
        line = bytearray(raw[i + 1:i + 1 + stride])
        i += 1 + stride
        for x in range(stride):
            a = line[x - bpp] if x >= bpp else 0
            b = prev[x]
            c = prev[x - bpp] if x >= bpp else 0
            if kind == 1:
                line[x] = (line[x] + a) & 255
            elif kind == 2:
                line[x] = (line[x] + b) & 255
            elif kind == 3:
                line[x] = (line[x] + (a + b) // 2) & 255
            elif kind == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(line)
        prev = line
    return width, height, bpp, rows


def main(argv):
    if len(argv) == 5 and argv[1] == "pixel":
        _, _, bpp, rows = load(argv[2])
        x, y = int(argv[3]), int(argv[4])
        print("#%02X%02X%02X" % tuple(rows[y][x * bpp:x * bpp + 3]))
    elif len(argv) in (6, 8) and argv[1] == "bbox":
        width, height, bpp, rows = load(argv[2])
        colour = bytes.fromhex(argv[3].lstrip("#"))
        x0, y0 = int(argv[4]), int(argv[5])
        x1, y1 = (int(argv[6]), int(argv[7])) if len(argv) == 8 else (width - 1, height - 1)
        xs, ys = [], []
        for y in range(y0, min(y1, height - 1) + 1):
            row = rows[y]
            for x in range(x0, min(x1, width - 1) + 1):
                if row[x * bpp:x * bpp + 3] == colour:
                    xs.append(x)
                    ys.append(y)
        print(f"{min(xs)} {min(ys)} {max(xs)} {max(ys)}" if xs else "none")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv)
