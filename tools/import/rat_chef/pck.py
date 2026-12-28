import struct,sys,os
def index(p):
    f=open(p,'rb'); f.seek(-12,2); size,magic=struct.unpack('<Q4s',f.read(12)); end=f.tell()
    if magic!=b'GDPC': return f,None,[]
    base=end-12-size; f.seek(base)
    h=f.read(20); m,ver,a,b,c=struct.unpack('<4sIIII',h)
    flags=0;off=0;dirp=None
    if ver>=2: flags,off=struct.unpack('<IQ',f.read(12))
    if ver>=3: dirp,=struct.unpack('<Q',f.read(8))
    f.read(64)
    if dirp is not None: f.seek(base+dirp)
    fb=(base+off) if flags&2 else off
    n,=struct.unpack('<I',f.read(4))
    info=dict(magic=m,format=ver,godot=(a,b,c),flags=flags,count=n)
    if flags&1: info['ENCRYPTED_DIR']=True; return f,info,[]
    out=[]
    for i in range(n):
        l,=struct.unpack('<I',f.read(4)); name=f.read(l).rstrip(b'\0').decode()
        o,s=struct.unpack('<QQ',f.read(16)); f.read(16); fl=struct.unpack('<I',f.read(4))[0] if ver>=2 else 0
        out.append((name,fb+o if ver>=2 else o,s,fl))
    return f,info,out
if __name__=='__main__':
    f,info,l=index(sys.argv[1]); print(info,'encrypted files:',sum(x[3]&1 for x in l))
    for x in sorted(l): print(x[2],x[3],x[0])
