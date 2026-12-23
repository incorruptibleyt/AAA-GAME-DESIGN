class_name LookShots
extends Node
## Version 340 (visual review fix 5, "real pictures of looks"): a small 3D picture of a look,
## taken by the game itself: the hero in their classic look wearing just that one outfit,
## headwear, weapon, glow or aura, framed on what changes (the head for headwear, the hands
## for a weapon, the whole hero for the rest). The Style cards showed flat drawn symbols
## (a circle with two colours for every outfit) before.
##
## One hidden SubViewport takes the pictures one at a time, a frame or two each, in the
## order asked. Each picture is kept in memory (the most recent MEM_MAX) and saved as a PNG
## under user://look_shots/<build>/, so the next opening shows it at once. A picture that
## comes out blank (a phone whose graphics chip draws nothing into a hidden viewport) is
## thrown away and the card keeps its drawn symbol.

const SIZE := Vector2i(224, 224)   # the kept picture; drawn at twice this and shrunk, for smooth edges
const DRAW := 2
const MEM_MAX := 100
const DIR := "user://look_shots"

static var _me: LookShots

var _vp: SubViewport
var _cam: Camera3D
var _stage: Node3D   # (the pivot's parent, as on a HeroStage: a Legend throne stands on it)
var _pivot: Node3D
var _ring: MeshInstance3D
var _queue: Array = []   # [key, def, slot, Callable]
var _waiting := {}   # key -> Array of Callables
var _mem := {}   # key -> ImageTexture
var _order: Array = []   # keys, oldest first
var _busy := false
var _blank := 0   # pictures that came out blank; after 3 the shots stop for this session
var _pre: Array = []   # v375: [id, slot, key] still to make ahead of time (prewarm)
var _pre_wait := 0.0
const PRE_GAP := 0.3   # seconds between two pictures made ahead (a slow phone keeps its frames)


## Asks for the picture of hero `id` wearing `key` in `slot`; `done` is called with the
## texture (at once if it is ready). Nothing is called if the picture can't be taken.
## `on` (build 958): an outfit to show a head on, the one worn or tried on in Style: the HEAD
## tab's cards showed every head on the hero's blue garb, whatever the hero was wearing.
static func want(id: String, slot: String, key: String, done: Callable, on := "") -> void:
	if _me == null:
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null:
			return
		_me = LookShots.new()
		tree.root.add_child.call_deferred(_me)
	_me._want(id, slot, key, done, on)


## Version 363 (visual review v357 fix 5): a picture of a prize that isn't a look: "coins"
## (a heap of skull coins), "coin" (one), "drop" (the Bone Drop's bone reliquary) or "lucky"
## (a Lucky Start's green star). Kept like the looks' pictures.
static func want_prize(kind: String, done: Callable) -> void:
	want("", "prize", kind, done)


## A square picture of prize `kind` (want_prize), `px` points across, for a row or a button;
## empty until the picture is ready. `dim`: a prize not reached yet, darker.
static func prize_rect(kind: String, px: float, dim := false) -> TextureRect:
	var pic := TextureRect.new()
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.custom_minimum_size = Vector2(px, px)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.material = HeroStage._see_through()
	if dim:
		# Version 509 (review of 499, fix 10): a prize not reached yet in its own colours with a
		# small padlock (dimmed to half it read as mud: a brown pot, a brown lump).
		var lock := StyleScreen.Padlock.new()
		var s := clampf(px * 0.38, 22.0, 34.0)
		lock.size = Vector2(s, s)
		lock.position = Vector2(px - s + 2.0, px - s + 2.0)
		pic.add_child(lock)
	want_prize(kind, func(t: Texture2D) -> void:
		if is_instance_valid(pic):
			pic.texture = t)
	return pic


## Version 375 (visual review of 366, fix 8): pictures made ahead of time. `jobs` is a list
## of [hero id, slot, key]; they are taken quietly, one at a time with a pause between,
## while the title screen or a menu is up (never in a run), and only saved (not kept in
## memory), so a list opened later shows real pictures at once. The Legend Vault's twelve
## each need a second or so for the look to play before its picture: its list opened on
## drawn symbols that turned into pictures one by one.
static func prewarm(jobs: Array, wait := 1.5) -> void:
	if _me == null:
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null:
			return
		_me = LookShots.new()
		tree.root.add_child.call_deferred(_me)
	_me._pre = jobs.duplicate()
	_me._pre_wait = wait


## v454 (review of 446, fix 8): pictures are still being made (a card shows a soft glow
## while it waits, not the drawn symbol, which read as a grey placeholder disc).
## Version 468 (review of 456, fix 9, "no blank cards"): a card on screen still waiting for
## its picture moves it to the front of the line (cards asked top to bottom when a list
## opened, so the cards a player scrolled to waited behind every card above them, and showed
## as empty discs).
static func hurry(k: String) -> void:
	if _me == null:
		return
	for i in _me._queue.size():
		if str(_me._queue[i][0]) == k:
			if i > 0:
				var job: Array = _me._queue[i]
				_me._queue.remove_at(i)
				_me._queue.push_front(job)
			return


static func working() -> bool:
	return _me != null and _me._blank < 3


static func shot_key(id: String, slot: String, key: String, on := "") -> String:
	return "%s_%s_%s" % [id, slot, key if key != "" else "classic"] + ("@" + on if on != "" else "")


func _want(id: String, slot: String, key: String, done: Callable, on := "") -> void:
	var k := shot_key(id, slot, key, on)
	if _mem.has(k):
		_touch(k)
		done.call(_mem[k])
		return
	var path := _path(k)
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img and not img.is_empty():
			_keep(k, ImageTexture.create_from_image(img))
			done.call(_mem[k])
			return
	if _blank >= 3:
		return
	if _waiting.has(k):
		_waiting[k].append(_hold(done))
		return
	_waiting[k] = [_hold(done)]
	if slot == "prize":
		_queue.append([k, {}, "prize:" + key])
		return
	var base := Heroes.get_hero(id)
	if base.is_empty():
		return
	var def := _def_for(base, slot, key) if on == "" else HeroStyle.dressed(base, {"outfit": on, slot: key})
	if def.is_empty():
		return
	_queue.append([k, def, slot])


