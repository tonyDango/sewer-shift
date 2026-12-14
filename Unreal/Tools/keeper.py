"""Rebind the 16 production GLBs and bake wardrobe AO to UE's vertex colour."""
from pathlib import Path
from mathutils import Matrix
import bpy,sys,json,math,numpy as np
ue=Path(__file__).absolute().parents[1]
root=ue.parent
out=ue/'Bake'
exec(compile((ue/'Tools/tailor.py').read_text('utf8'),'tailor.py','exec'))
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def export(name,objects):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:obj.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.export_scene.fbx(filepath=str(out/(name+'.fbx')),use_selection=True,object_types={'ARMATURE','MESH'},use_triangles=True,mesh_smooth_type='FACE',colors_type='LINEAR',axis_forward='-Y',axis_up='Z',bake_anim=False,add_leaf_bones=False,path_mode='STRIP')
def load(name):
    reset()
    bpy.ops.import_scene.gltf(filepath=str(root/'character'/(name+'.glb')),bone_heuristic='TEMPERANCE')
    return [o for o in bpy.data.objects if o.type=='MESH']
def bind(o,rig):
    o.parent=rig
    o.matrix_world=Matrix.Translation((0,.024,2.1245))@Matrix.Scale(.835,4)
    group=o.vertex_groups.new(name="Head")
    group.add(list(range(len(o.data.vertices))),1,'REPLACE')
    mod=o.modifiers.new('KeeperSkin','ARMATURE')
    mod.object=rig
    bpy.context.view_layer.update()
def remat(o,key):
    o.data.materials.clear()
    o.data.materials.append(bpy.data.materials.get('M_'+key) or bpy.data.materials.new('M_'+key))
exec(compile((ue/'Tools/portrait.py').read_text('utf8'),'portrait.py','exec'))
for covered in (False,True):
    parts=load('shift_portrait')
    images=bpy.data.images
    for image,name in [('atlas','Portrait'),('Image_2','Ear')]:
        if images.get(image):
            images[image].filepath_raw=str(out/(name+'_D.png'))
            images[image].file_format='PNG'
            images[image].save()
    for o in parts[:]:
        if o.name in ['OpticalLenses','LidRoll'] or (covered and o.name=='Crop'):
            parts.remove(o);continue
        if o.name=='KeeperPortrait' and covered:
            for v in o.data.vertices:
                t=max(0,min(1,(v.co.z-.226)/.135))
                v.co.x*=1-.09*t;v.co.y*=1-.09*t;v.co.z-=.021*t
        if o.name in ('Crop','BackLocks','Brows'):key='Hair'
        elif o.name=='Eyes':
            style_eyes(o);key='Iris'
        elif o.name=='KeeperPortrait':
            key='Portrait'
            for v in o.data.vertices:
                x,y,z=v.co
                weight=math.exp(-((z+.064)/.079)**2)
                v.co.x*=1.-.087*weight
                v.co.y*=1.-.041*weight
                # Tuck the nape under the ribbing; the source mesh ended in a
                # broad flat flap which emerged from the back in a nod.
                t=max(0,min(1,(-.022-z)/.085))
                q=max(0,min(1,(y-.025)/.122))
                v.co.y-=.078*t*t*(3-2*t)*q
                v.co.x*=1.-.163*t*q
        elif o.name=='Auricles':key='Ear'
        else:key='Rim'
        remat(o,key)
        o.scale=(.835,)*3
        if o.name=='Auricles':
            for p in o.data.polygons:p.use_smooth=True
    if not covered:parts.append(brush(next(o for o in parts if o.name=='KeeperPortrait')))
    export('HeadCap' if covered else 'HeadFree',parts)
if 'heads' in sys.argv:sys.exit(0)
wardrobe=[]
for f in sorted((root/'character/outfits').glob('*.glb')):
    if 'original' in sys.argv and f.stem!='original':continue
    parts=load('outfits/'+f.stem)
    rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
    rig.name='Keeper'
    cap=False
    for o in parts:
        if 'Headwear' in o.name:
            bind(o,rig)
            cap=f.stem!='bunny'
        remat(o,'Yarn')
        tailor(o,[0,1,2,3,10,11,12])
        m=o.data
        attr=m.color_attributes.active_color
        assert attr
        color=np.zeros((len(attr.data),4),'f')
        attr.data.foreach_get('color',color.ravel())
        ix=np.zeros(len(m.loops),'i')
        m.loops.foreach_get('vertex_index',ix)
        w=np.zeros((len(ix),2),'f')
        m.uv_layers[1].data.foreach_get('uv',w.ravel())
        cloth=np.ones((len(m.vertices),2),'f')
        if attr.domain=='POINT':cloth[ix]=w
        else:cloth=w
        color[:,:3]=np.clip(color[:,:3],0,1)**1.76*(.46+.54*np.clip(cloth[:,1:2],0,1))
        color[:,3]=np.select([np.isin(cloth[:,0].round(),[6]),np.isin(cloth[:,0].round(),[4,7,8,12])],[.26,.47],.76)
        attr.data.foreach_set('color',color.ravel())
    if f.stem=='original':parts.append(embroidery(next(o for o in parts if o.name=='Foundation'),rig))
    wardrobe.append([f.stem,cap])
    export('Keeper_'+f.stem,[rig]+parts)
if 'original' not in sys.argv:(out/'wardrobe.json').write_text(json.dumps(wardrobe))
print('Exported',wardrobe)
