"""Anatomical detailing for the three sewer ecologies. Invoked by foundry.py."""
mat('Chitin','ebd9ba',.28,.07,'Carapace',period=.73)
mat('Flesh','edc7b6',.35,.0,'Marrow',period=.52)
mat('Bonehorn','ebbc83',.42,.05,'Stone',period=.32)
mat('Scoria','b4afb1',.52,.21,'Char',period=.61)
mat('Oil','172b2c',.12,.43,'Glass',period=.22)
mat('Nerve','84fff0',.22,em=2.18)
mat('Ember','ff641d',.24,em=4.6)
mat('Violet','88aeef',.24,em=1.8)
mat('Sinew','772e20',.42,tex='Marrow',period=.25)

def thorn(m,p,q,r,bend=(0,0,0),n=12):
    p,q=V(p),V(q)
    v=[j/8 for j in range(9)]
    tube(m,[p.lerp(q,t)+V(bend)*sin(t*pi) for t in v],[.002+r*(1.-t)**.68*(1+.09*sin(18*t)) for t in v],n)
def rind(m,p,rad,spin=0,d=.014,ang=.0,n=44,h=24):
    vs=[];fs=[]
    rot=Matrix.Rotation(spin,3,'Y')@Matrix.Rotation(ang,3,'Z')
    for j in range(h+1):
        a=pi*(j/h-.5)
        for k in range(n):
            b=tau*k/n
            bulge=1.+d*(sin(b*7.+a*2)+.57*cos(a*11-b*5)+sin(a*6+b*4.))*(cos(a)**2)
            x,y,z=rad
            vs.append(V(p)+rot@V((x*cos(a)*cos(b)*bulge,y*cos(a)*sin(b)*bulge,z*sin(a)*bulge)))
            if j:
                u=(j-1)*n+k;l=(j-1)*n+(k+1)%n
                fs.append((u,l,l+n,u+n))
    geom(vs,fs,m,True)
def wing(s,elder):
    # Continuous scalloped membrane, radial tendons, narrow spurs on the leading edge.
    tip=2.05 if elder else 1.61
    root=V((s*.34,.23,.95));wrist=V((s*1.08,.07,1.84))
    fingers=[V((s*(tip-.172*i),.55+i*.088,1.63-i*.249+.018*i*i)) for i in range(8)]
    tube('Scoria',[root,(s*.71,-.04,1.41),wrist],[.174,.107,.077],22)
    thorn('Bonehorn',wrist,wrist+V((s*.199,.05,.265)),.057)
    for i,end in enumerate(fingers):
        start=wrist.lerp(root,(i/8.)**2)
        path=[start.lerp(end,k/16)+V((0,-.047,.09))*sin(pi*k/16) for k in range(17)]
        tube('Scoria',path,[.036*(1-k/17)+.008 for k in range(17)],10)
        if i>=7:continue
        vs=[];fs=[]
        for j in range(17):
            t=j/16
            for k in range(10):
                v=k/9
                a=start.lerp(wrist.lerp(root,((i+1)/8)**2),v)
                b=end.lerp(fingers[i+1],v)
                vs.append(a.lerp(b,t)+V((-s*.058*t*t*sin(pi*v),.119*sin(pi*t)*sin(pi*v),.09*sin(pi*t)+.112*t*t*sin(pi*v))))
                if k and j:
                    m=j*10+k;fs.append((m-11,m-10,m,m-1))
        geom(vs,fs+[q[::-1] for q in fs],'Flesh',True)
    for i in range(10):
        p=wrist.lerp(root,i/10)
        thorn('Scoria',p,p+V((s*.082,-.083,.145)),.049)
def leg(s,j,material):
    y=.33*(j-1)
    a=V((s*.4,y,.48));b=V((s*(.93+.08*sin(j*3)),y*1.8,.73-.09*j));c=V((s*1.18,2*y,.28));f=V((s*1.04,y*2.35,.039))
    tube('Flesh',[a,a.lerp(b,.35),b,b.lerp(c,.32),c,f],[.11,.146,.084,.109,.059,.014],16)
    for p,q,r in [(a,b,.133),(b,c,.093),(c,f,.059)]:
        tube(material,[p.lerp(q,t) for t in (.06,.27,.61,.88)],[r*.84,r*1.12,r,r*.65],16)
        thorn('Bonehorn',p.lerp(q,.29),p.lerp(q,.33)+V((s*.086,.04,.118)),r*.28)
    rind(material,b,(.109,.11,.091),n=16,h=9)
