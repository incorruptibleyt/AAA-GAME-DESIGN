extends SceneTree
## Final icon (Nov 29 redesign after the polish pass, "King bites the red-hot iron chain"):
##   crown crowns=0.64 crowny=0.8 spikes=3 spikeh=1.2 jaw=40 headtilt=16 yaw=0 cam=0,1.05,6 tgt=0,1.48,0
##   fov=18.5 lights=gold rim=3 key=3.1 bone=1.3,1.22,1.08 brows=1.79,0.40,-24,0.26 eyes=1,0.9,0.3,0.075
##   eyepos=0.17,1.66,0.38 headspace linkscale=1.6 hide=Skeleton_Warrior_ArmLeft,Skeleton_Warrior_ArmRight
##   linkcol=0.3,0.27,0.3 glow=0.0
##   chain=-1.3,2.0,-0.3;-0.6,1.65,0.05;-0.22,1.40,0.12;0.05,1.33,0.13;0.4,1.05,0.45;0.8,0.6,0.75;1.3,0.0,1.1
##   (+ only=chain and only=eyes renders), then (final, red-hot chain, no flame walls) with HEATR=0.32 HEATMIN=0:
##   icon_compose2.py full.png teal <dir> chain=chain.png eyes=eyes.png eyecol=255,220,80 rays=12
##     chainline=13 hotseams=13 heat=0.47,0.62 embers=70 chainglow=22
## Icon renderer, second generation (the November 29 icon redesign). Renders one character
## up close on a transparent background; tools/store/icon_compose2.py adds the backdrop,
## glow and outline. Runs under a display:
##   godot --rendering-driver opengl3 -s tools/store/render_icon2.gd -- <args> out=<file.png>
## Args:
##   model=Skeleton_Warrior|Skeleton_Mage|Skeleton_Minion|Skeleton_Rogue|Knight|Barbarian|...
##   crown            the Bone King's gold crown (hides the warrior helmet)
##   hide=A,B         mesh names to hide (e.g. Skeleton_Mage_Hat)
##   weapon=Skeleton_Axe[@handslot.l]   a weapon in the right (or named) hand
##   anim=Name@t yaw= cam=x,y,z tgt=x,y,z fov= roll=deg (camera roll)
##   jaw=deg headtilt=deg headturn=deg
##   eyes=r,g,b,radius eyepos=x,y,z   glowing eye balls (x is mirrored) in rest-pose model units
##   ring=y,tilt,scale                the old chain ellipse round the chest
##   chain=x,y,z;x,y,z;...            a chain along this path (world units), linkscale=
##   lights=king|hell|frost|toxic|gold
##   pos=x,y,z  move the main model; extra=Key@x,y,z@yaw@Anim@t@weaponR@weaponL|...  more characters
##   prop=res://path.glb@x,y,z@yaw@scale|...  dungeon props
##   only=chain|eyes                  render just the chain or just the eyes (for glow masks)

const LINK := Color(1.0, 0.62, 0.2)

var a := {}
var _chain_nodes: Array[Node3D] = []
var _eye_nodes: Array[Node3D] = []
var _extra_nodes: Array[Node3D] = []


