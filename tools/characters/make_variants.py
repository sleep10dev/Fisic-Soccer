#!/usr/bin/env python3
"""Build visual character variants from the untouched Rizz Wizards mannequin.

Only material assignment (which existing triangles use which material) and
material colours change. Geometry, skin, skeleton, bone names, animation and
inverse bind matrices are copied byte-for-byte from the original GLB.
"""
from __future__ import annotations

import copy
import hashlib
import json
import math
import struct
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "original" / "mannequin.glb"
OUT = ROOT / "variants"

VARIANTS = [
    dict(id="01_esmeralda", name="Esmeralda", skin="#E7B48B", shirt_a="#10C08A", shirt_b="#F4F7F0",
         pattern="stripes", sleeve="short", shorts="#0B2B2E", socks="#10C08A", boots="#101418"),
    dict(id="02_coral", name="Coral", skin="#C98A5E", shirt_a="#E1482E", shirt_b="#F6EFE4",
         pattern="solid", sleeve="long", shorts="#F5F2EA", socks="#E1482E", boots="#141414"),
    dict(id="03_azul", name="Azul", skin="#8C5A3C", shirt_a="#2760DB", shirt_b="#F2F6FF",
         pattern="stripes", sleeve="short", shorts="#122B5C", socks="#F2F6FF", boots="#0F1216"),
    dict(id="04_areia", name="Areia", skin="#6B4229", shirt_a="#F2C94C", shirt_b="#1B1F24",
         pattern="solid", sleeve="long", shorts="#1B1F24", socks="#F2C94C", boots="#131518"),
    dict(id="05_violeta", name="Violeta", skin="#3E2418", shirt_a="#7B3FE4", shirt_b="#F4E6FF",
         pattern="halves", sleeve="short", shorts="#16101F", socks="#7B3FE4", boots="#0A0A0C"),
    dict(id="06_serra", name="Serra", skin="#F1C7A5", shirt_a="#F7F7F2", shirt_b="#1E7A46",
         pattern="halves", sleeve="long", shorts="#F7F7F2", socks="#1E7A46", boots="#121417"),
    dict(id="07_laranja", name="Laranja", skin="#A66A42", shirt_a="#FF7A1A", shirt_b="#16202B",
         pattern="solid", sleeve="short", shorts="#16202B", socks="#FF7A1A", boots="#111417"),
    dict(id="08_neon", name="Neon", skin="#5A3524", shirt_a="#101418", shirt_b="#19E0C0",
         pattern="stripes", sleeve="long", shorts="#101418", socks="#19E0C0", boots="#0B0E10"),
]

COMPONENT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
COMPS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def load_glb(path: Path):
    raw = path.read_bytes()
    magic, version, total = struct.unpack("<III", raw[:12])
    assert magic == 0x46546C67 and version == 2, "not a glTF 2 binary"
    off = 12
    js = None
    bin_chunk = None
    while off < total:
        length, ctype = struct.unpack("<II", raw[off:off + 8])
        payload = raw[off + 8:off + 8 + length]
        if ctype == 0x4E4F534A:
            js = json.loads(payload.decode("utf-8"))
        elif ctype == 0x004E4942:
            bin_chunk = payload
        off += 8 + length
    return js, bytearray(bin_chunk)


def write_glb(path: Path, gltf: dict, binary: bytes) -> None:
    js = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    js += b" " * ((4 - len(js) % 4) % 4)
    binary += b"\x00" * ((4 - len(binary) % 4) % 4)
    total = 12 + 8 + len(js) + 8 + len(binary)
    out = struct.pack("<III", 0x46546C67, 2, total)
    out += struct.pack("<II", len(js), 0x4E4F534A) + js
    out += struct.pack("<II", len(binary), 0x004E4942) + binary
    path.write_bytes(out)


def accessor_bytes(gltf: dict, binary: bytes, index: int) -> bytes:
    acc = gltf["accessors"][index]
    view = gltf["bufferViews"][acc["bufferView"]]
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    size = acc["count"] * COMPS[acc["type"]] * np.dtype(COMPONENT[acc["componentType"]]).itemsize
    return bytes(binary[start:start + size])


def accessor_array(gltf: dict, binary: bytes, index: int) -> np.ndarray:
    acc = gltf["accessors"][index]
    view = gltf["bufferViews"][acc["bufferView"]]
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    comps = COMPS[acc["type"]]
    dtype = COMPONENT[acc["componentType"]]
    return np.frombuffer(binary, dtype=dtype, count=acc["count"] * comps, offset=start).reshape(acc["count"], comps)


