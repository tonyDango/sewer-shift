"""Masked challengers. Separate arms, legs, mantle and gold-bound pulsing focus."""
# Vary cut, colour and equipment with the style of each champion.
def lathe(m,points,ribs=0,fold=.0,hem=.0):
    vs=[];fs=[];n=48
    for j,(z,r,d,y) in enumerate(points):
        for k in range(n):
            a=tau*k/n;w=1.+fold*cos(ribs*a+.23*j)
            vs.append((w*r*cos(a),y+w*d*sin(a),z+(hem*abs(sin(3*a)) if j==0 else 0)))
            if j:
                i=(j-1)*n+k;l=(j-1)*n+(k+1)%n
                fs.append((i,l,l+n,i+n))
    geom(vs,fs,m,True)
    geom(vs[:n]+vs[-n:],[tuple(reversed(range(n))),tuple(range(n,2*n))],m)

styles=[
    ('Plate','Sea','Ivory','Gilt'),('Ivory','Scarlet','Plate','Gilt'),
    ('Cobalt','Indigo','Gilt','Ivory'),('Ivory','Plum','Cobalt','Gilt'),
    ('Vermilion','Coal','Plate','Gilt'),('Plate','Russet','Gilt','Ivory'),
    ('Cobalt','Scarlet','Ivory','Gilt')]
