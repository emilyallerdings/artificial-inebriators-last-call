import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from pck import index
f,i,l=index(sys.argv[1]); out=os.path.abspath(sys.argv[2])
for n,o,s,fl in l:
    n=n.removeprefix('res://'); p=os.path.abspath(os.path.join(out,n))
    assert p.startswith(out+os.sep),n
    os.makedirs(os.path.dirname(p),exist_ok=True); f.seek(o); open(p,'wb').write(f.read(s))
print(len(l))
