class_name Actor
extends Node3D
## Anything with health that can be hit: the hero, the skeletons and the boss.

enum Team { HERO, UNDEAD }

static var all: Array[Actor] = []
## Version 282 (Tweaks report #7): the longest step anything moves in one frame. A phone's
## stutter (93-716 ms frames in run reports) used to let a dash jump through a pillar.
const MAX_STEP := 0.05
## Damage that always kills, for scripted deaths (a bomber's blast, minions crumbling with
## their boss). It shows no number.
const KILL := 9999.0

signal died(actor: Actor)

var team := Team.UNDEAD
var radius := 0.45
var max_health := 100.0
var health := 100.0
var dead := false
var visual: CharacterVisual
var knockback := Vector3.ZERO
var last_blow := Vector3.ZERO   # (v611) the way the last hit came from, flat

## Height of the body centre, for aiming and effects.
var center_height := 0.8


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func init_health(m: float) -> void:
	max_health = m
	health = m


func center() -> Vector3:
	return global_position + Vector3.UP * center_height


## How far out the body reaches for blows and shots (a boss's drawn body is wider than its
## walking circle: Enemy adds body_extra, measured from its model, v432).
func body_r() -> float:
	return radius


func can_be_hit() -> bool:
	return not dead


## The hero and the bosses wear the cartoon outline (character_visual.gd).
func wants_outline() -> bool:
	return false


## (Version 90 gave plain skeletons a faint edge glow on High graphics. It drew every
## skeleton twice, a third more draw calls in a busy room, and version 91 ran at 41 FPS on a
## Galaxy S23 Ultra instead of 57, so it was taken out in version 92.)
## The colour of the solid figure a hidden hero is drawn as (version 401: the hero's own
## ring colour, set by Hero.spawn before make_visual).
var xray_tint := Color(0.4, 0.95, 1.0)
var xray_rim := Color(0, 0, 0, 0)


func make_visual(look: Dictionary) -> CharacterVisual:
	visual = CharacterVisual.new()
	visual.outline_me = wants_outline()
	visual.team_line = self is Hero   # v305: the hero's bright line (character_visual.gd)
	visual.soft_flash = wants_outline() and team == Team.UNDEAD   # the bosses
	visual.foe = team == Team.UNDEAD
	# Version 213 (hardest review fix #10): a hit hero glows red for a moment instead of
	# turning solid white, so the player never loses sight of them in a busy fight.
	visual.hero_flash = team == Team.HERO
	visual.xray = self is Hero   # version 296: seen through whatever hides them
	visual.xray_color = xray_tint
	visual.xray_rim = xray_rim
	add_child(visual)
	if team == Team.UNDEAD and not look.has("sculpt"):
		# Art overhaul: a sculpted body named after the foe's script, if one has been made
		# (art/original/foes/<script name>.glb, foe_sculpt.gd).
		look.sculpt = (get_script() as Script).resource_path.get_file().get_basename()
		# Version 559 (review of 552, art: "a common skeleton of its own per floor"): in the
		# Bone Crypt the minions were the Chained Dead, in hooded burial shrouds. Version 708
		# (fix 5 of the 12-critic review of 686): the warriors and minions of four places rise
		# in a body of that place, bare-skulled (FoeSculpt.floor_body).
		var own := FoeSculpt.floor_body(look.sculpt)
		if own != "":
			look.sculpt = own
			set_meta("floor_body", own)
	visual.build(look)
	if team == Team.UNDEAD:
		_add_blob()
	return visual


## Low graphics has no real shadows, which left skeletons looking as if they floated over the
## floor. A soft dark spot under each one stands in for the shadow there (the hero has its
## own dark disc and ring).
static var _blob_mesh: PlaneMesh
static var _blob_mat: StandardMaterial3D
var _blob: MeshInstance3D

func _add_blob() -> void:
	# (v532, review of 519 fix 5, "the King floats on Low": a boss's shadow is as wide as its
	# body, a third wider than a skeleton's spot)
	var big := self is Enemy and (self as Enemy).is_boss
	_blob = blob_at(self, Vector3(0.0, Room.BLOB_Y + (0.01 if big else 0.0), 0.0), radius * (3.4 if big else 2.6))