func _initialize() -> void:
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if i < 0:
			a[s] = "1"
		else:
			a[s.substr(0, i)] = s.substr(i + 1)
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.45, 0.6)
	env.environment.ambient_light_energy = float(a.get("amb", "0.7"))
	world.add_child(env)
	var cam := Camera3D.new()
	world.add_child(cam)
	var key: String = a.get("model", "Skeleton_Warrior")
	var anim: String = a.get("anim", "Idle_Combat@0.3")
	var sk := _model(world, key, deg_to_rad(float(a.get("yaw", "-8"))), anim.get_slice("@", 0), float(anim.get_slice("@", 1)))
	if a.has("weapon"):
		var w: String = a["weapon"]
		var slot := "handslot.r"
		if w.contains("@"):
			slot = w.get_slice("@", 1)
			w = w.get_slice("@", 0)
		Art.attach_to_bone(sk, slot, w)
	if a.has("crown"):
		_crown(sk)
	if a.has("pos"):
		sk.position = _vec(a["pos"])
	if a.has("mscale"):
		sk.scale = Vector3.ONE * float(a["mscale"])
	# extra characters: extra=Key@x,y,z@yawdeg@Anim@t@weapon|...
	if a.has("extra"):
		for e in String(a["extra"]).split("|"):
			var f := e.split("@")
			var n := _model(world, f[0], deg_to_rad(float(f[2])), f[3] if f.size() > 3 else "Idle", float(f[4]) if f.size() > 4 else 0.0)
			n.position = _vec(f[1])
			_extra_nodes.append(n)
			if f.size() > 5 and f[5] != "":
				Art.attach_to_bone(n, "handslot.r", f[5])
			if f.size() > 6 and f[6] != "":
				Art.attach_to_bone(n, "handslot.l", f[6])
	# props: prop=res://path.glb@x,y,z@yawdeg@scale|...
	if a.has("prop"):
		for e in String(a["prop"]).split("|"):
			var f := e.split("@")
			var ps := load(f[0]) as PackedScene
			var n := ps.instantiate() as Node3D
			world.add_child(n)
			_extra_nodes.append(n)
			n.position = _vec(f[1])
			n.rotation.y = deg_to_rad(float(f[2]) if f.size() > 2 else 0.0)
			n.scale = Vector3.ONE * (float(f[3]) if f.size() > 3 else 1.0)
	if a.has("hide"):
		Art.hide_parts(sk, Array(String(a["hide"]).split(",")))
	await process_frame
	var ap := _find_anim(sk)
	if ap:
		ap.pause()
	var skel := Art._find_skeleton(sk)
	var hb := skel.find_bone("head")
	if a.has("headtilt") or a.has("headturn"):
		var q := skel.get_bone_pose_rotation(hb)
		q = q * Quaternion(Vector3.UP, deg_to_rad(float(a.get("headturn", "0"))))
		q = q * Quaternion(Vector3.RIGHT, deg_to_rad(-float(a.get("headtilt", "0"))))
		skel.set_bone_pose_rotation(hb, q)
	if a.has("jaw"):
		_open_jaw(sk, float(a["jaw"]))
	if a.has("eyes"):
		_eyes(sk)
	if a.has("brows"):
		_brows(sk)
	if a.has("bone"):
		_tint_bone(sk, String(a["bone"]).split_floats(","))
	# head space: rest-pose model units carried along with the posed head bone
	var head_xf := sk.global_transform * skel.get_bone_global_pose(hb) * skel.get_bone_global_rest(hb).affine_inverse()
	cam.fov = float(a.get("fov", "20"))
	cam.look_at_from_position(_vec(a.get("cam", "0.2,1.3,6")), _vec(a.get("tgt", "0,1.6,0")))
	cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(float(a.get("roll", "0"))))
	_lights(world, a.get("lights", "king"))
	if a.has("ring"):
		var f := String(a["ring"]).split_floats(",")
		_ring_chain(world, f[0], f[1], f[2])
	if a.has("chain"):
		for path in String(a["chain"]).split("|"):
			_path_chain(world, path, float(a.get("linkscale", "1.3")), head_xf if a.has("headspace") else Transform3D())
	if a.has("clink"):
		for c in String(a["clink"]).split("|"):
			_clink(world, c)
	var only: String = a.get("only", "")
	if only != "":
		sk.visible = false
		for n in _extra_nodes:
			n.visible = false
		for n in _chain_nodes:
			n.visible = only == "chain"
		for n in _eye_nodes:
			n.visible = only == "eyes"
		# eyes are on the skeleton: show the skeleton but make everything else invisible
		if only == "eyes":
			sk.visible = true
			_hide_all_meshes(sk)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var out: String = a.get("out", "user://icon3d.png")
	img.save_png(out)
	print("saved ", out)
	quit()


