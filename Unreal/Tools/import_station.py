"""Unreal Editor Python commandlet. Imports assets once and builds material graphs."""
import unreal as u
from pathlib import Path
import json,traceback,os
ue=Path(u.Paths.convert_relative_path_to_full(u.Paths.project_dir()))
out=ue/'Bake'
dst='/Game/Generated'
assets=u.AssetToolsHelpers.get_asset_tools()
lib=u.EditorAssetLibrary
mel=u.MaterialEditingLibrary
kit=json.loads((out/'kit.json').read_text())
skins=json.loads((out/'wardrobe.json').read_text())
def log(text):
    u.log("SHIFT "+str(text))
    with (out/'report.txt').open('a') as f:f.write(str(text)+'\n')
def task(path,sk=False):
    t=u.AssetImportTask()
    t.filename=str(path)
    t.destination_name=path.stem
    t.destination_path=dst
    t.automated=True
    t.replace_existing=True
    t.save=True
    if path.suffix=='.fbx':
        opt=u.FbxImportUI()
        opt.automated_import_should_detect_type=False
        opt.import_as_skeletal=sk
        opt.mesh_type_to_import=u.FBXImportType.FBXIT_SKELETAL_MESH if sk else u.FBXImportType.FBXIT_STATIC_MESH
        opt.import_mesh=True
        opt.import_materials=False
        opt.import_textures=False
        opt.import_animations=False
        opt.create_physics_asset=False
        data=opt.skeletal_mesh_import_data if sk else opt.static_mesh_import_data
        data.vertex_color_import_option=u.VertexColorImportOption.REPLACE
        data.normal_import_method=u.FBXNormalImportMethod.FBXNIM_IMPORT_NORMALS
        data.convert_scene=True
        data.convert_scene_unit=True
        data.force_front_x_axis=False
        if not sk:
            data.combine_meshes=True
            data.auto_generate_collision=True
            data.generate_lightmap_u_vs=False
            data.build_nanite=path.stem in ['Creature0','Creature1','Creature2','Creature3','Creature4','Creature5','Vault','Arch','Motor','Cabinet','Pier','Gallery','Basalt','Lancet']
        t.options=opt
        t.factory=u.FbxFactory()
    return t
def load(name):
    if not lib.does_asset_exist(dst+'/'+name):return None
    return lib.load_asset(dst+'/'+name)
def import_set(paths):
    for path in paths:
        if load(path.stem):continue
        log('Import '+path.stem)
        t=task(path,path.stem.startswith('Keeper_'))
        assets.import_asset_tasks([t])
        if not load(path.stem):
            raise ValueError('Unexpected asset name '+path.stem+str(t.imported_object_paths))
def paint(name,d):
    key='M_'+name
    m=load(key)
    if m and not os.getenv("REPAINT") and name not in ('Yarn','Dermis','Hair','Portrait','Ear','Iris','Tips'):return m
    if m:mel.delete_all_material_expressions(m)
    else:m=assets.create_asset(key,dst,u.Material,u.MaterialFactoryNew())
    m.set_editor_property('two_sided',name in ('Hair','Tips','Iris','Rim','Moon','Sun','Yarn','Portrait','Ear','Dermis','Flesh'))
    def node(typ,x,y,**kw):
        o=mel.create_material_expression(m,getattr(u,'MaterialExpression'+typ),x,y)
        for k,v in kw.items():o.set_editor_property(k,v)
        return o
    def single(f,y):return node('Constant',-390,y,r=float(f))
    def plug(o,key,pin=''):
        if not mel.connect_material_property(o,pin,getattr(u.MaterialProperty,'MP_'+key)):raise ValueError(name+' '+key)
    def link(x,y,name,pin=''):
        if not mel.connect_material_expressions(x,pin,y,name):raise ValueError('Link '+name)
    def multiply(a,b,y):
        o=node('Multiply',-240,y)
        link(a,o,'A');link(b,o,'B')
        return o
    rgb=d['color']
    tint=node('Constant3Vector',-699,-601,constant=u.LinearColor(*rgb,1.))
    tex=d['tex']
    def sample(suffix,y):
        t=load(tex+'_'+suffix)
        if not t:return None
        kind='COLOR'
        if suffix=='R':
            t.set_editor_property('srgb',False)
            t.set_editor_property('compression_settings',u.TextureCompressionSettings.TC_MASKS)
            kind='MASKS'
        if suffix=='N':
            t.set_editor_property('srgb',False)
            t.set_editor_property('compression_settings',u.TextureCompressionSettings.TC_NORMALMAP)
            t.set_editor_property('flip_green_channel',True)
            kind='NORMAL'
        lib.save_loaded_asset(t)
        q=node('TextureSample',-832,y,texture=t,sampler_type=getattr(u.MaterialSamplerType,'SAMPLERTYPE_'+kind))
        if tex=='Pore' and name in ('Portrait','Ear'):
            scale=node('TextureCoordinate',-1140,455,u_tiling=2.,v_tiling=1.0)
            link(scale,q,'UVs')
        if tex=='River':
            flow=node('Panner',-1135,y,speed_x=.021,speed_y=-.067)
            link(flow,q,'UVs')
        return q
    a=sample('D',-370) if tex else None
    r=sample('R',80) if tex else None
    original=tex
    if name in ('Portrait','Ear'):tex='Pore'
    n=sample('N',446) if tex else None
    tex=original
    color=multiply(tint,a,-401) if a else tint
    if name in ('Yarn','Dermis'):
        color=node('VertexColor',-510,-142)
        plug(color,'ROUGHNESS','A')
        lifted=node('Power',-250,-120,const_exponent=.72)
        link(color,lifted,'Base')
        color=multiply(lifted,a,-175) if a else lifted
    elif r:plug(r,'ROUGHNESS','R')
    else:plug(single(d['rough'],33),'ROUGHNESS')
    if name=='Yarn':
        rim=node('Fresnel',-610,740,exponent=4.2,base_reflect_fraction=0.)
        sheen=node('Add',-114,331)
        link(color,sheen,'A')
        link(multiply(color,multiply(rim,single(.37,750),659),578),sheen,'B')
        color=sheen
    plug(color,'BASE_COLOR')
    if n:plug(n,'NORMAL')
    if name in ('Portrait','Ear','Hair','Dermis','Yarn'):plug(single(.125 if name in ('Hair','Yarn') else .19,352),'SPECULAR')
    if name=='Tips':plug(single(.155,352),'SPECULAR')
    if d['metal']:plug(single(d['metal'],260),'METALLIC')
    if d['glow']:plug(multiply(color,single(d['glow'],-970),-787),'EMISSIVE_COLOR')
    # Shaders compile when the editor or cooker loads the saved graph.
    lib.save_loaded_asset(m,False)
    return m
