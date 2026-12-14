"""Produce the station kit in metres. No downloadable geometry is required.
Blender 4.3 -b --factory-startup -P foundry.py -- export|preview
"""
import bpy,math,sys,random,json,os
from math import pi,sin,cos,tau
from mathutils import Vector as V,Matrix
from pathlib import Path
base=Path(__file__).absolute().parents[1]
out=base/'Bake'
args=sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
random.seed(71)
assets={}
materials={}
surfaces={}
def mat(name,tint,rough=.52,metal=0,tex='',em=0,period=2.5):
    rgb=[round((int(tint[i:i+2],16)/255.)**2.2,5) for i in (0,2,4)]
    surfaces[name]=dict(color=rgb,rough=rough,metal=metal,tex=tex,glow=em,tile=period)
    m=bpy.data.materials.new(name)
    materials[name]=m
    m.use_nodes=True
    nodes=m.node_tree.nodes
    link=m.node_tree.links.new
    b=nodes['Principled BSDF']
    for socket,val in [('Base Color',rgb+[1.]),('Roughness',rough),('Metallic',metal),('Emission Color',rgb+[1.]),('Emission Strength',em)]:
        b.inputs[socket].default_value=val
    for suffix in ['D','N','R']:
        path=out/(tex+'_'+suffix+'.png')
        if not path.exists():continue
        t=nodes.new('ShaderNodeTexImage')
        t.image=bpy.data.images.load(str(path),check_existing=True)
        if suffix!='D': t.image.colorspace_settings.name='Non-Color'
        if suffix=='N':
            bump=nodes.new('ShaderNodeNormalMap')
            bump.inputs['Strength'].default_value=.62
            link(t.outputs[0],bump.inputs['Color'])
            link(bump.outputs[0],b.inputs['Normal'])
        elif suffix=='D':
            tint_node=nodes.new('ShaderNodeMixRGB')
            tint_node.blend_type='MULTIPLY'
            tint_node.inputs[0].default_value=1
            tint_node.inputs[1].default_value=rgb+[1.]
            link(t.outputs[0],tint_node.inputs[2])
            link(tint_node.outputs[0],b.inputs['Base Color'])
            if em:link(tint_node.outputs[0],b.inputs['Emission Color'])
        else:link(t.outputs[0],b.inputs['Roughness'])
mat('Deck','bec9cc',tex='Deck',period=4.7)
mat('Tile','e6eee9',tex='Ceramic',period=2.6)
mat('TileDeep','2d6673',tex='Ceramic',period=2.6)
mat('Brick','cbaf99',tex='Brick',period=3.5)
mat('Stone','ded4c4',tex='Stone',period=3.3)
mat('Shadow','605757',tex='Stone',period=2.1)
mat('Iron','67696b',.46,.67,'Gunmetal')
mat('Steel','c8d4cb',.24,.84,'Gunmetal')
mat('Teal','287378',.38,.48,'Gunmetal')
mat('Signal','e14c23',.34,.35,'Gunmetal')
mat('Paint','ffc35b',.32,.28,'Gunmetal')
mat('Brass','daa26c',.3,.74)
mat('Cable','171b1d',.52)
mat('Blank','141717',.8)
mat('Lime','63e42a',.23,.02,em=.97)
mat('Blue','4b9da2',.19,.3,'Glass')
mat('Water','103a3e',.085,.28,'River',period=3.8)
mat('Film','243437',.076,.24,'Glass',period=5.)
mat('Sun','ffb35d',.25,em=9)
mat('Tube','cafffa',.25,em=7)
mat('Stop','ff2b11',.19,em=6)
mat('Moon','94c9ff',.21,em=4)
mat('Sky','e3f3ff',.21,em=12)
mat('Ash','492d33',.68,tex='Stone')
mat('Lava','ff4806',.25,.18,'River',em=3.5)
mat('Mire','985135',.29,.04,'Glass',period=.5)
mat('Bone','fff3ce',.26)
mat('Pupil','1a0b08',.11)
for sign in ['Sign','Way','Alert','Castle','Hell']:
    mat(sign,'ffffff',.3,.09,sign,.18)
points=[];faces=[];indices=[];smooth=[];slots=[]
def geom(vs,fs,name,soft=False):
    if name not in slots:slots.append(name)
    off=len(points)
    points.extend(vs)
    faces.extend([tuple(i+off for i in f) for f in fs])
    indices.extend([slots.index(name)]*len(fs))
    smooth.extend([soft]*len(fs))
