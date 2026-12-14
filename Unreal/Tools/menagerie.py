"""Three neighbourhoods. Coordinates in metres, front facing -Y.
Surface nets provide one continuous volume from haunch to muzzle."""
import numpy as np
for m,c in [('Nut','936248'),('Fawn','dc9850'),('Snow','fff2ce'),('Coal','303238'),('Russet','bc521e'),('Indigo','314770'),('Coral','eb9281'),('Mist','9baab1'),('Plum','71549b'),('Sea','238e89'),('Scarlet','b53827')]:
    mat(m,c,.79,.0,'Loom',period=.19)
mat('Onyx','150f13',.126)
mat('Gilt','ffbc51',.28,.67)
mat('Plate','345b68',.29,.64)
mat('Ivory','e8eadc',.33,.38)
mat('Cobalt','304890',.25,.62)
mat('Vermilion','a34326',.3,.58)
mat('Pearl','fff9d2',.24,em=.47)
def sculpt(m,balls,delta=.031):
    b=np.array(balls,float)
    lo=(b[:,:3]-b[:,3:]).min(0)-.14
    hi=(b[:,:3]+b[:,3:]).max(0)+.14
    cells=np.ceil((hi-lo)/delta).astype(int)
    x,y,z=np.ogrid[tuple(slice(0,n) for n in cells)]
    x=x*delta+lo[0];y=y*delta+lo[1];z=z*delta+lo[2]
    field=99.
    for a,c,d,rx,ry,rz in balls:
        v=(np.sqrt(((x-a)/rx)**2+((y-c)/ry)**2+((z-d)/rz)**2)-1)*min(rx,ry,rz)
        r=.081
        field=np.minimum(field,v)-.25*r*np.maximum(0.,1.-abs(field-v)/r)**2
    offsets=np.array([[h&1,(h>>1)&1,h>>2] for h in range(8)])
    u=np.stack([field[i:i+cells[0]-1,j:j+cells[1]-1,k:k+cells[2]-1] for i,j,k in offsets],axis=-1)
    ids=np.argwhere((u.min(-1)<=0)&(u.max(-1)>0))
    ind=np.full(u.shape[:-1],-1,int);ind[tuple(ids.T)]=np.arange(len(ids))
    vals=u[tuple(ids.T)]
    accum=np.zeros_like(ids,dtype=float);ns=np.zeros(len(ids))
    fs=[]
    for axis in range(3):
        e=1<<axis
        for i in range(8):
            if i&e:continue
            p,q=vals[:,i],vals[:,i+e]
            f=(p<=0)!=(q<=0)
            t=p[f]/(p[f]-q[f])
            accum[f]+=offsets[i]+t[:,None]*(offsets[i+e]-offsets[i]);ns[f]+=1
        v=np.nonzero((vals[:,0]<=0)!=(vals[:,e]<=0))[0]
        j,k=np.eye(3,dtype=int)[[(axis+1)%3,(axis+2)%3]]
        corners=np.stack([ind[tuple((ids[v]-off).T)] for off in (0,j,j+k,k)],1)
        flip=vals[v,0]>0;corners[flip]=corners[flip,::-1]
        fs.extend(corners.tolist())
    pts=(ids+accum/ns[:,None])*delta+lo
    geom(pts.tolist(),fs,m,True)

def leaf(m,start,end,wide,thick,axis=(1,0,0),camber=(0,0,0),taper=0,n=14):
    a,b=V(start),V(end)
    u=(b-a).normalized()
    t=V(axis);t=(t-u*t.dot(u)).normalized()
    v=u.cross(t)
    vs=[];fs=[]
    for i in range(n+1):
        f=i/n;r=max(.007,sin(f*pi))**.58*(1+taper*(.5-f))
        center=a.lerp(b,f)+V(camber)*sin(f*pi)
        for l in range(18):
            h=tau*l/18
            vs.append(center+(t*cos(h)*wide+v*sin(h)*thick)*r)
            if i:
                j=(i-1)*18+l;k=(i-1)*18+(l+1)%18
                fs.append((j,k,k+18,j+18))
    geom(vs,fs,m,True)

def stripe(m,x,y,z,r,w,depth=1):
    tube(m,[(x+cos(u*tau/44)*r,y+sin(u*tau/44)*r*depth,z) for u in range(45)],w,10,False)
def curve(m,p,q,bend,r,end=None):
    tube(m,[V(p).lerp(V(q),i/15)+V(bend)*sin(pi*i/15) for i in range(16)],r if end is None else [r+(end-r)*j/15 for j in range(16)],10)
