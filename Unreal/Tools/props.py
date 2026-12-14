"""Service fittings and hand props, modelled in metres."""
for y,t,r,m in [(.24,-.33,.064,'Teal'),(.188,.23,.077,'Paint'),(.09,.12,.074,'Brass'),(-.206,-.236,.073,'Paint'),(-.246,-.285,.072,'Steel'),(-.316,-.356,.048,'Iron'),(-.356,-.4,.03,'Brass'),(-.395,-.405,.021,'Tube')]:
    pipe(m,(0,y,.117),(0,t,.117),r,32)
for k in range(12):
    a=tau*k/12
    x,z=.065*cos(a),.117+.065*sin(a)
    pipe('Steel',(x,.17,z),(x,-.207,z),.005,8)
for y in [.13,-.18]:
    box('Iron',(0,y,.187),(.066,.046,.042))
    for x in [-.039,.039]:
        pipe('Brass',(x,y,.187),(x*1.12,y,.187),.012,12)
pipe('Cable',(0,0,.084),(0,.031,-.066),.035,20)
# Child-sized pressurised sprayer: swept carry rail, thumb key and detachable canister.
tube('Teal',[(0,-.104,.099),(.079,-.14,.051),(.142,-.153,.033),(.142,-.166,-.034),(.02,-.248,.089)],.018)
pipe('Cable',(.142,-.173,.039),(.142,-.173,-.039),.026,32)
for j in range(9):
    z=.032-j*.008
    pipe('Iron',(.142,-.173,z),(.142,-.173,z-.004),.027,32)
for s in [-1,1]:
    tube('Teal',[(.05*s,.173,.088),(.096*s,.18,.047),(.107*s,.032,.017),(.107*s,-.16,.014),(.072*s,-.24,.091)],.013)
    box('Paint',(s*.069,-.079,.12),(.012,.162,.052))
    for j in range(8):
        y=-.015-.017*j
        box('Iron',(s*.076,y,.118),(.006,.008,.039))
    for j in range(4):
        y=.057+j*.025
        pipe('Brass',(s*.059,y,.142),(s*.072,y,.142),.007,8)
for y0,y1,r,m in [(.219,.256,.061,'Cable'),(.246,.262,.050,'Paint'),(.262,.266,.043,'Iron'),(.266,.268,.037,'Brass'),(.268,.269,.034,'Blue')]:
    pipe(m,(0,y0,.117),(0,y1,.117),r,48)
for i in range(19):
    a=-.86*pi+i*1.72*pi/18
    pipe('Tube' if i%3==0 else 'Paint',(.032*sin(a),.27,.117+.032*cos(a)),(.026*sin(a),.27,.117+.026*cos(a)),.0016,8)
pipe('Signal',(0,.273,.117),(.018,.273,.13),.002,8)
pipe('Cable',(0,.269,.117),(0,.276,.117),.005,16)
finish('Hydrant',.0016)
pipe('Blue',(0,.126,.234),(0,-.125,.234),.048,48)
for y in [.125,.092,-.104,-.132]:
    pipe('Iron',(0,y,.234),(0,y+.011,.234),.052,48)
    pipe('Brass',(0,y+.003,.234),(0,y+.007,.234),.053,48)
for i in range(9):
    box('Tube',(.047,.066-.016*i,.234),(.003,.004,.013 if i%3 else .022))
for y,r,m in [(.136,.046,'Teal'),(.147,.042,'Cable'),(.158,.037,'Paint'),(.169,.026,'Brass'),(.177,.02,'Blue')]:
    pipe(m,(0,y,.234),(0,y+.011,.234),r,48)
for j in range(16):
    a=tau*j/16
    x,z=.042*cos(a),.234+.042*sin(a)
    pipe('Iron',(x,.135,z),(x,.158,z),.003,10)
for j in range(5):
    box('Cable',(0,.052-.022*j,.281),(.023,.006,.006))
finish('WaterTank',.001)
pipe('Paint',(0,0,-.21),(0,0,.62),.019,24)
pipe('Iron',(0,0,-.23),(0,0,-.16),.023,24)
for r,z in [(.021,.445),(.022,.48),(.032,.61)]:
    pipe('Brass',(0,0,z),(0,0,z+.02),r)
tube('Signal',[(0,0,z) for z in [.55,.6,.61,.635,.682,.72,.725,.73,.747]],[.044,.047,.08,.11,.126,.138,.154,.154,.149],48,False)
pipe('Cable',(0,0,.734),(0,0,.742),.145,40)
finish('Plunger',.003)
for s in [-1,1]:
    for j in range(8):
        x=(j-3.5)*.96
        box('Iron',(x,0,3.18),(.97,.17,1.55))
        box('Moon' if j%3 else 'Sun',(x,.092*s,3.18),(.84,.038,1.41))
        for z in [.005,.41,-.39]:
            box('Steel',(x,.125*s,3.18+z),(.91,.047,.042))
        box('Iron',(x,.127*s,3.18),(.048,.051,1.45))
    for z in [2.41,3.97]:box('Stone',(0,0,z),(7.96,.45,.104))
for z in [4.31,4.6,4.82]:
    pipe('Teal',(-4,0,z),(4,0,z),.083)
    for x in [-3.7,-.16,.16,3.7]:pipe('Steel',(x,0,z),(x+.06,0,z),.102)
finish('Windows',.006)
for j in range(7):
    y=.17*j
    box('Iron',(0,y,.9),(.044,.044,1.8))
    for z in [.24,.49,.74,.99,1.24,1.49]:box('Paint',(0,y,z),(.054,.057,.065))
