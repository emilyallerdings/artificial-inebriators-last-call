"""Takes the school out of Yandere Simulator: export.py <level12.pkl> <..._Data> <folder with lib.py> <out>. Unity looks along +z, Godot along -z, so z is turned round."""
import sys,os,collections,re,json,math,time; sys.path.insert(0,sys.argv[3])
from lib import *
from PIL import Image
OUT=sys.argv[4]; STILL='still' in sys.argv # Pictures as they are: half the time.
os.makedirs(OUT+'/tex',exist_ok=True); T0=time.time()
S=School(sys.argv[1],sys.argv[2])
# --- What comes along --------------------------------------------------------------------------------------------------
ROOTS={'NewSchoolProps','TreeCorridor','Flowers','OutsideOfSchool','WoodenDeck','JapaneseGardenEast','JapaneseGardenWest','Gym','School','Schoolgrounds','WestHallProps','PoolArea','EatingArea','Buckets'}
ON=re.compile(r'\(Modern|ModernDay|^InfoClubProps$|^GymCeiling$')            # The present day, not the game's 1980s mode.
OFF=re.compile(r"Eighties|1989|^Sociology|^NewspaperClub$|^Plushies$|OldPlushies|^HidingSpot$|Electrocution|^ClubPosters$|^Photo$|^PhotoMesh$|^PhotoDisplay|Uniform|^Swimsuit|^Skirt|GymTop|Bloomers|Mannequin(?!Head|Stand)|Miyuki|Chibi|LifeNote|Robot_Chan|^Robot$|^Console$|Vision-Blocking|^Blood|^Gas$|^Brown$|Carrot|^Hole$|ParticleDimension|Smartphone|StolenPhone|AnswerSheet|Purse|Senpai|Rival|RomanticNote|^GiftTop|FakeRat|Anime Poster|SewBikini|Figure|magicalgirl|PalaChiib|BrookHair|_Looker_|CounselorHair|GlassesMesh|InfoChan|Yancord|Hairpin|FrostOverlay|WebcamFeed|Pupil|FoamWaves|Caustic|Highlight|PolesWithBanner|MetalDetector|SecurityCamera|Bug(Mesh)?$|ChairDoorBlockers|Raibaru|Poison|Knife|Weapon|^Quad$|FoldedShirt|SchoolShoe|Delinquent|Sukeban|GirlBench|ShatteredGlass|BrokenGlass|Eyewitness|Grass(Gener|Blade)|FakeStudent|Osana|Doll")
TEX_OFF=re.compile(r"^\d+$|Doll|[Mm]agical[Gg]irl|MagicalGirl|Bloomers|swimwear|schoolwear|ZTR$|^Casual|Bra$|^Miyuki|^LifeCover|^LifeSpine|^Study|^Portrait Painting [135]|Hallway Posters (13|25)|POOL.S CLOSED|^Bake Sale [12]\d|Uniform|Founder|^Chibi|^skin|ayanoskin|YandereFace|Tree Painting [35]$|Plushie|Hair|^hair|Robot_Chan|IndecipherablePaperTexture1|Cassiebody|^Taro|VictoriaLand|ChipDoll|DollNami|Mermaid|HauntedPainting|Dark Canvas|Anime Canvas|YTAcc")
def skip(p,n,g):
    if p.split('/')[1] not in ROOTS: return True
    if OFF.search(n): return True
    return not (g['m_IsActive'] or ON.search(n))
# Doors stand open.
def door(p,n):
    a=p.split('/'); up=a[-2] if len(a)>1 else ''
    if up.startswith('Sliding'): 
        if n=='LeftDoor': return 'slide',1.02
        if n=='RightDoor': return 'slide',-1.02
    if n.startswith('Door 3') or n=='LeftDoor' and up.startswith('ShedDoor'): return 'turn',-97 if n!='LeftDoor' else 100
    if n.startswith('Door 2') or n=='RightDoor' and up.startswith('ShedDoor'): return 'turn',97 if n!='RightDoor' else -100
    if n=='Hinge': return 'turn',85
    if n=='GreenHouseLeftDoorMesh': return 'turn',-95
    if n=='GreenHouseRightDoorMesh': return 'turn',95
