"""Rebuild the cropped hairstyle in clumps following the actual scalp; fit eyes by local space."""
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from math import pi,sin,cos
import random

def style_eyes(o):
    mesh=o.data
    # Reparametrise the curved sclera independently of the cylindrical face atlas.
    for v in mesh.vertices:
        x,y,z=v.co
        a=abs(x)
        e=1-min(1,abs((a-.054)/.026))**2
        v.co.y-=.00085*e
        v.co.z-=e*.13*(z-.190)
    for loop,uv in zip(mesh.loops,mesh.uv_layers[0].data):
        x,y,z=mesh.vertices[loop.vertex_index].co
        cx=.0600 if x>0 else -.0590
        uv.uv=(.5+(x-cx)/.064,.5+(z-(.1898 if x>0 else .1902))/.064)
    mesh.update()

def brush(head):
    # Each lock is tapered along its own guide. Split the ends into flyaways.
    bvh=BVHTree.FromPolygons([v.co for v in head.data.vertices],[tuple(p.vertices) for p in head.data.polygons])
    rng=random.Random(414)
    U=rng.uniform
    vs=[];fs=[];uv=[];tints=[]
    def path(a,f):
        sp=sin(f)
        ray=Vector((sin(a)*sp,-cos(a)*sp,cos(f)))
        p,n,_,_=bvh.ray_cast(Vector((0,.020,.204)),ray)
        if not p:return None
        if n.dot(ray)<0:n=-n
        return p,n
    for k in range(1260):
        a=U(-pi,pi)
        front=max(0,cos(a))
        end=1.63-.414*front**3+.65*max(0,-cos(a))**.75+U(-.07,.07)
        f=U(.09,end)
        length=min(U(.18,.49),end-f+.04)
        if length<.08:continue
        drift=.045*sin(2.4*a+.3)+U(-.035,.035)
        height=U(.002,.008)+.005*max(0,1-f)**2
        r=U(.00065,.00215)
        guide=[]
        for j in range(8):
            t=j/7
            ray=path(a+drift*t+.012*sin(t*pi),f+length*t)
            if ray is None:break
            p,n=ray
            guide.append((p+n*(height*sin(pi*t*.86)-.002*(1-t)),n))
        if len(guide)!=8:continue
        for i in range(3):
            base=len(vs)
            m=1 if rng.random()>.82 else 0
            w=r*(1. if i==0 else U(.08,.25))
            offset=r*U(-1.65,1.65) if i else 0.
            uplift=U(-.001,.004) if i else 0
            for j,(p,n) in enumerate(guide):
                t=j/7
                tangent=guide[min(j+1,7)][0]-guide[max(0,j-1)][0]
                side=tangent.cross(n).normalized()
                P=p+n*(uplift*t)+side*offset*(1+.4*t)
                for d in (-1,0,1):
                    vs.append(P+(side*d+n*(1-abs(d))*.32)*w*(1.-.963*t)**.76)
                    uv.append(((d+1)*.14,t))
                if j:
                    ix=base+j*3
                    for id in (ix,ix+1):
                        fs.append((id-3,id-2,id+1,id));tints.append(m)
    mesh=bpy.data.meshes.new('Fringe')
    mesh.from_pydata(vs,[],fs);mesh.update()
    layer=mesh.uv_layers.new()
    for d,l in zip(layer.data,mesh.loops):d.uv=uv[l.vertex_index]
    obj=bpy.data.objects.new('Fringe',mesh)
    bpy.context.scene.collection.objects.link(obj)
    remat(obj,'Hair')
    mesh.materials.append(bpy.data.materials.get('M_Tips') or bpy.data.materials.new('M_Tips'))
    mesh.polygons.foreach_set('material_index',tints)
    for p in mesh.polygons:p.use_smooth=True
    obj.scale=(.835,)*3
    return obj
