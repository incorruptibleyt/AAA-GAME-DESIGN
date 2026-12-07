extends Node
## The framing probe (robot only: the autoplay robot adds it when FRAMEPROBE is set).
## Every fifth of a second of a fight it measures what a player sees:
##  - where the hero stands on the screen against the top bar and the DASH/special buttons,
##  - how much of the screen shows the floor past the near wall (no fight in it),
##  - whether a boss stands between the camera and the hero, and if the "you are here"
##    mark shows then,
##  - every second, HUD words drawn over other HUD words.
## It prints a FRAMEPROBE summary line every 30 seconds and when the run ends, and saves a
## few pictures of the worst moments to `out_dir` (probe_*.png).

var out_dir := ""
const EVERY := 0.2
var _t := 0.0
var _hud_t := 0.0
var _print_t := 0.0
var n := 0
var feet_sum := 0.0
var band := 0         # hero's feet between 38% and 68% of the screen height
var under_top := 0    # hero's head under the top bar (or the boss bar)
var on_buttons := 0   # hero's body over DASH or the special
var dead_sum := 0.0   # share of the screen past the near wall
var dead_big := 0     # samples with more than 12% of the screen past the near wall
var boss_n := 0
var covered := 0      # a boss between the camera and the hero
var covered_mark := 0 # ... and the mark showed
var inside := 0       # hero's feet inside a boss's body box
var hud_n := 0
var overlaps := {}    # "A | B" -> count
var _saved := {}
var _cam_last := Vector3.INF
var jerk := 0
var deck_sum := 0.0   # share of the screen past the near wall ABOVE the buttons' top (what shows as empty floor)
var deck_big := 0     # samples with more than 5% of it
var mid := 0          # hero's feet in the middle third (33% to 67%)
var crowd := 0        # an ordinary enemy between the camera and the hero
var num_n := 0        # damage numbers seen
var num_under := 0    # ... drawn up under the top HUD (score box, multiplier, boss bar)
var face_n := 0       # boss samples with a head bone
var face_ok := 0      # ... where the face points within 55 degrees of the camera
var face_sum := 0.0   # degrees
var face_by := {}     # boss name -> [samples, ok, sum]
var crowd_mark := 0         # samples where the camera jumped more than 0.6 m in a fifth of a second
# Pass gates (the road-to-9.5 plan, Nov 29 2026): each is a yes/no a player would see.
var bface_n := 0      # boss samples with a head bone
var bface_ok := 0     # ... with the boss's eyes on screen, below the top HUD and above the buttons
var bface_by := {}    # boss name -> [samples, ok, first-3-seconds samples, first-3-seconds ok]
var _boss_since := {} # boss id -> msec first seen
var tag_n := 0        # samples with 1+ elite tag showing
var tag_clash := 0    # ... where two tags overlap on screen
var tag_on_hero := 0  # ... where a tag sits on the hero's body
var fade_n := 0       # checks of a full black fade
var fade_leak := 0    # ... with something bright drawn over it
var _black_k := 0
var _fade_t := 0.0
var _warm_quiet := 0.5   # (and at the start: the first picture read can be the launch screen's last)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_t += delta
	_hud_t += delta
	_print_t += delta
	if _print_t >= 15.0:
		_print_t = 0.0
		report("so far")
	# (the launch's "Waking the dead..." bar is meant to be there; the picture read here is the
	# last drawn frame, so the check waits a moment after the warm-up ends)
	_warm_quiet = 0.3 if Warmup.busy else maxf(_warm_quiet - delta, 0.0)
	_fade_t += delta
	if _fade_t >= 0.03:
		_fade_t = 0.0
		_fade_check()
	if _t < EVERY:
		return
	_t = 0.0
	if not _fight_on():
		_cam_last = Vector3.INF
		return
	_sample()
	if _hud_t >= 1.0:
		_hud_t = 0.0
		_hud_overlaps()


