class_name EventScreen
extends ColorRect
## The event screen (events.gd, version 134): the Blood Moon's own lobby. Its second page is
## the event road, every step with its prize and a CLAIM button.
## Version 222 (design critique of the live screen): the top is the event's picture, your
## hero in the whole Blood Moon set in front of the moon with the four pieces around them,
## the chapter and the time left, and one gold PLAY. Under it the road bar, the Moon Caskets,
## the Queen Hunt and the chapters, on near-black cards: red is kept for the moon and the
## shards (red cards on the red wall read as one smear). The story is the splash's; the
## how-to paragraphs are gone. The road page is a track (see EventArt.RoadTrack).

signal run_pressed
signal hunt_pressed(tier: int)
signal claim(index: int)
signal caskets_pressed
signal pass_pressed   # v219: the Crypt Pass card, from the run card or the road's Pass row
signal closed

const GOLD := Color(1.0, 0.8, 0.42)
const DONE := Color(0.45, 0.85, 0.5)
## (version 213, hardest review fix 3) a full event run (3 floors) earns about this many
## snowflakes, measured; round-4 fix 2 turns the next look's distance into runs with it.
const RUN_SHARDS := 200
## Version 222: the cards' near-black, their edge, and the warm white of their headings.
## Version 243: each event's own (Frostfall's are night blue and ice), set in _init.
var CRIMSON := Color(1.0, 0.3, 0.26)
var TEXT := Color(0.92, 0.86, 0.88)
var DIM := Color(0.62, 0.55, 0.6)
var CARD := Color(0.075, 0.05, 0.065, 0.95)
var EDGE := Color(0.3, 0.19, 0.21)
var HEAD := Color(1.0, 0.87, 0.78)
var _hunt_head: Label
var _hunt_word := "QUEEN HUNT"   # (v626: the Hunt's own name on the fold button: KRAMPUS HUNT in Frostfall)
var _hunt_text: Label
var _hunt_queen: Control
var _hunt_stage: HuntStage   # (v626: the Hunt's foe whole, on a stage of their own)
var _hunt_event := ""   # (the event the stage below was built for)
## Version 626: the foe's stage on the Hunt card (as tall as the ladder of crowns beside it
## leaves room for on a 540-wide screen).
const HUNT_STAGE := Vector2(168, 236)
var _crown_lit: Array = []

var _main: Control
var _road_page: Control
var _moon: EventArt.Moon
var _title: Label
var _chapter: Label
var _clock: Label
var _double: Label
var _road_bar: EventArt.RoadBar
var _road_sub: Label
var _run_btn: Button
var _run_sub: Label
var _pass_btn: Button
var _tiers: VBoxContainer
var _ladder: HBoxContainer
var _locked: Label
var _caskets: Button
var _casket_note: Label
var _chapters: BoxContainer   # (v721: a BoxContainer, one a row on the wide panel)
var _chapter_note: Label
var _scroll: ScrollContainer
var _road_count: Label
var _road_note: Label
var _road_scroll: ScrollContainer
var _track: EventArt.RoadTrack
var _road_list: VBoxContainer
var _t := 0.0
## Version 143: the Blood Moon set, worn by your hero, at the top of the event screen
## (version 222: in front of the moon, its four pieces around them).
var _set_stage: HeroStage
var _set_title: Label
var _badges: Array[VBoxContainer] = []


var _more_btn: Button
## Version 721 (12-critic review of 708, fix 3c: "the wide event page is one stretched column
## with an empty panel; compose each wide screen as a stage plus a panel"): on a wide phone the
## event's picture (its name, the hall or the moon, your hero in the set) is a stage on the
## left, and the page (the set's pieces, PLAY, the road, the fold) a panel on the right.
const WIDE_SPLIT := 0.45
var _wide := false
var _outer: VBoxContainer
var _plate: Panel
var _foot: TextureRect
var _pieces: GridContainer
var _last_cfg: ConfigFile   # (v721: to fill again when the layout turns wide)
var _tag: Control
var _run_w := 440.0   # (PLAY's width on a phone: wider with the Queen's medal)

func _init() -> void:
	color = Color(0.04, 0.01, 0.02, 0.98)
	if Events.frost():
		color = Color(0.01, 0.02, 0.05, 0.98)
		CRIMSON = Color(0.4, 0.78, 1.0)
		TEXT = Color(0.86, 0.91, 0.97)
		DIM = Color(0.55, 0.62, 0.72)
		CARD = Color(0.04, 0.06, 0.11, 0.95)
		EDGE = Color(0.2, 0.3, 0.45)
		HEAD = Color(0.85, 0.94, 1.0)
	elif Events.lantern():
		color = Color(0.035, 0.012, 0.05, 0.98)
		CRIMSON = Color(1.0, 0.64, 0.24)
		TEXT = Color(0.97, 0.91, 0.85)
		DIM = Color(0.7, 0.6, 0.66)
		CARD = Color(0.09, 0.035, 0.1, 0.95)
		EDGE = Color(0.5, 0.28, 0.2)
		HEAD = Color(1.0, 0.92, 0.72)
	Hud.backdrop(self, str(EventArt.pal().menu))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_main()
	_build_road()
	# (v714: the hall goes with the screen; it renders every frame while it stands)
	visibility_changed.connect(func():
		if not visible and is_instance_valid(_launch3d):
			_launch3d.queue_free()
			_launch3d = null)


func _page(parent: Control) -> VBoxContainer:
	var col := VBoxContainer.new()
	Hud.full(col)
	col.offset_left = 16
	col.offset_right = -16
	col.offset_top = 14
	col.offset_bottom = -112
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 8)
	parent.add_child(col)
	visibility_changed.connect(func(): if visible: Hud.safe_pad(col))
	return col


