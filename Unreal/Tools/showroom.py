"""Optional Blender workfile for reviewing the exact FBX meshes used by UE."""
import bpy
import json, math
from pathlib import Path
from mathutils import Vector,Matrix

out=Path(__file__).absolute().parents[1]/'Bake'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
surfaces=json.loads((out/'kit.json').read_text())['surfaces']
for label,tint,rough,texture in [
    ('Yarn',[1]*3,.76,'Loom'),('Dermis',[1]*3,.54,'Pore'),('Rim',[.012,.015,.017],.24,''),
    ('Hair',[.008,.006,.005],.69,'Nap'),('Tips',[.021,.015,.012],.62,'Nap'),
    ('Iris',[1]*3,.215,'Iris'),('Portrait',[.92,.895,.88],.61,'Portrait'),('Ear',[1]*3,.56,'Ear')
]:
    surfaces[label]=dict(color=tint,rough=rough,tex=texture,metal=0,glow=0)
cache={}
def surface(name):
    if name in cache:return cache[name]
    desc=surfaces[name]
    m=bpy.data.materials.new('Shift / '+name);m.use_nodes=True
    tree=m.node_tree
    ln=tree.links.new
    def node(key,x,y):
        q=tree.nodes.new('ShaderNode'+key);q.location=(x,y);return q
    b=tree.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value=desc['rough']
    b.inputs['Metallic'].default_value=desc['metal']
    color=node('RGB',-980,220)
    color.outputs[0].default_value=(*desc['color'],1)
    base=color.outputs[0]
    if name in ['Yarn','Dermis']:
        v=node('VertexColor',-980,80)
        power=node('Gamma',-710,70)
        ln(v.outputs[0],power.inputs[0]);power.inputs[1].default_value=.72
        base=power.outputs[0]
    for channel,y in [('D',-150),('N',-520),('R',-880)]:
        key='Pore' if channel=='N' and name in ('Portrait','Ear') else desc['tex']
        path=out/(key+'_'+channel+'.png')
        if not path.is_file():continue
        tex=node('TexImage',-860,y)
        tex.image=bpy.data.images.load(str(path),check_existing=True)
        if channel=='D':
            mul=node('MixRGB',-414,180);mul.blend_type='MULTIPLY';mul.inputs[0].default_value=1.
            ln(base,mul.inputs[1]);ln(tex.outputs[0],mul.inputs[2]);base=mul.outputs[0]
        else:
            tex.image.colorspace_settings.name='Non-Color'
            if channel=='N':
                normal=node('NormalMap',-380,-415)
                ln(tex.outputs[0],normal.inputs['Color']);ln(normal.outputs[0],b.inputs['Normal'])
            else:ln(tex.outputs[0],b.inputs['Roughness'])
    ln(base,b.inputs['Base Color'])
    if desc['glow']:
        ln(base,b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=desc['glow']
    cache[name]=m;return m

def models(file):
    bpy.ops.import_scene.fbx(filepath=str(out/(file+'.fbx')),use_anim=False,ignore_leaf_bones=False,colors_type='LINEAR')
    group=list(bpy.context.selected_objects)
    for obj in group:
        if obj.type!='MESH':continue
        for slot in obj.material_slots:
            key=slot.material.name.split('.')[0].removeprefix('M_')
            slot.material=surface(key)
    return group
body=models('Keeper_original')
rig=next(o for o in body if o.type=='ARMATURE')
rig.show_in_front=False;rig.data.display_type='STICK'
for part in models('HeadFree'):
    part.location+=Vector((0,.022,2.094))
    mat=part.matrix_world.copy()
    mat.translation=part.location
    part.parent=rig;part.parent_type='BONE';part.parent_bone='Head'
    part.matrix_world=mat
for i,label in enumerate(['Rat','Retriever','Pigeon','Owl','Fox','Ram']+['Marshal %d'%(k+1) for k in range(7)]):
    c=bpy.data.collections.new('%02d   /   %s'%(i+1,label))
    scene.collection.children.link(c)
    origin=Vector(((i//2+1)*3.9*(-1 if i%2==0 else 1),.7,0)) if i<6 else Vector(((i-9)*3,5.7,0))
    if i<6:
        items=[('Creature'+str(i),(0,0,0))]
        if i in [2,3]:items += [('Wing%d%s'%(i,side),(s*.24,0,.78)) for s,side in [(-1,'L'),(1,'R')]]
        else:items += [('Paw%d%d'%(i,j),(s*.19,-.24 if j==0 else .36,.49)) for s in [-1,1] for j in range(2)]
    else:
        key='Captain'+str(i-6)
        items=[(key,(0,0,0)),(key+'Cape',(0,.03,1.43))]+[(key+side,(s*.31,0,1.34)) for s,side in [(-1,'L'),(1,'R')]]+[(key+'Boot',(s*.14,0,.88)) for s in [-1,1]]
    for name,local in items:
        for obj in models(name):
            for owner in list(obj.users_collection):owner.objects.unlink(obj)
            c.objects.link(obj);obj.location+=origin+Vector(local)
# Rest pose is perfectly straight for retargeting. Reproduce the lateral
# clearance used by the uniform viewer without baking it into the rest bones.
for s,side in [(-1,'L'),(1,'R')]:
    for name,spread,advance in [('Shoulder',.208,-.115),('ElbowFold',.104,.06),('Elbow',.009,.212),('Twist',.009,.212),('Wrist',.009,.212)]:
        bone=rig.pose.bones.get(name+side)
        if not bone:continue
        bpy.context.view_layer.update()
        pivot=bone.matrix.translation.copy()
        rest=rig.data.bones[bone.name].matrix_local.to_3x3().to_4x4()
        bone.matrix=Matrix.Translation(pivot)@Matrix.Rotation(-s*spread,4,'Y')@Matrix.Rotation(-advance,4,'X')@rest
bpy.context.view_layer.update()
scene.world=bpy.data.worlds.new('Overcast')
scene.world.color=(.28,.29,.31)
for pos,radius,watts,temp in [((-2,-2,3.6),2.8,240,(1,.83,.73)),((2,-1,2.2),2.4,95,(.70,.83,1)),((.8,1.6,3.7),1.6,250,(1,.90,.81))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    key=bpy.context.object
    key.data.shape='DISK';key.data.size=radius;key.data.energy=watts;key.data.color=temp
    key.rotation_euler=(Vector((0,0,1.58))-key.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(.9,-6.3,1.39))
cam=bpy.context.object;scene.camera=cam;cam.data.lens=58
cam.rotation_euler=(Vector((0,0,1.22))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.render.resolution_x=1100;scene.render.resolution_y=1540
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.overlay.show_overlays=False
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.shading.color_type='TEXTURE'
bpy.ops.object.select_all(action='DESELECT')
bpy.data.orphans_purge(do_recursive=True)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Showroom.blend'),compress=True)
