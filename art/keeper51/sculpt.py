"""Keeper 5.1. Blender 4.3, in metres, +Y up and +Z facing the lens in authoring math.
Use Blender -b --factory-startup --python art/keeper51/sculpt.py -- <source>
where source holds shift_portrait.glb and shift_uniform.glb from v5.0/character.
No external photo library is needed. Write to <source>/export.
"""
import bpy, sys, math, os
from pathlib import Path
import numpy as np
from numpy import sin,cos,exp,pi,sqrt,abs
p=Path(sys.argv[sys.argv.index('--')+1])
out=p/'export'
out.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
rng=np.random.default_rng(51)
def xyz(a):
    return np.asarray(a)[...,[0,2,1]]*[1,-1,1]
def geom(o):
    v=np.empty(len(o.data.vertices)*3,'f')
    o.data.vertices.foreach_get('co',v)
    return v.reshape(-1,3)[:,[0,2,1]]*[1,1,-1]
def sculpt(o,v):
    o.data.vertices.foreach_set('co',xyz(v).astype('f').reshape(-1))
    o.data.update()
def clear_custom(o):
    bpy.context.view_layer.objects.active=o
    if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
    o.data.polygons.foreach_set('use_smooth',np.ones(len(o.data.polygons),dtype='bool'))
    o.data.update()
def norm(v):
    return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1.e-9)
def sm(a,b,x):
    t=np.clip((x-a)/(b-a),0,1)
    return t*t*(3.-2.*t)
def g(x,width):
    return exp(-(x/width)**2)
def mix(a,b,w): return a+(b-a)*w
def interp(grid,x,axis=0):
    # Interpolating spline, including the original anatomical landmarks.
    i=np.floor(x).astype(int)
    s=x-i
    cols=np.take(grid,np.clip(i[:,None]+np.arange(-1,3),0,grid.shape[axis]-1),axis=axis)
    a,b,c,d=np.moveaxis(cols,axis+1,0)
    s=s.reshape((1,)*axis+(-1,)+(1,)*(grid.ndim-axis-1))
    return b+.5*s*((c-a)+s*((2*a-5*b+4*c-d)+s*(-a+3*b-3*c+d)))
def grid_faces(count,h,w):
    ind=np.arange(count*h*w,dtype=np.int32).reshape(count,h,w)
    ix=ind[:,:-1,:-1].reshape(-1)
    return ix[:,None]+np.array([0,w,w+1,1])
def make(name,v,faces,uv=None,ns=None,uv2=None,mat=None):
    me=bpy.data.meshes.new(name+' Geometry')
    me.from_pydata(xyz(v).reshape(-1,3).tolist(),[],faces.tolist())
    me.update()
    me.polygons.foreach_set('use_smooth',np.ones(len(faces),dtype='bool'))
    obj=bpy.data.objects.new(name,me)
    bpy.context.collection.objects.link(obj)
    if mat: me.materials.append(mat)
    for attr,n in [(uv,'Surface'),(uv2,'Rig')]:
        if attr is None: continue
        layer=me.uv_layers.new(name=n)
        values=attr.reshape(-1,2)[faces.reshape(-1)].copy()
        values[:,1]=1.-values[:,1]
        layer.data.foreach_set('uv',values.astype('f').reshape(-1))
    if ns is not None:
        me.normals_split_custom_set_from_vertices(xyz(norm(ns)).reshape(-1,3).tolist())
    return obj
def load(name):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.import_scene.gltf(filepath=str(p/(name+'.glb')),merge_vertices=False)
    return {o.name:o for o in bpy.context.selected_objects if o.type=='MESH'}
def export(name,objects):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:
        o.select_set(True)
        print(name,o.name,'vertices',len(o.data.vertices),'triangles',len(o.data.loop_triangles))
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',use_selection=True,
        export_yup=True,export_normals=True,export_tangents=False,export_animations=False,
        export_all_vertex_colors=True,export_vertex_color='ACTIVE',export_image_format='AUTO')
def swatch(name,rgb):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1)
    m.roughness=.52
    return m