def jaw(s,elder):
    tube('Flesh',[(s*.32,-.39,.57),(s*.57,-.72,.37),(s*.77,-.86,.56)],[.143,.165,.162],18)
    rind('Chitin',(s*.75,-.86,.58),(.225,.25,.246),s*.24)
    for i in [-1,1]:
        a=V((s*.775,-.93,.56+.094*i))
        thorn('Chitin',a,(s*.515,-1.335,.58+.048*i),.141,(s*.024,-.045,.111*i),20)
        for j in range(5):
            p=a+V((-s*j*.046,-.11-j*.052,.039*i))
            thorn('Bonehorn',p,p+V((0,-.034,-.092*i)),.027)
for kind in range(6):
    locale=kind//2; elder=kind%2
    scale=['Chitin','Scoria','Scoria'][locale]
    trace=['Nerve','Violet','Ember'][locale]
    rind('Flesh',(0,.03,.57),(.625,.523,.56),d=.036)
    # Coiled dorsal plates keep the silhouette, with soft tissue visible underneath.
    for j in range(4):
        k=1-.171*j;z=.427+.218*j
        rind(scale,(.047*sin(j*3),.15+.045*j,z),(.74*k,.66*k,.33*k+.048),.09*sin(j*4),.028,n=64,h=31)
        L=[V((k*.706*cos(i*tau/68),.155+j*.045+k*.636*sin(i*tau/68),z+.048*sin(3*i*tau/68+j))) for i in range(69)]
        tube('Oil',L,.038,10);tube(trace,[p+V((.021*p.x,0,-.038)) for p in L],.009,8)
        for i in range(13):
            a=pi*i/12.
            p=V((.67*k*cos(a),.14+.595*k*sin(a),z+.114))
            thorn(scale,p,p+V((.14*cos(a),.08,.212 if elder else .127)),.059)
    thorn(scale,(0,.254,1.07),(.12,.05,1.5 if elder else 1.36),.205,(-.072,.113,.026),28)
    rind('Flesh',(0,-.353,.682),(.484,.416,.412),d=.025)
    if locale==1:
        # Elongated, hooked snout and swept ears. Wings are separate instances
        # so the membranes follow a different beat from the carapace.
        rind('Scoria',(0,-.56,.788),(.297,.463,.185),d=.032)
        tube('Bonehorn',[(0,-.74,.79),(0,-.89,.755),(0,-1.02,.681),(0,-1.094,.546)],[.163,.135,.079,.004],22)
        for s in (-1,1):
            thorn('Scoria',(s*.271,-.42,.957),(s*.51,-.14,1.54),.147,(s*.01,-.083,.067),20)
            thorn('Flesh',(s*.26,-.545,1.028),(s*.481,-.226,1.469),.088,(s*.013,-.072,.061))
            for j in range(4):
                u=j*.063
                thorn('Scoria',(s*(.17+u),-.61,.58),(s*(.27+u),-.62+j*.03,.08+u),.079,(s*.083,-.064,-.026))
    if locale==2:
        # Split basalt face plates. The light comes through narrow fissures.
        for k in range(7):
            a=(k-3)*.152
            tube('Scoria',[(a*.89,-.567,.73),(a,-.684,.941),(a*.932,-.476,1.23-.3*abs(a)),(a*.906,-.329,1.47-.6*abs(a))],[.109,.127,.129,.012],7)
            tube('Ember',[(a*.89,-.702,.806),(a+.052,-.793,.932),(a*.93,-.624,1.085)],[.013,.021,.008],8)
        for s in (-1,1):
            thorn('Bonehorn',(s*.27,-.736,.39),(s*.34,-.982,.89),.092,(s*.038,-.061,.02),18)
            for k in range(4):
                thorn('Scoria',(s*(.537+.088*k),-.06,.88),(s*(.778+.106*k),-.115,1.58-.157*k),.139,(.01,.12,.045),9)
    rind('Oil',(0,-.712,.535),(.265,.119,.213),d=.016)
    # A soft scalloped lip and irregular red lamellae inside the mouth.
    for j in range(3):
        r=.215-j*.047
        tube('Sinew' if locale!=2 or j!=1 else 'Flesh',[(r*cos(a*.157),-.830-j*.003+.019*sin(.94*a),.531+r*.81*sin(a*.157)+.012*sin(.94*a)) for a in range(41)],.027-j*.005,10,False)
    for i in range(32):
        a=tau*i/32
        p=V((.14*cos(a),-.849,.536+.118*sin(a)))
        q=V((.08*cos(a+.16),-.864,.535+.056*sin(a)))
        thorn('Flesh' if i%3 else 'Sinew',p,q,.013,(0,-.026,0),8)
    for s in [-1,1]:
        # Serrated mandible and maxilla, small inset compound eyes.
        rind(scale,(s*.297,-.524,.814),(.282,.262,.186),-s*.288,.023)
        if locale:
            rind(trace,(s*.237,-.794,.765),(.126,.041,.028),-s*.334,n=24,h=10)
        for i in range(3 if not locale else 0):
            p=V((s*(.17+.105*i),-.757+.038*i,.75+.048*i))
            rind('Oil',p,(.081,.063,.061),n=18,h=11)
            rind(trace,p+V((0,-.051,.004)),(.038,.022,.033),n=15,h=9)
        for i in range(7):
            a=i*.36+.17
            p=V((s*.241*sin(a),-.817+.036*cos(a),.526+.185*cos(a)))
            thorn('Bonehorn',p,p+V((-s*(.053+.034*sin(i*14)), -.065-.026*cos(i*7),-(.093+.04*sin(2*i))*cos(a))),.031,(0,-.039,.009),15)
        thorn(scale,(s*.41,-.55,.628),(s*.076,-.956,.353),.115,(s*.032,-.071,-.12),18)
        for i in range(5):
            p=V((s*(.47-.017*i),-.39+.14*i,.76+.094*i))
            thorn(scale,p,p+V((s*.21,.166,.177)),.101)
        if locale==0:
            for j in range(3):leg(s,j,scale)
            jaw(s,elder)
        elif locale==1:
            rind(scale,(s*.34,.23,.95),(.171,.164,.24))
            thorn('Scoria',(s*.21,.06,.36),(s*.27,.49,-.129),.121,(s*.073,-.072,.015))
            for i in range(3):thorn('Bonehorn',(s*.27,.45,-.062),(s*(.17+.097*i),.332,-.265),.039)
        else:
            rind(scale,(s*.58,.008,.837),(.298,.281,.309),s*.45)
            tube('Flesh',[(s*.518,.02,.832),(s*.858,-.17,.487),(s*.75,-.47,.28)],[.177,.194,.133],24)
            rind(scale,(s*.825,-.34,.412),(.199,.226,.194),s*.15)
            for i in range(4):thorn('Bonehorn',(s*(.65+.079*i),-.42,.299),(s*(.61+.085*i),-.781,.083),.062,(.018,-.067,.036))
            for j in range(4):
                p=V((s*.468,-.655+.114*j,.64+j*.045))
                tube('Ember',[p,p+V((s*.099,.244,.158)),p+V((s*.146,.29,.38))],[.022,.019,.003],8)
        if elder:
            pts=[V((s*(.347+.411*sin(t*2.3)),.026+.335*t,.911+.942*t)) for t in [j/29 for j in range(30)]]
            tube('Bonehorn',pts,[.016+.177*(1-j/29)**.8*(1+.079*sin(j*2.1)) for j in range(30)],20)
            for j in range(4,21,4):tube(scale,pts[j:j+2],[.02+.18*(1-j/29)**.8]*2,18)
        for i in range(12):
            p=V((s*(.322+.076*sin(i*3.7)),-.637+.021*i,.499+.029*i))
            thorn(scale,p,p+V((s*(.119+.043*sin(i)),-.163,.06*sin(i))),.009,(s*.015,-.014,-.027),7)
    finish('Creature'+str(kind),0)
for s,suffix in [(-1,'L'),(1,'R')]:
    wing(s,True)
    for k in range(len(points)):points[k]=V(points[k])-V((s*.34,.23,.95))
    finish('Mantle'+suffix,0)