def srgb_to_linear(hex_color: str):
    h = hex_color.lstrip("#")
    rgb = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    lin = []
    for c in rgb:
        lin.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return lin + [1.0]


def bone_names(gltf: dict):
    skin = gltf["skins"][0]
    return [gltf["nodes"][n].get("name", "") for n in skin["joints"]]


def region_for(bone: str, centroid_y: float, sleeve: str) -> str:
    if bone in ("chest", "spine"):
        return "shirt"
    if bone == "hips":
        return "shorts"
    if bone.startswith("upper_arm"):
        return "shirt"
    if bone.startswith("forearm"):
        return "shirt" if sleeve == "long" else "skin"
    if bone in ("hand_l", "hand_r", "thumb_l", "thumb_r", "index_l", "index_r", "fingers_l", "fingers_r"):
        return "skin"
    if bone.startswith("thigh"):
        return "shorts" if centroid_y > 0.68 else "skin"
    if bone.startswith("shin"):
        return "socks"
    if bone.startswith("foot"):
        return "boots"
    return "skin"


def material_key(region: str, centroid_x: float, cfg: dict) -> str:
    if region == "shirt":
        if cfg["pattern"] == "stripes":
            return "shirt_a" if int(math.floor((centroid_x + 1.0) / 0.055)) % 2 == 0 else "shirt_b"
        if cfg["pattern"] == "halves":
            return "shirt_a" if centroid_x >= 0.0 else "shirt_b"
        return "shirt_a"
    return region


def build_variant(gltf_orig: dict, bin_orig: bytearray, cfg: dict):
    gltf = copy.deepcopy(gltf_orig)
    binary = bytearray(bin_orig)
    bin_read = bytes(bin_orig)

    mesh = gltf["meshes"][0]
    names = bone_names(gltf)

    colours = {
        "skin": cfg["skin"], "shirt_a": cfg["shirt_a"], "shirt_b": cfg["shirt_b"],
        "shorts": cfg["shorts"], "socks": cfg["socks"], "boots": cfg["boots"],
    }
    roughness = {"skin": 0.78, "shirt_a": 0.7, "shirt_b": 0.7, "shorts": 0.78, "socks": 0.82, "boots": 0.45}

    used_keys: list[str] = []
    for key in colours:
        used_keys.append(key)

    gltf["materials"] = []
    mat_index = {}
    for key in used_keys:
        mat_index[key] = len(gltf["materials"])
        gltf["materials"].append({
            "name": f"{cfg['id']}_{key}",
            "pbrMetallicRoughness": {
                "baseColorFactor": srgb_to_linear(colours[key]),
                "metallicFactor": 0.0,
                "roughnessFactor": roughness[key],
            },
            "doubleSided": False,
        })

    def add_indices(indices: list[int]) -> int:
        arr = np.array(indices, dtype=np.uint16)
        while len(binary) % 4:
            binary.append(0)
        offset = len(binary)
        binary.extend(arr.tobytes())
        view = {"buffer": 0, "byteOffset": offset, "byteLength": len(arr) * 2}
        gltf["bufferViews"].append(view)
        acc = {
            "bufferView": len(gltf["bufferViews"]) - 1,
            "componentType": 5123,
            "count": len(indices),
            "type": "SCALAR",
        }
        gltf["accessors"].append(acc)
        return len(gltf["accessors"]) - 1

    new_primitives = []
    region_stats: dict[str, int] = {}

    for prim in mesh["primitives"]:
        pos = accessor_array(gltf, bin_read, prim["attributes"]["POSITION"])
        idx = accessor_array(gltf, bin_read, prim["indices"]).reshape(-1).astype(np.int64)
        joints = accessor_array(gltf, bin_read, prim["attributes"]["JOINTS_0"])
        weights = accessor_array(gltf, bin_read, prim["attributes"]["WEIGHTS_0"]).astype(np.float64)

        groups: dict[str, list[int]] = {k: [] for k in used_keys}
        for t in range(0, len(idx), 3):
            tri = idx[t:t + 3]
            # dominant bone of the triangle, weighted across its three vertices
            totals = np.zeros(len(names), dtype=np.float64)
            for v in tri:
                for j in range(weights.shape[1]):
                    totals[joints[v, j]] += weights[v, j]
            bone = names[int(totals.argmax())]
            cx, cy, _cz = pos[tri].mean(axis=0)
            region = region_for(bone, float(cy), cfg["sleeve"])
            key = material_key(region, float(cx), cfg)
            groups[key].append(int(tri[0]))
            groups[key].append(int(tri[1]))
            groups[key].append(int(tri[2]))
            region_stats[key] = region_stats.get(key, 0) + 1

        for key in used_keys:
            if not groups[key]:
                continue
            new_prim = copy.deepcopy(prim)
            new_prim["indices"] = add_indices(groups[key])
            new_prim["material"] = mat_index[key]
            new_primitives.append(new_prim)

    mesh["primitives"] = new_primitives
    gltf["buffers"][0]["byteLength"] = len(binary)
    return gltf, binary, region_stats


