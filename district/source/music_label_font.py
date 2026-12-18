#!/usr/bin/env python3
"""Subset Noto Sans CJK TC Bold to the new four-character storefront sign.

Uses the already-shipped district/HarborSignsTC-LICENSE.txt (SIL OFL).
Pass a NotoSansCJK-Bold.ttc path if using a non-Debian workstation.
Verified input SHA-256: faa5f3656a78b2e2d450d27fe8382c778bc2b6bb5ea29c986664a6a435056ceb
Verified generator: fontTools 4.61.1. Expected U+5357 U+7063 U+6A02 U+5C40.
Noto copyright, license, designer and manufacturer records are retained.
The modified subset is not distributed under a Noto family name.
"""
from pathlib import Path
import sys
from fontTools.ttLib import TTCollection
from fontTools.subset import Options, Subsetter

dest = Path(__file__).resolve().parents[1] / "MusicLabelTC.otf"
source = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
collection = TTCollection(source, lazy=True)
font = next(f for f in collection.fonts if f["name"].getDebugName(1) == "Noto Sans CJK TC")
options = Options()
options.name_IDs = ["*"]
options.name_legacy = True
options.name_languages = ["*"]
subset = Subsetter(options=options)
subset.populate(text="南灣樂局")
subset.subset(font)
family, style = "Wugang Music Label TC", "Bold"
display, postscript = family + " " + style, "WugangMusicLabelTC-Bold"
rename = {
    1: family, 2: style, 3: "WugangMusicLabelTC-Bold 1.000", 4: display,
    6: postscript, 16: family, 17: style, 18: display, 20: postscript,
    21: family, 22: style, 25: "WugangMusicLabelTC",
}
name_table = font["name"]
for record in name_table.names:
    if record.nameID in rename:
        record.string = rename[record.nameID]
for key in (1,2,3,4,6,16,17):
    name_table.setName(rename[key],key,3,1,0x409)
cff = font["CFF "].cff
cff.fontNames[0] = postscript
top = cff.topDictIndex[0]
top.FamilyName, top.FullName, top.Weight = family, display, style
if hasattr(top,"FontName"):
    top.FontName = postscript
font["head"].modified = font["head"].created
font.recalcTimestamp = False
font.save(dest)
