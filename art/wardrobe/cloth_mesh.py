from collections import defaultdict
from math import cos, sin, tau
import json
import struct

import numpy as np
from PIL import Image


# Meshes are authored in the character's bind coordinates (+Y up, +Z forward).
# Each glTF node is one moving joint. A garment with sixty sewn pieces still
# needs just one node per joint and one surface per material on that joint.
class Pattern:
    def __init__(self):
        self.parts = defaultdict(lambda: defaultdict(list))
        self.joint = 'Body'

    def put(self, mat, verts, tris, uv=None):
        v = np.asarray(verts, dtype=float)
        t = np.asarray(tris, dtype=np.int32)
        if len(t) == 0:
            return
        normals = np.zeros(v.shape)
        fn = np.cross(v[t[:, 1]]-v[t[:, 0]], v[t[:, 2]]-v[t[:, 0]])
        for i in range(3):
            np.add.at(normals, t[:, i], fn)
        normals /= np.maximum(np.linalg.norm(normals, axis=1)[:, None], 1e-12)
        if uv is None:
            uv = np.column_stack((v[:, 0] * 3 + v[:, 2], v[:, 1] * 3))
        self.parts[self.joint][mat].append((v, normals, np.asarray(uv), t))

    def grid(self, mat, fun, rows, cols, flip=False, tile=(1, 1)):
        vs, uv, ts = [], [], []
        for j in range(rows+1):
            for i in range(cols+1):
                v, u = j/rows, i/cols
                vs.append(fun(v, u))
                uv.append((u*tile[0], (1-v)*tile[1]))
                if i == cols or j == rows:
                    continue
                k = (cols+1)*j+i
                ts.extend([(k, k+cols+1, k+1), (k+1, k+cols+1, k+cols+2)])
        self.put(mat, vs, [t[::-1] for t in ts] if flip else ts, uv)

    def rings(self, mat, rows, start=0, end=tau, n=40, centre=(0, 0), flutes=.0, hem_drop=None):
        # Row order is bottom-to-top. Radius changes, shaped hems, and the
        # slight asymmetric fold keep a coat from reading as a cylinder.
        def point(v, u):
            f = v*(len(rows)-1)
            k = min(int(f), len(rows)-2)
            a = start+(end-start)*u
            y, w, d, z = np.array(rows[k])*(1-f+k) + np.array(rows[k+1])*(f-k)
            fold = flutes*(sin(7*a+y*5)+.55*sin(11*a-y*3)+.4*cos(5*a-y*2))
            cx, cz = cos(a), sin(a)
            x = np.sign(cx)*abs(cx)**.93*(w+fold)
            zz = np.sign(cz)*abs(cz)**.92*(d+fold*.7)
            if hem_drop:
                y += hem_drop(a)*(1-v)**4
            return (centre[0]+x, y, centre[1]+z+zz)
        self.grid(mat, point, len(rows)-1, n, tile=(5, 3))

    def ellipsoid(self, mat, centre, scale, n=22, m=12):
        x,y,z = centre
        a,b,c = scale
        def point(v,u):
            ang = np.pi*(v-.5)
            return (x+a*cos(ang)*cos(tau*u), y+b*sin(ang), z+c*cos(ang)*sin(tau*u))
        self.grid(mat, point, m, n)

    def pipe(self, mat, path, radius, n=9):
        points = np.array(path, dtype=float)
        if np.isscalar(radius):
            radius = [radius]*len(points)
        tangent = np.gradient(points, axis=0)
        tangent /= np.maximum(np.linalg.norm(tangent, axis=1)[:,None],1e-9)
        normal = np.eye(3)[np.argmin(abs(tangent[0]))]
        frames = []
        for p, d, r in zip(points, tangent, radius):
            normal = normal-d*np.dot(normal, d)
            normal /= max(np.linalg.norm(normal), 1e-9)
            frames.append((p, normal*r, np.cross(normal,d)*r))
        def point(v,u):
            p, x, z = frames[round(v*(len(frames)-1))]
            return p+x*cos(tau*u)+z*sin(tau*u)
        self.grid(mat,point,len(frames)-1,n)

    def box(self, mat, pos, size, bevel=.009):
        # Rounded edges built as three expanded rings. Used for clasps, pockets,
        # and cases. Soft garments are patterned independently from these.
        x,y,z=pos
        w,h,d=np.array(size)/2
        r=min(bevel,w*.6,h*.6,d*.6)
        rim=[(-w+r,-d),(w-r,-d),(w,-d+r),(w,d-r),(w-r,d),(-w+r,d),(-w,d-r),(-w,-d+r)]
        vs=[]
        for yy, factor in [(-h,.90),(-h+r,1),(h-r,1),(h,.90)]:
            vs.extend([(x+a*factor,y+yy,z+b*factor) for a,b in rim])
        ts=[]
        for j in range(3):
            for i in range(8):
                a=j*8+i;b=j*8+(i+1)%8
                ts.extend([(a,a+8,b),(b,a+8,b+8)])
        ts += [(0,i,i+1) for i in range(1,7)] + [(24,25+i,24+i) for i in range(1,7)]
        self.put(mat,vs,ts)