func _exit_tree() -> void:
	report("end")


func _fight_on() -> bool:
	if Game.state != Game.State.PLAYING or get_tree().paused or Game.hero == null or Game.hero.dead:
		return false
	if DoorHall.showing() or Game._intro_focus or Game._snap_pull or Game._lobby > 0.0:   # (_snap_pull: the one frame an entrance ends on, before the fight camera takes over)
		return false
	return Game._camera != null


func _sample() -> void:
	var cam: Camera3D = Game._camera
	var h: Hero = Game.hero
	var vs := get_viewport().get_visible_rect().size
	var feet := cam.unproject_position(h.global_position)
	var head := cam.unproject_position(h.global_position + Vector3.UP * 1.9)
	n += 1
	feet_sum += feet.y / vs.y
	var fy := feet.y / vs.y
	if fy >= 0.38 and fy <= 0.68:
		band += 1
	if fy >= 0.333 and fy <= 0.667:
		mid += 1
	var top := Game.hud.fight_top()
	_numbers(cam, top)
	if head.y < top:
		under_top += 1
		_save("under_top")
	var body := Rect2(Vector2(feet.x - 30.0, head.y), Vector2(60.0, maxf(feet.y - head.y, 10.0)))
	var br: Rect2 = Game.hud.button_rect()
	if br.size != Vector2.ZERO and br.intersects(body):
		on_buttons += 1
		_save("on_buttons")
	# the floor past the near wall, at the middle of the screen
	var cx := cam.global_position.x
	var wall := cam.unproject_position(Vector3(cx, 0, Room.HALF_L + 0.6))
	var dead := clampf((vs.y - wall.y) / vs.y, 0.0, 1.0)
	dead_sum += dead
	if dead > 0.12:
		dead_big += 1
		_save("dead_floor")
	var deck_top := vs.y * 0.83 if br.size == Vector2.ZERO else br.position.y
	var above := clampf((deck_top - wall.y) / vs.y, 0.0, 1.0)
	deck_sum += above
	if above > 0.05:
		deck_big += 1
		_save("floor_above_buttons")
	# ordinary enemies near the hero hiding them
	var in_crowd := false
	for a in Actor.all:
		var en := a as Enemy
		if en == null or en.is_boss or en.dead or not en.is_visible_in_tree():
			continue
		if en.global_position.distance_squared_to(h.global_position) > 9.0:
			continue
		if en.visual != null and en.visual.get("see_through") != null and int(en.visual.see_through) >= 2:
			if int(en.visual.see_through) >= 3:
				_save("see_through")   # (pictures of it, for checking by eye)
			continue   # (v442: see-through, the hero shows through it)
		var hits := 0
		for y: float in [0.5, 1.2]:
			for part: MeshInstance3D in body_parts(en):
				if _blocks(part, cam.global_position, h.global_position + Vector3.UP * y):
					hits += 1
					break
		if hits >= 2:
			in_crowd = true
			break
	if in_crowd:
		crowd += 1
		_save("hidden_in_crowd")
	_tags(cam, body)
	var cp := cam.global_position
	if _cam_last != Vector3.INF and cp.distance_to(_cam_last) > 0.6 and Game._shake < 0.05:
		jerk += 1
	_cam_last = cp
	# bosses
	var any_boss := false
	var hid := false
	var ins := false
	for b in Game._bosses:
		var e := b as Enemy
		if e == null or not is_instance_valid(e) or e.dead or not e.is_visible_in_tree():
			continue
		any_boss = true
		_face(e, cam)
		_face_pos(e, cam, top, br, vs)
		var parts := body_parts(e)
		var blocked := 0
		for y: float in [0.3, 1.0, 1.7]:
			var p := h.global_position + Vector3.UP * y
			for part: MeshInstance3D in parts:
				if _blocks(part, cam.global_position, p):
					blocked += 1
					break
		if blocked >= 2:
			hid = true
		# inside: straight down onto the hero's feet from 1 m up, some piece of the body
		# below hip height is in the way
		var f := h.global_position
		for part: MeshInstance3D in parts:
			if _blocks(part, f + Vector3.UP * 1.1, f + Vector3.UP * 0.05):
				ins = true
				break
	if any_boss:
		boss_n += 1
		if hid:
			covered += 1
			if _mark_on():
				covered_mark += 1
			else:
				_save("hidden_no_mark")
		if ins:
			inside += 1
			_save("inside_boss")


