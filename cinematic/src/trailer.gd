extends Node
## Scratch-only trailer camera (not part of the game): closer, lower camera, no HUD.
var on := false
var k := 0.62
var pitch := 50.0
var nohud := true
var _f := Vector3.ZERO
var _init := false
var bossmode := false
var _k := 0.62

func _ready() -> void:
	process_priority = 1000
	var args := OS.get_cmdline_user_args()
	on = "trailer" in args
	for a in args:
		if a.begins_with("cam="): k = float(a.substr(4))
		elif a.begins_with("pitch="): pitch = float(a.substr(6))
		elif a == "hud": nohud = false
		elif a == "boss": bossmode = true

func _process(delta: float) -> void:
	if not on or Game == null or Game._camera == null or Game.hero == null:
		return
	if nohud and Game.hud:
		Game.hud.visible = Game.state == Game.State.TITLE or Game.state == Game.State.UPGRADE
		if Game.hud.tip_busy():
			Game.hud.tip("", 0.0)
	if Game._lobby > 0.01:
		_init = false
		return
	var rd := delta / maxf(Engine.time_scale, 0.01)
	var gp := deg_to_rad(Game.CAMERA_PITCH)
	var gd := Game._cam_distance() * (1.0 - 0.32 * Game._zoom)
	var shake := Game._camera.global_position - (Game._cam_focus + Vector3(0, sin(gp), cos(gp)) * gd)
	var goal: Vector3 = Game._cam_focus
	var kk := k
	if bossmode and is_instance_valid(Game.boss):
		var b: Vector3 = Game.boss.global_position
		if Game._intro_focus:
			goal = Vector3(b.x * 0.8, 0, b.z - 1.2)
		else:
			var h2: Vector3 = Game.hero.global_position
			goal = Vector3(lerpf(h2.x, b.x, 0.45), 0, lerpf(h2.z, b.z, 0.5) - 0.6)
			kk = clampf(0.55 + h2.distance_to(b) * 0.045, 0.62, 0.95)
	elif not Game._intro_focus:
		var h: Vector3 = Game.hero.global_position
		goal = goal.lerp(Vector3(h.x, 0, h.z - 0.4), 0.6)
	if not _init:
		_f = goal; _init = true
	_f = _f.lerp(goal, 1.0 - exp(-6.0 * rd))
	var p := deg_to_rad(pitch)
	Game._camera.rotation = Vector3(-p, 0, 0)
	_k = lerpf(_k, kk, 1.0 - exp(-3.0 * rd))
	Game._camera.global_position = _f + Vector3(0, sin(p), cos(p)) * gd * _k + shake
