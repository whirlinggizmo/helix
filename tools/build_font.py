#!/usr/bin/env python3
"""Bakes a TrueType or OpenType font into BMFont files, so an application ships a font that is read without a font rasterizer (Gyre's
Resources.loadBmFontData, helix-services' Fonts.loadBmFont): at each size, a .fnt in the text format and one PNG page, gray.

    python3 tools/build_font.py FONT --size 20 [--size 32] [--codepoints 32-126,160-255] [--distance-field] [--out DIRECTORY] [--name NAME]

Writes <name>-<size>.fnt and <name>-<size>.png into DIRECTORY (the font's own directory by default), or <name>-<size>-distance.fnt and
.png with --distance-field.

  FONT              the .ttf or .otf file
  --size            the size in pixels, the font's ascent to its descent, as Resources.loadFontData's size; given once for each size
  --codepoints      the characters, ranges of codepoints apart by commas; printable ASCII and Latin-1 (32-126,160-255) by default, as
                    Resources.loadFontData rasterizes
  --distance-field  signed distances to the outlines in place of coverage: 128 on the outline, 64 a texel, 4 texels around each glyph,
                    for a distance-field shader. The .fnt carries msdf-bmfont-xml's line `distanceField fieldType=sdf distanceRange=4`;
                    the BMFont readers here read the atlas as coverage
  --out             the directory written to
  --name            the files' name and the .fnt's face; the font file's name without its extension by default

The glyphs are the native runtime's, rasterized by helix-platform's stb_truetype adapter and packed by helix-services' Fonts.packFont as
Fonts.load packs them in a native application (a page rasterizes through the browser's canvas instead). The .fnt holds whole
pixels: each glyph's advance and the kerning pairs are rounded, and the line gap is omitted. The baker (tools/haxe/FontBaker.hx) is
built with hxcpp into build/tools/font-baker, then each font it writes is read back through Fonts.loadBmFont and compared with what it
packed, glyph by glyph and texel by texel; a difference fails the tool. Requires hxcpp and its C++ compiler (CONTRIBUTING.md); standard
library only beside them."""
import os
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cli  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'build/tools/font-baker'
CODEPOINTS = '32-126,160-255'


def build():
    """The baker built natively with hxcpp; its executable's path."""
    import native_build
    import pins
    pins.use_haxelib()
    pins.check_hxcpp()
    subprocess.run(['haxe', '-lib', 'helix-services', '-cp', str(ROOT / 'tools/haxe'), '-main', 'FontBaker', '-dce', 'full', '-D',
                    'analyzer-optimize', '-D', native_build.ARCH, '-cpp', str(OUT)], cwd=ROOT, env=native_build.env(), check=True,
                   stdout=subprocess.DEVNULL)
    return OUT / ('FontBaker.exe' if sys.platform == 'win32' else 'FontBaker')


def main():
    parser = cli.parser(__doc__)
    parser.add_argument('font', type=Path)
    parser.add_argument('--size', type=int, action='append', required=True)
    parser.add_argument('--codepoints', default=CODEPOINTS)
    parser.add_argument('--distance-field', action='store_true')
    parser.add_argument('--out', type=Path)
    parser.add_argument('--name')
    args = parser.parse_args()
    font = args.font.resolve()
    if not font.is_file():
        sys.exit(f'build_font: {args.font} isn\'t a file')
    if any(size < 1 for size in args.size):
        sys.exit('build_font: a size is 1 pixel or more')
    out = (args.out or font.parent).resolve()
    name = args.name or font.stem
    baker = build()
    done = subprocess.run([str(baker), str(font), str(out), name, 'distance' if args.distance_field else 'coverage', args.codepoints,
                           *map(str, args.size)], cwd=ROOT, env=dict(os.environ))
    sys.exit(done.returncode)


if __name__ == '__main__':
    main()
