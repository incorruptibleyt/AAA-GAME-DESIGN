class_name CloudSave
extends Node
## Cloud save (fix 2 of the Dec 16 list): the save file is kept as the player's saved game in
## Google Play Games (Saved Games), so a new phone or a reinstall gets coins, heroes, Hero
## Mastery, looks and records back. Only a Crypt Pass came back before (Google Play knows it).
##
## - Up: once Play Games has signed the player in, the save goes up a minute after it last
##   changed (at most every two minutes), and at once when the game goes to the background.
## - Down: once a launch, after sign-in. When Google's copy has more play time on it than this
##   phone's, the title asks whether to load it; loading puts it in place (keeping this
##   phone's own settings: graphics, warm-up, report install number) and starts the game again.
##   A phone that keeps its own progress sends it up, and that becomes the saved one.
## Nothing happens off Android, without Play Games, or before Saved Games is switched on in
## Play Console (Google answers with an error, which is only printed).

const PLUGIN := "PlayGames"
const SECTION := "cloud"
## Seconds after the last change before the save goes up, and the least time between two.
const QUIET := 60.0
const GAP := 120.0
## Google's copy must have this many more seconds of play than this phone's to be offered.
const MORE_PLAY := 120.0
## Sections and keys that belong to this phone, not the player: kept when a save comes down.
const PHONE_SECTIONS := ["telemetry"]
const PHONE_KEYS := [["settings", "graphics"], ["settings", "graphics_auto"], ["settings", "high_graphics"],
	["stats", "warmed_build"], ["stats", "warm_step"], ["stats", "launches"],
	["clock", "offset"]]   # (how far THIS phone's clock is off)

static var instance: CloudSave
static var _dirty := false

var _pg: Object
var _pulled := false
var _pulling := false
var _since_change := 0.0
var _since_push := 999.0
var _pushing := false
var _offer: ConfigFile   # Google's copy, waiting for the title to ask
var _box: Control


func _ready() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_name() != "Android" or not Engine.has_singleton(PLUGIN):
		return
	_pg = Engine.get_singleton(PLUGIN)
	if not _pg.has_signal("cloud_loaded"):
		_pg = null   # (an older plugin without Saved Games)
		return
	_pg.connect("cloud_loaded", _on_loaded)
	_pg.connect("cloud_saved", _on_saved)
	if Leaders.instance:
		Leaders.instance.changed.connect(_on_sign_in_changed)


## Game.write_save calls this: the save changed and should go up.
static func note_changed() -> void:
	_dirty = true
	if instance:
		instance._since_change = 0.0


static func _signed_in() -> bool:
	return Leaders.instance != null and Leaders.instance.signed_in


func _on_sign_in_changed() -> void:
	if _pg and _signed_in() and not _pulled and not _pulling:
		_pulling = true
		print("[cloud] signed in: reading the saved game")
		_pg.cloud_load()


func _process(delta: float) -> void:
	if _offer != null and _box == null and Game.state == Game.State.TITLE and Game.hud \
			and Game.hud._title_box.visible and not Game.hud.reports_ask_visible():
		_ask()
	if _pg == null:
		return
	_since_change += delta
	_since_push += delta
	# (Dec 19 2026, 80-critic review bug 3: never while Google's bigger copy waits for the
	# player's answer, or a new phone's small save would be sent over it first)
	if _dirty and _pulled and _offer == null and not _pushing and _since_change >= QUIET and _since_push >= GAP and _signed_in():
		push()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _pg and _dirty and _pulled and _offer == null and _signed_in():
			push()


## Sends this phone's save up now.
func push() -> void:
	if _pg == null or _offer != null or not FileAccess.file_exists(Game.SAVE_PATH):
		return
	var text := FileAccess.get_file_as_string(Game.SAVE_PATH)
	if text == "":
		return
	var cfg := ConfigFile.new()
	if cfg.parse(text) != OK:
		return
	_pushing = true
	_dirty = false
	_since_push = 0.0
	_pg.cloud_save(text, _describe(cfg), int(Game.record(cfg, "time")))


func _on_saved(ok: int, detail: String) -> void:
	_pushing = false
	if ok != 1:
		_dirty = true   # (tried again in a while)
	print("[cloud] saved: %d (%s)" % [ok, detail])


func _on_loaded(ok: int, data: String, detail: String) -> void:
	_pulling = false
	print("[cloud] loaded: %d, %d bytes (%s)" % [ok, data.length(), detail])
	if ok != 1:
		return   # (not switched on in Play Console, offline...: tried again next launch)
	_pulled = true
	if data == "":
		note_changed()   # nothing kept yet: this phone's goes up
		return
	var remote := ConfigFile.new()
	if remote.parse(data) != OK or not remote.has_section_key("saved", "complete"):
		note_changed()
		return
	var local := Game._load_save()
	var theirs := float(remote.get_value(Game.RECORDS, "time", 0.0))
	var mine := Game.record(local, "time")
	print("[cloud] play time: Google's copy %d s, this phone %d s" % [theirs, mine])
	if theirs > mine + MORE_PLAY:
		_offer = remote
	else:
		note_changed()


