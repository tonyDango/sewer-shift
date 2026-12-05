"""Build the rig-fitted outfit GLBs in character/outfits.

Run with Python, NumPy and Pillow from any directory. Silhouettes are cut around
the hero's actual Godot shoulder, elbow, hip, knee, and ankle pivots.
"""
from math import cos, sin, tau, pi
from pathlib import Path
import json
import sys

import numpy as np
from headwear import make as fit_headwear
from cloth_mesh import Pattern, write_weave, export

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'character'/'outfits'

# hem, chest ease, sleeve hem width, cuff width, surface roughness
CUTS={
    'frontier': (1.29,.003,.104,.069,.81),
    'harbor': (1.17,.010,.112,.094,.86), 'relay': (1.29,-.032,.087,.061,.63),
    'rescue': (1.17,.025,.134,.106,.82), 'ronin': (1.18,.005,.190,.063,.93),
    'pilot': (1.26,.020,.120,.083,.52), 'polar': (1.20,.032,.135,.113,.64),
    'noir': (1.16,.012,.120,.092,.89), 'diver': (1.27,-.037,.082,.064,.42),
    'rider': (1.28,-.006,.108,.075,.44), 'signal': (1.22,.003,.122,.086,.67),
    'festival': (1.15,.009,.177,.064,.90), 'regent': (1.25,-.003,.107,.080,.74),
}
SHELL='shell'; SECOND='second'; BAND='band'; LINING='lining'; METAL='metal'; IVORY='ivory'


