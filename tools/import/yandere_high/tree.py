import sys,pickle
sys.path.insert(0,'C:/Games/_devtools/unitypy')
import numpy as np
r=pickle.load(open(sys.argv[1],'rb')); G,T=r['GameObject'],r['Transform']
g2t={t['m_GameObject']['m_PathID']:i for i,t in T.items()}
mf={m['m_GameObject']['m_PathID']:m for m in r['MeshFilter'].values()}; mr={m['m_GameObject']['m_PathID']:m for m in r['MeshRenderer'].values()}
W={}
def M(t):
    q=t['m_LocalRotation'];x,y,z,w=q['x'],q['y'],q['z'],q['w'];s=t['m_LocalScale'];p=t['m_LocalPosition']
    m=np.eye(4); m[:3,:3]=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])*[s['x'],s['y'],s['z']]; m[:3,3]=p['x'],p['y'],p['z']; return m
sub={}
def walk(i,pm,act):
    t=T[i]; g=G[t['m_GameObject']['m_PathID']]; m=pm@M(t); a=act and g['m_IsActive']; W[i]=(m,a)
    gid=t['m_GameObject']['m_PathID']; n=[0,0,[]]
    if gid in mr and gid in mf:
        ok=a and mr[gid]['m_Enabled']; n[0]+=ok; n[1]+=not ok
        if ok: n[2].append(m[:3,3])
    for c in t['m_Children']:
        k=walk(c['m_PathID'],m,a); n[0]+=k[0]; n[1]+=k[1]; n[2]+=k[2]
    sub[i]=n; return n
sys.setrecursionlimit(9999)
roots=[i for i,t in T.items() if t['m_Father']['m_PathID']==0]
for i in roots: walk(i,np.eye(4),True)
mind=int(sys.argv[2]); depth=int(sys.argv[3]); only=sys.argv[4:] 
def show(i,d):
    n=sub[i]; t=T[i]; g=G[t['m_GameObject']['m_PathID']]
    if n[0]+n[1]<mind: return
    b=''
    if n[2]: p=np.array(n[2]); b='%s..%s'%(p.min(0).round().astype(int).tolist(),p.max(0).round().astype(int).tolist())
    print('  '*d+g['m_Name'],'' if W[i][1] else 'OFF','L%d'%g['m_Layer'],'on',n[0],'off',n[1],b,'kids',len(t['m_Children']))
    if d<depth:
        for c in t['m_Children']: show(c['m_PathID'],d+1)
if only:
    for i in T:
        if G[T[i]['m_GameObject']['m_PathID']]['m_Name'] in only: show(i,0)
else:
    print('ext',r['ext'])
    for i in roots: show(i,0)
    for k in('LODGroup','Terrain','RenderSettings'): print(k,str(list(r.get(k,{}).values())[:1])[:1500])