## The hero to draw for a picture of [slot, key]. Slot "set" (version 397) is the whole Crypt
## King set, cut for that hero: outfit, crown, arms and glow together.
static func _def_for(base: Dictionary, slot: String, key: String) -> Dictionary:
	if slot == "legend":
		return legend_def(base, key)
	if slot == "set":
		var picks := {}
		for s: String in ["outfit", "head", "hold", "glow"]:
			picks[s] = HeroStyle.pass_key(s)
		return HeroStyle.dressed(base, picks)
	return HeroStyle.dressed(base, {slot: key})


## Version 362 (visual review v357 fix 5): hero `base` in their classic look wearing Legend
## Vault look `id` (as in the Vault's preview, game.gd _legend_preview).
static func legend_def(base: Dictionary, id: String) -> Dictionary:
	var d := Legends.def(id)
	if d.is_empty():
		return {}
	var legend := {str(d.slot): id}
	var def := HeroStyle.dressed(base, HeroStyle.grand_head({}, legend))
	def.style.legend = legend
	HeroStyle.crown_grand(def, legend)
	return def


## (v552: a card that asks for a picture is held by a weak reference, taken while it is
## surely alive; when the picture is ready, a card closed in the meantime is skipped
## without asking the engine about a freed object, which printed errors on the phone.)
func _hold(done: Callable) -> Array:
	var o := done.get_object()
	return [done, weakref(o) if o != null else null]


func _send(cbs: Array, tex: Texture2D) -> void:
	for pair: Array in cbs:
		var wr: WeakRef = pair[1]
		var o: Object = wr.get_ref() if wr != null else null
		if wr != null and o == null:
			continue
		if o is Node and (o as Node).is_queued_for_deletion():
			continue   # (v496: a card on its way out)
		(pair[0] as Callable).call(tex)


## Version 625 (12-critic review of 609, fix 4: "crop aura cards on a charm three times
## bigger"): how much bigger an aura's charm stands on its card (it was 1.15).
const CARD_CHARM := 2.6
## (v713) how much bigger an aura's things stand on its card (solid, at 2.6 they hid the hero).
const CARD_THINGS := 1.7


func _path(k: String) -> String:
	return "%s/%s/%s.png" % [DIR, Game.BUILD, k.validate_filename()]


func _keep(k: String, tex: ImageTexture) -> void:
	_mem[k] = tex
	_touch(k)
	while _order.size() > MEM_MAX:
		_mem.erase(_order.pop_front())


func _touch(k: String) -> void:
	_order.erase(k)
	_order.append(k)


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = SIZE * DRAW
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.74)
	env.ambient_light_energy = 0.75
	_cam.environment = env
	_vp.add_child(_cam)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-35), deg_to_rad(-30), 0)
	key.light_energy = 1.35
	key.light_color = Color(1.0, 0.93, 0.82)
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()   # a cool light from behind, so the edges show on a dark card
	rim.rotation = Vector3(deg_to_rad(-20), deg_to_rad(160), 0)
	rim.light_energy = 0.8
	rim.light_color = Color(0.7, 0.8, 1.0)
	_vp.add_child(rim)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_pivot = Node3D.new()
	_pivot.rotation.y = HeroStage.FRONT
	_stage.add_child(_pivot)
	# A glow's ring of light at the feet, as on the pedestal and in a run.
	_ring = LookFx.ring(Color.WHITE, null, "flow", 1.5, 0.52)
	_ring.position = Vector3(0, 0.02, 0)
	_vp.add_child(_ring)
	# Old builds' pictures are stale (a look may have changed): only this build's are kept.
	var d := DirAccess.open(DIR)
	if d:
		for sub in d.get_directories():
			if sub != Game.BUILD:
				_wipe(DIR.path_join(sub))
	DirAccess.make_dir_recursive_absolute(DIR.path_join(Game.BUILD))