class Garment:
    def __init__(self, style):
        self.g=Pattern()
        self.style=style
        hem,ease,_,_,_=CUTS[style]
        w=.30+ease
        self.rows=[(hem,w*.97,.188+ease*.42,-.004),
                   (hem+.022,w*1.005,.195+ease*.42,-.004),
                   (1.39,w*.965,.185+ease*.50,-.002),
                   (1.51,w*.94,.178+ease*.55,.000),
                   (1.69,w*.99,.197+ease*.60,.000),
                   (1.82,w*1.055,.213+ease*.60,.006),
                   (1.94,w*1.075,.202+ease*.42,-.004),
                   (2.002,w*1.03,.167+ease*.4,-.005),
                   (2.031,.231+ease*.5,.139,-.009),
                   (2.063,.139,.111,-.016),
                   (2.064,.100,.089,-.022)]
        self.g.rings(SHELL,self.rows,n=56,flutes=.0032)

    def surface(self, x,y, face=1, lift=.009):
        a=np.array(self.rows)
        w,d,z=[np.interp(y,a[:,0],a[:,i]) for i in (1,2,3)]
        depth=d*max(0,.999-min(.995,abs(x/w))**2.15)**.46
        return (x,y,z+face*(depth+lift))

    def panel(self, mat, rows, face=1, lift=.012, edge=None):
        def point(v,u):
            f=v*(len(rows)-1); i=min(int(f),len(rows)-2)
            y,l,r=np.array(rows[i])*(1-f+i)+np.array(rows[i+1])*(f-i)
            return self.surface(l*(1-u)+r*u,y,face,lift)
        self.g.grid(mat,point,(len(rows)-1)*3,12,flip=face<0)
        if edge:
            for u in (0,1):
                self.g.pipe(edge,[point(j/30,u) for j in range(31)],.0034,6)

    def stitch(self, mat, coords, face=1, radius=.005, lift=.019):
        pts=[]
        for i in range(len(coords)-1):
            for k in range(5):
                f=k/5
                x,y=np.array(coords[i])*(1-f)+np.array(coords[i+1])*f
                pts.append(self.surface(x,y,face,lift))
        pts.append(self.surface(*coords[-1],face,lift))
        self.g.pipe(mat,pts,radius)

    def button(self, x,y, mat=METAL, width=.013, face=1):
        pos=self.surface(x,y,face,.022)
        self.g.ellipsoid(mat,pos,(width,width,.006),12,6)

    def hem(self,y,h,mat=BAND,extra=.012):
        rows=[]
        for yy in (y,y+.004,y+h-.004,y+h):
            a=np.array(self.rows)
            w,d,z=[np.interp(yy,a[:,0],a[:,i]) for i in (1,2,3)]
            rows.append((yy,w+extra,d+extra,z))
        self.g.rings(mat,rows,n=48)

    def collar(self,mat, height=.062, flared=.0):
        self.g.rings(mat,[(2.005,.190,.145,-.010),(2.034,.164,.149,-.020),
                         (2.066,.147,.147,-.025),(2.066+height,.142+flared,.147+flared,-.024),
                         (2.069+height,.107,.099,-.027)],flutes=.0015)

    def lapels(self,mat,wide=.12):
        for side in (-1,1):
            self.panel(mat,[(1.64,.018*side,.027*side),(1.79,.018*side,.104*side),
                  (1.92,.063*side,(wide+.065)*side),(1.948,.074*side,(wide+.010)*side),
                  (1.979,.082*side,(wide+.065)*side),(2.040,.112*side,.180*side)],
                  lift=.019,edge=mat)

    def collar_points(self,mat):
        for side in (-1,1):
            self.panel(mat,[(1.870,.107*side,.114*side),(1.959,.061*side,.208*side),
                            (2.024,.100*side,.194*side),(2.048,.119*side,.162*side)],lift=.022)

    def strap(self,x0,x1,width=.05,mat=LINING,front=1,top=2.01,bottom=1.29):
        rows=[]
        for f in np.linspace(0,1,9):
            y=bottom+(top-bottom)*f
            x=x0+(x1-x0)*f
            rows.append((y,x-width*.5,x+width*.5))
        self.panel(mat,rows,front,.027,mat)

    def pocket(self,x,y,w=.104,h=.115,flap=BAND):
        self.panel(SECOND,[(y,x-w*.42,x+w*.42),(y+.014,x-w/2,x+w/2),(y+h,x-w/2,x+w/2)],lift=.018,edge=SECOND)
        self.panel(flap,[(y+h-.038,x-.013,x+.013),(y+h-.02,x-w*.54,x+w*.54),
                         (y+h+.01,x-w*.54,x+w*.54)],lift=.028)
        self.button(x,y+h-.012,METAL,.006)

    def emblem(self,coords,face=-1,mat=BAND,width=.009):
        self.stitch(mat,coords,face,width,.030)

    def tail(self,side, length, fullness, formal=False):
        self.g.joint='Hip'+side
        sign=1 if side=='R' else -1
        # Hang separate back/side panels from each moving thigh so a running
        # stride can open the centre vent instead of spearing a rigid hem.
        def point(v,u):
            ang=(-pi*.5-.82)+(1.83 if formal else 2.45)*u
            radius=.28+fullness*(1-v)
            x=sign*(radius*cos(ang)-.151)
            z=(.216+.075*(1-v))*sin(ang)-.004
            hem=-length + (.19 if formal else .065)*(sin(u*pi)**2) + .047*cos(u*pi)
            return (x,hem*(1-v)+.073*v,z)
        self.g.grid(SHELL,point,10,24,flip=sign<0)
        for edge in (0,1):
            self.g.pipe(BAND if formal else SECOND,[point(v,edge) for v in np.linspace(0,1,15)],.0038,7)
        self.g.pipe(SECOND,[point(0,u) for u in np.linspace(0,1,25)],.004,7)
        self.g.joint='Body'

    def lengthwise(self,side):
        g=self.g
        sign=1 if side=='R' else -1
        kind=self.style
        _,_,sleeve,cuff,_=CUTS[kind]
        short=kind in ('ronin','festival')
        g.joint='Shoulder'+side
        rows=[(-.38,sleeve*.96,sleeve,-.004),(-.35,sleeve,sleeve*1.02,-.003),
                (-.26,sleeve*.99,sleeve*1.02,0),(-.16,max(.11,sleeve),max(.116,sleeve),0),
                (-.058,.126+max(0,sleeve-.12)*.22,.132,0),(.013,.123,.127,0),(.061,.08,.096,0),(.084,.004,.005,0)]
        if short:
            rows[0]=(-.465,sleeve,sleeve*.88,0);rows[1]=(-.422,sleeve*.99,sleeve*.86,0)
        g.rings(SECOND if kind=="frontier" else SHELL,rows,flutes=.0025)
        def band(joint,mat,y0,y1,w,d):
            g.joint=joint+side
            g.rings(mat,[(y0,w*.985,d*.985,0),(y0+.004,w,d,0),(y1-.004,w,d,0),(y1,w*.985,d*.985,0)],n=28)
        if not short:
            g.joint='Elbow'+side
            rows=[(-.351,cuff*.72,cuff*.74,0),(-.305,cuff,cuff*1.01,-.003),
                  (-.224,cuff*1.05,cuff*1.08,-.003),(-.105,max(.082,cuff*1.13),max(.085,cuff*1.13),0),
                  (-.028,max(.088,cuff*1.10),max(.088,cuff*1.10),0),(.032,.080,.086,0)]
            g.rings(SHELL if kind not in ('relay','signal','diver','frontier') else SECOND,rows,n=32,flutes=.002)
        band('Elbow',SECOND,-.325,-.281,max(.064,cuff*.94),max(.064,cuff*.94))
        if short:
            band('Shoulder',SECOND,-.459,-.409,sleeve*1.01,sleeve*.89)
            for n in range(3):
                band('Elbow',LINING,-.283+.050*n,-.272+.050*n,.069+n*.004,.067+n*.004)
        elif kind in ('harbor','rescue','regent','relay'):
            for j in range(2):
                band('Elbow',BAND if j==0 else IVORY,-.260+j*.034,-.242+j*.034,cuff*1.08,cuff*1.105)
        if kind in ('diver','rider','signal','relay','rescue'):
            g.joint='Elbow'+side
            if kind!='signal' or side=='R':
                g.ellipsoid(SECOND if kind!='signal' else BAND,(sign*.072,-.095,-.021),(.040,.123,.082))
                for yy in (-.13,-.075):
                    g.ellipsoid(METAL,(sign*.108,yy,-.017),(.006,.008,.008),10,6)
        if kind=='polar':
            for j in range(4):
                band('Shoulder',SHELL,-.32+j*.075,-.266+j*.075,.137-j*.002,.135-j*.002)
            for j in range(3):
                band('Elbow',SHELL,-.258+j*.074,-.2+j*.074,.127,.125)
        if kind in ('rider','regent','rescue','relay'):
            g.joint='Shoulder'+side
            angle=0 if sign>0 else pi
            saddle=SECOND if kind in ('relay','rider','rescue') else BAND
            shoulder_rows=[(-.133,.122,.130,0),(-.100,.130,.137,0),(-.055,.137,.143,0),
                           (.015,.129,.133,0),(.052,.096,.108,0),(.073,.062,.072,0)]
            g.rings(saddle,shoulder_rows,angle-1.18,angle+1.18,n=22)
            if kind=='rescue':
                g.rings(BAND,[(-.092,.136,.14,0),(-.082,.138,.142,0)],angle-.98,angle+.98,n=14)
            if kind=='regent':
                for j in range(7):
                    z=-.090+j*.030
                    x=.122+.025*sin(j*pi/6)
                    g.pipe(BAND,[(sign*x,-.05,z),(sign*(x+.009),-.14,z),(sign*(x+.013),-.175,z-.003)],.0045,7)
        trousers(g,kind,side)
        boots(g,kind,side)
        g.joint='Hip'+side
        if kind in ('rescue','polar','diver','rider','signal'):
            g.joint='Knee'+side
            g.ellipsoid(SECOND,(0,-.08,.101),(.106,.129,.042))
            for k in range(3):
                z=.143-.003*abs(1-k)
                g.pipe(BAND if kind=='diver' else LINING,[(-.062,-.10+.033*k,z-.008),(0,-.10+.033*k,z),(.062,-.10+.033*k,z-.008)],.0045)
        if kind in ('polar','signal','pilot','rescue') and side=='L':
            g.joint='Hip'+side
            g.box(SECOND,(sign*.118,-.265,.034),(.111,.202,.167),.021)
            g.box(BAND if kind=='signal' else LINING,(sign*.169,-.21,.034),(.022,.044,.160),.008)
        g.joint='Body'