def twinkle(x,y,z,r):
    orb('Onyx',(x,y,z),(r,r*.79,r*1.13),22,15)
    orb('Pearl',(x-.24*r,y-.697*r,z+.35*r),(r*.264,)*3,14,9)
def medal(x,y,z,r):
    for m,dy,d in [('Gilt',0,1),('Plate',-.008,.76),('Pearl',-.015,.36)]:
        pipe(m,(x,y+dy,z),(x,y+dy-.013,z),r*d,20)
def ear(s,m,x,y,z,dx,h,half):
    leaf(m,(x*s,y,z),(s*(x+dx),y+.021,z+h),half,.087,camber=(0,.032,0),taper=1.1)
    leaf('Coral',(s*(x+.2*dx),y-.064,z+.085),(s*(x+.86*dx),y-.042,z+h*.85),half*.6,.028,taper=1.)
def hat(r,z,y,cloth):
    orb(cloth,(0,y,z),(r,r,.159),36)
    stripe('Gilt',0,y,z-.025,r,.023)
    leaf(cloth,(-r,y-.045,z-.028),(r,y-.045,z-.028),r*.51,.034,(0,1,0),(0,-.164,.043))
    medal(0,y-r-.01,z+.033,.056)
for kind in range(6):
    bird=kind in [2,3]
    m=['Mist','Fawn','Mist','Nut','Russet','Snow'][kind]
    trim=['Sea','Scarlet','Indigo','Plum','Scarlet','Russet'][kind]
    if not bird:
        h=[.785,.878,0,0,.90,.942][kind];f=-.351 if kind!=5 else -.311
        # Tapered spine, haunches, barrel, jowls, brow and cheeks.
        blobs=[(0,.205,.563,.348,.535,.342),(0,-.133,.615,.344,.342,.373),(0,f,h,.364,.331,.339),
               (0,f-.27,h-.083,.237,.21,.145)]
        for s in (-1,1):
            blobs.extend([(s*.167,.425,.533,.212,.274,.251),(s*.18,-.219,.476,.139,.167,.213),
                (s*.189,f-.101,h-.096,.179,.207,.168)])
        if kind==0:blobs.append((0,.174,.759,.351,.416,.229))
        if kind==5:
            for i in range(7):blobs.append((.227*cos(i*2.4),.16+.226*sin(i*2.4),.846,.198,.224,.194))
        sculpt(m,blobs,.025)
        for s in [-1,1]:
            if kind==0:
                orb(m,(s*.31,f,h+.263),(.192,.076,.191))
                orb('Coral',(s*.324,f-.054,h+.26),(.139,.038,.141))
                for j in [-1,0,1]:curve('Ivory',(s*.126,f-.388,h-.125),(s*.516,f-.369,h-.171+j*.078),(0,-.031,.037),.006,.002)
            elif kind==1:
                leaf('Nut',(s*.208,f+.046,h+.244),(s*.381,f-.088,h-.261),.158,.08,(0,1,0),(s*.108,.012,.023))
                orb('Nut',(s*.16,f-.259,h+.028),(.119,.074,.157))
            elif kind==4:
                ear(s,'Russet',.181,f,h+.124,.186,.415,.13)
                for j in range(3):
                    leaf('Snow',(s*.172,f-.199,h-.119+j*.054),(s*(.333+.039*j),f-.14,h-.218+j*.087),.066,.039,(0,0,1),taper=.83)
            else:
                leaf('Nut',(s*.271,f,h+.109),(s*.533,f+.015,h+.195),.095,.05,(0,0,1))
                tube('Gilt',[(s*(.33+.091*cos(a)),f+.15*sin(a),h+.078+.221*cos(a)) for a in np.linspace(-.85,3.93,33)],np.linspace(.086,.032,33).tolist(),16)
            twinkle(s*.156,f-.302-(.026 if kind==1 else .0),h+.034,.058 if kind!=0 else .069)
            leaf('Snow',(s*.107,f-.297,h+.129),(s*.208,f-.26,h+.141),.023,.021,(0,0,1))
            orb('Snow',(s*.093,f-.339,h-.111),(.136,.135,.108))
            curve('Nut',(s*.02,f-.467,h-.123),(s*.148,f-.45,h-.144),(0,-.009,-.013),.008)
        orb('Coral' if not kind else 'Onyx',(0,f-.487,h-.056),(.081,.063,.057))
        orb('Pearl',(-.019,f-.541,h-.026),(.014,.008,.009))
        if kind in [1,4]:leaf('Coral',(-.009,f-.429,h-.159),(.021,f-.454,h-.29),.054,.031)
        if kind==0:
            hat(.235,h+.271,f,'Sea')
            curve('Coral',(0,.624,.515),(.49,1.22,.907),(.119,.138,-.44),.048,.017)
        if kind==1:
            stripe('Scarlet',0,-.17,.641,.364,.059,.994)
            # Brass tank and double webbing for the pump retriever.
            pipe('Sea',(0,.534,.934),(0,.024,.934),.149,30)
            for j in [.04,.208,.474]:
                pipe('Gilt',(0,j,.934),(0,j+.037,.934),.157,28)
            curve('Fawn',(0,.581,.6),(.24,.94,1.033),(.008,.13,.089),.082,.043)
        if kind==4:
            leaf('Russet',(0,.545,.596),(-.28,.912,1.283),.196,.184,camber=(.158,.136,.031))
            leaf('Snow',(-.137,.995,1.086),(-.433,.837,1.386),.134,.117,camber=(.008,.016,.04),taper=.89)
        if kind==5:
            stripe('Scarlet',0,-.161,.721,.371,.048)
            for i in range(5):orb('Snow',((i-2)*.092,f-.186,h+.227+.043*sin(i)),(.10,.093,.102))
        for s in [-1,1]:
            leaf(trim,(s*.293,-.25,.635),(s*.067,-.479,.318),.085,.028,(1,0,0),(s*.046,-.033,-.042))
        medal(0,-.504,.379,.09)
    else:
        owl=kind==3
        sculpt(m,[(0,.065,.579,.351,.323,.466),(0,-.107,.937,.416 if owl else .312,.305,.337),(0,.339,.493,.221,.277,.218)],.025)
        orb('Snow',(0,-.164,.574),(.266,.177,.322))
        for s in (-1,1):
            x=s*(.178 if owl else .132)
            if owl:
                ear(s,'Nut',.216,-.059,1.093,.144,.308,.096)
                orb('Fawn',(x,-.328,.962),(.202,.096,.204))
                tube('Gilt',[(x+.177*cos(tau*j/40),-.418,.968+.179*sin(tau*j/40)) for j in range(41)],.015,10,False)
            twinkle(x,-.421 if owl else -.385,.978,.108 if owl else .067)
            for j in range(3):
                leaf(trim,(s*.07,.009,.47),(s*(.15+.158*j),.602,.152),.103,.047,(1,0,0))
            for k in range(3):
                leaf('Gilt',(s*.142,-.028,.284),(s*(.107+k*.043),-.218,.19),.029,.024)
        leaf('Gilt',(0,-.298,.922),(0,-.629,.825),.093,.081,taper=1.1)
        stripe(trim,0,-.052,.723,.334,.056)
        medal(0,-.414,.691,.064)
        for i in range(6):
            leaf(trim,(.222,-.046,.72),(.654,.639,.402+.033*i),.036,.019,(0,0,1),(.096,.039,.207))
        if not owl:
            hat(.28,1.169,-.118,'Plate')
            leaf('Scarlet',(0,-.144,1.276),(.193,.367,1.394),.095,.054,(0,0,1),(0,-.094,.17))
    finish('Creature'+str(kind),0)
    if bird:
        for s,label in [(-1,'L'),(1,'R')]:
            leaf(m,(0,0,0),(s*.648,.046,.424),.211,.09,(0,1,0),(0,0,.072))
            for row in range(3):
                for j in range(9-row):
                    t=j/8
                    spread=1.03-row*.214
                    leaf([trim,m,'Snow'][row],(s*(.121+.186*t),.199*t,.061+.039*row),
                        (s*spread*(1-.38*t),-.174+.823*t,.67-.714*t+.026*row),.096,.042,
                        (0,1,0),(0,-.068,.084),.42)
            finish('Wing'+str(kind)+label,0)
    else:
        for j in range(2):
            leaf(m,(0,0,.042),(0,-.014,-.377),.124,.12,(1,0,0),(0,.057*j,-.018),.36)
            orb('Nut' if kind==5 else 'Snow',(0,-.043,-.392),(.119,.164,.105))
            if kind!=5:
                for t in [-1,0,1]:orb('Snow',(t*.059,-.146,-.411),(.047,.071,.066),16,8)
            finish('Paw'+str(kind)+str(j),0)