static func _wipe(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	DirAccess.remove_absolute(path)


func _process(delta: float) -> void:
	if _busy or _vp == null:
		return
	if _queue.is_empty():
		_pre_tick(delta)
		return
	_busy = true
	_take(_queue.pop_front())


## The next picture to make ahead of time, if this is a quiet moment.
func _pre_tick(delta: float) -> void:
	if _pre.is_empty() or _blank >= 3:
		return
	if Game.state != Game.State.TITLE:
		_pre_wait = 1.0   # (in a run: wait for the title to come back)
		return
	_pre_wait -= delta
	if _pre_wait > 0.0:
		return
	# (skips the ones already made: a few file checks a frame at most)
	for n in 6:
		if _pre.is_empty():
			return
		var j: Array = _pre.pop_front()
		var id := str(j[0])
		var slot := str(j[1])
		var key := str(j[2])
		var k := shot_key(id, slot, key)
		if _mem.has(k) or _waiting.has(k) or FileAccess.file_exists(_path(k)):
			continue
		var base := Heroes.get_hero(id)
		if base.is_empty():
			continue
		var def := _def_for(base, slot, key)
		if def.is_empty():
			continue
		_waiting[k] = []
		_queue.append([k, def, slot])
		_pre_wait = PRE_GAP
		return


func _take(job: Array) -> void:
	var k: String = job[0]
	var def: Dictionary = job[1]
	var slot: String = job[2]
	if slot.begins_with("prize:"):
		_take_prize(k, slot.substr(6))
		return
	var v := CharacterVisual.new()
	var th: AuraThings = null
	v.outline_me = true
	_pivot.add_child(v)
	v.build(Heroes.look(def, true))
	if def.has("aura") and slot == "aura":
		v.add_child(LookFx.aura_fx(def.aura, true))
		th = AuraThings.make(def.aura, CARD_THINGS)
		if th != null:
			# (Version 607, review of 598 fix 9: "five near-identical aura tiles": each aura's own
			# charm, its moons, drops, swords or axes, stands round the hero on its card too)
			# (v713: as solid things, AuraThings, and the looks with no charm get theirs too)
			v.add_child(th)
		if not def.aura.get("sigil", false):
			# (Version 362: the aura's own mark on the floor, again and bolder: on a small card
			# it is what tells one aura from the next.)
			var mk := LookFx.mark(def.aura, 1.5, 1.05, true)
			mk.position = Vector3(0, 0.036, 0)
			v.add_child(mk)
	var lslot := ""
	if slot == "legend":
		lslot = str(def.style.legend.keys()[0])
	if lslot == "" and slot != "hold":
		v.attack(def.id == "mage")
	if slot == "hold" and not OS.has_environment("LS_BODY"):
		# Version 407 (re-review of v400, fix 7): a weapon's card shows the weapon, not a small
		# hero holding it: the hero's body is left out and the camera fills the card with what
		# the hands hold (the hero standing at ease, hands low, so the pair sits close).
		var pre := str(HeroStyle.PREFIX.get(str(def.id), "-"))
		for mi in v.find_children("*", "MeshInstance3D", true, false):
			if (str(mi.name).begins_with(pre) and not "Shield" in str(mi.name)) or not _in_hand(mi):
				(mi as Node3D).visible = false
	if v._anim:
		v._anim.advance(0.0)
	var col: Color = def.ring
	# (Version 362: no glow ring under an aura: every aura card showed the same yellow ring,
	# over the aura's own mark on the floor, which is what tells one aura from another.)
	_ring.visible = slot in ["glow", "outfit", "set"]
	LookFx.set_ring(_ring.material_override, col, def.get("ring2"), str(def.get("ring_fx", "flow")), int(def.get("ring_tier", 0)))
	_pivot.rotation.y = HeroStage.FRONT + (PI * 0.78 if lslot == "wings" else 0.0)   # (wings: seen from behind)
	# (Version 388, fix 9: the Starfall Mantle from the side, its starry mantle sweeping out
	# behind; from the front it was a hat over a Knight, like the Bone Emperor's card.)
	if lslot == "grand" and str(def.style.legend.values()[0]) == "starfall":
		_pivot.rotation.y = HeroStage.FRONT + PI * 0.5
	# (Version 397: a shield is turned to the camera; edge-on, three shields looked like one.)
	var shield := false
	if slot == "hold":
		for n in v.find_children("*Shield*", "MeshInstance3D", true, false):
			shield = shield or (n as Node3D).is_visible_in_tree()
		if shield:
			_pivot.rotation.y = HeroStage.FRONT + float(OS.get_environment("LS_TURN") if OS.has_environment("LS_TURN") else "-0.65")
	var f := _frame(slot, v, def)
	if shield:
		f = [Vector3(0.15, 1.5, 4.9), Vector3(0.1, 1.08, 0)]
	elif slot == "hold":
		# (v407 critic: the two hands are far apart, so a pair of small things shrank to specks
		# with empty card between them: turned three-quarters, the hands come together)
		_pivot.rotation.y = HeroStage.FRONT + 0.8
		# (v496, fix 7: the Mage's staffs and scythe lie flat to the camera from the other
		# side; three-quarters that way the scythe was a purple bar, edge on)
		if str(def.get("id", "")) == "mage":
			_pivot.rotation.y = HeroStage.FRONT - 0.4
		if OS.has_environment("LS_HTURN"):   # (lab only)
			_pivot.rotation.y = HeroStage.FRONT + float(OS.get_environment("LS_HTURN"))
		v.force_update_transform()
		for h in v.find_children("WardenChain", "", true, false):   # (759 review fix 3: Hollis's chain hangs down first)
			if h.has_method("hang_now"):
				h.hang_now()
		# Version 407 (re-review of v400, fix 7: "weapon cards are tiny full-body pictures"):
		# the camera finds what is held in the hands and fills the card with it.
		var box := _held_box(v)
		if box.size != Vector3.ZERO:
			f = _frame_box(box)
	if OS.has_environment("LS_FRAME"):   # (lab only)
		var n := Array(OS.get_environment("LS_FRAME").split(",")).map(func(x: String) -> float: return float(x))
		f = [Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5])]
	_cam.transform = Transform3D(Basis.looking_at(f[1] - f[0]), f[0])
	if th != null:
		th.pose_now()   # (v713: turned to this camera, and off the face, before the picture)
	if slot == "hold" and not shield:
		# v496 (review of 489, fix 7, "weapon tiles are slivers"): the camera is tipped so the
		# weapon lies corner to corner across the card (three-quarters), and the card is cut
		# down to it (_fill_crop): a long crossbow or staff fills the card, not a thin line.
		_cam.rotate_object_local(Vector3.BACK, -0.72)
	# A Legend look moves: its pet flies in, its steps are put down, its finisher bursts.
	# Let it play a moment before the picture (nodes run while the viewport isn't drawn).
	if lslot != "":
		if lslot == "finisher":
			for sh in v.find_children("*", "Node3D", false, false):
				if sh is LegendFinish.Show:
					sh._t = 0.88   # (its burst comes at 0.95 in each 2.2 s)
		var lid := str(def.style.legend.values()[0])
		var wait: float = {"pet": 1.0, "steps": 1.75, "finisher": 1.0, "wings": 0.6, "grand": 0.8}.get(lslot, 0.6)
		wait = {"wisp": 0.4, "gold_rush": 0.55}.get(lid, wait)
		if OS.has_environment("LS_WAIT"):
			wait = float(OS.get_environment("LS_WAIT"))
		await get_tree().create_timer(wait, true).timeout
		if not is_instance_valid(v):
			_busy = false
			return
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	if slot == "hold" and not shield and img != null and not img.is_empty() and is_instance_valid(v):
		# v496 (review of 489, fix 7): the weapon camera stands well back so nothing is cut off,
		# and a staff came out a few pixels wide, blurred when cut to the card. A second
		# picture: the camera walks up to what the first one saw, until it fills most of it.
		var r0 := _seen_rect(img)
		var full := float(img.get_width())
		var lng := float(maxi(r0.size.x, r0.size.y))
		if r0.size.x > 2 and lng < full * 0.55:
			var px := Vector2(r0.get_center()) * Vector2(_vp.size) / Vector2(img.get_size())
			var dir := _cam.project_ray_normal(px)
			var fwd := -_cam.global_basis.z
			var depth := _cam.global_position.distance_to(f[1])
			var at := _cam.global_position + dir * (depth / maxf(dir.dot(fwd), 0.3))
			var near := clampf(lng / (full * 0.62), 0.3, 1.0)
			_cam.global_position = at - fwd * depth * near
			_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			img = _vp.get_texture().get_image()
	for c in _pivot.get_children():
		c.queue_free()   # (the hero, and whatever a finisher left flying)
	var cbs: Array = _waiting.get(k, [])
	_waiting.erase(k)
	_busy = false
	# (v496: a thin staff or spine seen from far back covers under 2% of the picture; it was
	# taken as a blank phone picture, and three of them stopped every picture this session)
	if img == null or img.is_empty() or _empty(img, 0.002 if slot == "hold" else 0.02):
		_blank += 1
		return
	if slot == "hold":
		if OS.has_environment("LS_DEBUG"):
			img.save_png(_path(k) + ".raw.png")
		img = _fill_crop(img)
	img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	if not "@" in k:   # (a head on the outfit worn now is quick to take again, and there are hundreds of pairs)
		img.save_png(_path(k))
	if cbs.is_empty():
		return   # (v375: made ahead of time: saved, and loaded when a list asks for it)
	var tex := ImageTexture.create_from_image(img)
	_keep(k, tex)
	_send(cbs, tex)


