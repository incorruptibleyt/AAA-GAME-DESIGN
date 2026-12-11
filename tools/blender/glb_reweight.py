# glb_reweight.py in.glb out.glb "cond" bone [only_if_bones]
# Give every skinned vertex where cond holds wholly to one bone (rewrites JOINTS_0/WEIGHTS_0 in
# place, so the file's textures and materials stay as they are). cond uses x, y, z as Blender shows
# the file (z up from the feet, y = depth). With only_if_bones (comma list, name parts), only
# vertices that one of those bones holds by more than 0.05 change.
# Movement strips, Dec 11: robe hems and floor roots tied to the hands (Sporemother, Rootbinder),
# the Cinder Colossus's shoulder rock half tied to its hand.
import json, struct, sys, numpy as np
src, dst, cond, bone = sys.argv[1:5]
only = sys.argv[5].split(",") if len(sys.argv) > 5 else []
b = open(src, "rb").read()
jl = struct.unpack("<I", b[12:16])[0]
J = json.loads(b[20:20 + jl])
o = 20 + jl
bl = struct.unpack("<I", b[o:o + 4])[0]
BIN = bytearray(b[o + 8:o + 8 + bl])
CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
def view(i):
    a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]
    assert v.get("byteStride", 0) in (0, np.dtype(CT[a["componentType"]]).itemsize * NC[a["type"]])
    off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    dt = CT[a["componentType"]]; n = NC[a["type"]]
    return off, np.frombuffer(bytes(BIN[off:off + a["count"] * n * np.dtype(dt).itemsize]), dt).reshape(a["count"], n).copy()
skin_of = {nd["mesh"]: nd.get("skin") for nd in J["nodes"] if "mesh" in nd}
for mi, m in enumerate(J["meshes"]):
    sk = skin_of.get(mi)
    if sk is None:
        continue
    joints = J["skins"][sk]["joints"]
    jname = [J["nodes"][j].get("name", "") for j in joints]
    target = jname.index(bone)
    oki = [i for i, n in enumerate(jname) if any(k in n for k in only)]
    for p in m["primitives"]:
        if "JOINTS_0" not in p["attributes"]:
            continue
        _, pos = view(p["attributes"]["POSITION"])
        jo, JS = view(p["attributes"]["JOINTS_0"]); wo, WS = view(p["attributes"]["WEIGHTS_0"])
        X, Y, Z = pos[:, 0], -pos[:, 2], pos[:, 1]
        print("mesh", m.get("name"), "verts", len(pos), "z %.2f..%.2f" % (Z.min(), Z.max()))
        n = 0
        for i in range(len(pos)):
            x, y, z = float(X[i]), float(Y[i]), float(Z[i])
            if not eval(cond):
                continue
            if oki and not any(JS[i][k] in oki and WS[i][k] > 0.05 for k in range(4)):
                continue
            JS[i] = [target, 0, 0, 0]
            WS[i] = [1, 0, 0, 0] if WS.dtype == np.float32 else [np.iinfo(WS.dtype).max, 0, 0, 0]
            n += 1
        BIN[jo:jo + JS.nbytes] = JS.tobytes(); BIN[wo:wo + WS.nbytes] = WS.tobytes()
        print("  gave", n, "vertices to", bone)
out = struct.pack("<III", 0x46546C67, 2, len(b)) + b[12:20 + jl] + b[o:o + 8] + bytes(BIN) + b[o + 8 + bl:]
open(dst, "wb").write(out)
print("wrote", dst, len(out))
