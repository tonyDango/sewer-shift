from pathlib import Path
import sys,json,numpy as np
p=Path(sys.argv[1])
s=(p/'base.obj').read_text()
weights=json.loads((p/'default_weights.mhw').read_text())['weights']
v=np.array([[float(x) for x in i.split()[1:4]] for i in s.splitlines() if i.startswith('v ')])
for line in (p/'asian-male-young.target').read_text().splitlines():
 if not line or line.startswith('#'):continue
 i,x,y,z=line.split()
 v[int(i)]+=np.array([x,y,z],float)
joints={}
for part in s.split('\ng ')[1:]:
 name=part.splitlines()[0]
 if name=='body' or name.startswith('joint-'):
  data=[[int(j.split('/')[0])-1 for j in i.split()[1:]] for i in part.splitlines() if i.startswith('f ')]
  if name=='body':faces=np.array(data)
  elif data:joints[name[6:]]=v[np.unique(data)].mean(0)
# Make a single continuous technical fit cage with a level wrist and parallel feet.
v=v[:13380];n=len(v)
a=np.abs(v[:,0]);s=np.sign(v[:,0]);z=v[:,1];d=v[:,2]
def smooth(x):
 x=np.clip(x,0,1);return x*x*(3-2*x)
def unit(x):return x/np.linalg.norm(x)
x=a*(.143-.008*smooth((z-1)/3))
y=-d*.135+.008
h=np.interp(z,[-8.2,-7.52,-3.615,.381,2.3,4.664,5.666,8.1],[.034,.111,.682,1.244,1.531,1.971,2.095,2.45])
x-=np.clip(a/1.,0,1)*.104*smooth((1.-z)/8.)
body=np.stack([x,y,h],1)
def bone(names):
 out=np.zeros(n)
 for name in weights:
  if name.startswith(names):
   data=np.array(weights[name]);idx=data[:,0].astype(int);use=idx<n
   out[idx[use]]+=data[use,1]
 return out.clip(0,1)
arm=bone(('upperarm','lowerarm','finger','metacarpal','wrist'))
fore=bone(('lowerarm','finger','metacarpal','wrist'))
hand=bone(('finger','metacarpal','wrist'))
left=np.stack([a,z,d],1)
S,E,W=[joints['l-'+k] for k in ('shoulder','elbow','hand')]
def place(origin,axis,width,up,down,depth):
 Z=unit(-axis)
 X=unit(np.cross(width,Z));Y=unit(np.cross(Z,X))
 offset=left-origin
 return np.stack([.269+(offset@X)*depth,.002+(offset@Y)*depth,up+(offset@Z)*down/np.linalg.norm(axis)],1)
upper=place(S,E-S,[0,0,-1],1.971,.39,.134)
lower=place(E,W-E,[0,0,-1],1.581,.34,.136)
H=joints['l-finger-3-4']
digit=place(W,H-W,joints['l-finger-5-1']-joints['l-finger-2-1'],1.241,.237,.115)
def lerp(p,q,w):return p+(q-p)*w[:,None]
body=lerp(body,upper,arm)
body=lerp(body,lower,fore)
body=lerp(body,digit,hand)
body[:,0]*=s
skin=arm>.94
ids=np.zeros((n,5),dtype=np.uint8)
for i in range(5):
 for j in range(3):ids[:,i]+=np.rint((j+1)*bone('finger%d-%d'%(i+1,j+1))*70).astype('uint8')
keep=faces[np.max(body[faces,2],axis=1)<2.134]
idx,face=np.unique(keep,return_inverse=True)
out=Path(__file__).with_name('Form.npz')
np.savez_compressed(out,p=body[idx].astype('f'),faces=face.reshape(-1,4).astype('i'),arm=arm[idx].astype('f'),joint=ids[idx])