func _hide_all_meshes(n: Node) -> void:
	if n is MeshInstance3D and not (n in _eye_nodes):
		(n as MeshInstance3D).visible = false
	for c in n.get_children():
		_hide_all_meshes(c)


func _lights(world: Node3D, kind: String) -> void:
	var front := Color(1.0, 0.96, 0.9)
	var rim_a := Color(1.0, 0.45, 0.9)
	var rim_b := Color(0.55, 0.45, 1.0)
	match kind:
		"hell":
			rim_a = Color(1.0, 0.35, 0.1)
			rim_b = Color(1.0, 0.15, 0.2)
			front = Color(1.0, 0.92, 0.82)
		"frost":
			rim_a = Color(0.3, 0.9, 1.0)
			rim_b = Color(0.4, 0.6, 1.0)
			front = Color(0.9, 0.97, 1.0)
		"toxic":
			rim_a = Color(0.5, 1.0, 0.3)
			rim_b = Color(0.2, 0.9, 0.6)
		"splitr":
			# cool teal rim on the right edge, warm on the left (chain) side
			rim_a = Color(0.35, 0.95, 1.0)
			rim_b = Color(1.0, 0.6, 0.25)
		"split":
			# warm rim on the chain side, cool teal rim on the other edge
			rim_a = Color(1.0, 0.7, 0.3)
			rim_b = Color(0.3, 0.95, 1.0)
		"gold":
			rim_a = Color(1.0, 0.8, 0.3)
			rim_b = Color(1.0, 0.55, 0.2)
	var e := float(a.get("rim", "4.0"))
	_light(world, Vector3(-1.2, 2.8, 3.0), front, float(a.get("key", "2.2")))
	_light(world, Vector3(1.6, 1.2, 2.2), Color(0.95, 0.92, 1.0), 0.9)
	_light(world, Vector3(2.2, 2.6, -1.4), rim_a, e)
	_light(world, Vector3(-2.2, 2.6, -1.4), rim_b, e)
	_light(world, Vector3(0.0, 4.0, -0.5), Color(1.0, 0.85, 0.6), 1.5)
	if a.has("under"):
		# a coloured light from below, like a fire at the feet
		var c := String(a["under"]).split_floats(",")
		_light(world, Vector3(0.3, 0.2, 2.0), Color(c[0], c[1], c[2]), c[3])


func _chain_mat() -> StandardMaterial3D:
	var col := LINK
	if a.has("linkcol"):
		var f := String(a["linkcol"]).split_floats(",")
		col = Color(f[0], f[1], f[2])
	var m := U.mat(col, 0.35, float(a.get("glow", "0.35")))
	m.metallic = 0.5
	return m


func _link(world: Node3D, from: Vector3, to: Vector3, i: int, mesh: Mesh, m: Material, sc: float) -> void:
	var link := MeshInstance3D.new()
	link.mesh = mesh
	link.material_override = m
	world.add_child(link)
	link.look_at_from_position((from + to) * 0.5, to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT)
	link.rotate_object_local(Vector3.FORWARD, PI * 0.5 * (i % 2) + deg_to_rad(float(a.get("chainroll", "45"))))
	link.scale = Vector3(1.0, 1.0, 1.5)
	_chain_nodes.append(link)


