class_name EndPrizes
extends VBoxContainer
## Build 981 (thirty new players on build 978, fix 2: "nine taps and a minute between the floor
## 2 boss and playing again"; 13 of the 16 who stopped on the first day stopped right there).
## Everything a run won stands on its end screen as a row of cards: the relic, the looks of its
## Feats, a new switch or mode, waiting Bone Drops. All of it is already the player's, so the
## screen's one big button goes straight on. A tap on a look puts it on (the hero on the same
## screen wears it at once); on anything else it says what it is.
## It took the place of a full screen for each Feat, one for the relic, and three buttons.

signal worn(item: Dictionary, on: bool)
signal opened(item: Dictionary)      # the waiting Bone Drops, a relic, the rest of a long list

const CARD := Vector2(112, 136)
const WIDE := Vector2(232, 136)      # the relic's: its picture, and what it does in a fight
const GAP := 8
const PIC := 80.0
const ROW := 4                       # cards side by side (the relic's counts for two)
const ROW_WIDE := 6                  # on a tablet or an open Fold
const ROWS := 2
const FIRST := 0.45                  # seconds until the first card, then one every STEP
const STEP := 0.17
const TINT := {"relic": Color(1.0, 0.62, 0.22), "look": Color(0.5, 0.95, 1.0), "drops": Color(1.0, 0.82, 0.35),
	"mastery": Color(0.55, 0.75, 1.0), "road": Color(0.96, 0.9, 0.72), "news": Color(1.0, 0.5, 0.3), "coins": Color(1.0, 0.82, 0.35), "more": Color(0.75, 0.72, 0.85)}

var items: Array = []
var row := ROW
var _all: Array = []
var _title: Label
var _words: Label
var _flow: HFlowContainer
var _cards: Array = []               # [item, outer Control, inner Button, its WEARING plate or null, its name]
var _hint := ""
var _tw: Tween


func _init() -> void:
	name = "EndPrizes"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override("separation", 6)
	custom_minimum_size.x = CARD.x * ROW + GAP * (ROW - 1)
	_title = Hud.label("", 26, Hud.GOLD)
	Hud.chunky(_title.label_settings)
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_title)
	_flow = HFlowContainer.new()
	_flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	_flow.add_theme_constant_override("h_separation", GAP)
	_flow.add_theme_constant_override("v_separation", GAP)
	add_child(_flow)
	_words = Hud.label("", 18, Color(0.93, 0.9, 0.82))
	_words.custom_minimum_size.x = custom_minimum_size.x
	add_child(_words)


## `list`: dictionaries with "kind" (TINT's names), "name" (the card's words), "words" (what a tap
## says), and for the picture "relic" (Relics.LIST), "look" [slot, key] with "hero" and "preview",
## "prize" (art/ui/prizes) or "flame". `try_on`: a hero stands on this screen to dress.
func show_list(list: Array, heading: String, try_on: bool, wide := false) -> void:
	clear()
	if list.is_empty():
		return
	_all = list
	row = ROW_WIDE if wide else ROW
	custom_minimum_size.x = CARD.x * row + GAP * (row - 1)
	items = _fitted(list)
	_title.text = heading
	var looks := items.any(func(it): return it.kind == "look")
	_hint = ("Tap a look to put it on" if try_on else "Tap a look to see it") if looks else "All yours already"
	_words.text = _hint
	for it: Dictionary in items:
		_add(it)
	visible = true
	_play()


func clear() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	visible = false
	items = []
	_all = []
	_cards = []
	for c in _flow.get_children():
		_flow.remove_child(c)
		c.queue_free()


## Two rows at most: past that the last card holds the rest.
func _fitted(list: Array) -> Array:
	var room := row * ROWS
	var used := 0
	for it: Dictionary in list:
		used += _span(it)
	if used <= room:
		return list.duplicate()
	var out := []
	var rest := []
	var n := 0
	for it: Dictionary in list:
		if rest.is_empty() and n + _span(it) <= room - 1:
			out.append(it)
			n += _span(it)
		else:
			rest.append(it)
	out.append({"kind": "more", "name": "and %d more" % rest.size(), "words": "", "rest": rest, "prize": "feats"})
	return out


static func _span(it: Dictionary) -> int:
	return 2 if it.kind == "relic" else 1


static func _style(col: Color, down := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.06, 0.13, 0.94).lerp(col, 0.16 if down else 0.07)
	sb.border_color = Color(col, 0.95)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 5
	sb.set_corner_radius_all(14)
	return sb


