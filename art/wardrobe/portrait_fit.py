"""Fit sewn headwear around horizontal sections of the runtime portrait."""
from functools import lru_cache
import json
from pathlib import Path
import struct
import numpy as np


@lru_cache(maxsize=2)
def head_sections(under_crown):
    data = (Path(__file__).resolve().parents[2] / "character/shift_portrait.glb").read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    mesh = doc["meshes"][next(n["mesh"] for n in doc["nodes"] if n["name"] == "KeeperPortrait")]
    attrs = mesh["primitives"][0]["attributes"]

    def floats(attr, dim):
        acc = doc["accessors"][attrs[attr]]
        view = doc["bufferViews"][acc["bufferView"]]
        offset = 28 + size + view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        return np.frombuffer(data, "<f4", acc["count"] * dim, offset).reshape(-1, dim)

    uv = floats("TEXCOORD_0", 2)
    positions = floats("POSITION", 3).copy()
    if "TEXCOORD_1" in attrs:
        # Match the hair compression used in portrait_surface.gdshader.
        def smooth(a,b):
            t=np.clip((positions[:,1]-a)/(b-a),0,1)
            return t*t*(3-2*t)
        fit=smooth(.208,.252)
        if not under_crown:
            fit*=1-smooth(.281,.327)
        positions[:,[0,2]] += fit[:,None]*((floats("TEXCOORD_1",2)-.5)*.992-positions[:,[0,2]])
    circle = np.linspace(-np.pi, np.pi, 181)
    sections = []
    for level in np.unique(uv[:, 1]):
        ring = positions[uv[:, 1] == level].astype(float)
        y = ring[:, 1].mean()
        if under_crown:
            t = np.clip((y - .24) / .13, 0, 1)
            squash = t * t * (3 - 2 * t)
            ring[:, [0, 2]] *= 1 - .07 * squash
            y -= .016 * squash
        x, z = ring[:, 0], ring[:, 2] + .020
        angles = np.arctan2(z, x)
        radius = np.interp(circle, angles, np.hypot(x, z), period=2*np.pi)
        sections.append((y, radius))
    sections.sort(key=lambda row: row[0])
    return np.array([s[0] for s in sections]), circle, np.array([s[1] for s in sections])


def fit(pattern, style):
    scarf = style in ("festival", "ronin")
    levels, angles, shell = head_sections(not scarf)
    # The seam, braid, emblems, brim and crown all follow the same pattern warp.
    # Preserve overhang and the raised pinch of the original millinery.
    shapes = pattern.parts["Headwear"]
    for material, pieces in list(shapes.items()):
        shapes[material] = []
        for verts, _, uv, faces in pieces:
            v = verts.copy()
            x, y, z = v[:, 0].copy(), v[:, 1].copy(), v[:, 2].copy() + .050
            angle = np.arctan2(z, x)
            dist = np.hypot(x, z)
            if scarf:
                height = y + .009
                seat_height = np.clip(height, .180, .32)
                width, depth = .153, .178
            else:
                height = y + (.018 if style == "harbor" else .012)
                seat_height = np.clip(height, .245, .27)
                width, depth = .148, .170
            k = np.clip(np.searchsorted(levels, seat_height) - 1, 0, len(levels)-2)
            fraction = (seat_height-levels[k]) / np.maximum(1e-6,levels[k+1]-levels[k])
            col = (angle+np.pi)*(len(angles)-1)/(2*np.pi)
            j = np.clip(col.astype(int), 0, len(angles)-2)
            a = col-j
            r0 = (1-a)*shell[k,j]+a*shell[k,j+1]
            r1 = (1-a)*shell[k+1,j]+a*shell[k+1,j+1]
            target = (1-fraction)*r0+fraction*r1 + (.004 if scarf else .007)
            nominal = 1 / np.hypot(np.cos(angle)/width, np.sin(angle)/depth)
            delta = (target-nominal)*np.minimum(1,dist/nominal)
            v[:,0] = x + np.cos(angle)*delta
            v[:,1] = height
            v[:,2] = z + np.sin(angle)*delta - .020
            pattern.put(material, v, faces, uv)