func _torus(sc: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	var th := float(a.get("linkthick", "0"))
	mesh.inner_radius = (0.06 - th) * sc
	mesh.outer_radius = (0.13 + th) * sc
	mesh.rings = 24
	mesh.ring_segments = 10
	return mesh


func _ring_chain(world: Node3D, y: float, tilt: float, sc: float) -> void:
	var mesh := _torus(sc)
	var m := _chain_mat()
	var pts: Array[Vector3] = []
	var n := int(round(16 / sc))
	for i in n:
		var t := TAU * i / n
		var p := Vector3(cos(t) * 0.74, 0.0, sin(t) * 0.52)
		p.y = y + p.x * tilt
		pts.append(p)
	for i in n:
		_link(world, pts[i], pts[(i + 1) % n], i, mesh, m, sc)


## A chain through the given points, resampled so the links sit at an even spacing.
func _path_chain(world: Node3D, path: String, sc: float, xf: Transform3D) -> void:
	var pts: Array[Vector3] = []
	for p in path.split(";"):
		pts.append(xf * _vec(p))
	var curve := Curve3D.new()
	for p in pts:
		curve.add_point(p)
	# smooth it: Catmull-Rom style handles
	for i in curve.point_count:
		var prev := pts[maxi(i - 1, 0)]
		var nxt := pts[mini(i + 1, pts.size() - 1)]
		var tan := (nxt - prev) * 0.25
		curve.set_point_in(i, -tan)
		curve.set_point_out(i, tan)
	var step := 0.2 * sc
	curve.bake_interval = step * 0.25
	var length := curve.get_baked_length()
	var n := int(length / step)
	var mesh := _torus(sc)
	var m := _chain_mat()
	for i in n:
		var p0 := curve.sample_baked(i * step)
		var p1 := curve.sample_baked((i + 1) * step)
		_link(world, p0, p1, i, mesh, m, sc)
		if a.has("chainlight") and i % 3 == 1:
			# the burning chain lights what is round it (warm bounce on skull and crown)
			var l := OmniLight3D.new()
			world.add_child(l)
			l.position = p0 + Vector3(0, 0, 0.15)
			l.light_color = Color(1.0, 0.5, 0.15)
			l.light_energy = float(a["chainlight"])
			l.omni_range = 1.4


func _vec(t: String) -> Vector3:
	var f := t.split_floats(",")
	return Vector3(f[0], f[1], f[2])


func _crown(sk: Node3D) -> void:
	var skel := Art._find_skeleton(sk)
	if skel == null or skel.find_bone("head") < 0:
		return
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = "head"
	var crown := Node3D.new()
	att.add_child(crown)
	crown.position = Vector3(0.0, float(a.get("crowny", "0.84")), 0.02)
	crown.rotation = Vector3(deg_to_rad(-6.0), 0.0, deg_to_rad(float(a.get("crownroll", "-9"))))
	crown.scale = Vector3.ONE * float(a.get("crowns", "0.82"))
	var gc := String(a.get("crowncol", "1.0,0.76,0.24")).split_floats(",")
	var gold := U.mat(Color(gc[0], gc[1], gc[2]), 0.28, float(a.get("crownglow", "0.18")))
	gold.metallic = 0.45
	var dc := String(a.get("rimcol", "0.75,0.45,0.1")).split_floats(",")
	var dark_gold := U.mat(Color(dc[0], dc[1], dc[2]), 0.4, 0.05)
	dark_gold.metallic = 0.45
	var band := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.bottom_radius = 0.47
	bm.top_radius = 0.53
	bm.height = 0.24
	bm.radial_segments = 28
	band.mesh = bm
	band.material_override = gold
	crown.add_child(band)
	var rim := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.44
	rm.outer_radius = 0.52
	rim.mesh = rm
	rim.material_override = dark_gold
	rim.position.y = -0.11
	if not a.has("norim"):
		crown.add_child(rim)
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.11
	var spikes := int(a.get("spikes", "5"))
	for i in spikes:
		var ang := PI * 0.5 + i / float(spikes) * TAU
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var spike := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.0
		sm.bottom_radius = 0.15
		sm.height = (0.42 if i == 0 else 0.34) * float(a.get("spikeh", "1"))
		sm.radial_segments = 4
		spike.mesh = sm
		spike.material_override = gold
		spike.position = dir * 0.48 + Vector3(0, 0.12 + sm.height * 0.5, 0)
		spike.rotation.y = -ang + PI * 0.25
		crown.add_child(spike)
		var tip := MeshInstance3D.new()
		tip.mesh = ball
		tip.material_override = gold
		tip.position = dir * 0.48 + Vector3(0, 0.12 + sm.height + 0.03, 0)
		crown.add_child(tip)
	var red := U.mat(Color(0.95, 0.1, 0.18), 0.15, 0.9)
	var blue := U.mat(Color(0.2, 0.55, 1.0), 0.15, 0.9)
	U.sphere(crown, 0.085, red, Vector3(0, 0.0, 0.5))
	for side: float in [-1.0, 1.0]:
		var ang := PI * 0.5 + side * 0.75
		U.sphere(crown, 0.055, blue, Vector3(cos(ang) * 0.5, 0.0, sin(ang) * 0.5))
	Art.hide_parts(sk, ["Skeleton_Warrior_Helmet"])


func _open_jaw(sk: Node3D, deg: float) -> void:
	var skel := Art._find_skeleton(sk)
	var jaw: MeshInstance3D = sk.find_child("*_Jaw", true, false)
	if skel == null or jaw == null:
		return
	var head := skel.find_bone("head")
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = "head"
	var copy := MeshInstance3D.new()
	copy.mesh = jaw.mesh
	att.add_child(copy)
	var to_bone := skel.get_bone_global_rest(head).affine_inverse()
	var hinge := to_bone * Vector3(0.0, 1.43, -0.06)
	var swing := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(deg)), Vector3.ZERO)
	copy.transform = Transform3D(Basis(), hinge) * swing * Transform3D(Basis(), -hinge) * to_bone
	jaw.visible = false
	var mouth := U.sphere(att, 0.2, U.mat(Color(0.06, 0.02, 0.08), 1.0), to_bone * Vector3(0.0, 1.42, 0.12))
	mouth.scale = Vector3(1.3, 0.7, 0.9)


