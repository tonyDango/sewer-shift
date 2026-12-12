"""Skinned glTF writer. Bind coordinates match the game's action controls (+Z forward)."""

import struct
import json
import numpy as np
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh


def eased(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-11)


names = []
parents = []
rest = []


def bone(name, parent, x, y, z):
    names.append(name)
    parents.append(parent)
    rest.append(np.array([x, y, z]))


bone("Pelvis", None, 0, 1.244, -0.007)
bone("Spine", "Pelvis", 0, 1.33, 0)
bone("Chest", "Spine", 0, 1.70, 0)
bone("Neck", "Chest", 0, 2.020, -0.036)
bone("Head", "Neck", 0, 2.1245, 0.006)
for side, s in [("L", -1), ("R", 1)]:
    bone("Clavicle" + side, "Chest", s * 0.093, 1.977, -0.025)
    bone("Shoulder" + side, "Clavicle" + side, s * 0.269, 1.971, -0.002)
    bone("ElbowFold" + side, "Shoulder" + side, s * 0.269, 1.581, -0.002)
    bone("Elbow" + side, "Shoulder" + side, s * 0.269, 1.581, -0.002)
    bone("Twist" + side, "Elbow" + side, s * 0.269, 1.341, -0.002)
    bone("Wrist" + side, "Elbow" + side, s * 0.269, 1.241, -0.002)
    for i, z in enumerate([-0.038, -0.012, 0.014, 0.039, 0.061]):
        parent = "Wrist" + side
        for j in range(3):
            name = "Digit" + side + str(i) + str(j)
            length = [0.078, 0.094, 0.101, 0.093, 0.078][i]
            offset = (
                [0.096, 0.096 + length * 0.43, 0.096 + length * 0.75] if i < 4 else [0.042, 0.075, 0.100]
            )[j]
            bone(name, parent, s * (0.269 + (0.011 if i != 4 else -0.008)), 1.241 - offset, z - 0.002)
            parent = name
    bone("Hip" + side, "Pelvis", s * 0.151, 1.244, -0.007)
    bone("KneeFold" + side, "Hip" + side, s * 0.151, 0.682, 0.004)
    bone("Knee" + side, "Hip" + side, s * 0.151, 0.682, 0.004)
    bone("Ankle" + side, "Knee" + side, s * 0.151, 0.111, 0.002)
    bone("Ball" + side, "Ankle" + side, s * 0.151, 0.043, 0.161)


def skin(group, v):
    # Each compression joint sits between adjacent segments. Its half-angle
    # pose supports the outside of the elbow/knee when two-bone IK folds.
    x, y, z = v.T
    w = np.zeros((len(v), len(names)), np.float32)

    def add(k, a):
        w[:, names.index(k)] += a

    side = group[-1]
    kind = group[:-1]
    if group == "Body":
        top = eased(1.31, 1.74, y)
        belt = 1 - eased(1.18, 1.465, y)
        strap = 0.40 * eased(1.81, 2.01, y) * eased(0.151, 0.282, abs(x))
        add("Pelvis", belt)
        add("Spine", (1 - top) * (1 - belt))
        add("Chest", top * (1 - belt) - strap)
        for i, ss in [("L", -1), ("R", 1)]:
            add("Clavicle" + i, strap * (x * ss >= 0))
    elif kind in ("Sleeve", "Arm", "Hand"):
        # Ease the sleeve cap across the clavicle and back panel.
        cap = eased(1.803, 2.023, y) * (1 - 0.46 * eased(0.25, 0.38, abs(x))) if kind == "Sleeve" else 0
        upper = eased(1.58, 1.682, y)
        fore = eased(1.58, 1.482, y)
        twist = eased(1.499, 1.279, y)
        palm = eased(1.312, 1.229, y)
        add("Clavicle" + side, 0.62 * cap)
        add("Chest", 0.38 * cap)
        add("Shoulder" + side, upper * (1 - cap))
        add("ElbowFold" + side, 1 - upper - fore)
        add("Elbow" + side, fore * (1 - twist) * (1 - palm))
        add("Twist" + side, twist * (1 - palm))
        add("Wrist" + side, palm)
    elif kind in ("Leg", "Tail"):
        seat = eased(1.045, 1.278, y) + 0.35 * eased(1.0, 1.10, y) * eased(0.10, 0, abs(x))
        seat = np.minimum(seat, 1)
        if kind == "Tail":
            seat = eased(0.90, 1.248, y)
            add("Hip" + side, 0.63 * (1 - seat))
            add("Pelvis", 0.37 + 0.63 * seat)
        else:
            shin = eased(0.685, 0.554, y)
            thigh = eased(0.685, 0.806, y)
            shoe = 0.28 * eased(0.24, 0.11, y)
            add("Pelvis", seat)
            add("Hip" + side, thigh * (1 - seat))
            add("KneeFold" + side, 1 - shin - thigh)
            add("Knee" + side, shin - shoe)
            add("Ankle" + side, shoe)
    elif kind == "Shoe":
        toe = eased(0.125, 0.21, z)
        boot = eased(0.135, 0.25, y)
        add("Knee" + side, boot)
        add("Ankle" + side, (1 - boot) * (1 - toe))
        add("Ball" + side, toe * (1 - boot))
    elif group.startswith("Digit"):
        i = int(group[-2])
        parent = "Wrist" + side
        amount = np.ones_like(y)
        for j in range(3):
            child = "Digit" + side + str(i) + str(j)
            center = rest[names.index(child)][1]
            t = eased(center + 0.012, center - 0.010, y)
            add(parent, amount * (1 - t))
            amount *= t
            parent = child
        add(parent, amount)
    else:
        raise ValueError(group)
    assert w.min() > -1e-5 and abs(w.sum(axis=1) - 1).max() < 1e-4, group
    ids = np.argpartition(-w, 3, axis=1)[:, :4]
    return ids, np.take_along_axis(w, ids, axis=1)