def box(m,p,d,ang=0,axis='Z'):
    rot=Matrix.Rotation(ang,3,axis)
    vs=[V(p)+rot@V((x*d[0]*.5,y*d[1]*.5,z*d[2]*.5)) for z in (-1,1) for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    geom(vs,[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],m)
def tube(m,coords,r,n=16,cap=True):
    path=list(map(V,coords))
    vs=[];fs=[]
    u=None
    for j,p in enumerate(path):
        t=(path[min(j+1,len(path)-1)]-path[max(0,j-1)]).normalized()
        if u is None: u=t.orthogonal().normalized()
        v=t.cross(u).normalized()
        u=v.cross(t).normalized()
        size=r[j] if isinstance(r,list) else r
        vs.extend([p+size*(cos(i*tau/n)*u+sin(i*tau/n)*v) for i in range(n)])
        if j:
            for i in range(n):
                a,b=(j-1)*n+i,(j-1)*n+(i+1)%n
                fs.append((a,b,b+n,a+n))
    geom(vs,fs,m,True)
    if cap:
        geom(vs[:n]+vs[-n:],[tuple(reversed(range(n))),tuple(range(n,2*n))],m)
def pipe(m,p,q,r,n=16):tube(m,[p,q],r,n)
def orb(m,p,d,n=32,h=18):
    vs=[];fs=[]
    for j in range(h+1):
        b=pi*(j/h-.5)
        for i in range(n):
            a=tau*i/n
            vs.append((p[0]+d[0]*cos(a)*cos(b),p[1]+d[1]*sin(a)*cos(b),p[2]+d[2]*sin(b)))
            if j:
                l=(j-1)*n+i;k=(j-1)*n+(i+1)%n
                fs.append((l,k,k+n,l+n))
    geom(vs,fs,m,True)
def finish(name,bev=.008):
    data=bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    for m in slots:data.materials.append(materials[m])
    data.polygons.foreach_set('material_index',indices)
    data.polygons.foreach_set('use_smooth',smooth)
    data.update()
    uv=data.uv_layers.new()
    for face in data.polygons:
        a,b,c=map(abs,face.normal)
        ix,iy=(0,1) if c>=max(a,b) else ((1,2) if a>b else (0,2))
        m=slots[face.material_index]
        period=surfaces[m]['tile']
        for l in face.loop_indices:
            v=data.vertices[data.loops[l].vertex_index].co
            if m in ['Sign','Way','Alert','Castle','Hell']:
                uv.data[l].uv=(v.x/3.2+.5,v.z/.8+.5)
            else:uv.data[l].uv=(v[ix]/period,v[iy]/period)
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    if bev:
        mod=obj.modifiers.new("Cast edge","BEVEL")
        mod.width=bev;mod.segments=2;mod.angle_limit=.61
        mod.harden_normals=True
        mod=obj.modifiers.new("Flats","WEIGHTED_NORMAL")
        mod.keep_sharp=True
    assets[name]=dict(slots=slots.copy(),faces=len(faces))
    if 'export' in args:
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True);bpy.context.view_layer.objects.active=obj
        bpy.ops.export_scene.fbx(filepath=str(out/(name+'.fbx')),use_selection=True,object_types={'MESH'},use_triangles=True,mesh_smooth_type='FACE',use_tspace=False,axis_forward='-Y',axis_up='Z',bake_anim=False,add_leaf_bones=False,path_mode='STRIP')
    obj.hide_render=True
    points.clear();faces.clear();indices.clear();smooth.clear();slots.clear()
    return obj

def wheel(x,y,z,r):
    c=V((x,y,z))
    pipe('Brass',c+V((0,.3,0)),c,.048)
    tube('Signal',[(x+r*cos(a/24*pi),y,z+r*sin(a/24*pi)) for a in range(49)],.025,12)
    for a in range(6):pipe('Signal',c,c+V((r*cos(a*pi/3),0,r*sin(a*pi/3))),.018,10)

# Structural deck panel. Recessed gutter covers have actual openings.
for i in range(4):
    for j in range(4):box('Deck',((i-1.5)*2,(j-1.5)*2,-.11),(1.994,1.994,.22))
