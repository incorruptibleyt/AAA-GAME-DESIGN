extends Node
## Cinematic shots for the ad. Run: godot -- cinema shot=NAME [t0=SECONDS]
## Builds its own set (a real crypt room plus extra dressing) and plays a scripted timeline:
## camera keys, animation cues, effects. Nothing here touches the shipped game.

var on := false
var shot := "test"
var t0 := 0.0
var w: Node3D
var cam: Camera3D
var t := 0.0
var keys: Array = []      # [time, pos, target, fov]
var cam_fn := Callable()  # optional: func(t) -> [pos, target, fov]
var cues: Array = []      # [time, Callable] sorted
var actors := {}
var shake_amt := 0.0
var _started := false
var crown: Node3D
var eye_light: OmniLight3D
var landed := false
# ---- film look: one full-screen pass for depth of field, soft corner shading and light shafts
var post_on := true
var post_mat: ShaderMaterial
var focus_node: Node3D           # keep this in focus (else the camera target)
var focus_off := Vector3(0, 1.0, 0)
var dof_px := 9.0                # biggest blur radius, in pixels
var dof_clear := 1.2             # metres either side of the focus that stay sharp
var dof_range := 5.0             # metres over which the blur grows to full
var ao_k := 0.55
var rays_at = null               # world position of a bright light source for light shafts
var rays_k := 0.0
var _tg := Vector3.ZERO
var shot_len := 0.0              # stop filming this many seconds into the shot (0 = never)
var sub := 1                    # sub-frames per output frame (4 = motion blur + smooth edges)
var _rd := 1.0 / 30.0
const JIT := [Vector2(-0.375, -0.125), Vector2(0.125, -0.375), Vector2(0.375, 0.125), Vector2(-0.125, 0.375)]
const POST := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, skip_vertex_transform, fog_disabled, shadows_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus = 6.0;
uniform float clear = 1.2;
uniform float range = 5.0;
uniform float max_px = 9.0;
uniform float ao = 0.5;
uniform vec2 light_uv = vec2(0.5, 0.4);
uniform float rays = 0.0;
uniform float mode = 0.0;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float lin(vec2 uv, mat4 inv) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv * vec4(uv * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
	return -v.z / v.w;
}
float coc(float z) { return clamp((abs(z - focus) - clear) / range, 0.0, 1.0); }
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float z = lin(SCREEN_UV, INV_PROJECTION_MATRIX);
	float c = coc(z);
	vec3 acc = texture(screen_tex, SCREEN_UV).rgb; float wsum = 1.0;
	float occ = 0.0;
	float ao_r = clamp(260.0 / max(z, 0.5), 6.0, 60.0);
	for (int i = 1; i <= 20; i++) {
		float fi = float(i);
		float a = fi * 2.39996;
		vec2 dir = vec2(cos(a), sin(a));
		float rr = sqrt(fi / 20.0);
		vec2 uv = SCREEN_UV + dir * rr * max_px * c * px;
		float zs = lin(uv, INV_PROJECTION_MATRIX);
		float wgt = (zs >= z - 0.25) ? 1.0 : coc(zs);
		acc += texture(screen_tex, uv).rgb * wgt; wsum += wgt;
		if (i <= 10) {
			vec2 o = dir * (0.35 + 0.65 * rr) * ao_r * px;
			float za = lin(SCREEN_UV + o, INV_PROJECTION_MATRIX);
			float zb = lin(SCREEN_UV - o, INV_PROJECTION_MATRIX);
			float dd = (z - za) + (z - zb);
			occ += smoothstep(0.03, 0.3, dd) * (1.0 - smoothstep(0.35, 1.2, max(z - za, z - zb)));
		}
	}
	vec3 col = acc / wsum;
	col *= 1.0 - ao * occ / 10.0;
	if (rays > 0.0) {
		vec3 sh = vec3(0.0);
		vec2 d2 = (light_uv - SCREEN_UV);
		float jit = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233)) + TIME * 37.0) * 43758.5453);
		for (int i = 0; i < 32; i++) {
			vec2 uv = SCREEN_UV + d2 * ((float(i) + jit) / 32.0) * 0.92;
			vec3 sm = texture(screen_tex, uv).rgb;
			float l = max(sm.r, max(sm.g, sm.b));
			sh += sm * smoothstep(0.8, 1.0, l);
		}
		col += sh / 32.0 * rays * vec3(1.0, 0.86, 0.62);
	}
	if (mode > 0.5) { col = vec3(c); }
	ALBEDO = col;
}
"""
const JUMP_SPEED := 1.15
const JUMP_T := 0.8

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	on = "cinema" in args
	post_on = not ("nopost" in args)
	for a in args:
		if a.begins_with("shot="): shot = a.substr(5)
		elif a.begins_with("t0="): t0 = float(a.substr(3))
		elif a.begins_with("sub="): sub = int(a.substr(4))
		elif a.begins_with("len="): shot_len = float(a.substr(4))
	if not on: set_process(false); return
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if not on: return
	if not _started:
		if Game.hud == null or not Game.hud.title_visible(): return
		_begin()
		print("[cine] begin at frame %d" % Engine.get_frames_drawn())
		_started = true
		t = t0
		_fire()
		_update_camera()
		return
	var rd := delta / maxf(Engine.time_scale, 0.001)   # camera runs on screen time
	t += rd
	_rd = rd
	if shot_len > 0.0 and t > shot_len:
		print("[cine] end"); get_tree().quit(); return
	_fire()
	_eyes_live()
	_shiver_live()
	_update_camera()

func _fire() -> void:
	while not cues.is_empty() and cues[0][0] <= t:
		var c = cues.pop_front()
		c[1].call()

# ------------------------------------------------------------------ set up

func _begin() -> void:
	Game.process_mode = Node.PROCESS_MODE_DISABLED
	Game.world.visible = false
	if Game.intro and is_instance_valid(Game.intro): Game.intro.queue_free()
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false): n.visible = false
	for n in get_tree().root.get_children():
		if n is CanvasItem: n.visible = false
	get_viewport().disable_3d = false
	AudioServer.set_bus_mute(0, true)
	w = Node3D.new(); w.name = "Cine"; get_tree().root.add_child(w)
	Game.world = w
	cam = Camera3D.new(); cam.near = 0.1; cam.far = 200.0; w.add_child(cam); cam.make_current()
	var env := Game._env
	env.background_color = Color(0.03, 0.02, 0.05)
	env.fog_density = 0.022
	env.fog_light_color = Color(0.09, 0.06, 0.14)
	env.ambient_light_color = Color(0.2, 0.19, 0.34)
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.16
	env.glow_intensity = 0.7
	env.tonemap_exposure = 0.85
	env.glow_bloom = 0.03
	for i in 7: env.set_glow_level(i, [0.0, 0.6, 1.0, 0.5, 0.4, 0.0, 0.0][i])
	call(shot)
	if post_on: _add_post()
	cues.sort_custom(func(a, b): return a[0] < b[0])

func _add_post() -> void:
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2, 2); q.mesh = qm
	q.extra_cull_margin = 16384.0; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	post_mat = ShaderMaterial.new(); var sh := Shader.new(); sh.code = POST; post_mat.shader = sh
	post_mat.render_priority = -128
	if "coc" in OS.get_cmdline_user_args(): post_mat.set_shader_parameter("mode", 1.0)
	q.material_override = post_mat; cam.add_child(q); q.position = Vector3(0, 0, -150.0)

func _update_post() -> void:
	if post_mat == null: return
	var fp: Vector3 = _tg
	if focus_node != null and is_instance_valid(focus_node): fp = focus_node.global_position + focus_off
	post_mat.set_shader_parameter("focus", cam.global_position.distance_to(fp))
	post_mat.set_shader_parameter("clear", dof_clear)
	post_mat.set_shader_parameter("range", dof_range)
	post_mat.set_shader_parameter("max_px", dof_px)
	post_mat.set_shader_parameter("ao", ao_k)
	var rk := 0.0
	if rays_at != null and not cam.is_position_behind(rays_at):
		var sp := cam.unproject_position(rays_at); var vs := get_viewport().get_visible_rect().size
		post_mat.set_shader_parameter("light_uv", Vector2(sp.x / vs.x, sp.y / vs.y)); rk = rays_k
	post_mat.set_shader_parameter("rays", rk)

func room() -> Room:
	var lay: Array = []
	for row in Layouts.BOSS: lay.append(String(row).replace("K", ".").replace("#", "."))
	return Room.build(w, lay, "cine")

func light_omni(pos: Vector3, col: Color, energy: float, rng: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = pos; l.light_color = col; l.light_energy = energy
	l.omni_range = rng; l.shadow_enabled = shadow; w.add_child(l); return l

func light_spot(pos: Vector3, target: Vector3, col: Color, energy: float, angle := 30.0, rng := 20.0, shadow := true) -> SpotLight3D:
	var l := SpotLight3D.new(); w.add_child(l); l.position = pos; l.look_at(target)
	l.light_color = col; l.light_energy = energy; l.spot_angle = angle; l.spot_range = rng
	l.shadow_enabled = shadow; return l

func sun(rot: Vector3, col: Color, energy: float) -> DirectionalLight3D:
	var l := DirectionalLight3D.new(); l.rotation_degrees = rot; l.light_color = col
	l.light_energy = energy; l.shadow_enabled = true; l.directional_shadow_max_distance = 40.0
	w.add_child(l); return l

func hero(id: String, pos: Vector3, face_deg := 0.0) -> CharacterVisual:
	var def: Dictionary = {}
	for d in Heroes.LIST:
		if d.get("id", "") == id: def = d
	var v := CharacterVisual.new(); w.add_child(v); v.build(Heroes.look(def, true))
	v.position = pos; v.rotation_degrees.y = face_deg
	actors[id] = v; return v

## Yaw (degrees) that makes a character standing at `from` look at `to`.
func face(from: Vector3, to := Vector3.ZERO) -> float:
	var d := to - from
	return rad_to_deg(atan2(-d.x, -d.z))

func skel(key: String, pos: Vector3, face_deg := 0.0, height := 2.0, extra := {}) -> CharacterVisual:
	var look := Enemy.bones(key, height, extra.get("eyes", Color(0.4, 0.9, 1.0)))
	# the game's sculpted skeletons (art overhaul): a KayKit key maps to its sculpt, as Actor does by script name
	var sid := key.to_lower()
	var sculpt_sid := ""
	if sid == "skeleton_minion" and FoeSculpt.has(minion_sculpt): sid = minion_sculpt
	if FoeSculpt.has(sid) and not extra.has("sculpt"):
		sculpt_sid = sid
		look["sculpt"] = sid     # the game's sculpted body (it borrows the KayKit animations, v561)
	look.merge(extra, true)
	var v := CharacterVisual.new(); w.add_child(v); v.build(look)
	v.set_meta("sculpt_id", sculpt_sid)
	# (Version 567 re-rigged the sculpts to face the hero with the animations: turn_sculpt is no longer needed)
	v.position = pos; v.rotation_degrees.y = face_deg
	v.set_meta("key", key); v.set_meta("h", height)
	return v

func minion(pos: Vector3, face_deg := 0.0, height := 1.9) -> CharacterVisual:
	return skel(Art.SKELETON_MINION, pos, face_deg, height, {"weapon": "Skeleton_Blade"})

func king(pos: Vector3, face_deg := 180.0, with_crown := true) -> CharacterVisual:
	var v := skel(Art.SKELETON_WARRIOR, pos, face_deg, 4.0, {"eyes": Color(1.0, 0.25, 0.15), "crown": with_crown, "horns": true,
		"weapon": "Skeleton_Axe", "offhand": "Skeleton_Shield_Large_A"})
	actors["king"] = v
	return v

## A loose crown (the same shape the game puts on the King), on the King's head bone.
func loose_crown(v: CharacterVisual, y := 1.25, sz := 0.6, tall := 1.0) -> Node3D:
	var skel3 := Art._find_skeleton(v._model)
	var att := BoneAttachment3D.new(); skel3.add_child(att); att.bone_name = "head"
	var c := Node3D.new(); att.add_child(c); c.position = Vector3(0, y, 0)
	CharacterVisual._boss_crown(c, sz, 0.0, tall)    # the very crown the game puts on the King (v219)
	return c

## Eyes that can act. One look everywhere (the same white-hot glow as the eyes in the opening):
## a bright eye with a soft halo. They never go black: to "close" they squeeze to a glowing slit.
var live_eyes: Array = []
func eye_rig(v: CharacterVisual, col := Color(0.45, 0.95, 1.0), boost := 2.2, size := 1.0, fwd := 0.0, halo := 1.6) -> Dictionary:
	var sk := Art._find_skeleton(v._model)
	var att := BoneAttachment3D.new(); sk.add_child(att); att.bone_name = "head"
	var dark := StandardMaterial3D.new(); dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dark.albedo_color = Color(0.03, 0.02, 0.03)
	var lidm := StandardMaterial3D.new(); lidm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lidm.albedo_color = Color(col.r * 0.13, col.g * 0.13, col.b * 0.15)
	var orb := StandardMaterial3D.new(); orb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; orb.albedo_color = col * boost
	var backm := StandardMaterial3D.new(); backm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; backm.albedo_color = Color(col.r * 0.42, col.g * 0.42, col.b * 0.45)
	var hm := U.unlit(col * halo, U.soft_circle(), true); hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var r := {"glow": [], "lid": [], "halo": [], "brow": [], "home": [], "hs": Vector3.ONE, "amp": 0.0, "ph": randf() * 6.0}
	for side in [-1.0, 1.0]:
		var c := Vector3(side * 0.152, 0.44, 0.36 + fwd)
		var g := U.sphere(att, 0.075 * size, orb, c); g.scale = Vector3(1, 1, 0.4)
		var bk := U.sphere(att, 0.1, backm, Vector3(side * 0.152, 0.44, 0.318 + fwd)); bk.scale = Vector3(1, 1, 0.4); bk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.44, 0.44) * size; q.mesh = qm
		q.material_override = hm; q.position = c + Vector3(0, 0, 0.025); att.add_child(q)
		var lid := U.sphere(att, 0.095, lidm, Vector3(side * 0.152, 0.44, 0.335 + fwd)); lid.scale = Vector3(1, 1, 0.45); lid.visible = false
		var brow := U.box(att, Vector3(0.23, 0.085, 0.12), dark, Vector3(side * 0.152, 0.522, 0.35 + fwd)); brow.rotation_degrees.z = side * 24.0; brow.visible = false
		for n in [g, q, lid, brow]: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.glow.append(g); r.halo.append(q); r.lid.append(lid); r.brow.append(brow); r.home.append(c)
	live_eyes.append(r)
	return r

const EYE_MODES := {
	"normal": [Vector3(1, 1, 0.4), Vector3(1, 1, 1)],
	"wide": [Vector3(1.22, 1.22, 0.4), Vector3(1.2, 1.2, 1)],
	"huge": [Vector3(1.42, 1.42, 0.4), Vector3(1.4, 1.4, 1)],
	"narrow": [Vector3(1.1, 0.62, 0.4), Vector3(1.15, 0.8, 1)],
	"angry": [Vector3(1.1, 0.85, 0.4), Vector3(1.1, 1.1, 1)],
	"squint": [Vector3(1.2, 0.3, 0.4), Vector3(1.15, 0.5, 1)],
	"sleepy": [Vector3(1.0, 0.4, 0.4), Vector3(0.7, 0.7, 1)],
}
## Change the expression; with dur > 0 the eyes grow or shrink smoothly.
func eyes(r: Dictionary, mode: String, dur := 0.0) -> void:
	if mode == "shut": mode = "squint"
	var m: Array = EYE_MODES[mode]
	for i in 2:
		var g: Node3D = r.glow[i]
		r.lid[i].visible = mode == "squint"; r.brow[i].visible = mode == "angry"
		if dur <= 0.0: g.scale = m[0]
		else:
			var tw: Tween = g.create_tween(); tw.tween_property(g, "scale", m[0], dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if dur <= 0.0: r.hs = m[1]
	else:
		var from: Vector3 = r.hs
		var tw2: Tween = (r.glow[0] as Node3D).create_tween()
		tw2.tween_method(func(k: float): r.hs = from.lerp(m[1], k), 0.0, 1.0, dur)

## Slide the eyes inside their sockets (x = to the character's left, y = up), so they look somewhere.
func eye_look(r: Dictionary, off: Vector2, dur := 0.12) -> void:
	for i in 2:
		var c: Vector3 = r.home[i] + Vector3(off.x, off.y, 0)
		var tw: Tween = (r.glow[i] as Node3D).create_tween().set_parallel(true)
		tw.tween_property(r.glow[i], "position", c, dur).set_trans(Tween.TRANS_SINE)
		tw.tween_property(r.halo[i], "position", c + Vector3(0, 0, 0.025), dur).set_trans(Tween.TRANS_SINE)

## A flare of the glow (for a shock or a roar) that settles back.
func eye_flare(r: Dictionary, k := 1.8, dur := 0.35) -> void:
	var tw: Tween = (r.glow[0] as Node3D).create_tween()
	tw.tween_method(func(x: float): r["fl"] = x, k, 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _eyes_live() -> void:
	for r in live_eyes:
		var wob: float = 1.0 + r.amp * (0.6 * sin(t * 9.0 + r.ph) + 0.4 * sin(t * 23.0 + r.ph * 2.0))
		wob *= float(r.get("fl", 1.0))
		for q in r.halo:
			if is_instance_valid(q): (q as Node3D).scale = r.hs * wob

func blink(r: Dictionary, time: float, dur := 0.12, back := "normal") -> void:
	at(time, func(): eyes(r, "squint"))
	at(time + dur, func(): eyes(r, back, 0.1))

## A quick squash on landing that springs back (the whole character, on top of its own animation).
func squash(v: Node3D, amount := 0.16) -> void:
	var tw := v.create_tween()
	tw.tween_property(v, "scale", Vector3(1.0 + amount, 1.0 - amount, 1.0 + amount), 0.06)
	tw.tween_property(v, "scale", Vector3(1.0 - amount * 0.35, 1.0 + amount * 0.4, 1.0 - amount * 0.35), 0.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(v, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_SINE)

func prop(name: String, pos: Vector3, height: float, rot_deg := 0.0) -> Node3D:
	var sc := Art.get_model(name)
	if sc == null: push_warning("no prop " + name); return null
	var n := Art.place_prop(sc, w, height); n.position += pos; n.rotation_degrees.y = rot_deg
	return n

func torch(pos: Vector3, rot_deg: float, energy := 2.2) -> void:
	prop("torch_mounted", pos, 1.1, rot_deg)
	var fwd := Vector3(sin(deg_to_rad(rot_deg)), 0, cos(deg_to_rad(rot_deg)))
	var fl := Fx.flame(w, Vector2(0.55, 0.9), pos + Vector3(0, 1.25, 0) + fwd * 0.22)
	var l := light_omni(pos + Vector3(0, 1.4, 0) + fwd * 0.5, Color(1.0, 0.55, 0.25), energy, 7.0)
	l.set_meta("base", energy)

func throne(pos: Vector3) -> Node3D:
	var th := Node3D.new(); w.add_child(th); th.position = pos
	var stone := U.mat(Color(0.2, 0.16, 0.25), 0.9)
	var dark := U.mat(Color(0.12, 0.1, 0.16), 0.9)
	var gold := U.mat(Color(0.95, 0.7, 0.28), 0.35, 0.15)
	var red := U.mat(Color(0.36, 0.04, 0.07), 0.9)
	U.box(th, Vector3(4.4, 0.5, 3.4), stone, Vector3(0, 0.25, 0.2))        # dais
	U.box(th, Vector3(4.6, 0.1, 3.6), gold, Vector3(0, 0.5, 0.2))
	U.box(th, Vector3(3.6, 0.25, 0.8), dark, Vector3(0, 0.12, 2.2))        # step
	U.box(th, Vector3(2.4, 1.0, 1.6), dark, Vector3(0, 1.0, -0.3))         # seat
	U.box(th, Vector3(2.1, 0.14, 1.4), red, Vector3(0, 1.55, -0.25))
	U.box(th, Vector3(2.8, 5.2, 0.6), dark, Vector3(0, 3.1, -1.2))         # back
	U.box(th, Vector3(1.9, 4.0, 0.1), red, Vector3(0, 3.3, -0.88))
	U.box(th, Vector3(3.1, 0.3, 0.8), gold, Vector3(0, 5.75, -1.2))
	for x in [-1.3, 1.3]:
		U.box(th, Vector3(0.45, 0.7, 1.6), dark, Vector3(x, 1.6, -0.3))     # arms
		U.box(th, Vector3(0.52, 0.1, 1.7), gold, Vector3(x, 1.98, -0.3))
		U.sphere(th, 0.3, gold, Vector3(x * 1.05, 6.1, -1.2))
	for x in [-1.9, 1.9]:
		var c := prop("candle_triple", pos + Vector3(x, 0.5, 1.6), 0.8)
		Fx.flame(w, Vector2(0.18, 0.3), pos + Vector3(x, 1.38, 1.6))
		light_omni(pos + Vector3(x, 1.6, 1.9), Color(1.0, 0.6, 0.3), 1.2, 4.0)
	return th

## The crypt set around the room: tall walls so low cameras never see empty space,
## pillars with torches, banners, a red carpet, and the bright entry gate at the near end.
func dress(entry_glow := 0.0) -> void:
	room()
	for y in [0.0, 6.4]:
		for x in [-3.2, 3.2]:
			prop("wall", Vector3(x, y, -11.2), 6.4)
			prop("wall", Vector3(x, y, 11.4), 6.4, 180)
		for z in [-8.0, -1.6, 4.8, 9.8]:
			prop("wall", Vector3(-7.0, y, z), 6.4, 90)
			prop("wall", Vector3(7.0, y, z), 6.4, -90)
	U.box(w, Vector3(16, 0.4, 24), U.mat(Color(0.03, 0.025, 0.05), 1.0), Vector3(0, 12.9, 0))   # ceiling
	U.box(w, Vector3(3.0, 2.6, 1.2), U.mat(Color(0.15, 0.12, 0.2)), Vector3(0, 5.1, 11.4))   # lintel over the gate
	for p in [Vector3(-4.3, 0, -8.6), Vector3(4.3, 0, -8.6), Vector3(-4.8, 0, -2.4), Vector3(4.8, 0, -2.4), Vector3(-4.8, 0, 3.8), Vector3(4.8, 0, 3.8)]:
		prop("pillar_decorated", p, 6.2)
		torch(p + Vector3(-signf(p.x) * 0.95, 1.4, 0), -signf(p.x) * 90.0, 1.8)
	for x in [-3.0, 3.0]:
		U.box(w, Vector3(1.3, 6.0, 0.08), U.mat(Color(0.26, 0.03, 0.06), 0.95), Vector3(x, 4.2, -10.35))   # drapes
		U.box(w, Vector3(1.5, 0.18, 0.14), U.mat(Color(0.85, 0.62, 0.25), 0.4), Vector3(x, 7.25, -10.33))
	var carpet := U.mat(Color(0.2, 0.025, 0.045), 0.95)
	U.box(w, Vector3(2.4, 0.03, 15.0), carpet, Vector3(0, 0.015, 1.4))
	U.box(w, Vector3(2.7, 0.025, 15.0), U.mat(Color(0.8, 0.6, 0.25), 0.4), Vector3(0, 0.01, 1.4))
	if entry_glow > 0.0:
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2.8, 4.0); q.mesh = qm
		q.material_override = U.unlit(Color(1.0, 0.8, 0.5) * 1.6)
		q.position = Vector3(0, 2.0, 10.5); q.rotation_degrees.y = 180; w.add_child(q)
		var st := U.mat(Color(0.1, 0.08, 0.14), 0.9)
		for x in [-1.7, 1.7]: U.box(w, Vector3(0.7, 4.6, 0.5), st, Vector3(x, 2.3, 10.4))
		U.box(w, Vector3(4.4, 0.8, 0.6), st, Vector3(0, 4.6, 10.4))
		U.box(w, Vector3(4.6, 0.14, 0.7), U.mat(Color(0.85, 0.62, 0.25), 0.4), Vector3(0, 5.05, 10.4))
		light_spot(Vector3(0, 3.2, 10.2), Vector3(0, 0.6, 3.0), Color(1.0, 0.72, 0.42), entry_glow, 42, 16)
	Fx.ambience(w, 6.0, 10.0, 60)

# ------------------------------------------------------------------ timeline

func key(time: float, pos: Vector3, target: Vector3, fov := 40.0) -> void:
	keys.append([time, pos, target, fov])

var cue_shift := 0.0     # start the whole shot (cues and camera) this much later
func at(time: float, f: Callable) -> void:
	cues.append([time + cue_shift, f])

func anim(v: CharacterVisual, n: String, speed := 1.0) -> void:
	if not v.play_named(n): push_warning("no anim " + n)
	if v._anim: v._anim.speed_scale = speed

func loop(v: CharacterVisual, n: String, speed := 1.0) -> void:
	if v._anim and v._anim.has_animation(n):
		v._anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		v._anim.play(n, 0.15)
		v._anim.speed_scale = speed
		v._anim_names["idle"] = n   # stay in it after one-shots

func hold(v: CharacterVisual, n: String) -> void:
	# play once and freeze on the last frame (no return to idle)
	if v._anim and v._anim.has_animation(n):
		v._anim.get_animation(n).loop_mode = Animation.LOOP_NONE
		v._held = true
		v._anim.play(n, 0.1)

## Ground a 2.0 m Skeleton Minion really covers per second in each cycle (measured with dbg_speed:
## the mean speed of a planted foot). Moving a character faster or slower than its legs makes the
## feet slide, and it reads as walking on the spot or backwards.
const RUN_SPD := 2.75
const WALK_SPD := 0.72
func gait(v: Node3D) -> float:
	var f := float(v.get_meta("h", 2.0)) / 2.0
	var k: String = v.get_meta("key", "")
	if k == Art.SKELETON_WARRIOR: f *= 0.84
	elif k == Art.SKELETON_ROGUE: f *= 0.94
	return f

## Walk or run to a spot, facing it, with the legs matched to the ground covered. Returns the seconds it takes.
func go(v: CharacterVisual, to: Vector3, speed := 2.6, then := "Idle_Combat") -> float:
	var d := v.position.distance_to(to)
	if d < 0.05: return 0.0
	var run := speed > 1.5
	var nat := (RUN_SPD if run else WALK_SPD) * gait(v)
	var sc := clampf(speed / nat, 0.7, 1.5)
	var dur := d / (nat * sc)
	v.rotation_degrees.y = face(v.position, to)
	loop(v, "Running_A" if run else "Walking_A", sc)
	v.set_meta("go", true)
	var tw := v.create_tween(); tw.tween_property(v, "position", to, dur)
	if then != "": tw.tween_callback(func(): loop(v, then, 1.0))
	v.set_meta("tw", tw)
	return dur

func move(v: Node3D, to: Vector3, dur: float, trans := Tween.TRANS_SINE, ease := Tween.EASE_IN_OUT) -> void:
	var tw := v.create_tween(); tw.tween_property(v, "position", to, dur).set_trans(trans).set_ease(ease)

func turn(v: Node3D, deg: float, dur: float) -> void:
	var tw := v.create_tween(); tw.tween_property(v, "rotation_degrees:y", deg, dur).set_trans(Tween.TRANS_SINE)

func fling(v: CharacterVisual, dir: Vector3, dist: float, up: float, dur: float, spin := 0.0) -> void:
	if v.has_meta("tw"): (v.get_meta("tw") as Tween).kill()
	hold(v, "Death_A")
	var start := v.position; var end := start + dir.normalized() * dist
	var tw := v.create_tween()
	tw.tween_method(func(k: float):
		v.position = start.lerp(end, k) + Vector3.UP * up * 4.0 * k * (1.0 - k)
		v.rotation_degrees.x = spin * k, 0.0, 1.0, dur)
	Fx._burst(start + Vector3.UP * 0.9, 14, Color(0.95, 0.92, 0.82), 0.2, 5.0, 0.7, 2.0, false, "dot")

func boom(pos: Vector3, col: Color, size := 1.0) -> void:
	Fx.impact(pos + Vector3.UP * 0.8, col, 3.0 * size)
	Fx.shockwave(pos + Vector3.UP * 0.05, col, 5.0 * size)
	Fx.dust(pos, 26)
	Fx.sparks(pos + Vector3.UP * 0.5, col)
	var l := light_omni(pos + Vector3.UP * 1.2, col, 9.0 * size, 9.0)
	var tw := l.create_tween(); tw.tween_property(l, "light_energy", 0.0, 0.45); tw.tween_callback(l.queue_free)

func slow(k: float) -> void:
	Engine.time_scale = k

func shake(a: float) -> void:
	shake_amt = maxf(shake_amt, a)

func _update_camera() -> void:
	var p: Vector3; var tg: Vector3; var fov: float
	if cam_fn.is_valid():
		var r: Array = cam_fn.call(t - cue_shift); p = r[0]; tg = r[1]; fov = r[2]
	elif not keys.is_empty():
		var a = keys[0]; var b = keys[0]
		for i in keys.size():
			if keys[i][0] <= t - cue_shift: a = keys[i]; b = keys[min(i + 1, keys.size() - 1)]
		var k := 0.0
		if b[0] > a[0]: k = clampf((t - cue_shift - a[0]) / (b[0] - a[0]), 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		p = a[1].lerp(b[1], k); tg = a[2].lerp(b[2], k); fov = lerpf(a[3], b[3], k)
	else:
		return
	cam.fov = fov
	shake_amt = move_toward(shake_amt, 0.0, _rd * 2.2)
	var s := Vector3(sin(t * 83.0), cos(t * 71.0), sin(t * 57.0)) * shake_amt * 0.1
	cam.position = p + s
	cam.look_at(tg + s * 0.6)
	_tg = tg
	if sub > 1:
		var j: Vector2 = JIT[Engine.get_frames_drawn() % 4]
		var pa := deg_to_rad(cam.fov) / 1920.0
		cam.rotate_object_local(Vector3.UP, -j.x * pa)
		cam.rotate_object_local(Vector3.RIGHT, j.y * pa)
	_update_post()

# ------------------------------------------------------------------ shots

func lights_throne() -> void:
	light_spot(Vector3(0, 9, -1.5), Vector3(0, 2.5, -7.4), Color(1.0, 0.78, 0.55), 3.2, 30, 22)
	light_omni(Vector3(0, 4.5, -10.2), Color(0.55, 0.3, 1.0), 5.0, 8)       # purple rim behind the throne
	sun(Vector3(-50, 25, 0), Color(0.5, 0.55, 0.95), 0.35)

func seat_king(with_crown := true) -> CharacterVisual:
	throne(Vector3(0, 0, -7.6))
	var k := king(Vector3(0, 0.55, -7.75), 180, with_crown)
	loop(k, "Sit_Chair_Idle")
	eye_light = light_omni(Vector3(0, 4.0, -6.9), Color(1.0, 0.2, 0.1), 1.0, 3.0)
	return k

func throne_shot() -> void:
	dress()
	var kk := seat_king()
	var ke := eye_rig(kk)
	blink(ke, 0.55, 0.16)
	focus_node = kk; focus_off = Vector3(0, 2.6, 0); dof_px = 9.0; dof_clear = 1.5; dof_range = 5.0
	lights_throne()
	var g1 := minion(Vector3(-2.7, 0, -5.4), 160); loop(g1, "Idle_B", 0.8)
	var g2 := skel(Art.SKELETON_WARRIOR, Vector3(2.7, 0, -5.4), 200, 2.1, {"weapon": "Skeleton_Axe"}); loop(g2, "Idle", 0.9)
	# a quick, confident push up the carpet to the King: the picture is moving from the first frame
	cam_fn = func(tt: float) -> Array:
		var k := clampf(tt / 1.8, 0.0, 1.0); k = 1.0 - pow(1.0 - k, 2.2)
		return [Vector3(0.25, 0.5, 4.4).lerp(Vector3(0.0, 1.3, 0.2), k), Vector3(0, 2.8, -7.5).lerp(Vector3(0, 3.5, -7.5), k), lerpf(42.0, 35.0, k)]

func guard() -> void:
	dress()
	seat_king()
	lights_throne()
	var g := minion(Vector3(-2.7, 0, -5.4), 150); loop(g, "Idle_B", 0.9)
	actors["g"] = g
	var ge := eye_rig(g)
	eyes(ge, "sleepy")
	focus_node = g; focus_off = Vector3(0, 1.3, 0); dof_px = 13.0; dof_clear = 0.9; dof_range = 4.0
	light_omni(Vector3(-1.4, 2.0, -3.6), Color(1.0, 0.7, 0.5), 0.9, 5)     # face light
	key(0.0, Vector3(-0.9, 1.15, -1.3), Vector3(-2.6, 1.3, -5.4), 34)
	key(2.0, Vector3(-1.1, 1.15, -1.8), Vector3(-2.6, 1.35, -5.4), 30)
	at(1.0, func():
		shake(1.6)
		eyes(ge, "wide")
		anim(g, "Jump_Full_Short", 1.3)
		turn(g, 200, 0.2)
		Fx.dust(Vector3(-2.7, 3.0, -5.0), 30)
		Fx.dust(Vector3(-1.5, 3.2, -4.5), 30))

func heroes() -> void:
	dress(7.0)
	light_spot(Vector3(0.5, 4.5, 0.5), Vector3(0, 1.2, 6.0), Color(0.75, 0.8, 1.0), 2.6, 40, 14, false)   # cool front fill
	light_omni(Vector3(0, 3.4, 9.0), Color(1.0, 0.7, 0.4), 3.0, 7.0)                                 # warm rim behind them
	sun(Vector3(-35, 160, 0), Color(1.0, 0.8, 0.6), 0.35)
	var ps := {"knight": Vector3(-0.52, 0, 0), "barbarian": Vector3(0.52, 0, 0.15), "mage": Vector3(-1.25, 0, 0.62), "rogue": Vector3(1.25, 0, 0.7)}
	for id in ps:
		var p0: Vector3 = ps[id] + Vector3(0, 0, 7.4)
		var h := hero(id, p0, 0)
		h.rim_boost(0.4)   # the coloured edge glow reads as a harsh outline against the bright gate
		loop(h, "Walking_A", 0.95)
		move(h, p0 + Vector3(0, 0, -2.4), 1.75, Tween.TRANS_LINEAR)
	slow(0.45)
	focus_node = actors["knight"]; focus_off = Vector3(0, 1.2, 0); dof_px = 8.0; dof_clear = 1.7; dof_range = 5.0
	rays_at = Vector3(0, 2.4, 10.5); rays_k = 1.3
	# starts down at their boots in the doorway, then cranes up and pulls back to reveal all four
	key(0.0, Vector3(0, 0.26, 5.5), Vector3(0, 0.5, 7.4), 50)
	key(2.2, Vector3(0, 0.7, -0.4), Vector3(0, 1.95, 6.0), 53)
	key(4.2, Vector3(0, 0.75, -1.15), Vector3(0, 1.95, 5.0), 54)

func rise() -> void:
	dress()
	var k := seat_king()
	lights_throne()
	light_omni(Vector3(0, 2.0, -3.6), Color(1.0, 0.4, 0.25), 2.2, 7)
	light_spot(Vector3(0.5, 7.5, 2.0), Vector3(0, 2.0, -4.6), Color(1.0, 0.8, 0.6), 2.6, 30, 18)   # he lands in his own light
	light_omni(Vector3(0.6, 1.4, -0.8), Color(1.0, 0.62, 0.45), 2.6, 7.5)                          # fill, so his face is never black
	var ke := eye_rig(k)
	focus_node = k; focus_off = Vector3(0, 2.4, 0); dof_px = 9.0; dof_clear = 1.6; dof_range = 5.0
	at(0.6, func(): eyes(ke, "angry"))
	at(0.6 + JUMP_T, func(): eyes(ke, "wide"); squash(k, 0.12))
	at(0.6 + JUMP_T + 0.5, func(): eyes(ke, "angry"))
	at(0.1, func():
		hold(k, "Sit_Chair_StandUp"); k._anim.speed_scale = 1.6
		move(k, Vector3(0, 0.5, -7.0), 0.45))
	at(0.6, func():
		# he leaps off the throne at us, axe first
		hold(k, "1H_Melee_Attack_Jump_Chop"); k._anim.speed_scale = JUMP_SPEED
		var tw := k.create_tween()
		tw.tween_method(func(kk: float):
			k.position = Vector3(0, 0.5 * (1.0 - kk) + 1.5 * 4.0 * kk * (1.0 - kk), lerpf(-7.0, -4.7, kk)), 0.0, 1.0, JUMP_T)
		var tw2 := eye_light.create_tween(); tw2.set_parallel(true)
		tw2.tween_property(eye_light, "light_energy", 5.0, 0.4)
		tw2.tween_property(eye_light, "position", Vector3(0, 3.6, -3.8), JUMP_T))
	at(0.6 + JUMP_T, func():
		shake(2.2)
		Fx.shockwave(Vector3(0, 0.05, -4.6), Color(1.0, 0.35, 0.2), 4.2)
		slow(0.3))
	at(0.6 + JUMP_T + 0.02, func(): Fx.dust(Vector3(0, 0, -5.6), 22))
	key(0.0, Vector3(0, 0.5, 2.2), Vector3(0, 2.6, -7.4), 40)
	key(0.6, Vector3(0, 0.5, 2.0), Vector3(0, 2.8, -7.2), 40)
	key(0.6 + JUMP_T, Vector3(0, 0.45, 3.1), Vector3(0, 2.2, -4.7), 44)
	key(3.2, Vector3(0, 0.45, 2.8), Vector3(0, 2.3, -4.7), 42)

func spin() -> void:
	dress()
	light_spot(Vector3(2, 8, -4), Vector3(0, 1, 0), Color(1.0, 0.85, 0.65), 3.0, 35, 20)
	sun(Vector3(-50, 30, 0), Color(0.55, 0.6, 1.0), 0.4)
	var b := hero("barbarian", Vector3(0, 0, 0), 0)
	var ms := []
	# the ring is open on the camera side, so nothing stands between us and Bjorn
	for p in [Vector3(-1.45, 0, 0.25), Vector3(1.45, 0, 0.3), Vector3(-0.95, 0, 1.45), Vector3(0.95, 0, 1.5), Vector3(0.0, 0, 2.0)]:
		var m := minion(p, rad_to_deg(atan2(p.x, p.z)), 1.8)
		loop(m, "Idle_Combat"); ms.append(m)
	slow(0.7)
	at(0.05, func(): anim(b, "2H_Melee_Attack_Spinning", 1.0))
	at(0.45, func():
		shake(0.9)
		Fx.shockwave(Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.3), 4.0)
		for m in ms: fling(m, m.position, 3.2, 1.3, 0.7, -300))
	cam_fn = func(tt: float) -> Array:
		var a2 := lerpf(0.28, -0.22, tt / 1.4)
		return [Vector3(sin(a2) * 5.2, 3.5, -cos(a2) * 5.2), Vector3(0, 0.95, 0.35), 50.0]
	focus_node = b; focus_off = Vector3(0, 1.0, 0); dof_px = 7.0; dof_clear = 1.6; dof_range = 6.0

func meteor() -> void:
	dress()
	light_spot(Vector3(-1.5, 6.5, 7), Vector3(-0.4, 1.3, 2.0), Color(0.85, 0.8, 1.0), 2.8, 34, 20)
	light_omni(Vector3(0.3, 1.4, 4.2), Color(0.8, 0.6, 1.0), 1.6, 5)        # soft purple on her face
	sun(Vector3(-50, 200, 0), Color(0.55, 0.6, 1.0), 0.4)
	# Quill faces us and calls it down; the meteor lands on the pack behind her
	var q := hero("mage", Vector3(-0.55, 0, 2.0), 165)
	var hit := Vector3(0.75, 0, -2.0)
	var ms := []
	for p in [Vector3(-0.2, 0, 0.6), Vector3(0.9, 0, 0.3), Vector3(0.1, 0, -0.5), Vector3(-0.9, 0, -0.6), Vector3(1.2, 0, -0.8)]:
		var m := minion(hit + p, 180, 1.8); loop(m, "Walking_B"); move(m, hit + p + Vector3(0, 0, 0.5), 1.0); ms.append(m)
	at(0.0, func():
		anim(q, "Spellcast_Raise", 1.0)
		Fx.magic(Vector3(-0.55, 2.5, 2.0), Color(0.75, 0.45, 1.0), 30))
	var rock := Node3D.new(); w.add_child(rock)
	U.sphere(rock, 0.6, U.mat(Color(1.0, 0.45, 0.1), 0.5, 3.0))
	Fx.flame(rock, Vector2(1.5, 2.8), Vector3(0, 0.9, 0))
	var rl := OmniLight3D.new(); rl.light_color = Color(1.0, 0.5, 0.2); rl.light_energy = 4.0; rl.omni_range = 8; rock.add_child(rl)
	rock.position = hit + Vector3(1.6, 13, -2.0); rock.visible = false
	at(0.3, func():
		rock.visible = true
		var tw := rock.create_tween(); tw.tween_property(rock, "position", hit + Vector3(0, 0.3, 0), 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD))
	at(0.72, func():
		rock.visible = false
		boom(hit, Color(1.0, 0.55, 0.2), 1.5)
		shake(1.6)
		for m in ms: fling(m, Vector3((m.position.x - hit.x) * 1.6 + 0.3, 0, -1.0), 3.6, 2.4, 0.8, -260))
	key(0.0, Vector3(-0.05, 1.15, 5.7), Vector3(0.1, 1.9, -1.0), 47)
	key(1.4, Vector3(0.05, 1.1, 6.0), Vector3(0.15, 1.8, -1.0), 47)
	focus_node = q; focus_off = Vector3(0, 1.2, 0); dof_px = 7.0; dof_clear = 1.3; dof_range = 9.0

func dodge() -> void:
	dress()
	light_spot(Vector3(2.5, 7, 6), Vector3(0, 1.2, 0.8), Color(1.0, 0.86, 0.68), 3.0, 40, 20)
	light_omni(Vector3(-2.5, 3.0, -4.5), Color(1.0, 0.3, 0.2), 2.5, 7)      # red menace behind the King
	light_omni(Vector3(0.4, 1.3, 3.4), Color(0.6, 0.78, 1.0), 1.6, 5)        # cool light on Wren's face
	sun(Vector3(-50, 200, 0), Color(0.55, 0.6, 1.0), 0.45)
	var k := king(Vector3(-0.5, 0, -2.3), 180)
	# Wren faces us with the King behind her, so we see her face as she slips the axe
	var r := hero("rogue", Vector3(-0.7, 0, 0.6), 165)
	loop(k, "Idle_Combat")
	loop(r, "Idle")
	at(0.0, func(): anim(k, "1H_Melee_Attack_Chop", 1.0))
	at(0.25, func(): slow(0.3))
	at(0.3, func():
		anim(r, "Dodge_Left", 1.0)
		move(r, Vector3(0.15, 0, 1.0), 0.36)
		Fx.dust(Vector3(-0.7, 0, 0.6), 10))
	at(1.15, func():
		slow(1.0); shake(1.5)
		boom(Vector3(-0.7, 0, 0.2), Color(1.0, 0.6, 0.3), 0.8))
	key(0.0, Vector3(0.3, 1.25, 5.3), Vector3(-0.1, 1.75, -1.0), 50)
	key(1.6, Vector3(0.45, 1.2, 5.6), Vector3(0.0, 1.7, -1.0), 50)
	focus_node = r; focus_off = Vector3(0, 1.1, 0); dof_px = 8.0; dof_clear = 1.3; dof_range = 11.0

func slam() -> void:
	dress()
	light_spot(Vector3(1.5, 7, 5), Vector3(0, 1, 0), Color(1.0, 0.85, 0.65), 3.0, 35, 20)
	light_omni(Vector3(0, 2.5, -3.0), Color(0.5, 0.55, 1.0), 2.5, 7)
	sun(Vector3(-50, 200, 0), Color(0.55, 0.6, 1.0), 0.45)
	var b := hero("knight", Vector3(0, 0, 0), 180)
	var ms := []
	for p in [Vector3(-2.3, 0, 0.1), Vector3(2.3, 0, 0.2), Vector3(-1.2, 0, -2.0), Vector3(1.3, 0, -2.1)]:
		var m := minion(p, rad_to_deg(atan2(p.x, p.z)), 1.8); loop(m, "Running_A"); ms.append(m)
		move(m, p * 0.55, 0.4, Tween.TRANS_LINEAR)
	at(0.12, func(): anim(b, "Block_Attack", 1.2))
	at(0.42, func():
		shake(1.3)
		boom(Vector3(0, 0, 0.2), Color(1.0, 0.85, 0.35), 1.0)
		for m in ms: fling(m, m.position, 3.5, 1.3, 0.6, 90))
	key(0.0, Vector3(0.3, 0.65, 3.9), Vector3(0, 1.15, 0), 50)
	key(1.5, Vector3(0.5, 0.7, 4.5), Vector3(0, 1.1, 0), 50)
	focus_node = b; focus_off = Vector3(0, 1.1, 0); dof_px = 7.0; dof_clear = 1.6; dof_range = 6.0

func crown_shot() -> void:
	dress()
	light_spot(Vector3(3, 9, 3), Vector3(0, 1, -2), Color(1.0, 0.85, 0.65), 2.8, 45, 24)
	sun(Vector3(-50, 30, 0), Color(0.55, 0.6, 1.0), 0.4)
	var k := king(Vector3(0, 0, -3.8), 180, false)
	crown = loose_crown(k)
	loop(k, "Hit_A")
	var m := minion(Vector3(2.0, 0, 1.4), 220, 1.5); loop(m, "Idle_B")
	actors["m"] = m
	var ke := eye_rig(k); var me := eye_rig(m)
	at(0.0, func(): eyes(ke, "wide"))
	at(0.28, func(): eyes(ke, "shut"))
	focus_node = crown; focus_off = Vector3.ZERO; dof_px = 12.0; dof_clear = 1.0; dof_range = 5.0
	var gl := OmniLight3D.new(); gl.light_color = Color(1.0, 0.8, 0.35); gl.light_energy = 0.0; gl.omni_range = 3.5
	crown.add_child(gl)                       # the crown glows while it flies
	at(0.0, func():
		Fx.impact(Vector3(0, 2.2, -3.0), Color(1.0, 0.85, 0.35), 4.0)
		Fx.shockwave(Vector3(0, 0.05, -3.4), Color(1.0, 0.85, 0.35), 6.0)
		Fx.sparks(Vector3(0, 2.2, -3.0), Color(1.0, 0.85, 0.35)); Fx.dust(Vector3(0, 0, -3.4), 26)
		shake(1.5)
		hold(k, "Death_A"))
	at(0.35, func():
		var g := crown.global_transform
		crown.get_parent().remove_child(crown); w.add_child(crown); crown.global_transform = g
		gl.light_energy = 2.5
		var start := crown.global_position
		var head := Art._find_skeleton(m._model)
		var att := BoneAttachment3D.new(); head.add_child(att); att.bone_name = "head"
		var tw := crown.create_tween()
		tw.tween_method(func(kk: float):
			var end := att.global_position + Vector3(0, 0.62, 0)
			crown.global_position = start.lerp(end, kk) + Vector3.UP * 1.5 * 4.0 * kk * (1.0 - kk)
			crown.scale = Vector3.ONE * lerpf(1.0, 0.55, clampf((kk - 0.55) / 0.45, 0.0, 1.0))
			crown.rotation_degrees = Vector3(kk * 720.0, kk * 200.0, 0), 0.0, 1.0, 0.8)
		tw.tween_callback(func():
			slow(1.0)
			landed = true
			crown.rotation_degrees = Vector3(0, 0, 12); crown.scale = Vector3.ONE * 0.55
			var gg := crown.global_transform
			w.remove_child(crown); att.add_child(crown); crown.global_transform = gg
			gl.light_energy = 0.8
			shake(0.5)
			Fx.sparks(crown.global_position, Color(1.0, 0.85, 0.3))
			Fx.impact(crown.global_position, Color(1.0, 0.85, 0.3), 1.2)
			anim(m, "Hit_A", 1.4)
			squash(m, 0.2)
			eyes(me, "shut")))
	at(1.95, func(): eyes(me, "wide"))
	blink(me, 2.2, 0.1, "wide")
	blink(me, 2.42, 0.1, "wide")
	for i in 14:
		at(0.42 + i * 0.095, func():
			if not landed: Fx._burst(crown.global_position, 5, Color(1.0, 0.85, 0.35), 0.12, 0.8, 0.5, 1.0, false, "dot"))
	at(0.45, func(): slow(0.5))               # slow motion while the crown is in the air
	at(1.15, func(): shake(0.8); Fx.dust(Vector3(0, 0, -5.5), 40))
	at(2.2, func(): loop(m, "Cheer"))
	for hop in [2.4, 2.95, 3.5, 4.05]:
		at(hop, func():
			var tw := m.create_tween()
			tw.tween_property(m, "position:y", 0.38, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(m, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func(): squash(m, 0.14)))
	cam_fn = func(tt: float) -> Array:
		var zk := clampf((tt - 0.35) / 0.3, 0.0, 1.0); zk = zk * zk * (3 - 2 * zk)       # snap in on the crown
		var k1 := clampf((tt - 1.75) / 0.8, 0.0, 1.0); k1 = k1 * k1 * (3 - 2 * k1)       # settle on the new king
		var cp: Vector3 = crown.global_position if is_instance_valid(crown) else Vector3(0, 3, -3)
		var tg0 := Vector3(0.3, 2.3, -2.6).lerp(cp, 0.92 * zk)
		var p := Vector3(1.6, 1.4, 6.2).lerp(Vector3(3.2, 1.2, 5.2), k1)
		var tg := tg0.lerp(Vector3(2.0, 1.25, 1.4), k1)
		return [p, tg, lerpf(lerpf(48.0, 21.0, zk), 34.0, k1)]

func eyetest() -> void:
	dress()
	light_spot(Vector3(1, 5, 5), Vector3(0, 1.5, 0), Color(1.0, 0.9, 0.8), 3.0, 40, 20)
	var m := minion(Vector3(-0.9, 0, 0), 180, 1.9); loop(m, "Idle_B")
	var k := king(Vector3(1.6, 0, -1.5), 180); loop(k, "Idle_B")
	for v in [m, k]:
		var skel3 := Art._find_skeleton(v._model)
		var att := BoneAttachment3D.new(); skel3.add_child(att); att.bone_name = "head"
		for side in [-1.0, 1.0]:
			var e := U.sphere(att, 0.03, U.unlit(Color(1, 0, 1)), Vector3(side * 0.16, 0.44, 0.36))
		U.sphere(att, 0.03, U.unlit(Color(0, 1, 0)), Vector3(0, 0.44, 0.5))
	dof_px = 0.0; ao_k = 0.0
	key(0.0, Vector3(-0.4, 1.5, 3.4), Vector3(-0.2, 1.6, 0), 40)

# ====================================================================== AD 2 ("1 vs 100")
var army: Array = []
var army_eyes: Array = []
var eye_xray := false
var eye_mats: Array = []

## Glowing eyes we can switch on one skeleton at a time (the hook: eyes light up in the dark).
## A sculpted skeleton (art overhaul) has its eyes painted into a glow map: its "eyes" are the
## emission of its own materials (dimmed by sleeper, brought back with a flare by wake).
func sculpt_glow(v: CharacterVisual) -> Array:
	var out := []
	var sk := Art._find_skeleton(v._model)
	if sk == null: return out
	for c in sk.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).visible and (c as MeshInstance3D).skin:
			var mi := c as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var mt := mi.get_surface_override_material(i) as StandardMaterial3D
				if mt and mt.emission_enabled and mt.emission_texture: out.append(mt)
	return out

## Version 561 gave the sculpted bodies the KayKit animations, and they stood facing backwards:
## their meshes were turned round (rig "turn") while they stood frozen and un-turned. For the film
## each one is turned back to face the way its bones do: the mesh goes 180 degrees round, and every
## vertex's left bones become the matching right ones (and back), so arms and legs still bend right.
const SCULPT_TURN := {}
static var _turned := {}
func turn_sculpt(v: CharacterVisual) -> void:
	var sk := Art._find_skeleton(v._model)
	for c in sk.get_children():
		if not (c is MeshInstance3D and (c as MeshInstance3D).visible and (c as MeshInstance3D).skin): continue
		var mi := c as MeshInstance3D
		var old := mi.mesh
		if not _turned.has(old):
			var skin := mi.skin
			var names := {}
			for i in skin.get_bind_count():
				var bn := String(skin.get_bind_name(i))
				if bn == "" and skin.get_bind_bone(i) >= 0: bn = sk.get_bone_name(skin.get_bind_bone(i))
				names[bn] = i
			var remap := PackedInt32Array(); remap.resize(skin.get_bind_count())
			for i in skin.get_bind_count():
				var bn := String(skin.get_bind_name(i))
				if bn == "" and skin.get_bind_bone(i) >= 0: bn = sk.get_bone_name(skin.get_bind_bone(i))
				var mb := bn
				if bn.ends_with(".l"): mb = bn.substr(0, bn.length() - 2) + ".r"
				elif bn.ends_with(".r"): mb = bn.substr(0, bn.length() - 2) + ".l"
				remap[i] = names.get(mb, i)
			var nm := ArrayMesh.new()
			for si in old.get_surface_count():
				var a: Array = old.surface_get_arrays(si)
				var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				for k in vs.size(): vs[k] = Vector3(-vs[k].x, vs[k].y, -vs[k].z)
				a[Mesh.ARRAY_VERTEX] = vs
				if a[Mesh.ARRAY_NORMAL] != null:
					var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
					for k in ns.size(): ns[k] = Vector3(-ns[k].x, ns[k].y, -ns[k].z)
					a[Mesh.ARRAY_NORMAL] = ns
				if a[Mesh.ARRAY_TANGENT] != null:
					var ts: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
					for k in range(0, ts.size(), 4): ts[k] = -ts[k]; ts[k + 2] = -ts[k + 2]
					a[Mesh.ARRAY_TANGENT] = ts
				var bs = a[Mesh.ARRAY_BONES]
				if bs != null:
					for k in bs.size(): bs[k] = remap[int(bs[k])]
					a[Mesh.ARRAY_BONES] = bs
				nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, old.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				nm.surface_set_material(si, old.surface_get_material(si))
			_turned[old] = nm
		var mats := []
		for si in old.get_surface_count(): mats.append(mi.get_surface_override_material(si))
		mi.mesh = _turned[old]
		for si in mats.size(): mi.set_surface_override_material(si, mats[si])
	v.set_meta("turned", true)

## Where a sculpt's painted eyes are (mesh space x, y, front z, radius), found in its texture by
## tools/eye_spots.py (cinematic/src). Turned into head-bone space with the skin's bind pose.
const EYE_SPOTS := {
	"skeleton_minion": [Vector4(-0.129, 1.382, -0.166, 0.056), Vector4(0.273, 1.386, -0.166, 0.053)],
	"skeleton_warrior": [Vector4(-0.157, 1.51, 0.125, 0.033)],
	"crypt_minion": [Vector4(0.405, 1.40, 0.262, 0.055), Vector4(0.095, 1.397, 0.261, 0.055)],
}
## Eye colour of a sculpt whose eyes are only painted (no glow map): a flare in it as they wake.
const EYE_FLARE := {"crypt_minion": Color(0.45, 1.0, 0.85)}
## Floor 1's common skeleton is the Chained Dead (Version 559).
var minion_sculpt := "crypt_minion"
func sculpt_eye_spots(v: CharacterVisual) -> Array:
	var sid: String = v.get_meta("sculpt_id", "")
	if not EYE_SPOTS.has(sid): return []
	var sk := Art._find_skeleton(v._model)
	var mi: MeshInstance3D = null
	for c in sk.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).visible and (c as MeshInstance3D).skin: mi = c
	if mi == null: return []
	var bind := Transform3D()
	for i in mi.skin.get_bind_count():
		var bn := mi.skin.get_bind_name(i)
		if bn == "" and mi.skin.get_bind_bone(i) >= 0: bn = sk.get_bone_name(mi.skin.get_bind_bone(i))
		if bn == "head": bind = mi.skin.get_bind_pose(i)
	var out := []
	var tf := -1.0 if v.get_meta("turned", false) else 1.0
	for e in EYE_SPOTS[sid]:
		var p := bind * Vector3(e.x * tf, e.y, e.z * tf)
		out.append(Vector4(p.x, p.y, p.z, (bind.basis * Vector3(e.w, 0, 0)).length() * 1.25))
	return out

func glow_eyes(v: CharacterVisual, col := Color(0.45, 0.95, 1.0)) -> Array:
	var sg := sculpt_glow(v)
	if sg.size() > 0 or EYE_SPOTS.has(v.get_meta("sculpt_id", "")):
		if sg.size() > 0: v.set_meta("sculpt_glow", sg); v.set_meta("sculpt_e", (sg[0] as StandardMaterial3D).emission_energy_multiplier)
		# its eyes are painted on: dark lids over them while it sleeps (sleeper shows, wake hides)
		var spots := sculpt_eye_spots(v)
		var sk0 := Art._find_skeleton(v._model)
		var att0 := BoneAttachment3D.new(); sk0.add_child(att0); att0.bone_name = "head"
		var dark0 := StandardMaterial3D.new(); dark0.albedo_color = Color(0.09, 0.06, 0.05); dark0.roughness = 1.0
		var lids0 := []
		for sp in spots:
			var lid := U.sphere(att0, (sp as Vector4).w, dark0, Vector3(sp.x, sp.y, sp.z)); lid.scale = Vector3(1, 0.85, 0.5); lid.visible = false
			lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lids0.append(lid)
		v.set_meta("lids", lids0)
		var fc: Color = EYE_FLARE.get(v.get_meta("sculpt_id", ""), Color(0, 0, 0, 0))
		if fc.a > 0.0:
			var fm := U.unlit(fc * 2.0, U.soft_circle(), true); fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			var fl := []
			for sp in spots:
				var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2.ONE * (sp as Vector4).w * 7.0; q.mesh = qm
				q.material_override = fm; q.position = Vector3(sp.x, sp.y, sp.z); q.visible = false
				q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; att0.add_child(q); fl.append(q)
			v.set_meta("flares", fl)
		return []
	var sk := Art._find_skeleton(v._model)
	var att := BoneAttachment3D.new(); sk.add_child(att); att.bone_name = "head"
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = col * 2.2
	var r := []
	for side in [-1.0, 1.0]:
		var g := U.sphere(att, 0.075, m, Vector3(side * 0.152, 0.44, 0.36)); g.scale = Vector3(1, 1, 0.4)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visible = false; r.append(g)
	# a soft glow that always faces the camera, so the eyes read from far away and from above
	var hm := U.unlit(col * 1.6, U.soft_circle(), true); hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.no_depth_test = eye_xray
	eye_mats.append(hm)
	for side in [-1.0, 1.0]:
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.42, 0.42); q.mesh = qm
		q.material_override = hm; q.position = Vector3(side * 0.152, 0.44, 0.385); att.add_child(q)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.visible = false; r.append(q)
	var dark := StandardMaterial3D.new(); dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dark.albedo_color = Color(0.02, 0.02, 0.03)
	var lids := []
	for side in [-1.0, 1.0]:
		var lid := U.sphere(att, 0.095, dark, Vector3(side * 0.152, 0.44, 0.335)); lid.scale = Vector3(1, 1, 0.45); lid.visible = false
		lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lids.append(lid)
	v.set_meta("lids", lids)
	return r

func ring_army(n_rings: int, r0: float, dr: float, per0: int, open_deg := 0.0) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	for ri in n_rings:
		var rr := r0 + ri * dr
		var cnt := per0 + ri * 6
		for i in cnt:
			var a := (i + 0.5 * (ri % 2)) / float(cnt) * TAU + rng.randf_range(-0.06, 0.06)
			var deg := rad_to_deg(a)
			if open_deg > 0.0 and absf(wrapf(deg, -180, 180)) < open_deg * 0.5: continue
			var p := Vector3(sin(a) * rr, 0, cos(a) * rr)
			var key := Art.SKELETON_MINION if rng.randf() < 0.7 else Art.SKELETON_WARRIOR
			var wp: String = ["Skeleton_Blade", "Skeleton_Axe", "Skeleton_Blade"][rng.randi() % 3]
			var m := skel(key, p, face(p), rng.randf_range(1.75, 2.05), {"weapon": wp})
			loop(m, "Idle_Combat", rng.randf_range(0.85, 1.15))
			if m._anim: m._anim.seek(rng.randf_range(0.0, 1.0), true)
			army.append(m)

var torch_lights: Array = []
var torch_flames: Array = []

## A wide round crypt hall for the army: big flagstone floor, a ring of pillars with torches
## (they can start dark and burst alight), and darkness beyond.
func arena(lit := true, r_pillars := 11.5, gap_from := 0.0, gap_to := 0.0) -> void:
	var f := U.floor_quad(w, Vector2(44, 44), Room._floor_material(Floors.current()))
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 14:
		var a := i / 14.0 * TAU + 0.11
		if gap_to > gap_from and rad_to_deg(a) > gap_from and rad_to_deg(a) < gap_to: continue
		var p := Vector3(sin(a) * r_pillars, 0, cos(a) * r_pillars)
		var pl := prop("pillar_decorated", p, 7.0)
		var inward := -p.normalized()
		var tp := p + inward * 0.95 + Vector3(0, 1.6, 0)
		var deg := rad_to_deg(atan2(inward.x, inward.z))
		prop("torch_mounted", tp, 1.1, deg)
		var fl := Fx.flame(w, Vector2(0.6, 1.0), tp + Vector3(0, 1.25, 0) + inward * 0.22)
		var l := light_omni(tp + Vector3(0, 1.4, 0) + inward * 0.6, Color(1.0, 0.55, 0.25), 3.2, 11.0)
		l.set_meta("base", 3.2)
		if not lit: l.light_energy = 0.0; fl.visible = false
		torch_lights.append(l); torch_flames.append(fl)
	# rubble and bones scattered on the floor so it is not a clean stage
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 18:
		var a := rng.randf() * TAU; var rr := rng.randf_range(9.0, 10.8)
		prop(["rubble_half", "rubble_large", "barrel_small", "sword_shield_broken"][i % 4], Vector3(sin(a) * rr, 0, cos(a) * rr), rng.randf_range(0.4, 0.9), rng.randf() * 360)
	amb = Fx.ambience(w, 10.0, 10.0, 70)

var amb: CPUParticles3D
func ignite(i: int, delay: float) -> void:
	at(delay, func():
		var l: OmniLight3D = torch_lights[i]; var fl: Node3D = torch_flames[i]
		fl.visible = true; fl.scale = Vector3.ONE * 0.1
		var tw: Tween = fl.create_tween(); tw.tween_property(fl, "scale", Vector3.ONE * 1.3, 0.12); tw.tween_property(fl, "scale", Vector3.ONE, 0.2)
		var tl: Tween = l.create_tween(); tl.tween_property(l, "light_energy", 6.5, 0.08); tl.tween_property(l, "light_energy", 3.2, 0.4)
		Fx.sparks(fl.global_position, Color(1.0, 0.7, 0.3)))

## A skeleton that can wake up: starts slumped with dark eyes, then lifts its head and its eyes light.
func sleeper(m: CharacterVisual) -> void:
	hold(m, "Skeleton_Inactive_Standing_Pose")
	if m.has_meta("sculpt_glow"):
		for mt in m.get_meta("sculpt_glow"): (mt as StandardMaterial3D).emission_energy_multiplier = 0.0
	if m.has_meta("lids"):
		for l in m.get_meta("lids"): l.visible = true

func wake(m: CharacterVisual, eyes_arr: Array, time: float, smooth := false) -> void:
	at(time, func():
		if m.has_meta("lids"):
			for l in m.get_meta("lids"): l.visible = false
		if m.has_meta("flares"):
			for q in m.get_meta("flares"):
				var qn: Node3D = q; qn.visible = true; qn.scale = Vector3.ONE * 1.4
				var twf: Tween = qn.create_tween(); twf.tween_property(qn, "scale", Vector3.ONE * 0.35, 0.35)
		if m.has_meta("sculpt_glow"):
			var e0: float = m.get_meta("sculpt_e")
			for mt in m.get_meta("sculpt_glow"):
				var tw0: Tween = m.create_tween()
				tw0.tween_property(mt, "emission_energy_multiplier", e0 * 3.0, 0.06); tw0.tween_property(mt, "emission_energy_multiplier", e0, 0.25)
		for e in eyes_arr:
			var g: Node3D = e; g.visible = true; g.scale = Vector3(1.8, 1.8, 0.5)
			var tw: Tween = g.create_tween(); tw.tween_property(g, "scale", Vector3(1, 1, 0.4), 0.15)
		if smooth: loop(m, "Idle_Combat", 0.6); return
		hold(m, "Skeletons_Awaken_Standing"); m._anim.speed_scale = 1.6)
	if not smooth: at(time + 0.9, func():
		if not m.has_meta("go"): loop(m, "Idle_Combat", randf_range(0.9, 1.1)))

func build_army(rings: Array, sleeping: bool, seed := 11, skip_front := 0.0) -> void:
	# rings: [[radius, count], ...]
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	for ri in rings.size():
		var rr: float = rings[ri][0]; var cnt: int = rings[ri][1]
		for i in cnt:
			var a := (i + 0.5 * (ri % 2)) / float(cnt) * TAU + rng.randf_range(-0.05, 0.05)
			if skip_front > 0.0 and absf(wrapf(a - PI, -PI, PI)) < skip_front: continue
			var p := Vector3(sin(a) * (rr + rng.randf_range(-0.2, 0.2)), 0, cos(a) * (rr + rng.randf_range(-0.2, 0.2)))
			var warrior := rng.randf() < 0.3
			var key := Art.SKELETON_WARRIOR if warrior else (Art.SKELETON_ROGUE if rng.randf() < 0.2 else Art.SKELETON_MINION)
			var wp: String = ["Skeleton_Blade", "Skeleton_Axe", "Skeleton_Blade", "Skeleton_Staff"][rng.randi() % 3]
			var m := skel(key, p, face(p), rng.randf_range(1.8, 2.1), {"weapon": wp})
			var ge := glow_eyes(m)
			if sleeping: sleeper(m)
			else:
				for g in ge: g.visible = true
				loop(m, "Idle_Combat", rng.randf_range(0.85, 1.15))
				if m._anim: m._anim.seek(rng.randf_range(0.0, 1.0), true)
			army.append(m); army_eyes.append(ge)

## SHOT: extreme close-up, one skeleton's eyes snap on (0.0 to 0.5 s of the ad)
func eyes_cu() -> void:
	arena(false)
	Game._env.ambient_light_color = Color(0.07, 0.07, 0.14)
	var m := skel(Art.SKELETON_MINION, Vector3(0, 0, 0), 180, 2.0, {"weapon": "Skeleton_Blade"})
	var ge := glow_eyes(m)
	sleeper(m)
	light_spot(Vector3(2.5, 4.0, -2.0), Vector3(0, 1.6, 0), Color(0.5, 0.6, 1.0), 3.0, 25, 10)   # cold rim from behind
	light_omni(Vector3(0, 1.7, 1.4), Color(0.4, 0.9, 1.0), 0.0, 3.0)
	var el := light_omni(Vector3(0, 1.7, 1.0), Color(0.4, 0.9, 1.0), 0.0, 3.5)
	for i in 6:
		var b := skel(Art.SKELETON_MINION, Vector3(-3.0 + i * 1.2, 0, -3.5 - (i % 2) * 1.2), 180, 2.0)
		var be := glow_eyes(b); sleeper(b); wake(b, be, 0.32 + i * 0.03)
	wake(m, ge, 0.12, true)
	at(0.12, func(): var tw: Tween = el.create_tween(); tw.tween_property(el, "light_energy", 0.35, 0.08))
	focus_node = m; focus_off = Vector3(0, 1.55, 0.3); dof_px = 14.0; dof_clear = 0.5; dof_range = 2.5
	cam_fn = func(tt: float) -> Array:
		var hp: Vector3 = (ge[0].global_position + ge[1].global_position) * 0.5
		var k := clampf(tt / 0.8, 0.0, 1.0)
		var tg := Vector3(0, hp.y - 0.12, hp.z)
		return [Vector3(0, 1.38, 0) + Vector3(0, 0.05, lerpf(2.9, 2.2, k)), Vector3(0, 1.36, 0), 30.0]

## SHOT: the reveal. Wren alone in a cold spotlight; a hundred eyes switch on in a ripple,
## then the torches burst alight all round (0.5 to 1.5 s of the ad).
func hook() -> void:
	arena(false)
	Game._env.ambient_light_color = Color(0.06, 0.06, 0.13)
	var r := hero("rogue", Vector3.ZERO, 180); loop(r, "Idle")
	light_spot(Vector3(0, 9, 1.5), Vector3(0, 0, 0), Color(0.6, 0.72, 1.0), 4.0, 16, 16)   # the lonely spotlight
	eye_xray = true
	build_army([[3.2, 14], [4.7, 20], [6.2, 26], [7.7, 32]], true)
	at(0.92, func():
		for mt in eye_mats: mt.no_depth_test = false)
	print("[cine] army ", army.size())
	for i in army.size():
		var m: CharacterVisual = army[i]
		var d := m.position.length()
		wake(m, army_eyes[i], 0.05 + (d - 3.0) * 0.1 + randf_range(0.0, 0.08))
	for i in torch_lights.size(): ignite(i, 0.85 + i * 0.025)
	for m in army:
		var mm: CharacterVisual = m
		var ring := clampi(int(round((mm.position.length() - 3.2) / 1.5)), 0, 3)
		var stop: float = [1.75, 2.65, 3.55, 4.45][ring] + randf_range(-0.12, 0.12)
		at(1.35 + randf_range(0.0, 0.12), func():
			go(mm, mm.position.normalized() * stop, 2.5))
	at(1.35, func(): turn(r, 30, 0.3))
	at(0.85, func():
		var tw: Tween = get_tree().create_tween(); tw.tween_property(Game._env, "ambient_light_color", Color(0.2, 0.19, 0.34), 0.5))
	sun(Vector3(-55, 30, 0), Color(0.5, 0.55, 0.95), 0.0)
	focus_node = r; focus_off = Vector3(0, 1.0, 0); dof_px = 6.0; dof_clear = 3.0; dof_range = 9.0
	for ge in army_eyes:
		for g in ge: g.get_parent().scale = Vector3.ONE * 1.5
	key(0.0, Vector3(0, 8.5, 7.5), Vector3(0, 0.4, -0.4), 50)
	key(1.5, Vector3(0, 12.5, 10.0), Vector3(0, 0.0, -0.8), 52)
	key(2.8, Vector3(0, 9.5, 7.0), Vector3(0, 0.3, -0.2), 46)

## SHOT: the army charges; the nearest one leaps at Wren and time slows (1.5 to 3.0 s).
func charge() -> void:
	arena(true)
	sun(Vector3(-55, 30, 0), Color(0.5, 0.55, 0.95), 0.4)
	var r := hero("rogue", Vector3.ZERO, 0); loop(r, "Idle")
	light_omni(Vector3(0, 1.2, -2.2), Color(0.6, 0.75, 1.0), 2.2, 5.0)    # cool light on her face
	build_army([[3.4, 14], [4.9, 20], [6.4, 26], [7.9, 32]], false, 12, 0.5)
	for m in army:
		var mm: CharacterVisual = m
		at(0.15 + randf_range(0.0, 0.15), func():
			loop(mm, "Running_A", 1.25)
			move(mm, mm.position * 0.45, 1.4, Tween.TRANS_LINEAR))
	# the leaper: straight at camera side of her
	var lp := skel(Art.SKELETON_WARRIOR, Vector3(3.2, 0, 0.6), -90, 2.1, {"weapon": "Skeleton_Axe"})
	var le := glow_eyes(lp); for g in le: g.visible = true
	loop(lp, "Running_A", 1.25)
	at(0.15, func(): move(lp, Vector3(2.5, 0, 0.4), 0.45, Tween.TRANS_LINEAR))
	at(0.62, func():
		hold(lp, "1H_Melee_Attack_Jump_Chop"); lp._anim.speed_scale = 1.1
		var tw: Tween = lp.create_tween()
		tw.tween_method(func(k: float): lp.position = Vector3(lerpf(2.5, 0.9, k), 1.6 * 4.0 * k * (1.0 - k), lerpf(0.4, 0.1, k)), 0.0, 1.0, 0.9))
	at(0.7, func(): turn(r, 35, 0.25))
	at(0.85, func(): slow(0.12))
	focus_node = r; focus_off = Vector3(0, 1.1, 0); dof_px = 8.0; dof_clear = 1.4; dof_range = 6.0
	key(0.0, Vector3(-0.3, 0.55, -5.2), Vector3(0.2, 1.3, 0.0), 44)
	key(0.85, Vector3(-0.2, 0.5, -4.3), Vector3(0.4, 1.4, 0.0), 42)
	key(2.4, Vector3(-0.1, 0.5, -3.9), Vector3(0.6, 1.6, 0.0), 40)

## SHOT: the swipe. Wren dashes through a line of skeletons, slow motion in the middle (3.0 to 4.5 s).
func dash() -> void:
	arena(true)
	sun(Vector3(-55, 210, 0), Color(0.5, 0.55, 0.95), 0.45)
	light_spot(Vector3(0, 7, 5), Vector3(0, 1, 0), Color(1.0, 0.85, 0.7), 2.4, 45, 20)
	build_army([[9.0, 32], [10.3, 36]], false, 13)
	var r := hero("rogue", Vector3(-3.6, 0, 0), -90); loop(r, "Idle")
	var line := []
	for i in 6:
		var p := Vector3(-2.0 + i * 0.95, 0, (-0.35 if i % 2 == 0 else -1.05))
		var m := minion(p, 90, 1.85); loop(m, "Idle_Combat")
		var ge := glow_eyes(m); for g in ge: g.visible = true
		line.append(m)
	var trail := Fx.sparkle_trail(Color(0.4, 0.75, 1.0)); r.add_child(trail); trail.position = Vector3(0, 0.9, 0); trail.emitting = false
	at(0.2, func():
		anim(r, "Dodge_Forward", 1.0)
		trail.emitting = true
		var tw: Tween = r.create_tween(); tw.tween_property(r, "position", Vector3(3.6, 0, 0), 0.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		Fx.dust(Vector3(-3.6, 0, 0), 14))
	for i in 6:
		var mm: CharacterVisual = line[i]
		var hit_t := 0.2 + 0.5 * (1.0 - pow(1.0 - (mm.position.x + 3.6) / 7.2, 0.25))
		at(hit_t, func():
			fling(mm, Vector3(0.5, 0, -1.0), 3.4, 1.8, 0.7, -300)
			Fx.impact(mm.position + Vector3.UP, Color(0.5, 0.85, 1.0), 1.2)
			Fx.bones(mm.position))
	at(0.24, func(): slow(0.2))
	at(0.48, func(): slow(1.0); shake(1.0))
	at(0.92, func(): turn(r, -165, 0.2))
	at(1.0, func(): trail.emitting = false; loop(r, "Idle"))
	focus_node = r; focus_off = Vector3(0, 1.0, 0); dof_px = 6.0; dof_clear = 2.0; dof_range = 8.0
	cam_fn = func(tt: float) -> Array:
		var x := clampf(r.position.x, -3.6, 3.6)
		return [Vector3(x * 0.8 + 1.3, 1.35, 5.0), Vector3(x * 0.92, 1.0, 0), 52.0]

## SHOTS: the three tag-ins, in the arena with the army watching.
func spin2() -> void:
	arena(true)
	sun(Vector3(-50, 30, 0), Color(0.55, 0.6, 1.0), 0.45)
	light_spot(Vector3(2, 8, -4), Vector3(0, 1, 0), Color(1.0, 0.85, 0.65), 3.0, 35, 20)
	build_army([[6.0, 22], [7.5, 28]], false, 14)
	var b := hero("barbarian", Vector3(0, 0, 0), 0)
	var ms := []
	for p in [Vector3(-1.45, 0, 0.25), Vector3(1.45, 0, 0.3), Vector3(-0.95, 0, 1.45), Vector3(0.95, 0, 1.5), Vector3(0.0, 0, 2.0)]:
		var m := minion(p * 1.75, face(p), 1.8)
		var ge := glow_eyes(m); for g in ge: g.visible = true
		go(m, p * 0.95, p.length() * 0.8 / 0.45); ms.append(m)
	at(0.05, func(): anim(b, "2H_Melee_Attack_Spinning", 1.0))
	at(0.42, func(): slow(0.25))
	at(0.5, func():
		shake(1.2)
		Fx.shockwave(Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.3), 4.0)
		for m in ms: fling(m, m.position, 3.6, 1.6, 0.8, -300))
	at(0.75, func(): slow(1.0))
	cam_fn = func(tt: float) -> Array:
		var a2 := lerpf(0.4, -0.25, clampf(tt / 1.6, 0, 1))
		return [Vector3(sin(a2) * 4.6, 2.6, -cos(a2) * 4.6), Vector3(0, 1.0, 0.2), 52.0]
	focus_node = b; focus_off = Vector3(0, 1.0, 0); dof_px = 7.0; dof_clear = 1.8; dof_range = 6.0

func meteor2() -> void:
	arena(true)
	light_spot(Vector3(-1.5, 6.5, 7), Vector3(-0.4, 1.3, 2.0), Color(0.85, 0.8, 1.0), 2.8, 34, 20)
	light_omni(Vector3(0.3, 1.4, 4.2), Color(0.8, 0.6, 1.0), 1.6, 5)
	sun(Vector3(-50, 200, 0), Color(0.55, 0.6, 1.0), 0.4)
	build_army([[8.0, 30]], false, 15)
	var q := hero("mage", Vector3(-0.55, 0, 2.0), 165)
	var hit := Vector3(0.6, 0, -2.6)
	var ms := []
	for p in [Vector3(-0.2, 0, 0.6), Vector3(0.9, 0, 0.3), Vector3(0.1, 0, -0.5), Vector3(-0.9, 0, -0.6), Vector3(1.2, 0, -0.8), Vector3(-1.6, 0, 0.1), Vector3(1.9, 0, 0.5), Vector3(0.4, 0, -1.6), Vector3(-0.6, 0, -1.7)]:
		var m := minion(hit + p + Vector3(0, 0, -1.85), 180, 1.8); go(m, hit + p + Vector3(0, 0, 1.2), 2.7, "")
		var ge := glow_eyes(m); for g in ge: g.visible = true
		ms.append(m)
	at(0.0, func():
		anim(q, "Spellcast_Raise", 1.0)
		Fx.magic(Vector3(-0.55, 2.5, 2.0), Color(0.75, 0.45, 1.0), 30))
	var rock := Node3D.new(); w.add_child(rock)
	U.sphere(rock, 0.75, U.mat(Color(1.0, 0.45, 0.1), 0.5, 3.0))
	Fx.flame(rock, Vector2(1.8, 3.2), Vector3(0, 1.0, 0))
	var rl := OmniLight3D.new(); rl.light_color = Color(1.0, 0.5, 0.2); rl.light_energy = 5.0; rl.omni_range = 9; rock.add_child(rl)
	rock.position = hit + Vector3(1.6, 13, -2.0); rock.visible = false
	at(0.25, func():
		rock.visible = true
		var tw: Tween = rock.create_tween(); tw.tween_property(rock, "position", hit + Vector3(0, 0.3, 0), 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD))
	at(0.67, func():
		rock.visible = false
		boom(hit, Color(1.0, 0.55, 0.2), 1.8)
		shake(1.8); slow(0.3)
		for m in ms: fling(m, Vector3((m.position.x - hit.x) * 1.6, 0, (m.position.z - hit.z) * 1.2 - 0.6), 4.0, 2.6, 0.9, -260))
	at(0.95, func(): slow(1.0))
	key(0.0, Vector3(-0.05, 1.15, 5.7), Vector3(0.1, 1.9, -1.0), 50)
	key(1.6, Vector3(0.05, 1.1, 6.1), Vector3(0.15, 1.8, -1.0), 50)
	focus_node = q; focus_off = Vector3(0, 1.2, 0); dof_px = 7.0; dof_clear = 1.3; dof_range = 9.0

func slam2() -> void:
	arena(true)
	light_spot(Vector3(1.5, 7, 5), Vector3(0, 1, 0), Color(1.0, 0.85, 0.65), 3.0, 35, 20)
	light_omni(Vector3(0, 2.5, -3.0), Color(0.5, 0.55, 1.0), 2.5, 7)
	sun(Vector3(-50, 200, 0), Color(0.55, 0.6, 1.0), 0.45)
	build_army([[7.0, 26]], false, 16)
	var b := hero("knight", Vector3(0, 0, 0), 180)
	var ms := []
	for i in 8:
		var a := i / 8.0 * TAU + 0.3
		var p := Vector3(sin(a) * 2.6, 0, cos(a) * 2.6)
		if p.z > 0.6: continue
		var m := minion(p, face(p), 1.8); ms.append(m)
		var ge := glow_eyes(m); for g in ge: g.visible = true
		go(m, p * 0.55, 2.9)
	at(0.1, func(): anim(b, "Block_Attack", 1.2))
	at(0.38, func(): slow(0.25))
	at(0.42, func():
		shake(1.5)
		boom(Vector3(0, 0, 0.2), Color(1.0, 0.85, 0.35), 1.2)
		for m in ms: fling(m, m.position, 4.0, 1.6, 0.7, 90))
	at(0.7, func(): slow(1.0))
	key(0.0, Vector3(0.3, 0.65, 3.9), Vector3(0, 1.15, 0), 52)
	key(1.5, Vector3(0.5, 0.75, 4.6), Vector3(0, 1.1, 0), 52)
	focus_node = b; focus_off = Vector3(0, 1.1, 0); dof_px = 7.0; dof_clear = 1.6; dof_range = 6.0

## The heroes ringed round the last tiny skeleton, with bones all over the floor.
var tiny: CharacterVisual
var tiny_eyes: Dictionary
var tiny_sword: Node3D
var set_gap := Vector2.ZERO
func last_set() -> void:
	arena(true, 11.5, set_gap.x, set_gap.y)
	sun(Vector3(-50, 30, 0), Color(0.55, 0.6, 1.0), 0.4)
	light_spot(Vector3(1.0, 7.0, 4.0), Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.7), 1.0, 28, 16)
	light_omni(Vector3(0, 1.0, 1.6), Color(1.0, 0.75, 0.55), 0.4, 4.0)
	tiny = minion(Vector3(0, 0, 0), 180, 1.25)
	tiny_eyes = eye_rig(tiny, Color(0.4, 0.92, 1.0), 1.55, 1.0, 0.0, 1.05); eyes(tiny_eyes, "normal"); tiny_eyes.amp = 0.06
	loop(tiny, "Idle_B", 1.3)
	var rng := RandomNumberGenerator.new(); rng.seed = 9
	for i in 70:
		var a := rng.randf() * TAU; var rr := rng.randf_range(1.6, 9.0)
		prop(["rubble_half", "sword_shield_broken", "rubble_half"][i % 3], Vector3(sin(a) * rr, 0, cos(a) * rr), rng.randf_range(0.18, 0.35), rng.randf() * 360)
	for i in 50:
		var a := rng.randf() * TAU; var rr := rng.randf_range(1.2, 9.0)
		var bn := U.capsule(w, 0.05, 0.42, U.mat(Color(0.92, 0.9, 0.82), 0.7), Vector3(sin(a) * rr, 0.05, cos(a) * rr))
		bn.rotation = Vector3(PI / 2, rng.randf() * TAU, 0)
	# one hero (the ad is "1 hero vs 100"): Wren, crossbow levelled at him
	var p := Vector3(-1.2, 0, -1.75)
	var h := hero("rogue", p, face(p))
	loop(h, "1H_Ranged_Aiming")

## A tremble that is different on every frame. (Flipping left/right every 0.05 s, as before, beat
## against the 30 fps of the film: two frames moved, one held, and the shot looked like 20 fps.)
var shivers: Array = []
func shiver(v: Node3D, from_t: float, to_t: float, amt := 0.025) -> void:
	shivers.append([v, from_t, to_t, amt, v.position.x])

func _shiver_live() -> void:
	for sv in shivers:
		var v: Node3D = sv[0]
		if not is_instance_valid(v) or t < sv[1] or t > sv[2]: continue
		v.position.x = sv[4] + sv[3] * (0.7 * sin(t * TAU * 8.3) + 0.3 * sin(t * TAU * 13.1 + 1.0))

## SHOT: x99. The last one left. He trembles, looks left, looks right, drops his sword (13.0 to 15.5 s).
func last_one() -> void:
	last_set()
	shiver(tiny, 0.0, 3.0, 0.02)
	at(0.0, func(): eyes(tiny_eyes, "wide", 0.15))
	at(0.45, func(): turn(tiny, 145, 0.12); eye_look(tiny_eyes, Vector2(-0.035, 0), 0.08))
	at(0.85, func(): turn(tiny, 215, 0.12); eye_look(tiny_eyes, Vector2(0.035, 0), 0.08))
	at(1.25, func(): turn(tiny, 180, 0.12); eye_look(tiny_eyes, Vector2.ZERO, 0.08))
	at(1.42, func(): eyes(tiny_eyes, "huge", 0.14))
	at(1.6, func():
		squash(tiny, 0.14)                      # gulp
		drop_weapon(tiny))
	at(2.1, func(): eye_look(tiny_eyes, Vector2(0, 0.03), 0.15))
	focus_node = tiny; focus_off = Vector3(0, 0.9, 0); dof_px = 10.0; dof_clear = 1.0; dof_range = 4.0
	key(0.0, Vector3(0.0, 0.9, 3.4), Vector3(0, 0.8, 0), 42)
	key(3.0, Vector3(0.0, 0.85, 2.4), Vector3(0, 0.82, 0), 38)

func drop_weapon(v: CharacterVisual) -> void:
	var wpn: Node3D = null
	for n in v._model.find_children("*", "BoneAttachment3D", true, false):
		if n.bone_name == "handslot.r" and n.get_child_count() > 0: wpn = n.get_child(0)
	if wpn == null: push_warning("no weapon"); return
	var g := wpn.global_transform
	wpn.get_parent().remove_child(wpn); w.add_child(wpn); wpn.global_transform = g
	var start := wpn.global_position
	var tw: Tween = wpn.create_tween()
	tw.tween_method(func(k: float):
		wpn.global_position = start.lerp(Vector3(start.x + 0.3, 0.05, start.z + 0.25), k)
		wpn.rotation.z = lerpf(0.0, 1.5, k), 0.0, 1.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Fx.sparks(wpn.global_position, Color(0.9, 0.9, 1.0)))

## SHOT: the King lands behind him; the little one grins and taunts (15.5 to 17.5 s).
func king_lands() -> void:
	last_set()
	tiny.position.x = 0.0
	eyes(tiny_eyes, "huge"); eye_look(tiny_eyes, Vector2(0, 0.03), 0.0)
	var k := king(Vector3(0, 14, -2.4), 180)
	k.visible = false
	var ke := eye_rig(k, Color(1.0, 0.32, 0.12)); eyes(ke, "narrow"); ke.amp = 0.14
	var kl := light_omni(Vector3(0, 4.2, -1.2), Color(1.0, 0.2, 0.1), 0.0, 6.0)
	at(0.15, func():
		k.visible = true; hold(k, "Jump_Idle")
		var tw: Tween = k.create_tween(); tw.tween_property(k, "position", Vector3(0, 0, -2.4), 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD))
	at(0.4, func():
		hold(k, "Jump_Land"); squash(k, 0.12)
		shake(2.6)
		eye_flare(ke, 2.2, 0.5)
		Fx.shockwave(Vector3(0, 0.05, -2.4), Color(1.0, 0.35, 0.2), 7.0)
		Fx.dust(Vector3(0, 0, -2.4), 40); Fx.dust(Vector3(-1.5, 0, -1.6), 20); Fx.dust(Vector3(1.5, 0, -1.6), 20)
		var tw: Tween = kl.create_tween(); tw.tween_property(kl, "light_energy", 4.0, 0.2)
		var h: CharacterVisual = actors["rogue"]
		anim(h, "Hit_A", 1.2)
		move(h, h.position * 1.18, 0.35))
	at(0.75, func(): loop(k, "Idle_Combat"); eyes(ke, "normal", 0.2); eye_look(ke, Vector2(0, -0.035), 0.2))   # he looks down at the little one
	at(0.9, func(): eyes(tiny_eyes, "angry", 0.1); eye_look(tiny_eyes, Vector2.ZERO, 0.1))
	at(1.05, func(): turn(tiny, 180, 0.1); hold(tiny, "Taunt"); tiny._anim.speed_scale = 1.2)
	at(1.45, func(): eyes(ke, "wide", 0.14); eye_flare(ke, 1.6, 0.4))      # outrage
	at(1.95, func(): eyes(ke, "narrow", 0.2))
	focus_node = tiny; focus_off = Vector3(0, 0.9, 0); dof_px = 7.0; dof_clear = 2.2; dof_range = 6.0
	# framed with room above the crown for the boss title
	key(0.0, Vector3(0.0, 0.7, 3.1), Vector3(0, 1.6, -1.0), 56)
	key(0.4, Vector3(0.0, 0.7, 3.2), Vector3(0, 2.25, -1.4), 60)
	key(2.5, Vector3(0.0, 0.62, 3.0), Vector3(0, 2.32, -1.4), 60)

## SHOT: Wren, alone, leaps at the King and fires in mid-air, in slow motion (17.4 to 19.2 s).
func all_in() -> void:
	arena(true)
	sun(Vector3(-50, 200, 0), Color(0.55, 0.6, 1.0), 0.45)
	light_spot(Vector3(0, 8, -6), Vector3(0, 2, -3), Color(1.0, 0.5, 0.35), 3.0, 40, 20)
	light_spot(Vector3(0, 6, 6), Vector3(0, 1, -1), Color(0.8, 0.85, 1.0), 2.2, 45, 20)
	var k := king(Vector3(0, 0, -4.0), 180.0)
	var ke := eye_rig(k, Color(1.0, 0.32, 0.12)); eyes(ke, "narrow"); ke.amp = 0.14
	loop(k, "Idle_Combat")
	light_omni(Vector3(0, 4.0, -2.8), Color(1.0, 0.2, 0.1), 3.0, 6.0)
	var p0 := Vector3(-0.6, 0, 0.6); var p1 := Vector3(0.0, 0, -2.6); var jh := 3.0
	var h := hero("rogue", Vector3(-0.75, 0, 1.5), 0)
	loop(h, "Running_A", 1.0)
	move(h, p0, 0.35, Tween.TRANS_LINEAR)
	at(0.35, func():
		h.rotation_degrees.y = face(p0, p1)
		Fx.dust(p0, 14)
		# she is already aiming, tilted into the dive, when we cut to her front
		loop(h, "1H_Ranged_Aiming")
		bone_bend(h, {"upperleg.l": Vector3(75, 0, 0), "lowerleg.l": Vector3(-85, 0, 0), "upperleg.r": Vector3(-45, 0, 0), "lowerleg.r": Vector3(-30, 0, 0)})
		var tw: Tween = h.create_tween()
		tw.tween_method(func(kk: float):
			h.position = p0.lerp(p1, kk) + Vector3.UP * jh * 4.0 * kk * (1.0 - kk)
			h.rotation_degrees.x = lerpf(10.0, -44.0, clampf(kk / 0.27, 0.0, 1.0))
			h.rotation_degrees.z = lerpf(0.0, 9.0, clampf(kk / 0.5, 0.0, 1.0)), 0.0, 1.0, 1.1))
	at(0.55, func(): anim(k, "1H_Melee_Attack_Chop", 0.8))
	at(0.6, func(): slow(0.25))
	at(1.75, func(): slow(1.0))
	# the cut: from where the King stands, Wren coming down on us in slow motion
	var kc := light_spot(Vector3(1.8, 2.2, -7.0), Vector3(0, 2.2, -0.8), Color(1.0, 0.9, 0.78), 0.0, 44, 22, false)
	at(0.9, func():
		kc.light_energy = 3.2; k.visible = false
		focus_node = h; focus_off = Vector3(0, 0.9, 0); dof_clear = 2.4; dof_px = 5.0)
	# she fires: the bolt comes straight at us and lands as the screen goes white
	at(1.08, func():
		anim(h, "1H_Ranged_Shoot", 3.0)
		var slot: Node3D = null
		for n in h._model.find_children("*", "BoneAttachment3D", true, false):
			if n.bone_name == "handslot.r": slot = n
		var start: Vector3 = (slot.global_position if slot else h.global_position + Vector3(0, 1, 0))
		var endp := Vector3(0.38, 0.33, -4.66)      # where the camera will be when it arrives
		var dir := (endp - start).normalized()
		start += dir * 0.45
		var b := Node3D.new(); w.add_child(b); b.position = start; b.look_at(endp)
		var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.albedo_color = Color(1.6, 2.6, 3.0)
		var shaft := U.capsule(b, 0.04, 1.2, bm); shaft.rotation_degrees.x = 90
		var hm := U.unlit(Color(0.5, 1.2, 1.6), U.soft_circle(), true); hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.34, 0.34); q.mesh = qm; q.material_override = hm; b.add_child(q); q.position = Vector3(0, 0, -0.4)
		var bl := OmniLight3D.new(); bl.light_color = Color(0.5, 0.9, 1.0); bl.light_energy = 1.6; bl.omni_range = 3.0; b.add_child(bl)
		actors["bolt"] = b
		Fx.sparks(start, Color(0.6, 0.95, 1.0))
		shake(0.5)
		var tw: Tween = b.create_tween(); tw.tween_property(b, "position", endp + dir * 0.6, 0.27))
	for i in 22:
		at(1.1 + i * 0.03, func():
			if actors.has("bolt") and is_instance_valid(actors["bolt"]): Fx._burst(actors["bolt"].global_position, 1, Color(0.55, 0.95, 1.0), 0.035, 0.3, 0.25, 0.0, false, "dot"))
	focus_node = k; focus_off = Vector3(0, 2.0, 0); dof_px = 6.0; dof_clear = 3.0; dof_range = 8.0
	cam_fn = func(tt: float) -> Array:
		if tt < 0.9:
			var k1 := clampf(tt / 0.9, 0.0, 1.0); k1 = k1 * k1 * (3 - 2 * k1)
			return [Vector3(0.45, 0.6, 5.0).lerp(Vector3(0.35, 1.0, 3.8), k1), Vector3(0, 1.6, -2.5).lerp(Vector3(-0.1, 2.3, -2.5), k1), 53.0]
		var k2 := clampf((tt - 0.9) / 1.0, 0.0, 1.0)
		var tgp: Vector3 = h.position + Vector3(0, 0.85, 0)
		return [Vector3(1.0, 0.35, -5.9).lerp(Vector3(0.35, 0.3, -4.6), k2), tgp, lerpf(46.0, 38.0, k2)]

## SHOT: the crown spins off the King and lands on the tiny one (20.0 to 22.0 s).
func crown2() -> void:
	set_gap = Vector2(170, 225)
	cue_shift = 0.23       # the shot now starts inside the white flash
	last_set()
	tiny.position = Vector3(2.0, 0, 1.4); tiny.rotation_degrees.y = 220
	actors["rogue"].visible = false
	amb.position.z = -8.0; amb.emission_box_extents = Vector3(10.0, 1.2, 8.0)
	light_spot(Vector3(3, 9, 3), Vector3(0, 1, -2), Color(1.0, 0.85, 0.65), 2.8, 45, 24)
	var k := king(Vector3(0, 0, -3.8), 180, false)
	crown = loose_crown(k)
	loop(k, "Hit_A")
	var m := tiny
	actors["m"] = m
	var ke := eye_rig(k, Color(1.0, 0.32, 0.12)); var me := tiny_eyes
	eyes(ke, "wide")
	at(0.28, func(): eyes(ke, "squint"))
	focus_node = crown; focus_off = Vector3.ZERO; dof_px = 12.0; dof_clear = 1.0; dof_range = 5.0
	var gl := OmniLight3D.new(); gl.light_color = Color(1.0, 0.8, 0.35); gl.light_energy = 0.0; gl.omni_range = 3.5
	crown.add_child(gl)
	at(0.0, func():
		Fx.sparks(Vector3(0, 2.2, -3.0), Color(1.0, 0.85, 0.35)); Fx.dust(Vector3(0, 0, -3.4), 26)
		shake(1.5)
		hold(k, "Death_A"))
	at(0.35, func():
		var g := crown.global_transform
		crown.get_parent().remove_child(crown); w.add_child(crown); crown.global_transform = g
		gl.light_energy = 2.5
		var start := crown.global_position
		var head := Art._find_skeleton(m._model)
		var att := BoneAttachment3D.new(); head.add_child(att); att.bone_name = "head"
		var tw: Tween = crown.create_tween()
		tw.tween_method(func(kk: float):
			var end := att.global_position + Vector3(0, 0.45, 0)
			crown.global_position = start.lerp(end, kk) + Vector3.UP * 1.5 * 4.0 * kk * (1.0 - kk)
			crown.scale = Vector3.ONE * lerpf(1.0, 0.42, clampf((kk - 0.55) / 0.45, 0.0, 1.0))
			crown.rotation_degrees = Vector3(kk * 720.0, kk * 200.0, 0), 0.0, 1.0, 0.8)
		tw.tween_callback(func():
			slow(1.0)
			landed = true
			dof_px = 4.0
			crown.rotation_degrees = Vector3(0, 0, 12); crown.scale = Vector3.ONE * 0.42
			var gg := crown.global_transform
			w.remove_child(crown); att.add_child(crown); crown.global_transform = gg
			gl.light_energy = 0.8
			shake(0.5)
			Fx._burst(crown.global_position, 18, Color(1.0, 0.85, 0.3), 0.04, 2.4, 0.5, 3.0, false, "dot")
			anim(m, "Hit_A", 1.4)
			squash(m, 0.2)
			eyes(me, "narrow")))
	at(1.97, func(): eyes(me, "huge", 0.14))
	at(2.25, func(): eye_look(me, Vector2(0, 0.035), 0.12))      # he looks up at his crown
	at(2.7, func(): eyes(me, "wide", 0.15); eye_look(me, Vector2.ZERO, 0.12))
	for i in 14:
		at(0.42 + i * 0.095, func():
			if not landed: Fx._burst(crown.global_position, 5, Color(1.0, 0.85, 0.35), 0.05, 0.8, 0.5, 1.0, false, "dot"))
	at(0.45, func(): slow(0.5))
	at(1.15, func(): shake(0.8); Fx.dust(Vector3(0, 0, -5.5), 40))
	at(1.3, func(): dof_px = 5.0)
	at(2.2, func(): loop(m, "Cheer"))
	cam_fn = func(tt: float) -> Array:
		var zk := clampf((tt - 0.35) / 0.3, 0.0, 1.0); zk = zk * zk * (3 - 2 * zk)
		var k1 := clampf((tt - 1.75) / 0.8, 0.0, 1.0); k1 = k1 * k1 * (3 - 2 * k1)
		var cp: Vector3 = crown.global_position if is_instance_valid(crown) else Vector3(0, 3, -3)
		var tg0 := Vector3(0.3, 2.3, -2.6).lerp(cp, 0.92 * zk)
		var p := Vector3(1.6, 1.4, 6.2).lerp(Vector3(2.9, 1.0, 4.6), k1)
		var tg := tg0.lerp(Vector3(2.0, 0.95, 1.4), k1)
		return [p, tg, lerpf(lerpf(48.0, 21.0, zk), 34.0, k1)]

## DEBUG: which way does a running skeleton face? Three run left to right, side on.
func dbg_run() -> void:
	arena(true)
	sun(Vector3(-50, 30, 0), Color(0.9, 0.9, 1.0), 1.2)
	var keys3 := [Art.SKELETON_MINION, Art.SKELETON_WARRIOR, Art.SKELETON_ROGUE]
	for i in 3:
		var p := Vector3(-2.5, 0, -1.5 + i * 1.5)
		var m := skel(keys3[i], p, face(p, p + Vector3(5, 0, 0)), 2.0, {"weapon": "Skeleton_Blade"})
		var ge := glow_eyes(m); for g in ge: g.visible = true
		loop(m, "Running_A", 1.0); move(m, p + Vector3(4, 0, 0), 2.0, Tween.TRANS_LINEAR)
	post_on = false
	key(0.0, Vector3(0, 2.2, 7.5), Vector3(0, 1.0, 0), 40)

## DEBUG: how fast does each walk/run animation really travel? (mean foot speed while planted)
func dbg_speed() -> void:
	arena(true)
	key(0.0, Vector3(0, 2.2, 7.5), Vector3(0, 1.0, 0), 40)
	for kk in [Art.SKELETON_MINION, Art.SKELETON_WARRIOR, Art.SKELETON_ROGUE]:
		var m := skel(kk, Vector3.ZERO, 0, 2.0)
		var sk := Art._find_skeleton(m._model)
		for a in ["Running_A", "Running_B", "Walking_A", "Walking_B", "Walking_C", "Walking_D_Skeletons"]:
			var A: Animation = m._anim.get_animation(a)
			var bi := sk.find_bone("foot.l")
			var n := 80
			var pts := []
			for i in n + 1:
				m._anim.play(a); m._anim.seek(A.length * i / n, true)
				pts.append((sk.global_transform * sk.get_bone_global_pose(bi)).origin)
			var ymin := 9.0
			for q in pts: ymin = minf(ymin, q.y)
			var dist := 0.0; var tm := 0.0
			for i in n:
				var dz: float = pts[i + 1].z - pts[i].z
				if dz > 0.0 and pts[i].y < ymin + 0.06:
					dist += dz; tm += A.length / n
			print("[spd] ", kk, " ", a, " len=%.2f back=%.2f m over %.2f s -> %.2f m/s" % [A.length, dist, tm, dist / maxf(tm, 0.001)])
		m.queue_free()
	get_tree().quit()

## DEBUG: print a hero's animation names.
func dbg_anims() -> void:
	arena(true)
	var h := hero("rogue", Vector3.ZERO, 0)
	print("[anims] ", h._anim.get_animation_list())
	var k := king(Vector3(3, 0, 0))
	print("[kanims] ", k._anim.get_animation_list())
	key(0.0, Vector3(0, 1, 4), Vector3(0, 1, 0), 40)

## DEBUG: the little one's face, through each eye expression.
func dbg_tface() -> void:
	last_set()
	var modes := ["normal", "wide", "huge", "squint", "angry", "narrow"]
	for i in modes.size():
		at(i * 0.1, func(): eyes(tiny_eyes, modes[i]))
	at(0.6, func(): eyes(tiny_eyes, "wide"); eye_look(tiny_eyes, Vector2(0.03, 0), 0.0))
	at(0.7, func(): eye_look(tiny_eyes, Vector2(-0.03, 0), 0.0))
	dof_px = 0.0
	key(0.0, Vector3(0.0, 0.9, 3.0), Vector3(0, 0.85, 0), 40)

## DEBUG: the King's face.
func dbg_kface() -> void:
	last_set()
	var k := king(Vector3(0, 0, -2.4), 180)
	var sz := 1.0; var fw := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sz="): sz = float(a.substr(3))
		if a.begins_with("fw="): fw = float(a.substr(3))
	var ke := eye_rig(k, Color(1.0, 0.32, 0.12), 2.2, sz, fw)
	loop(k, "Idle_Combat")
	light_omni(Vector3(0, 4.2, -1.2), Color(1.0, 0.2, 0.1), 4.0, 6.0)
	var modes := ["normal", "wide", "narrow", "squint"]
	for i in modes.size():
		at(i * 0.1, func(): eyes(ke, modes[i]))
	at(0.4, func(): eyes(ke, "normal"); eye_look(ke, Vector2(0, -0.03), 0.0))
	at(0.5, func(): eye_look(ke, Vector2(0.03, 0), 0.0))
	dof_px = 0.0
	key(0.0, Vector3(0.0, 1.2, 1.6), Vector3(0, 2.9, -2.3), 40)

## DEBUG: Wren in the air, eight candidate poses, seen from where the King stands.
func dbg_pose() -> void:
	arena(true)
	sun(Vector3(-50, 200, 0), Color(0.55, 0.6, 1.0), 0.45)
	light_spot(Vector3(1.8, 3.2, -12.0), Vector3(0, 4.2, 0), Color(1.0, 0.9, 0.78), 4.5, 60, 30, false)
	var names := ["Jump_Full_Long", "Dualwield_Melee_Attack_Chop", "1H_Melee_Attack_Chop", "1H_Ranged_Aiming", "Unarmed_Melee_Attack_Kick", "2H_Melee_Attack_Chop", "Dodge_Forward", "Throw"]
	var hs := []
	for i in 8:
		var h := hero("rogue", Vector3(1.2 if i % 2 == 0 else -1.2, 0.3 + (3 - i / 2) * 2.3, 0), 0)
		h.rotation_degrees.x = -22
		h._held = true; h._anim.play(names[i]); h._anim.speed_scale = 0.0
		hs.append(h)
	for j in 4:
		at(j * 0.1, func():
			for i in 8:
				var a: AnimationPlayer = hs[i]._anim
				a.seek(a.get_animation(names[i]).length * [0.2, 0.35, 0.5, 0.65][j], true))
	dof_px = 0.0
	key(0.0, Vector3(0.0, 2.5, -13.0), Vector3(0, 4.6, 0), 40)

## Bend bones on top of whatever animation is playing (degrees, in each bone's own axes).
func bone_bend(v: CharacterVisual, spec: Dictionary) -> void:
	var sk := Art._find_skeleton(v._model)
	v.set_meta("bend", spec)
	if v.has_meta("bend_on"): return
	v.set_meta("bend_on", true)
	v._anim.mixer_applied.connect(func():
		var sp: Dictionary = v.get_meta("bend")
		for bn in sp:
			var bi := sk.find_bone(bn)
			if bi >= 0:
				var e: Vector3 = sp[bn]
				sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi) * Quaternion.from_euler(e * PI / 180.0)))

func dbg_pose2() -> void:
	arena(true)
	sun(Vector3(-50, 200, 0), Color(0.55, 0.6, 1.0), 0.45)
	light_spot(Vector3(1.8, 3.2, -9.0), Vector3(0, 4.2, 0), Color(1.0, 0.9, 0.78), 4.5, 70, 30, false)
	var specs := [
		{"upperleg.l": Vector3(70, 0, 0), "lowerleg.l": Vector3(-90, 0, 0)},
		{"upperleg.l": Vector3(-70, 0, 0), "lowerleg.l": Vector3(90, 0, 0)},
		{"upperleg.l": Vector3(70, 0, 0), "lowerleg.l": Vector3(90, 0, 0), "upperleg.r": Vector3(-30, 0, 0)},
		{"upperleg.l": Vector3(-70, 0, 0), "lowerleg.l": Vector3(-90, 0, 0), "upperleg.r": Vector3(30, 0, 0)}]
	for i in 8:
		var h := hero("rogue", Vector3(1.2 if i % 2 == 0 else -1.2, 0.3 + (3 - i / 2) * 2.3, 0), 0)
		h.rotation_degrees.x = -30
		h._held = true
		if i % 2 == 0:
			h._anim.play("Running_A"); h._anim.speed_scale = 0.0
			h._anim.seek(h._anim.get_animation("Running_A").length * [0.1, 0.35, 0.6, 0.85][i / 2], true)
		else:
			h._anim.play("1H_Ranged_Aiming")
			bone_bend(h, specs[i / 2])
		if i == 0:
			var sk := Art._find_skeleton(h._model); var nm := []
			for b in sk.get_bone_count(): nm.append(sk.get_bone_name(b))
			print("[bones] ", nm)
	dof_px = 0.0
	key(0.0, Vector3(0.0, 2.5, -9.0), Vector3(0, 4.6, 0), 58)

func dbg_pose3() -> void:
	arena(true)
	sun(Vector3(-50, 200, 0), Color(0.55, 0.6, 1.0), 0.45)
	light_spot(Vector3(9.0, 3.2, 1.0), Vector3(0, 4.2, 0), Color(1.0, 0.9, 0.78), 4.5, 70, 30, false)
	var specs := [
		{"upperleg.l": Vector3(70, 0, 0), "lowerleg.l": Vector3(-90, 0, 0)},
		{"upperleg.l": Vector3(-70, 0, 0), "lowerleg.l": Vector3(90, 0, 0)},
		{"upperleg.l": Vector3(70, 0, 0), "lowerleg.l": Vector3(90, 0, 0), "upperleg.r": Vector3(-30, 0, 0)},
		{"upperleg.l": Vector3(-70, 0, 0), "lowerleg.l": Vector3(-90, 0, 0), "upperleg.r": Vector3(30, 0, 0)}]
	for i in 4:
		var h := hero("rogue", Vector3(0, 0.3 + (3 - i) * 2.3, 0), 0)
		h._held = true
		h._anim.play("1H_Ranged_Aiming")
		bone_bend(h, specs[i])
	dof_px = 0.0
	key(0.0, Vector3(8.0, 4.6, 0.0), Vector3(0, 4.6, 0), 60)

# ================================================================== OPENING CINEMATIC (Dec 2026)
func _argf(name: String, def: float) -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="): return float(a.substr(name.length() + 1))
	return def

func game_room(fl: int) -> Room:
	Game.floor_num = fl
	var r := room()
	return r

## PROBE: a real room of floor fl= seen from above, for framing tests.
func probe() -> void:
	var r := game_room(int(_argf("fl", 1)))
	sun(Vector3(-55, 30, 0), Color(0.5, 0.55, 0.95), 0.4)
	key(0.0, Vector3(0, _argf("cy", 9.0), _argf("cz", 8.0)), Vector3(0, 0, _argf("tz", 0.0)), 50)

## A torch that starts dark and bursts alight at `when`.
func late_torch(pos: Vector3, rot_deg: float, when: float, energy := 2.6) -> void:
	prop("torch_mounted", pos, 1.1, rot_deg)
	var fwd := Vector3(sin(deg_to_rad(rot_deg)), 0, cos(deg_to_rad(rot_deg)))
	var fl := Fx.flame(w, Vector2(0.55, 0.9), pos + Vector3(0, 1.25, 0) + fwd * 0.22)
	fl.visible = false
	var l := light_omni(pos + Vector3(0, 1.4, 0) + fwd * 0.6, Color(1.0, 0.55, 0.25), 0.0, 9.0)
	at(when, func():
		fl.visible = true; fl.scale = Vector3.ONE * 0.1
		var tw: Tween = fl.create_tween(); tw.tween_property(fl, "scale", Vector3.ONE * 1.3, 0.12); tw.tween_property(fl, "scale", Vector3.ONE, 0.2)
		var tl: Tween = l.create_tween(); tl.tween_property(l, "light_energy", energy * 2.2, 0.07); tl.tween_property(l, "light_energy", energy, 0.5)
		Fx.sparks(fl.global_position, Color(1.0, 0.7, 0.3)))

## SHOT 1: the crypt wakes. The real floor 1 room in the dark; two torches catch; the camera
## sinks onto the crowned-skull Bone Chain seal in the floor.
func crypt1() -> void:
	var r := game_room(1)
	for l in r._torch_lights: l.light_energy = 0.0; l.set_process(false)
	var env := Game._env
	env.ambient_light_color = Color(0.05, 0.05, 0.1)
	late_torch(Vector3(-5.3, 1.0, 2.6), 90, 0.25)
	late_torch(Vector3(5.3, 1.0, -0.6), -90, 0.6)
	at(0.25, func():
		var tw: Tween = get_tree().create_tween(); tw.tween_property(env, "ambient_light_color", Color(0.16, 0.15, 0.28), 1.2))
	sun(Vector3(-60, 20, 0), Color(0.45, 0.5, 0.9), 0.25)
	light_omni(Vector3(0, 2.2, 0.6), Color(1.0, 0.62, 0.32), 1.4, 5.0).set_meta("seal", true)
	Fx.ambience(w, 6.0, 10.0, 70)
	focus_off = Vector3.ZERO; dof_px = 6.0; dof_clear = 2.5; dof_range = 8.0
	cam_fn = func(tt: float) -> Array:
		var k := clampf(tt / 3.0, 0.0, 1.0); k = 1.0 - pow(1.0 - k, 1.8)
		return [Vector3(0.6, 7.2, 8.6).lerp(Vector3(0.0, 4.1, 3.6), k), Vector3(0.2, 0, -1.2).lerp(Vector3(0, 0, -0.1), k), lerpf(48.0, 44.0, k)]

## SHOT 2: eyes in the dark. Ranks of skeletons stand slumped; their eyes light one row at a
## time, front to back.
func eyes_rows() -> void:
	arena(false)
	U.box(w, Vector3(10.0, 0.02, 9.0), U.mat(Color(0.05, 0.045, 0.07), 0.95), Vector3(0, 0.012, 0.6))   # cover the floor seal under the camera
	Game._env.ambient_light_color = Color(0.05, 0.05, 0.11)
	var rng := RandomNumberGenerator.new(); rng.seed = 21
	var rows := [[-3.0, 4], [-4.6, 6], [-6.3, 8], [-8.1, 10], [-9.9, 12]]
	for ri in rows.size():
		var z: float = rows[ri][0]; var n: int = rows[ri][1]
		for i in n:
			var x := (i - (n - 1) * 0.5) * 1.25 + rng.randf_range(-0.15, 0.15)
			var key := Art.SKELETON_WARRIOR if (ri > 0 and rng.randf() < 0.3) else (Art.SKELETON_ROGUE if (ri > 1 and rng.randf() < 0.2) else Art.SKELETON_MINION)
			var wp: String = ["Skeleton_Blade", "Skeleton_Axe", "Skeleton_Blade"][rng.randi() % 3]
			var m := skel(key, Vector3(x, 0, z + rng.randf_range(-0.2, 0.2)), 180 + rng.randf_range(-12, 12), rng.randf_range(1.85, 2.1), {"weapon": wp})
			var ge := glow_eyes(m)
			sleeper(m)
			wake(m, ge, 0.35 + ri * 0.32 + rng.randf_range(0.0, 0.12))
			army.append(m); army_eyes.append(ge)
	light_spot(Vector3(0, 6.0, -13.0), Vector3(0, 1.0, -3.0), Color(0.45, 0.55, 1.0), 9.0, 40, 24)   # cold back light
	for i in torch_lights.size(): ignite(i, 1.95 + absf(i - 7) * 0.03)
	at(1.95, func(): var tw: Tween = get_tree().create_tween(); tw.tween_property(Game._env, "ambient_light_color", Color(0.2, 0.19, 0.34), 0.5))
	light_spot(Vector3(1.5, 5.0, 5.0), Vector3(0, 1.0, -4.0), Color(0.55, 0.65, 1.0), 4.0, 35, 20, false)   # front fill
	focus_node = army[1]; focus_off = Vector3(0, 1.5, 0); dof_px = 8.0; dof_clear = 2.5; dof_range = 8.0
	cam_fn = func(tt: float) -> Array:
		var k := clampf(tt / 3.2, 0.0, 1.0)
		return [Vector3(0.2, lerpf(3.0, 2.5, k), lerpf(3.4, 2.0, k)), Vector3(0, 1.1, -6.0), 46.0]

## SHOT 4: the King waits. He rises from his throne, roars, and we slam in on his eyes.
func king_wakes() -> void:
	dress()
	var k := seat_king()
	lights_throne()
	light_omni(Vector3(0.6, 1.6, -2.0), Color(1.0, 0.55, 0.4), 1.6, 7.5)
	var ke := eye_rig(k, Color(1.0, 0.35, 0.15))
	eyes(ke, "sleepy")
	focus_node = k; focus_off = Vector3(0, 3.0, 0); dof_px = 9.0; dof_clear = 1.6; dof_range = 5.0
	at(0.15, func(): eyes(ke, "angry"); var tw: Tween = eye_light.create_tween(); tw.tween_property(eye_light, "light_energy", 4.0, 0.3))
	at(0.25, func(): hold(k, "Sit_Chair_StandUp"); k._anim.speed_scale = 1.4; move(k, Vector3(0, 0.55, -7.1), 0.6))
	at(1.15, func():
		anim(k, "Cheer", 1.1)
		eyes(ke, "wide"); eye_flare(ke, 2.2, 0.5)
		shake(1.6)
		Fx.dust(Vector3(0, 0.6, -6.0), 30)
		Fx.shockwave(Vector3(0, 0.6, -6.6), Color(1.0, 0.3, 0.2), 4.5))
	key(0.0, Vector3(0.0, 1.4, 1.2), Vector3(0, 3.0, -7.5), 40)
	key(1.1, Vector3(0.0, 1.6, -0.2), Vector3(0, 3.6, -7.4), 38)
	key(1.45, Vector3(0.0, 3.3, -3.7), Vector3(0, 3.2, -7.4), 32)
	key(2.6, Vector3(0.0, 3.3, -4.0), Vector3(0, 3.2, -7.4), 30)

## The burning chain: links laid one by one from a to b (sagging a little), glowing.
var chain_links: Array = []
var _link_mesh: TorusMesh
var _link_mat: StandardMaterial3D
func chain_hop(a: Vector3, b: Vector3, dur: float) -> void:
	if _link_mesh == null:
		_link_mesh = TorusMesh.new(); _link_mesh.inner_radius = 0.07; _link_mesh.outer_radius = 0.14
		_link_mesh.rings = 12; _link_mesh.ring_segments = 6
		_link_mat = U.mat(Color(1.0, 0.6, 0.2), 0.35, 3.0)
	var d := b - a
	var n := maxi(int(d.length() / 0.19), 2)
	var steps := 6
	for s in steps:
		var tw := get_tree().create_timer(dur * s / steps, true, false, false)
		var from_i := n * s / steps; var to_i := n * (s + 1) / steps
		tw.timeout.connect(func():
			for i in range(from_i, to_i):
				var k := (i + 0.5) / float(n)
				var p := a.lerp(b, k) + Vector3.DOWN * 0.25 * 4.0 * k * (1.0 - k)
				var link := MeshInstance3D.new(); link.mesh = _link_mesh; link.material_override = _link_mat
				w.add_child(link); link.position = p
				link.look_at(p + d, Vector3.UP)
				link.rotate_object_local(Vector3.RIGHT, PI * 0.5)
				if i % 2 == 1: link.rotate_object_local(Vector3.UP, PI * 0.5)
				link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				chain_links.append(link))
	var l := light_omni(a.lerp(b, 0.5), Color(1.0, 0.55, 0.2), 2.5, 4.0)

func burst_skel(m: CharacterVisual, dir: Vector3) -> void:
	fling(m, dir, 2.6, 1.6, 0.6, -280)
	Fx.impact(m.position + Vector3.UP, Color(1.0, 0.6, 0.25), 1.4)
	Fx.bones(m.position)
	Fx.sparks(m.position + Vector3.UP, Color(1.0, 0.7, 0.3))

## SHOT 5: the chain. The Rogue dashes in, time slows, her bolt bursts one skeleton and a
## burning chain leaps through four more.
func chain_shot() -> void:
	arena(true)
	sun(Vector3(-55, 210, 0), Color(0.5, 0.55, 0.95), 0.45)
	light_spot(Vector3(0, 8, 6), Vector3(0, 1, -1), Color(1.0, 0.85, 0.7), 2.4, 45, 20)
	light_spot(Vector3(2.0, 5.0, -3.5), Vector3(-0.3, 1.0, 3.0), Color(1.0, 0.85, 0.7), 2.6, 35, 16)   # face light on the Rogue
	light_omni(Vector3(0.6, 1.8, 1.2), Color(0.6, 0.75, 1.0), 1.4, 5.0)
	build_army([[9.0, 30], [10.4, 34]], false, 17)
	var r := hero("rogue", Vector3(-0.7, 0, 4.6), 0); loop(r, "Idle_Combat")
	r.rim_boost(0.6)
	var spots := [Vector3(-1.2, 0, 0.8), Vector3(1.5, 0, -0.6), Vector3(-0.6, 0, -2.2), Vector3(2.5, 0, -3.2), Vector3(0.2, 0, -5.0)]
	var line := []
	for p in spots:
		var m := skel(Art.SKELETON_WARRIOR if line.size() == 0 else Art.SKELETON_MINION, p, face(p, Vector3(-1.4, 0, 0.6)), 1.95, {"weapon": "Skeleton_Blade"})
		var ge := glow_eyes(m); for g in ge: g.visible = true
		loop(m, "Idle_Combat"); line.append(m)
	for m in line:
		var mm: CharacterVisual = m
		at(0.05, func(): go(mm, mm.position.lerp(Vector3(-0.3, 0, 3.0), 0.1), 1.6))
	var trail := Fx.sparkle_trail(Color(0.4, 0.75, 1.0)); r.add_child(trail); trail.position = Vector3(0, 0.9, 0); trail.emitting = false
	at(0.15, func():
		r.rotation_degrees.y = face(r.position, Vector3(-0.3, 0, 3.0))
		anim(r, "Dodge_Forward", 1.1); trail.emitting = true
		var tw: Tween = r.create_tween(); tw.tween_property(r, "position", Vector3(-0.3, 0, 3.0), 0.4).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		Fx.dust(Vector3(-0.7, 0, 4.6), 14))
	at(0.6, func():
		trail.emitting = false
		var m0: CharacterVisual = line[0]
		r.rotation_degrees.y = face(r.position, m0.position)
		anim(r, "1H_Ranged_Shoot", 1.0)
		slow(0.24))
	var bolt := Node3D.new(); w.add_child(bolt); bolt.visible = false
	U.sphere(bolt, 0.1, U.mat(Color(0.6, 0.9, 1.0), 0.5, 4.0))
	var bt := Fx.sparkle_trail(Color(0.5, 0.85, 1.0)); bolt.add_child(bt)
	at(0.78, func():
		var m0: CharacterVisual = line[0]
		bolt.visible = true; bolt.position = r.position + Vector3(0, 1.0, 0)
		var tw: Tween = bolt.create_tween(); tw.tween_property(bolt, "position", m0.position + Vector3(0, 1.1, 0), 0.07))
	var t_hit := 1.05
	var hop := 0.42    # screen seconds per hop (slow motion)
	for i in line.size():
		var m: CharacterVisual = line[i]
		at(t_hit + i * hop, func():
			if i == 0: bolt.visible = false; shake(1.0)
			var nxt: CharacterVisual = line[i + 1] if i + 1 < line.size() else null
			var dir := (m.position - (line[i - 1] as CharacterVisual).position) if i > 0 else (m.position - r.position)
			if nxt: chain_hop(m.position + Vector3(0, 1.1, 0), nxt.position + Vector3(0, 1.1, 0), hop * 0.24 * 0.9)
			burst_skel(m, Vector3(dir.x, 0, dir.z)))
	at(t_hit + line.size() * hop + 0.05, func(): slow(1.0); shake(1.4))
	at(t_hit + line.size() * hop + 0.5, func():
		for lk in chain_links:
			var lkk: MeshInstance3D = lk
			var tw: Tween = lkk.create_tween(); tw.tween_property(lkk, "scale", Vector3.ZERO, 0.35))
	focus_node = r; focus_off = Vector3(0, 1.0, 0); dof_px = 6.0; dof_clear = 3.0; dof_range = 9.0
	key(0.0, Vector3(2.4, 1.5, -8.0), Vector3(-0.4, 1.1, 3.0), 46)
	key(0.9, Vector3(2.3, 1.45, -7.5), Vector3(-0.3, 1.1, 2.6), 48)
	key(3.6, Vector3(2.4, 1.7, -7.8), Vector3(-0.1, 1.1, 1.0), 52)

func _dbg_near(r: Node, rad: float) -> void:
	for c in r.find_children("*", "Node3D", true, false):
		var n3: Node3D = c
		var gp := n3.global_position
		if Vector2(gp.x, gp.z).length() < rad and c.get_parent() != null: print("[near] ", c.get_path(), " ", c.get_class(), " ", gp)

func dbgseal() -> void:
	var r := game_room(1)
	_dbg_near(r, 2.6)
	key(0.0, Vector3(0, 9.0, 8.0), Vector3(0, 0, 0), 50)

## SHOT 0: the bumper. Two big iron links of the Bone Chain hang in the dark, red-hot, sparks
## coming off them, and cool to gold as the camera slides round them.
var link_mats: Array = []
func bigchain() -> void:
	Game._env.background_color = Color(0.01, 0.008, 0.02)
	Game._env.ambient_light_color = Color(0.05, 0.04, 0.07)
	Game._env.fog_density = 0.0
	Game._env.glow_intensity = 1.0; Game._env.glow_bloom = 0.06
	var root := Node3D.new(); w.add_child(root); root.position = Vector3(0, 1.5, 0)
	var tm := TorusMesh.new(); tm.inner_radius = 0.34; tm.outer_radius = 0.56; tm.rings = 48; tm.ring_segments = 20
	var specs := [[Vector3(0, 0.42, 0), Vector3(90, 0, 0)], [Vector3(0, -0.42, 0), Vector3(90, 90, 0)], [Vector3(0, 1.26, 0), Vector3(90, 90, 0)], [Vector3(0, -1.26, 0), Vector3(90, 0, 0)]]
	for i in specs.size():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.16, 0.12, 0.1); m.metallic = 0.85; m.roughness = 0.35
		m.emission_enabled = true; m.emission = Color(1.0, 0.25, 0.05); m.emission_energy_multiplier = 0.0
		link_mats.append(m)
		var mi := MeshInstance3D.new(); mi.mesh = tm; mi.material_override = m
		root.add_child(mi); mi.position = specs[i][0]; mi.rotation_degrees = specs[i][1]
		mi.scale = Vector3(0.62, 1.0, 1.12)   # long links, not rings
	root.rotation_degrees = Vector3(0, -25, 8)
	var spin := root.create_tween(); spin.tween_property(root, "rotation_degrees:y", 20.0, 2.2).set_trans(Tween.TRANS_SINE)
	var hot := light_omni(Vector3(0, 1.5, 0.9), Color(1.0, 0.4, 0.12), 0.0, 6.0)
	light_spot(Vector3(2.5, 4.0, 3.0), Vector3(0, 1.5, 0), Color(1.0, 0.85, 0.7), 1.6, 30, 12, false)   # key light on the metal
	light_omni(Vector3(-2.0, 2.5, -1.5), Color(0.45, 0.5, 1.0), 1.4, 6.0)                                # cold rim
	# heat: dark -> red-hot (0.15-0.5 s) -> gold, cooling (0.7-1.5 s)
	var tw := get_tree().create_tween()
	tw.tween_method(func(k: float):
		var heat := clampf(k / 0.35, 0.0, 1.0)
		var cool := clampf((k - 0.55) / 0.8, 0.0, 1.0)
		var col := Color(1.0, 0.16, 0.02).lerp(Color(1.0, 0.55, 0.15), cool)
		for mm in link_mats:
			var m2: StandardMaterial3D = mm
			m2.emission = col; m2.emission_energy_multiplier = heat * (1.5 - 1.15 * cool)
			m2.albedo_color = Color(0.16, 0.12, 0.1).lerp(Color(0.85, 0.62, 0.25), cool)
		hot.light_energy = heat * (3.0 - 1.8 * cool)
		hot.light_color = col, 0.0, 2.0, 2.0)
	at(0.2, func(): Fx.sparks(Vector3(0.3, 1.9, 0.3), Color(1.0, 0.6, 0.2)))
	at(0.45, func(): Fx.sparks(Vector3(-0.3, 1.1, 0.3), Color(1.0, 0.6, 0.2)))
	at(0.8, func(): Fx.sparks(Vector3(0.2, 0.6, 0.3), Color(1.0, 0.7, 0.3)))
	focus_node = root; focus_off = Vector3.ZERO; dof_px = 8.0; dof_clear = 0.8; dof_range = 3.0
	key(0.0, Vector3(-0.1, 1.4, 5.8), Vector3(-0.15, 1.45, 0), 40)
	key(2.2, Vector3(-0.45, 1.55, 4.8), Vector3(-0.15, 1.5, 0), 38)

# ================================================================== script v3 "Wake-Up Call"

## Switch off the game's "turn the face to the camera" helper so a pose can be set by hand.
func no_face_cam(v: CharacterVisual) -> void:
	var sk := Art._find_skeleton(v._model)
	for c in sk.get_children():
		if c is SkeletonModifier3D and "pitch_only" in c: c.set("weight", 0.0); (c as SkeletonModifier3D).active = false

## The King asleep on his throne: chin down, crown tipped over one eye, eyes glowing slits, breathing.
var king_head: BoneAttachment3D
var crown_home: Node3D
var king_eye_mat: StandardMaterial3D
func sleeping_king() -> Dictionary:
	throne(Vector3(0, 0, -7.6))
	# the game's own Skeleton King, built exactly as enemies/skeleton_king.gd builds him (the AI sculpt
	# King from the art overhaul, KingModel.dress_ai, with his greatsword)
	var kkey := Art.SKELETON_GOLEM if Art.has_model(Art.SKELETON_GOLEM) else Art.SKELETON_WARRIOR
	var kl := {"eyes": Color(0.02, 0.01, 0.01), "crown": not KingModel.available(), "horns": true, "sculpt": "",
		"hide": ["Skeleton_Warrior_Helmet", "Skeleton_Warrior_Eyes"], "parts": "king", "crown_y": 0.92, "crown_s": 0.85, "crown_tall": 1.6,
		"shape": {"scale": {"chest": Vector3(1.35, 1.1, 1.2), "head": 0.9, "upperarm.l": 1.25, "upperarm.r": 1.25, "upperleg.l": 0.9, "upperleg.r": 0.9}}}
	if KingModel.use_ai():
		kl.horns = false; kl.erase("shape")
	var k := skel(kkey, Vector3(0, 0.55, -7.75), 180, 4.7, kl)
	actors["king"] = k
	no_face_cam(k)
	loop(k, "Sit_Chair_Idle", 0.5)
	bone_bend(k, {"head": Vector3(12, 0, 14)})
	var ke: Dictionary
	if KingModel.use_ai():
		# his crown is part of the sculpt: cut it off the mesh so it can fly (split_ai_crown)
		crown = split_ai_crown(k, KING_CROWN_CUT)
		crown_home = Node3D.new(); crown.get_parent().add_child(crown_home); crown_home.transform = crown.transform
		crown.position += KING_TIP_POS; crown.rotation_degrees = KING_TIP_ROT    # slipped to one side in his sleep
		ke = eye_rig(k, Color(1.0, 0.32, 0.12), 2.2, KING_EYE_SIZE)
		for i in 2:     # the glowing eyes go exactly where the sculpt's ember eyes are
			var d: Vector3 = ai_king_eyes[i] + KING_EYE_FWD - (ke.home[i] as Vector3)
			for key in ["glow", "halo", "lid", "brow"]:
				(ke[key][i] as Node3D).position += d
			ke.home[i] = ai_king_eyes[i] + KING_EYE_FWD
		ai_king_eye_mat.emission_energy_multiplier = 0.0
		ai_king_eye_mat.albedo_color = Color(0.06, 0.02, 0.02)
	else:
		crown = loose_crown(k, 0.92, 0.85, 1.6)
		crown_home = Node3D.new(); crown.get_parent().add_child(crown_home); crown_home.transform = crown.transform
		crown.position += Vector3(0.16, -0.1, 0.06); crown.rotation_degrees = Vector3(8, 0, 20)
		ke = eye_rig(k, Color(1.0, 0.32, 0.12), 2.2, 0.9)
		for i in 2:
			var d := Vector3((-1.0 if i == 0 else 1.0) * 0.018, 0.06, 0.07)
			for key in ["glow", "halo", "lid", "brow"]:
				(ke[key][i] as Node3D).position += d
			ke.home[i] = (ke.home[i] as Vector3) + d
		king_eye_mat = BossBodies._m("king_eye") as StandardMaterial3D
		king_eye_mat.albedo_color = Color(0.08, 0.015, 0.01)
	eyes(ke, "squint"); eyes_asleep(ke, true)
	# his greatsword stands point-down in the floor beside the throne while he sleeps
	var sk0 := Art._find_skeleton(k._model)
	var ssc := sk0.global_transform.basis.get_scale().x
	for c in sk0.get_children():
		if c is BoneAttachment3D and (c as BoneAttachment3D).bone_name == "handslot.r":
			for m in c.get_children():
				if m is MeshInstance3D:
					c.remove_child(m); w.add_child(m)
					var b := Basis(Vector3.RIGHT, PI).rotated(Vector3.BACK, deg_to_rad(-9.0)).scaled(Vector3.ONE * ssc)
					m.global_transform = Transform3D(b, Vector3(-2.05, 2.15 * ssc * 0.92, -6.9))
	var sk := Art._find_skeleton(k._model)
	king_head = BoneAttachment3D.new(); sk.add_child(king_head); king_head.bone_name = "head"
	var br := k.create_tween().set_loops()
	br.tween_property(k, "scale", Vector3(1.0, 1.025, 1.0), 1.1).set_trans(Tween.TRANS_SINE)
	br.tween_property(k, "scale", Vector3.ONE, 1.1).set_trans(Tween.TRANS_SINE)
	eye_light = light_omni(Vector3(0, 4.0, -6.9), Color(1.0, 0.2, 0.1), 0.2, 3.0)
	return {"k": k, "ke": ke, "br": br}


## The sculpted King (art overhaul) wears his crown as part of one skinned mesh. This cuts every
## triangle above `ycut` (mesh units, rest pose) plus the velvet cap and gold top surfaces off the
## body and rebuilds them as a plain mesh on the head bone, so the crown can be knocked off and put
## back exactly. The skull under it is only open on top, which the low cameras never see.
const KING_CROWN_CUT := 1.93
const KING_TIP_POS := Vector3(0.07, -0.05, 0.03)
const KING_TIP_ROT := Vector3(6, 0, 17)
const KING_EYE_SIZE := 0.85
const KING_EYE_FWD := Vector3(0, 0.0, 0.13)
var ai_king_eyes: Array = []
var ai_king_eye_mat: StandardMaterial3D
var ai_king_eye_col: Color
var ai_king_eye_glow := 1.0
func split_ai_crown(k: CharacterVisual, ycut: float) -> Node3D:
	var sk := Art._find_skeleton(k._model)
	var mi: MeshInstance3D = null
	for c in sk.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).visible and (c as MeshInstance3D).mesh and (c as MeshInstance3D).skin:
			mi = c
	var bind := Transform3D()
	for i in mi.skin.get_bind_count():
		var bn := mi.skin.get_bind_name(i)
		if bn == "" and mi.skin.get_bind_bone(i) >= 0: bn = sk.get_bone_name(mi.skin.get_bind_bone(i))
		if bn == "head": bind = mi.skin.get_bind_pose(i)
	var old: ArrayMesh = mi.mesh
	var body := ArrayMesh.new()
	var cv := PackedVector3Array(); var cn := PackedVector3Array(); var cu := PackedVector2Array()
	var crown_surfs: Array = []     # [verts, normals, uvs, indices, material]
	var body_mats: Array = []
	for si in old.get_surface_count():
		var arr := old.surface_get_arrays(si)
		var mat: Material = mi.get_surface_override_material(si)
		if mat == null: mat = old.surface_get_material(si)
		var mname := (old.surface_get_material(si).resource_name if old.surface_get_material(si) else "")
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if mname == "kp_eye":
			ai_king_eye_mat = (mat.duplicate() if mat else StandardMaterial3D.new()) as StandardMaterial3D
			ai_king_eye_col = ai_king_eye_mat.albedo_color
			ai_king_eye_glow = ai_king_eye_mat.emission_energy_multiplier if ai_king_eye_mat.emission_enabled else 1.0
			ai_king_eye_mat.emission_enabled = true
			if not (ai_king_eye_mat.emission as Color).r > 0.0: ai_king_eye_mat.emission = ai_king_eye_col
			mat = ai_king_eye_mat
			var l := Vector3.ZERO; var r := Vector3.ZERO; var nl := 0; var nr := 0
			for v in vs:
				if v.x < 0.0: l += v; nl += 1
				else: r += v; nr += 1
			ai_king_eyes = [bind * (l / maxf(nl, 1)), bind * (r / maxf(nr, 1))]   # head-bone space; side 0 = -x
		var bi := PackedInt32Array(); var ci := PackedInt32Array()
		var whole := mname == "kp_velvet" or mname == "kp_gold"
		for t in range(0, idx.size(), 3):
			var up := whole or (vs[idx[t]].y > ycut and vs[idx[t + 1]].y > ycut and vs[idx[t + 2]].y > ycut)
			if up: ci.append_array([idx[t], idx[t + 1], idx[t + 2]])
			else: bi.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if bi.size() > 0:
			var a2 := arr.duplicate(); a2[Mesh.ARRAY_INDEX] = bi
			body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2, [], {}, old.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			body_mats.append(mat)
		if ci.size() > 0:
			var tv := PackedVector3Array(); var tn := PackedVector3Array()
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for i in vs.size():
				tv.append(bind * vs[i]); tn.append((bind.basis * ns[i]).normalized())
			crown_surfs.append([tv, tn, arr[Mesh.ARRAY_TEX_UV], ci, mat])
	mi.mesh = body
	for i in body_mats.size(): mi.set_surface_override_material(i, body_mats[i])
	# the crown: centred on itself so it tips and spins about its own middle
	var cen := Vector3.ZERO; var cnt := 0
	for cs in crown_surfs:
		for i in (cs[3] as PackedInt32Array): cen += (cs[0] as PackedVector3Array)[i]; cnt += 1
	cen /= maxf(cnt, 1)
	var cm := ArrayMesh.new()
	for cs in crown_surfs:
		var tv: PackedVector3Array = cs[0]
		for i in tv.size(): tv[i] -= cen
		var a3 := []; a3.resize(Mesh.ARRAY_MAX)
		a3[Mesh.ARRAY_VERTEX] = tv; a3[Mesh.ARRAY_NORMAL] = cs[1]; a3[Mesh.ARRAY_TEX_UV] = cs[2]; a3[Mesh.ARRAY_INDEX] = cs[3]
		cm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a3)
		cm.surface_set_material(cm.get_surface_count() - 1, cs[4])
	var att := BoneAttachment3D.new(); sk.add_child(att); att.bone_name = "head"
	var c := Node3D.new(); att.add_child(c); c.position = cen
	var cmi := MeshInstance3D.new(); cmi.mesh = cm; c.add_child(cmi)
	return c

## Truly asleep: no glow at all, only the dim lids (eyes(...) later wakes them).
func eyes_asleep(r: Dictionary, on: bool) -> void:
	for i in 2:
		(r.glow[i] as Node3D).visible = not on
		(r.halo[i] as Node3D).visible = not on

## SHOT 5 "bonk": a skeleton drops out of the dark onto the sleeping King's head. The crown flies
## up, spins, drops back on crooked. Silence. His eyes ignite; he rises and roars at the camera.
func bonk() -> void:
	dress()
	var s := sleeping_king()
	var k: CharacterVisual = s.k; var ke: Dictionary = s.ke
	light_spot(Vector3(0, 9, -1.5), Vector3(0, 2.5, -7.4), Color(1.0, 0.78, 0.55), 2.4, 30, 22)
	light_omni(Vector3(0, 4.5, -10.2), Color(0.55, 0.3, 1.0), 4.0, 8)
	light_omni(Vector3(0.8, 3.0, -4.0), Color(1.0, 0.65, 0.5), 1.4, 6.0)    # face light
	sun(Vector3(-50, 25, 0), Color(0.5, 0.55, 0.95), 0.3)
	var m := minion(Vector3(0.3, 9.5, -7.3), 200, 1.9)
	no_face_cam(m)
	hold(m, "Jump_Idle")
	var me := eye_rig(m); eyes(me, "huge")
	var ml := OmniLight3D.new(); ml.light_color = Color(1.0, 0.75, 0.5); ml.light_energy = 2.6; ml.omni_range = 2.6
	ml.position = Vector3(0, 1.0, 0.9); m.add_child(ml)    # so the falling skeleton reads against the dark
	var t_hit := 0.8
	at(0.3, func():
		var start := m.position
		var tw: Tween = m.create_tween()
		tw.tween_method(func(kk: float):
			var end := king_head.global_position + Vector3(0, 1.3, 0.1)
			m.position = start.lerp(end, kk * kk)
			m.rotation_degrees = Vector3(kk * 30.0, 200 + kk * 160.0, kk * 20.0), 0.0, 1.0, t_hit - 0.3))
	at(t_hit, func():
		(s.br as Tween).kill(); k.scale = Vector3.ONE
		squash(k, 0.08); shake(1.2)
		Fx.impact(king_head.global_position + Vector3(0, 1.2, 0.2), Color(1.0, 0.9, 0.7), 1.2)
		Fx._burst(king_head.global_position + Vector3(0, 1.2, 0), 16, Color(1.0, 0.95, 0.85), 0.05, 3.0, 0.5, 2.0, false, "dot")
		bone_bend(k, {"head": Vector3(20, 0, 6)})
		hold(m, "Death_A"); eyes(me, "squint")
		var st := m.position; var en := Vector3(2.7, 0.55, -5.2)
		var tw: Tween = m.create_tween()
		tw.tween_method(func(kk: float):
			m.position = st.lerp(en, kk) + Vector3.UP * 1.4 * 4.0 * kk * (1.0 - kk)
			m.rotation_degrees.x = -kk * 300.0, 0.0, 1.0, 0.55)
		tw.tween_callback(func():
			Fx.bones(m.position); Fx.dust(m.position, 16); m.visible = false)
		var g := crown.global_transform
		var par := crown.get_parent()
		par.remove_child(crown); w.add_child(crown); crown.global_transform = g
		var c0 := crown.global_position
		var ct: Tween = crown.create_tween()
		var q0 := crown.global_basis.get_rotation_quaternion()
		ct.tween_method(func(kk: float):
			var home := crown_home.global_transform
			crown.global_position = c0.lerp(home.origin, kk) + Vector3.UP * 2.2 * 4.0 * kk * (1.0 - kk)
			var spin := q0 * Quaternion(Vector3.RIGHT, kk * TAU * 2.0) * Quaternion(Vector3.UP, kk * TAU)
			var wgt := clampf((kk - 0.72) / 0.28, 0.0, 1.0)
			crown.quaternion = spin.slerp(home.basis.get_rotation_quaternion(), wgt * wgt * (3.0 - 2.0 * wgt))
			crown.scale = Vector3.ONE * home.basis.get_scale().x, 0.0, 1.0, 0.95)
		ct.tween_callback(func():
			w.remove_child(crown); par.add_child(crown); crown.transform = crown_home.transform
			Fx._burst(crown.global_position, 14, Color(1.0, 0.85, 0.3), 0.04, 2.0, 0.5, 2.5, false, "dot")))
	at(1.15, func(): bone_bend(k, {"head": Vector3(10, 0, 10)}))
	# beat of silence ... then the eyes open, and burn
	at(2.2, func():
		bone_bend(k, {"head": Vector3(-4, 0, 0)})
		eyes_asleep(ke, false)
		var tk: Tween = k.create_tween()
		if ai_king_eye_mat:
			tk.tween_property(ai_king_eye_mat, "albedo_color", ai_king_eye_col, 0.12)
			tk.parallel().tween_property(ai_king_eye_mat, "emission_energy_multiplier", ai_king_eye_glow * 3.0, 0.12)
		else:
			tk.tween_property(king_eye_mat, "albedo_color", Color(1.0, 0.25, 0.15), 0.12)
		eyes(ke, "angry", 0.08); eye_flare(ke, 2.8, 0.6)
		var tw: Tween = eye_light.create_tween(); tw.tween_property(eye_light, "light_energy", 4.5, 0.25))
	at(2.6, func(): hold(k, "Sit_Chair_StandUp"); k._anim.speed_scale = 1.5; move(k, Vector3(0, 0.55, -7.1), 0.55))
	at(3.3, func():
		anim(k, "Cheer", 1.1)
		eyes(ke, "wide"); eye_flare(ke, 2.2, 0.8)
		shake(1.8)
		Fx.dust(Vector3(0, 0.6, -6.0), 30)
		Fx.shockwave(Vector3(0, 0.6, -6.6), Color(1.0, 0.3, 0.2), 4.5))
	focus_node = k; focus_off = Vector3(0, 3.0, 0); dof_px = 7.0; dof_clear = 2.0; dof_range = 6.0
	key(0.0, Vector3(0.0, 2.6, 2.8), Vector3(0, 3.9, -7.5), 50)
	key(0.8, Vector3(0.0, 2.6, 2.3), Vector3(0, 4.0, -7.5), 50)
	key(1.3, Vector3(0.0, 2.7, 2.0), Vector3(0, 3.6, -7.5), 48)
	key(2.1, Vector3(0.0, 3.3, -0.6), Vector3(0, 3.75, -7.5), 40)
	key(2.5, Vector3(0.0, 3.4, -1.0), Vector3(0, 3.75, -7.5), 38)
	key(3.25, Vector3(0.0, 2.3, 0.9), Vector3(0, 4.3, -7.4), 42)
	key(3.6, Vector3(0.0, 4.2, -0.6), Vector3(0, 4.45, -7.3), 41)
	key(4.4, Vector3(0.0, 4.2, -1.2), Vector3(0, 4.45, -7.3), 38)

## SHOT 1 "deep down": the King asleep in the dark, breathing; one torch flickers. Slow push in.
func king_sleep() -> void:
	dress()
	var s := sleeping_king()
	Game._env.ambient_light_color = Color(0.07, 0.06, 0.13)
	light_spot(Vector3(0, 9, -1.5), Vector3(0, 2.5, -7.4), Color(0.72, 0.78, 1.0), 2.0, 26, 22)
	light_omni(Vector3(0, 4.5, -10.2), Color(0.55, 0.3, 1.0), 3.0, 8)
	light_omni(Vector3(0.9, 3.6, -5.0), Color(1.0, 0.62, 0.42), 1.7, 5.0)    # candle-warm face light
	light_omni(Vector3(-2.2, 2.0, -6.0), Color(1.0, 0.55, 0.25), 1.2, 4.0)   # candle side glow
	focus_node = s.k; focus_off = Vector3(0, 3.0, 0); dof_px = 8.0; dof_clear = 1.8; dof_range = 5.0
	key(0.0, Vector3(1.6, 1.4, 3.6), Vector3(0, 3.0, -7.5), 44)
	key(2.8, Vector3(0.7, 2.2, -0.6), Vector3(0, 3.4, -7.5), 40)

## SHOT 2 "the top": floor 1, rows of sleeping skeletons face the gate. The gate blasts open in
## light, the Rogue skids in, and the skeletons' eyes switch on in a wave from front to back.
var gate_spot: SpotLight3D
func door_top() -> void:
	dress(0.01)
	Game._env.ambient_light_color = Color(0.05, 0.05, 0.1)
	for l in w.find_children("*", "SpotLight3D", true, false):
		if (l as SpotLight3D).light_energy < 0.1: gate_spot = l
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var rows := [[5.6, 4], [4.0, 5], [2.4, 6], [0.8, 6], [-0.8, 7], [-2.4, 7], [-4.0, 8]]
	for ri in rows.size():
		var z: float = rows[ri][0]; var n: int = rows[ri][1]
		for i in n:
			var x := (i - (n - 1) * 0.5) * 1.3 + rng.randf_range(-0.15, 0.15)
			if absf(x) < 0.7 and ri == 0: continue
			var key := Art.SKELETON_WARRIOR if rng.randf() < 0.25 else Art.SKELETON_MINION
			var wp: String = ["Skeleton_Blade", "Skeleton_Axe", "Skeleton_Blade"][rng.randi() % 3]
			var p := Vector3(x, 0, z + rng.randf_range(-0.2, 0.2))
			var m := skel(key, p, 180 + rng.randf_range(-12, 12), rng.randf_range(1.85, 2.05), {"weapon": wp})
			var ge := glow_eyes(m)
			sleeper(m)
			wake(m, ge, 1.0 + ri * 0.17 + rng.randf_range(0.0, 0.08))
			army.append(m)
	var r := hero("rogue", Vector3(0.3, 0, 11.0), 180)
	r.rim_boost(0.8)
	at(0.35, func():
		if gate_spot: var tw: Tween = gate_spot.create_tween(); tw.tween_property(gate_spot, "light_energy", 14.0, 0.06); tw.tween_property(gate_spot, "light_energy", 6.0, 0.6)
		shake(1.2); Fx.dust(Vector3(0, 0, 10.0), 40)
		var tw2: Tween = get_tree().create_tween(); tw2.tween_property(Game._env, "ambient_light_color", Color(0.16, 0.15, 0.27), 0.5)
		go(r, Vector3(-0.3, 0, 6.8), 5.0, "Idle_Combat"))
	light_omni(Vector3(0.3, 2.0, 7.0), Color(1.0, 0.8, 0.6), 1.2, 6.0)
	focus_node = r; focus_off = Vector3(0, 1.2, 0); dof_px = 6.0; dof_clear = 3.5; dof_range = 9.0
	key(0.0, Vector3(1.3, 3.0, 10.2), Vector3(0, 1.0, 3.0), 54)
	key(0.4, Vector3(1.3, 3.0, 10.2), Vector3(0, 1.0, 3.0), 54)
	key(2.8, Vector3(1.1, 3.2, 9.9), Vector3(0, 0.9, 2.0), 50)

## A dark pit in the floor with a broken rim (where things fall down to the next floor).
func pit(c: Vector3, rad := 1.15) -> void:
	var black := U.unlit(Color(0.0, 0.0, 0.0))
	var d := U.cylinder(w, rad, 0.02, black, c + Vector3(0, 0.005, 0))
	var rim := U.mat(Color(0.16, 0.13, 0.2), 0.95)
	for i in 14:
		var a := i / 14.0 * TAU
		var b := U.box(w, Vector3(0.5, 0.18, 0.28), rim, c + Vector3(cos(a) * (rad + 0.08), 0.06, sin(a) * (rad + 0.08)))
		b.rotation.y = -a + PI * 0.5
	prop("rubble_half", c + Vector3(rad + 0.5, 0, 0.3), 0.5, 40)
	prop("rubble_large", c + Vector3(-rad - 0.4, 0, -0.5), 0.6, 120)

## SHOT 3 "the chain": like chain_shot, but the last skeleton is knocked into a pit at the camera.
func chain_pit() -> void:
	chain_shot()
	var last: CharacterVisual = null
	var pc := Vector3(0.6, 0, -6.6)
	pit(pc)
	# find the last skeleton of the line (the one at (0.2, 0, -5.0))
	for c in w.get_children():
		if c is CharacterVisual and (c as Node3D).position.distance_to(Vector3(0.2, 0, -5.0)) < 0.6: last = c
	if last == null: return
	# replace its burst (the 5th cue in the chain) with a knock into the pit
	var t_last := 1.05 + 4 * 0.42
	for cue in cues:
		if absf(cue[0] - t_last) < 0.001: cue[1] = func():
			Fx.impact(last.position + Vector3.UP, Color(1.0, 0.6, 0.25), 1.4)
			Fx.sparks(last.position + Vector3.UP, Color(1.0, 0.7, 0.3))
			hold(last, "Jump_Idle"); no_face_cam(last)
			var st := last.position
			var tw: Tween = last.create_tween()
			tw.tween_method(func(kk: float):
				var a := minf(kk / 0.45, 1.0)
				var p := st.lerp(pc, a) + Vector3.UP * 1.6 * 4.0 * a * (1.0 - a)
				if kk > 0.45: p.y = -3.5 * pow((kk - 0.45) / 0.55, 1.6)
				last.position = p
				last.rotation_degrees = Vector3(kk * 300.0, 0, kk * 90.0), 0.0, 1.0, 1.2)
	# then the camera tips down to watch it go into the pit
	keys.clear()
	key(0.0, Vector3(2.4, 1.5, -8.0), Vector3(-0.4, 1.1, 3.0), 46)
	key(0.9, Vector3(2.3, 1.45, -7.5), Vector3(-0.3, 1.1, 2.6), 48)
	key(2.75, Vector3(2.4, 1.6, -7.7), Vector3(-0.2, 1.1, 1.6), 50)
	key(3.2, Vector3(1.7, 3.4, -9.6), Vector3(0.5, 0.4, -6.0), 52)
	key(4.4, Vector3(1.5, 3.7, -9.4), Vector3(0.6, -0.4, -6.5), 48)

## SHOT 4 "the fall": the knocked skeleton tumbles down through the floors (5, 7, 9, 10), the camera
## falling with it, looking down at it and at each floor rushing up.
const FALL_GAP := 16.0
const FALL_FLOORS := [5, 7, 9, 10]
func fall() -> void:
	Game._env.fog_density = 0.0
	for i in FALL_FLOORS.size():
		Room.current = null
		var r := game_room(FALL_FLOORS[i])
		r.position.y = -FALL_GAP * (i + 1)
	Room.current = null
	sun(Vector3(-60, 30, 0), Color(0.6, 0.62, 0.9), 0.6)
	var m := minion(Vector3(0, -2.0, 0), 0, 1.9)
	no_face_cam(m)
	loop(m, "Jump_Idle", 1.0)
	var me := eye_rig(m); eyes(me, "huge")
	var dur := 3.2
	var depth := FALL_GAP * FALL_FLOORS.size() + 4.0
	var tw: Tween = m.create_tween()
	tw.tween_method(func(kk: float):
		m.position = Vector3(sin(kk * 9.0) * 0.4, -2.0 - depth * kk, cos(kk * 7.0) * 0.4)
		m.rotation_degrees = Vector3(kk * 540.0, kk * 400.0, sin(kk * 11.0) * 40.0), 0.0, 1.0, dur)
	light_omni(Vector3.ZERO, Color(1.0, 0.8, 0.6), 1.5, 6.0).reparent(m, false)
	focus_node = m; focus_off = Vector3(0, 0.9, 0); dof_px = 5.0; dof_clear = 3.0; dof_range = 10.0
	cam_fn = func(tt: float) -> Array:
		var mp := m.global_position
		return [mp + Vector3(0.3, 4.2, 0.9), mp + Vector3(0, -3.0, 0), 62.0]

## SHOT 6 "after it": the Rogue at the edge of the pit looks down, gulps, looks up at us,
## grins, and jumps in.
func rogue_jump() -> void:
	var pc := Vector3(0, 0, 2.0)
	var fm := Room._floor_material(Floors.current())
	var hs := 1.35
	for sp in [[Vector3(0, -0.15, pc.z - hs - 6.0), Vector3(20, 0.3, 12)], [Vector3(0, -0.15, pc.z + hs + 6.0), Vector3(20, 0.3, 12)],
			[Vector3(-hs - 6.0, -0.15, pc.z), Vector3(12, 0.3, hs * 2.0)], [Vector3(hs + 6.0, -0.15, pc.z), Vector3(12, 0.3, hs * 2.0)]]:
		U.box(w, sp[1], fm, sp[0])
	U.box(w, Vector3(30, 0.4, 30), U.mat(Color(0.03, 0.025, 0.05), 1.0), Vector3(0, 9.0, 0))
	for p in [Vector3(-3.5, 0, -1.5), Vector3(3.5, 0, -1.5), Vector3(-3.5, 0, 6.0), Vector3(3.5, 0, 6.0)]:
		prop("pillar_decorated", p, 6.2)
		torch(p + Vector3(-signf(p.x) * 0.95, 1.4, 0), -signf(p.x) * 90.0, 2.4)
	Fx.ambience(w, 6.0, 10.0, 40)
	var stone := U.mat(Color(0.12, 0.1, 0.15), 0.95)
	var black := U.unlit(Color(0, 0, 0))
	U.cylinder(w, 1.25, 0.02, black, pc + Vector3(0, -2.5, 0))
	for j in 2:
		for i in 16:
			var a := i / 16.0 * TAU
			var b := U.box(w, Vector3(0.5, 1.2, 0.3), stone, pc + Vector3(cos(a) * 1.3, -0.6 - j * 1.2, sin(a) * 1.3))
			b.rotation.y = -a + PI * 0.5
	var rim := U.mat(Color(0.16, 0.13, 0.2), 0.95)
	for i in 16:
		var a := i / 16.0 * TAU
		var b := U.box(w, Vector3(0.55, 0.18, 0.3), rim, pc + Vector3(cos(a) * 1.42, 0.06, sin(a) * 1.42))
		b.rotation.y = -a + PI * 0.5
	var camp := pc + Vector3(0.7, 1.45, -2.9)
	var r := hero("rogue", pc + Vector3(0, 0, 1.55), 0)
	r.rotation_degrees.y = face(r.position, Vector3(camp.x, 0, camp.z))
	r.rim_boost(0.8)
	loop(r, "Idle", 1.0)
	no_face_cam(r)
	bone_bend(r, {"head": Vector3(32, 0, 0), "spine": Vector3(14, 0, 0)})
	light_spot(pc + Vector3(1.2, 2.6, -2.0), pc + Vector3(0, 1.2, 1.5), Color(1.0, 0.85, 0.7), 3.0, 30, 10)
	light_omni(pc + Vector3(-1.5, 2.0, 3.5), Color(0.5, 0.6, 1.0), 1.4, 6.0)
	at(0.6, func(): squash(r, 0.1); anim(r, "Hit_B", 0.7))
	at(1.15, func(): bone_bend(r, {"head": Vector3(-6, 0, 0)}))
	at(1.35, func(): anim(r, "Cheer", 1.4))
	at(2.05, func():
		bone_bend(r, {})
		anim(r, "Jump_Start", 1.3)
		var st := r.position
		var tw: Tween = r.create_tween()
		tw.tween_method(func(kk: float):
			r.position = st.lerp(pc + Vector3(0, -2.6, 0), kk * kk) + Vector3.UP * 0.9 * 4.0 * kk * (1.0 - kk), 0.0, 1.0, 0.6)
		Fx.dust(st, 14))
	focus_node = r; focus_off = Vector3(0, 1.2, 0); dof_px = 6.0; dof_clear = 1.5; dof_range = 5.0
	key(0.0, camp, pc + Vector3(0, 0.9, 1.4), 44)
	key(1.9, camp + Vector3(0, -0.05, 0.25), pc + Vector3(0, 1.0, 1.4), 40)
	key(2.7, camp + Vector3(0, -0.3, 0.3), pc + Vector3(0, -0.4, 0.6), 44)

## probe: the new King's cut crown, lifted above his head, seen from the front and a little above
func king_probe() -> void:
	dress()
	var s := sleeping_king()
	light_spot(Vector3(0, 9, -1.5), Vector3(0, 2.5, -7.4), Color(1.0, 0.85, 0.7), 3.0, 30, 22)
	light_omni(Vector3(0.8, 4.0, -4.0), Color(1.0, 0.8, 0.6), 2.0, 7.0)
	var ua := OS.get_cmdline_user_args()
	if "lift" in ua: at(0.3, func(): crown.position.y += 0.9)
	if "stand" in ua: hold(s.k, "Idle"); bone_bend(s.k, {})
	if "home" in ua: at(0.3, func(): crown.transform = crown_home.transform)
	if "awake" in ua: at(0.4, func():
		eyes_asleep(s.ke, false); eyes(s.ke, "angry", 0.05)
		ai_king_eye_mat.albedo_color = ai_king_eye_col; ai_king_eye_mat.emission_energy_multiplier = ai_king_eye_glow)
	if "low" in ua: key(0.0, Vector3(0.0, 2.6, -1.0), Vector3(0, 3.8, -7.5), 45)
	else: key(0.0, Vector3(0.0, 5.2, -2.0), Vector3(0, 4.0, -7.5), 45)

