"""Assemble the shipped skins into a single editable Blender 4.3 wardrobe.
blender -b --factory-startup --python-exit-code 1 --python studio.py -- /path/keeper.blend
"""

from pathlib import Path
import sys
from math import exp
import json
import bpy
from mathutils import Matrix

root = Path(__file__).resolve().parents[2]
output = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
data = (root / "wardrobe_catalog.gd").read_text(encoding="utf8").split("const OUTFITS :=", 1)[1]
entries, _ = json.JSONDecoder().raw_decode(data.lstrip())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
stage = scene.collection
bpy.context.preferences.filepaths.save_version = 0


def load(f):
    old = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(f), bone_heuristic="TEMPERANCE")
    return list(set(bpy.data.objects) - old)


def move(ob, collection):
    for c in list(ob.users_collection):
        c.objects.unlink(ob)
    collection.objects.link(ob)


def attach(ob, armature):
    ob.parent = armature
    ob.parent_type = "BONE"
    ob.parent_bone = "Head"
    ob.matrix_world = (
        Matrix.Translation((0, 0.024, 2.1245)) @ Matrix.Rotation(0.069, 4, "X") @ Matrix.Scale(0.835, 4)
    )
    if ob.name == "KeeperPortrait":
        collar = ob.matrix_world.inverted() @ Matrix.Translation((0, -0.006, 2.1245)) @ Matrix.Scale(0.835, 4)
        for v in ob.data.vertices:
            t = min(1, max(0, (0.036 - v.co.z) / 0.145))
            q = min(1, max(0, (-v.co.y + 0.13) / 0.17))
            v.co.y -= 0.008 * exp(-(((v.co.z + 0.077) / 0.029) ** 2)) * (1 - 2 * q * q * (3 - 2 * q))
            v.co = v.co.lerp(collar @ v.co, t * t * (3 - 2 * t))


def textile():
    m = bpy.data.materials.new("Costume | yarn and contact shadows")
    m.use_nodes = True
    nodes = m.node_tree.nodes
    link = m.node_tree.links.new
    base = nodes.get("Principled BSDF")
    base.inputs["Roughness"].default_value = 0.72
    color = nodes.new("ShaderNodeVertexColor")
    color.location = (-810, 400)
    correct = nodes.new("ShaderNodeGamma")
    correct.location = (-612, 400)
    correct.inputs["Gamma"].default_value = 2.2
    link(color.outputs[0], correct.inputs[0])
    uv = nodes.new("ShaderNodeUVMap")
    uv.uv_map = "UVMap.001"
    uv.location = (-840, 160)
    channel = nodes.new("ShaderNodeSeparateXYZ")
    channel.location = (-620, 160)
    link(uv.outputs[0], channel.inputs[0])
    mix = nodes.new("ShaderNodeMixRGB")
    mix.blend_type = "MULTIPLY"
    mix.inputs[0].default_value = 0.80
    mix.location = (-370, 375)
    link(correct.outputs[0], mix.inputs[1])
    link(channel.outputs[1], mix.inputs[2])
    link(mix.outputs[0], base.inputs["Base Color"])
    return m


mat = textile()
rig = None
for i, entry in enumerate(entries):
    key = entry["id"]
    parts = load(root / "character" / "outfits" / (key + ".glb"))
    arm = next(o for o in parts if o.type == "ARMATURE")
    assert len(arm.data.bones) == 59
    if rig is None:
        rig = arm
        rig.name = "Keeper"
        rig.data.display_type = "OCTAHEDRAL"
        move(rig, stage)
    group = bpy.data.collections.new("%02d %s" % (i + 1, entry["name"]))
    stage.children.link(group)
    for obj in parts:
        if obj.type != "MESH":
            continue
        move(obj, group)
        obj.name = key + " | " + obj.name.split(".")[0]
        obj.data.materials.clear()
        obj.data.materials.append(mat)
        if "Headwear" in obj.name:
            attach(obj, rig)
        else:
            assert any(m.type == "ARMATURE" for m in obj.modifiers)
            obj.parent = rig
            for mod in obj.modifiers:
                if mod.type == "ARMATURE":
                    mod.object = rig
    if arm is not rig:
        bpy.data.objects.remove(arm, do_unlink=True)
    group.hide_viewport = group.hide_render = i != 0
    print(key, "ready", flush=True)
face = bpy.data.collections.new("Portrait")
stage.children.link(face)
for ob in load(root / "character" / "shift_portrait.glb"):
    if ob.type == "MESH":
        move(ob, face)
        attach(ob, rig)
        if ob.name in ["OpticalLenses", "LidRoll"]:
            ob.hide_viewport = ob.hide_render = True
for ob in list(bpy.data.objects):
    if ob.type == "EMPTY" and not ob.children:
        bpy.data.objects.remove(ob, do_unlink=True)
for c in list(bpy.data.collections):
    if not c.objects and not c.children:
        bpy.data.collections.remove(c)
bpy.data.orphans_purge(do_recursive=True)
bpy.context.view_layer.update()
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        area.spaces.active.region_3d.view_location = (0, 0, 1.23)
        area.spaces.active.region_3d.view_distance = 3.8
        area.spaces.active.shading.color_type = "VERTEX"
        area.spaces.active.overlay.show_overlays = False
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(output), compress=True)
bpy.ops.wm.open_mainfile(filepath=str(output), load_ui=False)
rig = bpy.data.objects["Keeper"]
assert len(rig.data.bones) == 59 and len([o for o in bpy.data.objects if o.type == "ARMATURE"]) == 1
assert sum(
    any(m.type == "ARMATURE" and m.object == rig for m in o.modifiers) for o in bpy.data.objects
) == 3 * len(entries)
assert abs(bpy.data.objects["KeeperPortrait"].matrix_world.translation.z - 2.1245) < 0.001
print("STUDIO OK", output, flush=True)