func _add(it: Dictionary) -> void:
	var wide := _span(it) == 2
	var full := WIDE if wide else CARD
	var outer := Control.new()
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.custom_minimum_size = full
	_flow.add_child(outer)
	var b := Button.new()   # (inside a plain Control: a container puts its children's scale back)
	b.focus_mode = Control.FOCUS_NONE
	b.size = full
	b.pivot_offset = full * 0.5
	var col: Color = it.get("col", TINT.get(it.kind, Hud.GOLD))
	for s in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(s, _style(col))
	b.add_theme_stylebox_override("pressed", _style(col, true))
	outer.add_child(b)
	var pic := _picture(it)
	b.add_child(pic)
	pic.size = Vector2(PIC, PIC) if not wide else Vector2(90, 90)
	pic.position = Vector2((CARD.x - PIC) * 0.5, 5) if not wide else Vector2(5, 20)
	var nm := Hud.label(str(it.name), 16, Color(1.0, 0.95, 0.85))
	nm.label_settings.line_spacing = -3
	var said := VBoxContainer.new()   # (a container gives wrapped words their true height)
	said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	said.alignment = BoxContainer.ALIGNMENT_CENTER
	said.add_theme_constant_override("separation", 3)
	said.add_child(nm)
	b.add_child(said)
	if wide:
		nm.label_settings.font_size = 18
		nm.label_settings.font_color = Hud.GOLD
		var what := Hud.label(str(it.words), 15, Color(0.95, 0.93, 1.0))
		what.label_settings.line_spacing = -2
		said.add_child(what)
		said.position = Vector2(96, 6)
	else:
		said.position = Vector2(4, PIC + 6)
	# (wrapped words ask for a tall box until they know their width: the box is set once they do)
	var words := Vector2(WIDE.x - 100, WIDE.y - 16) if wide else Vector2(CARD.x - 8, CARD.y - PIC - 13)
	said.size = words
	said.minimum_size_changed.connect(func(): said.set_deferred("size", words))
	var plate: Label = null
	if it.kind == "look":
		plate = Hud.label("WEARING", 15, Color(0.05, 0.12, 0.04))
		plate.label_settings.outline_size = 0
		plate.autowrap_mode = TextServer.AUTOWRAP_OFF
		var pill := StyleBoxFlat.new()
		pill.bg_color = Color(0.55, 0.95, 0.45)
		pill.set_corner_radius_all(9)
		plate.add_theme_stylebox_override("normal", pill)
		plate.size = Vector2(CARD.x - 16, 22)
		plate.position = Vector2(8, -9)
		plate.visible = bool(it.get("worn", false))
		b.add_child(plate)
	b.pressed.connect(_tapped.bind(it))
	b.modulate.a = 0.0
	_cards.append([it, outer, b, plate, nm])


func _picture(it: Dictionary) -> Control:
	if it.has("relic"):
		var p := TextureRect.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		p.texture = Relics.picture(str(it.relic.id))
		return p
	if it.has("look"):
		var sw := StyleScreen.Swatch.new()
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.fill = true
		sw.pic_grow = Vector2(6, 2)
		sw.setup(str(it.hero), str(it.look[0]), str(it.look[1]), Heroes.get_hero(str(it.hero)))
		return sw
	if it.has("flame"):
		return Flame.new()
	return LookShots.prize_rect(str(it.get("prize", "lucky")), PIC)


## The Hard Mode card's picture: the flame that shows a crypt awake.
class Flame extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Game.Wakes.Flames.flame(self, size * Vector2(0.5, 0.52), size.x / 38.0, true, Color(1.0, 0.38, 0.28))


func _play() -> void:
	_tw = create_tween()
	_tw.set_ignore_time_scale(true)
	_tw.set_parallel()
	_title.modulate.a = 0.0
	_words.modulate.a = 0.0
	_tw.tween_property(_title, "modulate:a", 1.0, 0.2).set_delay(FIRST - 0.2)
	for i in _cards.size():
		var b: Button = _cards[i][2]
		var at := FIRST + STEP * i
		b.scale = Vector2.ONE * 0.3
		_tw.tween_property(b, "modulate:a", 1.0, 0.08).set_delay(at)
		_tw.tween_property(b, "scale", Vector2.ONE, 0.32).set_delay(at).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tw.tween_callback(Sfx.play.bind("pickup", 0.6, 0.8 + 0.07 * i)).set_delay(at)
	var last := FIRST + STEP * _cards.size()
	_tw.tween_property(_words, "modulate:a", 1.0, 0.2).set_delay(last)
	if _cards.any(func(c): return c[0].kind == "relic"):
		_tw.tween_callback(Sfx.play.bind("shimmer", 0.9, 0.9)).set_delay(FIRST + 0.1)


## All of it stands there at once (the player tapped before the last card was in).
func _hurry() -> void:
	if _tw != null and _tw.is_valid() and _tw.is_running():
		_tw.kill()
		for c: Array in _cards:
			(c[2] as Button).modulate.a = 1.0
			(c[2] as Button).scale = Vector2.ONE
		_title.modulate.a = 1.0
		_words.modulate.a = 1.0


func _tapped(it: Dictionary) -> void:
	_hurry()
	match it.kind:
		"look":
			worn.emit(it, not bool(it.get("worn", false)))
		"relic", "drops", "more", "mastery":
			Sfx.play("click")
			opened.emit(it)
		_:
			Sfx.play("click")
			_words.text = str(it.get("words", it.name))


## What the hero wears now, look by look (`is_on` says it of a card's look).
func refresh(is_on: Callable, said := "") -> void:
	for c: Array in _cards:
		var it: Dictionary = c[0]
		if it.kind != "look":
			continue
		it.worn = is_on.call(it)
		(c[3] as Label).visible = it.worn
	_words.text = said if said != "" else _hint


## The Bone Drops still waiting (0: the card goes).
func set_drops(n: int) -> void:
	for c: Array in _cards:
		if c[0].kind == "drops":
			c[0].n = n
			(c[1] as Control).visible = n > 0
			(c[4] as Label).text = drops_name(n)


static func drops_name(n: int) -> String:
	return "Bone Drop: open it" if n == 1 else "%d Bone Drops: open" % n


func has_kind(k: String) -> bool:
	return visible and _all.any(func(it): return it.kind == k)
