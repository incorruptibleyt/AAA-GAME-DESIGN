class_name SetCards
## The things round a hero on the Heroes and Style screens and in the Bone Bazaar's stall (Dec 24
## 2026, Jesse: "improve anything and everything that looks cheesy"): they were plain boxes and
## cylinders in one flat colour each. They are pictures now, of things built in 3D with their
## own light on them (tools/blender/menu_art/sets.py), standing in the stage as see-through
## cards; what moves on them (a lantern, keys, chains, planets, books) is a card of its own.

const DIR := "res://art/ui/sets/"
## Each picture's edges round the thing's own foot (or the hook it hangs on), in metres:
## sets.py writes them.
const EDGES := {
	"anvil": Rect2(-0.529, -0.048, 1.412, 1.037),
	"awning": Rect2(-1.908, -0.851, 3.816, 0.868),
	"barrel": Rect2(-0.772, -0.072, 1.46, 1.733),
	"beam": Rect2(-0.872, -0.073, 1.74, 2.629),
	"book_open": Rect2(-0.396, -0.279, 0.793, 0.51),
	"book_shut": Rect2(-0.223, -0.041, 0.45, 0.157),
	"chain_cuff": Rect2(-0.107, -1.014, 0.222, 1.054),
	"chain_hook": Rect2(-0.104, -1.351, 0.194, 1.391),
	"cloaks": Rect2(-0.726, -0.034, 1.443, 2.046),
	"crates": Rect2(-0.478, -0.059, 1.637, 2.006),
	"dummy": Rect2(-0.835, -0.047, 1.689, 2.01),
	"gate": Rect2(-0.969, -0.044, 1.941, 2.708),
	"goods": Rect2(-0.783, -0.087, 1.793, 1.869),
	"hearth": Rect2(-0.787, -0.131, 1.609, 1.194),
	"keys": Rect2(-0.22, -0.584, 0.452, 0.63),
	"lamp": Rect2(-0.175, -1.195, 0.35, 1.225),
	"lantern": Rect2(-0.175, -1.195, 0.35, 1.225),
	"lectern": Rect2(-0.401, -0.038, 0.875, 1.434),
	"mirror": Rect2(-0.604, -0.055, 1.072, 1.976),
	"orrery": Rect2(-0.559, -0.037, 1.117, 1.88),
	"planet_0": Rect2(-0.101, -0.101, 0.202, 0.202),
	"planet_1": Rect2(-0.162, -0.101, 0.324, 0.202),
	"rack": Rect2(-0.766, -0.077, 1.764, 2.395),
	"stump": Rect2(-0.376, -0.056, 1.101, 1.299),
	"target": Rect2(-0.446, -0.034, 0.909, 1.911),
}


## The thing `n` standing (or hanging) at `at` in `parent`, `k` times its size, turned the other
## way round with `flip`; its coloured parts (a "paint" picture) in `paint`.
static func card(parent: Node3D, n: String, at: Vector3, k := 1.0, flip := false, paint := Color(0, 0, 0, 0)) -> MeshInstance3D:
	var r: Rect2 = EDGES[n]
	var mi := _quad(parent, r, at, k, flip, load(DIR + n + ".webp"), Color.WHITE)
	if paint.a > 0.0:
		var over := _quad(mi, r, Vector3(0, 0, 0.002), 1.0, false, load(DIR + n + "_paint.webp"), paint)
		(over.material_override as StandardMaterial3D).render_priority = 1
	return mi


static func _quad(parent: Node3D, r: Rect2, at: Vector3, k: float, flip: bool, tex: Texture2D, tint: Color) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = r.size
	q.center_offset = Vector3(r.get_center().x, r.get_center().y, 0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = tint
	m.albedo_texture = tex
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = at
	mi.scale = Vector3(-k if flip else k, k, k)
	parent.add_child(mi)
	return mi


## One of the menus' candles (MenuBackdrop.thing "candle_N"), `h` tall, its wick at `at`.
static func candle(parent: Node3D, n: int, at: Vector3, h: float) -> MeshInstance3D:
	var t := MenuBackdrop.thing("candle_%d" % n)
	var w := h * t.get_width() / t.get_height()
	return _quad(parent, Rect2(-w * 0.5, -h * 0.9, w, h), at, 1.0, false, t, Color.WHITE)


## A soft light round a flame, `d` across.
static func halo(parent: Node3D, at: Vector3, d: float, col: Color) -> MeshInstance3D:
	return _quad(parent, Rect2(-d * 0.5, -d * 0.5, d, d), at, 1.0, false, U.soft_circle(), col)


## The shade a thing `w` wide lays on the floor round its foot.
static func shade(parent: Node3D, at: Vector3, w: float, dark := 0.6) -> void:
	var m := U.unlit(Color(0, 0, 0, dark), U.soft_circle())
	U.floor_quad(parent, Vector2(w * 1.5, w * 1.1), m, at + Vector3(0, 0.004, 0))