def bake(v, n, t, rays):
    # Cosine-weighted local accessibility, limited to the reach of a fabric
    # fold. Ignore long-distance occluders that move away with animated limbs.
    scene = EmbreeScene()
    _mesh = TriangleMesh(scene, v.astype("f"), t.astype(np.int32))
    origin = np.ascontiguousarray(v + n * 0.0006, "f")
    rng = np.random.default_rng(423)
    tangent = unit(np.cross(n, np.eye(3)[np.argmin(abs(n), axis=1)]))
    other = np.cross(tangent, n)
    angle = rng.random((len(n), 1)) * np.pi * 2
    result = 0.0
    for i in range(rays):
        r = (i + 0.5) / rays
        a = angle + i * 2.399963
        d = n * np.sqrt(1.0 - r) + np.sqrt(r) * (tangent * np.cos(a) + other * np.sin(a))
        depth = scene.run(origin, np.ascontiguousarray(d, "f"), query="DISTANCE")
        result += 1 - eased(0.001, 0.108, depth)
    occ = result / rays
    # Edge-aware smoothing across shared edges avoids a grainy bake.
    for i in range(2):
        tot = np.zeros(len(n))
        w = np.zeros(len(n))
        for j in range(3):
            u, b = t[:, j], t[:, (j + 1) % 3]
            wt = np.maximum(0.0, (n[u] * n[b]).sum(axis=1))
            tot += np.bincount(u, occ[b] * wt, len(n))
            w += np.bincount(u, wt, len(n))
        occ = (tot + occ * 4) / (w + 4)
    return (1 - 0.77 * occ) ** 1.42


def save(path, groups):
    nodes = []
    data = bytearray()
    doc = dict(
        asset=dict(version="2.0", generator="Sewer Shift • Costume shop"),
        scene=0,
        scenes=[dict(nodes=[0])],
        nodes=nodes,
        meshes=[],
        skins=[],
        accessors=[],
        bufferViews=[],
        buffers=[],
    )

    def put(a, typ, dtype="f", normalized=False, extent=False):
        b = np.ascontiguousarray(a, dtype)
        info = dict(
            bufferView=len(doc["bufferViews"]),
            componentType={"f": 5126, "I": 5125, "H": 5123, "B": 5121}[dtype],
            type=typ,
            count=len(a),
        )
        if normalized:
            info["normalized"] = True
        if extent:
            info.update(min=b.min(axis=0).tolist(), max=b.max(axis=0).tolist())
        doc["bufferViews"].append(dict(buffer=0, byteOffset=len(data), byteLength=b.nbytes))
        data.extend(b.tobytes())
        data.extend(bytes(-len(data) % 4))
        doc["accessors"].append(info)
        return len(doc["accessors"]) - 1

    ibm = []
    for name, p, xyz in zip(names, parents, rest):
        origin = np.zeros(3)
        if p:
            parent = names.index(p)
            nodes[parent].setdefault("children", []).append(len(nodes))
            origin = rest[parent]
        nodes.append(dict(name=name, translation=(xyz - origin).tolist()))
        matrix = np.eye(4)
        matrix[3, :3] = -xyz
        ibm.append(matrix)
    doc["skins"].append(
        dict(name="Keeper", skeleton=0, joints=list(range(len(names))), inverseBindMatrices=put(ibm, "MAT4"))
    )
    for label, (v, n, uv, colors, detail, t, bones) in groups.items():
        attrs = dict(
            POSITION=put(v, "VEC3", extent=True),
            NORMAL=put(n, "VEC3"),
            TEXCOORD_0=put(uv, "VEC2"),
            TEXCOORD_1=put(detail, "VEC2"),
            COLOR_0=put(np.round(np.clip(colors, 0, 1) * 255), "VEC4", "B", True),
        )
        node = dict(mesh=len(doc["meshes"]), name=label)
        if bones is not None:
            node["skin"] = 0
            ids, w = bones
            w = np.maximum(w, 0)
            w /= w.sum(axis=1, keepdims=True)
            ws = np.round(w * 65535).astype(int)
            ws[np.arange(len(ws)), w.argmax(axis=1)] += 65535 - ws.sum(axis=1)
            attrs.update(JOINTS_0=put(ids, "VEC4", "B"), WEIGHTS_0=put(ws, "VEC4", "H", True))
        doc["scenes"][0]["nodes"].append(len(nodes))
        nodes.append(node)
        doc["meshes"].append(
            dict(
                name=label,
                primitives=[
                    dict(attributes=attrs, indices=put(t.ravel(), "SCALAR", "H" if len(v) < 65536 else "I"))
                ],
            )
        )
    doc["buffers"].append(dict(byteLength=len(data)))
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    path.write_bytes(
        struct.pack("<4sIIII", b"glTF", 2, 28 + len(header) + len(data), len(header), 0x4E4F534A)
        + header
        + struct.pack("<I4s", len(data), b"BIN\0")
        + data
    )
