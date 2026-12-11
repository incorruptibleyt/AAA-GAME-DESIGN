# glb_cut.py in.glb out.glb XMIN : drop the triangles of every (UV) piece of the skinned mesh whose
# centre lies further out than |x| > XMIN (the Page Wraith's paper boxes at its hands).
import json, struct, sys, numpy as np
src, dst, xmin = sys.argv[1], sys.argv[2], float(sys.argv[3])
b = open(src, "rb").read()
jl = struct.unpack("<I", b[12:16])[0]
J = json.loads(b[20:20 + jl])
o = 20 + jl
bl = struct.unpack("<I", b[o:o + 4])[0]
BIN = bytearray(b[o + 8:o + 8 + bl])
CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
def acc(i):
    a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]
    off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    dt = CT[a["componentType"]]; n = NC[a["type"]]
    return np.frombuffer(bytes(BIN[off:off + a["count"] * n * np.dtype(dt).itemsize]), dt).reshape(a["count"], n)
for mi, m in enumerate(J["meshes"]):
    for p in m["primitives"]:
        if "JOINTS_0" not in p["attributes"]:
            continue
        pos = acc(p["attributes"]["POSITION"]); idx = acc(p["indices"]).ravel().astype(np.int64)
        tri = idx.reshape(-1, 3)
        # pieces: union-find over shared vertex indices
        par = np.arange(len(pos))
        def f(x):
            while par[x] != x:
                par[x] = par[par[x]]; x = par[x]
            return x
        for a_, b_, c_ in tri:
            ra, rb, rc = f(a_), f(b_), f(c_)
            par[rb] = ra; par[f(rc)] = ra
        roots = np.array([f(i) for i in range(len(pos))])
        cx = {}
        for r in np.unique(roots):
            cx[r] = abs(pos[roots == r][:, 0].mean())
        drop = np.array([cx[roots[t[0]]] > xmin for t in tri])
        print("mesh", m.get("name"), "tris", len(tri), "dropped", int(drop.sum()))
        keep = tri[~drop].ravel().astype(np.uint32)
        # new bufferView at the end of BIN (4-byte aligned)
        while len(BIN) % 4: BIN.append(0)
        off = len(BIN); BIN += keep.tobytes()
        J["bufferViews"].append({"buffer": 0, "byteOffset": off, "byteLength": keep.nbytes, "target": 34963})
        J["accessors"].append({"bufferView": len(J["bufferViews"]) - 1, "componentType": 5125, "count": int(keep.size), "type": "SCALAR"})
        p["indices"] = len(J["accessors"]) - 1
while len(BIN) % 4: BIN.append(0)
J["buffers"][0]["byteLength"] = len(BIN)
js = json.dumps(J, separators=(",", ":")).encode()
while len(js) % 4: js += b" "
out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(BIN)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(BIN), 0x004E4942) + bytes(BIN)
open(dst, "wb").write(out)
print("wrote", dst, len(out))
