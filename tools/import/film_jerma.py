"""Jerma985's film: cuts him out of his own green screen clips and packs the pictures into one sheet.
  python film_jerma.py <out folder>        (needs numpy, scipy, Pillow, ffmpeg; the clips are in D:/Jerma Green Screen)
Every action has up to five views, from the front round his left side to his back: F FL L BL B. The game mirrors them for the right side."""
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw
from green_screen import cut,box
OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True)
FPS=30000/1001; S=0.7; PAD=8; W=4096
ST='Cliche superhero landing'; TP='T-Posing'; GC='Getting chased'; CS='Chasing someone'; WB='Walk backwards and LOOK AT ME'; PU='Punching'; KI='Kicks'
FA='Falling down from a 150k feet in the air'; FJ='Falling down and jumping'; CL='Climbing'; GH='Getting hit'; PO='Point around in excitement'
# action: (pictures, share of the time at which the blow lands or None, how it is placed, {view: (clip, from, to, time of the blow, height of a standing man in pixels, mirrored)})
# placed: "fix" stays where its first picture stood, "track" follows his middle, "air" follows his middle and hangs from its lowest point; "swing" goes to and fro
A={
 'idle':(8,None,'swing',{'F':(ST,138.0,138.62,0,422,0),'FL':(TP,85.8,86.12,0,430,1),'L':(TP,81.3,82.1,0,430,0),'BL':(GC,7.5,8.0,0,440,0),'B':(WB,68.3,69.5,0,455,0)}),
 'run':(12,None,'loop',{'F':(GC,27.8,29.6,0,430,0),'FL':(CS,67.7,69.2,0,445,1),'L':('Running',62.7,65.4,0,430,0),'BL':(GC,9.1,11.5,0,445,0),'B':(CS,85,87.5,0,450,0)}),
 'rise':(4,None,'air',{'F':(ST,34.67,34.87,0,428,0),'L':(FJ,62.83,62.97,0,425,0),'B':(WB,70.0,70.5,0,455,0)}),
 'fall':(6,None,'air',{'F':(FA,58.6,59.8,0,430,0),'L':(FJ,63.17,63.33,0,425,0),'B':(WB,70.6,71.2,0,455,0)}),
 'hurt':(5,None,'fix',{'F':(GH,36.65,37.3,0,435,0),'L':(GH,40.12,40.6,0,440,0),'B':(CL,43.2,44.0,0,430,0)}),
 'fly':(8,None,'air',{'F':(FA,60,62,0,430,0),'L':(FA,118.2,120,0,430,0),'B':(WB,70.0,71.2,0,455,0)}),
 'lie':(2,None,'track',{'L':('Getting shot at 1',66,68,0,430,0)}),
 'climb':(8,None,'swing',{'F':(CL,71.3,72.3,0,430,0),'B':(CL,28.0,30.2,0,430,0)}),
 'jab':(7,.35,'fix',{'FL':(PU,48.0,48.42,48.17,430,0),'L':(PU,50.27,50.6,50.5,428,0),'B':(WB,52.68,53.35,52.95,455,0)}),
 'cross':(7,.35,'fix',{'FL':(PU,48.45,49.0,48.7,430,0),'L':(PU,50.58,51.05,50.75,428,0),'B':(WB,52.68,53.35,52.95,455,1)}),
 'kick':(9,.4,'fix',{'L':(KI,31.55,32.4,32.0,412,0),'B':(CL,45.1,46.4,45.8,430,1)}),
 'point':(8,.4,'fix',{'F':('Taunts',23.4,24.3,23.8,430,0),'L':('Spells 2',63.2,63.95,63.5,430,0),'B':(PO,41.8,43.0,42.4,445,0)}),
 'wheel':(14,None,'track',{'L':('Cartwheels',43.03,43.7,0,440,0)}),
 'summon':(8,None,'fix',{'F':('Spells 1 and powering up',138.0,139.4,0,432,0),'L':('Spells 2',62.55,63.2,0,430,0),'B':(CL,33.8,35.2,0,430,0)}),
 'dodge':(6,None,'track',{'F':('Dashing',32.95,33.5,0,440,0),'L':('Dashing',51.5,52.05,0,440,0)}),
 'pose':(8,None,'fix',{'F':(TP,38.3,39.4,0,432,0)}),
 'open':(8,None,'fix',{'L':('Picking stuff up',73.25,76.9,0,425,1)}),
 'get':(8,None,'fix',{'L':('Picking stuff up',89.4,91.5,0,425,1)}),
 'laugh':(6,None,'swing',{'L':(GH,55.6,56.42,0,430,0)}),
 'taunt':(12,None,'fix',{'F':('Taunts',22.2,24.3,0,430,0)}),
}
def mid(f):
    a=f[...,3]>100; n=a.sum(); return float((a.sum(0)*np.arange(a.shape[1])).sum()/max(n,1))
def small(f,b,m):
    c=int(m); h=np.zeros((110,100,3),np.float32); g=f[180:720,max(0,c-250):c+250]; g=g[::5,::5]; h[:g.shape[0],:g.shape[1]]=(g[...,:3]*(g[...,3:]/255.))[:110,:100]; return h
