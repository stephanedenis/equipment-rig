#!/usr/bin/env python3
"""capture_vga.py — capture une image d'un périphérique V4L2 en PNG, sans dépendance.

Usage: python3 scripts/capture_vga.py /dev/video5 /tmp/bios.png [largeur hauteur]
"""
import ctypes, fcntl, mmap, os, select, struct, sys, zlib

QUERYCAP = 0x80685600; G_FMT = 0xC0D05604; S_FMT = 0xC0D05605
REQBUFS = 0xC0145608; QUERYBUF = 0xC0585609; QBUF = 0xC058560F
DQBUF = 0xC0585611; STREAMON = 0x40045612; STREAMOFF = 0x40045613

class TV(ctypes.Structure): _fields_=[("s",ctypes.c_long),("us",ctypes.c_long)]
class TC(ctypes.Structure):
    _fields_=[("type",ctypes.c_uint32),("flags",ctypes.c_uint32),("frames",ctypes.c_uint8),
              ("seconds",ctypes.c_uint8),("minutes",ctypes.c_uint8),("hours",ctypes.c_uint8),
              ("userbits",ctypes.c_uint8*4)]
class BUF(ctypes.Structure):
    _fields_=[("index",ctypes.c_uint32),("type",ctypes.c_uint32),("bytesused",ctypes.c_uint32),
              ("flags",ctypes.c_uint32),("field",ctypes.c_uint32),("timestamp",TV),("timecode",TC),
              ("sequence",ctypes.c_uint32),("memory",ctypes.c_uint32),("offset",ctypes.c_uint32),
              ("pad_m",ctypes.c_uint32),("length",ctypes.c_uint32),("reserved2",ctypes.c_uint32),
              ("request_fd",ctypes.c_int32)]
class PIX(ctypes.Structure):
    _fields_=[("width",ctypes.c_uint32),("height",ctypes.c_uint32),("pixelformat",ctypes.c_uint32),
              ("field",ctypes.c_uint32),("bytesperline",ctypes.c_uint32),("sizeimage",ctypes.c_uint32),
              ("colorspace",ctypes.c_uint32),("priv",ctypes.c_uint32),("flags",ctypes.c_uint32),
              ("ycbcr_enc",ctypes.c_uint32),("quantization",ctypes.c_uint32),("xfer_func",ctypes.c_uint32)]
class FMT(ctypes.Structure):
    _fields_=[("type",ctypes.c_uint32),("pad",ctypes.c_uint32),("pix",PIX),("raw",ctypes.c_uint8*152)]
class REQ(ctypes.Structure):
    _fields_=[("count",ctypes.c_uint32),("type",ctypes.c_uint32),("memory",ctypes.c_uint32),
              ("reserved",ctypes.c_uint32*2)]

def fourcc(s): return struct.unpack("<I", s.encode())[0]
def png(path,w,h,rgb):
    def ch(t,d): return struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d)&0xffffffff)
    raw=b"".join(b"\x00"+bytes(rgb[y*w*3:(y+1)*w*3]) for y in range(h))
    open(path,"wb").write(b"\x89PNG\r\n\x1a\n"+ch(b"IHDR",struct.pack(">IIBBBBB",w,h,8,2,0,0,0))
                          +ch(b"IDAT",zlib.compress(raw,6))+ch(b"IEND",b""))

dev=sys.argv[1]; out=sys.argv[2]
want=(int(sys.argv[3]),int(sys.argv[4])) if len(sys.argv)>4 else None
fd=os.open(dev,os.O_RDWR)
cap=ctypes.create_string_buffer(104); fcntl.ioctl(fd,QUERYCAP,cap)
print("device:",cap.raw[0:32].split(b"\0")[0].decode(errors="replace"))

fmt=FMT(); fmt.type=1; fcntl.ioctl(fd,G_FMT,fmt)
print("defaut: %dx%d %s" % (fmt.pix.width,fmt.pix.height,struct.pack("<I",fmt.pix.pixelformat).decode(errors="replace")))
ok=False
for pf in ("YUYV","RGB3"):
    for (w,h) in ([want] if want else []) + [(fmt.pix.width,fmt.pix.height),(640,480),(720,480)]:
        f=FMT(); f.type=1; f.pix.width=w; f.pix.height=h; f.pix.pixelformat=fourcc(pf); f.pix.field=1
        try:
            fcntl.ioctl(fd,S_FMT,f); ok=True; break
        except OSError as e: last=e
    if ok: break
if not ok: sys.exit("S_FMT impossible: %s" % last)
w,h,pf=f.pix.width,f.pix.height,f.pix.pixelformat
print("choisi: %dx%d %s" % (w,h,struct.pack("<I",pf).decode(errors="replace")))

req=REQ(1,1,1,(0,0)); fcntl.ioctl(fd,REQBUFS,req)
buf=BUF(); buf.type=1; buf.memory=1; buf.index=0
fcntl.ioctl(fd,QUERYBUF,buf)
mm=mmap.mmap(fd,buf.length,mmap.MAP_SHARED,mmap.PROT_READ|mmap.PROT_WRITE,offset=buf.offset)
fcntl.ioctl(fd,QBUF,buf); fcntl.ioctl(fd,STREAMON,ctypes.c_int(1))
select.select([fd],[],[],5)
fcntl.ioctl(fd,DQBUF,buf); data=bytes(mm[:buf.bytesused])
fcntl.ioctl(fd,STREAMOFF,ctypes.c_int(1))
print("frame: %d octets" % len(data))

rgb=bytearray(w*h*3)
if struct.pack("<I",pf)==b"YUYV":
    for y in range(h):
        line=data[y*w*2:(y+1)*w*2]
        for x in range(0,w,2):
            y0,u,y1,v=line[2*x],line[2*x+1],line[2*x+2],line[2*x+3]
            for k,yy in enumerate((y0,y1)):
                c=yy-16; d=u-128; e=v-128
                r=(298*c+409*e+128)>>8; g=(298*c-100*d-208*e+128)>>8; b=(298*c+516*d+128)>>8
                i=((y)*w+x+k)*3; rgb[i]=max(0,min(255,r)); rgb[i+1]=max(0,min(255,g)); rgb[i+2]=max(0,min(255,b))
else:
    n=min(len(data),w*h*3); rgb[:n]=data[:n]
png(out,w,h,rgb)
print("écrit:",out)