def write_weave(folder):
    y,x=np.mgrid[:128,:128]
    warp=np.sin(tau*x/4)
    weft=np.sin(tau*y/4)
    diagonal=((x//4+y//4)%2).astype(bool)
    fabric=np.where(diagonal,warp,weft)*.55+np.sin(tau*(x-y)/16)*.2
    value=np.clip(232+fabric*22,0,255).astype('uint8')
    Image.fromarray(np.repeat(value[:,:,None],3,axis=2)).save(folder/'loom.png')
    dx=(np.roll(fabric,-1,axis=1)-np.roll(fabric,1,axis=1))*.22
    dy=(np.roll(fabric,-1,axis=0)-np.roll(fabric,1,axis=0))*.22
    n=np.stack([-dx,dy,np.ones_like(dx)],axis=2)
    n/=np.linalg.norm(n,axis=2)[:,:,None]
    Image.fromarray(np.uint8((n*.5+.5)*255)).save(folder/'loom_normal.png')


def linear(rgb):
    return [((int(rgb[k:k+2],16)/255+.055)/1.055)**2.4
            if int(rgb[k:k+2],16)>10 else int(rgb[k:k+2],16)/(255*12.92) for k in (0,2,4)]


def export(pattern, folder, name, palette, shell_rough):
    file=folder/(name+'.glb')
    d={'asset':{'version':'2.0','generator':'Sewer Shift garment atelier'},
       'scene':0,'scenes':[{'nodes':[]}],'nodes':[],'meshes':[],'materials':[],
       'buffers':[],'bufferViews':[],'accessors':[],
       'images':[{'uri':'loom.png'},{'uri':'loom_normal.png'}],
       'textures':[{'source':0},{'source':1}]}
    materials={}
    for idx,(key,col,rough,metal) in enumerate(palette):
        materials[key]=idx
        pbr={'baseColorFactor':linear(col)+[1],'roughnessFactor':rough,'metallicFactor':metal}
        m={'name':key,'doubleSided':True,'pbrMetallicRoughness':pbr}
        if key=='shell': pbr['roughnessFactor']=shell_rough
        if key in ('shell','second','band','lining','ivory','pants'):
            pbr['baseColorTexture']={'index':0}
            m['normalTexture']={'index':1,'scale':.24 if key=='shell' and shell_rough<.55 else .44}
        d['materials'].append(m)
    binary=bytearray()
    def accessor(data,kind,component,type_name):
        while len(binary)%4:binary.append(0)
        arr=np.asarray(data,dtype=kind)
        raw=arr.tobytes()
        view=len(d['bufferViews'])
        d['bufferViews'].append({'buffer':0,'byteOffset':len(binary),'byteLength':len(raw)})
        binary.extend(raw)
        acc={'bufferView':view,'componentType':component,'count':len(arr),'type':type_name}
        if type_name=='VEC3':
            acc.update(min=arr.min(axis=0).tolist(),max=arr.max(axis=0).tolist())
        d['accessors'].append(acc)
        return len(d['accessors'])-1
    for joint, groups in pattern.parts.items():
        mesh={'name':joint,'primitives':[]}
        for key,pieces in groups.items():
            verts=[]; normals=[];uv=[];indices=[]; count=0
            for v,n,t,tri in pieces:
                verts.extend(v);normals.extend(n);uv.extend(t);indices.extend((tri+count).ravel());count+=len(v)
            attrs={'POSITION':accessor(verts,'<f4',5126,'VEC3'),
                   'NORMAL':accessor(normals,'<f4',5126,'VEC3'),
                   'TEXCOORD_0':accessor(uv,'<f4',5126,'VEC2')}
            inds=accessor(indices,'<u2' if count<65536 else '<u4',5123 if count<65536 else 5125,'SCALAR')
            mesh['primitives'].append({'attributes':attrs,'indices':inds,'material':materials[key]})
        d['scenes'][0]['nodes'].append(len(d['nodes']))
        d['nodes'].append({'name':joint,'mesh':len(d['meshes'])});d['meshes'].append(mesh)
    while len(binary)%4:binary.append(0)
    d['buffers']=[{'byteLength':len(binary)}]
    js=json.dumps(d,separators=(',',':')).encode()
    js+=b' '*((-len(js))%4)
    with file.open('wb') as f:
        f.write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(binary)))
        f.write(struct.pack('<I4s',len(js),b'JSON')+js)
        f.write(struct.pack('<I4s',len(binary),b'BIN\0')+binary)