## Glowing balls in the eye sockets, fixed to the head bone.
func _eyes(sk: Node3D) -> void:
	var skel := Art._find_skeleton(sk)
	var head := skel.find_bone("head")
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = "head"
	var to_bone := skel.get_bone_global_rest(head).affine_inverse()
	var c := String(a["eyes"]).split_floats(",")
	var p := _vec(a.get("eyepos", "0.17,1.62,0.36"))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c[0], c[1], c[2])
	for side: float in [-1.0, 1.0]:
		var e := U.sphere(att, c[3], m, to_bone * Vector3(p.x * side, p.y, p.z))
		e.scale = Vector3(1.0, 1.15, 0.6)
		_eye_nodes.append(e)


func _model(parent: Node3D, key: String, yaw: float, anim: String, at := 0.0) -> Node3D:
	var scene := Art.get_model(key)
	var node := scene.instantiate() as Node3D
	Art.bind_skins(node)
	parent.add_child(node)
	node.rotation.y = yaw
	var ap := _find_anim(node)
	if ap and ap.has_animation(anim):
		ap.play(anim)
		ap.seek(at, true)
		ap.speed_scale = 0.0
	return node


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_anim(c)
		if r:
			return r
	return null


func _light(parent: Node3D, pos: Vector3, color: Color, energy: float) -> void:
	var l := OmniLight3D.new()
	parent.add_child(l)
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 12.0


## Two dark brow ridges slanting down to the nose, so the face looks angry.
func _brows(sk: Node3D) -> void:
	var skel := Art._find_skeleton(sk)
	var head := skel.find_bone("head")
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = "head"
	var to_bone := skel.get_bone_global_rest(head).affine_inverse()
	var f := String(a["brows"]).split_floats(",")   # y, z, angle, width
	var m := U.mat(Color(0.5, 0.42, 0.38), 0.8)
	for side: float in [-1.0, 1.0]:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(f[3], 0.1, 0.14)
		b.mesh = bm
		b.material_override = m
		att.add_child(b)
		var xf := Transform3D(Basis(Vector3.FORWARD, deg_to_rad(f[2]) * side), Vector3(0.17 * side, f[0], f[1]))
		b.transform = to_bone * xf