## Damage numbers whose middle is up under the top HUD.
func _numbers(cam: Camera3D, top: float) -> void:
	for c in Game.world.get_children():
		var dn := c as DamageNumber
		if dn == null or not dn.visible or dn.modulate.a < 0.4:
			continue
		num_n += 1
		var at := cam.unproject_position(dn.global_position)
		if at.y < top:
			num_under += 1
			_save("number_under_hud")
			if num_under <= 6:
				print("FRAMEPROBE number under: '%s' at %.0f top %.0f band %.0f age %.2f proc %s pos %s follow %s" % [dn.text, at.y, top, Game.hud.top_band(), dn._age, dn.is_processing(), str(dn.global_position), str(dn._follow)])


## How far the boss's face points from the camera, as drawn (the FaceCamera modifier on its
## skeleton measures it; on a build without the turn, the hook adds one with weight 0).
func _face(e: Enemy, _cam: Camera3D) -> void:
	if e.visual == null:
		return
	var s := Art._find_skeleton(e.visual)
	if s == null:
		return
	var deg := -1.0
	for c in s.get_children():
		if "seen" in c and c.get("seen") != null:
			deg = float(c.get("seen"))
	if deg < 0.0:
		return
	face_n += 1
	face_sum += deg
	var nm := String(e.get_script().resource_path.get_file().get_basename())
	var row: Array = face_by.get(nm, [0, 0, 0.0])
	row[0] += 1
	row[2] += deg
	if deg < 55.0:
		face_ok += 1
		row[1] += 1
	elif deg > 80.0:
		_save("face_away_" + nm)
	face_by[nm] = row