def trousers(g,kind,side):
    # Tailored leg blocks are split at the anatomical knee, with a cupped
    # overlap so high steps and crouches remain covered at joint extremes.
    sign=1 if side=='R' else -1
    if kind in ('polar','rescue','signal','pilot'):
        return
    skirt=kind in ('ronin','festival')
    narrow=kind in ('relay','diver','rider')
    thigh=.164 if skirt else (.136 if narrow else .143)
    knee=.139 if skirt else (.096 if narrow else .111)
    cuff=.078 if narrow or skirt else .101
    mat='pants'
    # One continuous trouser leg, in hip coordinates. Sample densely at the
    # knee so the same shader matrix as the existing uniform can bend it.
    top=[(-.506,knee*1.04,knee*1.12,.009),(-.365,thigh*.88,thigh*.89,.004),
         (-.225,thigh,thigh*.95,0),(-.068,thigh*.96,thigh,0),
         (.038,thigh*.93,thigh*.89,-.008),(.093,thigh*.79,thigh*.85,-.006)]
    if skirt:
        base=[(-.540,.079,.082,.004),(-.341,.082,.090,.005),(-.283,.119,.123,0),
              (-.231,.148,.141,-.007),(-.106,.146,.154,0),(-.010,knee,knee*1.065,.005)]
    else:
        base=[(-.541,cuff*.96,cuff*.99,.003),(-.519,cuff,cuff*1.04,.002),
              (-.407,cuff*.94,cuff*1.07,-.005),(-.292,knee*1.07,knee*1.22,-.006),
              (-.166,knee*1.11,knee*1.24,-.010),(-.048,knee*1.02,knee*1.13,.001),
              (-.006,knee*.99,knee*1.09,.003)]
    rows=np.array([(y-.562,w,d,z+.011) for y,w,d,z in base]+top)
    if kind=='frontier':
        # Tuck denim inside the tall moving boot shaft.
        rows[:,1:3] *= np.interp(rows[:,0],[-1.12,-.93,-.84],[.64,.69,1.])[:,None]
    def section(y):
        return (y,*[np.interp(y,rows[:,0],rows[:,i]) for i in (1,2,3)])
    ys=np.unique(np.r_[rows[:,0],np.linspace(-.68,-.43,14)])
    g.joint='Hip'+side
    g.rings(mat,[section(y) for y in ys],n=38,flutes=.005 if skirt else .0016)
    if skirt:
        g.joint='Knee'+side
        for j in range(3):
            wid=.081+j*.004
            y=-.52+j*.049
            g.rings(LINING,[(y,wid+.004,wid+.009,.003),(y+.021,wid+.005,wid+.008,.003)],n=28)
    if kind in ('relay','regent'):
        for joint,lo,hi,dy in [('Hip',-.551,.045,0),('Knee',-1.095,-.562,.562)]:
            g.joint=joint+side
            path=[]
            for y in np.linspace(lo,hi,24):
                _,wid,_,off=section(y)
                path.append((sign*(wid+.0011),y+dy,off-(.011 if dy else 0)))
            g.pipe(BAND,path,.0065,8)
    if kind in ('harbor','noir','regent'):
        for joint,path in [('Hip',[(.012,.010,.128),(.010,-.155,.144),(.005,-.325,.125),(0,-.472,.117)]),
                           ('Knee',[(0,-.018,.122),(.006,-.158,.130),(.005,-.323,.109),(.002,-.51,.109)])]:
            g.joint=joint+side
            g.pipe(mat,[(x*sign,y,z) for x,y,z in path],.0027,6)
    if kind in ('diver','relay'):
        g.joint='Hip'+side
        g.rings(SECOND,[(-.44,.117,.126,.008),(-.399,.121,.129,.008),(-.354,.125,.133,.007)],
                start=-.68 if sign>0 else pi-.68,end=.68 if sign>0 else pi+.68,n=12)


