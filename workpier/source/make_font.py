"""Generate only the UI/sign glyphs used by East Tally; stock Noto TC, OFL-1.1."""
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont
root = Path(__file__).resolve().parents[1]
chars = (root/'east_tally.gd').read_text() + ''.join(map(chr,range(32,127)))
f = TTFont('/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc',fontNumber=3, recalcTimestamp=False)
sub = subset.Subsetter()
sub.populate(text=chars)
sub.subset(f)
# Use our own family identity for the modified OFL subset.
names={1:'East Tally TC',2:'Regular',3:'Wugang East Tally TC Regular',4:'East Tally TC Regular',6:'EastTallyTC-Regular',16:'East Tally TC',17:'Regular'}
for record in f['name'].names:
    if record.nameID in names: record.string=names[record.nameID].encode(record.getEncoding())
if 'CFF ' in f:
    cff=f['CFF '].cff
    cff.fontNames[0]='EastTallyTC-Regular'
    cff.topDictIndex[0].FamilyName=names[1]
    cff.topDictIndex[0].FullName=names[4]
f.save(root/'type/TallyTC.otf')
