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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_t += delta
	_hud_t += delta
	_print_t += delta
	if _print_t >= 15.0:
		_print_t = 0.0
		report("so far")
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
	if DoorHall.showing() or Game._intro_focus or Game._lobby > 0.0:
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
		if m == null or not m.is_visible_in_tree() or m.mesh == null:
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


func _mark_on() -> bool:
	for c in Game.hud.get_children():
		if c.has_method("hidden_by_boss"):
			return float(c.get("_on")) > 0.5
	return false


func _hud_overlaps() -> void:
	var boxes: Array = []
	var stack: Array = [Game.hud]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		var ci := nd as CanvasItem
		if ci != null and not ci.is_visible_in_tree():
			continue
		for c in nd.get_children():
			stack.append(c)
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
	if true:
		var keys := overlaps.keys()
		keys.sort_custom(func(a, b): return overlaps[a] > overlaps[b])
		for k in keys.slice(0, 12):
			print("FRAMEPROBE overlap x%d: %s" % [overlaps[k], k])