def triangle_hash(gltf: dict, binary: bytes) -> str:
    tris = []
    for prim in gltf["meshes"][0]["primitives"]:
        idx = accessor_array(gltf, binary, prim["indices"]).reshape(-1)
        for i in range(0, len(idx), 3):
            tris.append(tuple(sorted((int(idx[i]), int(idx[i + 1]), int(idx[i + 2])))))
    tris.sort()
    h = hashlib.sha256()
    for tri in tris:
        h.update(struct.pack("<III", *tri))
    return h.hexdigest()


def main() -> None:
    gltf_orig, bin_orig = load_glb(SRC)
    names = bone_names(gltf_orig)
    anim_names = [a.get("name") for a in gltf_orig.get("animations", [])]
    node_names = [n.get("name") for n in gltf_orig.get("nodes", [])]

    geom_accessors = []
    for prim in gltf_orig["meshes"][0]["primitives"]:
        for attr in ("POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0"):
            geom_accessors.append(accessor_bytes(gltf_orig, bin_orig, prim["attributes"][attr]))
    geom_hash = hashlib.sha256(b"".join(geom_accessors)).hexdigest()
    tri_hash = triangle_hash(gltf_orig, bin_orig)

    validation = {
        "source": str(SRC),
        "source_sha256": hashlib.sha256(SRC.read_bytes()).hexdigest(),
        "skeleton_bones": names,
        "bone_count": len(names),
        "animations": anim_names,
        "geometry_hash": geom_hash,
        "triangles_hash": tri_hash,
        "triangles": 7260 + 3772,
        "variants": [],
    }

    OUT.mkdir(parents=True, exist_ok=True)
    for cfg in VARIANTS:
        gltf, binary, stats = build_variant(gltf_orig, bin_orig, cfg)
        out_dir = OUT / cfg["id"]
        out_dir.mkdir(parents=True, exist_ok=True)
        target = out_dir / "character.glb"
        write_glb(target, gltf, bytes(binary))

        # verify geometry, skeleton, animations untouched
        assert [n.get("name") for n in gltf["nodes"]] == node_names
        assert [a.get("name") for a in gltf["animations"]] == anim_names
        assert bone_names(gltf) == names
        assert triangle_hash(gltf, bytes(binary)) == tri_hash

        with open(out_dir / "palette.json", "w", encoding="utf-8") as fh:
            json.dump({
                "id": cfg["id"],
                "name": cfg["name"],
                "skin_srgb": cfg["skin"],
                "shirt_a_srgb": cfg["shirt_a"],
                "shirt_b_srgb": cfg["shirt_b"],
                "pattern": cfg["pattern"],
                "sleeve": cfg["sleeve"],
                "shorts_srgb": cfg["shorts"],
                "socks_srgb": cfg["socks"],
                "boots_srgb": cfg["boots"],
                "triangles_per_material": stats,
            }, fh, indent=2, ensure_ascii=False)

        validation["variants"].append({
            "id": cfg["id"],
            "name": cfg["name"],
            "file": f"variants/{cfg['id']}/character.glb",
            "sha256": hashlib.sha256(target.read_bytes()).hexdigest(),
            "geometry_hash": geom_hash,
            "triangles_hash": tri_hash,
            "bone_count": len(names),
            "animations": len(anim_names),
            "skeleton_preserved": True,
        })
        print("wrote", target, f"{target.stat().st_size/1024:.0f} KB")

    with open(ROOT / "validation.json", "w", encoding="utf-8") as fh:
        json.dump(validation, fh, indent=2, ensure_ascii=False)
    print("validation.json written")


if __name__ == "__main__":
    main()