## "3,450 coins · best floor 7 · 5 h played"
static func _describe(cfg: ConfigFile) -> String:
	var parts := ["%s coins" % Hud.thousands(int(cfg.get_value("stats", "coins", 0)))]
	var f := int(cfg.get_value("stats", "best_floor", 0))
	if f > 0:
		parts.append("best floor %d" % f)
	var secs := float(cfg.get_value(Game.RECORDS, "time", 0.0))
	if secs >= 3600.0:
		parts.append("%d h played" % int(secs / 3600.0))
	elif secs >= 60.0:
		parts.append("%d min played" % int(secs / 60.0))
	else:
		parts.append("just started")
	return " · ".join(parts)


func _ask() -> void:
	var hud: Hud = Game.hud
	_box = hud.overlay(Color(0.02, 0.01, 0.03, 0.96))
	hud.add_child(_box)
	_box.visible = true
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 30
	col.offset_right = -30
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	_box.add_child(col)
	col.add_child(hud.label("SAVED PROGRESS FOUND", 36, Hud.GOLD))
	var text := hud.label("Your Google Play account has a saved game with more play on it than this phone:", 21, Color(0.9, 0.88, 0.84))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(text)
	for row: Array in [["ON GOOGLE PLAY", _describe(_offer), Color(0.6, 0.95, 0.55)], ["ON THIS PHONE", _describe(Game._load_save()), Color(0.8, 0.78, 0.9)]]:
		var pair := VBoxContainer.new()
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_theme_constant_override("separation", 2)
		pair.add_child(hud.label(row[0], 17, Color(row[2], 0.75)))
		var line := hud.label(row[1], 23, row[2])
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pair.add_child(line)
		col.add_child(pair)
	var yes := hud.button("LOAD MY PROGRESS", 26, Color(0.2, 0.32, 0.18, 0.97), Color(0.6, 0.95, 0.55))
	yes.custom_minimum_size = Vector2(380, 80)
	yes.pressed.connect(_load_offer)
	col.add_child(hud._centered(yes))
	var no := hud.button("KEEP THIS PHONE'S", 22)
	no.custom_minimum_size = Vector2(380, 70)
	no.pressed.connect(func():
		Sfx.play("click")
		print("[cloud] kept this phone's progress")
		_offer = null
		_box.queue_free()
		note_changed()
		push())
	col.add_child(hud._centered(no))
	var small := hud.label("Keeping this phone's replaces the saved one.", 16, Color(0.7, 0.68, 0.66))
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(small)


## Puts Google's copy in place (this phone's own settings kept) and starts the game again.
func _load_offer() -> void:
	Sfx.play("click")
	var local := Game._load_save()
	var cfg := _offer
	_offer = null
	for sec: String in PHONE_SECTIONS:
		if cfg.has_section(sec):
			cfg.erase_section(sec)
		if local.has_section(sec):
			for k: String in local.get_section_keys(sec):
				cfg.set_value(sec, k, local.get_value(sec, k))
	for pk: Array in PHONE_KEYS:
		if local.has_section_key(pk[0], pk[1]):
			cfg.set_value(pk[0], pk[1], local.get_value(pk[0], pk[1]))
		elif cfg.has_section_key(pk[0], pk[1]):
			cfg.erase_section_key(pk[0], pk[1])
	RunSave.clear()   # (a run left on this phone belongs to the progress being replaced)
	RunSave.clear(RunSave.RUSH_PATH)
	Game.write_save(cfg)
	# (build 966: a payout in the second before the restart saved this phone's old coins over them)
	Game.coins = int(cfg.get_value("stats", "coins", 0))
	_dirty = false
	print("[cloud] loaded Google's copy: starting again")
	for c in _box.get_children():
		c.queue_free()
	var msg := Game.hud.label("PROGRESS LOADED\nStarting again...", 32, Hud.GOLD)
	msg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_box.add_child(msg)
	await get_tree().create_timer(1.2).timeout
	# Closed on purpose, not a crash. The copy just loaded can say "open" too: Google's copy is
	# often written while its phone is still playing.
	if Telemetry.instance:
		Telemetry.instance.session_open(false)
	if _pg and _pg.has_method("restart_app"):
		_pg.restart_app()
	else:
		get_tree().quit()


## Robot check (`cloudtest`): the offer screen and the load path, with a made-up copy of this
## save that has more play time.
func robot_offer() -> void:
	var cfg := Game._load_save()
	cfg.set_value(Game.RECORDS, "time", Game.record(cfg, "time") + 7200.0)
	cfg.set_value("stats", "coins", int(cfg.get_value("stats", "coins", 0)) + 5000)
	cfg.set_value("stats", "best_floor", 7)
	_offer = cfg
