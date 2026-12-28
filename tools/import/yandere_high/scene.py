import sys,time,pickle,collections
sys.path.insert(0,'C:/Games/_devtools/unitypy')
import UnityPy
D=sys.argv[1]; lv=sys.argv[2]; out=sys.argv[3]
if lv=='names':
    e=UnityPy.load(D+'/globalgamemanagers')
    for o in e.objects:
        if o.type.name=='BuildSettings':
            for i,s in enumerate(o.read_typetree()['scenes']): print(i,s)
    sys.exit()
t=time.time(); e=UnityPy.load(D+'/'+lv); f=list(e.files.values())[0]
c=collections.Counter(o.type.name for o in f.objects.values()); print(lv,c.most_common(45),time.time()-t)
r={'ext':[x.path for x in f.externals],'GameObject':{},'Transform':{},'MeshFilter':{},'MeshRenderer':{},'other':{}}
for i,o in f.objects.items():
    n=o.type.name
    if n in('GameObject','Transform','MeshFilter','MeshRenderer','Terrain','LODGroup','Light','MeshCollider','BoxCollider','RectTransform','RenderSettings'):
        try: d=o.read_typetree()
        except Exception as x: print('bad',n,i,x); continue
        if n=='RectTransform': n='Transform'
        r.setdefault(n,{})[i]=d
pickle.dump(r,open(out,'wb')); print('done',time.time()-t)