func _take_prize(k: String, kind: String) -> void:
	var img: Image
	if kind == "drop":
		# The Bone Drop's own chest, as on its screen: its viewport is borrowed for one picture.
		var r := Reliquary.new()
		r.reset()
		var vp: SubViewport = r._vp
		r.remove_child(vp)
		add_child(vp)
		vp.size = SIZE * DRAW
		vp.msaa_3d = Viewport.MSAA_DISABLED
		r.cam_eye = Vector3(0, 1.75, 3.1)
		r.cam_at = Vector3(0, 0.55, 0)
		r.cam_zoom = 1.45
		r._place_camera()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		img = vp.get_texture().get_image()
		vp.queue_free()
		r.queue_free()
	else:
		_ring.visible = false
		_pivot.rotation.y = 0.0
		var thing := Node3D.new()
		_pivot.add_child(thing)
		var cm := LegendFinish.coin_mesh()
		var mat := LegendFinish.coin_material()
		if kind in ["coins", "purse", "hoard", "coin", "gems"]:
			# Version 509 (review of 499, fix 10, "bright coin piles"): the coins lit from within
			# a little, bright gold (the plain coin metal came out brown in a row's small picture).
			mat = mat.duplicate() as StandardMaterial3D
			mat.albedo_color = Color(1.0, 0.8, 0.26)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.68, 0.12)
			mat.emission_energy_multiplier = 0.55
			mat.roughness = 0.3
		match kind:
			"coins", "gems":
				# A heap: coins lying in a mound, two standing up in front.
				var rng := RandomNumberGenerator.new()
				rng.seed = 7
				for i in 14:
					var a := TAU * i / 7.0 + rng.randf() * 0.4
					var rr := 0.06 + 0.17 * float(i % 7) / 6.0 if i < 7 else 0.1 * rng.randf()
					var c := MeshInstance3D.new()
					c.mesh = cm
					c.material_override = mat
					c.position = Vector3(cos(a) * rr, 0.03 + (0.0 if i < 7 else 0.07 + 0.03 * (i % 3)), sin(a) * rr)
					c.rotation = Vector3(-PI / 2.0 + rng.randf_range(-0.35, 0.35), rng.randf() * TAU, 0)
					thing.add_child(c)
				for x in [-0.12, 0.14]:
					var c := MeshInstance3D.new()
					c.mesh = cm
					c.material_override = mat
					c.position = Vector3(x, 0.13, 0.24)
					c.rotation = Vector3(-0.55, x * 2.5, x)
					c.scale = Vector3.ONE * 0.8
					thing.add_child(c)
				if kind == "gems":
					# Version 650 (review of 633, fix 4): a bigger sum is the heap with cut gems
					# of three colours stuck in it, one big one on top.
					var gm := SphereMesh.new()
					gm.radius = 0.07
					gm.height = 0.14
					gm.radial_segments = 6
					gm.rings = 2
					var gcols := [Color(1.0, 0.2, 0.25), Color(0.3, 0.6, 1.0), Color(0.75, 0.35, 1.0)]
					for i in 5:
						var gmat := StandardMaterial3D.new()
						gmat.albedo_color = gcols[i % 3]
						gmat.emission_enabled = true
						gmat.emission = (gcols[i % 3] as Color) * 0.6
						gmat.roughness = 0.08
						gmat.metallic = 0.3
						var g := MeshInstance3D.new()
						g.mesh = gm
						g.material_override = gmat
						var a := PI * (0.15 + 0.7 * float(i) / 4.0)
						g.position = Vector3(cos(a) * 0.16, 0.12 + (0.08 if i == 2 else 0.0), sin(a) * 0.1 + 0.08) if i != 2 else Vector3(0, 0.22, 0.02)
						g.scale = Vector3(1.0, 1.45, 1.0) * (1.7 if i == 2 else 1.0)
						g.rotation = Vector3(0.3 * cos(a), 0, -0.4 * cos(a))
						thing.add_child(g)
				_cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.1, 0.03) - Vector3(0, 0.78, 1.1)), Vector3(0, 0.78, 1.1))
			"coin":
				var c := MeshInstance3D.new()
				c.mesh = cm
				c.material_override = mat
				c.position = Vector3(0, 0.15, 0)
				c.rotation = Vector3(0, 0.45, 0)
				thing.add_child(c)
				_cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.15, 0) - Vector3(0, 0.2, 0.75)), Vector3(0, 0.2, 0.75))
			"bones":
				# Version 436 (re-review of v428, fix 9: "every reward is a coin pile or a chest"):
				# the Bone Road's own picture, a heap of skulls and long bones (its currency).
				# A skull over two crossed long bones, as on a pirate's flag: big dark eyes, so it
				# reads as bones even at the size of a road row.
				var ivory := StandardMaterial3D.new()
				ivory.albedo_color = Color(0.93, 0.88, 0.74)
				ivory.roughness = 0.6
				var dark := StandardMaterial3D.new()
				dark.albedo_color = Color(0.08, 0.05, 0.06)
				dark.roughness = 0.9
				for sd in [-1.0, 1.0]:
					var bone := Node3D.new()
					bone.position = Vector3(0, 0.36, -0.12)
					bone.rotation = Vector3(0, 0, sd * 0.8)
					thing.add_child(bone)
					var shaft := MeshInstance3D.new()
					shaft.mesh = Props._cone(0.045, 0.045, 0.9, 8)
					shaft.material_override = ivory
					bone.add_child(shaft)
					for e in [-0.45, 0.45]:
						for kx in [-0.045, 0.045]:
							var knob := MeshInstance3D.new()
							knob.mesh = Props._sphere()
							knob.material_override = ivory
							knob.scale = Vector3.ONE * 0.065
							knob.position = Vector3(kx, e, 0)
							bone.add_child(knob)
				var skull := MeshInstance3D.new()
				skull.mesh = Props._sphere()
				skull.material_override = ivory
				skull.scale = Vector3(0.25, 0.23, 0.23)
				skull.position = Vector3(0, 0.42, 0.05)
				thing.add_child(skull)
				var jaw := MeshInstance3D.new()
				var jm := BoxMesh.new()
				jm.size = Vector3(0.26, 0.12, 0.2)
				jaw.mesh = jm
				jaw.material_override = ivory
				jaw.position = Vector3(0, 0.24, 0.1)
				thing.add_child(jaw)
				for ex in [-0.085, 0.085]:
					var eye := MeshInstance3D.new()
					eye.mesh = Props._sphere()
					eye.material_override = dark
					eye.scale = Vector3(0.065, 0.075, 0.04)
					eye.position = Vector3(ex, 0.43, 0.25)
					thing.add_child(eye)
				var nose := MeshInstance3D.new()
				nose.mesh = Props._sphere()
				nose.material_override = dark
				nose.scale = Vector3(0.025, 0.035, 0.02)
				nose.position = Vector3(0, 0.33, 0.27)
				thing.add_child(nose)
				for tx in [-0.06, -0.02, 0.02, 0.06]:
					var tooth := MeshInstance3D.new()
					var tb := BoxMesh.new()
					tb.size = Vector3(0.012, 0.05, 0.01)
					tooth.mesh = tb
					tooth.material_override = dark
					tooth.position = Vector3(tx, 0.25, 0.205)
					thing.add_child(tooth)
				_cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.36, 0) - Vector3(0, 0.55, 1.75)), Vector3(0, 0.55, 1.75))
			"purse", "hoard":
				# Version 436: a bigger heap of coins its own prop: a tied leather purse with coins
				# spilling out (80 to 160), an open chest brimming with them (180 and up).
				var wood := StandardMaterial3D.new()
				wood.albedo_color = Color(0.5, 0.29, 0.14) if kind == "hoard" else Color(0.6, 0.38, 0.2)
				wood.roughness = 0.85
				if kind == "purse":
					var bag := MeshInstance3D.new()
					bag.mesh = Props._sphere()
					bag.material_override = wood
					bag.scale = Vector3(0.3, 0.27, 0.28)
					bag.position = Vector3(0, 0.27, 0)
					thing.add_child(bag)
					var neck := MeshInstance3D.new()
					neck.mesh = Props._cone(0.13, 0.07, 0.16, 10)
					neck.material_override = wood
					neck.position = Vector3(0, 0.58, 0)
					thing.add_child(neck)
					var tie := MeshInstance3D.new()
					var tm := TorusMesh.new()
					tm.inner_radius = 0.065
					tm.outer_radius = 0.1
					tie.mesh = tm
					tie.material_override = mat
					tie.position = Vector3(0, 0.52, 0)
					thing.add_child(tie)
					for i in 12:   # (v509: a spill twice the size, so the pile reads as coins)
						var c := MeshInstance3D.new()
						c.mesh = cm
						c.material_override = mat
						c.position = Vector3(0.1 + 0.1 * (i % 4), 0.03 + 0.04 * (i / 4), 0.18 + 0.07 * (i % 3))
						c.rotation = Vector3(-PI / 2.0 + 0.3 * (i % 2), i * 1.1, 0)
						thing.add_child(c)
					thing.rotation = Vector3(0, -0.35, 0)
				else:
					var box := MeshInstance3D.new()
					var bm2 := BoxMesh.new()
					bm2.size = Vector3(0.78, 0.38, 0.5)
					box.mesh = bm2
					box.material_override = wood
					box.position = Vector3(0, 0.19, 0)
					thing.add_child(box)
					for x in [-0.3, 0.3]:   # gold bands
						var band := MeshInstance3D.new()
						var bb := BoxMesh.new()
						bb.size = Vector3(0.07, 0.4, 0.52)
						band.mesh = bb
						band.material_override = mat
						band.position = Vector3(x, 0.19, 0)
						thing.add_child(band)
					var lid := MeshInstance3D.new()
					var lm2 := BoxMesh.new()
					lm2.size = Vector3(0.78, 0.07, 0.5)
					lid.mesh = lm2
					lid.material_override = wood
					lid.position = Vector3(0, 0.5, -0.36)
					lid.rotation = Vector3(-1.2, 0, 0)
					thing.add_child(lid)
					var rng2 := RandomNumberGenerator.new()
					rng2.seed = 11
					for i in 22:   # the mound of coins over the brim
						var c := MeshInstance3D.new()
						c.mesh = cm
						c.material_override = mat
						var u := rng2.randf_range(-1.0, 1.0)
						var w := rng2.randf_range(-1.0, 1.0)
						c.position = Vector3(u * 0.32, 0.4 + 0.14 * (1.0 - u * u) * (1.0 - w * w), w * 0.2)
						c.scale = Vector3.ONE * 1.25
						c.rotation = Vector3(-PI / 2.0 + rng2.randf_range(-0.5, 0.5), rng2.randf() * TAU, 0)
						thing.add_child(c)
					thing.rotation = Vector3(0, 0.3, 0)
				# (from higher up for the chest, so the coins over its brim show)
				var eye_at := Vector3(0, 1.35, 1.45) if kind == "hoard" else Vector3(0, 0.95, 1.7)
				_cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.3, 0) - eye_at), eye_at)
			"goals":
				# Version 421: Today's Goals, a little slate with three ticks (it was the same gold
				# coin as the Bone Road's tile beside it).
				var slate := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.62, 0.74, 0.06)
				slate.mesh = bm
				var sm := StandardMaterial3D.new()
				sm.albedo_color = Color(0.2, 0.15, 0.1)
				sm.roughness = 0.8
				slate.material_override = sm
				slate.position = Vector3(0, 0.4, 0)
				thing.add_child(slate)
				var frame := MeshInstance3D.new()
				var fm := BoxMesh.new()
				fm.size = Vector3(0.7, 0.82, 0.04)
				frame.mesh = fm
				frame.material_override = mat
				frame.position = Vector3(0, 0.4, -0.02)
				thing.add_child(frame)
				var tick_m := StandardMaterial3D.new()
				tick_m.albedo_color = Color(0.4, 1.0, 0.5)
				tick_m.emission_enabled = true
				tick_m.emission = Color(0.15, 0.6, 0.2)
				var short_m := BoxMesh.new()
				short_m.size = Vector3(0.09, 0.045, 0.05)
				var long_m := BoxMesh.new()
				long_m.size = Vector3(0.17, 0.045, 0.05)
				for i in 3:
					var y := 0.62 - i * 0.22
					var tk := Node3D.new()
					tk.position = Vector3(-0.17, y, 0.05)
					thing.add_child(tk)
					for part in [[short_m, Vector3(-0.045, 0.0, 0), -0.8], [long_m, Vector3(0.04, 0.03, 0), 0.9]]:
						var pm := MeshInstance3D.new()
						pm.mesh = part[0]
						pm.material_override = tick_m
						pm.position = part[1]
						pm.rotation.z = part[2]
						tk.add_child(pm)
					var line := MeshInstance3D.new()
					var lm := BoxMesh.new()
					lm.size = Vector3(0.28, 0.035, 0.02)
					line.mesh = lm
					line.material_override = mat
					line.position = Vector3(0.1, y, 0.04)
					thing.add_child(line)
				thing.rotation = Vector3(0, 0.3, 0)
				_cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.4, 0) - Vector3(0, 0.55, 1.6)), Vector3(0, 0.55, 1.6))
			_:
				# A Lucky Start: a cut star of green glass with a gold rim light.
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				var sp := PackedVector2Array()
				for i in 10:
					sp.append(Vector2.from_angle(PI / 2.0 + TAU * i / 10.0) * (0.36 if i % 2 == 0 else 0.155))
				ChestShow._extrude(st, sp, Vector2.ZERO, 0.05, 0.1)
				st.generate_normals()
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.35, 0.95, 0.45)
				m.metallic = 0.35
				m.roughness = 0.16
				m.emission_enabled = true
				m.emission = Color(0.15, 0.6, 0.2)
				m.rim_enabled = true
				m.rim = 0.8
				var mi := MeshInstance3D.new()
				mi.mesh = st.commit()
				mi.material_override = m
				mi.position = Vector3(0, 0.4, 0)
				mi.rotation = Vector3(-0.15, 0.45, 0.15)
				thing.add_child(mi)
				_cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.4, 0) - Vector3(0, 0.62, 1.75)), Vector3(0, 0.62, 1.75))
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		img = _vp.get_texture().get_image()
		thing.queue_free()
	var cbs: Array = _waiting.get(k, [])
	_waiting.erase(k)
	_busy = false
	if img == null or img.is_empty() or _empty(img):
		_blank += 1
		return
	img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	img.save_png(_path(k))
	if cbs.is_empty():
		return   # (v375: made ahead of time: saved, and loaded when a list asks for it)
	var tex := ImageTexture.create_from_image(img)
	_keep(k, tex)
	_send(cbs, tex)


