"""Garment form and exposed skin from a shared continuous MakeHuman HM08 cage."""
form=np.load(ue/'Tools/Form.npz')
P,F,A,J=[form[k] for k in ('p','faces','arm','joint')]

def ease(a,b,x):
    t=np.clip((x-a)/(b-a),0,1)
    return t*t*(3-2*t)

def solve_shell(stiff):
    # Simulate a reduced cloth shell. Pin shoulder line; constrain warp, weft and
    # diagonal yarns against measured horizontal sections of the fitting form.
    h,w=41,68
    zz=np.linspace(1.945,1.151,h)[:,None]
    a=np.arange(w)[None,:]*(2*np.pi/w)
    p=P[A<.05]
    rx=[];ry=[]
    for z in zz[:,0]:
        q=p[abs(p[:,2]-z)<.046]
        rx.append(np.clip(np.quantile(abs(q[:,0]),.975),.182,.254))
        ry.append(np.clip(np.quantile(abs(q[:,1]),.975),.127,.178))
    rx=np.array(rx)[:,None];ry=np.array(ry)[:,None]
    for _ in range(4):
        for r in [rx,ry]:r[1:-1]=(r[:-2]+r[2:]+2*r[1:-1])*.25
    phi=a+.019*np.sin(zz*8+a*2)
    x=(rx+.045+.008*np.cos(a*5+zz*3))*np.sin(phi)
    y=(ry+.032+.006*np.cos(a*7-zz*8))*np.cos(phi)
    start=np.stack([x,y,zz+np.zeros_like(x)],2)
    pos=start.copy();last=pos.copy()
    pinned=ease(1.953,1.833,zz)[:,:,None]
    def length(v):return np.maximum(1e-8,np.linalg.norm(v,axis=2,keepdims=True))
    links=[]
    for j,k in [(0,1),(1,0),(1,1),(1,-1),(0,2),(2,0)]:
        links.append((j,k,length(np.roll(start,(j,k),(0,1))-start)*(1.022 if j==0 else 1.)))
    for iteration in range(64):
        prev=pos.copy()
        pos+=pinned*((pos-last)*.87+[0,0,-.0011])
        last=prev
        corr=np.zeros_like(pos)
        for j,k,rest in links:
            v=np.roll(pos,(j,k),(0,1))-pos
            acc=v*(1-rest/length(v))*(.172 if j+k<=1 else stiff)
            if j:acc[:j]=0
            corr+=acc-np.roll(acc,(-j,-k),(0,1))
        pos+=corr*pinned
        pos+=(start-pos)*(.018+stiff*.33)
        # Elliptical collision constraint, 8 mm clearance for the lining.
        radius=np.hypot(pos[:,:,0]/(rx+.008),pos[:,:,1]/(ry+.008))
        pos[:,:,:2]/=np.minimum(radius,1)[:,:,None]
    return pos-start
drapes=[solve_shell(stiffness) for stiffness in (.049,.096,.149)]
def drape(o,coords,mask):
    if 'Headwear' in o.name:return
    x,y,z=coords.T.copy()
    if o.name.startswith('Foundation'):
        h=np.clip((1.945-z)*40/.794,0,39.999)
        w=np.arctan2(x/.26,y/.18)*(68/(2*np.pi))%68
        i=h.astype(int);j=w.astype(int)%68
        dh=(h-i)[:,None];dw=(w-np.floor(w))[:,None]
        m=drapes[0 if suit in ['original','festival','ronin'] else 2 if suit in ['rescue','rider','pilot','diver'] else 1]
        def band(k):return m[k,j]*(1-dw)+m[k,(j+1)%68]*dw
        offset=band(i)*(1-dh)+band(i+1)*dh
        coords+=offset*ease(1.14,1.28,z)[:,None]*ease(1.96,1.83,z)[:,None]*np.array([.84,.91,.68])
        coords[:,0]*=1.-.062*ease(1.05,1.62,z)*ease(2.08,1.94,z)
    else:
        t=ease(1.23,1.62,z)
        coords[:,0]-=np.sign(x)*(.013*t+.081*t*(abs(x)-.269))
        coords[:,1]*=1.-.084*t
    # Metal snaps, lining, seam allowances and main panels remain registered.
    coords[:,2]-=.019*ease(1.89,2.045,z)*ease(.10,.303,abs(x))

def next_skin(rig,cut):
    # Covered body is only needed for fitting. Cull it after draping; the
    # visible hands / wrists / elbows are the unbroken original topology.
    faces=F[np.all((A>.86)[F] & (P[F,2]<cut),axis=1)]
    keep,indices=np.unique(faces,return_inverse=True)
    co=P[keep].copy()
    xx,yy,z=co.T.copy();s=np.sign(xx)
    co[:,0]=s*(.269+(abs(xx)-.269)*(1.04+.16*ease(1.218,1.51,z))-.011*ease(1.29,1.61,z))
    co[:,1]*=1.02+.16*ease(1.26,1.5,z)
    m=bpy.data.meshes.new('Skin')
    m.from_pydata(co.tolist(),[],indices.reshape(-1,4).tolist());m.update()
    o=bpy.data.objects.new('Skin',m);bpy.context.scene.collection.objects.link(o)
    o.parent=rig;o.matrix_world=Matrix.Identity(4)
    remat(o,'Dermis')
    uv=m.uv_layers.new()
    for l,entry in zip(m.loops,uv.data):
        ix=l.vertex_index
        entry.uv=(math.atan2(yy[ix],abs(xx[ix])-.269)/math.pi,z[ix]*4.)
    colors=[]
    for i,index in enumerate(keep):
        v=co[i];side='R' if v[0]>0 else 'L'
        el=ease(1.506,1.653,v[2])
        wrist=ease(1.285,1.207,v[2])
        palm=ease(1.254,1.166,v[2])
        digit=int(np.argmax(J[index]));strength=J[index,digit]/70.
        finger=ease(0,.87,strength)
        weights={'Shoulder':el*el,'ElbowFold':2*el*(1-el),'Elbow':(1-el)**2-wrist,
                 'Wrist':wrist*(1-palm),'Palm':wrist*palm*(1-finger)}
        groups={b+side:q for b,q in weights.items()}
        if finger>0:
            for k in range(3):
                groups['Digit'+side+str((digit-1)%5)+str(k)]=wrist*palm*finger*max(0.,1.-abs(k+1-max(1.,strength)))
        for b,val in groups.items():
            if val>.00001:(o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([i],float(val),'REPLACE')
        pink=math.exp(-((v[2]-1.087)/.075)**2)+.55*math.exp(-((v[2]-1.571)/.041)**2)
        colors.append((.54,.256-.034*pink,.156-.017*pink,.59))
    c=m.color_attributes.new('Color','FLOAT_COLOR','POINT')
    c.data.foreach_set('color',np.array(colors,'f').ravel())
    m.update();bpy.context.view_layer.update()
    for poly in m.polygons:poly.use_smooth=True
    bpy.context.view_layer.objects.active=o
    sub=o.modifiers.new('Surface','SUBSURF');sub.levels=2
    bpy.ops.object.modifier_apply(modifier=sub.name)
    o.modifiers.new('Skin','ARMATURE').object=rig
    return o