## The pieces of an enemy's visible body (its meshes, not its effects or floor marks).
static func body_parts(e: Node3D) -> Array:
	var out: Array = []
	var root: Node = e.get("visual") if e.get("visual") != null else e
	var stack: Array = [root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for c in nd.get_children():
			stack.append(c)
		var m := nd as MeshInstance3D
		if m == null or not m.is_visible_in_tree() or m.mesh == null or m.layers == 0:
			continue
		var bb := m.global_transform * m.get_aabb()
		if bb.end.y < 0.15 or bb.size.y < 0.05:   # floor rings, shadows
			continue
		if bb.size.x > 12.0 or bb.size.z > 12.0:
			continue
		out.append(m)
	return out


static var _tris := {}


## Whether this piece's own triangles cross the line from `a` to `b` (world points).
static func _blocks(m: MeshInstance3D, a: Vector3, b: Vector3) -> bool:
	var bb := m.global_transform * m.get_aabb()
	if not bb.intersects_segment(a, b):
		return false
	var tm: TriangleMesh = _tris.get(m.mesh)
	if tm == null:
		tm = m.mesh.generate_triangle_mesh()
		_tris[m.mesh] = tm
	if tm == null:
		return true
	var inv := m.global_transform.affine_inverse()
	return not tm.intersect_segment(inv * a, inv * b).is_empty()


## Gate: the boss's eyes on screen, below the top HUD (boss bar) and above the thumb buttons.
func _face_pos(e: Enemy, cam: Camera3D, top: float, br: Rect2, vs: Vector2) -> void:
	if e.visual == null:
		return
	var sk := Art._find_skeleton(e.visual)
	if sk == null:
		return
	var hb := sk.find_bone("head")
	if hb < 0:
		return
	var head_w := sk.global_transform * sk.get_bone_global_pose(hb).origin
	var up := (sk.global_transform.basis.y.length()) * 0.3
	if cam.is_position_behind(head_w):
		return
	var eye := cam.unproject_position(head_w + Vector3.UP * up)
	var low := vs.y * 0.83 if br.size == Vector2.ZERO else br.position.y
	var ok := eye.y > top + 6.0 and eye.y < low and eye.x > vs.x * 0.04 and eye.x < vs.x * 0.96
	var id := e.get_instance_id()
	if not _boss_since.has(id):
		_boss_since[id] = Time.get_ticks_msec()
	var early := Time.get_ticks_msec() - int(_boss_since[id]) < 3000
	var nm := String(e.get_script().resource_path.get_file().get_basename())
	var row: Array = bface_by.get(nm, [0, 0, 0, 0])
	row[0] += 1
	bface_n += 1
	if ok:
		row[1] += 1
		bface_ok += 1
	else:
		_save("boss_face_off_" + nm)
		if OS.get_environment("FACEDBG") != "":
			print("FACEDBG eye=%s top=%.0f low=%.0f vs=%s pos=%s hero=%s vis=%s" % [eye, top, low, vs, e.global_position, Game.hero.global_position, e.visual.is_visible_in_tree()])
	if early:
		row[2] += 1
		if ok:
			row[3] += 1
	bface_by[nm] = row


## Gate: elite name tags clashing with each other or sitting on the hero.
func _tags(cam: Camera3D, hero_box: Rect2) -> void:
	if ResourceLoader.exists("res://scripts/world_marks.gd"):
		var me = load("res://scripts/world_marks.gd").me
		if me != null and is_instance_valid(me):
			if int(me.drawn) > 0:
				tag_n += 1
				if int(me.forced) > 0:
					tag_clash += 1
					_save("mark_forced")
				if int(me.on_hero) > 0:
					tag_on_hero += 1
					_save("mark_on_hero")
			return
	var pts: Array = []
	for a in Actor.all:
		var en := a as Enemy
		if en == null or en.dead or en._tag == null or not en._tag.is_visible_in_tree() or en._tag.modulate.a < 0.3:
			continue
		if cam.is_position_behind(en._tag.global_position):
			continue
		pts.append(cam.unproject_position(en._tag.global_position))
	if pts.is_empty():
		return
	tag_n += 1
	var vs := get_viewport().get_visible_rect().size
	var w := vs.x * 0.15
	var hh := vs.x * 0.045
	var clash := false
	for i in pts.size():
		for j in range(i + 1, pts.size()):
			var d: Vector2 = (pts[i] - pts[j]).abs()
			if d.x < w and d.y < hh:
				clash = true
	if clash:
		tag_clash += 1
		_save("tag_clash")
	for p: Vector2 in pts:
		if Rect2(p - Vector2(w, hh) * 0.5, Vector2(w, hh)).intersects(hero_box):
			tag_on_hero += 1
			_save("tag_on_hero")
			break


## Gate: nothing bright drawn over a full black fade (the coin count once floated on it).
func _fade_check() -> void:
	if Game.hud == null or Game.loading != "" or _warm_quiet > 0.0:
		return
	# Version 447: any full black cover counts, not only the HUD's own fade: the door hall's
	# curtain (a coin count floated alone on it, which this check could not see), and every
	# fifth check, any frame that is nearly all black whatever drew it.
	var h = Game.hud
	var covered: bool = h._fade != null and h._fade.visible and h._fade.color.a >= 0.9
	if not covered and h._doors_curtain != null and h._doors_box.visible and h._doors_curtain.color.a >= 0.9:
		covered = true
	_black_k += 1
	if not covered and _black_k % 5 != 0:
		return
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var bright := 0
	var dark := 0
	var all := 0
	for y in range(0, img.get_height(), 6):
		for x in range(0, img.get_width(), 6):
			var l := img.get_pixel(x, y).get_luminance()
			all += 1
			if l > 0.15:
				bright += 1
			elif l < 0.04:
				dark += 1
	if not covered and dark < all * 0.97:
		return
	fade_n += 1
	if bright > 12:
		fade_leak += 1
		_save("fade_leak")


## The title's King: are his eyes below the logo's letters (and on screen)? One line per call.
static func title_face(game: Node) -> String:
	var g = game
	if g._lobby_boss == null or not g._lobby_boss.is_visible_in_tree():
		return "TITLEFACE no-king"
	var cam: Camera3D = g.get_viewport().get_camera_3d()
	var sk := Art._find_skeleton(g._lobby_boss)
	var logo: Control = g.hud.title_logo()
	if cam == null or sk == null or logo == null:
		return "TITLEFACE missing"
	var hb := sk.find_bone("head")
	var head_w := sk.global_transform * sk.get_bone_global_pose(hb).origin
	var up := sk.global_transform.basis.y.length() * 0.3
	var eye := cam.unproject_position(head_w + Vector3.UP * up)
	var vs: Vector2 = g.get_viewport().get_visible_rect().size
	var r := logo.get_global_rect()
	var letters_bottom := r.position.y + r.size.y * 0.86
	var ok := eye.y > letters_bottom + 4.0 and eye.x > 0.0 and eye.x < vs.x
	# v451 (review of 446, fix 5): all of him, not only his eyes: inside the screen's sides
	# and his crown's tip under the logo's letters.
	var kr: Rect2 = g.lobby_king_rect() if g.has_method("lobby_king_rect") else Rect2()
	var whole := kr.size.x > 0.0 and kr.position.x >= 0.0 and kr.end.x <= vs.x and (kr.position.y > letters_bottom or kr.end.x < r.position.x or kr.position.x > r.end.x)
	ok = ok and whole
	# v597 (review of 582, fix 9): and the hero on his open side, not behind his cape.
	var gap: float = g.get("_lobby_gap") if g.get("_lobby_gap") != null else INF
	ok = ok and gap > -0.12
	# Version 602 (12-critic review of 598, fix 4: "a hero-face check in TITLEFACE"): and the
	# hero's own face seen, not hidden under a hat's brim, a hood or a staff.
	# Version 658 (12-critic review of 633, fix 6: "the hero in a three-quarter back view on the
	# near side, the King looming across a lit gap"): with the hero's back to us their face is
	# not meant to show; then it is the King's face that must not be hidden (by the hero's
	# head, a weapon or the chain).
	var back: bool = g.has_method("_lobby_back") and float(g._lobby_back()) > PI * 0.5
	var face := await hero_face_seen(g, back)
	ok = ok and face >= HERO_FACE_MIN
	return "TITLEFACE %s gap %.2f " % ["PASS" if ok else "FAIL", gap] + ("king face %.0f%% (hero from behind)" % (face * 100.0) if back else "hero face %.0f%%" % (face * 100.0)) + " eye %.0f,%.0f king %.0f-%.0f top %.0f logo bottom %.0f screen %.0fx%.0f" % [eye.x, eye.y, kr.position.x, kr.end.x, kr.position.y, letters_bottom, vs.x, vs.y]


## Version 602: the least share of the title hero's face that must show.
const HERO_FACE_MIN := 0.7
## Where the face is, from the head bone (in the bone's own space, in the model's units):
## up from the neck to the eyes, and out to the front of the face.
const FACE_UP := 0.55
const FACE_OUT := 0.3
## (the Knight's face is in his helmet: the marker sits a little lower, on the front of it)
const FACE_HERO := {"knight": [0.47, 0.5]}
## (v658: the King's face, from his head bone, for the title seen over the hero's shoulder;
## on his brow, in front of his eye sockets)
const FACE_KING := [0.42, 0.6]
const FACE_MARK := Color(1.0, 0.0, 1.0)


## Version 602 (12-critic review of 598, fix 4): how much of the title hero's face the camera
## sees, 0 to 1 (-1: no hero to look at). A small marker sits on the face, between the eyes; it
## is drawn once hidden by whatever stands in front of it (a hat's brim, a hood, a staff, the
## King's cape) and once over everything, and its pixels are counted both times. It is drawn
## for two frames only, after the picture.
static func hero_face_seen(game: Node, king := false) -> float:
	var g = game
	if not king and (g.hero == null or not is_instance_valid(g.hero.visual)):
		return -1.0
	if king and (g._lobby_boss == null or not is_instance_valid(g._lobby_boss)):
		return -1.0
	var sk := Art._find_skeleton(g._lobby_boss if king else g.hero.visual)
	var cam: Camera3D = g.get_viewport().get_camera_3d()
	if sk == null or cam == null or sk.find_bone("head") < 0:
		return -1.0
	var mark := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	mark.mesh = ball
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = FACE_MARK
	m.disable_fog = true
	# (v658: drawn after everything see-through, both times: the King's glowing eyes are added
	# light drawn over a solid marker, which tinted it orange and counted it as hidden on an
	# open face; still hidden by anything solid in front of it)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = 100
	mark.material_override = m
	sk.add_child(mark)
	# (three pictures: without the marker, so a purple hat already there isn't counted, then
	# hidden behind what is in front of it, then over everything)
	var counts: Array[int] = []
	var plain: Image = null
	for pass_n in 3:
		mark.visible = pass_n > 0
		m.no_depth_test = pass_n == 2
		for f in 3:
			_face_mark_place(sk, mark, FACE_KING if king else FACE_HERO.get(str(g.hero.hero_id), [FACE_UP, FACE_OUT]))
			await g.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := g.get_viewport().get_texture().get_image()
		if pass_n == 0:
			plain = img
		else:
			if OS.has_environment("FACEMARK"):   # (lab only: a picture with the marker, to place it)
				img.save_png(OS.get_environment("FACEMARK") + "_%d.png" % pass_n)
			# (the picture is drawn at the window's size; the camera's points are in the
			# viewport's own, smaller, units on a stretched screen)
			var to_px := float(img.get_width()) / maxf(g.get_viewport().get_visible_rect().size.x, 1.0)
			counts.append(_face_mark_pixels(img, plain, cam.unproject_position(mark.global_position) * to_px))
	mark.queue_free()
	if OS.has_environment("FACEMARK"):
		print("[probe] face marker pixels hidden %d / all %d" % [counts[0], counts[1]])
	return clampf(float(counts[0]) / float(counts[1]), 0.0, 1.0) if counts[1] > 8 else -1.0


static func _face_mark_place(sk: Skeleton3D, mark: MeshInstance3D, at_face: Array) -> void:
	var hb := sk.find_bone("head")
	var rest := sk.get_bone_global_rest(hb)
	var fwd := (rest.basis.inverse() * Vector3(0, 0, 1)).normalized()
	var up := (rest.basis.inverse() * Vector3(0, 1, 0)).normalized()
	var pose := sk.get_bone_global_pose(hb)
	var at := pose * (up * float(at_face[0]) + fwd * float(at_face[1]))
	mark.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.16), at)


