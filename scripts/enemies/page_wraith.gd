class_name PageWraith
extends FrostWraith
## The Whispering Library's own spirit (version 466; review of version 456, fix 7). Until
## then the Library's ghosts were the Frozen Ossuary's Frost Wraiths, the same model as on
## floors 2 and 5.
##
## The ghost of a reader who never left: a robe of pale paper hung with torn pages, a
## hood of black ink, its eyes two candle flames, a storm of loose pages whirling
## round it. It keeps its distance, marks a line and blows a gust of pages down it. The
## gust does not freeze you like the Frost Wraith's ice: it throws you hard back down the
## line, into whatever is behind you. Step off the line.

const INK := Color(0.07, 0.06, 0.1)
const PAPER := Color(0.96, 0.9, 0.74)
const FLAME := Color(1.0, 0.72, 0.3)
const PAGES := 7

static var _paper_mat: StandardMaterial3D
static var _ink_mat: StandardMaterial3D


func _setup() -> void:
	walk_style = "glide"   # (v622: its own walk, see Enemy.WALKS)
	die_sound = "die_frost"
	init_health(38.0)
	move_speed = 2.0
	contact_damage = 8.0
	radius = 0.5
	center_height = 1.0
	var look := bones(Art.SKELETON_MAGE, 2.15, FLAME)
	look.tint = Color(0.1, 0.08, 0.12, 1.0)
	look.hood = true
	look.accent = Color(0.18, 0.15, 0.22)
	look.hide = ["Skeleton_Mage_Hat", "Skeleton_Mage_LegLeft", "Skeleton_Mage_LegRight"]
	# Short arms held wide (the pages pour off them) and a hunched reader's back, so its
	# shape is not the Frost Wraith's tall, long-armed one.
	look.shape = {"scale": {"chest": 1.05, "head": 1.1, "upperarm.l": 0.9, "upperarm.r": 0.9}, "lift": 0.18,
		"turn": {"spine": Vector3(14, 0, 0), "head": Vector3(-12, 0, 0)}}
	make_visual(look)
	visual.set_rim(Color(1.15, 0.95, 0.7, 1.0), 1.05)
	_dress()


static func _paper() -> StandardMaterial3D:
	if _paper_mat == null:
		_paper_mat = StandardMaterial3D.new()
		_paper_mat.albedo_color = PAPER
		_paper_mat.roughness = 0.9
		_paper_mat.emission_enabled = true
		_paper_mat.emission = Color(0.32, 0.26, 0.16)   # (a little light of its own: it must read on the dark wood)
		_paper_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _paper_mat


static func _ink() -> StandardMaterial3D:
	if _ink_mat == null:
		_ink_mat = StandardMaterial3D.new()
		_ink_mat.albedo_color = INK
		_ink_mat.roughness = 0.35
		_ink_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _ink_mat


