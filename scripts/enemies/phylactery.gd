class_name Phylactery
extends Enemy
## Hard-pass fix 4b, the Lich's own move: its phylactery, the soul gem a lich keeps its life
## in. The Lich drives it into the floor out in the room, and while the gem stands the Lich is
## warded (a violet bubble round it, a beam of soul fire from the gem to it): nothing hurts
## it. The gem pulses out a slow ring of souls every so often, so the way to it is a weave.
## Break the gem and the ward shatters with it, and the Lich reels for a moment.
## (Its skeleton body is never shown: it is only there for the game's own systems.)

const VIOLET := Color(0.78, 0.5, 1.0)
const CORE := Color(0.96, 0.86, 1.0)
## Seconds between its rings of souls, the first ring's delay, and the ring.
const PULSE := 1.9
const FIRST := 1.2
const SOUL_SPEED := 4.2
const SOUL_HIT := 9.0

## The Lich it wards.
var lich: Node3D
var _pulse := FIRST
var _gem: Node3D
var _spin := 0.0
var _shiver := 0.0
var _beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _light: OmniLight3D
var _kept: Array[Node3D] = []   # (its plinth and the runes on the floor: gone with it)
static var _gem_mat: StandardMaterial3D


func _setup() -> void:
	die_sound = "shatter"
	init_health(44.0 if Game.floor_num <= 4 else 56.0)
	move_speed = 0.0
	contact_damage = 0.0
	drop_chance = 0.0
	radius = 0.6
	center_height = 1.15
	knockback_scale = 0.0
	make_visual(bones(Art.SKELETON_MINION, 1.0, VIOLET))
	visual.visible = false
	_build()


func display_name() -> String:
	return "Soul Gem"


func chunk_col() -> Color:
	return VIOLET