for z in [1.8,.01]:
    box('Iron',(0,.51,z),(.095,1.16,.083))
finish('Fence',.004)


# Scale cues for the wet walkways. Laid along the verge, outside the shoulders of the aisle.
for j in range(8):
    start=V((-.65+j*.048,-3.97,.038))
    path=[start+V((.082*sin(2.61*t+j*.17)+.42*sin(t*.92+.42)+.23*sin(t*2),t,.012*sin(t*1.53+j*.6))) for t in [i*.125 for i in range(65)]]
    tube('Teal' if j==6 else 'Cable',path,.026 if j<2 else .018,10)
    for k in [12,32,49,55]:
        pipe('Iron',path[k],path[k].lerp(path[k+1],.19),.03,10)
for k in range(4):
    tube('Cable',[(.33+.011*i+(.38+.04*k)*cos(i*.17),.26+.54*sin(i*.17),.034+.037*k+.004*sin(i*.17)) for i in range(39)],.017,10)
finish('Hoses',0)
# Access cover with recessed rim, offset fasteners and cast iron chevrons
for r,h,m in [(.47,.01,'Iron'),(.449,.014,'Steel'),(.428,.018,'Blank'),(.412,.022,'Iron')]:
    pipe(m,(0,0,0),(0,0,h),r,72)
for k in range(14):
    a=tau*k/14
    pipe('Steel',(.441*cos(a),.441*sin(a),.014),(.441*cos(a),.441*sin(a),.021),.011,6)
for i in range(-4,5):
    for j in range(-4,5):
        if i*i+j*j<20:box('Iron',(i*.082,j*.082,.025),(.072,.018,.009),.79*((i+j)%2*2-1))
finish('Cover',.002)
# Chips of spalled linings mingle with curled leaves and damp silt.
for j in range(155):
    x=random.gauss(0,.47);y=random.uniform(-3.8,3.8)
    r=.011+.105*random.random()**3
    if j%3:
        v=[];f=[]
        a=random.uniform(0,tau)
        for k in range(7):
            t=k/6
            for d in [-1,0,1]:
                u=(t-.5)*r;w=d*r*sin(pi*t+.02)*.27
                v.append((x+cos(a)*u+sin(a)*w,y+sin(a)*u-cos(a)*w,.007+.12*r*(abs(d)+sin(9*t))))
            if k:
                for h in range(k*3,k*3+2):f.append((h-3,h-2,h+1,h))
        geom(v,f,['Brass','Ash','Shadow','Signal','Stone'][j%5])
    else:
        box('Stone' if j%2 else 'Brick',(x,y,.009),(r,r*.64,r*.33),random.uniform(-3,3))
finish('Washup',0)
# Suspended lightning conduit, with caged work light, chain links and braided leads.
for z in [4.14,4.31]:
    pipe('Iron',(-.63,0,z),(.63,0,z),.036)
for s in [-1,1]:
    for j in range(16):
        cx=s*.49
        tube('Iron',[(cx+.031*cos(t)*int(j%2),.031*cos(t)*int((j+1)%2),4.36+j*.102+.071*sin(t)) for t in [tau*i/14 for i in range(15)]],.007,6)
    box('Teal',(s*.55,0,4.222),(.12,.19,.27))
for y in [-.045,.045]:pipe('Tube',(-.51,y,4.22),(.51,y,4.22),.028,18)
for i in range(11):
    tube('Steel',[(i*.09-.45,.104*cos(t),4.22+.109*sin(t)) for t in [tau*j/14 for j in range(15)]],.006,6)
tube('Cable',[(.53,0,4.31),(.62,.02,4.58),(.85,.04,5.21),(1.32,0,5.64),(2.12,0,5.91),(3.68,0,6.22)],.019)
finish('Basket',.004)
# Carved crossing shrine. Octagonal tracery, staggered candles and dripping wax.
for r,z,h,m in [(.69,0,.2,'Shadow'),(.62,.2,.11,'Stone'),(.46,.31,.7,'Shadow'),(.57,1.01,.09,'Stone'),(.61,1.10,.06,'Stone')]:
    pipe(m,(0,0,z),(0,0,z+h),r,8)
for j in range(8):
    a=tau*j/8
    x=.39*cos(a);y=.39*sin(a)
    pipe('Stone',(x,y,.29),(x,y,1.02),.092,12)
for j in range(21):
    a=j*2.4;r=.117*math.sqrt(j)
    x=r*cos(a);y=r*sin(a);h=1.27+.4*random.random()-.08*r
    pipe('Bone',(x,y,1.16),(x,y,h),.035,12)
    pipe('Cable',(x,y,h),(x,y,h+.02),.004,6)
    tube('Sun',[(x,y,h+.015),(x,y,h+.044),(x+.024,y,h+.119)],[.005,.018,.001],8)
    for t in [a,a+1.2]:
        pipe('Bone',(x+.033*cos(t),y+.033*sin(t),h),(x+.033*cos(t),y+.033*sin(t),h-.075),.006,6)
finish('Vigil',.004)
# Veins of hot clinker at the base of the basalt ridges.
for j in range(17):
    t0=random.uniform(-3,3)
    path=[V((.21*sin(k*.88+j)+random.random()*.092+t0,.16*k-1.6,.027)) for k in range(21)]
    tube('Lava',path,[.004+.043*sin(k*pi/20)**2 for k in range(21)],6)
    for p in path[1::2]:
        r=random.uniform(.04,.22)
        box('Ash',p+V((r*.62,0,0)),(r,r*1.4,r*.95),random.uniform(-2,2))
finish('Fumarole',.013)