# --- Materials ---------------------------------------------------------------------------------------------------------
mats={}; texs={}
def material(k):
    if k in mats: return mats[k]
    o=S.obj(k); r=None
    if o is not None:
        m=o.read(); sh=m.m_Shader.read(); sn=getattr(sh.m_ParsedForm,'m_Name','') if getattr(sh,'m_ParsedForm',None) else sh.m_Name
        P=m.m_SavedProperties; f=dict(P.m_Floats); c={a:(x.r,x.g,x.b,x.a) for a,x in P.m_Colors}; tx=dict(P.m_TexEnvs)
        t=next((tx[a] for a in('_MainTex','_Diffuse') if a in tx and tx[a].m_Texture.m_PathID),None); name=None; st=(1,1,0,0)
        if t is not None and t.m_Texture.type.name=='Texture2D':
            q=t.m_Texture.deref(); key=(q.assets_file.name,q.path_id); st=(t.m_Scale.x,t.m_Scale.y,t.m_Offset.x,t.m_Offset.y)
            if key not in texs: d=q.read(); texs[key]={'name':d.m_Name,'src':(d.m_Width,d.m_Height),'obj':d,'m':0.0,'area':0.0}
            name=key
        col=c.get('_Color',(1,1,1,1)); mode=int(f.get('_Mode',0)) if sn.startswith('Standard') else 0
        kind='o'
        if 'Cutout' in sn or 'Cutoff' in sn or 'Leaves' in sn or mode==1: kind='c'
        elif 'Transparent' in sn or 'Additive' in sn or 'Refract' in sn or mode in(2,3): kind='t'
        glow=1.0 if sn.startswith('Unlit') or 'Self-Illumin' in sn or 'Additive' in sn else 0.0
        if 'Water' in sn and 'Fountain' not in sn or sn.endswith('FountainMainWater') or m.m_Name in('PondWater',) : kind='w'
        elif 'Fountain/' in sn: kind='x'
        if name and TEX_OFF.search(texs[name]['name']) or 'GrassBlades' in sn or 'Outline Overlay' in sn: kind='x'
        if '1980' in m.m_Name: kind='x'
        r={'name':m.m_Name,'sh':sn,'tex':name,'st':st,'col':col,'kind':kind,'glow':glow,'cut':f.get('_Cutoff',.5)}
    mats[k]=r; return r
# --- Pieces ------------------------------------------------------------------------------------------------------------
shapes={}; insts=[]; dropped=collections.Counter(); flip=np.diag([1.,1.,-1.,1.])
used=set()
def piece(p,g,M,M0):
    q=S.parts(g)
    if not q: dropped['mesh']+=1; return
    k,m,l,bat=q; keep=[]
    for i,x in l:
        a=material(x)
        if a is None or a['kind']=='x': dropped['look']+=1; continue
        if len(m['t'][i]): keep.append((i,x))
    if not keep: return
    if bat:
        idx=np.unique(np.concatenate([m['t'][i].ravel() for i,_ in keep])); inv=np.linalg.inv(M0); v=m['v'][idx]@inv[:3,:3].T+inv[:3,3]
        sc=np.abs(M0[:3,:3]).max()
        key=('b',len(idx),tuple(len(m['t'][i]) for i,_ in keep),tuple(x for _,x in keep),tuple(np.round((v.min(0)*sc)*200).astype(int)),tuple(np.round((v.max(0)*sc)*200).astype(int)),np.linalg.det(M)<0)
    else: key=(k,tuple(keep),np.linalg.det(M)<0)
    if key not in shapes:
        idx=np.unique(np.concatenate([m['t'][i].ravel() for i,_ in keep])); re_=np.zeros(len(m['v']),int); re_[idx]=np.arange(len(idx)); v=m['v'][idx]; n=m['n'][idx] if m['n'] is not None else np.zeros_like(v)
        if bat: inv=np.linalg.inv(M0); v=v@inv[:3,:3].T+inv[:3,3]; n=n@M0[:3,:3]
        uv=m['uv'][idx] if m['uv'] is not None else np.zeros((len(idx),2),np.float32)
        shapes[key]={'v':v.astype(np.float64),'n':n,'uv':uv,'s':[(re_[m['t'][i]],x) for i,x in keep],'name':p.split('/')[-1],'neg':np.linalg.det(M)<0,'t':sum(len(m['t'][i]) for i,_ in keep)}
    insts.append((key,M,p))