box('Blank',(0,0,-.31),(8,8,.21))
finish('Paving',.006)
box('Water',(0,0,-.095),(2,8,.09))
box('Blank',(0,0,-.52),(2,8,.17))
for s in (-1,1):
    x=s*.97
    box('Iron',(x,0,-.145),(.059,8,.29))
    box('Paint',(x-s*.067,0,-.005),(.075,8,.012))
    for j in range(8):box('Cable',(x-s*.067,j-3.74,.002),(.083,.26,.005))
for j in range(32):
    y=j*.25-3.88
    if abs(y)<1.4:box('Steel',(0,y,-.038),(1.88,.09,.079))
finish('Sluice',.005)
for s in (-1,1):
    box('Steel',(.159*s,0,.012),(.025,8,.024))
box('Cable',(0,0,.002),(.30,8,.005))
for j in range(114):box('Iron',(0,j*.07-3.97,.014),(.3,.038,.018))
finish('Drain',.003)
for i in range(16):
    box('Paint',(0,-3.76+.5*i,.003),(.117,.39,.006))
finish('Stripe',0)
# Chamfered glazed brick piers with fire riser, shutoff, brackets and pressure dial.
for w,z,h,m in [(1.69,.16,.32,'Shadow'),(1.54,.36,.11,'Stone'),(1.41,1.29,1.77,'Tile'),(1.43,1.94,.18,'TileDeep'),(1.46,2.22,.10,'Brass'),(1.39,4.11,3.72,'Brick'),(1.66,5.78,.26,'Stone'),(1.87,6,.22,'Iron')]:
    box(m,(0,0,z),(w,w,h))
for x,r,m in [(-.49,.075,'Signal'),(-.25,.038,'Steel'),(-.12,.028,'Iron')]:
    pipe(m,(x,-.833,.09),(x,-.833,6.1),r,24)
    for j in [.63,1.04,2.61,3.32,5.07]:
        pipe('Steel',(x,-.833,j),(x,-.833,j+.064),r+.017)
        box('Iron',(x,-.755,j),(.059,.14,.043))
wheel(-.49,-1.02,1.29,.178)
pipe('Brass',(-.49,-.858,1.69),(-.49,-.969,1.69),.112,36)
pipe('Bone',(-.49,-.97,1.69),(-.49,-.977,1.69),.093,36)
pipe('Pupil',(-.49,-.981,1.69),(-.536,-.981,1.755),.006)
for side in [-1,1]:
    for j in range(13):pipe('Steel',(.74*side,-.257,.3+j*.33),(.74*side,.257,.3+j*.33),.02)
    for y in [-.246,.246]:pipe('Paint',(.74*side,y,.16),(.74*side,y,4.45),.028)
finish('Pier',.009)
# Ribbed, riveted steel bow spanning the nave. Voussoirs lock the buttresses.
def arc(r,h,a):return (r*cos(a),0,5.8+h*sin(a))
for r,h,d,depth,m,count in [(8.,4.4,.39,.62,'Stone',39),(7.65,4.05,.08,.79,'Teal',1),(7.42,3.82,.088,.71,'Iron',1),(7.57,3.97,.28,.115,'Iron',1)]:
    for j in range(count):
        n=64 if count==1 else 3
        vs=[];fs=[]
        for i in range(n+1):
            a=(j+i/n)*pi/count+.00085*(1-2*i/n)
            for w,y in [(-d/2,-depth/2),(d/2,-depth/2),(d/2,depth/2),(-d/2,depth/2)]:
                x,_,z=arc(r+w,h+w,a)
                vs.append((x,y,z))
            if i:
                for k in range(4):
                    a0=(i-1)*4+k;b0=(i-1)*4+(k+1)%4
                    fs.append((a0,b0,b0+4,a0+4))
        geom(vs,fs+[(3,2,1,0),tuple(range(n*4,n*4+4))],m)
for i in range(41):
    a=(i+.5)*pi/41
    x,_,z=arc(7.565,3.96,a)
    box('Teal',(x,0,z),(.095,.64,.20),pi*.5-a,'Y')
    for s in [-1,1]:pipe('Brass',(x,s*.31,z),(x,s*.35,z),.039,8)
for x in [-3.7,3.7]:pipe('Iron',(x,0,6.22),(x,0,9.24),.036)
box('Iron',(0,0,6.21),(15.9,.134,.155))
for i in range(3):
    tube('Cable',[(j*.25-8,-.28,5.86-.19*i-.95*(1-((j-32)/32.)**2)) for j in range(65)],.017 if i else .028,8)