## Where the camera stands and what it looks at, for each slot. A weapon is looked at from
## the side it is held on; anything worn on the head from close up.
func _frame(slot: String, v: CharacterVisual, def: Dictionary) -> Array:
	var tall := false
	var extras: Array = def.get("style", {}).get("extras", [])
	for x in ["crown", "crypt_crown", "storm_halo", "flame_crown", "star_circlet", "moon_crown", "candle_crown", "lion_head", "halo", "horns", "starfall_crown", "emperor_crown"] + LanternLooks.HATS.keys():
		tall = tall or extras.has(x)
	match slot:
		"head":
			# (Version 397: a little further back, so no hat or horn is cut off by the card.)
			var y := 1.74 if tall else 1.55
			if extras.has("crypt_crown"):   # (the tallest: its wings, horns and soul flame)
				return [Vector3(0.0, 2.2, 4.7), Vector3(0, 1.95, 0)]
			# (Build 958: a costume's own head, the Storm Halo and the Flame Horns stand taller than
			# a hat, and the card cut their tops off)
			if extras.any(func(x): return LanternLooks.HATS.has(x) or x in ["storm_halo", "flame_crown"]):
				var up := 0.16 if extras.has("aurora_crown") else 0.0
				return [Vector3(0.0, 2.12 + up, 4.5 + up * 4.0), Vector3(0, 1.84 + up, 0)]
			# (v426, re-review of v420 fix 9: closer, the hat or crown fills the card)
			# (Version 625, 12-critic review of 609 fix 4: "head cards chop faces at the nose
			# under the label": a step back and lower, head and shoulders above the name)
			return [Vector3(0.0, y + 0.1, 3.8 if tall else 3.05), Vector3(0, y - 0.14, 0)]
		"hold":
			var wide := false
			for n in v.find_children("2H_*", "MeshInstance3D", true, false):
				if str(n.name) in ["2H_Sword", "2H_Axe"] and (n as Node3D).is_visible_in_tree():
					wide = true
			# (Version 397: the whole hero holding it; the close-up cut their head off.)
			if wide:
				return [Vector3(-0.55, 1.5, 5.5), Vector3(-0.5, 1.02, 0)]
			return [Vector3(0.05, 1.6, 4.5), Vector3(-0.1, 1.36, 0)]
		"aura":
			# (Version 362: from higher up, so the aura's own mark on the floor shows whole.)
			# (v407: further back, so the head no longer pokes out of the top of the card)
			# (v496, fix 7: "four locked aura cards are the same tiny hero": closer and more from
			# above, so the aura's own mark and motes fill the card around the hero's feet)
			# (v516, review of 509 fix 8: "aura tiles crop the hero's head off": further back,
			# the whole hero from head to the aura's mark on the floor)
			# (v560, review of 552 fix 6: "Wildfire, Thunder and Warlord differ only by a faint
			# haze": low and close now, near eye height, so the aura's flames, bolts and motes
			# stand up round the hero and fill the card, not a mark seen from above)
			# (v607, review of 598 fix 9: "tile edges cut off the heads", and each aura's own
			# charm rises to head height: a step back, the whole hero and the charm in)
			# (Version 625, review of 609 fix 4: "horns and hoods break through the card top";
			# "the charms are too tiny to read": further back, and the charm far bigger)
			return [Vector3(0, 1.85, 5.8), Vector3(0, 1.08, 0)]
		"set":
			return [Vector3(0, 1.9, 7.2), Vector3(0, 1.22, 0)]
		"glow":
			# (Version 397: a glow is told by its ring's outline, so its card looks down on the
			# ring, whole, with the whole hero standing in it.)
			# (Version 415, re-review of v410 fix 5: "six glows look the same except the ring
			# colour": closer and more from above, so the ring's outline fills the card.)
			# (v560, review of 552 fix 6: straight down, the Mage's hat covered the ring; tilted to
			# about 50 degrees, the ring shows whole in front of the hero)
			# (v607, review of 598 fix 9: "glow tiles crop the hero's head at the top": a little
			# further back, the hat or helmet inside the card)
			return [Vector3(0, 4.45, 3.95), Vector3(0, 0.3, 0)]
		"legend":
			# Close on the prize itself (a pet flies, and a finisher bursts, at the hero's right on
			# the screen); the hero is half in the picture, to show it is worn.
			var lid := str(def.style.legend.values()[0])
			# Version 383 (visual review of 375, fix 8): closer still, on the item: a card's
			# picture is small, and the whole Knight with a tiny lantern beside him read as
			# "the same Knight again" on every card.
			# Version 691 (12-critic review of 686, fix 1: "Wyrm, Raven and Wisp tiles show a
			# sliver of hero; the Mimic's chest and the Soul Harvest skeleton hide the hero; the
			# Phoenix tile cuts the head"): each card is framed on the hero and the prize
			# together, head to boots, the prize beside them, both inside the card's soft edge.
			var own := {
				"wisp": [Vector3(0.45, 1.45, 4.9), Vector3(0.4, 1.0, 0)],
				"raven": [Vector3(0.2, 1.6, 4.4), Vector3(0.2, 1.15, 0)],
				"mimic": [Vector3(0.45, 1.35, 4.7), Vector3(0.4, 0.8, 0)],
				"wyrm": [Vector3(0.65, 1.8, 5.8), Vector3(0.6, 1.25, 0)],   # (v436: the Wyrm is bigger and wider out)
				# (Version 397: wider, on the skeleton the finisher bursts out of; v691: and the hero)
				"gold_rush": [Vector3(0.75, 1.55, 5.6), Vector3(0.7, 0.85, 0)],
				"soul_harvest": [Vector3(0.7, 1.55, 5.6), Vector3(0.65, 0.88, 0)],
				"phoenix": [Vector3(-0.1, 1.85, 5.6), Vector3(-0.1, 1.25, 0)],
				# (v536, review of 519 fix 8: the card cut the crown of skulls off, so it read as
				# "a bald hero on a throne": back a little and higher, crown to footstep)
				"emperor": [Vector3(0.0, 2.05, 5.6), Vector3(0, 1.38, 0)],
			}
			if own.has(lid):
				return own[lid]
			match str(def.style.legend.keys()[0]):
				"steps":
					# (v664, re-review of 662: "the Ember Steps tile is framed on the feet, so the
					# hero has no head": the whole hero from above, the burning steps round them)
					return [Vector3(0.0, 3.3, 4.3), Vector3(0, 0.8, 0.35)]
				"wings":
					return [Vector3(-0.1, 1.75, 5.0), Vector3(-0.1, 1.2, 0)]
				"grand":
					return [Vector3(0.0, 1.52, 4.64), Vector3(0, 1.0, 0)]
	# (Version 397: the whole hero, plume to boots: the Knight's crest was cut off the card.)
	if tall and slot == "outfit":   # (Dec 23 2026: an outfit with a head of its own: its horns and flames under the badges)
		return [Vector3(0, 1.78, 6.5), Vector3(0, 1.3, 0)]
	return [Vector3(0, 1.5, 5.5), Vector3(0, 1.02, 0)]