def go(i,path,M,moved):
    t=S.T[i]; g=t['m_GameObject']['m_PathID']; o=S.G[g]; n=o['m_Name']; path=path+'/'+n
    if skip(path,n,o): return
    if abs(np.linalg.det(S.W[i][0][:3,:3]))<1e-12: return # Squeezed to nothing: not to be seen.
    L=np.linalg.inv(S.W[t['m_Father']['m_PathID']][0])@S.W[i][0] if t['m_Father']['m_PathID'] else S.W[i][0]
    M=M@L; d=door(path,n)
    if d:
        D=np.eye(4)
        if d[0]=='slide': M=M.copy(); M[:3,3]+=M[:3,0]/np.linalg.norm(M[:3,0])*d[1]
        else: a=math.radians(d[1]); D[0,0]=D[2,2]=math.cos(a); D[0,2]=math.sin(a); D[2,0]=-math.sin(a); M=M@D
        moved=True
    used.add(g); 
    if moved: doors.add(g)
    if g in S.mr and g in S.mf and S.mr[g]['m_Enabled'] and o['m_Layer'] not in(9,): piece(path,g,M,S.W[i][0])
    for c in t['m_Children']: go(c['m_PathID'],path,M,moved)
doors=set()
for i in S.roots: go(i,'',np.eye(4),False)
print('pieces',len(insts),'shapes',len(shapes),'tris',sum(shapes[k]['t'] for k,_,_ in insts),'unique',sum(s['t'] for s in shapes.values()),dict(dropped),round(time.time()-T0))
# --- How sharp each picture has to be, and into which pile it goes --------------------------------------------------------
def sc(M): return np.cbrt(abs(np.linalg.det(M[:3,:3])))
big={}
for k,M,_ in insts: big[k]=max(big.get(k,0),sc(M))
for k,s in shapes.items():
    for t,x in s['s']:
        a=material(x)
        if not a['tex']: continue
        e=s['v'][t[:,1]]-s['v'][t[:,0]]; f=s['v'][t[:,2]]-s['v'][t[:,0]]; A=np.linalg.norm(np.cross(e,f),axis=1)*big[k]**2
        u=s['uv'][t[:,1]]-s['uv'][t[:,0]]; w=s['uv'][t[:,2]]-s['uv'][t[:,0]]; U=np.abs(u[:,0]*w[:,1]-u[:,1]*w[:,0])*abs(a['st'][0]*a['st'][1])
        ok=U>1e-9
        if ok.any(): o=texs[a['tex']]; o['m']=max(o['m'],math.sqrt(A[ok].sum()/U[ok].sum())); o['kinds']=o.get('kinds',set())|{a['kind']}
piles=collections.defaultdict(list); layer={}
def pile(texkey,kind):
    k=(texkey,kind)
    if k in layer: return layer[k]
    if texkey is None: size=256; im=Image.new('RGBA',(8,8),(255,255,255,255))
    else:
        o=texs[texkey]; want=o['m']*170; size=256 if want<=300 or max(o['src'])<=256 else 512 if want<=1000 or max(o['src'])<=512 else 1024
        im=o['obj'].image.convert('RGBA') if not STILL or kind=='t' else None
    if kind=='t':
        size=min(size,512); al=np.asarray(im.getchannel('A')); mid=((al>25)&(al<230)).mean()
        if texkey is not None and (al<25).mean()>.02 and mid<.25: kind='c'
        elif texkey is not None and (al>=230).mean()>.98: pass
    if kind=='c': size=min(size,512)
    if kind=='t': size=256
    k2=(texkey,kind)
    if k2 not in layer:
        name=kind+str(size); im=None if STILL else im.resize((size,size),Image.LANCZOS)
        if kind=='o' and im: im=im.convert('RGB')
        L=len(piles[name]); im and im.save('%s/tex/%s_%04d.png'%(OUT,name,L),compress_level=1); piles[name].append(texs[texkey]['name'] if texkey else 'white'); layer[k2]=(name,L)
    layer[k]=layer[k2]; return layer[k]
# --- Pieces into cells ------------------------------------------------------------------------------------------------------
blob=[]; off=0
def put(a):
    global off
    b=np.ascontiguousarray(a).tobytes(); r=off; blob.append(b); off+=len(b); return r