## v485 (review of 479, fix 10, "blob shadows on Low"): a soft dark spot of `wide` metres
## under a skeleton or a tall prop, shown while the moon casts no real shadows (Medium and
## Low). It sat at 2.5 cm, under the raised floor tiles of most places, so no still showed
## one; it sits at Room.BLOB_Y now, and a little darker (pillars and cover: Room._apply_low).
static func blob_at(parent: Node3D, at: Vector3, wide: float) -> MeshInstance3D:
	if _blob_mesh == null:
		_blob_mesh = PlaneMesh.new()
		_blob_mesh.size = Vector2(1, 1)
		_blob_mat = StandardMaterial3D.new()
		_blob_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blob_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blob_mat.albedo_texture = blob_tex()
		_blob_mat.albedo_color = Color(0.02, 0.01, 0.03, 0.82)   # (v532: 0.72 hardly showed on dark floors)   # (v503: round and firm-edged, not v498's 0.92 stretched soot)
		_blob_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var b := MeshInstance3D.new()
	b.mesh = _blob_mesh
	b.material_override = _blob_mat
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# v498 (fix 9): stretched out the way the moon's real shadows fall on High, and pushed that
	# way, so Low reads lit by the same light.
	var sd := shadow_dir()
	b.transform = Transform3D(Basis(Vector3.UP, atan2(sd.x, sd.z)) * Basis.from_scale(Vector3(wide, 1.0, wide * 1.2)), at + sd * wide * 0.15)   # (v503: a body's shadow round, under its feet)
	b.visible = Game.graphics_level < 3
	b.add_to_group("blob")
	parent.add_child(b)
	return b


## v498: which way shadows fall along the floor (the moon's light, flattened), for Low's
## stand-in shadows.
static func shadow_dir() -> Vector3:
	var d := Vector3(0.3, 0.0, 0.5)
	if Game._moon != null and is_instance_valid(Game._moon):
		d = -Game._moon.global_basis.z
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.BACK


## A shadow spot's picture: solid dark out to half its radius, then a soft edge (U.soft_circle
## fades from the very middle, so all that showed was a speck hidden under the body).
static var _blob_tex: ImageTexture

static func blob_tex() -> ImageTexture:
	if _blob_tex == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
				var a := pow(clampf((1.0 - d) / 0.5, 0.0, 1.0), 1.4)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_blob_tex = ImageTexture.create_from_image(img)
	return _blob_tex


## Graphics changed: blob shadows show only while the moon casts none.
static func show_blobs(on: bool) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		for b in tree.get_nodes_in_group("blob"):
			(b as Node3D).visible = on


func take_damage(amount: float, direction: Vector3, push: float, crit := false) -> void:
	if not can_be_hit():
		return
	health -= amount
	direction.y = 0.0
	if direction.length_squared() > 0.0001:
		knockback += direction.normalized() * push
		last_blow = direction.normalized()   # (v611: a kill is thrown along it)
	if amount < KILL:
		DamageNumber.hit(self, amount, crit)
	Fx.sparks(center())
	if visual:
		visual.hit()
	_on_damaged()
	if health <= 0.0:
		health = 0.0
		dead = true
		_on_death()
		died.emit(self)


## Returns what was really healed. `show` false: no number (a Mender shows one total).
func heal(amount: float, show := true) -> float:
	if dead:
		return 0.0
	var before := health
	health = minf(max_health, health + amount)
	# Show only what was really healed, and nothing when already full.
	if show and health - before >= 0.5:
		DamageNumber.healed(self, health - before)
	return health - before


func _on_damaged() -> void:
	pass


func _on_death() -> void:
	pass


## Move with the room's collision and bleed off knockback.
func move_by(delta_move: Vector3, delta: float) -> void:
	delta_move += knockback * delta
	knockback = knockback.move_toward(Vector3.ZERO, 40.0 * delta)
	if Room.current:
		global_position = Room.current.resolve_move(global_position, delta_move, radius)
	else:
		global_position += delta_move


## Turn smoothly to face a direction on the floor.
func face(dir: Vector3, sharpness: float, delta: float) -> void:
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return
	var goal := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, goal, 1.0 - exp(-sharpness * delta))


static func nearest(from: Vector3, t: int, max_dist := INF) -> Actor:
	var best: Actor = null
	var best_sq := max_dist * max_dist
	for a in all:
		if a.team != t or not a.can_be_hit():
			continue
		var sq := (a.global_position - from).length_squared()
		if sq < best_sq:
			best_sq = sq
			best = a
	return best


## Hard-pass fix 1b: a box round this body, for Hero to tell whether it may stand between
## the hero and the camera. (From the body's size, not its meshes: a sculpted skeleton's
## mesh box spans metres round it.)
func hide_box() -> AABB:
	var r := radius * 1.25 + 0.25
	var h := center_height * 2.4 + 0.3
	var g := global_position
	return AABB(Vector3(g.x - r, g.y, g.z - r), Vector3(r * 2.0, h, r * 2.0))