## Where the hands are, in the picture's world, as a box grown round them by what they hold
## (KayKit's weapons are skinned to the hand bone, so their own boxes don't show where they are).
func _held_box(v: CharacterVisual) -> AABB:
	var skel := Art._find_skeleton(v)
	if skel == null:
		return AABB()
	var pts: Array[Vector3] = []
	for bn in ["handslot.r", "handslot.l"]:
		var bi := skel.find_bone(bn)
		if bi >= 0:
			pts.append(skel.global_transform * skel.get_bone_global_pose(bi).origin)
	if pts.is_empty():
		return AABB()
	var wide := false
	for n in v.find_children("2H_*", "MeshInstance3D", true, false):
		wide = wide or (n as Node3D).is_visible_in_tree()
	var grow := 0.42 if wide else 0.2   # (v415: tighter, so the weapon fills its card; v454: tighter again, knives were specks)
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	box = box.grow(grow)
	# (759 review fix 3: Hollis's card is his chain and its end, not the room between his hands)
	var chains := v.find_children("WardenChain", "", true, false)
	if not chains.is_empty():
		box = AABB((chains[0] as Node3D).global_position, Vector3.ZERO)
	# (the great made weapons hang off the hand bones as plain meshes: their own boxes are
	# true, so a long blade or a big axe head is taken in whole)
	for mi in v.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		# (only what the game built: the model's own weapons give boxes far off their shape)
		if m.owner != null or not m.is_visible_in_tree() or m.mesh == null or not _in_hand(m):
			continue
		var b := m.global_transform * m.get_aabb()
		if b.size.length() < 3.2:   # (not a glow quad or a trail)
			box = box.merge(b.grow(0.06))
			if OS.has_environment("LS_DEBUG"):
				print("  in hand ", m.name, " ", b.size)
	box.position.y = maxf(box.position.y, 0.05)
	if OS.has_environment("LS_DEBUG"):
		print("HELD ", box, " wide=", wide)
	return box


