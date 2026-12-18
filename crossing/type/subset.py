"""Regenerate the app-owned TC font subset from a licensed local Noto TTC.
Usage: python crossing/type/subset.py /path/to/NotoSansCJK-Regular.ttc
The default index 3 in that collection is Traditional Chinese; check source metadata.
"""
from pathlib import Path
import sys
from fontTools import subset
from fontTools.ttLib import TTFont

def main():
    out=Path(__file__).resolve().parent
    text=''.join(p.read_text() for p in sorted(out.parent.glob('*.gd')))
    font=TTFont(sys.argv[1], fontNumber=3, recalcTimestamp=False)
    options=subset.Options()
    options.name_legacy=True
    options.name_languages=['*']
    options.name_IDs=['*']
    cut=subset.Subsetter(options=options)
    cut.populate(text=text+"".join(chr(i) for i in range(32,127)))
    cut.subset(font)
    for rec in font['name'].names:
        new={1:'Saltflower TC',2:'Regular',3:'Wugang Saltflower TC Regular',4:'Saltflower TC Regular',6:'SaltflowerTC-Regular',16:'Saltflower TC',17:'Regular'}.get(rec.nameID)
        if new: rec.string=new.encode(rec.getEncoding())
    if 'CFF ' in font:
        cff=font['CFF '].cff
        cff.fontNames[0]='SaltflowerTC-Regular'
        td=cff.topDictIndex[0]
        td.FullName='Saltflower TC Regular'
        td.FamilyName='Saltflower TC'
    font.save(out/'SaltflowerTC.otf')
if __name__=='__main__':main()
