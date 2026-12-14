"""Sculpt against the garment panels before export, in their bind pose."""
import bmesh
def tailor(o,cloth_ids):
    mesh=o.data
    # Split long spans only. Avoid giving the dense eyelash-scale structures on
    # buckles and fingers the same tessellation as the wide back panel.
    bm=bmesh.new()
    bm.from_mesh(mesh)
    lim=.019 if o.name.startswith('Foundation') else .014
    edges=[e for e in bm.edges if e.calc_length()>lim and e.is_manifold]
    if edges:
        bmesh.ops.subdivide_edges(bm,edges=edges,cuts=1,use_grid_fill=True,smooth=0.)
    bm.to_mesh(mesh);bm.free();mesh.update()
    n=len(mesh.vertices)
    co=np.empty((n,3),'f');no=np.empty_like(co)
    mesh.vertices.foreach_get('co',co.ravel());mesh.vertices.foreach_get('normal',no.ravel())
    ix=np.zeros(len(mesh.loops),'i');mesh.loops.foreach_get('vertex_index',ix)
    attrs=np.zeros((len(ix),2),'f')
    mesh.uv_layers[1].data.foreach_get('uv',attrs.ravel())
    fabric=np.zeros(n,'i');fabric[ix]=attrs[:,0].round().astype('i')
    x,y,z=co.T.copy()
    def gaussian(q):return np.exp(-q*q)
    def gauss(z0,h):return gaussian((z-z0)/h)
    cloth=np.isin(fabric,cloth_ids)
    radius=np.sqrt(x*x+y*y)
    # Folds converge on armpits, trouser knees and points where the shirt catches the belt.
    theta=np.arctan2(y,x)
    # Each fold has an independent origin, reach, twist and taper. Project it
    # across the seam so adjacent material panels stay sewn together.
    def fold(cx,cz,angle,length,width,depth):
        u=(x-cx)*math.cos(angle)+(z-cz)*math.sin(angle)
        v=(z-cz)*math.cos(angle)-(x-cx)*math.sin(angle)
        v+=.11*u*u/length+.0016*np.sin(4*u/length+cz*132+y*4.2)
        return depth*gaussian(u/length)*(gaussian(v/width)-.62*gaussian(v/width-1.56))
    amount=np.zeros_like(z)
    for item in [
        (-.158,1.372,.24,.126,.020,.0031),(.18,1.311,-.22,.112,.011,.0027),
        (-.175,1.293,.06,.088,.008,.0016),(.01,1.217,.05,.115,.014,.0022),
        (.213,1.545,1.34,.185,.027,.0036),(-.235,1.555,1.72,.16,.017,.0028),
        (.194,1.819,-.89,.105,.019,.004),(-.16,1.839,1.16,.083,.016,.0028),
        (-.217,1.729,.65,.073,.009,.0022),(.213,1.69,-.52,.064,.012,.002),
        (-.19,1.076,-.4,.106,.017,.0032),(.11,1.14,.66,.095,.011,.0022),
        (.16,.61,.35,.083,.019,.0035),(-.166,.645,-.33,.114,.017,.0041),
        (.125,.585,-.1,.067,.012,.0019),(-.23,.619,.1,.062,.008,.0017),
        (.151,.232,-.2,.11,.014,.0042),(-.156,.214,.28,.099,.011,.0048),
        (-.124,.276,.01,.103,.013,.0041),(.177,.297,.45,.088,.017,.0039)]:
        amount+=fold(*item)
    amount*=1.17+.16*np.sin(y*24.7+z*10.)
    if 'Sleeved' in o.name:
        amount=gauss(1.838,.13)*.0014*np.sin(38*x+34*z-y*17)
    if 'Headwear' in o.name:amount=.00028*np.sin(theta*19)*np.sin(z*21)
    if o.name.startswith('Foundation'):
        amount+=fold(.085,1.453,.36,.155,.012,.0021)+fold(-.109,1.418,-.29,.153,.009,.0025)
        amount+=fold(-.158,1.761,-.88,.111,.014,.0031)+fold(.184,1.741,.72,.137,.012,.0038)
        amount+=fold(.133,1.633,.69,.069,.009,.0018)+fold(-.21,1.66,-.55,.089,.009,.0024)
        amount+=.00115*gauss(1.54,.37)*np.sin(x*94+4*np.sin(z*8)+y*27)*np.cos(z*24-y*27)
    displacement=cloth*amount
    if 'Sleeved' in o.name:
        displacement+=cloth*(fold(.28*np.sign(x),1.56,.23,.096,.013,.0043)+fold(.26*np.sign(x),1.513,-.3,.112,.019,.003))
        # Raised extensor tendons and softer creases at each knuckle and the wrist.
        wrist=gauss(1.238,.018)
        tendon=gauss(1.283,.095)*np.cos((y+.24*x)*238)*.00085
        folds=np.zeros_like(z)
        for joint in [1.085,1.118,1.149,1.199,1.241]:
            folds+=gauss(joint,.0037)*.0012-gauss(joint-.005,.002)*.00048
        displacement+=(fabric==7)*(folds+tendon-wrist*.0009)
    drape(o,co,cloth)
    co+=no*displacement[:,None]
    mesh.vertices.foreach_set('co',co.ravel())
    # Use local projection per triangle. Keep the weave direction consistent across
    # neighbouring faces and put skin and cloth in separate material slots.
    loops=len(mesh.loops);uv=np.empty((loops,2),'f')
    polys=len(mesh.polygons)
    starts=np.zeros(polys,'i');mesh.polygons.foreach_get('loop_start',starts)
    counts=np.zeros(polys,'i');mesh.polygons.foreach_get('loop_total',counts)
    normals=np.zeros((polys,3),'f');mesh.polygons.foreach_get('normal',normals.ravel())
    dominant=np.repeat(abs(normals).argmax(1),counts)
    uv[:,0]=np.where(dominant==0,y[ix],x[ix])
    uv[:,1]=np.where(dominant==2,y[ix],z[ix])
    mesh.uv_layers[0].data.foreach_set('uv',(uv/.235).ravel())
    if 'Sleeved' in o.name:
        mesh.materials.append(bpy.data.materials.get('M_Dermis') or bpy.data.materials.new('M_Dermis'))
        skin=np.array(fabric[ix[starts]]==7,dtype='i')
        mesh.polygons.foreach_set('material_index',skin)
    mesh.update()
    print("TAILOR",o.name,n,len(mesh.polygons),flush=True)