def boots(g,kind,side):
    if kind not in ('harbor','rescue','diver','rider','polar','regent','ronin','noir','frontier'):
        return
    g.joint='Ankle'+side
    sole=LINING if kind!='polar' else SECOND
    leather=SHELL if kind=='frontier' else LINING if kind in ('regent','ronin','diver','noir','harbor') else SECOND
    height={'regent':.18,'diver':.23,'rescue':.26,'rider':.165,'polar':.185,
            'ronin':.143,'noir':.095,'harbor':.074,'frontier':.198}[kind]
    last=[(-.09,.101,.198,.066),(-.065,.105,.199,.067),(-.047,.106,.193,.065),
          (-.026,.103,.184,.061),(.004,.096,.155,.037),(.041,.088,.132,.012),
          (.071,.085,.107,-.001),(height-.012,.088+height*.065,.105+height*.055,-.001),
          (height,.084+height*.065,.102+height*.05,-.001)]
    last.sort(key=lambda row:row[0])
    g.rings(sole,[(-.107,.094,.192,.068),(-.103,.104,.201,.069),(-.096,.107,.205,.069),
                  (-.079,.108,.204,.068),(-.071,.106,.202,.067)],n=44)
    g.rings(leather,last,n=44)
    if height>.12:
        g.rings(SECOND if kind in ('regent','ronin','diver') else LINING,
                [(height-.038,.089+height*.07,.107+height*.055,-.001),
                 (height-.031,.091+height*.07,.109+height*.055,-.001),
                 (height-.010,.091+height*.07,.108+height*.055,-.001)],n=36)
    def upper_y(x,z):
        ys,ws,ds,offset=np.asarray(last).T
        for y in np.linspace(-.04,height,180):
            w=np.interp(y,ys,ws);d=np.interp(y,ys,ds);centre=np.interp(y,ys,offset)
            if (abs(x/w)**2.15+abs((z-centre)/d)**2.17)>1:
                return y+.003
        return height+.004
    if kind=='frontier':
        for side_sign in (-1,1):
            path=[(side_sign*x,upper_y(x,z),z) for x,z in [(.073,.167),(.050,.176),(.029,.173),(0,.151)]]
            g.pipe(IVORY,path,.0027,6)
    elif kind in ('rider','regent','harbor','noir'):
        path=[(x,upper_y(x,.181-.28*abs(x)),.181-.28*abs(x)) for x in np.linspace(-.079,.079,15)]
        g.pipe(sole,path,.0032,7)
        for k in range(3):
            z=.104+.018*k
            g.pipe(sole,[(-.035,upper_y(-.035,z),z),(0,upper_y(0,z+.006),z+.006),
                         (.035,upper_y(.035,z+.012),z+.012)],.0032,7)
    else:
        for k in range(2):
            z=.119+.042*k
            g.pipe(LINING,[(x,upper_y(x,z),z) for x in np.linspace(-.066,.066,14)],.006,9)
        if kind in ('rescue','diver','polar'):
            g.box(METAL,((1 if side=='R' else -1)*.096,height*.6,-.010),(.012,.024,.043),.004)