for index,(plate,cape,accent,edge) in enumerate(styles):
    key='Captain'+str(index)
    # Tassets and belt over a tailored doublet.
    lathe(cape,[(.595,.334,.213,.021),(.787,.24,.163,.012),(.987,.188,.149,0),(1.048,.192,.146,0),(1.284,.274,.163,0),(1.398,.221,.142,0),(1.448,.126,.12,0)],14,.034,.056)
    for t in range(3):
        z=1.+.085*t
        lathe(plate,[(z-.043,.209+t*.019,.164,0),(z,.218+t*.022,.16,0),(z+.131,.19+t*.025,.16,0)])
        stripe(edge,0,0,z-.022,.219+t*.019,.009,.762-t*.052)
    lathe(plate,[(1.147,.206,.184,0),(1.223,.299,.189,-.009),(1.352,.326,.21,-.021),(1.435,.24,.167,.005),(1.472,.129,.143,.006)],8,.022)
    for k in (-1,1):
        for j in range(3):
            a=V((k*(.209-.038*j),-.19,1.417))
            b=V((k*.016,-.211,1.191+.03*j))
            leaf(accent,a,b,.032,.014,(1,0,0),(.02*k,-.037,.0))
        curve(edge,(0,-.219,1.226),(k*.251,-.126,1.403),(.023*k,-.046,.0),.014)
        for j in range(3):
            x=.217+j*.012;z=.916-j*.081
            leaf(plate,(k*(x-.057),0,z+.061),(k*(x+.031),-.014,z-.137),.185,.063,(0,1,0))
            curve(edge,(k*x,-.141,z-.068),(k*x,.149,z-.068),(.067*k,0,-.034),.011)
        for j in range(4):
            orb(edge,(k*(.123-j*.022),-.201,1.041+j*.062),(.012,)*3,12,7)
    medal(0,-.247,1.349,.074+index*.002)
    for i in range(3):
        stripe(cape,0,.014,1.446+i*.031,.239-.031*i,.049,.78)
    for z in [.912,.951]:stripe(edge,0,0,z,.214,.018,.789)
    medal(0,-.188,.936,.063)
    # Visor, enamel ridge, winged temples and interchangeable crest.
    lathe(plate,[(1.479,.045,.063,-.074),(1.524,.133,.143,-.028),(1.682,.163,.171,-.003),(1.777,.143,.165,-.004),(1.824,.103,.105,0),(1.858,.009,.011,0)],8,.023)
    leaf('Onyx',(-.147,-.104,1.665),(.147,-.104,1.665),.063,.035,(0,0,1),(0,-.066,-.017))
    curve(edge,(-.154,-.076,1.697),(.154,-.076,1.697),(0,-.124,.015),.012)
    leaf(accent,(0,-.198,1.636),(0,-.053,1.86),.024,.013,(1,0,0),(0,-.043,.005))
    for s in [-1,1]:
        curve('Tube' if index<4 else 'Sun',(s*.037,-.201,1.649),(s*.12,-.152,1.674),(0,-.005,0),.009,.003)
        orb(edge,(s*.155,0,1.656),(.028,.061,.064),20,12)
        leaf(accent,(s*.103,-.136,1.603),(s*.028,-.114,1.5),.045,.027,(1,0,0),(s*.027,-.033,0))
        for j in range(1+index%3):
            leaf(accent,(s*.146,.011,1.668),(s*(.214+.042*j),.169+j*.031,1.843-.058*j),.039,.014,(0,0,1),(.018*s,0,.013))
    if index in (1,3,5):
        lathe(cape,[(1.743,.242,.241,0),(1.782,.261,.24,0),(1.845,.166,.167,0),(1.934,.037,.061,.038)],10,.02)
        stripe(edge,0,0,1.771,.258,.012)
    if index in (2,4,6):
        stripe('Gilt',0,0,1.773,.167,.023)
        for i in range(9):
            a=i*tau/9
            leaf('Gilt',(.156*cos(a),.156*sin(a),1.749),(.203*cos(a),.203*sin(a),1.931+.044*sin(i*4)),.042,.018,(-sin(a),cos(a),0),taper=1.)
    for j in range(index%3+2):
        leaf(cape,(0,.021,1.813),(.062*j,.373+.052*j,1.915+.055*j),.065,.039,camber=(.015,.019,.14))
    finish(key,0)
    # Cloth mantles with individual scallops, woven pleats and edge binding.
    for border in [False,True]:
        vs=[];fs=[]
        for j in range(20):
            t=.968+j*.032/19 if border else j/19
            for k in range(41):
                u=k/20-1
                vs.append((u*(.266+.168*t),.088+.283*t+.056*cos(u*12)*(.23+t)+.099*(1-u*u),-t*(.86+.137*(index%3)+.128*cos(4*u))))
                if k and j:
                    b=j*41+k;fs.append((b-42,b-41,b,b-1))
        if border:vs=[(x,y+.006,z) for x,y,z in vs]
        geom(vs,fs+[f[::-1] for f in fs],edge if border else cape,True)
    finish(key+'Cape',0)
    for s,suffix in [(-1,'L'),(1,'R')]:
        orb(plate,(.045*s,0,.007),(.174,.188,.156))
        for i in range(3):
            z=.033-i*.072
            stripe(edge,0,0,z,.182-.013*i,.015)
        for j in range(2+index%3):
            leaf(accent,(s*.078,.014,.038-.046*j),(s*(.247+.035*j),.13,.198-j*.079),.064,.026,(0,1,0),(.016*s,0,.027),.71)
        curve(cape,(0,0,0),(.09*s,-.12,-.557),(.027*s,.056,0),.098,.063)
        for t in range(3):
            a=(s*.092,-.05-.031*t,-.26-.076*t)
            b=(s*.092,a[1]-.048,a[2]-.1)
            pipe(plate,a,b,.106-.011*t,20)
            stripe(edge,a[0],a[1],a[2],.104-.011*t,.012)
        orb(accent,(s*.089,-.149,-.559),(.081,.098,.11))
        for j in range(4):
            orb(plate,(s*.092,-.217,-.512-.031*j),(.071,.039,.022),14,9)
        # Ceremonial pump staff or compass shield.
        if s>0:
            pipe(plate,(s*.085,-.178,-.874),(s*.085,-.178,.241),.034,18)
            for k in [-.86,-.78,-.38,-.34,.18,.21]:stripe(edge,.085,-.178,k,.043,.011)
            if index%3==0:
                for k in range(2):tube(edge if k==0 else accent,[(.085+.165*cos(a),-.178+.165*sin(a),.29+.059*k) for a in np.linspace(0,tau,33)],.027,12)
                for k in range(5):
                    a=k*tau/5;pipe(plate,(.085,-.178,.21),(.085+.166*cos(a),-.178+.166*sin(a),.29),.02)
            elif index%3==1:
                for x,m,d in [(-.12,plate,.136),(.229,plate,.136),(-.146,edge,.142),(.261,edge,.142)]:
                    pipe(m,(x,-.177,.21),(x+.046,-.177,.21),d,8)
                pipe(accent,(-.09,-.177,.21),(.23,-.177,.21),.109,16)
            else:
                for k in range(3):leaf(edge,(.085,-.178,.109),(.085+(k-1)*.12,-.176,.498-.065*abs(k-1)),.041,.023)
            orb('Sun' if index>=4 else 'Tube',(.085,-.178,.305),(.069,)*3)
        else:
            for m,y,r in [(plate,-.225,.244),(edge,-.257,.228),(accent,-.273,.202),(plate,-.294,.15)]:
                pipe(m,(-.09,y,-.389),(-.09,y-.031,-.389),r,12 if index%2 else 32)
            medal(-.09,-.331,-.389,.089)
        finish(key+suffix,0)
    curve(cape,(0,0,0),(0,0,-.754),(0,-.046,0),.126,.085)
    orb(plate,(0,-.104,-.401),(.101,.091,.126))
    pipe(plate,(0,-.011,-.467),(0,.003,-.736),.094,20)
    for z in [-.49,-.682]:stripe(edge,0,0,z,.094,.014)
    orb(plate,(0,-.052,-.79),(.105,.174,.09))
    orb(accent,(0,-.139,-.79),(.101,.117,.072))
    finish(key+'Boot',0)
