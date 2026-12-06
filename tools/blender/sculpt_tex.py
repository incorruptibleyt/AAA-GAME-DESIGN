# Shared clean-up for image-to-3D (Rodin) hero sculpts and hats (fix 4 of the v686 review):
# rig_hero.py and hat_fit.py.
import bpy, bmesh, numpy as np


def weld(me, dist=1e-4):
    """glTF splits every vertex on a UV seam; skinned, the split copies got their own weights
    and the seams opened into black cracks when the hero moved (face, chest, arms)."""
    bm = bmesh.new(); bm.from_mesh(me); nv = len(bm.verts)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=dist)
    print("WELD", nv, "->", len(bm.verts)); bm.to_mesh(me); bm.free(); me.update()


def clean(mat, C, name):
    """Sharpen the soft AI colour texture, fill the atlas's black gaps, and drop the normal and
    metal/rough maps: the game paints heroes with its own shaders (painted.gd, the outfit
    shader), which read only the colour texture."""
    img = [n.image for n in mat.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image]
    tex = [i for i in img if i.colorspace_settings.name == 'sRGB'][0]
    if C.get("tex") and tex.size[0] > C["tex"]:   # (a hat needs less than a whole hero)
        tex.scale(C["tex"], C["tex"])
    W, H = tex.size; px = np.array(tex.pixels[:]).reshape(H, W, 4)
    rgb = px[..., :3].copy(); bl = rgb.copy()
    for ax in (0, 1):
        acc = np.zeros_like(bl)
        for k in range(-3, 4): acc += np.roll(bl, k, axis=ax)
        bl = acc / 7
    px[..., :3] = np.clip(rgb + C.get("sharpen", 0.7) * (rgb - bl), 0, 1)
    px[..., :3] = np.clip((px[..., :3] - 0.5) * C.get("contrast", 1.08) + 0.5, 0, 1)
    for hmin, hmax, nh, sm in C.get("recolor", []):
        r, g, b = px[..., 0], px[..., 1], px[..., 2]
        mx = np.max(px[..., :3], axis=2); mn = np.min(px[..., :3], axis=2); d = mx - mn + 1e-6
        h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6.0
        s_ = np.where(mx > 0, d / (mx + 1e-6), 0)
        sel = (((h >= hmin) & (h <= hmax)) if hmin <= hmax else ((h >= hmin) | (h <= hmax))) & (s_ > 0.12)
        print("RECOLOR", hmin, hmax, sel.sum())
        hh = np.full_like(h, nh); ss = np.clip(s_ * sm, 0, 1); vv = mx
        i = np.floor(hh * 6).astype(int) % 6; f = hh * 6 - np.floor(hh * 6)
        p = vv * (1 - ss); q = vv * (1 - f * ss); t = vv * (1 - (1 - f) * ss)
        rgb = np.stack([np.choose(i, [vv, q, p, p, t, vv]), np.choose(i, [t, vv, vv, q, p, p]), np.choose(i, [p, p, t, vv, vv, q])], -1)
        px[sel, :3] = rgb[sel]
    # Fill the atlas's black gaps with the colour of the nearest island (mipmaps and the
    # seams sampled them as black lines).
    dark = px[..., :3].max(2) < 0.025
    for _ in range(C.get("dilate", 40)):
        if not dark.any(): break
        acc = np.zeros_like(px[..., :3]); cnt = np.zeros(dark.shape)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            ok = ~np.roll(np.roll(dark, dy, 0), dx, 1)
            acc += np.roll(np.roll(px[..., :3], dy, 0), dx, 1) * ok[..., None]; cnt += ok
        fill = dark & (cnt > 0)
        px[fill, :3] = acc[fill] / cnt[fill][:, None]; dark = dark & ~fill
    print("DILATE left", int(dark.sum()))
    tex.pixels = px.ravel().tolist(); tex.update(); tex.filepath_raw = '//%s_diffuse.png' % name; tex.file_format = 'PNG'; tex.save()
    tex.name = name + "_diffuse"
    nt = mat.node_tree
    bsdf = [n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'][0]
    for nm in ("Metallic", "Roughness", "Normal"):
        for l in list(bsdf.inputs[nm].links): nt.links.remove(l)
    bsdf.inputs["Metallic"].default_value = 0.0; bsdf.inputs["Roughness"].default_value = C.get("rough", 0.7)
    for n in list(nt.nodes):
        if n.type == 'TEX_IMAGE' and n.image != tex:
            nt.nodes.remove(n)
        elif n.type in ('NORMAL_MAP', 'SEPARATE_COLOR', 'SEPARATE_RGB'):
            nt.nodes.remove(n)
    mat.name = name
    return tex
