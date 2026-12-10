#!/usr/bin/env python3
"""Convert a Playdate .fnt (embedded PNG atlas) to NES CHR-ROM.

Layout (8 KiB):
  PPU $0000-$0FFF  pattern table 0 — Groria font / symbols (256 tiles)
  PPU $1000-$1FFF  pattern table 1 — empty (sprites / user-defined)

Mapping:
  ASCII $20-$7E  -> tile == code (PRINT-friendly)
  Latin-1        -> tile == code when present (e.g. © = $A9)
  Other Unicode  -> low byte if free, else next free high slot
"""

from __future__ import annotations

import argparse
import base64
import json
import re
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    sys.stderr.write("Pillow required: pip install Pillow\n")
    sys.exit(1)


CELL_W = 9
CELL_H = 8
TILE = 8


def parse_fnt(path: Path) -> tuple[Image.Image, list[dict]]:
    text = path.read_text(encoding="utf-8")
    m = re.search(r"^data=(.+)$", text, re.M)
    if not m:
        raise ValueError(f"no data= PNG in {path}")
    import io

    atlas = Image.open(io.BytesIO(base64.b64decode(m.group(1)))).convert("RGBA")
    glyphs: list[dict] = []
    for line in text.splitlines():
        if "\t" not in line:
            continue
        if line.startswith(
            ("--", "data", "width", "height", "tracking", "datalen", "metrics")
        ):
            continue
        key, width_s = line.split("\t", 1)
        if key == "space":
            ch, cp = " ", 0x20
        else:
            ch = key
            cp = ord(ch) if len(ch) == 1 else None
        glyphs.append(
            {
                "key": key,
                "ch": ch,
                "w": int(width_s),
                "cp": cp,
                "cps": [0x20] if key == "space" else [ord(c) for c in ch],
            }
        )
    return atlas, glyphs


def is_ink(px: tuple[int, int, int, int]) -> bool:
    """Playdate atlas: black opaque pixels on transparent."""
    r, g, b, a = px
    return a >= 128 and (r + g + b) < 384


def extract_tile(atlas: Image.Image, index: int) -> list[int]:
    cols = atlas.size[0] // CELL_W
    col, row = index % cols, index // cols
    x, y = col * CELL_W, row * CELL_H
    rows: list[int] = []
    for py in range(TILE):
        bits = 0
        for px in range(TILE):
            # left-align within 9px cell -> 8px NES tile
            if is_ink(atlas.getpixel((x + px, y + py))):
                bits |= 0x80 >> px
        rows.append(bits)
    return rows


def encode_tile(plane0: list[int]) -> bytes:
    return bytes(plane0) + bytes(TILE)  # plane1 clear -> 2-color


def assign_tiles(
    glyphs: list[dict], bitmaps: list[list[int]]
) -> tuple[list[list[int]], dict[int, int], list[str]]:
    tiles = [[0] * TILE for _ in range(256)]
    mapping: dict[int, int] = {}
    notes: list[str] = []

    for g, bits in zip(glyphs, bitmaps):
        cp = g["cp"]
        if cp is not None and 0x20 <= cp <= 0x7E:
            tiles[cp] = bits
            mapping[cp] = cp

    for g, bits in zip(glyphs, bitmaps):
        cp = g["cp"]
        if cp is not None and 0x7F < cp <= 0xFF:
            tiles[cp] = bits
            mapping[cp] = cp
            notes.append(f"U+{cp:04X} {g['ch']!r} -> ${cp:02X} (identity)")

    used = set(mapping.values()) | set(range(0x20, 0x7F))

    def next_free(start: int = 0x80) -> int:
        for t in list(range(start, 0x100)) + list(range(0x01, 0x20)):
            if t not in used:
                return t
        raise RuntimeError("no free CHR tiles")

    for g, bits in zip(glyphs, bitmaps):
        cp = g["cp"]
        if cp is not None and cp <= 0xFF:
            continue
        code = g["cps"][0]
        lo = code & 0xFF
        if lo not in used and not (0x20 <= lo <= 0x7E):
            tile = lo
        else:
            tile = next_free(0x80)
        tiles[tile] = bits
        used.add(tile)
        mapping[code] = tile
        notes.append(f"U+{code:04X} {g['ch']!r} -> ${tile:02X}")

    # Groria.fnt omits '$'; synthesize a simple 8x8 glyph so PRINT "$" works.
    if 0x24 not in mapping or not any(tiles[0x24]):
        tiles[0x24] = [
            0b00010000,  # ...#....
            0b00111100,  # ..####..
            0b01010000,  # .#.#....
            0b00111100,  # ..####..
            0b00010100,  # ...#.#..
            0b00111100,  # ..####..
            0b00010000,  # ...#....
            0b00000000,
        ]
        mapping[0x24] = 0x24
        notes.append("U+0024 '$' synthesized (missing in Groria.fnt)")

    return tiles, mapping, notes