static func _face_mark_pixels(img: Image, plain: Image, p: Vector2) -> int:
	var n := 0
	var r := 60
	for y in range(maxi(int(p.y) - r, 0), mini(int(p.y) + r, img.get_height())):
		for x in range(maxi(int(p.x) - r, 0), mini(int(p.x) + r, img.get_width())):
			if _magenta(img.get_pixel(x, y)) and not _magenta(plain.get_pixel(x, y)):
				n += 1
	return n


static func _magenta(c: Color) -> bool:
	# (the title's veil darkens the whole scene, the marker with it: a hue test, not a level)
	return c.r > 0.18 and c.b > 0.18 and c.g < minf(c.r, c.b) * 0.3 and absf(c.r - c.b) < maxf(c.r, c.b) * 0.3


func _mark_on() -> bool:
	for c in Game.hud.get_children():
		if c.has_method("hidden_by_boss"):
			return float(c.get("_on")) > 0.5
	return false


func _hud_overlaps() -> void:
	var boxes: Array = []
	var chains: Array = []   # [the ribbon's own label, the chain's box]
	var stack: Array = [Game.hud]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		var ci := nd as CanvasItem
		if ci != null and not ci.is_visible_in_tree():
			continue
		for c in nd.get_children():
			stack.append(c)
		# Version 709 (12-critic review of 708, critic F: "the Wave ribbon's chain runs through
		# the x1.1, yet the robot reports 0 overlaps"): a notice ribbon's chains count too,
		# each as a thin box from the ribbon up to where it hangs from.
		var rib := nd as NoticeRibbon
		if rib != null and _alpha(rib) >= 0.35:
			var xf := rib.get_global_transform()
			for side: float in [-1.0, 1.0]:
				var reach: float = rib.chain_up_l if side < 0.0 else rib.chain_up_r
				if reach < 0.0:
					reach = rib.chain_up
				var cx := NoticeRibbon.chain_x(rib.size.x, side)
				var a := xf * Vector2(cx - 4.0, -reach)
				var b := xf * Vector2(cx + 4.0, -2.0)
				chains.append([rib.get_parent(), Rect2(a, b - a).abs()])
		var l := nd as Label
		if l == null or l.text.strip_edges() == "":
			continue
		var a := _alpha(l)
		if a < 0.35:
			continue
		var r := _text_rect(l)
		if r.size.x < 4.0 or r.size.y < 4.0:
			continue
		boxes.append([l, r])
	hud_n += 1
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			var la: Label = boxes[i][0]
			var lb: Label = boxes[j][0]
			if la.is_ancestor_of(lb) or lb.is_ancestor_of(la):
				continue
			var ra: Rect2 = boxes[i][1]
			var rb: Rect2 = boxes[j][1]
			var x := ra.intersection(rb)
			if x.size.x <= 0.0 or x.size.y <= 0.0:
				continue
			if x.get_area() < 0.2 * minf(ra.get_area(), rb.get_area()):
				continue
			var k := "%s '%s' | %s '%s'" % [la.name, la.text.left(14).replace("\n", " "), lb.name, lb.text.left(14).replace("\n", " ")]
			overlaps[k] = int(overlaps.get(k, 0)) + 1
			_save("hud_overlap")
	for ch: Array in chains:
		var cr: Rect2 = ch[1]
		if cr.size.y < 3.0:
			continue
		for b: Array in boxes:
			var lb: Label = b[0]
			if lb == ch[0] or (ch[0] as Node).is_ancestor_of(lb):
				continue
			var x := cr.intersection(b[1])
			if x.size.x > 1.0 and x.size.y > 3.0:
				var k := "ribbon chain | %s '%s'" % [lb.name, lb.text.left(14).replace("\n", " ")]
				overlaps[k] = int(overlaps.get(k, 0)) + 1
				_save("hud_overlap")