def surfaces(s):
    """Per pile: vertices, normals, uv, layer and glow, colour, indices."""
    if 'surf' in s: return s['surf']
    by=collections.defaultdict(list)
    for t,x in s['s']:
        a=material(x)
        if a['kind']=='w': name,L='w256',0
        else: name,L=pile(a['tex'],a['kind'])
        idx,ri=np.unique(t.ravel(),return_inverse=True); ri=ri.reshape(-1,3)
        uv=s['uv'][idx]*a['st'][:2]+a['st'][2:]; uv=np.stack([uv[:,0],1-uv[:,1]],1)
        c=np.clip(np.array(a['col']),0,1); c=(c*255).astype(np.uint8)
        by[name].append((s['v'][idx],s['n'][idx],uv,np.tile([L,a['glow']],(len(idx),1)),np.tile(c,(len(idx),1)),ri))
    r={}
    for n,l in by.items():
        o=0; T=[]
        for e in l: T.append(e[5]+o); o+=len(e[0])
        r[n]=[np.concatenate([e[j] for e in l]) for j in range(5)]+[np.concatenate(T)]
    s['surf']=r; return r
def world(sf,M,neg):
    """A piece where it stands, in Godot's way round. Unity's front faces are clockwise, and so are Godot's; turning z round flips them once, a mirrored piece once more."""
    F=flip@M; N=np.linalg.inv(F[:3,:3]).T; v=sf[0]@F[:3,:3].T+F[:3,3]; n=sf[1]@N.T; n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
    return [v.astype(np.float32),n.astype(np.float32),sf[2].astype(np.float32),sf[3].astype(np.float32),sf[4],sf[5] if neg else sf[5][:,::-1]]