func _build_main() -> void:
	_main = Control.new()
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Hud.full(_main)
	add_child(_main)
	# The hall's floor runs under the page's buttons right up to the camera, a blurred smear
	# there: it goes down into the dark.
	_foot = TextureRect.new()
	var fg := Gradient.new()
	fg.set_color(0, Color(color, 0.0))
	fg.set_color(1, Color(color, 0.94))
	fg.add_point(0.45, Color(color, 0.8))
	var ft := GradientTexture2D.new()
	ft.gradient = fg
	ft.width = 8
	ft.height = 128
	ft.fill_to = Vector2(0, 1)
	_foot.texture = ft
	_foot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foot.stretch_mode = TextureRect.STRETCH_SCALE
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Hud.full(_foot)
	_foot.anchor_top = 0.5
	_main.add_child(_foot)
	var outer := _page(_main)
	_outer = outer
	# (v721: the wide layout's panel, behind the page column)
	_plate = Panel.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(CARD, 0.86)
	psb.border_color = Color(EDGE, 0.9)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(18)
	psb.shadow_color = Color(0, 0, 0, 0.45)
	psb.shadow_size = 14
	_plate.add_theme_stylebox_override("panel", psb)
	_plate.visible = false
	_main.add_child(_plate)
	_main.move_child(_plate, outer.get_index())
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(_scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# v479 (review of 469, fix 10): on a tall phone the page sits in the middle (a quarter of
	# the screen stood empty above BACK), and a little closer together, so QUEEN HUNT ·
	# CHAPTERS is whole on first view (it was cut in half at the fold).
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	_scroll.add_child(col)
	col.sort_children.connect(func() -> void: _fit_plate.call_deferred())
	_build_head(col)
	# The one big button, gold like every way into a fight on this screen (it was red, the
	# game's danger colour, on red cards).
	var play := _tight(col)
	_double = Hud.label("DOUBLE MOON SHARDS TODAY!", 22, Color(1.0, 0.85, 0.3))
	_double.label_settings.outline_size = 9   # (it lies on the hero's lit ring in the live hall)
	_double.label_settings.outline_color = Color(0.06, 0.02, 0.05)
	play.add_child(_double)
	_run_btn = Hud.button("PLAY THE BLOOD MOON", 28)
	Hud.paint(_run_btn, "gold")
	_run_btn.custom_minimum_size = Vector2(440, 86)
	_run_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_run_btn.pressed.connect(func(): _confirm(_run_btn, run_pressed.emit))
	# (v436: room above and below for the Queen's big medal, which reaches out of the button)
	var room := MarginContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for side in ["top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, Events.pick(24, 0, 0))
	room.add_child(_run_btn)
	play.add_child(room)
	# v427 (re-review of v420, fix 10): the Blood Queen herself on the way in, her face in a
	# crimson medal on the button's end (the event's foe was nowhere on its own screen).
	if str(Events.ev().id) == "blood_moon" and ResourceLoader.exists(QUEEN_PIC):
		var medal := FoeMedal.new(load(QUEEN_PIC), Color(0.9, 0.12, 0.14))
		# (v436, re-review of v428 fix 10: bigger, breaking out of the button, so she reads as
		# the event's foe and not a button icon.)
		medal.position = Vector2(-18, -30)
		medal.size = Vector2(146, 146)
		_run_btn.add_child(medal)
		_run_btn.custom_minimum_size.x = 470
		_run_w = 470.0
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var sb := _run_btn.get_theme_stylebox(st)
			if sb:
				sb = sb.duplicate()
				sb.content_margin_left = 122
				sb.content_margin_right = 14
				_run_btn.add_theme_stylebox_override(st, sb)
	_run_sub = Hud.label("", 16, GOLD)
	play.add_child(_run_sub)
	# The road: the bar (its stars are the set's pieces) and the next prize under it.
	var road := _tight(col)
	_road_bar = EventArt.RoadBar.new()
	_road_bar.custom_minimum_size = Vector2(480, 156)   # (v479: the words on top, a thick track under them; v485: the pieces on posts between)
	_road_bar._text.offset_bottom = -116
	_road_bar._text.offset_top = 6
	_road_bar._text.offset_left = 56
	_road_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_road_bar.pressed.connect(func():
		Sfx.play("click")
		show_road())
	road.add_child(_road_bar)
	_road_sub = Hud.label("", 16, DIM)
	road.add_child(_road_sub)
	# Version 219 (review 4 fix 26): the Pass's event perk, a button that opens the Pass
	# (free players only).
	_pass_btn = Hud.button("CRYPT PASS", 18, Color(0.3, 0.2, 0.06, 0.97), Hud.GOLD)
	_pass_btn.custom_minimum_size = Vector2(320, 56)
	_pass_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pass_btn.pressed.connect(func():
		Sfx.play("click")
		pass_pressed.emit())
	road.add_child(_pass_btn)
	# Moon Caskets: a gold button with some to open, one plain line on the next one without.
	_caskets = Hud.button("MOON CASKETS", 22, Color(0.3, 0.2, 0.06, 0.97), Hud.GOLD)
	_caskets.custom_minimum_size = Vector2(360, 64)
	_caskets.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_caskets.pressed.connect(func(): caskets_pressed.emit())
	col.add_child(_caskets)
	_casket_note = Hud.label("", 16, DIM)
	col.add_child(_casket_note)
	# v469 (review of 456, fix 10, "rules folded away"): the Queen Hunt and the chapters fold
	# under one button, so the screen is the set, PLAY and the road (a wall of 14 lines of
	# tiers and chapters stood under PLAY).
	_more_btn = Hud.button("QUEEN HUNT  ·  CHAPTERS  +", 20, Color(0.16, 0.08, 0.1, 0.97), Color(1.0, 0.82, 0.74))
	_more_btn.custom_minimum_size = Vector2(380, 58)
	_more_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_more_btn)
	# The Queen Hunt: the open tiers, then the locked ones in one line.
	var hunt := _card(col, "QUEEN HUNT", "Straight to the Queen, with blessings to start. Each tier pays in full once a day.")
	_hunt_head = hunt.get_child(0)
	_hunt_text = hunt.get_child(1)
	# Version 608 (review of 598, fix 10: "Queen Hunt is a wall of text, and its five tier
	# icons all use the same Queen portrait"): the Queen herself, big, on the left, and the
	# tiers as a road of her crowns on the right, growing tier by tier to the Eclipse's.
	var stage := BoxContainer.new()   # (v721: turns upright on the wide panel)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_theme_constant_override("separation", 3)
	hunt.add_child(stage)
	_hunt_queen = Control.new()
	_hunt_queen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hunt_queen.custom_minimum_size = Vector2(132, 132)
	_hunt_queen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hunt_queen.size_flags_horizontal = Control.SIZE_SHRINK_CENTER   # (v721: centred when the stage stands upright)
	stage.add_child(_hunt_queen)
	_ladder = HBoxContainer.new()
	_ladder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ladder.alignment = BoxContainer.ALIGNMENT_CENTER
	_ladder.add_theme_constant_override("separation", 0)   # (v689: the words under the crowns keep their own gap; WHITEOUT's row ran off a 1080 screen)
	_ladder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ladder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# (a road between the crowns: gold as far as you have beaten, dark ahead)
	_ladder.draw.connect(_draw_crown_road)
	_ladder.sort_children.connect(_ladder.queue_redraw)
	stage.add_child(_ladder)
	_tiers = VBoxContainer.new()
	_tiers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tiers.add_theme_constant_override("separation", 6)
	hunt.add_child(_tiers)
	_locked = Hud.label("", 16, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	hunt.add_child(_locked)
	# The chapters: three side by side, and what the next one brings.
	var ch := _card(col, "CHAPTERS", "")
	_chapters = BoxContainer.new()
	_chapters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chapters.add_theme_constant_override("separation", 6)
	ch.add_child(_chapters)
	_chapter_note = Hud.label("", 16, TEXT)
	ch.add_child(_chapter_note)
	var folded: Array[Control] = [hunt.get_parent(), ch.get_parent()]
	for f in folded:
		f.visible = false
		f.set_meta("fold", true)
	_more_btn.pressed.connect(func():
		Sfx.play("click")
		var open := not folded[0].visible
		for f in folded:
			f.visible = open
		_more_btn.text = _hunt_word + "  ·  CHAPTERS  " + ("-" if open else "+")
		if open:
			_show_folded(folded[0]))
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 8)
	col.add_child(pad)
	var back := Hud.button("BACK", 26)
	back.pressed.connect(func():
		visible = false
		_set_stage.set_active(false)
		closed.emit())
	_main.add_child(Hud.back_corner(back))


## A column with its parts close together (a button and the line under it).
func _tight(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	parent.add_child(v)
	return v


## Version 222 (design critique fix 1): the top of the screen is the event's picture: its
## name, the chapter and the time left, then your hero in the whole Blood Moon set in front
## of the moon (the whole moon: it was cut off at the top), with the set's four pieces
## around them, each found or the shards it waits at. Version 143's set card (the hero
## beside a list of the pieces, fourth on the screen) was this, further down.
func _build_head(col: VBoxContainer) -> void:
	var head := Control.new()
	head.custom_minimum_size = Vector2(0, 400)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	_head_box = head
	_banners = Control.new()
	_banners.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Hud.full(_banners)
	_banners.draw.connect(_draw_banners)
	head.add_child(_banners)
	_moon = EventArt.Moon.new()
	_moon.anchor_left = 0.5
	_moon.anchor_right = 0.5
	# (v608, review of 598 fix 10: "the Moonlight glow label sits over the moon ring": a
	# little smaller, so the set's pieces either side stand clear of it)
	_moon.offset_left = -128
	_moon.offset_right = 128
	_moon.offset_top = 64
	_moon.offset_bottom = 320
	head.add_child(_moon)
	_title = Hud.label("BLOOD MOON", 54, Events.pick(Color(1.0, 0.9, 0.84), Color(0.92, 0.97, 1.0), Color(1.0, 0.93, 0.74)))
	_title.label_settings.outline_color = EventArt.c("ink")
	_title.label_settings.shadow_color = Color(EventArt.c("shadow"), 0.6)
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 0
	_title.offset_bottom = 60
	head.add_child(_title)
	# The chapter and the time left, on one dark tag under the name.
	var tag := PanelContainer.new()
	_tag = tag
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Events.pick(Color(0.05, 0.02, 0.035, 0.88), Color(0.02, 0.04, 0.09, 0.88), Color(0.07, 0.02, 0.08, 0.88))
	sb.border_color = Events.pick(Color(0.45, 0.3, 0.22), Color(0.3, 0.45, 0.62), Color(0.62, 0.42, 0.22))
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 2
	sb.content_margin_bottom = 3
	tag.add_theme_stylebox_override("panel", sb)
	tag.anchor_left = 0.5
	tag.anchor_right = 0.5
	tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tag.offset_top = 60
	tag.offset_bottom = 92
	head.add_child(tag)
	var tag_row := BoxContainer.new()
	tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_row.add_theme_constant_override("separation", 10)
	tag.add_child(tag_row)
	_chapter = Hud.label("", 18, GOLD)
	_chapter.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag_row.add_child(_chapter)
	_clock = Hud.label("", 18, TEXT)
	_clock.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag_row.add_child(_clock)
	_set_stage = HeroStage.new(Vector2(220, 272))
	_set_stage.custom_minimum_size = Vector2(220, 272)
	_set_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_stage.anchor_left = 0.5
	_set_stage.anchor_right = 0.5
	_set_stage.offset_left = -110
	_set_stage.offset_right = 110
	_set_stage.offset_top = 96
	_set_stage.offset_bottom = 368
	head.add_child(_set_stage)
	# The four pieces: the first two on the left, the last two on the right.
	for i in 4:
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		var right := i % 2 == 1
		v.anchor_left = 1.0 if right else 0.0
		v.anchor_right = v.anchor_left
		v.offset_left = -136.0 if right else 0.0
		v.offset_right = 0.0 if right else 136.0
		v.offset_top = 96.0 if i < 2 else 232.0
		v.offset_bottom = v.offset_top + 130.0
		head.add_child(v)
		_badges.append(v)
	_set_title = Hud.label("", 20, GOLD)
	_set_title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_set_title.offset_top = -34
	_set_title.offset_bottom = 0
	head.add_child(_set_title)


## The set filled from the save: the hero in all four pieces, each piece found or not.
func _fill_set(cfg: ConfigFile) -> void:
	var id := Heroes.selected(cfg)
	var base := Heroes.get_hero(id)
	var p := HeroStyle.picks(cfg, id)
	var found := 0
	var s := Events.shards(cfg)
	var k := 0
	for st: Dictionary in Events.road():
		if str(st.kind) != "look":
			continue
		p[str(st.look[0])] = str(st.look[1])
		var got := Events.has_look(cfg, str(st.look[0]), str(st.look[1]))
		found += 1 if got else 0
		if k >= _badges.size():
			continue
		var v: VBoxContainer = _badges[k]
		k += 1
		for c in v.get_children():
			v.remove_child(c)
			c.queue_free()
		var reached := s >= int(st.at)
		# (v608, review of 598 fix 10: "the four set prizes are tiny, near-identical dark
		# thumbnails": bigger, each the piece's own picture, a crown close, a glow's ring)
		var badge := EventArt.SetBadge.new(88.0)
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		badge.setup(id, str(st.look[0]), str(st.look[1]), base, got, reached)
		v.add_child(badge)
		# (v469, fix 10: two lines at most, the name on one; the price says what it is in)
		# (v656, review of 633 fix 5: "about 40 words of labels": the names are gone, the
		# pieces' own pictures say what they are, and only the price or FOUND stays)
		var need := Hud.label("FOUND" if got else ("ON THE ROAD!" if reached else "%s %s" % [Hud.thousands(int(st.at)), Events.word("unit")]), 15, GOLD if got or reached else DIM)
		need.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_child(need)
		if _live:
			# (v714: the piece is the prize; its price on a tap, on a dark tag, for a moment)
			need.visible = false
			var tag := StyleBoxFlat.new()
			tag.bg_color = Color(0.03, 0.02, 0.04, 0.88)
			tag.set_corner_radius_all(10)
			tag.content_margin_left = 8
			tag.content_margin_right = 8
			need.add_theme_stylebox_override("normal", tag)
			badge.mouse_filter = Control.MOUSE_FILTER_STOP
			badge.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
					_peek(need))
	_set_title.text = "%s  %d/4  ·  for every hero" % [Events.word("set").to_upper(), found]
	_set_stage.show_hero(HeroStyle.dressed(Heroes.get_hero(id), p), found >= 4, CRIMSON)
	_set_stage.set_active(visible and _main.visible and not _live)


## v714: a piece's price shown for a moment.
func _peek(l: Label) -> void:
	Sfx.play("click")
	l.visible = true
	l.modulate.a = 1.0
	var tw := l.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func(): l.visible = false)


## Version 608: the prizes waiting on the road, added up: "Moon Crown, 6 Moon Caskets,
## 3 Bone Drops, 420 coins" (and the Pass's, counted).
func _ready_words(cfg: ConfigFile, e: Dictionary) -> String:
	var s := Events.shards(cfg, e)
	var looks := []
	var sums := {"casket": 0, "drop": 0, "lucky": 0, "coins": 0}
	for i in Events.road(e).size():
		if s < int(Events.road(e)[i].at) or Events.claimed(cfg, i, e):
			continue
		var st := Events.step_for(cfg, i, e)
		if str(st.kind) == "look":
			looks.append(HeroStyle.item_label(Heroes.selected(cfg), str(st.look[0]), str(st.look[1])))
		elif sums.has(str(st.kind)):
			sums[str(st.kind)] += int(st.n)
	var parts := []
	if looks.size() == 1:
		parts.append(str(looks[0]))
	elif looks.size() > 1:
		parts.append("%d set pieces" % looks.size())
	for k in ["casket", "drop", "lucky"]:
		if int(sums[k]) > 0:
			parts.append(Events.step_text({"kind": k, "n": int(sums[k])}, e))
	if int(sums.coins) > 0:
		parts.append("%s coins" % Hud.thousands(int(sums.coins)))
	var p := Events.pass_ready(cfg, e)
	if p > 0:
		parts.append("%d Pass prize%s" % [p, "" if p == 1 else "s"])
	# (one line: as many as fit, biggest first, then "and more")
	var out := ""
	for i in parts.size():
		var next := str(parts[i]) if out == "" else out + ", " + str(parts[i])
		if next.length() > 44 and out != "":
			return out + " and more"
		out = next
	return out


