extends SceneTree
func _initialize() -> void:
	var sc := Art.get_model("Skeleton_Warrior")
	var n := sc.instantiate()
	root.add_child(n)
	var ap := _f(n)
	print("ANIMS ", ap.get_animation_list() if ap else "none")
	quit()
func _f(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer: return n
	for c in n.get_children():
		var r := _f(c)
		if r: return r
	return null