portrait=load('shift_portrait')
ref=portrait.pop('KeeperPortrait')
src=geom(ref).reshape(160,193,3)
# Filter the scan ripple on cheeks and along the jaw while pinning the
# optical landmarks and keeping the wrap seam periodic.
raw=src[:,:-1].copy()
soft=raw.copy()
for _ in range(24):
    a=(np.roll(soft,1,1)+np.roll(soft,-1,1))*.5
    soft[1:-1]=soft[1:-1]*.33+(soft[2:]+soft[:-2])*.21+a[1:-1]*.25
x,y,z=raw.transpose(2,0,1)
mask=sm(.054,.084,abs(x))*sm(.011,.058,y)*sm(.218,.168,y)*sm(-.09,.007,z)
src[:,:-1]=mix(raw,soft,mask[...,None])
src[:,-1]=src[:,0]
pigment=ref.data.materials[0]
bpy.data.objects.remove(ref,do_unlink=True)
bpy.data.objects.remove(portrait.pop('Eyes'),do_unlink=True)
# Extra loops across the eye, nasal wings, philtrum, mouth and mandibular fold.
rows=np.r_[np.arange(0.,54.),np.arange(54.,122.,.5),np.arange(122.,160.)]
cols=np.r_[np.arange(0.,56.),np.arange(56.,136.,.5),np.arange(136.,193.)]
head=interp(interp(src,rows),cols,axis=1)
X,Y,Z=head.copy().transpose(2,0,1)
a=abs(X-.002)
front=sm(.036,.133,Z)
# Shape the jaw angle instead of rotating a circular neck straight down from the cheeks.
neck=g(Y+.017,.063)
side=sm(.038,.093,a)
head[:,:,0]+=(X-.002)*(-.066*neck+.049*g(Y-.069,.054)*sm(-.121,.03,Z)+.014*g(Y-.157,.055)*front)
head[:,:,0]+=(X-.002)*(.020*g(Y-.007,.025)*sm(.032,.12,Z))
head[:,:,1]+=.010*sm(.07,.124,a)*g(Y-.03,.056)*sm(-.10,.05,Z)
head[:,:,2]+=(.0065*g(Y-.016,.021)-.014*g(Y+.031,.021))*g(a,.074)*front
# Tendons follow the diagonal from the mastoid behind the ear down toward the sternum.
tendon=g(a-(.048+.42*(Y+.066)),.016)*g(Y+.021,.084)*sm(-.078,.027,Z)
head[:,:,2]+=.004*tendon+.003*g(a,.013)*g(Y+.052,.014)*sm(-.02,.022,Z)
head[:,:,0]+=.0027*np.sign(X)*tendon
# Round the occiput under the hairline. Preserve the anchors of the fitted cap.
head[:,:,2]-=.0071*g(Y-.141,.057)*sm(-.10,-.188,Z)
head[:,:,2]+=.005*g(Y-.069,.024)*sm(-.089,-.153,Z)
head[:,:,1]+=.004*g(Y-.36,.052)*sm(.15,-.06,Z)
# Resting smile. Keep the photographed mouth silhouette, build the lip roll,
# smile folds and bridge in depth, using slightly different left and right heights.
smile=Y-.078-.006*(a/.048)**2+.00065*np.sign(X)
roll=.0020*g(smile-.012,.0047)+.0024*g(smile+.013,.0056)-.0032*g(smile,.004)
lip=roll*g(a,.043)-.003*g(a-.05,.007)*g(smile,.009)
lip+=.0014*g(a-.009,.005)*g(Y-.103,.008)-.0014*g(a,.006)*g(Y-.106,.008)
fold=g(a-(.044+(.123-Y)*.41),.0048)*g(Y-.099,.025)
cheek=.0038*g(a-.082,.034)*g(Y-.134,.028)-.0025*fold
nose=-.0042*g(a,.028)*g(Y-.142,.021)+.0027*g(a-.032,.010)*g(Y-.129,.012)
nose-=.004*g(a-.022,.0084)*g(Y-.122,.0054)+.0023*g(a-.042,.004)*g(Y-.132,.008)
head[:,:,2]+=(nose+lip+cheek)*front
head[:,:,1]-=.0028*g(Y-.111,.034)*front*g(a,.10)
head[:,:,0]+=.0018*np.sign(X)*g(Y-.119,.045)*g(a-.115,.034)*front
# Independent lids sit in shallow recessed sockets, above a curved cheek.
eye=g(a-.054,.029)*g(Y-.1885,.010)
head[:,:,2]+=front*(-.0018*eye+.0024*g(a-.060,.031)*g(Y-.173,.009)
    +.0012*g(a-.057,.043)*g(Y-.217,.009))