def build():
    (out/'report.txt').write_text('')
    u.SystemLibrary.execute_console_command(None,'Interchange.FeatureFlags.Import.FBX 0')
    import_set(sorted(out.glob('*_?.png')))
    panels=sorted(out.glob("Station*.png"))
    import_set(panels)
    for path in panels:
        t=load(path.stem)
        t.set_editor_property('compression_settings',u.TextureCompressionSettings.TC_EDITOR_ICON)
        t.set_editor_property('never_stream',True)
        lib.save_loaded_asset(t,False)
    surfaces=kit['surfaces']
    for name,tint,rough,tex in [('Yarn',[1]*3,.72,'Loom'),('Dermis',[1]*3,.61,'Pore'),('Rim',[.012,.015,.017],.24,''),('Hair',[.008,.006,.005],.69,'Nap'),('Tips',[.021,.015,.012],.62,'Nap'),('Iris',[1]*3,.215,'Iris'),('Portrait',[.92,.895,.88],.61,'Portrait'),('Ear',[1]*3,.56,'Ear')]:
        surfaces[name]=dict(color=tint,rough=rough,metal=0,tex=tex,glow=0)
    mats={}
    for name,d in surfaces.items():
        log('Material '+name)
        mat=paint(name,d)
        for flag in (['used_with_skeletal_mesh'] if name in ('Yarn','Dermis') else ['used_with_instanced_static_meshes','used_with_nanite']):
            if not mat.get_editor_property(flag):
                mat.set_editor_property(flag,True)
                lib.save_loaded_asset(mat,False)
        mats[name]=mat
    import_set(sorted(out.glob('*.fbx')))
    for path in sorted(out.glob('*.fbx')):
        name=path.stem
        mesh=load(name)
        sk=name.startswith('Keeper_')
        prop='materials' if sk else 'static_materials'
        mesh.modify()
        slots=list(mesh.get_editor_property(prop))
        labels=[]
        for i,slot in enumerate(slots):
            label=str(slot.get_editor_property('material_slot_name')).removeprefix('M_').split('.')[0]
            if sk and not label.startswith('Dermis'):label='Yarn'
            if sk and label.startswith('Dermis'):label='Dermis'
            if label not in mats:raise ValueError(name+' slot '+label)
            slot.set_editor_property('material_interface',mats[label])
            labels.append(label)
        mesh.set_editor_property(prop,slots)
        if not sk:
            for i,label in enumerate(labels):
                mesh.set_material(i,mats[label])
                assert mesh.get_material(i).get_name()=='M_'+label,(name,label)
        if not lib.save_loaded_asset(mesh,False):raise ValueError('Failed to save '+name)
        log('Bound '+name+' '+','.join(labels)+' '+str(mesh.get_bounds().box_extent if not sk else 'skin'))
    import_set(sorted((out/'Sounds').glob('*.wav')))
    lib.save_directory(dst,only_if_is_dirty=True,recursive=True)
    log('IMPORT OK')
try:build()
except Exception:
    log(traceback.format_exc())
    raise