## A near-black card with a heading and a line of text; returns its column.
## Scroll the screen so the panels the button just opened come into view.
func _show_folded(c: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(c) and _scroll:
		_scroll.ensure_control_visible(c)


func _card(parent: Control, heading: String, text: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = CARD
	sb.border_color = EDGE
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(Hud.label(heading, 28, HEAD))
	if text != "":
		v.add_child(Hud.label(text, 16, TEXT))
	return v


func _build_road() -> void:
	_road_page = Control.new()
	_road_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Hud.full(_road_page)
	_road_page.visible = false
	add_child(_road_page)
	var col := _page(_road_page)
	col.add_child(Hud.label("EVENT ROAD", 44, Color(1.0, 0.82, 0.74)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.add_child(EventArt.ShardIcon.new(32.0))
	_road_count = Hud.label("", 28, Color(1.0, 0.8, 0.78))
	_road_count.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_road_count)
	col.add_child(row)
	_road_note = Hud.label("", 18, GOLD)
	col.add_child(_road_note)
	# Version 222 (critique fix 6): the road scrolls inside a dark window that fades at its
	# edges (the rows slid hard under the header before).
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(frame)
	var well := Color(0.035, 0.018, 0.03, 0.86)
	var bg := Panel.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = well
	sb.border_color = Color(0.22, 0.13, 0.15)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	bg.add_theme_stylebox_override("panel", sb)
	frame.add_child(Hud.full(bg))
	_road_scroll = ScrollContainer.new()
	_road_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Hud.full(_road_scroll)
	_road_scroll.offset_left = 4
	_road_scroll.offset_top = 6
	_road_scroll.offset_right = -6
	_road_scroll.offset_bottom = -6
	frame.add_child(_road_scroll)
	_track = EventArt.RoadTrack.new()
	_road_scroll.add_child(_track)
	_road_list = _track.list
	for top in [true, false]:
		var g := Gradient.new()
		g.set_color(0, Color(well.r, well.g, well.b, 1.0) if top else Color(well.r, well.g, well.b, 0.0))
		g.set_color(1, Color(well.r, well.g, well.b, 0.0) if top else Color(well.r, well.g, well.b, 1.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 4
		gt.height = 32
		gt.fill_from = Vector2(0, 0)
		gt.fill_to = Vector2(0, 1)
		var fade := TextureRect.new()
		fade.texture = gt
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fade.stretch_mode = TextureRect.STRETCH_SCALE
		fade.anchor_right = 1.0
		fade.anchor_top = 0.0 if top else 1.0
		fade.anchor_bottom = fade.anchor_top
		fade.offset_left = 6
		fade.offset_right = -16
		fade.offset_top = 6.0 if top else -34.0
		fade.offset_bottom = 34.0 if top else -6.0
		frame.add_child(fade)
	var back := Hud.button("BACK", 26)
	back.pressed.connect(func():
		Sfx.play("click")
		self.back())   # (Dec 23, Jesse's recording: the hall behind never came back, a bare brick wall did)
	_road_page.add_child(Hud.back_corner(back))


## Shows the screen, filled from the save (also after a claim or a casket).
func open_event(cfg: ConfigFile) -> void:
	skip_launch()   # (one left half-way when the screen closed)
	var e := Events.current()
	_set_live(not e.is_empty() and EventLaunch.allowed())
	visible = true
	refresh(cfg)
	if e.is_empty() or _road_page.visible:
		return
	var key := "%s:%d" % [str(e.get("id", e.get("name", ""))), Events.chapter(e)]
	var c2 := Game._load_save()
	if str(c2.get_value("event_launch", "seen", "")) != key:
		c2.set_value("event_launch", "seen", key)
		Game.write_save(c2)
		_start_launch()
	elif _live:
		_open_hall(true)


## Version 714 (12-critic review of 708, fix 1, critic I: "end the launch on a live page:
## hall behind, foe and hero on screen, one PLAY, the road as a strip, prizes as objects with
## numbers on tap"): the event's 3D hall (EventLaunch, `live`) under the page on every visit,
## the foe looming behind your hero in the set. The page over it keeps the name, the chapter,
## the four pieces (their prices on a tap), the road, PLAY and the fold; the moon, the hero's
## small stage, the set's line and the "Ready:" line are gone from it.
var _live := false

func _set_live(on: bool) -> void:
	_live = on
	_moon.visible = not on
	_banners.visible = not on
	_set_stage.visible = not on
	if on:
		_set_stage.set_active(false)
	_set_title.visible = not on
	# (40-critic round 3, fix 5) the line under the road stays over the hall too: it names the
	# set's next look and how far it is (the page's rows a little closer, so the hall keeps its
	# height and the page still fits with OPEN FROST GIFTS under the Pass)
	(_scroll.get_child(0) as VBoxContainer).add_theme_constant_override("separation", 6 if on else 10)
	_grown = -1.0
	if not on and is_instance_valid(_launch3d):
		_launch3d.queue_free()
		_launch3d = null
	_main.modulate.a = 1.0


## The hall under the page (`rest`: already where the launch leaves it).
func _open_hall(rest: bool) -> void:
	if is_instance_valid(_launch3d):
		_launch3d.queue_free()
	_launch3d = EventLaunch.new()
	_launch3d.live = true
	_launch3d.at_rest = rest
	add_child(_launch3d)
	move_child(_launch3d, _main.get_index())   # (under the page, over the wall)
	_band()


## Version 656: the launch (see LAUNCH_LEN).
func _start_launch() -> void:
	_launch_t = 0.0
	_walked = false
	_drop = 0.0
	_road_goal = _road_bar.frac
	_later = [_run_btn.get_parent().get_parent() as Control, _caskets, _more_btn]
	for c in _later:
		c.modulate.a = 0.0
	_road_bar.modulate.a = 0.0
	_road_sub.modulate.a = 0.0
	_pass_btn.modulate.a = 0.0
	_set_stage.modulate.a = 0.0
	for v in _badges:
		v.scale = Vector2.ZERO
	_moon.modulate.a = 0.0
	if _walker == null:
		_walker = HuntStage.new(Vector2(240, 320), Events.frost(), Events.lantern())
		_walker.bare = true
		_head_box.add_child(_walker)
	_walker.visible = true
	_walker.modulate.a = 0.0
	# Version 689 (12-critic review of 686, fix 1): the whole screen is the event's own place
	# first (EventLaunch, about four seconds), the foe and your hero in it; this screen waits
	# under it with its moon and banners up, then its road unrolls and PLAY lands as the
	# picture fades. (The 2D walk out of the moon is left out then.)
	_hold_launch = false
	if EventLaunch.allowed():
		if is_instance_valid(_launch3d):
			_launch3d.queue_free()
		if _live:
			_open_hall(false)
		else:
			_launch3d = EventLaunch.new()
			add_child(_launch3d)
		_launch3d.fading.connect(func(): _hold_launch = false)
		_hold_launch = true
		_walker.visible = false
		_launch_t = HOLD_AT
		_launch_step(0.0)
	if _skip == null:
		_skip = Button.new()
		_skip.flat = true
		_skip.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			_skip.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		Hud.full(_skip)
		_skip.pressed.connect(skip_launch)
		add_child(_skip)
	move_child(_skip, -1)   # (over the 3D launch too)
	_skip.visible = true
	Sfx.play("sting", 0.7)


## Ends the launch at once (a tap, BACK, or the lab): everything where it stays.
func skip_launch() -> void:
	if is_instance_valid(_launch3d):
		_launch3d.end_now()
	_hold_launch = false
	if _launch_t < 0.0:
		return
	_launch_t = LAUNCH_LEN
	_launch_step(0.0)


static func _ease_back(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	var c := 1.9
	return 1.0 + (c + 1.0) * pow(k - 1.0, 3.0) + c * pow(k - 1.0, 2.0)


func _launch_step(delta: float) -> void:
	_launch_t += delta
	var t := _launch_t
	# the moon rises out of the dark
	var m := smoothstep(0.0, 0.7, t)
	_moon.modulate.a = m
	_moon.pivot_offset = _moon.size * 0.5
	_moon.scale = Vector2.ONE * lerpf(0.7, 1.0, m)
	# the banners drop, a little bounce at the end
	_drop = _ease_back((t - 0.2) / 0.55)
	# the Queen walks out of the moon to the front, raises her hand, and goes back
	if _walker and not is_instance_valid(_launch3d):
		var sz := Vector2(_set_stage.size.x * 1.05, _set_stage.size.y * 1.12)
		_walker.size = sz
		var home := _set_stage.position + Vector2((_set_stage.size.x - sz.x) * 0.5, _set_stage.size.y - sz.y)
		var from := _moon.position + _moon.size * 0.5 - Vector2(sz.x * 0.5, sz.y * 0.45)
		var k := smoothstep(0.45, 1.55, t)
		_walker.pivot_offset = Vector2(sz.x * 0.5, sz.y)
		_walker.scale = Vector2.ONE * lerpf(0.42, 1.0, k)
		_walker.position = from.lerp(home, k)
		var out := smoothstep(2.05, 2.45, t)
		_walker.modulate.a = smoothstep(0.45, 0.8, t) * (1.0 - out)
		_walker.modulate = Color(1.0 + 0.5 * out, 1.0, 1.0, _walker.modulate.a)
		if t >= 0.45 and not _walked:
			_walked = true
			_walker.walk_out()
	_set_stage.modulate.a = smoothstep(2.1, 2.5, t)
	# the road unrolls to where you are, the set's pieces pop up one by one
	var r := smoothstep(2.2, 2.9, t)
	_road_bar.modulate.a = smoothstep(2.1, 2.3, t)
	_road_bar.frac = _road_goal * r
	_road_bar.queue_redraw()
	_road_sub.modulate.a = smoothstep(2.6, 2.9, t)
	_pass_btn.modulate.a = _road_sub.modulate.a
	for i in _badges.size():
		var v: VBoxContainer = _badges[i]
		v.pivot_offset = Vector2(v.size.x * 0.5, 44.0)
		v.scale = Vector2.ONE * _ease_back((t - 2.25 - 0.1 * i) / 0.35)
	# last, PLAY lands
	var p := clampf((t - 2.75) / 0.4, 0.0, 1.0)
	for c in _later:
		c.modulate.a = smoothstep(0.0, 0.5, p)
	var play: Control = _later[0] if not _later.is_empty() else null
	if play:
		play.pivot_offset = play.size * 0.5
		play.scale = Vector2.ONE * lerpf(0.75, 1.0, _ease_back(p))
	if t >= LAUNCH_LEN:
		_launch_t = -1.0
		_drop = 1.0
		Game.hud.explain_once("event", self)   # (round 6, fix 2d: after the launch, not under it)
		_road_bar.frac = _road_goal
		if _walker:
			_walker.visible = false
		if _skip:
			_skip.visible = false
		for v in _badges:
			v.scale = Vector2.ONE
		for c in _later:
			c.modulate.a = 1.0
			c.scale = Vector2.ONE
		_moon.scale = Vector2.ONE
		_moon.modulate.a = 1.0
		_set_stage.modulate.a = 1.0
		_road_bar.modulate.a = 1.0
		_road_sub.modulate.a = 1.0
		_pass_btn.modulate.a = 1.0


## Version 656: the event's two banners, hanging at the sides of the head (they drop at the
## launch): crimson cloth with a gold edge and the shard on it, cut in a swallowtail, swaying.
func _draw_banners() -> void:
	var w := _banners.size.x
	if w < 10.0:
		return
	var main := EventArt.c("main")
	var dark := EventArt.c("dark")
	var gold: Color = Events.pick(Color(1.0, 0.78, 0.36), Color(0.85, 0.95, 1.0), Color(1.0, 0.78, 0.36))
	var bw := 46.0
	var bl := 150.0
	for side in 2:
		var x := 8.0 if side == 0 else w - 8.0 - bw
		var sway := sin(_t * 1.3 + side * 1.7) * 2.0
		var y := lerpf(-bl - 20.0, 0.0, _drop)
		# the rod, then the cloth
		_banners.draw_rect(Rect2(Vector2(x - 6.0, y - 2.0), Vector2(bw + 12.0, 6.0)), Color(0.25, 0.17, 0.1))
		var tip := y + bl
		var pts := PackedVector2Array([Vector2(x, y), Vector2(x + bw, y), Vector2(x + bw + sway, tip),
				Vector2(x + bw * 0.5 + sway, tip - 22.0), Vector2(x + sway, tip)])
		_banners.draw_colored_polygon(pts, dark.lerp(main, 0.55))
		_banners.draw_colored_polygon(PackedVector2Array([Vector2(x + 4, y + 4), Vector2(x + bw * 0.42, y + 4),
				Vector2(x + bw * 0.42 + sway, tip - 18.0), Vector2(x + 4 + sway, tip - 6.0)]), Color(1, 1, 1, 0.06))
		var edge := pts.duplicate()
		edge.append(pts[0])
		_banners.draw_polyline(edge, gold, 3.0, true)
		_banners.draw_line(Vector2(x + 3, y + 14), Vector2(x + bw - 3, y + 14), Color(gold, 0.7), 2.0, true)
		EventArt.draw_shard(_banners, Vector2(x + bw * 0.5 + sway * 0.5, y + bl * 0.42), 34.0, 0.6)


func road_open() -> bool:
	return visible and _road_page.visible


func show_road() -> void:
	if _launch_t >= 0.0:
		skip_launch()   # (or the road's BACK would only skip the event's opening, unseen behind it)
	_main.visible = false
	_road_page.visible = true
	_set_stage.set_active(false)
	if _live and is_instance_valid(_launch3d):
		_launch3d.rest_on(false)
	_fill_road(Game._load_save())


## BACK on Android: the road page goes back to the event, the event to the title.
func back() -> void:
	if _launch_t >= 0.0:
		skip_launch()
		return
	if _road_page.visible:
		_road_page.visible = false
		_main.visible = true
		_set_stage.set_active(not _live)
		if _live and is_instance_valid(_launch3d):
			_launch3d.rest_on(true)
		elif _live:
			_open_hall(true)
	else:
		visible = false
		_set_stage.set_active(false)
		closed.emit()


func refresh(cfg: ConfigFile) -> void:
	_last_cfg = cfg
	var e := Events.current()
	var live := not e.is_empty()
	if not live:
		e = Events.coming()
	if e.is_empty():
		e = Events.BLOOD_MOON
	_moon.eclipse = live and Events.eclipse(e)
	var info: Dictionary = Events.chapter_info(e) if live else e.chapters[0]
	var ci: int = Events.chapter(e) if live else 0
	_chapter.text = "CHAPTER %d  ·  %s" % [ci + 1, info.name]
	if live:
		_clock.text = "Ends in %s" % Events.time_text(Events.seconds_left(e))
	else:
		_clock.text = "Begins in %s" % Events.time_text(Events.seconds_left(e))
	_double.visible = live and Events.double_today(e)
	var s := Events.shards(cfg, e)
	var ni := Events.next_index(cfg, e)
	var ready := Events.ready_count(cfg, e)
	# version 212 (critic fix #6): the whole road on the bar ("0 / 2,400", the set at the end),
	# not the next step ("0 / 40" read like a 40-step road). The line under it names the next prize.
	var road_end := int(Events.road()[Events.road().size() - 1].at)
	# Round-4 fix 2 ("two counters, 0 / 2,400 and 0 / 525: which one is the goal?"): one goal.
	# While a look of the set is still ahead, the bar counts to it, by its name; the line
	# under it says about how many full runs that is.
	var nl := Events.next_look(cfg, e)
	var goal_at := road_end
	var goal := ""
	if int(nl[0]) >= 0 and ready <= 0:
		goal_at = int((nl[1] as Dictionary).at)
		goal = Events.next_look_name(cfg, true, e).to_upper()
	_road_bar.set_road(s, goal_at if ni < Events.road().size() else 0, clampf(float(s) / float(road_end), 0.0, 1.0), ready, goal)
	var marks := []
	var who := Heroes.selected(cfg)
	for st: Dictionary in Events.road():
		if str(st.kind) == "look":
			var m := [float(st.at) / float(road_end), s >= int(st.at), null]
			marks.append(m)
			# (v469: the piece's own picture on its stop, LookShots)
			LookShots.want(who, str(st.look[0]), str(st.look[1]), func(tex: Texture2D):
				m[2] = tex
				if is_instance_valid(_road_bar):
					_road_bar.queue_redraw())
	_road_bar.marks = marks
	# v479: every small step a dot, the next prize standing where it waits, your hero's face
	var ticks := []
	for st: Dictionary in Events.road():
		if str(st.kind) != "look":
			ticks.append(float(st.at) / float(road_end))
	_road_bar.ticks = ticks
	_road_bar.next_at = -1.0
	_road_bar.next_kind = ""
	if ni < Events.road().size() and str(Events.road()[ni].kind) != "look":
		_road_bar.next_at = float(Events.road()[ni].at) / float(road_end)
		_road_bar.next_kind = str(Events.road()[ni].kind)
	var face := "res://art/ui/heroes/%s.png" % who
	_road_bar.hero_tex = load(face) if ResourceLoader.exists(face) else null
	_road_sub.label_settings.font_color = DIM
	_road_sub.label_settings.font_size = 16
	if ready > 0:
		# (v608, review of 598 fix 10: "CLAIM 18! doesn't show what you'd get": what waits)
		_road_sub.text = "Ready: " + _ready_words(cfg, e)
	elif int(nl[0]) >= 0:
		# (40-critic round 3, fix 5: "show the prize: Krampus outfit 340/800 snowflakes") the
		# set's next look, in gold, with the snowflakes you have and the ones it needs
		var per_run := RUN_SHARDS * (2 if live and Events.double_today(e) else 1)
		var runs := maxi(1, ceili(float(int((nl[1] as Dictionary).at) - s) / float(per_run)))
		_road_sub.text = ("About %d full runs to win the %s" % [runs, Events.step_text(nl[1], e)]) if runs > 1 \
			else "About 1 full run to win the %s" % Events.step_text(nl[1], e)
		_road_sub.label_settings.font_color = GOLD.lightened(0.15)
		_road_sub.label_settings.font_size = 17
	elif ni < Events.road().size():
		_road_sub.text = "Next prize: %s in %s %s" % [Events.step_text(Events.step_for(cfg, ni)), Hud.thousands(int(Events.road()[ni].at) - s), Events.word("unit")]
	else:
		var bl := Events.bonus_line(cfg)
		_road_sub.text = "Road walked! " + bl.left(1).to_upper() + bl.substr(1)
	_fill_set(cfg)
	_pass_btn.visible = not Store.owned()   # (v219: was the line "Crypt Pass: +50% shards")
	# version 213 (hardest review fix #3): the measured full run is ~200, ~300 with the Pass
	_run_sub.text = ("About %d %s a full run" % [RUN_SHARDS, Events.word("unit", e)]) \
		+ ("  ·  double today" if live and Events.double_today(e) else "")
	# v479 (review of 469, fix 10, "copy cut to 2 lines"): the road and DOUBLE say it; the
	# run's size and the casket rules live under QUEEN HUNT · CHAPTERS.
	_run_sub.visible = false
	_run_btn.disabled = not live
	_run_btn.text = ("PLAY " + str(Events.pick("THE BLOOD MOON", "FROSTFALL", "LANTERN NIGHT", e))) if live else "OPENS IN %s" % Events.time_text(Events.seconds_left(e)).to_upper()
	_title.text = str(e.name)
	if _wide:
		_fit_title()
	_double.text = "DOUBLE %s TODAY!" % Events.word("shards", e).to_upper()
	# (40-critic round 3, fix 3) the Pass's event perk is its winter set now, not +50%
	_pass_btn.text = "CRYPT PASS: %s" % Events.word("pass_set", e).to_upper()
	_hunt_head.text = Events.word("hunt", e).to_upper()
	# (v626: Frostfall's fold button said QUEEN HUNT over the Krampus Hunt)
	_hunt_word = _hunt_head.text
	_more_btn.text = _hunt_word + "  ·  CHAPTERS  " + ("-" if _more_btn.text.ends_with("-") else "+")
	_hunt_text.text = "Straight to %s. Each tier pays in full once a day, then a third." % Events.word("foe", e)   # (hard-pass fix 2: repeat wins pay a third, Events.record_hunt)
	# Tiers: the open ones as rows, the locked ones in one line under them.
	for c in _tiers.get_children():
		_tiers.remove_child(c)
		c.queue_free()
	var open_n := Events.tiers_open(cfg, e) if live else 0
	for t in open_n:
		_tiers.add_child(_tier_row(cfg, e, t, open_n, live))
	_locked.text = _locked_line(e, open_n, live)
	_locked.visible = false   # (v479: the ladder of faces says it, one word under each)
	for c in _ladder.get_children():
		_ladder.remove_child(c)
		c.queue_free()
	_crown_lit.clear()
	for t in Events.tiers().size():
		_ladder.add_child(_tier_medal(cfg, e, t, open_n, live))
		_crown_lit.append(Events.best_tier(cfg, e) > t + 1)
	_fill_queen(cfg, e, open_n, live)
	_ladder.queue_redraw()
	var n := Events.caskets(cfg, e)
	_caskets.text = ("OPEN " + Events.word("casket", e) if n == 1 else "OPEN %d %s" % [n, Events.word("caskets", e)]).to_upper()
	_caskets.visible = n > 0
	# Version 219 (review 4 fix 18) gave an empty casket button a grey "NO CASKET YET"; version
	# 222 (critique fix 5): one plain line instead, true to what is left today.
	_casket_note.text = _casket_line(cfg, e, live)
	_casket_note.visible = false   # (v479: in the Hunt card, under the faces)
	# (v485, review of 479 fix 7, "one rule line": the casket line is gone from the Hunt card;
	# each tier's row already says what its first win pays)
	# Chapters.
	for c in _chapters.get_children():
		_chapters.remove_child(c)
		c.queue_free()
	for i in e.chapters.size():
		var chp: Dictionary = e.chapters[i]
		var now: bool = live and i == ci
		var past: bool = live and i < ci
		var when := ""
		if now:
			when = "NOW"
		elif past:
			when = "DONE"
		else:
			var d := int(chp.day) - (Events.day(e) if live else 1)
			when = "DAY %d" % int(chp.day) if not live else ("in %d day%s" % [d, "" if d == 1 else "s"])
		_chapters.add_child(_chapter_box(i, str(chp.name), when, now, past))
	var nxt := ci + 1 if live else 0
	if nxt < e.chapters.size():
		var d := int(e.chapters[nxt].day) - Events.day(e)
		_chapter_note.text = ("Next, in %d day%s: " % [d, "" if d == 1 else "s"] if live else "") + str(e.chapters[nxt].text)
	else:
		_chapter_note.text = "Last chapter. " + str(e.chapters[ci].text)   # (v499, review of 489 fix 10: no colon chain)
	if _road_page.visible:
		_fill_road(cfg)


## One chapter, a small box: its number and name over when it comes (NOW in gold).
func _chapter_box(i: int, title: String, when: String, now: bool, past: bool) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.2, 0.13, 0.05, 0.95) if now else Color(0.04, 0.025, 0.035, 0.9)
	sb.border_color = GOLD if now else Color(0.22, 0.15, 0.17)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	panel.add_child(v)
	var nm := Hud.label("%d. %s" % [i + 1, title], 18, GOLD if now else (DIM if past else TEXT))
	nm.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(nm)
	v.add_child(Hud.label(when, 16, GOLD if now else DIM))
	return panel


## Version 222 (critique fix 5): the locked tiers in one line, not a grey card each:
## "LOCKED: TIERS III-IV in 5 days  ·  ECLIPSE (Blood Eclipse glow) in 10 days".
## v479: one tier of the Queen Hunt as a picture: the foe's face in a ring, the tier's
## numeral on a tab, and one word under it (BEATEN, OPEN, "in 2 days", "beat II").
func _tier_medal(cfg: ConfigFile, e: Dictionary, t: int, open_n: int, live: bool) -> Control:
	var tiers := Events.tiers(e)
	var tier: Dictionary = tiers[t]
	var eclipse := t == tiers.size() - 1
	var open := live and t < open_n
	var beaten := Events.best_tier(cfg, e) > t
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Version 608 (review of 598, fix 10: "five tier icons all use the same Queen portrait"):
	# each tier is the Queen's crown for it, not her face again: a plain circlet at I, more
	# points and gems each tier, flames from IV, and the Eclipse's black sun behind the last.
	var d := 62.0 if eclipse else 40.0 + 5.0 * t
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(d, d)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(holder)
	if eclipse:
		var halo := TierArt.new(t, eclipse, open or beaten, "back")
		halo.frost = Events.frost(e)   # (v687: Frostfall's top crown wore the Blood Moon's crimson spikes)
		halo.lamp = Events.lantern(e)
		halo.size = Vector2(d, d)
		holder.add_child(halo)
	var badge := TierArt.new(t, eclipse, open or beaten, "badge")
	badge.ring = Hud.GOLD if beaten else (CRIMSON if open else Color(0.32, 0.22, 0.24))
	badge.frost = Events.frost(e)
	badge.lamp = Events.lantern(e)
	badge.size = Vector2(d, d)
	holder.add_child(badge)
	if beaten or not open:
		var mark := TierArt.new(t, eclipse, open or beaten, "tick" if beaten else "lock")
		mark.size = Vector2(d, d)
		mark.small = true
		holder.add_child(mark)
	# (v687, review of 686: Frostfall's top crown read ECLIPSE, the Blood Moon's word; each event's
	# own name now, WHITEOUT for the Krampus Hunt)
	# (v689: each event's own tier names, the short one under the crown)
	var num := Hud.label(str(tier.get("short", tier.name)), Hud.MIN_TEXT, Color.WHITE if open or beaten else DIM.lightened(0.15))
	num.autowrap_mode = TextServer.AUTOWRAP_OFF
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# (lab: FROST DRIFT ran together with no gap; a 6 px gap now, and the Hunt's foe gives up
	# a little width when the words need it, see _fill_queen)
	num.custom_minimum_size.x = num.get_minimum_size().x + 6.0
	num.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(num)
	# Version 617 (12-critic review of 609, fix 2, the copy pass: the crown road read "BEATEN
	# BEATEN OPEN beat III beat IV" in mixed case): the tick and the padlock on the crowns
	# already say beaten and locked, so only OPEN and a wait in days are written, in capitals.
	var word := " "
	if beaten:
		word = " "
	elif open:
		word = "OPEN"
	elif not live:
		word = "SOON"
	else:
		for i in e.chapters.size():
			if int(e.chapters[i].tiers) > t:
				if i > Events.chapter(e):
					var dd := int(e.chapters[i].day) - Events.day(e)
					# (v687: "IN 10 DAYS" pushed the five crowns past a 1080-wide screen's edge;
					# under a padlock the number of days says it)
					word = "%d DAY%s" % [dd, "" if dd == 1 else "S"]
				break
	var w := Hud.label(word, 13, GOLD if beaten or open else DIM)
	w.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(w)
	return v


## Version 608: the road under the crowns, from each crown's middle to the next: gold up to
## the last tier beaten, dark after it.
func _draw_crown_road() -> void:
	var kids := _ladder.get_children()
	var at := []
	for k in kids:
		var holder := (k as Control).get_child(0) as Control
		at.append(holder.global_position - _ladder.global_position + holder.size * 0.5)
	for i in range(1, at.size()):
		var lit: bool = i - 1 < _crown_lit.size() and bool(_crown_lit[i - 1])
		_ladder.draw_line(at[i - 1], at[i], Color(0.08, 0.02, 0.03), 9.0, true)
		_ladder.draw_line(at[i - 1], at[i], Hud.GOLD if lit else Color(0.3, 0.2, 0.22), 5.0, true)


## Version 608: the Queen herself at the head of the Hunt card, in the blaze of the highest
## tier open to you, her portrait graded to it (Frostfall: the storm's snowflake).
func _fill_queen(cfg: ConfigFile, e: Dictionary, open_n: int, live: bool) -> void:
	var top := clampi(maxi(open_n, Events.best_tier(cfg, e)) - 1, 0, Events.tiers(e).size() - 1)
	# Version 626 (12-critic review of 609, fix 4: "stage the Queen Hunt like the Blood Moon
	# page: the Queen big and full-body, a crown that grows per tier"): the Hunt's foe (the
	# Queen; in Frostfall, Krampus) whole, on a stage of their own; the crown of points round
	# the moon behind them grows with the tier (HuntStage). The old medal below is kept for
	# the lab's before pictures (HUNT_MEDAL).
	if not OS.has_environment("HUNT_MEDAL"):
		var fr := Events.frost(e)
		# (v689: FROST DRIFT STORM WINTER WHITEOUT are wider than the Moon's words; on a
		# 1080-wide phone they pushed the Hunt card off the screen's edge, so the foe's stage
		# narrows to what is left beside them; at most down to 140, full size on wide screens)
		var screen_w := size.x if size.x > 300.0 else get_viewport_rect().size.x
		var room := screen_w - 32.0 - 8.0 - 28.0 - 3.0 - _ladder.get_combined_minimum_size().x - 2.0
		if _wide:   # (v721: on the wide panel the foe stands over the crowns, the column's width)
			room = floorf(screen_w * (1.0 - WIDE_SPLIT)) - 48.0 - 28.0
		var sz := Vector2(clampf(floorf(room), 140.0, HUNT_STAGE.x), HUNT_STAGE.y)
		if _hunt_stage == null or not is_instance_valid(_hunt_stage) or _hunt_event != str(e.id) or _hunt_queen.custom_minimum_size != sz:
			for c in _hunt_queen.get_children():
				_hunt_queen.remove_child(c)
				c.queue_free()
			_hunt_queen.custom_minimum_size = sz
			_hunt_stage = HuntStage.new(sz, fr, Events.lantern(e))
			_hunt_event = str(e.id)
			_hunt_queen.add_child(_hunt_stage)
		_hunt_stage.set_tier(top, top == Events.tiers(e).size() - 1, live)
		return
	for c in _hunt_queen.get_children():
		_hunt_queen.remove_child(c)
		c.queue_free()
	var d := _hunt_queen.custom_minimum_size.x
	var inset := 14.0
	var halo := TierArt.new(top, top == Events.tiers(e).size() - 1, live, "back")
	halo.frost = Events.frost(e)
	halo.lamp = Events.lantern(e)
	halo.position = Vector2(inset, inset)
	halo.size = Vector2(d - 2.0 * inset, d - 2.0 * inset)
	_hunt_queen.add_child(halo)
	if str(e.id) == "blood_moon" and ResourceLoader.exists(QUEEN_PIC):
		var m := FoeMedal.new(load(QUEEN_PIC), Color(0.9, 0.12, 0.14))
		m.grade = TIER_GRADE[mini(top, TIER_GRADE.size() - 1)]
		m.position = halo.position
		m.size = halo.size
		_hunt_queen.add_child(m)
	else:
		var flake := Control.new()
		flake.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flake.position = halo.position
		flake.size = halo.size
		flake.draw.connect(func():
			var c := flake.size * 0.5
			flake.draw_circle(c, c.x, Color(0.08, 0.14, 0.26))
			EventArt.draw_shard(flake, c, c.x * 0.8, 1.0)
			flake.draw_arc(c, c.x - 3.0, 0, TAU, 48, Color(0.75, 0.92, 1.0), 6.0, true))
		_hunt_queen.add_child(flake)


func _locked_line(e: Dictionary, open_n: int, live: bool) -> String:
	if not live:
		return "The Hunt opens with the event"
	var parts := []
	var beat := []
	var by_day := {}
	var days := []
	for t in range(open_n, Events.tiers().size()):
		var needed := -1
		for i in e.chapters.size():
			if int(e.chapters[i].tiers) > t:
				needed = i
				break
		if needed > Events.chapter(e):
			var d := int(e.chapters[needed].day) - Events.day(e)
			if not by_day.has(d):
				by_day[d] = []
				days.append(d)
			by_day[d].append(t)
		else:
			beat.append(t)
	if not beat.is_empty():
		var first := int(beat[0])
		var line := "Beat %s to open %s" % [str(Events.tiers()[first - 1].name), str(Events.tiers()[first].name)]
		if beat.size() > 1:
			line += ", then %s" % _tier_span(beat.slice(1))
		parts.append(line)
	for d: int in days:
		parts.append("%s in %d day%s" % [_tier_span(by_day[d]), d, "" if d == 1 else "s"])
	return ("LOCKED:  " if beat.is_empty() else "") + "  ·  ".join(parts)


## "TIER III", "TIERS III-IV", "TIERS III-IV and ECLIPSE (Blood Eclipse glow)": tiers in a
## row, the last one named with its own prize.
func _tier_span(ts: Array) -> String:
	var numbered := []
	var named := []
	for t: int in ts:
		var n := str(Events.tiers()[t].name)
		if n.begins_with("TIER "):
			numbered.append(n.trim_prefix("TIER "))
		else:
			named.append(n + ((" (%s glow)" % Events.word("top")) if t == Events.tiers().size() - 1 else ""))
	var parts := []
	if numbered.size() == 1:
		parts.append("TIER " + str(numbered[0]))
	elif numbered.size() > 1:
		parts.append("TIERS %s-%s" % [numbered[0], numbered[numbered.size() - 1]])
	parts.append_array(named)
	return " and ".join(parts)


## Version 222 (critique fix 5): how the next Moon Casket comes, true to what is left today
## (the old grey button said "First Hunt win each day holds one" after today's was won, and
## never named the run's).
func _casket_line(cfg: ConfigFile, e: Dictionary, live: bool) -> String:
	if not live:
		return ""
	var hunt := Events.casket_ready(cfg, "hunt", e)
	var run := Events.casket_ready(cfg, "run", e)
	var one := Events.word("casket", e)
	var two := Events.word("caskets", e)
	var foe := Events.word("foe", e)
	if hunt and run:
		return "2 %s today: beat %s in a run and in a Hunt" % [two, foe]
	if run:
		return "1 more %s today: beat %s in a run" % [one, foe]
	if hunt:
		return "1 more %s today: win a %s" % [one, Events.word("hunt", e)]
	return "Today's 2 %s are won. 2 more tomorrow" % two


func _tier_row(cfg: ConfigFile, e: Dictionary, t: int, open_n: int, live: bool) -> Control:
	var tier: Dictionary = Events.tiers()[t]
	var open := t < open_n
	var won := live and Events.won_today(cfg, t + 1, e)
	var beaten := Events.best_tier(cfg, e) > t
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	var eclipse := t == Events.tiers().size() - 1
	var fr := Events.frost(e)
	sb.bg_color = Events.pick(Color(0.13, 0.08, 0.09, 0.97), Color(0.06, 0.1, 0.17, 0.97), Color(0.14, 0.06, 0.15, 0.97), e) if open else CARD.darkened(0.2)
	sb.border_color = (Events.pick(Color(1.0, 0.45, 0.2), Color(0.75, 0.92, 1.0), Color(1.0, 0.8, 0.36), e) if eclipse else EDGE.lightened(0.25)) if open else EDGE.darkened(0.25)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 10
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	panel.add_child(h)
	# Version 608 (review of 598, fix 10: "3 rows of 3 text lines each"): each row is the
	# tier's crown (as on the road above it), then two short lines: the tier and its floor,
	# then what it pays. The starting blessings are said once, under QUEEN HUNT.
	var badge := TierArt.new(t, eclipse, open, "badge")
	badge.ring = (Hud.GOLD if beaten else CRIMSON) if open else Color(0.32, 0.22, 0.24)
	badge.frost = fr
	badge.lamp = Events.lantern(e)
	badge.custom_minimum_size = Vector2(50, 50)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(badge)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", 0)
	h.add_child(texts)
	var name_text := "%s  ·  Floor %d" % [str(tier.name), int(tier.floor)]
	var nl := Hud.label(name_text, 20, ((Color(1.0, 0.6, 0.3) if not fr else Color(0.75, 0.95, 1.0)) if eclipse else HEAD) if open else DIM, HORIZONTAL_ALIGNMENT_LEFT)
	nl.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(nl)
	var shards := int(tier.shards)
	var unit := Events.word("unit", e)
	var pay := ""
	if open:
		if won:
			pay = "Won today. Again: %d %s" % [roundi(shards / 3.0), unit]
		else:
			# (v536: the first win's real pay, in words; Events.record_hunt pays it x1.5)
			pay = "%d %s" % [roundi(shards * 1.5), unit]
			var gk: Array = Events.top_look(e)
			if eclipse and not Events.has_look(cfg, str(gk[0]), str(gk[1])):
				pay += " + %s glow" % Events.word("top", e)
			elif Events.casket_ready(cfg, "hunt", e):
				pay += " + " + Events.word("casket", e)
	elif not live:
		pay = "opens with the event"
	else:
		pay = "%d %s" % [shards, unit]
	var info := Hud.label(pay, 15, (GOLD if not won else TEXT) if open else DIM, HORIZONTAL_ALIGNMENT_LEFT)
	info.autowrap_mode = TextServer.AUTOWRAP_OFF
	info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.clip_text = true
	texts.add_child(info)
	if open:
		# (v509: a tier already beaten says AGAIN in slate; FIGHT in gold is for the next one)
		var b := Hud.button("AGAIN" if beaten else "FIGHT", 22, Color(0.45, 0.16, 0.12, 0.97), Color(1, 0.75, 0.4))
		# (version 222: a tier won today was red, the danger colour; now a quieter slate)
		Hud.paint(b, "gold" if not won and not beaten else "slate")
		b.custom_minimum_size = Vector2(112, 62)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func(): _confirm(b, hunt_pressed.emit.bind(t + 1)))
		h.add_child(b)
	return panel


## A saved run is given up by starting the event, so with one waiting the first tap asks.
func _confirm(b: Button, f: Callable) -> void:
	if Game.continue_text() == "" or b.has_meta("armed"):
		if b.has_meta("armed"):
			b.text = str(b.get_meta("armed"))
			b.remove_meta("armed")
		f.call()
		return
	b.set_meta("armed", b.text)
	b.text = "TAP AGAIN" if b.custom_minimum_size.x < 200 else "TAP AGAIN: ENDS SAVED RUN"
	get_tree().create_timer(3.0, true, false, true).timeout.connect(func():
		if is_instance_valid(b) and b.has_meta("armed"):
			b.text = str(b.get_meta("armed"))
			b.remove_meta("armed"))


func _fill_road(cfg: ConfigFile) -> void:
	_track.clear()
	var s := Events.shards(cfg)
	_track.shards = s
	_road_count.text = "%s %s" % [Hud.thousands(s), Events.word("shards")]
	var ready := Events.ready_count(cfg)
	var ni := Events.next_index(cfg)
	if ready > 0:
		_road_note.text = "%d prize%s ready to claim!" % [ready, "" if ready == 1 else "s"]
	elif ni < Events.road().size():
		_road_note.text = "Next prize: %s in %s %s" % [Events.step_text(Events.step_for(cfg, ni)), Hud.thousands(int(Events.road()[ni].at) - s), Events.word("unit")]
	else:
		var bl := Events.bonus_line(cfg)
		_road_note.text = "Road walked! " + bl.left(1).to_upper() + bl.substr(1)
	var id := Heroes.selected(cfg)
	var base := Heroes.get_hero(id)
	var focus: Control = null
	for i in Events.road().size():
		var st: Dictionary = Events.road()[i]
		var got := Events.claimed(cfg, i)
		var row := _road_row(cfg, i, s, id, base)
		_road_list.add_child(row)
		_track.stops.append({"row": row, "at": int(st.at), "look": str(st.kind) == "look",
			"state": "got" if got else ("ready" if s >= int(st.at) else "next")})
		if focus == null and (i == ni or (s >= int(st.at) and not got)):
			focus = row
		for j in Events.pass_road().size():
			if int(Events.pass_road()[j].at) == int(st.at):
				var pr := _pass_row(cfg, j, s, id, base)
				_road_list.add_child(pr)
				var pgot := Events.pass_claimed(cfg, j)
				_track.branches.append({"row": pr, "state": "got" if pgot else ("ready" if Store.owned() and s >= int(st.at) else "next")})
				if focus == null and Store.owned() and s >= int(Events.pass_road()[j].at) and not pgot:
					focus = pr
	# The bonus caskets after the road, once, at its end (they were a second line of the
	# header, which wrapped to a lone "day).").
	var after := Hud.label("After the road: a bonus %s every %d %s, one a day." % [Events.word("casket"), Events.BONUS_EVERY, Events.word("unit")], 16, DIM)
	_road_list.add_child(after)
	_track.queue_redraw()
	if focus:
		_scroll_to(focus)


var _scroll_ask := 0


func _scroll_to(row: Control) -> void:
	_scroll_ask += 1
	var ask := _scroll_ask
	for i in 2:
		await get_tree().process_frame
	if ask != _scroll_ask or not is_instance_valid(row) or not visible:
		return
	_road_scroll.scroll_vertical = int(maxf(0.0, _road_list.position.y + row.position.y - _road_scroll.size.y * 0.35))


## Version 222 (design critique fix 4): one step of the road. Claimed steps sink back (their
## green DONE edges outshone the prizes still to come); a step reached glows gold with its
## CLAIM; a piece of the set is a big row with its picture.
func _road_row(cfg: ConfigFile, i: int, s: int, id: String, base: Dictionary) -> Control:
	var st: Dictionary = Events.road()[i]
	var reached := s >= int(st.at)
	var got := Events.claimed(cfg, i)
	var look := str(st.kind) == "look"
	# Found early in a Legendary casket: this step pays coins instead (a plain row).
	var early := look and not got and Events.has_look(cfg, str(st.look[0]), str(st.look[1]))
	var big := look and not early
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	if got:
		sb.bg_color = Color(0.06, 0.045, 0.055, 0.8)
		sb.border_color = Color(0.17, 0.12, 0.14)
		sb.set_border_width_all(1)
	elif reached:
		sb.bg_color = Color(0.22, 0.14, 0.04, 0.97)
		sb.border_color = Hud.GOLD
		sb.set_border_width_all(3)
	elif big:
		sb.bg_color = Color(0.15, 0.1, 0.045, 0.97)
		sb.border_color = Color(0.78, 0.55, 0.22)
		sb.set_border_width_all(3)
	else:
		sb.bg_color = Color(0.1, 0.065, 0.08, 0.95)
		sb.border_color = Color(0.26, 0.17, 0.2)
		sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 10 if big else 6
	sb.content_margin_bottom = 10 if big else 6
	panel.add_theme_stylebox_override("panel", sb)
	if got:
		panel.modulate = Color(1, 1, 1, 0.6)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	panel.add_child(h)
	var to_go := "%s %s to go" % [Hud.thousands(int(st.at) - s), Events.word("unit")]
	if big:
		var badge := EventArt.SetBadge.new(88.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.setup(id, str(st.look[0]), str(st.look[1]), base, got, reached)
		h.add_child(badge)
		var texts := VBoxContainer.new()
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		texts.add_theme_constant_override("separation", 0)
		h.add_child(texts)
		texts.add_child(Hud.label("%s  ·  %s" % [Events.word("set").to_upper(), Hud.thousands(int(st.at))], 16, CRIMSON.lightened(0.3) if not got else DIM, HORIZONTAL_ALIGNMENT_LEFT))
		texts.add_child(Hud.label(HeroStyle.item_label(id, str(st.look[0]), str(st.look[1])), 24, GOLD if not got else TEXT, HORIZONTAL_ALIGNMENT_LEFT))
		texts.add_child(Hud.label("Claimed" if got else ("Ready!" if reached else to_go + "  ·  every hero"), 16, Hud.GOLD if reached and not got else DIM, HORIZONTAL_ALIGNMENT_LEFT))
		if reached and not got:
			var c := Hud.button("CLAIM", 20, Color(0.3, 0.2, 0.06, 0.97), Hud.GOLD)
			c.custom_minimum_size = Vector2(150, 60)
			c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			c.pressed.connect(func(): claim.emit(i))
			texts.add_child(c)
		return panel
	var at := Hud.label(Hud.thousands(int(st.at)), 20, Color(1.0, 0.72, 0.66) if reached and not got else DIM)
	at.custom_minimum_size = Vector2(54, 0)
	at.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(at)
	var icon := EventArt.RoadIcon.new("coins" if early else str(st.kind), 44.0, got)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	h.add_child(texts)
	var what := "%d COINS (%s found early)" % [Events.EARLY_LOOK_COINS, Events.step_text(st)] if early else Events.step_text(st)
	texts.add_child(Hud.label(what, 20, TEXT if reached and not got else (Color(0.85, 0.8, 0.82) if not got else DIM), HORIZONTAL_ALIGNMENT_LEFT))
	texts.add_child(Hud.label(("Claimed" if got else "Ready!") if reached else to_go, 16, Hud.GOLD if reached and not got else DIM, HORIZONTAL_ALIGNMENT_LEFT))
	if reached and not got:
		var c := Hud.button("CLAIM", 20, Color(0.3, 0.2, 0.06, 0.97), Hud.GOLD)
		c.custom_minimum_size = Vector2(108, 60)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.pressed.connect(func(): claim.emit(i))
		h.add_child(c)
	return panel


## Version 219 (review 4 fix 26): a Crypt Pass step under its road step: a Silver Moon look,
## claimed with the Pass (CLAIM), or a button that opens the Pass for everyone else.
## Its CLAIM sends index PASS_INDEX + j through the same claim signal. Version 222: a silver
## branch off the track, with the look's picture.
const PASS_INDEX := 1000
const SILVER := Color(0.8, 0.88, 1.0)

func _pass_row(cfg: ConfigFile, j: int, s: int, id: String, base: Dictionary) -> Control:
	var st: Dictionary = Events.pass_road()[j]
	var owned := Store.owned()
	var reached := s >= int(st.at)
	var got := Events.pass_claimed(cfg, j)
	var indent := MarginContainer.new()
	indent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	indent.add_theme_constant_override("margin_left", int(EventArt.RoadTrack.INDENT))
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	indent.add_child(panel)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.1, 0.22, 0.97) if owned and reached and not got else Color(0.05, 0.06, 0.13, 0.95)
	sb.border_color = Hud.GOLD if owned and reached and not got else (Color(0.25, 0.28, 0.36) if got else SILVER.darkened(0.35))
	sb.set_border_width_all(1 if got else 3)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 8
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	if got:
		panel.modulate = Color(1, 1, 1, 0.6)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	panel.add_child(h)
	var badge := EventArt.SetBadge.new(58.0)
	badge.tint = SILVER
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.setup(id, str(st.look[0]), str(st.look[1]), base, got, owned and reached)
	h.add_child(badge)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	h.add_child(texts)
	texts.add_child(Hud.label("CRYPT PASS", 16, SILVER.darkened(0.2) if not got else DIM, HORIZONTAL_ALIGNMENT_LEFT))
	texts.add_child(Hud.label(HeroStyle.item_label(id, str(st.look[0]), str(st.look[1])), 20, SILVER if not got else DIM, HORIZONTAL_ALIGNMENT_LEFT))
	var need := ("Claimed" if got else ("Ready!" if owned else "Reached: claim it with the Pass")) if reached else "%s %s to go" % [Hud.thousands(int(st.at) - s), Events.word("unit")]
	texts.add_child(Hud.label(need, 16, Hud.GOLD if owned and reached and not got else DIM, HORIZONTAL_ALIGNMENT_LEFT))
	if got:
		pass
	elif owned and reached:
		var c := Hud.button("CLAIM", 20, Color(0.3, 0.2, 0.06, 0.97), Hud.GOLD)
		c.custom_minimum_size = Vector2(108, 60)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.pressed.connect(func(): claim.emit(PASS_INDEX + j))
		h.add_child(c)
	elif not owned:
		var p := Hud.button("PASS", 20, Color(0.3, 0.2, 0.06, 0.97), Hud.GOLD)
		p.custom_minimum_size = Vector2(108, 60)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.pressed.connect(func():
			Sfx.play("click")
			pass_pressed.emit())
		h.add_child(p)
	return indent


## v518 (review of 509, fix 10, "tall phones grow the stage"): on a tall phone the event's
## picture grows into the spare height (it stayed 400 tall and left empty bands above and
## below the list), the moon with it.
var _head_box: Control
var _grown := -1.0
## Version 656 (12-critic review of 633, fix 5: "nothing feels like a launch. There is no
## arrival moment"; critic J: "an event launch sequence (the Queen walks out under the
## eclipse, banners drop, the road unrolls), and cut each screen to a picture, the road and one
## button"): the first time a chapter's screen opens, it opens as a launch, about three
## seconds, a tap skips it. The moon rises out of the dark and two of the event's banners drop
## at the sides; the Queen (Krampus in Frostfall) walks out of the moon to the front, raises her
## hand, and goes back into it as your hero steps up in the set; the road unrolls to where you
## are and its pieces pop up one by one; last, PLAY lands. The banners stay, swaying.
const LAUNCH_LEN := 3.3
var _launch_t := -1.0
var _walker: HuntStage
var _skip: Button
var _banners: Control
var _drop := 1.0   # how far the banners have come down (0 up out of sight, 1 hanging)
var _road_goal := 0.0
var _later: Array[Control] = []   # what comes in last (the button and what is under it)
var _walked := false
## Version 689: the 3D launch over this screen, and this screen's own launch held at HOLD_AT
## (moon up, banners down, nothing else yet) until the picture starts to fade.
var _launch3d: EventLaunch
var _hold_launch := false
const HOLD_AT := 1.95

## (v721) The wide panel ends under the page's last line: in the live hall the page is
## shorter, and a third of the panel stood empty under the Hunt button.
func _fit_plate() -> void:
	if not _wide or not _plate.visible:
		return
	var col := _scroll.get_child(0) as VBoxContainer
	var end := -1.0
	for c in col.get_children():
		var cc := c as Control
		if cc and cc.visible and cc.size.y > 1.0:
			end = maxf(end, cc.get_global_rect().end.y)
	if end < 0.0:
		return
	var low := _main.get_global_rect().end.y - 104.0
	_plate.offset_bottom = -104.0 - maxf(0.0, low - minf(low, end + 22.0))


func _check_wide() -> void:
	var on := Hud.is_wide(self)
	if on == _wide or _head_box == null:
		return
	_wide = on
	_grown = -1.0
	var col := _scroll.get_child(0) as VBoxContainer
	if on:
		_head_box.reparent(_main, false)
		_main.move_child(_head_box, _plate.get_index())
		_head_box.custom_minimum_size = Vector2.ZERO
		_head_box.anchor_left = 0.0
		_head_box.anchor_right = WIDE_SPLIT
		_head_box.anchor_top = 0.0
		_head_box.anchor_bottom = 1.0
		_head_box.offset_left = 16.0
		_head_box.offset_right = -6.0
		_head_box.offset_top = 14.0
		_head_box.offset_bottom = -104.0
		_outer.anchor_left = WIDE_SPLIT
		_outer.offset_left = 18.0
		_outer.offset_right = -26.0
		_outer.offset_top = 24.0
		_plate.anchor_left = WIDE_SPLIT
		_plate.anchor_right = 1.0
		_plate.anchor_top = 0.0
		_plate.anchor_bottom = 1.0
		_plate.offset_left = 6.0
		_plate.offset_right = -14.0
		_plate.offset_top = 14.0
		_plate.offset_bottom = -104.0
		if _pieces == null:
			_pieces = GridContainer.new()
			_pieces.columns = 2
			_pieces.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_pieces.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_pieces.add_theme_constant_override("h_separation", 18)
			_pieces.add_theme_constant_override("v_separation", 2)
		col.add_child(_pieces)
		col.move_child(_pieces, 0)
		for v in _badges:
			v.reparent(_pieces, false)
			v.custom_minimum_size = Vector2(140, 0)
		_set_title.reparent(col, false)
		col.move_child(_set_title, 0)
		# (the chapter and the time left head the panel; the stage keeps the event's name)
		_tag.reparent(col, false)
		col.move_child(_tag, 0)
		_tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		_head_box.reparent(col, false)
		col.move_child(_head_box, 0)
		_head_box.anchor_right = 0.0
		_head_box.anchor_bottom = 0.0
		_outer.anchor_left = 0.0
		_outer.offset_left = 16.0
		_outer.offset_right = -16.0
		_outer.offset_top = 14.0
		for i in _badges.size():
			var v: VBoxContainer = _badges[i]
			v.reparent(_head_box, false)
			v.custom_minimum_size = Vector2.ZERO
			var right := i % 2 == 1
			v.anchor_left = 1.0 if right else 0.0
			v.anchor_right = v.anchor_left
			v.anchor_top = 0.0
			v.anchor_bottom = 0.0
			v.offset_left = -136.0 if right else 0.0
			v.offset_right = 0.0 if right else 136.0
		if _pieces and _pieces.get_parent():
			_pieces.get_parent().remove_child(_pieces)
		_tag.reparent(_head_box, false)
		_tag.anchor_left = 0.5
		_tag.anchor_right = 0.5
		_tag.anchor_top = 0.0
		_tag.anchor_bottom = 0.0
		_tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_tag.offset_left = 0.0
		_tag.offset_right = 0.0
		_tag.offset_top = 60
		_tag.offset_bottom = 92
		_set_title.reparent(_head_box, false)
		_set_title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_set_title.offset_top = -34
		_set_title.offset_bottom = 0
	# (the page's widest parts sized to the panel; on a phone as they were)
	var narrow := floorf(get_viewport_rect().size.x * (1.0 - WIDE_SPLIT)) - 48.0
	_run_btn.custom_minimum_size.x = narrow if on else _run_w
	_road_bar.custom_minimum_size.x = narrow if on else 480.0
	_more_btn.custom_minimum_size.x = narrow if on else 380.0
	_caskets.custom_minimum_size.x = minf(narrow, 360.0)
	_plate.visible = on
	_foot.visible = not on
	# (the chapter over the time left; the Hunt's foe over its crowns; the chapters one a row)
	(_chapter.get_parent() as BoxContainer).vertical = on
	(_ladder.get_parent() as BoxContainer).vertical = on
	_chapters.vertical = on
	if _launch3d and is_instance_valid(_launch3d):
		_launch3d.mid_x = 0.5
	_fit_title()
	if _last_cfg:
		refresh.call_deferred(_last_cfg)   # (the Hunt's foe sized again for the panel)


## (v721) The event's name as big as 54 but never wider than the stage (BLOOD MOON is).
func _fit_title() -> void:
	var ls := _title.label_settings
	var f: Font = ls.font if ls.font else ThemeDB.fallback_font
	# (773 bug sweep: on a wide phone "FROSTFALL" ran over both banners) the title fits
	# between the two banners hanging at the head's sides (see _draw_banners)
	var room := _head_box.size.x - 2.0 * (8.0 + 46.0 + 8.0) - ls.outline_size * 2.0
	var fs := 54
	while fs > 30 and f.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 2
	ls.font_size = fs if _wide else 54


## (v721) On a wide phone the head is the stage on the left, its own height: the moon and your
## hero in the set as big as it leaves room for.
func _grow_wide() -> void:
	var sz := _head_box.size
	if sz.y < 100.0 or absf(sz.y + sz.x * 0.001 - _grown) < 0.5:
		return
	_grown = sz.y + sz.x * 0.001
	_fit_title()
	if _live:
		return
	var r := minf(sz.x * 0.42, sz.y * 0.2)
	_moon.offset_left = -r
	_moon.offset_right = r
	_moon.offset_top = 104.0
	_moon.offset_bottom = _moon.offset_top + r * 2.0
	var sh := clampf(sz.y - 96.0 - 50.0, 272.0, sz.x * 1.7)
	var sw := minf(sz.x * 0.94, sh * 0.82)
	_set_stage.offset_left = -sw * 0.5
	_set_stage.offset_right = sw * 0.5
	_set_stage.offset_top = sz.y - 30.0 - sh
	_set_stage.offset_bottom = sz.y - 30.0
	_set_stage.custom_minimum_size = Vector2(sw, sh)
	_set_stage.fit_to(Vector2(sw, sh))


func _grow_head() -> void:
	if _head_box == null or _moon == null:
		return
	_check_wide()
	if _wide:
		_grow_wide()
		return
	if _live:
		_grow_live()
		return
	var extra := clampf(get_viewport_rect().size.y - 960.0, 0.0, 300.0)
	if absf(extra - _grown) < 1.0 and _grown >= 0.0:
		return
	_grown = extra
	_head_box.custom_minimum_size.y = 400.0 + extra * 0.6
	# (v608: the moon a little smaller, so the set's labels stand clear of its ring)
	var r := 128.0 + extra * 0.2
	_moon.offset_left = -r
	_moon.offset_right = r
	_moon.offset_top = 64.0 + extra * 0.12
	_moon.offset_bottom = _moon.offset_top + r * 2.0
	# Version 608 (review of 598, fix 10: "on the tall phone, empty bands above the SET line"):
	# the spare height goes to the set: the hero wearing it stands taller (drawn sharp at its
	# new size), and the pieces spread down either side of them.
	# (v610, review of 609: on the tall phone the pedestal ran into the "Blood Moon aura" and
	# "Moonlight glow" labels: the stage grows less, keeping its shape, so the disc stays
	# inside the gap between the two columns of pieces.)
	var sw := 220.0 + extra * 0.05
	var sh := 272.0 + extra * 0.2
	_set_stage.offset_left = -sw * 0.5
	_set_stage.offset_right = sw * 0.5
	_set_stage.offset_top = 96.0 + extra * 0.08
	_set_stage.offset_bottom = _set_stage.offset_top + sh
	_set_stage.custom_minimum_size = Vector2(sw, sh)
	_set_stage.fit_to(Vector2(sw, sh))
	for i in _badges.size():
		var v: VBoxContainer = _badges[i]
		v.offset_top = (96.0 + extra * 0.08) if i < 2 else (232.0 + extra * 0.42)
		v.offset_bottom = v.offset_top + 130.0


## v714: in a live page the head is the hall's window: as tall as PLAY, the road and the
## fold under it leave, the four pieces down its sides.
func _grow_live() -> void:
	if _scroll == null or _scroll.size.y < 10.0:
		return
	var col := _head_box.get_parent() as VBoxContainer
	var rest := 0.0
	var n := 0
	for c in col.get_children():
		var k := c as Control
		if k == null or k == _head_box or not k.visible:
			continue
		if k.get_meta("fold", false):
			continue
		rest += k.get_combined_minimum_size().y
		n += 1
	rest += float(n) * float(col.get_theme_constant("separation"))
	var h := clampf(_scroll.size.y - rest - 6.0, 330.0, 1400.0)
	if absf(h - _grown) < 1.0:
		return
	_grown = h
	_head_box.custom_minimum_size.y = h
	for i in _badges.size():
		var v: VBoxContainer = _badges[i]
		# (Dec 23 2026: on a 16:9 phone the upper two covered the ends of the chapter's tag,
		# "CHAPTER 2 · THE LONG DANCE  Ends in 5d 3h": they start under it)
		var top := maxf(h * 0.2, 98.0)
		v.offset_top = top if i < 2 else top + maxf(minf(150.0, h - top - 92.0), h * 0.3)
		v.offset_bottom = v.offset_top + 130.0


## v714: tell the hall where the page leaves it showing (under the chapter's tag, down to the
## head's foot), so the foe's head and the hero's feet stand there.
func _band() -> void:
	if not is_instance_valid(_launch3d) or _head_box == null:
		return
	var vs := get_viewport_rect().size
	var r := _head_box.get_global_rect()
	if vs.y < 10.0 or r.size.y < 10.0:
		return
	_launch3d.band = Vector2((r.position.y + 104.0) / vs.y, (r.end.y - 8.0) / vs.y)
	# (v721: on a wide phone the hall shows on the left; its rest shot's hero stands left of
	# its middle, so the middle goes a little right of the stage's, and the band stops short
	# of the stage's foot: a band down to the BACK button drew him three-quarters of the screen tall)
	if _wide:
		_launch3d.band = Vector2((r.position.y + 70.0) / vs.y, minf((r.end.y - 8.0) / vs.y, 0.62))
	_launch3d.mid_x = (r.position.x + r.size.x * 0.8) / vs.x if _wide else 0.5


func _process(delta: float) -> void:
	if not visible:
		return
	_grow_head()
	_t += delta
	if _live:
		_main.modulate.a = move_toward(_main.modulate.a, 0.0 if _hold_launch else 1.0, delta * 4.0)
		_band()
	if _launch_t >= 0.0 and not _hold_launch:
		_launch_step(float(OS.get_environment("LAUNCH_DT")) if OS.is_debug_build() and OS.has_environment("LAUNCH_DT") else delta)
	if _banners:
		_banners.queue_redraw()
	# The countdown ticks; the double-shards line glows.
	if _double.visible:
		var g := 0.85 + 0.15 * sin(_t * 4.0)
		_double.modulate = Color(g, g, g)


const QUEEN_PIC := "res://art/ui/bosses/BloodQueen.png"


## v427: a foe's face in a round medal with a thick ring and an ink edge.
## Version 509 (review of 499, fix 10, "one Queen that changes"): her portrait graded tier by
## tier, pale and cold at I, then warmer and redder, to blood red at the Eclipse, and turned
## the other way on every other tier, so the five read as one Queen growing fiercer.
const TIER_GRADE := [Color(0.72, 0.8, 1.0), Color(1.0, 0.95, 0.9), Color(1.0, 0.78, 0.68), Color(1.0, 0.62, 0.55), Color(1.0, 0.45, 0.38)]

class FoeMedal extends Control:
	var _tex: Texture2D
	var _ring: Color
	var grade := Color.WHITE
	var flip := false
	static var _mask: Shader
	func _init(tex: Texture2D, ring: Color) -> void:
		_tex = tex
		_ring = ring
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _ready() -> void:
		if _mask == null:
			_mask = Shader.new()
			# (v437: the face drawn a little smaller and lower in the round, so her crown is whole)
			_mask.code = "shader_type canvas_item;\nvoid fragment() {\n\tfloat r = length(UV - vec2(0.5));\n\tvec2 uv = (UV - vec2(0.5)) * 1.18 + vec2(0.5, 0.43);\n\tCOLOR = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));\n\tCOLOR.a *= 1.0 - smoothstep(0.47, 0.5, r);\n}\n"
		var pic := TextureRect.new()
		pic.texture = _tex
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.offset_left = 7
		pic.offset_top = 7
		pic.offset_right = -7
		pic.offset_bottom = -7
		pic.modulate = grade
		pic.flip_h = flip
		var m := ShaderMaterial.new()
		m.shader = _mask
		pic.material = m
		add_child(pic)
		var rim := Panel.new()
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = _ring
		sb.set_border_width_all(7)
		sb.set_corner_radius_all(90)   # (v437: round at the bigger 146 px size too)
		sb.shadow_color = Color(0, 0, 0, 0.55)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 4)
		sb.anti_aliasing_size = 1.5
		rim.add_theme_stylebox_override("panel", sb)
		add_child(rim)
		var ink := Panel.new()
		ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ink.offset_left = -3
		ink.offset_top = -3
		ink.offset_right = 3
		ink.offset_bottom = 3
		var ib := StyleBoxFlat.new()
		ib.draw_center = false
		ib.border_color = Color(0.08, 0.02, 0.03)
		ib.set_border_width_all(3)
		ib.set_corner_radius_all(94)
		ink.add_theme_stylebox_override("panel", ib)
		add_child(ink)


## v485 (review of 479, fix 7): what makes each Queen Hunt tier its own picture. "back" is
## drawn behind the Queen's medal: a blaze of spikes that grows with the tier (the Eclipse a
## black sun with a red corona). "lock" and "tick" sit on its lower right: a padlock on a
## locked tier, a gold tick on a beaten one.
class TierArt extends Control:
	var _t := 0
	var _eclipse := false
	var _lit := false
	var _kind := ""
	## Version 608: "badge" is the tier's crown alone on a dark disc in a `ring` (the road of
	## crowns on the Hunt card, and each tier row); `small` makes the tick and lock fit it.
	var ring := Color(0.9, 0.16, 0.18)
	var frost := false
	var lamp := false   # (Lantern Night: gold and jade, a black sun with a gold ring at the top)
	var small := false
	func _init(t: int, eclipse: bool, lit: bool, kind: String) -> void:
		_t = t
		_eclipse = eclipse
		_lit = lit
		_kind = kind
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		var ink := Color(0.08, 0.02, 0.03)
		if _kind == "back":
			# (v687, review of 686: "Frostfall's top tier wears Blood Moon's crimson spike ring";
			# on Frostfall the ring and its points are ice)
			if _eclipse:
				draw_circle(c, r + 16.0, (Color(0.35, 0.7, 1.0) if frost else Color(0.85, 0.1, 0.12)) * Color(1, 1, 1, 0.35 if _lit else 0.14))
				draw_circle(c, r + 9.0, Color(0.0, 0.02, 0.05) if frost else Color(0.02, 0.0, 0.01))
				if lamp:
					draw_circle(c, r + 16.0, Color(1.0, 0.62, 0.2, 0.35 if _lit else 0.14))
					draw_circle(c, r + 9.0, Color(0.04, 0.01, 0.05))
				draw_arc(c, r + 9.0, 0, TAU, 48, (Color(1.0, 0.8, 0.36) if lamp else (Color(0.75, 0.95, 1.0) if frost else Color(1.0, 0.3, 0.2))) * Color(1, 1, 1, 0.95 if _lit else 0.4), 3.0, true)
			var n := 6 + _t * 2
			var reach := 4.0 + _t * 3.0 + (6.0 if _eclipse else 0.0)
			var col := Color(1.0, 0.25 + 0.1 * _t, 0.12, 0.95) if _lit else Color(0.5, 0.3, 0.32, 0.55)
			if _eclipse:
				col = Color(1.0, 0.18, 0.14, 0.95) if _lit else Color(0.55, 0.22, 0.24, 0.6)
			if frost:
				col = Color(0.62 + 0.06 * _t, 0.9, 1.0, 0.95) if _lit else Color(0.3, 0.4, 0.5, 0.55)
			if lamp:
				col = Color(1.0, 0.46 + 0.09 * _t, 0.18, 0.95) if _lit else Color(0.45, 0.36, 0.4, 0.55)
			for k in n:
				var a := TAU * k / n - PI / 2.0
				var dir := Vector2(cos(a), sin(a))
				var side := Vector2(-dir.y, dir.x)
				if _lit:
					var pts := PackedVector2Array([c + dir * (r - 4.0) + side * 7.0, c + dir * (r + reach + 2.0), c + dir * (r - 4.0) - side * 7.0])
					draw_colored_polygon(pts, ink)
				var inner := PackedVector2Array([c + dir * (r - 3.0) + side * 4.5, c + dir * (r + reach), c + dir * (r - 3.0) - side * 4.5])
				draw_colored_polygon(inner, col)
			return
		if _kind == "":
			return
		if _kind == "badge":
			draw_circle(c, r, ink)
			draw_circle(c, r - 2.0, Color(0.15, 0.05, 0.16) if lamp else (Color(0.16, 0.05, 0.07) if not frost else Color(0.06, 0.1, 0.2)))
			if _lit:
				draw_circle(c, r * 0.72, Color(ring, 0.16))
			draw_arc(c, r - 3.5, 0, TAU, 40, ring, maxf(3.0, r * 0.11), true)
			# the crown fills the disc: wider and taller each tier
			var bw := r * (0.5 + 0.05 * _t)
			var bh := r * (0.36 + 0.06 * _t)
			_crown(c.x, c.y + bh * 0.55, bw, bh, maxf(1.6, r * 0.06))
			return
		if _kind == "crown":
			# (on top of the medal: wider and taller each tier, more points, gems from tier 3,
			# flames from tier 4)
			var w := r * (0.62 + 0.1 * _t)
			var h := r * (0.2 + 0.045 * _t)   # (kept low: tier 4's flames ran into the line above)
			var base_y := c.y - r * 0.56
			_crown(c.x, base_y, w, h, 2.5)
			return
		var b := c + Vector2(r * 0.62, r * 0.62)
		var s := clampf(r * 0.38, 13.0, 19.0)
		if small:
			b = c + Vector2(r * 0.7, r * 0.7)
			s = maxf(r * 0.3, 7.0)
		if _kind == "tick":
			draw_circle(b, s + 3.0, ink)
			draw_circle(b, s, Hud.GOLD)
			var pts := PackedVector2Array([b + Vector2(-s * 0.5, 0), b + Vector2(-s * 0.12, s * 0.42), b + Vector2(s * 0.55, -s * 0.4)])
			draw_polyline(pts, ink, maxf(2.5, s * 0.3), true)
		else:
			# a padlock on a dark disc: the shackle, then the body with a keyhole
			draw_circle(b, s + 4.0, Color(0.08, 0.02, 0.03, 0.85))
			draw_arc(b + Vector2(0, -s * 0.35), s * 0.5, PI, TAU, 12, ink, maxf(3.0, s * 0.45), true)
			draw_arc(b + Vector2(0, -s * 0.35), s * 0.5, PI, TAU, 12, Color(0.78, 0.74, 0.7), maxf(1.5, s * 0.22), true)
			var body := Rect2(b + Vector2(-s * 0.75, -s * 0.4), Vector2(s * 1.5, s * 1.2))
			draw_rect(body.grow(2.0), ink)
			draw_rect(body, Color(0.62, 0.5, 0.36))
			draw_circle(b + Vector2(0, s * 0.1), s * 0.18, ink)

	## A crown standing on `base_y`, `w` either side of `cx`, `h` tall: more points each tier,
	## gems from tier 3, flames from tier 4 (Frostfall: ice blue and frost-white points).
	func _crown(cx: float, base_y: float, w: float, h: float, edge: float) -> void:
		var ink := Color(0.08, 0.02, 0.03)
		var c := Vector2(cx, base_y - h * 0.5)
		var pts := PackedVector2Array([Vector2(cx - w, base_y)])
		var n := 2 + _t
		for k in n + 1:
			var x := cx - w + 2.0 * w * k / n
			pts.append(Vector2(x, base_y - h))
			if k < n:
				pts.append(Vector2(x + w / n, base_y - h * 0.45))
		pts.append(Vector2(cx + w, base_y))
		if _t >= 3:
			for k in n + 1:
				var fx := cx - w + 2.0 * w * k / n
				var fl := PackedVector2Array([Vector2(fx - w * 0.1, base_y - h), Vector2(fx, base_y - h - h * (0.3 + 0.06 * _t)), Vector2(fx + w * 0.1, base_y - h)])
				draw_colored_polygon(fl, Color(1.0, 0.45, 0.1, 0.95) if _lit else Color(0.5, 0.3, 0.3))
		var grown := PackedVector2Array()
		for q in pts:
			grown.append(q + (q - c).normalized() * edge)
		draw_colored_polygon(grown, ink)
		draw_colored_polygon(pts, (Hud.GOLD if not frost else Color(0.82, 0.94, 1.0)) if _lit else Color(0.55, 0.48, 0.4))
		draw_rect(Rect2(cx - w, base_y - h * 0.16, 2.0 * w, h * 0.2), Color(0.75, 0.5, 0.12) if _lit else Color(0.4, 0.35, 0.3))
		if _t >= 2:
			for k in n:
				var gx := cx - w + 2.0 * w * (k + 0.5) / n
				draw_circle(Vector2(gx, base_y - h * 0.08), h * (0.09 + 0.01 * _t), (Color(0.2, 0.85, 0.6) if lamp else (Color(0.9, 0.1, 0.2) if not frost else Color(0.3, 0.6, 1.0))) if _lit else Color(0.4, 0.3, 0.3))
