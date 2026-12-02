"""Create an original landscape gradient backdrop using the standard library."""
import struct
import sys
import zlib
from pathlib import Path
w,h=640,360
def chunk(tag,data):
    return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data)&0xffffffff)
rows=[]
for y in range(h):
    row=bytearray([0])
    for x in range(w):
        t=y/(h-1)
        glow=max(0.0,1.0-((x-w*.72)**2+(y-h*.18)**2)**.5/310)
        r=int(12+12*t+18*glow)
        g=int(28+29*t+45*glow)
        b=int(48+30*t+37*glow)
        # Sparse decorative stars near the margins, away from menu labels.
        if (x<90 or x>550 or y<25) and (x*37+y*97)%997==0:
            r,g,b=109,187,190
        row.extend((r,g,b))
    rows.append(row)
p=Path(sys.argv[1])
p.parent.mkdir(parents=True,exist_ok=True)
p.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",w,h,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(b"".join(rows)))+chunk(b"IEND",b""))
print("PASS: original landscape background")
