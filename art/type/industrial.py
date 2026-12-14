"""Build the station's fixed weight from the Google Fonts Noto Sans SC distribution."""
from pathlib import Path
import sys
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

out = Path(__file__).resolve().parents[2]/'ui/type/ShiftSansSC.ttf'
f=instantiateVariableFont(TTFont(sys.argv[1]),{'wght':640},inplace=True)
for name in f['name'].names:
    new={1:'Shift Sans SC',2:'Regular',3:'Shift Sans SC 1.0',4:'Shift Sans SC',6:'ShiftSansSC',16:'Shift Sans SC',17:'Regular'}.get(name.nameID)
    if new:name.string=new.encode(name.getEncoding())
cmap=f.getBestCmap()
digits=[cmap[ord(c)] for c in '0123456789']
width=max(f['hmtx'][c][0] for c in digits)
for c in digits:
    w,left=f['hmtx'][c]
    f['hmtx'][c]=(width,left+(width-w)//2)
f.save(out)
