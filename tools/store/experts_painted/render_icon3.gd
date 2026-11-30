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
var _torn_pts: Array[Vector3] = []
var _frag_nodes: Array[Node3D] = []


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
	if a.has("bonerot"):
		# bonerot=bone@x,y,z;...  extra local rotation in degrees (pose the arms by hand)
		for e in String(a["bonerot"]).split(";"):
			var bn := e.get_slice("@", 0)
			var bi := skel.find_bone(bn)
			if bi < 0:
				print("NOBONE ", bn)
				continue
			var r := _vec(e.get_slice("@", 1))
			var q2 := skel.get_bone_pose_rotation(bi)
			q2 = q2 * Quaternion.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)))
			skel.set_bone_pose_rotation(bi, q2)
	if a.has("bones"):
		print("BONES ", skel.get_bone_count())
		for bi in skel.get_bone_count():
			print("BONE ", skel.get_bone_name(bi))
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
	if a.has("pt"):
		# pt=x,y,z@r,g,b@energy@range|...   extra omni lights (the molten break lighting the King from below)
		for e in String(a["pt"]).split("|"):
			var f := e.split("@")
			var l := OmniLight3D.new()
			world.add_child(l)
			l.position = _vec(f[0])
			var c := String(f[1]).split_floats(",")
			l.light_color = Color(c[0], c[1], c[2])
			l.light_energy = float(f[2])
			l.omni_range = float(f[3]) if f.size() > 3 else 3.0
			if f.size() > 4:
				l.omni_attenuation = float(f[4])
	if a.has("frag"):
		# frag=x,y,z@rx,ry,rz@scale|...  a flying broken link piece (an open arc)
		for e in String(a["frag"]).split("|"):
			var f := e.split("@")
			var sc := float(f[2]) if f.size() > 2 else 1.0
			var arc := MeshInstance3D.new()
			arc.mesh = _arc_mesh(0.095 * sc, 0.035 * sc, deg_to_rad(float(a.get("fragarc", "150"))))
			arc.material_override = _chain_mat()
			world.add_child(arc)
			arc.position = _vec(f[0])
			var r := _vec(f[1])
			arc.rotation = Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z))
			arc.scale = Vector3(1.0, 1.0, 1.5)
			_chain_nodes.append(arc)
			arc.set_meta("id", "frag")
			_frag_nodes.append(arc)
	await process_frame
	for hn in ["handslot.l", "handslot.r", "hand.l", "hand.r", "head", "chest"]:
		var bi := skel.find_bone(hn)
		if bi >= 0:
			var wp := sk.global_transform * skel.get_bone_global_pose(bi).origin
			var sp := cam.unproject_position(wp) / 1024.0
			print("POS ", hn, " world=", wp, " screen=", sp)
	for fn in _frag_nodes:
		print("FRAG screen=", cam.unproject_position(fn.global_position) / 1024.0)
	for tp in _torn_pts:
		print("TORN screen=", cam.unproject_position(tp) / 1024.0)
	var only: String = a.get("only", "")
	if only == "ids":
		_ids(world)
		only = ""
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
	link.rotate_object_local(Vector3.FORWARD, PI * 0.5 * (i % 2) + PI * 0.25)
	link.scale = Vector3(1.0, 1.0, 1.5)
	_chain_nodes.append(link)


