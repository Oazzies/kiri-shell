"""png.py: reads screenshots for scripts/test-ui, with only Python's standard library.

  png.py pixel IMAGE X Y             prints the colour at (X, Y) as #RRGGBB
  png.py bbox IMAGE #RRGGBB X0 Y0 [X1 Y1 [TOLERANCE]]
                                     prints "x0 y0 x1 y1" (inclusive) of the pixels of that
                                     colour inside the box from (X0, Y0) to (X1, Y1), by
                                     default to the image's far corner, or "none"; with
                                     TOLERANCE, of the pixels whose every channel is within
                                     TOLERANCE of it (to find a soft, resampled edge)
  png.py only IMAGE #RRGGBB          prints "only" if every pixel is that colour, else
                                     "other X Y" with the first pixel that isn't
  png.py digest IMAGE X0 Y0 X1 Y1    prints a hash of the pixels in the box (inclusive), to
                                     tell whether what's drawn there changed
  png.py between IMAGE X0 Y0 X1 Y1 #A #B TOLERANCE
                                     prints "between" if every pixel in the box (inclusive)
                                     is a mix of colours A and B, give or take TOLERANCE per
                                     channel, else "other X Y #RRGGBB" with the first that
                                     isn't

IMAGE is a PNG or a binary PPM. grim writes 8-bit RGB or RGBA PNGs without interlacing, which
is all this decodes. Decoding a PNG here takes seconds for a full HD screenshot, so large
shots are taken as PPM (`grim -t ppm`), which is raw pixels.
"""
import hashlib
import struct
import sys
import zlib


def load(path):
    """Returns (width, height, bytes per pixel, rows) of a non-interlaced 8-bit PNG or a
    binary PPM."""
    with open(path, "rb") as f:
        data = f.read()
    if data.startswith(b"P6"):
        return load_ppm(data)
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


def load_ppm(data):
    """Returns (width, height, 3, rows) of a binary PPM with 8-bit samples, as grim writes it:
    "P6", width, height and maximum value, each followed by one whitespace byte."""
    fields, pos = [], 2
    while len(fields) < 3:
        while data[pos:pos + 1].isspace():
            pos += 1
        end = pos
        while not data[end:end + 1].isspace():
            end += 1
        fields.append(int(data[pos:end]))
        pos = end
    width, height, maxval = fields
    if maxval != 255:
        sys.exit(f"png.py: unsupported PPM (maximum value {maxval})")
    pos += 1
    stride = width * 3
    view = memoryview(data)
    return width, height, 3, [view[pos + y * stride:pos + (y + 1) * stride] for y in range(height)]


def find_aligned(row, colour, start, end, bpp, last):
    """Returns the byte offset of the first (or last) pixel of `colour` in row[start:end], or
    -1. Matches are kept only at pixel boundaries."""
    data = bytes(row)
    i = data.rfind(colour, start, end) if last else data.find(colour, start, end)
    while i != -1 and i % bpp:
        i = data.rfind(colour, start, i + len(colour) - 1) if last else data.find(colour, i + 1, end)
    return i


def near_index(row, colour, start, end, bpp, tolerance, last):
    """Returns the byte offset of the first (or last) pixel in row[start:end] whose channels
    are each within `tolerance` of `colour`, or -1."""
    offsets = range(end - bpp, start - 1, -bpp) if last else range(start, end, bpp)
    for i in offsets:
        if all(abs(row[i + c] - colour[c]) <= tolerance for c in range(3)):
            return i
    return -1


def main(argv):
    if len(argv) == 5 and argv[1] == "pixel":
        _, _, bpp, rows = load(argv[2])
        x, y = int(argv[3]), int(argv[4])
        print("#%02X%02X%02X" % tuple(rows[y][x * bpp:x * bpp + 3]))
    elif len(argv) in (6, 8, 9) and argv[1] == "bbox":
        width, height, bpp, rows = load(argv[2])
        colour = bytes.fromhex(argv[3].lstrip("#"))
        x0, y0 = int(argv[4]), int(argv[5])
        x1, y1 = (int(argv[6]), int(argv[7])) if len(argv) == 8 else (width - 1, height - 1)
        tolerance = int(argv[8]) if len(argv) == 9 else 0
        start, end = max(x0, 0) * bpp, (min(x1, width - 1) + 1) * bpp
        xs, ys = [], []
        for y in range(max(y0, 0), min(y1, height - 1) + 1):
            if tolerance:
                first = near_index(rows[y], colour, start, end, bpp, tolerance, False)
                last = near_index(rows[y], colour, start, end, bpp, tolerance, True)
            else:
                first = find_aligned(rows[y], colour, start, end, bpp, False)
                last = find_aligned(rows[y], colour, start, end, bpp, True)
            if first != -1:
                xs += [first // bpp, last // bpp]
                ys.append(y)
        print(f"{min(xs)} {min(ys)} {max(xs)} {max(ys)}" if xs else "none")
    elif len(argv) == 7 and argv[1] == "digest":
        width, height, bpp, rows = load(argv[2])
        x0, y0, x1, y1 = (int(v) for v in argv[3:7])
        h = hashlib.sha256()
        for y in range(max(y0, 0), min(y1, height - 1) + 1):
            h.update(bytes(rows[y][max(x0, 0) * bpp:(min(x1, width - 1) + 1) * bpp]))
        print(h.hexdigest()[:16])
    elif len(argv) == 10 and argv[1] == "between":
        width, height, bpp, rows = load(argv[2])
        x0, y0, x1, y1 = (int(v) for v in argv[3:7])
        a, b = bytes.fromhex(argv[7].lstrip("#")), bytes.fromhex(argv[8].lstrip("#"))
        tolerance = int(argv[9])
        span = [b[c] - a[c] for c in range(3)]
        length = sum(s * s for s in span) or 1
        for y in range(max(y0, 0), min(y1, height - 1) + 1):
            row = rows[y]
            for x in range(max(x0, 0), min(x1, width - 1) + 1):
                p = row[x * bpp:x * bpp + 3]
                # How far along A to B the pixel is, then how far it sits from that mix.
                t = max(0.0, min(1.0, sum((p[c] - a[c]) * span[c] for c in range(3)) / length))
                if any(abs(p[c] - (a[c] + t * span[c])) > tolerance for c in range(3)):
                    print("other %d %d #%02X%02X%02X" % (x, y, p[0], p[1], p[2]))
                    return
        print("between")
    elif len(argv) == 4 and argv[1] == "only":
        width, _, bpp, rows = load(argv[2])
        colour = bytes.fromhex(argv[3].lstrip("#"))
        plain = colour * width if bpp == 3 else (colour + b"\xff") * width
        for y, row in enumerate(rows):
            data = bytes(row)
            if data == plain:
                continue
            for x in range(width):
                if data[x * bpp:x * bpp + 3] != colour:
                    print(f"other {x} {y}")
                    return
        print("only")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv)