finish('Arch',.012)
# Part-vaulted roof with clerestory gaps.
for s in [-1,1]:
    for j in range(19):
        low=j*.0605;high=(j+1)*.0605
        a=V(arc(8.13,4.6,low));b=V(arc(8.13,4.6,high))
        a.x*=s;b.x*=s
        box('Brick',(a+b)*.5,((a-b).length+.02,8,.22),-math.atan2(b.z-a.z,b.x-a.x),'Y')
    box('Iron',(s*3.33,0,9.98),(.21,8,.42))
for j in range(8):box('Iron',(0,j-3.5,10.2),(7,.077,.23))
for j in range(9):box('Steel',((j-4)*.8,0,10.35),(.041,8,.065))
finish('Vault',.008)
# Service deck, manifolds, marker lights and spare conduit runs.
for z,r,m in [(3.46,.285,'Teal'),(4.01,.158,'Signal'),(4.37,.096,'Steel')]:
    pipe(m,(0,-4,z),(0,4,z),r,36)
    for y in [-3.51,-.12,0,3.51]:
        pipe('Iron',(0,y-.048,z),(0,y+.048,z),r+.065,32)
        for i in range(10):
            a=tau*i/10
            p=V((cos(a)*(r+.033),y,z+sin(a)*(r+.033)))
            pipe('Steel',p+V((0,-.07,0)),p+V((0,.07,0)),.017,6)
for y in [-3.51,3.51]:
    box('Iron',(0,y,3.08),(1.38,.106,.126))
    for x in [-.516,.516]:pipe('Steel',(x,y,3.08),(x,y,6.92),.019)
box('Iron',(0,0,4.75),(1.81,8,.16))
for x in [-.86,.86]:
    for y in range(-4,4):pipe('Paint',(x,y,4.83),(x,y,5.93),.029)
    for z in [5.33,5.93]:pipe('Paint',(x,-4,z),(x,4,z),.032)
finish('Gallery',.006)
for label in ['Sign','Way','Alert','Castle','Hell']:
    box('Iron',(0,0,0),(3.32,.16,.92))
    box(label,(0,-.09,0),(3.2,.032,.8))
    for s in [-1,1]:
        pipe('Steel',(s*1.35,0,.42),(s*1.35,0,1.2),.023)
        for z in [-.34,.34]:pipe('Steel',(s*1.54,-.12,z),(s*1.54,0,z),.018,8)
    finish('Plate'+label,.009)
for kind in ['Tube','Sun']:
    box('Iron',(0,0,.025),(.38,2.04,.134))
    box('Steel',(0,0,-.052),(.318,1.94,.031))
    for s in [-1,1]:
        pipe(kind,(s*.078,-.93,-.11),(s*.078,.93,-.11),.038)
        box('Cable',(0,s*.94,-.079),(.329,.057,.131))
        pipe('Iron',(0,s*.8,0),(0,s*.8,.85),.019)
    finish('Luminaire'+kind,.007)
# Cabinet stack with shutoff handles, meter windows, cable ducts and louvers.
for i in [-1,0,1]:
    x=i*.71
    box('Iron',(x,0,1.),(.706,.53,2))
    box('Teal',(x,-.277,1.04),(.67,.046,1.84))
    box('Blank',(x,-.315,1.6),(.453,.057,.235))
    for j in range(3):
        box('Bone',(x+.136*(j-1),-.348,1.6),(.115,.018,.134))
        box('Cable',(x+.136*(j-1),-.366,1.58),(.007,.013,.088),.46-j*.27,'Y')
        pipe('Stop' if j==i+1 else 'Tube',(x+.12*(j-1),-.28,1.28),(x+.12*(j-1),-.329,1.28),.025)
    box('Steel',(x+.22,-.339,.97),(.045,.058,.21))
    for j in range(10):box('Iron',(x,-.32,.325+.033*j),(.41,.043,.018),-.36,'X')
    for j in range(3):tube('Cable',[(x-.156+.143*j,.1,1.99),(x-.156+.14*j,.1,2.18),(x-.1+.12*j,.2,2.31),(x+.11+.09*j,.49,2.42)],.021)
finish('Cabinet',.007)


