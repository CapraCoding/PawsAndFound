"""Builds the extra glyph sheets of the phone app from the texts in
scripts/lib/paws_found_text.luau: Cyrillic and Central European letters (Roboto)
and the Japanese, Korean and Chinese characters the texts use (Noto Sans CJK).

    pip install pillow
    python tools/make_font.py FONTS_DIR

FONTS_DIR holds Roboto-Medium.woff, Roboto-Bold.woff (npm package roboto-fontface)
and NotoSans{JP,KR,SC,TC}-{Medium,Bold}.otf (github.com/notofonts/noto-cjk).
Latin letters come from the main sheet (atlas.png), which this script leaves alone.
"""
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent / "scripts"
FONTS = Path(sys.argv[1])
SIZE, WIDTH, PAD = 40, 2048, 2

SHEETS = {  # sheet: (font file, languages, letters always included)
    "eu": ("Roboto-%s.woff", ("pl", "ru"),
           "ĄąĆćĘęŁłŃńŚśŹźŻżЁё" + "".join(map(chr, range(0x410, 0x450)))),
    "ja": ("NotoSansJP-%s.otf", ("ja",), ""),
    "ko": ("NotoSansKR-%s.otf", ("ko",), ""),
    "zh_cn": ("NotoSansSC-%s.otf", ("zh_cn",), ""),
    "zh_tw": ("NotoSansTC-%s.otf", ("zh_tw",), ""),
}


def language_text(source: str, lang: str) -> str:
    start = source.index("\n    %s = {\n" % lang)
    return source[start:source.index("\n    },\n", start)]


def main_letters() -> set:
    source = (ROOT / "lib/paws_found_font.luau").read_text(encoding="utf-8")
    block = source[source.index("glyphs = {"):]
    numbers = list(map(int, re.findall(r"-?\d+", block[:block.index("}")])))
    return set(numbers[0::7])


def main() -> None:
    source = (ROOT / "lib/paws_found_text.luau").read_text(encoding="utf-8")
    have = main_letters()
    out = ["--!strict",
           "-- Paws & Found: extra letters of the app's font, made by tools/make_font.py.",
           "-- Roboto (Apache License 2.0) and Noto Sans CJK (SIL Open Font License 1.1).",
           "-- glyphs: code, x, y, w, h, xoff, advance, in pixels of the sheet.",
           "return {"]
    for name, (file, languages, extra) in SHEETS.items():
        letters = {c for lang in languages for c in language_text(source, lang)} | set(extra)
        letters = sorted(c for c in letters if ord(c) > 126 and ord(c) not in have)
        x = y = row = 0
        faces, cells = [], []
        for face, weight in (("plain", "Medium"), ("bold", "Bold")):
            font = ImageFont.truetype(str(FONTS / (file % weight)), SIZE)
            missing = bytes(font.getmask("\uffff"))
            ascent = max(-font.getbbox(c, anchor="ls")[1] for c in letters)
            height = ascent + max(font.getbbox(c, anchor="ls")[3] for c in letters) + PAD * 2
            glyphs = []
            for c in letters:
                assert bytes(font.getmask(c)) != missing, (name, c)
                left, _, right, _ = font.getbbox(c, anchor="ls")
                w = max(1, right - left) + PAD * 2
                if x + w > WIDTH:
                    x, y, row = 0, y + row + 1, 0
                cells.append((c, font, x, y, w, height, left, ascent))
                glyphs += [ord(c), x, y, w, height, left - PAD, round(font.getlength(c))]
                x, row = x + w + 1, max(row, height)
            faces.append((face, ascent + PAD, glyphs))
        sheet_h = -(-(y + row) // 128) * 128
        assert sheet_h <= 2048, name
        sheet = Image.new("RGBA", (WIDTH, sheet_h), (255, 255, 255, 0))
        for c, font, cx, cy, w, h, left, ascent in cells:
            mask = Image.new("L", (w, h), 0)
            ImageDraw.Draw(mask).text((PAD - left, PAD + ascent), c, font=font, fill=255, anchor="ls")
            tile = Image.new("RGBA", (w, h), (255, 255, 255, 0))
            tile.putalpha(mask)
            sheet.paste(tile, (cx, cy))
        sheet.save(ROOT / f"paws_found_ui/font_{name}_v4.png", optimize=True)
        out.append(f'    {name} = {{ file = "paws_found_ui/font_{name}_v4.png", name = "paws_found_font_{name}_v4", '
                   f"width = {WIDTH}, height = {sheet_h}, size = {SIZE}, faces = {{")
        for face, ascent, glyphs in faces:
            out.append(f"        {face} = {{ ascent = {ascent}, glyphs = {{")
            for i in range(0, len(glyphs), 28):
                out.append("            " + ", ".join(map(str, glyphs[i:i + 28])) + ",")
            out.append("        } },")
        out.append("    } },")
        print(f"{name}: {len(letters)} letters, sheet {WIDTH}x{sheet_h}")
    out.append("}")
    (ROOT / "lib/paws_found_font_more.luau").write_text("\n".join(out) + "\n", encoding="utf-8")


main()
