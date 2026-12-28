"""Reading the school scene. Used by the census and the export."""
import sys,os,collections,pickle
sys.path.insert(0,'C:/Games/_devtools/unitypy')
import numpy as np, UnityPy
from UnityPy.helpers.MeshHelper import MeshHandler
HERE=os.path.dirname(os.path.abspath(__file__))
def scene(pkl):
    g={'__name__':'x'}; a=sys.argv; sys.argv=['x',pkl,'0','0','__none__']
    exec(open(HERE+'/tree.py',encoding='utf-8').read(),g); sys.argv=a; return g
class School:
    def __init__(s,pkl,D):
        g=scene(pkl); s.G,s.T,s.W,s.mf,s.mr,s.r,s.roots,s.g2t=[g[k] for k in('G','T','W','mf','mr','r','roots','g2t')]
        s.D=D; s.ext=s.r['ext']; s.env=UnityPy.load(*[D+'/'+n for n in ['globalgamemanagers.assets']+['sharedassets%d.assets'%i for i in(0,3,4,5,7,9,10,12)]+['resources.assets','level12']])
        s.fs={os.path.basename(k):v for k,v in s.env.files.items()}; s.mc={}
    def obj(s,p):
        n=s.ext[p[0]-1] if p[0] else 'level12'; f=s.fs.get(n); return f.objects.get(p[1]) if f else None
    def mesh(s,p):
        if p not in s.mc:
            o=s.obj(p)
            if o is None: s.mc[p]=None
            else:
                m=o.read(); h=MeshHandler(m); h.process(); n=h.m_VertexCount
                f=lambda a,k: np.array(a,dtype=np.float32).reshape(n,-1)[:,:k] if a is not None and len(a) else None
                s.mc[p]={'name':m.m_Name,'v':f(h.m_Vertices,3),'n':f(h.m_Normals,3),'uv':f(h.m_UV0,2),'col':f(h.m_Colors,4),'t':[np.array(t,dtype=np.int64).reshape(-1,3) for t in h.get_triangles()]}
        return s.mc[p]
    def walk(s,skip,fn):
        def go(i,path):
            t=s.T[i]; g=t['m_GameObject']['m_PathID']; n=s.G[g]['m_Name']; path=path+'/'+n
            if skip(path,n,s.G[g]): return
            if g in s.mr and g in s.mf and s.mr[g]['m_Enabled']: fn(path,g,s.W[i][0])
            for c in t['m_Children']: go(c['m_PathID'],path)
        for i in s.roots: go(i,'')
    def parts(s,g):
        """Which mesh, which pieces of it, with which material, and whether it lies in the world already."""
        r=s.mr[g]; me=s.mf[g]['m_Mesh']; p=(me['m_FileID'],me['m_PathID']); mats=[(m['m_FileID'],m['m_PathID']) for m in r['m_Materials']]; b=r['m_StaticBatchInfo']; m=s.mesh(p)
        if not m: return None
        if b['subMeshCount']: ids=range(b['firstSubMesh'],b['firstSubMesh']+b['subMeshCount'])
        else: ids=range(len(m['t']))
        return p,m,[(k,mats[min(j,len(mats)-1)]) for j,k in enumerate(ids) if mats and k<len(m['t'])],bool(b['subMeshCount'])