head[:,:,1]+=front*g(a-.054,.037)*(Y-.188)*g(Y-.188,.012)*.23
# Recompute smooth seam normals using periodic neighbours, including the crown.
def surface_normals(v):
    t=np.roll(v[:,:-1],-1,axis=1)-np.roll(v[:,:-1],1,axis=1)
    ns=norm(np.cross(np.gradient(v[:,:-1],axis=0),t))
    ns[0]=[0,1,0]
    return np.concatenate([ns,ns[:,:1]],axis=1)
hn=surface_normals(head)
uv=np.stack(np.broadcast_arrays(cols[None,:]/192,rows[:,None]/159),axis=-1)
portrait['KeeperPortrait']=make('KeeperPortrait',head,grid_faces(1,*head.shape[:2]),uv,hn,mat=pigment)
# Nudge rear ear surfaces outward and soften their attachment at the jaw.
o=portrait['Auricles']; ear=geom(o)
x,y,z=ear.T.copy()
ear[:,0]+=np.sign(x)*(.0043*sm(.114,.14,abs(x))+.0027*g(y-.148,.04)*sm(-.065,-.09,z))
ear[:,2]+=.0054*g(y-.155,.06)
ear[:,1]+=.002*sm(.11,.194,y)
sculpt(o,ear)
for name in ('OpticalFrame','OpticalLenses'):
    o=portrait[name]; v=geom(o)
    # The original temples were buried inside the hair near the hinges.
    v[:,0]+=.0036*np.sign(v[:,0])*sm(.093,.137,abs(v[:,0]))*sm(.131,.045,v[:,2])
    v[:,2]+=.0018*sm(.085,.15,v[:,2])
    sculpt(o,v)
# Silicone pads follow the slant of the bridge. Separate rivets catch light
# on the hinges even with the narrow temple seen edge-on.
def ellipsoid(center,width,height,depth,twist=0.,slope=0.):
    az,el=np.meshgrid(np.linspace(0,2*pi,29),np.linspace(-pi/2,pi/2,17))
    co=np.stack([cos(az)*cos(el),sin(el),sin(az)*cos(el)],axis=-1)
    c=cos(twist);s=sin(twist)
    mat=np.array([[c,0,s],[0,1,0],[-s,0,c]])@np.array([[1,0,0],[0,cos(slope),-sin(slope)],[0,sin(slope),cos(slope)]])
    dims=np.array([width,height,depth])
    return (co*dims)@mat.T+center,norm((co/dims)@mat.T)
def hardware(name,parts,tone):
    pos,ns=[np.stack(z) for z in zip(*parts)]
    faces=grid_faces(*pos.shape[:3])
    portrait[name]=make(name,pos,faces,ns=ns,mat=swatch(name,tone))
hardware('PadPair',[ellipsoid([-.0196,.181,.1560],.0032,.0096,.0063,-.83,-.21),
    ellipsoid([.0175,.1818,.1628],.0032,.0092,.0061,.71,-.23)],(.29,.245,.21))
hardware('Hinge',[
    ellipsoid([-.115,.204,.1457],.00355,.00148,.0014,-.37),
    ellipsoid([.104,.216,.15],.0034,.00148,.0014,.33)],(.34,.29,.24))