def embroidery(panel,rig):
    """Drape the satin stitches on the actual front panel, sharing its skin weights."""
    m=panel.data
    tree=BVHTree.FromPolygons([v.co for v in m.vertices],[tuple(p.vertices) for p in m.polygons])
    verts=[];uv=[];faces=[];anchors=[];colors=[]
    def ribbon(path,width,c):
        base=len(verts)
        for i,(x,z) in enumerate(path):
            x0,z0=path[max(i-1,0)]
            x1,z1=path[min(i+1,len(path)-1)]
            dist=math.hypot(x1-x0,z1-z0) or .00001
            for k in (-1,0,1):
                px=x+(z1-z0)*k*width/dist
                pz=z-(x1-x0)*k*width/dist
                point,n,face,_=tree.ray_cast(Vector((px,-1,pz)),Vector((0,1,0)))
                if point is None:raise ValueError('Shirt outside projection')
                point.y-=.0013+(.00065 if not k else 0)
                verts.append(point)
                anchors.append(min(m.polygons[face].vertices,key=lambda j:(point-m.vertices[j].co).length))
                uv.append((x*7,z*7));colors.append((*c,.86))
            if i:
                b=base+3*i
                faces.extend([(b-3,b-2,b+1,b),(b-2,b-1,b+2,b+1)])
    letters=[
        [[(0,1),(.19,0),(.5,.69),(.78,0),(1,1)]],
        [[(.02,0),(.5,1),(.98,0)],[(.25,.39),(.75,.39)]],
        [[(0,0),(0,1),(.47,1),(.82,.81),(.94,.52),(.8,.19),(.49,0),(0,0)]],
        [[(.9,1),(0,1),(0,0),(.9,0)],[(0,.5),(.73,.5)]]]
    for j,letter in enumerate(letters):
        for stroke in letter:
            p=[]
            for (a,b),(c,d) in zip(stroke,stroke[1:]):
                for k in range(8):
                    u=a+(c-a)*k/7;v=b+(d-b)*k/7
                    p.append((.114+.031*j+u*.024+v*.002,1.811+v*.036-.0017*j))
            ribbon(p,.003,(.337,.437,.088))
    for i in range(92):
        x0=(i-46)*.003
        z0=2.022-.046*math.sqrt(max(0,1-(x0/.166)**2))
        ribbon([(x0,z0),(x0+.0021,z0+x0*.005)],.00063,(.48,.47,.45))
    mesh=bpy.data.meshes.new('Thread')
    mesh.from_pydata(verts,[],faces);mesh.update()
    layer=mesh.uv_layers.new()
    for l,t in zip(mesh.loops,layer.data):t.uv=uv[l.vertex_index]
    attr=mesh.color_attributes.new('Color','FLOAT_COLOR','POINT')
    attr.data.foreach_set('color',np.array(colors,'f').ravel())
    obj=bpy.data.objects.new('Thread',mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent=rig
    obj.matrix_world=panel.matrix_world.copy()
    remat(obj,'Yarn')
    groups=[obj.vertex_groups.new(name=g.name) for g in panel.vertex_groups]
    for i,j in enumerate(anchors):
        for g in m.vertices[j].groups:
            if g.weight>0:groups[g.group].add([i],g.weight,'REPLACE')
    obj.modifiers.new('Sew','ARMATURE').object=rig
    return obj
