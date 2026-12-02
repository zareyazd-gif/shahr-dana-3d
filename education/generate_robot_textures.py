"""Generate original small robot face and side PNGs, without external assets."""
import struct
import sys
import zlib
from pathlib import Path

def png(path, face):
    size = 64
    pixels = []
    for y in range(size):
        row = bytearray()
        for x in range(size):
            c = (22, 56, 76)
            if 4 <= x < 60 and 4 <= y < 60:
                c = (48, 147, 168)
            if 8 <= x < 56 and 10 <= y < 52:
                c = (11, 34, 57)
            if face:
                if 15 <= y < 29 and (15 <= x < 26 or 38 <= x < 49):
                    c = (137, 255, 232)
                if (36 <= y < 40 and 21 <= x < 43) or (33 <= y < 36 and (18 <= x < 22 or 42 <= x < 46)):
                    c = (255, 209, 99)
            elif 17 <= x < 47 and 18 <= y < 46:
                c = (45, 193, 205) if (x+y)//5%2 else (24, 101, 140)
            if 27 <= x < 37 and 4 <= y < 9:
                c = (255, 209, 99)
            row.extend(c)
        pixels.append(b"\x00"+row)
    def chunk(tag, data):
        return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data)&0xffffffff)
    data=b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",size,size,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(b"".join(pixels)))+chunk(b"IEND",b"")
    path.write_bytes(data)
    assert path.stat().st_size>100

root=Path(sys.argv[1])/"textures"
root.mkdir(parents=True,exist_ok=True)
png(root/"dana_robot_face.png",True)
png(root/"dana_robot_side.png",False)
print("PASS: generated original robot textures")
