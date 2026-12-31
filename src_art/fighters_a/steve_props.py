"""Steve's things, in the shapes Minecraft Java 1.21.1 gives them (its model files, ItemModelGenerator, ShieldModel, ChickenModel, HumanoidModel).
16 of its pixels are 1 unit. The textures come from the owner's own copy of the game; they and the designs belong to Mojang.
  blender -b --factory-startup -P src_art/fighters_a/steve_props.py -- <folder with the textures> assets/weapons
"""
import bpy,sys,math
from mathutils import Matrix,Vector,Euler
TEX,OUT=sys.argv[-2:]
def wipe(): bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(tex,cull=True,glow=False):
    if tex in bpy.data.materials: return bpy.data.materials[tex]
    m=bpy.data.materials.new(tex); m.use_nodes=True; m.use_backface_culling=cull; t=m.node_tree
    b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=1
    i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(TEX+'/'+tex+'.png'); i.interpolation='Closest'
    t.links.new(i.outputs[0],b.inputs['Base Color'])
    if min(i.image.pixels[3::4])<1:
        r=t.nodes.new('ShaderNodeMath'); r.operation='ROUND'; t.links.new(i.outputs[1],r.inputs[0]); t.links.new(r.outputs[0],b.inputs['Alpha'])
    if glow: t.links.new(i.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=1
    return m
def build(name,quads,origin,parent=None,**k):
    """quads: (4 corners in game px y-up, 4 texel uvs from the top left, normal, texture)"""
    vs=[];fs=[];uv=[];mi=[];tx=[]
    for P,T,n,tex in quads:
        P=[Vector(p) for p in P]; T=list(T)
        if (P[1]-P[0]).cross(P[2]-P[0]).dot(Vector(n))<0: P.reverse();T.reverse()
        if tex not in tx: tx.append(tex)
        W,H=mat(tex,**k).node_tree.nodes['Image Texture'].image.size
        s=len(vs); fs.append((s,s+1,s+2,s+3)); mi.append(tx.index(tex))
        for p,(a,b) in zip(P,T):
            p=(p-Vector(origin))/16; vs.append((p.x,-p.z,p.y)); uv.append((a/W,1-b/H))
    me=bpy.data.meshes.new(name); me.from_pydata(vs,[],fs); L=me.uv_layers.new()
    for i,t in enumerate(uv): L.data[i].uv=t
    for t in tx: me.materials.append(mat(t))
    for p,i in zip(me.polygons,mi): p.material_index=i
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); o.parent=parent; return o
def save(n): bpy.ops.export_scene.gltf(filepath=f'{OUT}/steve_{n}.glb',export_format='GLB')
def item(n):
    wipe(); mat(n); px=list(bpy.data.images[n+'.png'].pixels)
    op=lambda x,y: 0<=x<16 and 0<=y<16 and px[((15-y)*16+x)*4+3]>0     # y down, as in the picture
    q=[]
    for z,nz in((8.5,1),(7.5,-1)): q.append(([(0,0,z),(16,0,z),(16,16,z),(0,16,z)],[(0,16),(16,16),(16,0),(0,0)],(0,0,nz),n))
    e=.02
    for y in range(16):
        for x in range(16):
            if not op(x,y): continue
            t=[(x+e,y+1-e),(x+1-e,y+1-e),(x+1-e,y+e),(x+e,y+e)]; Y=16-y
            for dx,dy in((-1,0),(1,0),(0,-1),(0,1)):
                if op(x+dx,y+dy): continue
                if dx: X=x+(dx>0); P=[(X,Y-1,7.5),(X,Y-1,8.5),(X,Y,8.5),(X,Y,7.5)]
                else: H=Y-(dy>0); P=[(x,H,8.5),(x+1,H,8.5),(x+1,H,7.5),(x,H,7.5)]
                q.append((P,t,(dx,-dy,0),n))
    build(n,q,(8,8,8)); save(n)
def cube(n):
    wipe(); C=[(x,y,z) for x in(0,16) for y in(0,16) for z in(0,16)]
    F={(0,1,0):lambda x,y,z:(x,z),(0,-1,0):lambda x,y,z:(x,16-z),(0,0,1):lambda x,y,z:(x,16-y),(0,0,-1):lambda x,y,z:(16-x,16-y),(1,0,0):lambda x,y,z:(16-z,16-y),(-1,0,0):lambda x,y,z:(z,16-y)}
    q=[]
    for nn,f in F.items():
        a=[i for i in range(3) if nn[i]][0]; b,c=[i for i in range(3) if i!=a]; P=[]
        for s,t in((0,0),(16,0),(16,16),(0,16)):
            p=[0,0,0]; p[a]=16*(nn[a]>0); p[b]=s; p[c]=t; P.append(tuple(p))
        q.append((P,[f(*p) for p in P],nn,n))
    build(n,q,(8,0,8)); save(n)