static func _alpha(c: CanvasItem) -> float:
	var a := 1.0
	var nd: Node = c
	while nd != null:
		var ci := nd as CanvasItem
		if ci != null:
			a *= ci.modulate.a * ci.self_modulate.a if ci == c else ci.modulate.a
		nd = nd.get_parent()
	return a


## Where the words of a label really are on the screen (not its whole box).
static func _text_rect(l: Label) -> Rect2:
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	var lines := l.text.split("\n")
	var w := 0.0
	for line in lines:
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var hgt := font.get_height(fs) * lines.size()
	var box := Rect2(Vector2.ZERO, l.size)
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		w = minf(w, box.size.x)
		hgt = maxf(hgt, l.get_minimum_size().y)
	var x := 0.0
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			x = (box.size.x - w) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			x = box.size.x - w
	var y := 0.0
	match l.vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER:
			y = (box.size.y - hgt) * 0.5
		VERTICAL_ALIGNMENT_BOTTOM:
			y = box.size.y - hgt
	var xf := l.get_global_transform_with_canvas()
	var a := xf * Vector2(x, y)
	var b := xf * Vector2(x + w, y + hgt)
	return Rect2(a.min(b), (b - a).abs())


func _save(kind: String) -> void:
	if out_dir == "" or int(_saved.get(kind, 0)) >= 3:
		return
	var key := "%s_%d" % [kind, int(_saved.get(kind, 0))]
	_saved[kind] = int(_saved.get(kind, 0)) + 1
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(out_dir.path_join("probe_%s_f%d_r%d.png" % [key, Game.floor_num, n]))