func _dress() -> void:
	# (art overhaul) the sculpt has its own paper robe, halo, face and book: only the
	# whirling loose pages stay from the code body.
	var sculpted := FoeSculpt.has("page_wraith")
	var rim := CharacterVisual.rim_material(Color(1.0, 0.8, 0.45))
	rim.set_shader_parameter("power", 3.0)
	# A cloak of pale paper (the Frost Wraith's cut: pale reads on the Library's dark wood),
	# hung all round with older, yellowed torn pages.
	var cloak := MeshInstance3D.new()
	cloak.mesh = _cloak()
	cloak.material_override = _paper()
	cloak.material_overlay = rim
	visual.add_child(cloak)
	cloak.visible = not sculpted
	var old := U.mat(Color(0.78, 0.64, 0.42), 0.9)
	old.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in (0 if sculpted else 10):
		var a := TAU * i / 10.0 + 0.2
		var strip := U.box(visual, Vector3(0.2, 0.46 - 0.1 * (i % 3), 0.02), old, Vector3(cos(a) * 0.4, 0.12, sin(a) * 0.4))
		strip.rotation = Vector3(0.25 * cos(a), -a + PI / 2, 0.25 * sin(a))

	var skel := Art._find_skeleton(visual)
	if skel and skel.find_bone("head") >= 0 and not sculpted:
		var att := BoneAttachment3D.new()
		skel.add_child(att)
		att.bone_name = "head"
		# A deep hood of ink, open at the front so the face shows.
		var dome := SphereMesh.new()
		dome.radius = 0.64
		dome.height = 0.64
		dome.is_hemisphere = true
		var hood := MeshInstance3D.new()
		hood.mesh = dome
		hood.material_override = _ink()
		hood.material_overlay = rim
		hood.position = Vector3(0, 0.5, 0.1)
		hood.rotation.x = -PI / 2
		att.add_child(hood)
		# Two candle flames for eyes, bright enough to find it from the run camera.
		var glow := U.unlit(Color(1.0, 0.78, 0.36, 1.0))
		for side in [-1.0, 1.0]:
			var eye := U.sphere(att, 0.09, glow, Vector3(side * 0.17, 0.48, 0.42))
			eye.scale = Vector3(0.8, 1.3, 0.8)
	# One open book held to its chest, the pages it lost torn from it.
	if skel and skel.find_bone("chest") >= 0 and not sculpted:
		var att := BoneAttachment3D.new()
		skel.add_child(att)
		att.bone_name = "chest"
		var book := Node3D.new()
		book.position = Vector3(0, 0.05, 0.42)
		book.rotation = Vector3(-0.5, 0, 0)
		att.add_child(book)
		var cover := U.mat(Color(0.42, 0.12, 0.1), 0.7)
		for side in [-1.0, 1.0]:
			var half := U.box(book, Vector3(0.36, 0.03, 0.46), cover, Vector3(side * 0.18, 0, 0))
			half.rotation.z = side * 0.25
			var leaves := U.box(book, Vector3(0.32, 0.05, 0.42), _paper(), Vector3(side * 0.17, 0.035, 0))
			leaves.rotation.z = side * 0.25

	# The storm of loose pages: seven sheets whirling round it at different heights,
	# tumbling as they go (they spin fast while it casts: FrostWraith._process).
	_shards = Node3D.new()
	_shards.position = Vector3(0, 0.9, 0)
	visual.add_child(_shards)
	# (Weave plan, Dec 11: round the sculpt the box-built sheets read as floating boxes of
	# paper; the sculpt has its own paper robe and book, and its gust still throws pages.)
	for i in (0 if sculpted else PAGES):
		var a := i / float(PAGES) * TAU
		var r := 0.85 + 0.18 * (i % 2)
		var sheet := U.box(_shards, Vector3(0.34, 0.02, 0.44), _paper(), Vector3(cos(a) * r, -0.35 + 0.12 * i, sin(a) * r))
		sheet.rotation = Vector3(0.9 + 0.3 * i, a, 0.6 - 0.2 * i)
		# A line of writing across each page (dark ink bars), so they read as pages.
		for k in 3:
			U.box(sheet, Vector3(0.24, 0.025, 0.03), _ink(), Vector3(0, 0.012, -0.12 + 0.12 * k))

	# A pool of spilt ink under it shows that it floats.
	_mist = U.floor_quad(self, Vector2(1.6, 1.6), U.unlit(Color(0.05, 0.03, 0.08, 0.6), U.soft_circle()), Vector3(0, 0.04, 0))


func display_name() -> String:
	return "Page Wraith"


func _cast_colour() -> Color:
	return PAPER


## A gust of pages down the marked line: it hurts a little less than the ice beam and
## does not slow you, but throws you hard back along the line.
func _beam(from: Vector3, dir: Vector3) -> void:
	Sfx.play("beam", 0.7)
	_gust(from, dir)
	var hero := Game.hero
	if hero == null or hero.dead:
		return
	var rel := hero.global_position - from
	rel.y = 0.0
	var along := rel.dot(dir)
	var side := (rel - dir * along).length()
	if along < -0.5 or along > 10.0 + hero.radius or side > 0.65 + hero.radius * 0.6:
		return
	Game.hit_source = "Page Wraith"
	hero.take_damage(9.0, dir, 14.0)


## The gust: a pale shaft down the line and a flurry of real pages blown along it.
func _gust(from: Vector3, dir: Vector3) -> void:
	var gust := Node3D.new()
	Telegraph._parent().add_child(gust)
	gust.global_position = from + Vector3.UP * 0.7
	gust.look_at(gust.global_position + dir, Vector3.UP)
	var shaft := StandardMaterial3D.new()
	shaft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shaft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shaft.albedo_color = Color(PAPER.r, PAPER.g, PAPER.b, 0.45)
	U.box(gust, Vector3(0.5, 0.5, 10.0), shaft, Vector3(0, 0, -5.0))
	ShotLook.beam_rim(gust, 1.5, 10.0, Vector3(0, -0.12, -5.0))
	var tw := gust.create_tween().set_parallel()
	tw.tween_property(gust, "scale", Vector3(0.2, 0.2, 1.0), 0.5).set_ease(Tween.EASE_IN)
	tw.tween_property(shaft, "albedo_color:a", 0.0, 0.5)
	for i in 8:
		var sheet := U.box(gust, Vector3(0.3, 0.02, 0.4), _paper(), Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3), -0.6 - i * 0.4))
		sheet.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
		tw.tween_property(sheet, "position:z", -2.5 - i * 1.0, 0.5)
		tw.tween_property(sheet, "rotation:x", sheet.rotation.x + 6.0, 0.5)
	tw.chain().tween_callback(gust.queue_free)
