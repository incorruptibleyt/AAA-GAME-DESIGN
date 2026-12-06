class_name RunClip
extends Control
## Version 691 (12-critic review of 686, fix 1: "every look gets a clip of it in a run"): a
## Legend Vault look in a real run, in a small framed window on its Vault page. Three seconds
## of the robot playing a floor with the look worn (a dash, a kill, and what the look does
## then), filmed in the engine (Movie Maker), cut square on the hero and looped, with
## IN A RUN on a gold tab under it. The films are art/clips/<look id>.ogv.

const DIR := "res://art/clips/"
const SIDE := 136.0

var _player: VideoStreamPlayer
var _tab: PanelContainer
var _id := ""


static func has(id: String) -> bool:
	return id != "" and ResourceLoader.exists(DIR + id + ".ogv")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(SIDE, SIDE + 16.0)
	size = custom_minimum_size
	visible = false
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.03, 0.05, 0.96)
	sb.border_color = Hud.GOLD
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 8
	frame.add_theme_stylebox_override("panel", sb)
	frame.size = Vector2(SIDE, SIDE)
	add_child(frame)
	_player = VideoStreamPlayer.new()
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.expand = true
	_player.position = Vector2(5, 5)
	_player.size = Vector2(SIDE - 10.0, SIDE - 10.0)
	# (a loop: the film starts again when it ends, while the page is up)
	_player.finished.connect(func() -> void:
		if is_visible_in_tree() and _player.stream != null:
			_player.play())
	add_child(_player)
	_tab = PanelContainer.new()
	_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tb := StyleBoxFlat.new()
	tb.bg_color = Hud.GOLD
	tb.set_corner_radius_all(8)
	tb.content_margin_left = 10
	tb.content_margin_right = 10
	tb.content_margin_top = 1
	tb.content_margin_bottom = 1
	_tab.add_theme_stylebox_override("panel", tb)
	var word := Hud.label("IN A RUN", 16, Hud.INK)
	word.autowrap_mode = TextServer.AUTOWRAP_OFF
	word.label_settings.outline_size = 0
	_tab.add_child(word)
	add_child(_tab)
	_tab.resized.connect(_place_tab)


func _place_tab() -> void:
	_tab.position = Vector2((SIDE - _tab.size.x) * 0.5, SIDE - _tab.size.y * 0.5)


## Shows the film of Vault look `id` (hidden when there is none, or for "").
func show_look(id: String) -> void:
	if not has(id):
		_id = ""
		visible = false
		_player.stop()
		_player.stream = null
		return
	visible = true
	if id == _id:
		return
	_id = id
	_player.stop()
	_player.stream = load(DIR + id + ".ogv") as VideoStream
	_place_tab()


func _process(_delta: float) -> void:
	# (the film runs only while it is on the screen)
	if _player.stream == null:
		return
	var want := is_visible_in_tree()
	if want and not _player.is_playing():
		_player.play()
	elif not want and _player.is_playing():
		_player.stop()
