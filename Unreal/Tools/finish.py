"""Bake non-colour texture channels and print the shift's enamel signage."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import cv2, json, random
ue=Path(__file__).resolve().parents[1]
out=ue/'Bake'
out.mkdir(exist_ok=True)
root=ue.parent
rng=np.random.default_rng(107)
N=2048

def wash(n):
    a=rng.standard_normal((n,n)).astype(np.float32)
    # Periodic bicubic interpolation.
    f=np.arange(N,dtype=np.float32)*n/N
    return cv2.remap(a,*np.meshgrid(f,f),cv2.INTER_CUBIC,borderMode=cv2.BORDER_WRAP)

def save(name,a):
    Image.fromarray(np.clip(a*255,0,255).astype('uint8')).save(out/(name+'.png'),compress_level=3)

def read(name,typ):
    return np.asarray(Image.open(root/'station'/(name+'_'+typ+'.jpg')).convert('RGB').resize((N,N)),np.float32)/255

def relief(name,h):
    dx,dy=[np.roll(h,1,i)-np.roll(h,-1,i) for i in (1,0)]
    norm=np.stack([dx,-dy,np.ones_like(dx)],-1)
    save(name+'_N',.5+.5*norm/np.linalg.norm(norm,axis=2,keepdims=True))

stone=wash(9)*.22+wash(33)*.12+wash(124)*.07+wash(496)*.05
grain=wash(1024)
grime=wash(64)*.17+wash(234)*.13+grain*.085
wet=np.clip((stone+.06)*13,0,1)
for key,name in [('Deck','concrete_floor_damaged_01'),('Brick','factory_brick'),('Gunmetal','rusty_metal_05'),('Stone','concrete_floor_worn_001')]:
    a=read(name,'albedo')
    if key=='Deck': a*=1-.20*wet[:,:,None]
    if key=='Gunmetal': a=np.clip(.25+a*.85,0,1)
    save(key+'_D',a)
    n=read(name,'normal')
    if key=='Deck': n[:,:,:2]=.5+(n[:,:,:2]-.5)*(1-.90*wet[:,:,None])
    save(key+'_N',n)
    rough={'Deck':.53-.42*wet,'Brick':.67,'Gunmetal':.36,'Stone':.56}[key]
    save(key+'_R',rough+grime*.18+stone*.10)

y,x=np.mgrid[:N,:N].astype(np.float32)
dx=np.abs((x+64*(y//128%2))%256-128)
dy=np.abs(y%128-64)
edge=np.minimum(127-dx,63-dy)
mortar=np.clip((edge+grain*.62-1.4)*.49,0,1)
tints=rng.uniform(.76,1.06,(16,8)).astype(np.float32)[(y//128).astype(int),((x+64*(y//128%2))//256).astype(int)%8]
save('Ceramic_D',(.18*(1-mortar)+mortar*tints+grime*.04+stone*.09)[:,:,None]*np.array([.57,.79,.745]))
save('Ceramic_R',.63-.43*mortar+stone*.15+grain*.015)
relief('Ceramic',cv2.GaussianBlur(mortar,(7,7),1.3)*1.4+grime*.026+wash(40)*.085)
relief('River',wash(10)*2.4+wash(27)*2+wash(64)*.43+wash(150)*.06)
relief('Glass',wash(78)*.05+wash(230)*.01)
for label,text,sub,mark,bg in [
    ('Sign','七 号 泵 站','NO.07   /   DRAINAGE WORKS','07','#083338'),
    ('Way','回 水 闸   →','FLOOD CONTROL    /   EAST','E3','#154158'),
    ('Alert','当 心 触 电','DANGER   /   HIGH VOLTAGE','⚠','#812410'),
    ('Castle','大 便 古 堡','THE VESPER KEEP','II','#442140'),
    ('Hell','狗 屎 地 狱','THE FURNACE','III','#381312')]:
    im=Image.new('RGB',(2048,512),bg)
    d=ImageDraw.Draw(im)
    def font(sz):return ImageFont.truetype(str(root/'ui/type/ShiftSansSC.ttf'),sz)
    paper='#ffeece'
    d.rounded_rectangle((19,19,2028,492),36,outline=paper,width=10)
    d.rounded_rectangle((51,49,480,462),28,fill='#efb241')
    d.text((265,235),mark if label!='Alert' else '!',fill='#0c2324',font=font(270 if len(mark)==2 else 225),anchor='mm')
    d.text((1240,178),text,fill=paper,font=font(206),anchor='mm')
    d.text((1240,386),sub,fill=paper,font=font(72),anchor='mm')
    a=np.asarray(im).astype(np.float32)/255
    chip=(grain[:512]+grime[:512]*2)>1.96
    a[chip]=(.18,.13,.078)
    save(label+'_D',a*(1+grime[:512,:,None]*.12))
print('Baked surface channels and enamel typography',out)

from math import tau
# Fine geometric relief in tangent space. All colour maps are authored in sRGB.
# The scale is fixed in metres by the mesh UV projection in keeper.py / foundry.py.
fibres=(np.cos(tau*x/10)+np.cos(tau*y/9))*.17
over=np.sin(tau*x/16+np.sin(tau*y/8)*.46)*np.sin(tau*y/16)
twill=np.cos(tau*(x+y)/32+over*.27)
weave=fibres*.3+twill*.48+over*.11+grain*.12
save('Loom_D',np.repeat((.924+.042*weave+.03*stone+.019*grain)[:,:,None],3,axis=2))
relief('Loom',weave*.48)
pores=wash(583)*.17+grain*.25
relief('Pore',pores*.055+wash(79)*.02)
relief('Nap',np.sin(tau*(x+.38*wash(67))/7)*.076+grain*.03)
# Blistered chitin, mineral scales and capillaries.
for kind,c0,c1 in [('Carapace',[.09,.055,.042],[.74,.45,.188]),('Marrow',[.12,.046,.036],[.66,.33,.22]),('Char',[.06,.064,.08],[.425,.35,.284])]:
    field=wash(8)*.52+wash(33)*.24+wash(88)*.105+wash(249)*.069+grain*.013
    veins=np.exp(-np.abs(field)*46)
    pits=np.clip(wash(178)-1.24,0,1)
    pigment=np.clip(.38+.37*field+.145*grime+.12*pits-.19*veins,0,1)
    base=np.array(c0)+(np.array(c1)-np.array(c0))*pigment[:,:,None]
    save(kind+'_D',base*(1+grain*.029)[:,:,None])
    save(kind+'_R',np.clip(.274+field*.11+grime*.16+veins*.19,.15,.72))
    relief(kind,cv2.GaussianBlur(field*4+veins*.46+pits*.87,(5,5),1.24)+grain*.033)


# Linear iris UV frame is centred on each eye. The upper eyelid occludes the top quarter.
ix=(x[:512,:512]-256)/88;iy=(y[:512,:512]-256)/88
radius=np.hypot(ix,iy)
angle=np.arctan2(iy,ix)
filaments=np.cos(angle*123+np.sin(angle*18+radius*6))*np.sin(angle*51)
iris=np.array([.258,.166,.11])*(1+.16*filaments+.086*grain[:512,:512]+.31*iy)[:,:,None]
iris[radius>.85]*=.55
iris[radius<.49]=[.046,.035,.032]
sclera=np.array([.694,.603,.525])*(1-.17*np.clip(abs(ix)-1,0,1))[:,:,None]
iris=np.where((radius<=1)[:,:,None],iris,sclera)
iris*=(.87+.13*np.clip(iy*2,-1,1))[:,:,None]
iris+=.68*np.exp(-((ix+.31)**2+(iy+.18)**2)/.008)[:,:,None]
save('Iris_D',iris)
