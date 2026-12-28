"""One small square for every surface set, with its real pictures as a glTF material. Roblox's importer turns each into a MeshPart with a SurfaceAppearance. python3 tools/pack_lab/glb.py out.glb [set ...]"""
import cv2, glob, json, numpy as np, os, struct, sys
out = sys.argv[1]; sets = sys.argv[2:] or sorted(os.path.basename(f)[:-6] for f in glob.glob("assets/textures/*_c.jpg"))
buf, views, acc, img, tex, mat, mesh, node = bytearray(), [], [], [], [], [], [], []
def view(b, target=None):
    while len(buf) % 4: buf.append(0)
    v = {"buffer": 0, "byteOffset": len(buf), "byteLength": len(b)}
    if target: v["target"] = target
    buf.extend(b); views.append(v); return len(views) - 1
def arr(a, kind, comp, target):
    a = np.asarray(a, np.float32 if comp == 5126 else np.uint16); d = {"bufferView": view(a.tobytes(), target), "componentType": comp, "count": len(a), "type": kind}
    if kind == "VEC3": d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
    acc.append(d); return len(acc) - 1
def pic(b, name): img.append({"bufferView": view(b), "mimeType": "image/jpeg", "name": name}); tex.append({"source": len(img) - 1, "sampler": 0}); return len(tex) - 1
for i, s in enumerate(sets):
    P = f"assets/textures/{s}_"
    r = cv2.imread(P + "r.jpg", 0); m = cv2.imread(P + "m.jpg", 0) if os.path.exists(P + "m.jpg") else np.zeros_like(r); m = cv2.resize(m, r.shape[::-1])
    rm = cv2.imencode(".jpg", np.dstack([m, r, np.full_like(r, 255)]), [1, 92])[1].tobytes()
    a, b, c = pic(open(P + "c.jpg", "rb").read(), s + "_c"), pic(open(P + "n.jpg", "rb").read(), s + "_n"), pic(rm, s + "_rm")
    mat.append({"name": s, "pbrMetallicRoughness": {"baseColorTexture": {"index": a}, "metallicRoughnessTexture": {"index": c}}, "normalTexture": {"index": b}})
    x = i * 3.0; q = {"POSITION": arr([[0, 0, 0], [2, 0, 0], [2, 2, 0], [0, 2, 0], [0, 0, .2], [2, 0, .2], [2, 2, .2], [0, 2, .2]], "VEC3", 5126, 34962), "NORMAL": arr([[0, 0, -1]] * 4 + [[0, 0, 1]] * 4, "VEC3", 5126, 34962), "TEXCOORD_0": arr([[0, 1], [1, 1], [1, 0], [0, 0]] * 2, "VEC2", 5126, 34962)}
    mesh.append({"name": s, "primitives": [{"attributes": q, "indices": arr([0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7], "SCALAR", 5123, 34963), "material": i}]}); node.append({"name": "set_" + s, "mesh": i, "translation": [x, 0, 0]})
j = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(node)))}], "nodes": node, "meshes": mesh, "materials": mat, "textures": tex, "images": img, "samplers": [{"wrapS": 10497, "wrapT": 10497}], "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(buf)}]}).encode()
while len(j) % 4: j += b" "
while len(buf) % 4: buf.append(0)
open(out, "wb").write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(j) + 8 + len(buf)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf)); print(len(sets), "sets", round(os.path.getsize(out) / 1e6, 1), "MB")