## True for a mesh held in a hand: KayKit's own weapons (skinned, right under the skeleton)
## and anything hung on a hand bone; false for what hangs on the head, back or shoulders.
static func _in_hand(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p is Skeleton3D:
			return true
		if p is BoneAttachment3D:
			var bn := str((p as BoneAttachment3D).bone_name)
			return bn.begins_with("handslot") or bn.begins_with("hand") or bn.begins_with("wrist")
		p = p.get_parent()
	return false


## Version 468 (review of 456, fix 9, "bigger weapon tiles"): a weapon's picture is cut down
## to what was drawn (a square round it, a little margin), so the weapon fills its card
## whatever its shape: twin axes were clipped by the card's edge while frost axes were two
## pale specks in the middle of an empty card. The camera stands back first (_frame_box),
## so nothing is cut off before the cut.
static func _fill_crop(img: Image) -> Image:
	var used := _seen_rect(img)   # (v496: only what is really seen; faint glow made a staff look wide)
	if used.size.x < 8 or used.size.y < 8:
		return img
	var side := int(maxf(used.size.x, used.size.y) * 1.1)
	var c := used.get_center()
	# v496 (review of 489, fix 7): a long thin weapon (a staff, a spine) still came out as a
	# line down the card. The card is cut to its head instead: the heavier end, filling it.
	var tall := used.size.y >= used.size.x
	var long_side := maxi(used.size.x, used.size.y)
	if long_side > mini(used.size.x, used.size.y) * 2.2:
		var a := used.position
		var mid := used.get_center()
		var w1 := _weight(img, Rect2i(a, Vector2i(used.size.x, used.size.y / 2) if tall else Vector2i(used.size.x / 2, used.size.y)))
		var w2 := _weight(img, Rect2i(Vector2i(a.x, mid.y), Vector2i(used.size.x, used.size.y - used.size.y / 2)) if tall else Rect2i(Vector2i(mid.x, a.y), Vector2i(used.size.x - used.size.x / 2, used.size.y)))
		side = int(long_side * 0.75)
		var off := int(long_side * 0.5 - side * 0.5)
		var sign := -1 if w1 >= w2 else 1
		c = mid + (Vector2i(0, sign * off) if tall else Vector2i(sign * off, 0))
	side = mini(side, mini(img.get_width(), img.get_height()))
	var x := clampi(c.x - side / 2, 0, img.get_width() - side)
	var y := clampi(c.y - side / 2, 0, img.get_height() - side)
	return img.get_region(Rect2i(x, y, side, side))


static func _seen_rect(img: Image) -> Rect2i:
	var lo := Vector2i(img.get_width(), img.get_height())
	var hi := Vector2i(-1, -1)
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			if img.get_pixel(x, y).a > 0.35:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	if hi.x < 0:
		return Rect2i()
	return Rect2i(lo, hi - lo + Vector2i(2, 2))


static func _weight(img: Image, r: Rect2i) -> int:
	var n := 0
	for y in range(r.position.y, r.end.y, 3):
		for x in range(r.position.x, r.end.x, 3):
			if img.get_pixel(x, y).a > 0.3:
				n += 1
	return n


## The camera for a card filled by `box`: in front of it and a little above, far enough back
## that its longest side fits the card with a margin.
func _frame_box(box: AABB) -> Array:
	var c := box.get_center()
	var reach := maxf(maxf(box.size.x, box.size.y), 0.45)
	var dist := reach * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) * 1.45 + box.size.z * 0.5   # (v468: well back; the picture is cut down to the weapon after, _fill_crop)   # (v454: was 1.04)
	return [c + Vector3(0.0, dist * 0.18, dist), c]


## True when (almost) nothing was drawn: fewer than 2% of the pixels are seen.
static func _empty(img: Image, least := 0.02) -> bool:
	var seen := 0
	var step := 4
	var n := 0
	for y in range(0, img.get_height(), step):
		for x in range(0, img.get_width(), step):
			n += 1
			if img.get_pixel(x, y).a > 0.3:
				seen += 1
	return seen < n * least
