"""Cuts somebody out of their green screen: cut(title, from, to, fps) gives RGBA pictures. Used by film_jerma.py.
How much of a pixel is him is worked out from how much of the backdrop's green is missing there: pixel = him * a + backdrop * (1 - a). So dark
hair and jeans stay whole and what moves fast stays soft. The backdrop is measured in the same picture, all round him, with his shadow on it."""
import subprocess,os,tempfile,numpy as np
from scipy import ndimage as nd
D='D:/Jerma Green Screen/Jerma_Green_Screen_%s.mp4'
W,H=1280,720
C=os.path.join(tempfile.gettempdir(),'jerma_plates2'); os.makedirs(C,exist_ok=True)
def read(title,t0,n,fps,flt=''):
    p=subprocess.run(['ffmpeg','-v','quiet','-ss',str(t0),'-i',D%title,'-vf',f'fps={fps}{flt}','-frames:v',str(n),'-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE)
    return np.frombuffer(p.stdout,np.uint8).reshape(-1,H,W,3)
def over(f): return f[...,1]-np.maximum(f[...,0],f[...,2]) # How much more green than anything else.
def plate(title):
    """The empty backdrop of a clip, put together from moments when he stood somewhere else, and where it is."""
    p=os.path.join(C,''.join(c if c.isalnum() else '_' for c in title)+'.npz')
    if os.path.exists(p): z=np.load(p); return z['b'],z['ok']
    d=float(subprocess.run(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',D%title],stdout=subprocess.PIPE).stdout)
    F=[read(title,d*(i+.3)/24.5,1,30) for i in range(24)]; F=np.array([f[0] for f in F if len(f)],np.float32); g=over(F)
    o=np.argsort(g,0)[-max(2,len(F)//4):]; b=np.take_along_axis(F,o[...,None],0).mean(0)
    ok=nd.binary_erosion(nd.binary_fill_holes((over(b)>.2*b[...,1])&(b[...,1]>60)),iterations=2,border_value=1); np.savez(p,b=b,ok=ok); return b,ok
def matte(f,B,ok,wide=False):
    """wide: for limbs that fly far from him and blur: looks further out, and shows faint blur more strongly."""
    m=170 if wide else 70
    f=f.astype(np.float32); a0=1-over(f)/np.maximum(over(B),12); a0[~ok]=0
    # The rough shape first, to know where there surely is only backdrop.
    solid=nd.binary_opening(a0>.55,iterations=2); lab,n=nd.label(nd.binary_dilation(solid,iterations=6))
    if n==0: return None
    s=nd.sum_labels(solid,lab,np.arange(1,n+1)); him=lab==1+int(s.argmax())
    ys,xs=np.where(him); y0,y1,x0,x1=max(0,ys.min()-m),min(H,ys.max()+m+1),max(0,xs.min()-m),min(W,xs.max()+m+1); c=np.s_[y0:y1,x0:x1]
    f,B,ok,him,a0=f[c],B[c],ok[c],him[c],a0[c]
    near=nd.binary_dilation(nd.binary_opening(a0>.4)&nd.binary_dilation(him,iterations=14),iterations=7)|him
    if wide: near|=nd.binary_dilation(nd.binary_opening(a0>.22)&nd.binary_dilation(him,iterations=130),iterations=6)
    bare=(ok&~near).astype(np.float32); q=[]
    for sig in (9,28): # Shadow and all: from close by where there is enough of it, else from further away.
        w=nd.gaussian_filter(bare,sig); q.append((w,np.stack([nd.gaussian_filter((f[...,i]/np.maximum(B[...,i],8))*bare,sig) for i in range(3)],-1)))
    k=np.clip(q[0][0]/.12,0,1)[...,None]; r=k*q[0][1]/np.maximum(q[0][0],1e-4)[...,None]+(1-k)*np.where(q[1][0][...,None]>1e-3,q[1][1]/np.maximum(q[1][0],1e-3)[...,None],1)
    b=B*np.clip(r,.35,1.2); a=1-over(f)/np.maximum(over(b),10); a[~ok]=0
    a=np.clip((a-.07)/(.5-.07),0,1) if wide else np.clip((a-.11)/(.85-.11),0,1)
    lab,n=nd.label(nd.binary_dilation(a>.12,iterations=4)); s=nd.sum_labels(a>.4,lab,np.arange(1,n+1)); main=lab==1+int(s.argmax())
    close=nd.binary_dilation(main[::3,::3],iterations=28).repeat(3,0).repeat(3,1)[:a.shape[0],:a.shape[1]] # A foot too fast for the camera hangs on by nothing.
    keep=main.copy()
    edge=np.zeros(a.shape,bool); edge[-3:]=y1==H; edge[:,-3:]|=x1==W; edge[:,:3]|=x0==0 # The floor of the studio, a curtain.
    for i in np.where(s>120)[0]:
        q=lab==i+1
        if close[q].any() and not edge[q].any(): keep|=q
    a[~nd.binary_dilation(keep,iterations=2)]=0
    fill=None
    if wide: # An ankle that blurred away between shoe and leg: close the gap there, and only there, with the colours on both sides of it.
        big=nd.binary_dilation(a>.3,iterations=1); lab,n=nd.label(big); s=nd.sum_labels(big,lab,np.arange(1,n+1)); loose=np.zeros(a.shape,bool)
        for i in np.where(s>60)[0]:
            if s[i]<s.max(): loose|=lab==i+1
        if loose.any():
            y,x=np.ogrid[-32:33,-32:33]; shut=nd.grey_closing(a,footprint=x*x+y*y<=32*32); spot=nd.gaussian_filter(nd.binary_dilation(loose,iterations=34).astype(np.float32),3)
            more=np.clip(shut*spot-a,0,1); fill=more>.05; a=np.maximum(a,nd.gaussian_filter(a+more,2.0)*fill)
    g=(f-(1-a[...,None])*b)/np.maximum(a,.25)[...,None]; g=np.clip(g,0,255); g[...,1]=np.minimum(g[...,1],(np.maximum(g[...,0],g[...,2])*.5+np.minimum(g[...,0],g[...,2])*.5)*1.02)
    if fill is not None:
        w=np.where(fill,0,a); q=nd.gaussian_filter(w,9)+1e-3; near=np.stack([nd.gaussian_filter(g[...,i]*w,9)/q for i in range(3)],-1); g=np.where(fill[...,None],near,g)
    out=np.zeros((H,W,4),np.uint8); out[c]=np.dstack([g,a*255]).astype(np.uint8); return out
def cut(title,t0,t1,fps,wide=False):
    B,ok=plate(title); r=[matte(f,B,ok,wide) for f in read(title,t0,int(round((t1-t0)*fps)),fps)]
    return np.array([x if x is not None else np.zeros((H,W,4),np.uint8) for x in r])
def box(a,th=100):
    ys,xs=np.where(a>th); return (xs.min(),ys.min(),xs.max()+1,ys.max()+1) if len(xs) else (0,0,1,1)