def roundel(g,x,y,r,face=-1,mat=BAND):
    g.emblem([(x+r*cos(a),y+r*sin(a)) for a in np.linspace(0,tau,41)],face,mat,.006)


def breathing_tank(g,x,y,r,height,mat):
    g.g.rings(mat,[(y-height/2,.016,.016,0),(y-height/2+.024,r*.73,r*.73,0),
        (y-height/2+.057,r,r,0),(y+height/2-.052,r,r,0),
        (y+height/2-.019,r*.72,r*.72,0),(y+height/2,.030,.030,0)],n=32,centre=(x,-.266))
    for k in (-.22,.22):
        yy=y+height*k
        g.g.rings(LINING,[(yy-.013,r+.005,r+.005,0),(yy+.013,r+.005,r+.005,0)],n=28,centre=(x,-.266))
    g.g.box(METAL,(x,y+height/2+.010,-.265),(.057,.037,.055))


def detail(w):
    g=w.g
    k=w.style
    if k=='frontier':
        # Indigo shirt shows between two saddle-leather vest fronts.
        w.panel(SECOND,[(1.29,-.086,.086),(1.70,-.060,.060),(2.035,-.183,.183)],lift=.013)
        for side in (-1,1):
            def mirror(rows):
                return [(y,min(x*side,z*side),max(x*side,z*side)) for y,x,z in rows]
            w.panel(SHELL,mirror([(1.31,.077,.117),(1.36,.066,.235),(1.62,.057,.277),
                                 (1.76,.063,.264),(1.96,.171,.229),(2.018,.176,.207)]),lift=.030,edge=SHELL)
            w.stitch(IVORY,[(side*x,y) for x,y in [(.071,1.668),(.142,1.644),(.200,1.672),(.257,1.68)]],radius=.0034,lift=.042)
            w.pocket(side*.175,1.46,.095,.078,SHELL)
            w.stitch(BAND,[(side*.08,1.935),(side*.19,1.862),(side*.27,1.92)],-1,.005)
        for y in [1.46,1.55,1.65,1.75,1.84]: w.button(0,y,IVORY,.007)
        w.hem(1.305,.050,LINING)
        g.box(METAL,(0,1.336,.206),(.091,.051,.014),.009)
        g.box(SHELL,(0,1.336,.216),(.066,.028,.008),.006)
        w.collar(BAND,.014)
        w.panel(BAND,[(1.817,-.005,.006),(1.90,-.057,.061),(2.015,-.128,.119),(2.05,-.106,.109)],lift=.039)
    elif k=='harbor':
        w.lapels(SECOND,.105)
        # Sailor collar folds over the back yoke with three sewn stripes.
        w.panel(SECOND,[(1.72,-.20,.20),(1.75,-.233,.233),(1.98,-.243,.243),(2.034,-.15,.15)],-1,.018)
        for dx in (0,.017):
            w.emblem([(-.219+dx,1.952),(-.207+dx,1.755+dx),(.207-dx,1.755+dx),(.219-dx,1.952)],-1,SHELL,.004)
        for y in (1.40,1.55,1.70,1.84):
            for x in (-.092,.092):w.button(x,y)
        for x in (-.196,.196):w.pocket(x,1.30,.128,.102,SHELL)
        roundel(w,0,1.89,.032)
        w.emblem([(0,1.87),(0,1.775)],-1,BAND,.007)
        w.emblem([(-.065,1.836),(-.051,1.794),(0,1.775),(.051,1.794),(.065,1.836)],-1,BAND,.006)
    elif k=='relay':
        w.collar(SECOND,.041)
        for face in (1,-1):
            w.panel(SECOND,[(1.31,-.26,-.19),(1.53,-.20,-.10),(1.73,-.096,.013),(1.91,.08,.20),(2.02,.19,.245)],face,.016)
            w.panel(BAND,[(1.31,-.175,-.157),(1.54,-.083,-.059),(1.75,.037,.059),(1.94,.212,.229)],face,.018)
        # Back race number is embroidered as continuous satin strokes.
        w.emblem([(-.10,1.86),(-.137,1.84),(-.139,1.744),(-.119,1.722),(-.068,1.729),(-.056,1.84),(-.079,1.86),(-.10,1.86)],-1,LINING,.012)
        w.emblem([(-.027,1.86),(.062,1.86),(-.008,1.72)],-1,LINING,.012)
        w.hem(1.328,.035,SECOND)
        w.stitch(LINING,[(0,2.012),(0,1.35)],radius=.004)
    elif k=='rescue':
        w.collar(SECOND,.084)
        for y in (1.25,1.632):
            w.hem(y,.056,LINING)
            w.hem(y+.010,.036,BAND,.015)
            w.hem(y+.022,.010,IVORY,.018)
        for x in (-.165,.165):
            w.strap(x*.8,x,.044,LINING)
            w.pocket(x,1.325,.136,.141,SECOND)
        g.box(SECOND,(0,1.668,-.209),(.340,.49,.080),.02)
        for x in (-.077,.077):breathing_tank(w,x,1.677,.064,.46,BAND)
        g.pipe(LINING,[(-.075,1.932,-.264),(-.196,1.984,-.159),(-.235,1.993,-.006),(-.214,1.926,.146),(-.144,1.83,.202)],.016,12)
        w.stitch(LINING,[(0,1.29),(0,1.971)],radius=.015)
    elif k=='ronin':
        # Wrap collar travels past the solar plexus and disappears under the obi.
        w.panel(SECOND,[(1.26,-.222,-.154),(1.47,-.178,-.101),(1.65,-.089,-.011),(1.80,-.015,.067),(1.94,.070,.155),(2.051,.096,.181)],lift=.021,edge=BAND)
        w.panel(SECOND,[(1.67,-.061,-.034),(1.82,-.091,-.037),(1.94,-.156,-.077),(2.051,-.188,-.117)],lift=.017)
        w.hem(1.292,.099,SECOND)
        for y in (1.319,1.340,1.351):w.hem(y,.006,BAND,.019)
        g.pipe(BAND,[(.169,1.36,.165),(.210,1.338,.169),(.198,1.269,.173),(.233,1.21,.159),(.232,1.172,.161)],.009)
        for side in ('L','R'):w.tail(side,.268,.041)
        roundel(w,0,1.813,.110,-1,BAND)
        for j in range(3):
            w.emblem([(-.080+j*.036,1.793+j*.018),(-.024+j*.023,1.809+j*.027),(.064-j*.012,1.821+j*.032)],-1,IVORY,.005)
    elif k=='pilot':
        w.collar(SECOND,.049,.01)
        w.collar_points(SECOND)
        w.hem(1.277,.069,LINING)
        for y in (1.288,1.304,1.319):w.hem(y,.003,SECOND,.017)
        for x in (-.157,.157):w.pocket(x,1.38,.141,.126,SHELL)
        w.stitch(METAL,[(-.01,1.338),(-.01,1.99)],radius=.004)
        w.panel(SECOND,[(1.744,.074,.19),(1.790,.060,.207),(1.801,.077,.188)],lift=.017)
        for s in (-1,1):
            for j in range(3):
                w.emblem([(s*.049,1.773-j*.011),(s*.123,1.797-j*.016),(s*(.229-.019*j),1.853-j*.024)],-1,SECOND,.009)
        roundel(w,0,1.785,.041,-1,BAND)
        w.emblem([(-.02,1.765),(0,1.807),(.022,1.767)],-1,BAND,.006)
    elif k=='polar':
        # Each baffle is a sewn down chamber with its own rounded cross section.
        for y,h in [(1.243,.101),(1.35,.10),(1.459,.104),(1.568,.100),(1.68,.104),(1.795,.095),(1.90,.086)]:
            rows=[]
            for t,b in [(0,.012),(.16,.026),(.50,.032),(.83,.024),(1,.008)]:
                yy=y+t*h
                a=np.array(w.rows)
                ww,dd,zz=[np.interp(yy,a[:,0],a[:,i]) for i in (1,2,3)]
                rows.append((yy,ww+b,dd+b,zz))
            g.rings(SHELL,rows,n=44)
        # Folded, empty hood opens toward the neck rather than obscuring the head.
        g.rings(SECOND,[(1.825,.112,.062,0),(1.871,.190,.084,0),(1.96,.202,.091,0),(2.042,.185,.076,0),(2.052,.115,.047,0)],centre=(0,-.153))
        w.collar(SECOND,.050)
        w.stitch(BAND,[(0,1.25),(0,1.54),(.017,1.85),(.013,2.00)],radius=.011,lift=.046)
        for s in (-1,1):w.stitch(SECOND,[(s*.092,1.40),(s*.192,1.53)],radius=.009,lift=.042)
    elif k=='noir':
        w.lapels(SECOND,.129)
        for side in (-1,1):
            welt=[(side*.196,1.324),(side*.264,1.398)]
            w.stitch(LINING,welt,radius=.009,lift=.012)
            w.stitch(SHELL,[(x,y-.012) for x,y in welt],radius=.010,lift=.017)
        # A complete loose rear storm yoke and one asymmetric front gun flap.
        def cape(v,u):
            a=pi+u*pi
            y=1.785+.067*abs(cos(a)) + v*(.221-.044*abs(cos(a)))
            return (.345*cos(a),y,-.003+(.267-.052*v)*sin(a))
        g.grid(SHELL,cape,9,36)
        g.pipe(SECOND,[cape(0,u) for u in np.linspace(0,1,32)],.005)
        w.panel(SHELL,[(1.719,.058,.226),(1.756,.053,.274),(1.995,.083,.238),(2.02,.112,.195)],lift=.027,edge=SECOND)
        w.hem(1.412,.051,SECOND)
        g.box(METAL,(.034,1.439,.204),(.083,.052,.011),.004)
        for y in (1.548,1.70,1.847):
            for x in (-.090,.091):w.button(x,y,LINING,.012)
        for s in ('L','R'):w.tail(s,.483,.069)
    elif k=='diver':
        w.collar(BAND,.048,.016)
        for yy in (2.047,2.079,2.101):g.rings(METAL,[(yy,.158,.139,-.023),(yy+.007,.161,.143,-.023)],n=40)
        g.box(LINING,(0,1.66,-.175),(.236,.510,.104),.026)
        breathing_tank(w,0,1.683,.111,.552,BAND)
        for s in (-1,1):
            w.strap(s*.132,s*.162,.049,LINING)
            # Corrugated supply hose mounted to the regulator and collar.
            path=[(s*.040,1.98,-.266),(s*.138,2.024,-.19),(s*.202,2.03,-.055),(s*.201,1.982,.099),(s*.173,1.900,.173),(s*.115,1.82,.198)]
            g.pipe(SECOND,path,.018,14)
            for j in range(len(path)-1):
                a=np.array(path[j]);b=np.array(path[j+1])
                for f in (.20,.50,.80):
                    p=a*(1-f)+b*f;along=(b-a)/np.linalg.norm(b-a)*.0036
                    g.pipe(METAL,[p-along,p+along],.020,10)
        w.hem(1.344,.063,LINING)
        for x in (-.076,.076):g.ellipsoid(METAL,w.surface(x,1.809,1,.034),(.027,.027,.009))
    elif k=='rider':
        w.lapels(SECOND,.097)
        w.hem(1.299,.040,LINING)
        w.stitch(METAL,[(-.132,1.328),(-.068,1.55),(.028,1.72),(.131,1.931)],radius=.007,lift=.034)
        for s in (-1,1):
            w.stitch(METAL,[(s*.118,1.44),(s*.228,1.55)],radius=.006)
            for y,x in [(1.931,.140),(1.977,.191)]:w.button(s*x,y,METAL,.010)
        w.panel(SECOND,[(1.64,-.146,.146),(1.69,-.235,.235),(1.958,-.259,.259),(2.02,-.190,.190)],-1,.019,SECOND)
        # Lozenge stitching on the impact pad.
        for j in range(4):
            y=1.676+j*.066
            for x in (-.135,-.045,.045,.135):
                w.emblem([(x-.042,y+.029),(x,y+.058),(x+.042,y+.029),(x,y),(x-.042,y+.029)],-1,SHELL,.0032)
    elif k=='signal':
        w.collar(SECOND,.038)
        w.strap(-.182,.185,.082,BAND)
        w.strap(.183,-.178,.071,BAND,-1)
        w.panel(SECOND,[(1.35,.032,.184),(1.40,-.047,.274),(1.50,-.081,.258),(1.56,.031,.203)],lift=.032,edge=LINING)
        g.box(SECOND,(.098,1.573,-.219),(.318,.241,.092),.026)
        g.box(SHELL,(.095,1.606,-.273),(.324,.126,.023),.012)
        for x in (.007,.160):g.box(BAND,(x,1.545,-.285),(.031,.069,.015),.003)
        for yy in (1.73,1.78,1.83):
            w.emblem([(.039,yy),(-.027,yy+.020),(.092,yy+.049)],-1,IVORY,.006)
    elif k=='festival':
        for s in (-1,1):
            w.panel(IVORY,[(1.247,s*.025,s*.105),(1.54,s*.023,s*.106),
                          (1.79,s*.020,s*.105),(1.979,s*.080,s*.179),(2.043,s*.106,s*.185)],lift=.020,edge=SECOND)
        w.hem(1.299,.107,SECOND)
        w.hem(1.351,.010,BAND,.017)
        # A koi is appliquéd on the back: a curved, tapering body, a split tail,
        # dorsal fin, scalloped scales and a fine pair of barbels.
        w.panel(SECOND,[(1.588,-.126,-.108),(1.646,-.085,-.033),(1.731,-.094,.044),
                        (1.806,-.058,.090),(1.875,.014,.121),(1.922,.061,.116),(1.941,.083,.099)],-1,.024)
        w.panel(BAND,[(1.535,-.193,-.188),(1.565,-.185,-.122),(1.619,-.117,-.091),
                      (1.641,-.089,-.070)],-1,.029)
        w.panel(SECOND,[(1.58,-.192,-.18),(1.605,-.190,-.120),(1.636,-.124,-.082)],-1,.031)
        w.panel(BAND,[(1.721,-.123,-.074),(1.782,-.127,-.062),(1.821,-.136,-.047)],-1,.019)
        w.button(.084,1.897,IVORY,.009,-1)
        for j in range(4):
            x=-.044+j*.019; y=1.722+j*.033
            w.emblem([(x-.025,y+.017),(x+.003,y),(x+.032,y+.018)],-1,BAND,.003)
        w.emblem([(.116,1.913),(.148,1.927),(.150,1.951)],-1,BAND,.003)
    elif k=='regent':
        w.collar(SECOND,.048)
        w.strap(-.147,.142,.078,SECOND)
        w.strap(.147,-.142,.061,SECOND,-1)
        for y in (1.40,1.55,1.70,1.85):
            for x in (-.076,.076):w.button(x,y,METAL,.010)
        for j in range(3):
            points=[(.113,1.95-j*.020),(.169,1.86-j*.027),(.229,1.825-j*.025),(.268,1.88-j*.023),(.274,1.95)]
            w.emblem(points,1,BAND,.005)
        for y in (1.89,1.92):w.stitch(BAND,[(-.157,y),(-.105,y)],radius=.006,lift=.027)
        for s in ('L','R'):w.tail(s,.523,.059,True)
        w.hem(1.285,.047,SECOND)