func _build() -> void:
	if _gem_mat == null:
		_gem_mat = StandardMaterial3D.new()
		_gem_mat.albedo_color = Color(0.75, 0.5, 1.0)
		_gem_mat.emission_enabled = true
		_gem_mat.emission = Color(0.8, 0.5, 1.0)
		_gem_mat.emission_energy_multiplier = 2.8
		_gem_mat.metallic = 0.3
		_gem_mat.roughness = 0.15
	# A ring of runes burnt into the floor round it, glowing violet.
	_kept.append(U.floor_quad(self, Vector2(2.8, 2.8), U.unlit(Color(VIOLET, 0.6), U.soft_circle()), Vector3(0, 0.04, 0)))
	_kept.append(U.floor_quad(self, Vector2(2.3, 2.3), U.unlit(Color(0.95, 0.8, 1.0, 0.9), U.ring()), Vector3(0, 0.05, 0)))
	# A plinth of black stone, and the gem floating over it: two long points, a white-hot
	# heart, turning slowly.
	var stone := U.mat(Color(0.32, 0.26, 0.4), 0.7)
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.24
	cyl.bottom_radius = 0.38
	cyl.height = 0.34
	cyl.radial_segments = 6
	base.mesh = cyl
	base.material_override = stone
	base.position = Vector3(0, 0.21, 0)
	add_child(base)
	_kept.append(base)
	_gem = Node3D.new()
	_gem.position = Vector3(0, 1.25, 0)
	add_child(_gem)
	var pin := Node3D.new()   # (all of it half again as big: from above it read as a small dark cube)
	pin.scale = Vector3.ONE * 1.5
	_gem.add_child(pin)
	BossBodies._shard(pin, Vector3.ZERO, Vector3(0, 0.95, 0), 0.4, _gem_mat, 5, 0.02)
	BossBodies._shard(pin, Vector3.ZERO, Vector3(0, -0.62, 0), 0.4, _gem_mat, 5, 0.02)
	var heart := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.18
	ball.height = 0.36
	heart.mesh = ball
	heart.material_override = U.unlit(CORE)
	pin.add_child(heart)
	var glow := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.3, 2.3)
	glow.mesh = q
	glow.material_override = U.unlit(Color(VIOLET, 0.6), U.soft_circle(), true)
	_gem.add_child(glow)
	for m: Node in pin.get_children() + _gem.get_children():
		if m is GeometryInstance3D:
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = OmniLight3D.new()
	_light.light_color = VIOLET
	_light.omni_range = 3.2
	_light.light_energy = 1.4
	_light.shadow_enabled = false
	_light.position = Vector3(0, 1.3, 0)
	add_child(_light)
	# The beam of soul fire from the gem to the Lich.
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.albedo_color = Color(0.85, 0.6, 1.0, 0.75)
	_beam = MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.12, 0.12, 1.0)
	_beam.mesh = bx
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.top_level = true
	add_child(_beam)
	# It rises out of the floor.
	_gem.scale = Vector3.ONE * 0.05
	_gem.create_tween().tween_property(_gem, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("crystal_rise", 0.7, 1.2)


func _think(_hero: Hero, delta: float) -> void:
	stand(delta)
	_spin += delta
	_gem.rotation.y = _spin * 1.4
	_gem.position.y = 1.25 + sin(_spin * 2.2) * 0.08
	_shiver = maxf(0.0, _shiver - delta)
	if _shiver > 0.0:   # (hit: it shivers, and shines whiter the closer it is to breaking)
		_gem.position += Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * 0.07 * _shiver / 0.2
	_light.light_energy = 1.2 + 0.4 * sin(_spin * 5.0)
	_pulse -= delta
	if _pulse <= 0.0 and ready_to_fight():
		_pulse = PULSE
		_souls()


func _process(delta: float) -> void:
	super._process(delta)
	_aim_beam()


## The beam runs from the gem to the Lich's chest (it follows a blink).
func _aim_beam() -> void:
	if _beam == null:
		return
	var ok := lich != null and is_instance_valid(lich) and not dead and lich.visible
	if ok and lich is Enemy:
		ok = not (lich as Enemy).dead and (lich as Enemy).visual != null and (lich as Enemy).visual.visible
	_beam.visible = ok
	if not ok:
		return
	var a := global_position + Vector3.UP * 1.25
	var b := (lich as Actor).center() + Vector3.UP * 0.4
	var d := b - a
	if d.length() < 0.3:
		_beam.visible = false
		return
	_beam.global_position = (a + b) * 0.5
	_beam.look_at(b, Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
	_beam.scale = Vector3(1.0 + 0.35 * sin(_spin * 9.0), 1.0 + 0.35 * sin(_spin * 9.0), d.length())


## A slow ring of souls out of the gem.
func _souls() -> void:
	var n := 6 if Game.floor_num <= 4 else 8
	var turn := randf() * TAU
	for i in n:
		var d := Vector3.FORWARD.rotated(Vector3.UP, turn + i * TAU / n)
		Projectile.fire(Team.UNDEAD, global_position + Vector3.UP * 1.1 + d * 0.7, d, SOUL_HIT, SOUL_SPEED, Color(0.85, 0.66, 1.0), 0.32, "Lich", "skull")
	Fx.shockwave(global_position, VIOLET, 2.0, 0.3)
	Sfx.play("cast", 0.4, 1.3)


func _on_damaged() -> void:
	super._on_damaged()
	_shiver = 0.2
	var hurt := 1.0 - clampf(health / max_health, 0.0, 1.0)
	_gem_light(hurt)
	Fx.sparks(global_position + Vector3.UP * 1.3, CORE)
	Sfx.play("clink", 0.4, 1.3 + 0.4 * hurt)


## The more it is hurt the whiter it burns, as if cracking open.
func _gem_light(hurt: float) -> void:
	if _light:
		_light.light_color = VIOLET.lerp(Color.WHITE, hurt * 0.7)
		_light.omni_range = 3.2 + 1.5 * hurt
	for c: Node in _gem.get_children():
		if c is Node3D and c != null:
			(c as Node3D).scale = Vector3.ONE * (1.0 + 0.15 * hurt) * (1.5 if c.get_child_count() > 0 else 1.0)


## Its life is the Lich's: no stepping out from cover, no being shoved, no walking.
func _stuck_watch(_hero: Hero, _delta: float) -> void:
	pass


func _hide_watch(_hero: Hero, _delta: float) -> void:
	pass


func _separate() -> void:
	pass


func _on_death() -> void:
	_crumbling = true   # (it shatters where it stands; no thrown body)
	if _beam:
		_beam.visible = false
	Sfx.play("shatter", 1.0, 1.1)
	Fx._burst(global_position + Vector3.UP * 1.2, 26, Color(0.8, 0.55, 1.0, 0.95), 0.3, 6.0, 0.9, 6.0)
	Fx.magic(global_position + Vector3.UP * 1.2, CORE, 30)
	Fx.shockwave(global_position, VIOLET, 3.2)
	if _gem:
		_gem.visible = false
	if _light:
		_light.visible = false
	for n in _kept:
		if is_instance_valid(n):
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3(0.05, 0.05, 0.05), 0.35).set_delay(0.15)
			tw.tween_callback(n.hide)
	if lich != null and is_instance_valid(lich) and lich.has_method("ward_broken"):
		lich.call("ward_broken")
	super._on_death()
