"""Build the offline game UI font from an OFL-licensed Noto Sans SC variable TTF."""
from pathlib import Path
import sys
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

root = Path(__file__).resolve().parents[1]
out = root / "fonts" / "game-ui.ttf"
chars = set(range(32, 127))
sources = [*root.glob("*.gd"), *(root / "data").glob("*.json"), *(root / "packaging" / "coop").glob("*.mjs")]
for script in sources:
    chars.update(ord(c) for c in script.read_text(encoding="utf-8") if c.isprintable())
# Player names don't come from scripts. Include both GB2312 Hanzi levels offline.
for lead in range(0xB0, 0xF8):
    for trail in range(0xA1, 0xFF):
        chars.update(map(ord, bytes((lead, trail)).decode("gb2312", errors="ignore")))

def check(font):
    missing = chars.difference(font.getBestCmap())
    if missing:
        examples = ", ".join(f"U+{n:04X}" for n in sorted(missing)[:24])
        raise SystemExit(f"Missing {len(missing)} required glyphs: {examples}")

if sys.argv[1:] == ["--check"]:
    check(TTFont(out))
    print(f"All {len(chars)} required characters are covered")
    sys.exit(0)

font = TTFont(sys.argv[1])
if font["name"].getBestFamilyName() != "Noto Sans SC" or "SIL Open Font License" not in (font["name"].getDebugName(13) or ""):
    raise ValueError("Expected OFL Noto Sans SC")
check(font)
options = subset.Options()
options.name_IDs += [0, 13, 14]
subsetter = subset.Subsetter(options=options)
subsetter.populate(unicodes=chars)
subsetter.subset(font)
font = instantiateVariableFont(font, {"wght": 400}, inplace=True)
check(font)
font.save(out)
print(f"{len(font.getBestCmap())} glyph mappings, {out.stat().st_size} bytes")
