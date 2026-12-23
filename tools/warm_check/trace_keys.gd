extends RefCounted
static var seen := {}
static var mk := {}
static var dup := {}
static func keys_of(root: Node, only_new := true) -> Array:
	var out: Array = []
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var ms: Array = [g.material_override, g.material_overlay]
		if g is MeshInstance3D and g.mesh:
			for i in g.mesh.get_surface_count():
				ms.append(g.get_active_material(i))
		elif g is MultiMeshInstance3D and g.multimesh and g.multimesh.mesh:
			for i in g.multimesh.mesh.get_surface_count():
				ms.append(g.multimesh.mesh.surface_get_material(i))
		elif g is CPUParticles3D and g.mesh:
			for i in g.mesh.get_surface_count():
				ms.append(g.mesh.surface_get_material(i))
		var more: Array = []
		for m in ms:
			if m is Material and m.next_pass != null:
				more.append(m.next_pass)
		for m in ms + more:
			if m == null:
				continue
			var k: String = mk.get(m.get_instance_id(), "")
			if k != "":
				pass
			elif m is ShaderMaterial and m.shader:
				k = "sh%d" % m.shader.code.hash()
				if not dup.has(k): dup[k] = {}
				if not dup[k].has(m.shader.get_instance_id()):
					dup[k][m.shader.get_instance_id()] = true
					if dup[k].size() in [2, 4, 8, 16, 32, 64]:
						print("[dup] %s made %d times: %s < %s" % [k, dup[k].size(), g.name, g.get_parent().get_script().resource_path if g.get_parent() and g.get_parent().get_script() else ""])
				if not FileAccess.file_exists("/tmp/wx/codes/%s.txt" % k):
					var f := FileAccess.open("/tmp/wx/codes/%s.txt" % k, FileAccess.WRITE)
					if f: f.store_string(m.shader.code)
			elif m is BaseMaterial3D:
				k = "bm"
				for p in m.get_property_list():
					if p.usage & PROPERTY_USAGE_EDITOR and p.type in [TYPE_BOOL, TYPE_INT] and p.name != "render_priority":
						var v = m.get(p.name)
						if (v is bool and v) or (v is int and v != 0):
							k += ",%s%s" % [p.name, "" if v is bool else "=%d" % v]
					elif p.type == TYPE_OBJECT and p.name.ends_with("_texture") and m.get(p.name) != null:
						k += "," + p.name
			mk[m.get_instance_id()] = k
			k += "|" + ("MM" if g is MultiMeshInstance3D else ("P" if g is CPUParticles3D or g is GPUParticles3D else ""))
			if only_new and seen.has(k):
				continue
			seen[k] = true
			var s: Script = g.get_script()
			var pp := g.get_parent()
			while pp and pp.get_script() == null: pp = pp.get_parent()
			out.append("%s < %s: %s" % [g.name, pp.get_script().resource_path.get_file() if pp else "", k])
	return out