func report(when: String) -> void:
	if n == 0:
		return
	var pc := func(a: int, b: int) -> String: return "%.1f%%" % (100.0 * a / maxf(b, 1))
	print("FRAMEPROBE %s: samples %d, feet avg %.2f, middle third %s, floor above buttons avg %.1f%% (>5%%: %s), hidden in crowd %s, in band %s, head under top bar %s, on buttons %s, past near wall avg %.1f%% (>12%%: %s), camera jumps %d, boss samples %d, hidden by boss %s (mark shown %s of those), inside boss %s, HUD checks %d, HUD overlaps %d" % [
		when, n, feet_sum / n, pc.call(mid, n), 100.0 * deck_sum / n, pc.call(deck_big, n), pc.call(crowd, n), pc.call(band, n), pc.call(under_top, n), pc.call(on_buttons, n), 100.0 * dead_sum / n,
		pc.call(dead_big, n), jerk, boss_n, pc.call(covered, boss_n), pc.call(covered_mark, covered), pc.call(inside, boss_n),
		hud_n, overlaps.size()])
	print("FRAMEPROBE numbers %s: %d seen, under the top HUD %s" % [when, num_n, pc.call(num_under, num_n)])
	if face_n > 0:
		var parts := []
		for k: String in face_by:
			var r: Array = face_by[k]
			parts.append("%s %d%% avg %.0f" % [k, int(100.0 * r[1] / maxf(r[0], 1)), r[2] / maxf(r[0], 1)])
		print("FRAMEPROBE faces %s: face to camera %s of %d, avg %.0f deg; %s" % [when, pc.call(face_ok, face_n), face_n, face_sum / face_n, ", ".join(parts)])
	var bparts := []
	for k: String in bface_by:
		var r2: Array = bface_by[k]
		bparts.append("%s %d%% (start %d%%)" % [k, int(100.0 * r2[1] / maxf(r2[0], 1)), int(100.0 * r2[3] / maxf(r2[2], 1))])
	print("GATES %s: hero_hidden %s | boss_face_clear %s [%s] | marks_clash %s | marks_on_hero %s | fade_leak %d/%d | numbers_under_hud %s | hud_overlaps %d" % [
		when, pc.call(crowd, n), pc.call(bface_ok, bface_n) if bface_n > 0 else "n/a", ", ".join(bparts), pc.call(tag_clash, tag_n) if tag_n > 0 else "n/a",
		pc.call(tag_on_hero, tag_n) if tag_n > 0 else "n/a", fade_leak, fade_n, pc.call(num_under, num_n), overlaps.size()])
	if true:
		var keys := overlaps.keys()
		keys.sort_custom(func(a, b): return overlaps[a] > overlaps[b])
		for k in keys.slice(0, 12):
			print("FRAMEPROBE overlap x%d: %s" % [overlaps[k], k])
