import sys,collections
def parse(d,extra,x81=True):
    p=0;ops=[];name='';out=bytearray()
    def u8():
        nonlocal p;p+=1;return d[p-1]
    def u16():return u8()<<8|u8()
    def st():
        nonlocal p;e=d.index(0,p);s=d[p:e].decode('cp1252');p=e+1;return s
    while 1:
        q=p;o=u8();ops.append(o)
        if o==0:
            out+=b'\0';break
        if o==1:
            for _ in range(u8()):u16();u8()
        elif o==2:name=st()
        elif o==5:
            for _ in range(u8()):u16()
        elif o in(14,15,19,28,29,39,69,75,81,95):u8()
        elif o in(17,18,21,22,23,27,62,64,73,74,89,90):pass
        elif o in(24,60,61,65,66,67,68,70,71,72,82):u16()
        elif 30<=o<=34:st()
        elif o in(40,41):
            for _ in range(u8()):u16();u16()
        elif o in(77,92):
            u16();u16()
            if o==92:u16()
            for _ in range(u8()+1):u16()
        elif o==78:u16();u8();[u8() for _ in range(extra)]
        elif o==79:
            u16();u16();u8();[u8() for _ in range(extra)]
            for _ in range(u8()):u16()
        elif o==249:
            for _ in range(u8()):
                s=u8();u8();u16();st() if s else (u16(),u16())
        else:return None,ops,name
        if o not in(78,79):out+=d[q:p]
    return (p==len(d)),ops,name,out
R=[l.rstrip('\n').split('\t') for l in open(sys.argv[1]) if l.startswith('D\t')]

f=open(sys.argv[2],'w');bad=0
for _,i,c,h in R:
    try:r=parse(bytes.fromhex(h),1)
    except Exception as e:r=(False,)
    if r[0] is not True:bad+=1;print('bad',i,h[:80]);continue
    f.write(i+'\t'+r[3].hex()+'\n')
print(len(R),'defs, bad',bad)