def level(y): return 0 if y<3.7 else 1 if y<7.7 else 2 if y<11.7 else 3
cnt=collections.Counter(k for k,_,_ in insts); merged=collections.defaultdict(list); many=collections.defaultdict(list); solid=[]; low=[]
WALL=re.compile(r'Wall|Floor|Ceiling|Roof|Column|Walkway|Ground|ground|_hill|Dirt Path|Plaza|Stage|Gym|Bridge|Road|Cobble|Fence|Rail|Awning|Pillar|Gazibo|GreenHouse|TeaHouse|ShowerStall|Hedge|hedge|Pool|Window|Exterior|Interior|Bleachers|Brick|Track|Entrance|Border|Trellis|Torii|Pond|Deck|Vent|Unit|Panel|garden|Garden|Dumpster|Rock|Machine')
NOT=re.compile(r'Staircase|[Aa]rch|Water|LaneLine|Sign|Books|Leaves|Fence_Leaves|Flags|petal|Petal|Handle|Tape|Paper|Switch|Trellis|Window(Curtain|_Light)|Door|Curtain|Trash|Poster|HedgeLeaves|flower|Flower|Protection')
box=[1e9,-1e9]
for k,M,p in insts:
    s=shapes[k]; F=flip@M; c=np.array([[x,y,z] for x in(0,1) for y in(0,1) for z in(0,1)]); lo,hi=s['v'].min(0),s['v'].max(0); w=(lo+c*(hi-lo))@F[:3,:3].T+F[:3,3]; a,b=w.min(0),w.max(0); d=(b-a).max(); mid=(a+b)/2
    size='S' if d<.45 else 'M' if d<1.7 else 'L'; far=max(abs(mid[0])-80,abs(mid[2]+24)-125)>0
    cell=('far',) if far else (int(mid[0]//(16 if size!='S' else 12)),level(mid[1]) ,int(mid[2]//(16 if size!='S' else 12)))
    nm=p.split('/')[-1]
    if not far and s['t']<2500 and d>=.45 and WALL.search(nm) and not NOT.search(nm) and not doors.intersection(()):
        for n,sf in surfaces(s).items():
            if n[0] in 'oct' and not (n[0]=='c' and not re.search('Fence|Rail|Chain',nm)): v=world(sf,M,s['neg']); solid.append(v[0][v[5]].reshape(-1,9))
    if s['t']>=140 and cnt[k]>=4 and not far: many[(k,cell,size)].append(F)
    else:
        for n,sf in surfaces(s).items(): merged[(cell,size,n)].append(world(sf,M,s['neg']))
J={'piles':{n:len(l) for n,l in piles.items()},'cells':[],'shapes':[],'many':[],'boxes':[],'solid':None}
def arrays(l):
    o=0; T=[]
    for e in l: T.append(e[5]+o); o+=len(e[0])
    V=[np.concatenate([e[j] for e in l]) for j in range(5)]; I=np.concatenate(T).astype(np.int32)
    return {'n':len(V[0]),'i':I.size,'at':[put(V[0].astype('<f4')),put(V[1].astype('<f4')),put(V[2].astype('<f4')),put(V[3].astype('<f4')),put(V[4]),put(I)]}
for (cell,size,n),l in merged.items(): J['cells'].append({'cell':'_'.join(map(str,cell)),'size':size,'pile':n,**arrays(l)})
ids={}
for (k,cell,size),l in many.items():
    if k not in ids:
        s=shapes[k]; ids[k]=len(J['shapes']); sf=[]
        for n,x in surfaces(s).items():
            y=[x[0].astype(np.float32),x[1].astype(np.float32),x[2].astype(np.float32),x[3].astype(np.float32),x[4],x[5]]
            if s['neg']: # Mirrored: the picture of it is turned round instead, so that its place is a plain one.
                y[0]=y[0]*[-1,1,1]; y[1]=y[1]*[-1,1,1]
            else: y[0]=y[0]*[1,1,-1]; y[1]=y[1]*[1,1,-1]; y[5]=y[5][:,::-1]
            if s['neg']: y[5]=y[5][:,::-1]
            sf.append({'pile':n,**arrays([y])})
        J['shapes'].append({'name':s['name'],'surf':sf})
    fix=np.diag([-1.,1,1,1]) if shapes[k]['neg'] else np.diag([1.,1,-1,1])
    X=np.array([(F@fix)[:3,:].T.ravel() for F in l],dtype='<f4') # Columns x, y, z, origin.
    J['many'].append({'shape':ids[k],'size':size,'n':len(l),'at':put(X)})
print('merged tris',sum(c['i'] for c in J['cells'])//3,'verts',sum(c['n'] for c in J['cells']),'cells',len(J['cells']),'| shapes',len(ids),'verts',sum(f['n'] for s in J['shapes'] for f in s['surf']),'groups',len(J['many']),'inst',sum(m['n'] for m in J['many']))
# --- What stops people: the game's own boxes, without doors, and the walls and floors one sees --------------------------------
for b in S.r['BoxCollider'].values():
    g=b['m_GameObject']['m_PathID']
    if g not in used or g in doors or not b['m_Enabled'] or b.get('m_IsTrigger') or 'Blocker' in S.G[g]['m_Name']: continue
    M=S.W[S.g2t[g]][0]; c,s=b['m_Center'],b['m_Size']; C=M@[c['x'],c['y'],c['z'],1]; A=M[:3,:3]; l=np.linalg.norm(A,axis=0); R=A/np.maximum(l,1e-9); ext=l*np.abs([s['x'],s['y'],s['z']])
    if ext.max()<.3 or np.sort(ext)[1]<.05: continue
    if np.linalg.det(R)<0: R=R*[1,1,-1]
    f=np.diag([1.,1,-1]); R=f@R@f
    J['boxes'].append([S.G[g]['m_Name'],S.G[g]['m_Layer'],[round(float(x),4) for x in [*R.T.ravel(),*(f@C[:3]),*ext]]])
for b in S.r['MeshCollider'].values():
    g=b['m_GameObject']['m_PathID']
    if g not in used or g in doors or not b['m_Enabled'] or b.get('m_IsTrigger'): continue
    me=b['m_Mesh']; m=S.mesh((me['m_FileID'],me['m_PathID']))
    if not m or 'Combined' in m['name']: continue
    F=flip@S.W[S.g2t[g]][0]; v=m['v']@F[:3,:3].T+F[:3,3]
    solid.append(v[np.concatenate(m['t'])].reshape(-1,9))
Q=np.concatenate(solid).astype('<f4'); J['solid']={'n':len(Q),'at':put(Q)}
print('boxes',len(J['boxes']),'solid tris',len(Q)); print({n:len(l) for n,l in piles.items()})
J['piles']={n:len(l) for n,l in piles.items()}
open(OUT+'/data.bin','wb').write(b''.join(blob)); json.dump(J,open(OUT+'/school.json','w')); json.dump(piles,open(OUT+'/piles.json','w'),indent=0)
print('MB',off/1e6,'s',round(time.time()-T0))