def write_preview(tiles: list[list[int]], path: Path) -> None:
    img = Image.new("RGB", (16 * TILE, 16 * TILE), (255, 255, 255))
    for t in range(256):
        tx, ty = (t % 16) * TILE, (t // 16) * TILE
        for py in range(TILE):
            row = tiles[t][py]
            for px in range(TILE):
                if row & (0x80 >> px):
                    img.putpixel((tx + px, ty + py), (0, 0, 0))
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)


def write_map_inc(mapping: dict[int, int], path: Path) -> None:
    lines = [
        "; Auto-generated by tools/fnt2chr.py",
        "; ASCII $20-$7E: tile == code",
    ]
    for cp in sorted(mapping):
        tile = mapping[cp]
        try:
            label = chr(cp) if chr(cp).isprintable() else ""
        except ValueError:
            label = ""
        lines.append(f"; U+{cp:04X} {label!r:8s} -> ${tile:02X}")
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> int:
    root = Path(__file__).resolve().parents[1]
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument(
        "-i",
        "--input",
        type=Path,
        default=root / "assets" / "Groria.fnt",
        help="Playdate .fnt",
    )
    ap.add_argument(
        "-o",
        "--output",
        type=Path,
        default=root / "bios" / "font.chr",
        help="8 KiB CHR-ROM",
    )
    ap.add_argument(
        "--preview",
        type=Path,
        default=root / "bios" / "font-preview.png",
        help="16x16 tile sheet preview",
    )
    ap.add_argument(
        "--map",
        type=Path,
        default=root / "bios" / "font-map.inc",
        help="unicode->tile comment map",
    )
    ap.add_argument(
        "--json",
        type=Path,
        default=root / "bios" / "font-map.json",
        help="unicode->tile JSON",
    )
    args = ap.parse_args()

    atlas, glyphs = parse_fnt(args.input)
    bitmaps = [extract_tile(atlas, i) for i in range(len(glyphs))]
    tiles, mapping, notes = assign_tiles(glyphs, bitmaps)

    chr_data = bytearray()
    for t in range(256):
        chr_data.extend(encode_tile(tiles[t]))
    chr_data.extend(bytes(256 * 16))  # PT1 empty
    assert len(chr_data) == 8192

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(chr_data)
    write_preview(tiles, args.preview)
    write_map_inc(mapping, args.map)
    args.json.write_text(
        json.dumps({f"U+{cp:04X}": tile for cp, tile in sorted(mapping.items())}, indent=2)
        + "\n",
        encoding="utf-8",
    )

    print(f"wrote {args.output} ({len(chr_data)} bytes)")
    print(f"wrote {args.preview}")
    print(f"mapped {len(mapping)} codepoints")
    for n in notes:
        print(f"  {n}")
    ascii_ok = all(
        mapping.get(c) == c for c in range(0x20, 0x7F) if c in mapping
    )
    print(f"ASCII identity: {ascii_ok}")
    print(f"tile $41 'A' ink rows: {sum(1 for b in tiles[0x41] if b)}")
    print(f"tile $A9 '©' ink rows: {sum(1 for b in tiles[0xA9] if b)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