# Exchangeable props and impact fragments.
for m in ['Stone','Ash','Tile','Brick','Iron','Paint','Water','Lava','Shadow','Teal','Tube','Sun','Moon','Stop','Steel','Signal']:
    box(m,(0,0,0),(1,1,1));finish('Block'+m,.019)
for m in ['Water','Lava','Tube','Sun','Moon','Stop','Bone','Mire','Steel','Blue','Pupil','Brass','Signal','Lime']:
    orb(m,(0,0,0),(.5,.5,.5),20,12);finish('Drop'+m,0)
for m in ['Tube','Moon','Sun','Stop','Steel','Paint','Iron','Signal','Teal','Lava','Cable','Lime']:
    pipe(m,(0,0,-.5),(0,0,.5),.5,24);finish('Rod'+m,0)
for m in ['Signal','Steel','Tube','Sun','Moon','Stop']:
    tube(m,[(.5*cos(tau*i/64),.5*sin(tau*i/64),0) for i in range(65)],.012,8,False)
    finish('Rim'+m,0)
for i in range(5):
    n=7
    ring=[(random.uniform(.29,.56)*cos(tau*j/n),random.uniform(.29,.56)*sin(tau*j/n)) for j in range(n)]
    geom([(x,y,random.uniform(.15,.35)*s) for s in [-1,1] for x,y in ring],
        [tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]+[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)],['Brick','Stone','Ash','Iron','Tile'][i])
    finish('Shard'+str(i),.023)
# Pump, vintage pressure bell and hand crank.
box('Shadow',(0,0,.125),(1.68,1.88,.25))
for j in [-1,1]:
    box('Steel',(j*.465,0,.271),(.212,1.62,.12))
    box('Teal',(j*.35,0,.52),(.18,1.23,.45))
pipe('Teal',(0,-.6,.93),(0,.65,.93),.5,48)
for j in range(24):
    a=j*tau/24
    box('Teal',(.503*cos(a),.18,.93+.503*sin(a)),(.1,.81,.036),-a,'Y')
for y,r,m,dy in [(-.67,.61,'Iron',.31),(-.87,.62,'Paint',.06),(-.93,.47,'Teal',.09),(-1,.29,'Steel',.06),(-1.06,.16,'Iron',.12),(.63,.56,'Steel',.08)]:
    pipe(m,(0,y,.93),(0,y+dy,.93),r,48)
for i in range(16):
    a=tau*i/16
    x,z=.54*cos(a),.93+.54*sin(a)
    pipe('Steel',(x,-.91,z),(x,-.84,z),.041,6)
wheel(0,-1.21,.93,.33)
tube('Teal',[(0,-.51,1.31),(0,-.51,1.74),(0,-.48,1.87),(0,-.4,1.98),(0,-.29,2.04),(0,-.15,2.07),(0,.78,2.07)],.188,32)
for z in [1.57,1.67]:pipe('Steel',(0,-.51,z),(0,-.51,z+.07),.265,28)
finish('Motor',.008)

# Fortress tracery, narrow lancets and rose window.
for s in [-1,1]:
    for i in range(4):
        tube('Stone' if i!=2 else 'Brass',[(s*(7.75-.115*i)*(1-t**2),0,5.+7.4*t) for t in [j/40 for j in range(41)]],.132 if i!=2 else .074,10)
    for x in range(5):
        pipe('Shadow',(s*(7.15+x*.21),0,0),(s*(7.15+x*.21),0,5.14),.198,14)
    for z in [.32,.62,4.79,4.99]:box('Stone',(s*7.55,0,z),(1.44,1.27,.18))
for i in range(3):
    r=1.47-.105*i
    tube('Brass' if i==1 else 'Stone',[(r*cos(j*tau/72),0,10.13+r*sin(j*tau/72)) for j in range(73)],.084,10)
for k in range(12):
    a=k*tau/12
    path=[(.82*cos(a)+.425*cos(a)*cos(t)-.192*sin(a)*sin(t),0,10.13+.82*sin(a)+.425*sin(a)*cos(t)+.192*cos(a)*sin(t)) for t in [j*tau/24 for j in range(25)]]
    tube('Iron',path,.043,9)
    geom(path[:-1],[tuple(range(24))],'Moon' if k%2 else 'Sun')