def face_sample(x,y):
    # Surface samples for new anatomical inserts in native head coordinates.
    j=np.clip(np.searchsorted(-head[:,len(cols)//2,1],-y),1,len(head)-1)
    result=[]
    for row in (j-1,j):
        band=head[row,60:-60]
        ix=np.clip(np.sum(band[:,:,0]<x[:,None],axis=1),1,band.shape[1]-1)+60
        a,b=head[row,ix-1],head[row,ix]
        t=np.clip((x-a[:,0])/np.maximum(.00001,b[:,0]-a[:,0]),0,1)
        result.append(np.array([mix(a[:,1],b[:,1],t),mix(a[:,2],b[:,2],t),
            mix(cols[ix-1],cols[ix],t)/192.,rows[row]/159]).T)
    aa,bb=result
    t=np.clip((aa[:,0]-y)/np.maximum(.000001,aa[:,0]-bb[:,0]),0,1)
    return mix(aa,bb,t[:,None])[:,1:]
# Two independent corneal shells and rolled lids. Additional UV channel encodes
# the lid travel so that lashes, inner rim and eyelids close as one.
eyes=[]; lids=[]
for side in (-1,1):
    x0=.0553 if side<0 else .0565
    y0=.1883 if side<0 else .19010
    # The medial corner is a little lower than the lateral corner.
    u,v=np.meshgrid(np.linspace(-1,1,55),np.linspace(0,1,15))
    x=side*(x0+u*.024)
    arch=np.maximum(.001,1-u*u)**.79
    mid=y0+.00075*u-.00065*u*u
    upper=.00485*arch*(1.-.13*u)
    lower=.00330*arch
    y=mid+mix(upper,-lower,v)
    z=face_sample(x.ravel(),y.ravel())[:,0].reshape(x.shape)
    z+=.00081+.0048*(1-u*u)*(1-.17*(2*v-1)**2)
    pos=np.stack([x,y,z],axis=2)
    coordinates=np.stack([.5+u*side*.5,.5-(y-y0)/.048],axis=2)
    eyes.append((pos,coordinates))
    for sign in (1,-1):
        u,v=np.meshgrid(np.linspace(-1,1,55),np.linspace(0,1,11))
        x=side*(x0+u*.024)
        edge=mid[:1]+(upper[:1] if sign==1 else -lower[:1])
        y=edge+sign*(v*(.0125 if sign==1 else .0090)-.00024)*(.14+.86*arch[:1])
        pts=face_sample(x.ravel(),y.ravel()).reshape(x.shape+(3,))
        z=pts[...,0]+(.0013+.00485*(1-u*u))*(1.-sm(0.,.87,v))
        z+=.00185*g(v-.19,.17)*arch[:1]-.0018*sm(.62,1.,v)
        pos=np.stack([x,y,z],axis=2)
        # Bake UV travel in metres biased to 0..1 for normalized mobile buffers.
        close=(mid[:1]-.00265*arch[:1]-edge)*(1-v)**1.4
        flex=np.stack([.5+close*35.,v],axis=2)
        lids.append((pos,pts[...,1:],flex))
def insert(arr,name,mat):
    parts=[np.stack(e) for e in zip(*arr)]
    pos=parts[0]; q=grid_faces(*pos.shape[:3])
    a,b,c=pos.reshape(-1,3)[q[:,:3]].transpose(1,0,2)
    bad=np.cross(b-a,c-a)[:,2]<0
    q[bad]=q[bad,::-1]
    n=norm(np.cross(np.gradient(pos,axis=1),np.gradient(pos,axis=2)))
    n*=np.where(n[...,2:3]<0,-1.,1.)
    portrait[name]=make(name,pos,q,parts[1],n,parts[2] if len(parts)>2 else None,mat)
insert(eyes,'Eyes',swatch('Corneal dome',(.073,.041,.024)))
insert(lids,'LidRoll',pigment)
# Sample guide field on the fitted head, in original angular/ring units.
def lookup(grid,r,c):
    j=np.interp(r,rows,np.arange(len(rows)))
    i=np.interp(np.mod(c+96,192),cols,np.arange(len(cols)))
    x=np.floor(i).astype(int); y=np.floor(j).astype(int)
    w=(i-x)[...,None]; t=(j-y)[...,None]
    return mix(mix(grid[y,x],grid[y,x+1],w),mix(grid[y+1,x],grid[y+1,x+1],w),t)
def finish_hair(label,pts,ns,width,light):
    tangent=norm(np.gradient(pts,axis=1))
    side=norm(np.cross(ns,tangent))
    v=pts[:,:,None,:]+side[:,:,None,:]*width[:,:,None,None]*np.array([-1.,1.])[None,None,:,None]
    vnorm=ns[:,:,None,:]+side[:,:,None,:]*.24*np.array([-1.,1.])[None,None,:,None]
    n,h=pts.shape[:2]
    tex=np.stack(np.broadcast_arrays(np.array([0.,1.])[None,None,:],np.linspace(0,1,h)[None,:,None],np.zeros((n,1,1))),axis=-1)[...,:2]
    param=np.stack(np.broadcast_arrays(light[:,None,None],rng.uniform(0,1,(n,1,1)),np.zeros((n,h,2))),axis=-1)[...,:2]
    portrait[label]=make(label,v,grid_faces(n,h,2),tex,vnorm,param,swatch('Black keratin',(.018,.014,.013)))
def groom():
    # Tapered multi-fibre locks. Each group has a guide, neighbouring locks,
    # and a small number of narrower flyaways with independent tip variation.
    n=5000
    t=np.linspace(0,1,8)[None,:]
    def rand(lo=0.,hi=1.): return rng.uniform(lo,hi,(n,1))
    theta=rand(-96,96)
    theta[:380]=rand(-26,26)[:380]
    theta[1270:2050]=rand(24,54)[1270:2050]*np.sign(theta[1270:2050])
    th=abs(theta)
    fringe=sm(33,20,th)
    end=np.interp(th,[0,8,17,23,30,36,39,43,46,49,55,62,70,80,88,96],
        [37,38,41,43,52,58,62,76,77,62,69,90,106,111,112,109])
    end+=fringe*(3.6*sin(theta*2.19)+2.8*cos(theta*.83))
    end-=sm(55,74,th)*2.
    # Keep angular density high at the sides and drop the hairline before the ears.
    edge=rand()<.24
    edge[:230]=True
    last=np.where(edge,end+rand(-3,2),(.09+.89*np.sqrt(rand()))*end)
    last[380:1270]=rand(3,26)[380:1270]
    last[1270:2050]=rand(21,49)[1270:2050]
    top=sm(32,8,last)
    side=sm(16,38,th)*sm(7,27,last)
    start=np.maximum(.4,last-rand(9,21)*(1.-side*.53))
    r=start+(last-start)*(t*.79+.21*t*t)
    wave=sin(theta*.48+last*.092)
    sweep=(2.8+1.7*wave+rand(-1.6,1.6))*(1.-side)
    sweep+=side*(1.52+.47*wave)*np.sign(theta)
    a=theta-sweep*(1-t)-sin(pi*t)*(fringe*1.44+wave+rand(-.88,.88))
    a-=(1-t)**2*top*(8.+5.*g(last,8))
    pos=lookup(head,r,a)
    ns=norm(lookup(hn,r,a))
    loose=rand()<.12
    length=rand(.0046,.0114)*(1.-.55*side)*(1.+.51*loose+.36*top)
    lift=-.0021+length*(sin(.84*pi*t)**.88)+t*t*rand(-.003,.005)
    lift+=g(last-36.,9)*fringe*t*t*.0038
    lift+=top*rand(.001,.005)*t
    pts=pos+ns*lift[...,None]
    pts[...,1]-=fringe*sm(26,36,last)*t**3*rand(.0,.013)
    # Break up the silhouette of the crown with fine swept tips.
    pts[...,0]-=top*(t*t)*rand(.001,.012)
    width=rand(.00062,.00184)*(1.-.46*side)*(1.-.61*loose)
    width=width*(.1+.90*sm(0,.22,t))*(.03+.97*sm(1,.37,t))
    finish_hair('Crop',pts,ns,width,rand(.16,.92).ravel())
groom()
def brows():
    n=670
    t=np.linspace(0,1,5)[None,:]
    u=rng.uniform(0,1,(n,1))
    s=rng.choice([-1,1],(n,1))
    x=s*(.026+.064*u+.010*t*(.35+.65*u))
    y=.217+.009*sin((.1+u)*pi*.97)-.003*u+.0023*s+rng.uniform(-.005,.004,(n,1))+.004*t*(1.-1.22*u)
    z=face_sample(x.ravel(),y.ravel())[:,0].reshape(x.shape)+.00032+.0011*sin(pi*t)
    pts=np.stack([x,y,z],axis=2)
    ns=norm(np.stack([x*3.,np.zeros_like(y),np.ones_like(x)],axis=2))
    width=rng.uniform(.00012,.00030,(n,1))*(.07+.93*sm(1,.36,t))
    finish_hair('Brows',pts,ns,width,rng.uniform(.20,.65,n))
brows()
export('shift_portrait',portrait.values())

import bmesh
uniform=load('shift_uniform')
def refine(o):
    # Recover each pattern piece, including real hems and pocket welts. Merge
    # adjacent triangles before subdivision for continuous curvature on seams.
    clear_custom(o)
    bm=bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.000008)
    bmesh.ops.join_triangles(bm,faces=bm.faces[:],angle_face_threshold=.76,
        angle_shape_threshold=.69,cmp_materials=True)
    bm.to_mesh(o.data)
    bm.free()
    sub=o.modifiers.new('Tailored surface','SUBSURF')
    sub.levels=1
    sub.boundary_smooth='PRESERVE_CORNERS'
    bpy.ops.object.modifier_apply(modifier=sub.name)
    clear_custom(o)
def crease(t,w):
    # One hanging ridge with a tighter compressed return on its underside.
    return g(t,w)-.60*g(t+1.34*w,w*.81)
def cotton(v):
    x,y,z=v.T.copy(); a=abs(x)
    center=1.-sm(.18,.31,a)
    front=sm(-.15,.12,z)
    # Pull the collar down and forward on the clavicle; break the straight hem.
    y-=.010*g(y-2.064,.044)*sm(-.131,.034,z)*g(a,.162)
    y+=g(y-1.18,.155)*(.011*sin(x*13.+z*6.)-.005*cos(24.*x)+.005*x)
    v[:,1]=y - .008*sm(.196,.31,a)*sm(1.89,1.98,y)
    v[:,2]+=.006*g(y-2.064,.036)*sm(-.148,-.174,z)
    v[:,0]*=1.+.022*g(y-1.77,.13)-.021*g(y-1.21,.19)
    # Bias at the shoulder line and armpit compression. Warp the fold paths
    # over the chest and let the two sides relax by different amounts.
    drape=(
        .010*crease(a-.244+.085*(y-1.58)+.014*sin(13.*y+5.*x),.026)*g(y-1.56,.28)
        -.008*crease(a-.182+.23*(y-1.49)+.013*cos(9.*y),.03)*g(y-1.64,.26)
        +.006*crease(x+.126+.18*(y-1.32),.034)*g(y-1.35,.27)
        +.008*crease(y-1.78-.61*a+.041*x,.018)*g(a-.193,.091)
        -.005*crease(y-1.764-.37*a-.062*x,.022)*g(a-.236,.054)
        +.010*crease(y-1.48-.55*a-.093*x+.35*x*x,.022)*g(a-.242,.092))
    chest=(
        .009*crease(y-1.325-.36*x-.35*x*x-.022*sin(7*x),.029)*g(x-.038,.23)
        +.006*crease(y-1.265-.151*x-.74*x*x,.019)*g(x+.060,.22)
        -.006*crease(y-1.42-.325*x,.033)*g(x-.090,.15)
        +.012*crease(x-.153-.052*cos(6.*y+.34),.037)*g(y-1.23,.175)
        -.006*crease(x+.075-.25*(y-1.52),.036)*g(y-1.668,.19))
    back=(
        .008*crease(y-1.80-.84*x*x,.029)*g(x,.26)
        +.013*crease(x+.094-.1*(y-1.3)+.012*sin(10*y),.039)*g(y-1.51,.283)
        +.011*crease(x-.08+.14*(y-1.27),.041)*g(y-1.465,.255)
        -.012*crease(y-1.253+.28*x-.54*x*x,.022)*g(x-.092,.21))
    hem=g(y-1.166,.093)*(.004*sin(x*42+z*30)+.004*cos(61*x-12*z))
    relief=(drape+mix(back,chest,front)*center+hem)*sm(2.034,1.945,y)
    v[:,2]+=.77*relief*np.tanh(z*13.)-.012*g(y-1.364,.235)*front
    v[:,0]+=(.005*cos(z*28+y*4)+.004*sin(z*54.-y*9))*sm(.18,.31,a)*np.sign(x)
    return v
def sleeve(v,s):
    x,y,z=v.T.copy(); x*=s
    a=np.arctan2(z,x)
    f=sm(.024,-.116,y)
    depth=(.0082*crease(z-.073+.19*y+.004*s,.026)*g(x-.106,.085)
        +.006*crease(z+.083+.26*y,.021)*g(x-.088,.083)
        +.0058*crease(y+.218-.33*x+.26*z+.012*s,.023)*g(z-.096,.05)
        +.008*crease(y+.25+.31*z+.25*x,.025)*g(x+.083,.067)
        +.004*cos(a*5+.5*s)*g(y+.337,.114))
    v[:,0]+=s*f*(.74*depth*cos(a)-.077*x)
    v[:,2]+=f*(.74*depth*sin(a)-.078*z)
    v[:,1]+=g(y+.37,.14)*(.009*sin(a*3.+s*.52)+.008*cos(a)+.008)-.019*sm(-.165,.0,y)*sm(-.057,.087,x)
    return v
def cargo(v,s):
    x,y,z=v.T.copy(); x*=s
    a=np.arctan2(z,x)
    f=sm(.017,-.11,y)*sm(-1.11,-1.038,y)
    # The knees cock in opposite directions. Do not displace the sealed top
    # or cuff rings; the folds and the flaps above them share a deformation.
    knee=y+.572+s*.013+.24*x
    leg=(.008*crease(knee+.28*z,.023)*g(x-.05,.11)
         -.010*crease(knee+.073-.56*x-.26*z,.024)*g(z-.056,.094)
         +.007*crease(knee+.132-.44*x,.027)*g(z-.091,.073)
         +.009*crease(knee-.061-.53*x,.021)*g(z+.095,.075)
         +.005*crease(y+.149-.51*x-.44*z+.023*s,.025)*g(z-.126,.071)
         +.004*crease(y+.235+.61*x-.013*s,.023)*g(z-.111,.059)
         +.005*crease(x+.037+.16*(y+.493),.022)*g(z-.114,.06)*g(y+.34,.231)
         +.005*crease(y+.326+.27*z,.021)*g(x-.139,.041)
         +.006*crease(x-.031+.13*(y+.63),.030)*g(z+.12,.068)*g(y+.745,.16))
    stack=(.013*crease(y+.928+.38*x+s*.44*z,.027)
          -.011*crease(y+.985-.32*x+.24*z,.018)
          +.015*crease(y+1.035-.46*z-.018*sin(3*a),.028)
          +.006*crease(y+.848-.56*x-.29*z,.027)*g(z-.08,.12))
    relief=f*(leg+.65*stack+.0026*sin(6.*a-5.*y))
    v[:,0]+=s*(cos(a)*relief+.004*g(y+.80,.175)*s)
    v[:,2]+=sin(a)*relief+.009*g(y+.512,.098)
    return v
def arm(v,s):
    x,y,z=v.T.copy(); x*=s
    theta=np.arctan2(z,x)
    depth=(.0032*g(y+.10,.103)*cos(theta*3.+y*6.)+.0035*g(y+.061,.098)
        +.0034*g(y-.013,.04)*sm(.03,.071,-z)
        -.0022*g(y-.009+x*.2,.011)*sm(.027,.049,z)
        +.0022*g(y+.292,.033)*cos(4.*theta-.5))
    v[:,0]+=s*depth*cos(theta)
    v[:,2]+=depth*sin(theta)
    return v
for name,o in uniform.items():
    refine(o)
    s=-1 if name.endswith('L') else 1
    v=geom(o)
    if 'Tee' in name: v=cotton(v)
    if 'Sleeve' in name: v=sleeve(v,s)
    if 'Cargo' in name: v=cargo(v,s)
    if 'Arm' in name: v=arm(v,s)
    sculpt(o,v)
    clear_custom(o)
export('shift_uniform',uniform.values())
# Keep an editable, self-contained fitting scene. Animated wrist accessories,
# shoes, hand poses and the full rig are game components, assembled in Godot.
for o in portrait.values():
    o.location=xyz([0,2.137,.006])
    o.scale=[.90216]*3
for name,o in uniform.items():
    s=-1 if name.endswith('L') else 1
    if 'Tee' in name: pos=[0,0,0]
    if 'Sleeve' in name: pos=[s*.269,1.971,-.002]
    if 'Arm' in name: pos=[s*.348,1.591,-.002]
    if 'Cargo' in name: pos=[s*.151,1.244,-.007]
    if 'Cuff' in name: pos=[s*.151,.682,.004]
    o.location=xyz(pos)
    if 'Sleeve' in name: o.rotation_euler.y=-s*.205
    if not o.data.materials:
        o.data.materials.append(swatch(name+' preview',(.39,.312,.23) if 'Cargo' in name or 'Cuff' in name else
            ((.54,.29,.19) if 'Arm' in name else (.80,.80,.80))))
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(out/'keeper51.blend'),compress=True)