def shield():
    wipe(); root=bpy.data.objects.new('Shield',None); bpy.context.collection.objects.link(root)
    for name,(u,v),(x,y,z,w,h,d) in(('Plate',(0,0),(-6,-11,-2,12,22,1)),('Handle',(26,0),(-1,-3,-1,2,6,6))):
        P=[(x+w*(i in(1,2,5,6)),y+h*(i in(2,3,6,7)),z+d*(i>3)) for i in range(8)]
        f=[u,u+d,u+d+w,u+d+2*w,u+2*d+w,u+2*d+2*w]; g,k,l=v,v+d,v+d+h; q=[]
        for idx,(a,b,c,e),n in(((5,4,0,1),(f[1],g,f[2],k),(0,-1,0)),((2,3,7,6),(f[2],k,f[3],g),(0,1,0)),((0,4,7,3),(f[0],k,f[1],l),(-1,0,0)),((1,0,3,2),(f[1],k,f[2],l),(0,0,-1)),((5,1,2,6),(f[2],k,f[4],l),(1,0,0)),((4,5,6,7),(f[4],k,f[5],l),(0,0,1))):
            q.append(([(P[i][0],-P[i][1],-P[i][2]) for i in idx],[(c,b),(a,b),(a,e),(c,e)],(n[0],-n[1],-n[2]),'shield'))
        build(name,q,(0,0,0),root)
    save('shield')
def fire():
    wipe(); k=dict(cull=True,glow=True); first={'fire_0':16*16,'fire_1':0}; q=[]; S=1/math.cos(math.radians(22.5)); c=Vector((8,8,8))
    def T(tex,flip=False):
        b=first[tex]; t=[(0,b+16),(16,b+16),(16,b),(0,b)]; return [(16-u,v) for u,v in t] if flip else t
    for ax,at,ang,nn in(('X',8.8,-22.5,(0,0,1)),('X',7.2,22.5,(0,0,-1)),('Z',8.8,-22.5,(-1,0,0)),('Z',7.2,22.5,(1,0,0))):
        P=[(0,0,at),(16,0,at),(16,22.4,at),(0,22.4,at)] if ax=='X' else [(at,0,0),(at,0,16),(at,22.4,16),(at,22.4,0)]
        R=Matrix.Rotation(math.radians(ang),3,ax); sc=Vector((1 if ax=='X' else S,S,1 if ax=='Z' else S)); out=[]
        for p in P:
            p=R@(Vector(p)-c); out.append(Vector(a*b for a,b in zip(p,sc))+c)
        q.append((out,T('fire_0',nn in((0,0,-1),(1,0,0))),R@Vector(nn),'fire_0'))
    floor=q; side=[]
    for i,tex in enumerate(('fire_0','fire_1','fire_0','fire_1')):
        R=Matrix.Rotation(-math.pi/2*i,3,'Y')
        for z in(1,-1):
            P=[R@(Vector(p)-c)+c for p in((0,0,.01),(16,0,.01),(16,22.4,.01),(0,22.4,.01))]
            side.append((P,T(tex,z<0),R@Vector((0,0,z)),tex))
    root=bpy.data.objects.new('Fire',None); bpy.context.collection.objects.link(root)
    build('Inner',floor,(8,0,8),root,**k); build('Sides',side,(8,0,8),root,**k); save('fire')
I=('cooked_chicken','diamond_sword','flint_and_steel'); B=('oak_planks','dirt','cobblestone','stone')
for n in I:item(n)
for n in B:cube(n)
shield(); fire()

# --- the chicken jockey, every part its own node, turning on its own joint
wipe()
C=Matrix(((1,0,0),(0,0,1),(0,-1,0)))
def skin(n):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree
    b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=1
    i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(TEX+'/'+n+'.png'); i.interpolation='Closest'
    t.links.new(i.outputs[0],b.inputs['Base Color'])
    r=t.nodes.new('ShaderNodeMath'); r.operation='ROUND'; t.links.new(i.outputs[1],r.inputs[0]); t.links.new(r.outputs[0],b.inputs['Alpha'])
    return m,i.image