finish('Lancet',.01)
for i in range(23):
    x=random.uniform(-1.,1.);y=random.uniform(-1,1)
    h=random.uniform(2,6)*(1.3-.48*abs(x))
    tube('Ash',[(x,y,-.36),(x,y,h*.78),(x+.16,y,h)],[.39,.32,.08],6)
    if i%3==0:pipe('Lava',(x+.32,y,.05),(x+.32,y,h*.7),.032,6)
finish('Basalt',.035)
# Player faces -Y in Blender. The model library uses the same forward axis.
exec(compile((base/'Tools/props.py').read_text('utf8'),'props.py','exec'))
for module in ['menagerie','arrival_props','champions']:
    exec(compile((base/('Tools/'+module+'.py')).read_text('utf8'),module+'.py','exec'))
(out/'kit.json').write_text(json.dumps(dict(assets=assets,surfaces=surfaces),indent=1))
print('KIT:',len(assets),'parts',sum(i['faces'] for i in assets.values()),'faces')


if 'preview' in args:
    def place(name,x,y,z,yaw=0,scale=(1,1,1)):
        o=bpy.data.objects[name].copy()
        scene.collection.objects.link(o)
        o.hide_render=False
        o.location=(x,y,z)
        o.rotation_euler.z=yaw
        o.scale=scale
    def lamp(p,c,power,size):
        l=bpy.data.lights.new('Softbox','AREA')
        l.energy=power;l.color=c;l.shape='DISK';l.size=size
        o=bpy.data.objects.new('Lamp',l)
        scene.collection.objects.link(o);o.location=p
    for y in range(-8,33,8):
        for x in (-16,-8,0,8,16):
            place('Paving',x,y,-.5 if x==0 else 0)
            if x==0:
                for s in [-1,1]:
                    place('Paving',s*2.5,y,0,0,(.375,1,1))
                    place('Drain',s*1.24,y,0)
                    place('Stripe',s*1.71,y,0)
                place('Sluice',0,y,0)
        place('Arch',0,y,0)
        place('Vault',0,y,0)
        for s in [-1,1]:
            place('Pier',s*7.82,y,0)
            place('Gallery',s*6.52,y,0)
            place('Luminaire'+('Sun' if s==1 else 'Tube'),s*5.84,y,4.31)
            place('BlockBrick',s*10.,y,4.,0,(.72,8.,8.))
            place('BlockTile',s*9.61,y,1.15,0,(.14,8.,2.3))
            place('PlateAlert',s*7.98,y-1.0,2.75,0,(.39,)*3)
            lamp((s*5.83,y,4.05),(1,.42,.14) if s==1 else (.35,.85,1),580,1.5)
            place('Cabinet',s*8.9,y+2.,0,-s*pi/2)
            place('Motor',s*6.34,y+3.,0,-s*.75)
        lamp((0,y,9.54),(.55,.71,1),1740,5)
        if y%16==8:place('PlateSign',0,y,4.8)
    scene.world=bpy.data.worlds.new('Haze')
    scene.world.use_nodes=True
    nodes=scene.world.node_tree.nodes
    nodes['Background'].inputs[0].default_value=(.35,.52,.79,1)
    nodes['Background'].inputs[1].default_value=.65
    sun=bpy.data.lights.new('Dawn','SUN')
    sun.energy=6.8;sun.color=(1,.66,.39);sun.angle=.085
    o=bpy.data.objects.new('Dawn',sun);scene.collection.objects.link(o)
    o.rotation_euler=(.77,-.31,.3)
    camera=bpy.data.cameras.new('Camera')
    camera.lens=25
    cam=bpy.data.objects.new('Hero',camera);scene.collection.objects.link(cam)
    cam.location=(3.1,-5.7,1.53)
    cam.rotation_euler=(V((1.8,8,2.82))-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.camera=cam
    scene.render.engine='CYCLES';scene.cycles.samples=12
    scene.cycles.max_bounces=5
    scene.cycles.use_denoising=True
    prefs=bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type='OPTIX';prefs.get_devices()
    for d in prefs.devices:d.use=d.type=='OPTIX'
    if any(d.use for d in prefs.devices):scene.cycles.device='GPU'
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - Medium High Contrast'
    scene.render.resolution_percentage=100;scene.render.resolution_x=1440;scene.render.resolution_y=810
    scene.render.filepath=str(out/'Foundry.png')
    bpy.ops.render.render(write_still=True)