func _torus(sc: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.06 * sc
	mesh.outer_radius = 0.13 * sc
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
	var torn := a.has("torn")
	for i in n:
		var p0 := curve.sample_baked(i * step)
		var p1 := curve.sample_baked((i + 1) * step)
		if torn and i == n - 1:
			_torn_link(world, p0, p1, i, sc, m)
			continue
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
	crown.set_meta("id", "crown")
	att.add_child(crown)
	crown.position = Vector3(0.0, float(a.get("crowny", "0.84")), 0.02)
	crown.rotation = Vector3(deg_to_rad(-6.0), 0.0, deg_to_rad(float(a.get("crownroll", "-9"))))
	crown.scale = Vector3.ONE * float(a.get("crowns", "0.82"))
	var gold := U.mat(Color(1.0, 0.76, 0.24), 0.28, 0.18)
	gold.metallic = 0.45
	var dark_gold := U.mat(Color(0.75, 0.45, 0.1), 0.4, 0.05)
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
	copy.set_meta("id", "head")
	var mouth := U.sphere(att, 0.2, U.mat(Color(0.06, 0.02, 0.08), 1.0), to_bone * Vector3(0.0, 1.42, 0.12))
	mouth.scale = Vector3(1.3, 0.7, 0.9)
	mouth.set_meta("id", "mouth")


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
		b.set_meta("id", "head")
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


## An open torus arc (ring in the XZ plane, gap centred on -Z), like a link torn open.
func _arc_mesh(R: float, r: float, gap: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 28
	var nv := 10
	var a0 := -PI * 0.5 + gap * 0.5
	var a1 := -PI * 0.5 + TAU - gap * 0.5
	var pts := []
	for i in nu + 1:
		var u := lerpf(a0, a1, i / float(nu))
		var row := []
		var cdir := Vector3(cos(u), 0, sin(u))
		for j in nv + 1:
			var v := TAU * j / nv
			var nrm := cdir * cos(v) + Vector3.UP * sin(v)
			row.append([cdir * R + nrm * r, nrm])
		pts.append(row)
	for i in nu:
		for j in nv:
			var q := [pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_normal(q[k][1])
				st.add_vertex(q[k][0])
	# round caps on the torn ends
	for u in [a0, a1]:
		var cdir := Vector3(cos(u), 0, sin(u))
		var sm := SphereMesh.new()
		sm.radius = r * 0.98
		sm.height = r * 1.96
		var arr := sm.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ids: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for id in ids:
			st.set_normal(ns[id])
			st.add_vertex(vs[id] + cdir * R)
	return st.commit()


func _torn_link(world: Node3D, from: Vector3, to: Vector3, i: int, sc: float, m: Material) -> void:
	var link := MeshInstance3D.new()
	var R := 0.095 * sc
	var r := 0.035 * sc
	link.mesh = _arc_mesh(R, r, deg_to_rad(float(a.get("torngap", "80"))))
	link.material_override = m
	world.add_child(link)
	link.look_at_from_position((from + to) * 0.5, to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT)
	link.rotate_object_local(Vector3.FORWARD, PI * 0.5 * (i % 2) + PI * 0.25)
	link.scale = Vector3(1.0, 1.0, 1.5)
	_chain_nodes.append(link)
	link.set_meta("id", "torn")
	_torn_pts.append(link.global_transform * Vector3(0, 0, -R))


const IDS := {"head": Color(1, 0, 0), "arm": Color(0, 1, 0), "chain": Color(0, 0, 1), "torn": Color(0, 1, 1),
	"frag": Color(1, 0, 1), "crown": Color(1, 1, 0), "eye": Color(1, 1, 1), "mouth": Color(0.5, 0, 0), "body": Color(0.3, 0.3, 0.3)}


## Flat id colours for every part (one render gives the compositor all its masks).
func _ids(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var id := "body"
		if mi in _eye_nodes:
			id = "eye"
		elif mi in _chain_nodes:
			id = "chain"
		var p: Node = mi
		while p:
			if p.has_meta("id"):
				id = String(p.get_meta("id"))
				break
			p = p.get_parent()
		if id == "body":
			if mi.name.contains("Arm"):
				id = "arm"
			elif mi.name.contains("Head") or mi.name.contains("Jaw"):
				id = "head"
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = IDS[id]
		mi.material_override = m
		for i in mi.get_surface_override_material_count():
			mi.set_surface_override_material(i, null)
	for c in n.get_children():
		_ids(c)