## Warmer, brighter bone: multiplies the skeleton's albedo.
func _tint_bone(sk: Node, c: PackedFloat64Array) -> void:
	if sk is MeshInstance3D:
		var mi := sk as MeshInstance3D
		if mi.material_override == null and mi.mesh:
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i)
				if m is StandardMaterial3D:
					var d := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
					d.albedo_color = Color(c[0], c[1], c[2])
					mi.set_surface_override_material(i, d)
	for ch in sk.get_children():
		_tint_bone(ch, c)


## A broken (open) chain link: clink=cx,cy,cz;dx,dy,dz;rolldeg;gapcentredeg;gapdeg;scale
## centre, travel direction, roll about the travel axis, where the gap sits on the ring
## (0 = the forward end, 180 = the back end), how wide the gap is, link scale.
func _clink(world: Node3D, spec: String) -> void:
	var f := spec.split(";")
	var c := _vec(f[0])
	var d := _vec(f[1]).normalized()
	var roll := deg_to_rad(float(f[2]))
	var gc := deg_to_rad(float(f[3]))
	var gw := deg_to_rad(float(f[4]))
	var sc := float(f[5])
	var root_n := Node3D.new()
	world.add_child(root_n)
	root_n.look_at_from_position(c, c + d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)
	root_n.rotate_object_local(Vector3.FORWARD, roll)
	_chain_nodes.append(root_n)
	var m := _chain_mat()
	var th := float(a.get("linkthick", "0"))
	var R := 0.095 * sc
	var r := (0.035 + th) * sc
	var n := int(a.get("clinkseg", "40"))
	var pts: Array[Vector3] = []
	for i in n + 1:
		var t := gc + gw * 0.5 + (TAU - gw) * i / float(n)
		# forward is -Z; ring in the XZ plane, stretched 1.5 along Z
		pts.append(Vector3(sin(t) * R, 0.0, -cos(t) * R * 1.5))
	var taper := int(a.get("taper", "7"))
	for i in n:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		# distance (in segments) from the nearest torn end: the metal necks down and glows there
		var de := mini(i, n - 1 - i)
		var k0 := clampf(float(mini(i, n - i)) / taper, 0.0, 1.0)
		var k1 := clampf(float(mini(i + 1, n - i - 1)) / taper, 0.0, 1.0)
		var r0 := r * lerpf(0.4, 1.0, sqrt(k0))
		var r1 := r * lerpf(0.4, 1.0, sqrt(k1))
		var seg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r1
		cm.bottom_radius = r0
		cm.height = p0.distance_to(p1) + 0.002
		cm.radial_segments = 12
		seg.mesh = cm
		var mm: Material = m
		if de < taper:
			var t := 1.0 - float(de) / taper
			var hm := StandardMaterial3D.new()
			hm.albedo_color = Color(0.2, 0.18, 0.22).lerp(Color(1.0, 0.55, 0.15), t)
			hm.emission_enabled = true
			hm.emission = Color(1.0, 0.45, 0.1).lerp(Color(1.0, 0.9, 0.6), t * t)
			hm.emission_energy_multiplier = float(a.get("tiphot", "2.5")) * t * t
			mm = hm
		seg.material_override = mm
		root_n.add_child(seg)
		var mid := (p0 + p1) * 0.5
		var y := (p1 - p0).normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
		seg.transform = Transform3D(Basis(x, y, x.cross(y)), mid)
		var j := MeshInstance3D.new()
		var js := SphereMesh.new()
		js.radius = r1
		js.height = r1 * 2.0
		js.radial_segments = 12
		js.rings = 6
		j.mesh = js
		j.material_override = mm
		j.position = p1
		root_n.add_child(j)
	# torn ends: a small unshaded white-hot bead (also the compositor's heat marker)
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.0, 0.72, 0.3)
	for p in [pts[0], pts[n]]:
		var e := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = r * 0.42
		em.height = r * 0.84
		e.mesh = em
		e.material_override = hot
		e.position = p
		root_n.add_child(e)