def loop(F,n):
    """The round of steps in there that closes best."""
    M=[small(f,0,mid(f)) for f in F]; best=None
    for p in range(15,26):
        for s in range(0,len(F)-p-2):
            d=sum(np.abs(M[s+k]-M[s+p+k]).mean() for k in range(0,3))
            half=np.abs(M[s]-M[s+p//2]).mean() # Not half a round.
            q=d-half*.6
            if best is None or q<best[0]: best=(q,s,p)
    q,s,p=best; print('   loop',round(q,2),'from',s,'period',p,'of',len(F)); return [s+int(round(i*p/n))%p for i in range(n)]
def job(k):
    act,v=k; n,share,how,views=A[act]; title,t0,t1,hit,tall,flip=views[v]
    F=cut(title,t0-1/FPS/2 if t0>0 else 0,t1+1/FPS,FPS,wide=act=='wheel'); L=len(F)
    if how=='loop': ix=loop(F,n)
    else:
        u=np.arange(n)/(n-1); t=t0+u*(t1-t0) if share is None else np.where(u<share,t0+u/share*(hit-t0),hit+(u-share)/(1-share)*(t1-hit))
        ix=np.clip(np.round((t-t0)*FPS).astype(int),0,L-1)
    P=[F[i] for i in ix]; m=[mid(p) for p in P]; B=[box(p[...,3]) for p in P]
    base=max(b[3] for b in B)
    if how in('fix','swing'): m=[m[0]]*n
    if how=='loop': m=[(m[i-1]+m[i]*2+m[(i+1)%n])/4 for i in range(n)]
    r=[]
    for p,c,b in zip(P,m,B):
        e=box(p[...,3],8); x0,y0,x1,y1=max(0,e[0]-2),max(0,e[1]-2),min(1280,e[2]+2),min(720,e[3]+2); q=p[y0:y1,x0:x1]
        f=q.astype(np.float32)/255; a=f[...,3:]; w,h=max(1,int(round((x1-x0)*S))),max(1,int(round((y1-y0)*S)))
        ch=[np.asarray(Image.fromarray(z.astype(np.float32)).resize((w,h),Image.LANCZOS)) for z in [f[...,0]*a[...,0],f[...,1]*a[...,0],f[...,2]*a[...,0],a[...,0]]]
        al=np.clip(ch[3],0,1); g=np.stack([np.clip(z/np.maximum(al,.02),0,1) for z in ch[:3]],-1)**.72 # Filmed rather dark.
        im=np.dstack([g,al])
        if flip: im=im[:,::-1]; left=-(x1-c)
        else: left=x0-c
        low=(b[3] if how=='air' else base)
        r.append(dict(im=(im*255).astype(np.uint8),x=left/tall*1.8,y=(low-y1)/tall*1.8,w=(x1-x0)/tall*1.8,h=(y1-y0)/tall*1.8))
    print(act,v,[f"{b[2]-b[0]}x{b[3]-b[1]}" for b in B],flush=True); return k,r
if __name__=='__main__':
    keys=[(a,v) for a in A for v in A[a][3]]
    with ThreadPoolExecutor(7) as ex: R=dict(ex.map(job,keys))
    al=[]; table={}
    V=['F','FL','L','BL','B']
    for a,(n,share,how,views) in A.items():
        first={}
        for v in views: first[v]=len(al); al+=R[(a,v)]
        near=[first[min(views,key=lambda q:(abs(V.index(q)-i),V.index(q)))] for i in range(5)]
        table[a]={'n':n,'hit':share or 0,'swing':how=='swing','views':near}
    # Shelves, tallest first.
    x=y=PAD; row=0
    for f in sorted(al,key=lambda f:-f['im'].shape[0]):
        h,w=f['im'].shape[:2]
        if x+w+PAD>W: x=PAD; y+=row+PAD; row=0
        f['px'],f['py']=x,y; x+=w+PAD; row=max(row,h)
    H=(y+row+PAD+3)//4*4; print('pictures',len(al),'sheet',W,H)
    sheet=np.zeros((H,W,4),np.uint8)
    for f in al: h,w=f['im'].shape[:2]; sheet[f['py']:f['py']+h,f['px']:f['px']+w]=f['im']
    Image.fromarray(sheet).save(OUT+'/film.webp',quality=90,method=4,exact=False)
    fr=[[f['px'],f['py'],f['im'].shape[1],f['im'].shape[0],round(f['x'],4),round(f['y'],4),round(f['w'],4),round(f['h'],4)] for f in al]
    json.dump({'size':[W,H],'frames':fr,'acts':table},open(OUT+'/film.json','w'),separators=(',',':'))
    # The small picture for the menus (goes to assets/ui/faces/jerma.png), straight from the footage because the sheet is too coarse for it.
    f=cut(ST,137.6667,138.0,3)[0]; b=box(f[...,3]); h=(b[3]-b[1])*.36; w=h*192/280; top=b[1]-h*.07; a=f[int(b[1]):int(b[1]+h*.5),:,3]; c=np.average(np.arange(a.shape[1]),weights=a.sum(0)+1e-6)
    Image.fromarray(f).crop((int(c-w/2),int(top),int(c+w/2),int(top+h))).resize((192,280),Image.LANCZOS).transpose(Image.FLIP_LEFT_RIGHT).save(OUT+'/face.png') # Mirrored: everybody looks to the right there.
    # A proof: every action, every view, the anchor in the middle.
    z=70; rows=[(a,v) for a,v in keys]; T=Image.new('RGB',(60+14*110,len(rows)*150),(120,150,120)); d=ImageDraw.Draw(T)
    for j,k in enumerate(rows):
        d.text((2,j*150+4),f'{k[0]} {k[1]}',fill=(255,255,0)); d.line((60,j*150+140,T.width,j*150+140),fill=(80,90,80))
        for i,f in enumerate(R[k]):
            im=Image.fromarray(f['im']).resize((max(1,int(f['w']*z)),max(1,int(f['h']*z)))); T.paste(im,(int(60+i*110+55+f['x']*z),int(j*150+140-f['y']*z-im.height)),im); d.line((60+i*110+55,j*150+137,60+i*110+55,j*150+143),fill=(255,0,0))
    T.save(OUT+'/proof.png')