M={n:skin(n) for n in('chicken','zombie')}
def empty(n,parent=None,loc=(0,0,0)):
    o=bpy.data.objects.new(n,None); bpy.context.collection.objects.link(o); o.parent=parent; o.location=loc; return o
def part(name,parent,tex,boxes,pose,rot=(0,0,0),scale=1,shift=0):
    vs=[];fs=[];uv=[];W,H=M[tex][1].size
    for (u,v),(x,y,z,w,h,d),mir in boxes:
        a,b=(x+w,x) if mir else (x,x+w)
        P=[(a,y,z),(b,y,z),(b,y+h,z),(a,y+h,z),(a,y,z+d),(b,y,z+d),(b,y+h,z+d),(a,y+h,z+d)]
        f4,f5,f6,f7,f8,f9=u,u+d,u+d+w,u+d+2*w,u+2*d+w,u+2*d+2*w
        g,k,l=v,v+d,v+d+h
        for idx,(u1,v1,u2,v2) in (((5,4,0,1),(f5,g,f6,k)),((2,3,7,6),(f6,k,f7,g)),((0,4,7,3),(f4,k,f5,l)),((1,0,3,2),(f5,k,f6,l)),((5,1,2,6),(f6,k,f8,l)),((4,5,6,7),(f8,k,f9,l))):
            q=[(P[i],t) for i,t in zip(idx,((u2,v1),(u1,v1),(u1,v2),(u2,v2)))]
            if mir:q.reverse()
            n=len(vs); vs+=[C@Vector(p)/16 for p,_ in q]; fs.append((n,n+1,n+2,n+3)); uv+=[(t[0]/W,1-t[1]/H) for _,t in q]
    me=bpy.data.meshes.new(name); me.from_pydata(vs,[],fs); L=me.uv_layers.new()
    for i,t in enumerate(uv): L.data[i].uv=t
    me.materials.append(M[tex][0])
    # outward faces, whatever the source winding
    for k,p in enumerate(me.polygons):
        box=k//6; c=sum((Vector(v) for v in vs[box*24:box*24+24]),Vector())/24
        if p.normal.dot(p.center-c)<0:p.flip()
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); o.parent=parent
    x,y,z=pose
    R=C@Euler(rot,'XYZ').to_matrix()@C.inverted()
    loc=C@(Vector((x,y+shift,z))*scale)/16+Vector((0,0,1.5))
    o.matrix_local=Matrix.Translation(loc)@R.to_4x4()@Matrix.Scale(scale,4)
root=empty('ChickenJockey'); ch=empty('Chicken',root); zo=empty('BabyZombie',root,(0,.1,.35))
part('ChickenHead',ch,'chicken',[((0,0),(-2,-6,-2,4,6,3),0),((14,0),(-2,-4,-4,4,2,2),0),((14,4),(-1,-2,-3,2,2,2),0)],(0,15,-4))
part('ChickenBody',ch,'chicken',[((0,9),(-3,-4,-3,6,8,6),0)],(0,16,0),(math.pi/2,0,0))
for n,x in(('Right',-2),('Left',1)): part('Chicken%sLeg'%n,ch,'chicken',[((26,0),(-1,0,-3,3,5,3),0)],(x,19,1))
part('ChickenRightWing',ch,'chicken',[((24,13),(0,0,-3,1,4,6),0)],(-4,13,0))
part('ChickenLeftWing',ch,'chicken',[((24,13),(-1,0,-3,1,4,6),0)],(4,13,0))
part('ZombieHead',zo,'zombie',[((0,0),(-4,-8,-4,8,8,8),0)],(0,0,0),scale=.75,shift=16)
a=-math.pi/2.25; k=dict(scale=.5,shift=24)
part('ZombieBody',zo,'zombie',[((16,16),(-4,0,-2,8,12,4),0)],(0,0,0),**k)
part('ZombieRightArm',zo,'zombie',[((40,16),(-3,-2,-2,4,12,4),0)],(-5,2,0),(a,-.1,0),**k)
part('ZombieLeftArm',zo,'zombie',[((40,16),(-1,-2,-2,4,12,4),1)],(5,2,0),(a,.1,0),**k)
part('ZombieRightLeg',zo,'zombie',[((0,16),(-2,0,-2,4,12,4),0)],(-1.9,12,0),(-1.4137,math.pi/10,.0785),**k)
part('ZombieLeftLeg',zo,'zombie',[((0,16),(-2,0,-2,4,12,4),1)],(1.9,12,0),(-1.4137,-math.pi/10,-.0785),**k)
save('chicken_jockey')