def build_all(styles=()):
    OUT.mkdir(parents=True,exist_ok=True)
    if not styles:
        write_weave(OUT)
    catalog=(ROOT/'wardrobe_catalog.gd').read_text(encoding='utf8').split('const OUTFITS :=',1)[1]
    choices,_=json.JSONDecoder().raw_decode(catalog.lstrip())
    for choice in choices:
        key=choice['id']
        if key=='original' or (styles and key not in styles):
            continue
        shell,secondary,trim=(choice[slot].lstrip('#') for slot in ('primary','secondary','trim'))
        suit=Garment(key)
        detail(suit)
        fit_headwear(suit.g,key)
        for side in ('L','R'):
            suit.lengthwise(side)
        palette=[(SHELL,shell,.78,.0),(SECOND,secondary,.73,.015),(BAND,trim,.51,.13),
                 (LINING,'343637',.67,.02),(METAL,'CDBA8B' if key in ('regent','harbor','diver','pilot') else 'BDC8CF',.29,.71),
                 (IVORY,'F0E7CE',.82,.0)]
        base=shell if key in ('relay','festival','regent','diver') else secondary
        if key in ('relay','festival','regent','diver'):
            base=''.join(f'{round(int(base[i:i+2],16)*.87):02x}' for i in (0,2,4))
        palette.append(('pants',base,.65 if key in ('relay','diver','rider') else .85,0.))
        export(suit.g,OUT,key,palette,CUTS[key][-1])


if __name__=='__main__':
    build_all(sys.argv[1:])
