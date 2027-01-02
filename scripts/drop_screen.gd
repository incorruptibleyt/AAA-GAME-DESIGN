class_name DropScreen
extends ColorRect
## Opening Bone Drops (drops.gd): a bone reliquary sits in the middle of the screen. A tap
## shakes it while its glow climbs the colours (grey, green, blue, purple, gold) up to
## what's inside, then the lid flies off and the prize shows. Unopened drops stay saved.

signal closed

## Opens one drop and returns what was inside (Drops.open's result, or {} if none).
var opener: Callable

enum Step { CLOSED, OPENING, OPEN }

## When the glow climbs to the next colour, in seconds into the opening.
const CLIMB := [0.35, 0.62, 0.86, 1.06]
const OPEN_AT := 1.3
## The title's full size (it shrinks on short screens: _fit_head).
const HEAD_SIZE := 46
const LOOK_TALL := 420.0   # the won look's picture; on a short screen down to LOOK_SHORT
const LOOK_SHORT := 280.0

## How a drop opens: 1 "The Gift" takes over the whole screen (chest_show.gd): the writing
## fades, the crypt goes black, the camera moves and a great bone hand holds the prize out.
## 0 is the first opening (the chest in its small picture), kept as a way back.
static var style := 1
var _climb: Array = CLIMB      # this opening's climb times
var _open_at := OPEN_AT       # ...and when it opens
var _clock := 0.0              # seconds this screen has been animating (not the wall clock)
var _col: VBoxContainer
var _dim: ColorRect            # the crypt goes dark for a big opening
var _under: Control            # light behind the chest (added, not blended)
var _stage: Control            # the chest's own layer when it is drawn over the whole screen
var _scrim: TextureRect        # a shadow under the writing while the hand holds a hero out
var _staged := false
var _await_reveal := false     # a big opening has burst; the prize is not out yet
var _shown_at := 0.0           # when (in _t) the prize came out
var _anchor := Vector2.ZERO

var _step := Step.CLOSED
var _t := 0.0
var _left := 0
var _result := {}
var _shown_tier := 0
var _flash := 0.0
var _burst := 0.0   # (v495: the rarity's colour burst, 1 down to 0)
var _burst_col := Color.WHITE
var _burst_at := Vector2.ZERO
var _pop := 0.0
var _art: Control
var _look: HeroStage   # a drop-only look found: the hero wearing it, in place of the box
var _clip: RunClip   # (v691: a Vault look in a real run, a little looped film on its page)
var _chest: ChestShow
## Version 628 (12-critic review of 609, fix 5: "OPEN ALL ends on a shelf of everything
## won"): after OPEN ALL the chest makes way for a cabinet, and everything the drops held flies
## out onto its shelves (HaulShelf). It comes after the last new look, by itself or on a tap.
var _haul: HaulShelf
var _haul_on := false
var _haul_wait := 0.0
const HAUL_AFTER := 2.6
var _wear: Button
## Feats won this run, shown one by one like a found look (reveal_feats): [{name, look, hero}].
var _feat_queue: Array = []
var _feat_mode := false
## Wear a found look: (hero id, slot, key).
signal wear(id: String, slot: String, key: String)
## The Bone Bazaar (version 152): a look on show to buy, with BUY in place of WEAR IT.
signal buy_look(slot: String, key: String)
var _offer := {}
var _head: Label
var _count: Label
var _rarity: Label
var _prize: Label
var _prize_extra := ""   # a casket's other prize lines, kept under the coin count-up
var _bal_text := "~"     # (v617: the words the prize line was last balanced for)
var _bal_plate := false
var _action: Button
var _later: Button
var _all: Button   # (v563: OPEN ALL)
var _pity: Label
var _odds_btn: Button
var _odds: PanelContainer
var _odds_text: Label
var _odds_grid: GridContainer
var _odds_dim: ColorRect   # darkens the chest and its text behind the odds (version 119)
## Moon Caskets (events.gd, version 134) open here too, with the event's name and colours.
var casket := false
const BAZAAR := Color(1.0, 0.62, 0.3)


func _init() -> void:
	color = Color(0.02, 0.01, 0.04, 0.96)
	Hud.backdrop(self, "cave")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.0, 0.02, 0.0)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Hud.full(_dim)
	add_child(_dim)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_under = Control.new()
	_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_under.material = add
	Hud.full(_under)
	_under.draw.connect(_draw_under)
	add_child(_under)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Hud.full(_stage)
	add_child(_stage)
	# A soft shadow under the writing while the hand holds a hero out: the camera is in
	# close then, and the chest's gold is right behind the words.
	var fade := Gradient.new()
	fade.set_color(0, Color(0, 0, 0.02, 0.0))
	fade.set_color(1, Color(0, 0, 0.02, 0.84))
	fade.add_point(0.22, Color(0, 0, 0.02, 0.62))
	fade.add_point(0.45, Color(0, 0, 0.02, 0.8))
	var fade_tex := GradientTexture2D.new()
	fade_tex.gradient = fade
	fade_tex.fill_from = Vector2(0, 0)
	fade_tex.fill_to = Vector2(0, 1)
	fade_tex.width = 4
	fade_tex.height = 64
	_scrim = TextureRect.new()
	_scrim.texture = fade_tex
	_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scrim.stretch_mode = TextureRect.STRETCH_SCALE
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim.modulate.a = 0.0
	add_child(_scrim)
	var col := VBoxContainer.new()
	_col = col
	Hud.full(col)
	col.offset_left = 20
	col.offset_right = -20
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 14)
	add_child(col)
	_head = Hud.label("BONE DROP", HEAD_SIZE, Color(1, 0.85, 0.55))
	col.add_child(_head)
	_count = Hud.label("", 19, Color(0.8, 0.78, 0.85))
	col.add_child(_count)
	_pity = Hud.label("", 18, Color(0.55, 0.95, 1.0))
	col.add_child(_pity)
	_art = Control.new()
	_art.custom_minimum_size = Vector2(440, 420)
	_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_art)
	col.add_child(_art)
	# Version 116: a real 3D reliquary in the middle of the glow (it was drawn flat);
	# version 137: the chained bone reliquary (scripts/reliquary.gd), bigger.
	_chest = ChestShow.new()
	_art.add_child(_chest)
	_chest_small()
	_look = HeroStage.new(Vector2(320, 320))
	_look.soft_edge = true   # (v388: no hard-cut box round the hero)
	_look.custom_minimum_size = Vector2(440, LOOK_TALL)   # the chest's size, so nothing jumps
	_look.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_look.visible = false
	col.add_child(_look)
	# Version 691 (12-critic review of 686, fix 1): a Vault look's page shows it in a run too,
	# a framed film in the stage's top-left corner, clear of the hero in the middle.
	_clip = RunClip.new()
	_clip.position = Vector2(4, 6)
	_look.add_child(_clip)
	_haul = HaulShelf.new()
	col.add_child(_haul)
	MenuBackdrop.of(self).show_off([_art, _look], Vector2(0.5, 0.5), 0.8, 0.82)
	resized.connect(func() -> void: _refit_offer.call_deferred())
	_rarity = Hud.label("", 34, Color.WHITE)
	col.add_child(_rarity)
	_prize = Hud.label("", 28, Hud.GOLD)
	_prize.custom_minimum_size = Vector2(0, 70)   # was 110: the rarity and prize read as one
	# Version 610 (review of 609, a v606 step-back: "Legend Vault descriptions run edge to
	# edge over the new bone pillars and the coin piles"): the words keep to a column in the
	# middle, clear of the place's side pieces, and a look on sale sits on a dark plate.
	_prize.custom_minimum_size.x = PRIZE_W
	_prize.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_prize)
	# Version 436 (re-review of v428, fix 10: "one cheap offer layout for 25k..1M"): a look on
	# sale you can't afford yet shows how far your coins have come, as a bar.
	_save_bar = Hud.TileBar.new()
	# (v439, 12-critic review fix 9: at 1,000,000 it was an 18 px dot on an unseen trough;
	# now a taller bar with a rim, a little fill always showing, and the numbers on it)
	_save_bar.custom_minimum_size = Vector2(420, 34)
	_save_bar.col = Hud.GOLD
	_save_bar.edge = Color(1.0, 0.8, 0.4, 0.55)
	_save_bar.visible = false
	var sbox := CenterContainer.new()
	sbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sbox.add_child(_save_bar)
	col.add_child(sbox)
	_action = Hud.button("TAP TO OPEN", 30, Color(0.3, 0.2, 0.06, 0.97), Hud.GOLD)
	_action.custom_minimum_size = Vector2(340, 86)
	_action.pressed.connect(_tap)
	var box := CenterContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_action)
	# WEAR IT is the big button above NEXT when a look is shown (version 119: it was the
	# smaller one underneath, so the action players want most came second).
	_wear = Hud.button("WEAR IT", 30, Color(0.05, 0.24, 0.12, 0.97), Color(0.5, 1.0, 0.65))
	_wear.custom_minimum_size = Vector2(340, 86)
	_wear.visible = false
	_wear.pressed.connect(_on_wear)
	_wear.visibility_changed.connect(func():
		_action.custom_minimum_size = Vector2(260, 64) if _wear.visible else Vector2(minf(340.0, _side_w() - 6.0) if _split_on else 340.0, 86))
	var wbox := CenterContainer.new()
	wbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wbox.add_child(_wear)
	col.add_child(wbox)
	col.add_child(box)
	_later = Hud.button("LATER", 20, Color(0.1, 0.08, 0.12, 0.9), Color(0.6, 0.55, 0.6, 0.5))
	_later.custom_minimum_size = Vector2(200, 62)
	_later.pressed.connect(close)
	# Version 563 (review of 552, fix 9: "77 drops opened one by one"): OPEN ALL beside LATER
	# opens every waiting drop at once; the best of them gets the whole opening, and the rest
	# are told under it.
	_all = Hud.button("OPEN ALL", 20, Color(0.3, 0.2, 0.06, 0.95), Hud.GOLD)
	_all.custom_minimum_size = Vector2(200, 62)
	_all.pressed.connect(_open_all)
	var box2 := HBoxContainer.new()
	box2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box2.alignment = BoxContainer.ALIGNMENT_CENTER
	box2.add_theme_constant_override("separation", 18)
	box2.add_child(_later)
	box2.add_child(_all)
	col.add_child(box2)
	# "?": the odds of each kind, and the look guarantee.
	_odds_btn = Hud.button("?", 26, Color(0.12, 0.1, 0.16, 0.95), Color(0.6, 0.55, 0.7, 0.8))
	_odds_btn.custom_minimum_size = Vector2(64, 64)
	_odds_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_odds_btn.position = Vector2(-84, 24)
	_odds_btn.pressed.connect(func(): _show_odds(not _odds.visible))
	add_child(_odds_btn)
	# Version 137: your coins, top left. A coin prize flies out of the chest into it and it
	# counts up as they land.
	_purse = PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.08, 0.06, 0.1, 0.92)
	psb.border_color = Color(0.85, 0.62, 0.2, 0.7)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(30)
	psb.content_margin_left = 12
	psb.content_margin_right = 18
	psb.content_margin_top = 6
	psb.content_margin_bottom = 6
	_purse.add_theme_stylebox_override("panel", psb)
	_purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_purse.position = Vector2(20, 24)
	var prow := HBoxContainer.new()
	prow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prow.add_theme_constant_override("separation", 8)
	_purse.add_child(prow)
	_purse_icon = Hud.coin_icon(34)
	_purse_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(_purse_icon)
	_purse_label = Hud.label("0", 26, Hud.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_purse_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	prow.add_child(_purse_label)
	add_child(_purse)
	# Version 125 (audit #8): the column and the "?" keep clear of a notch or camera hole.
	visibility_changed.connect(func():
		if visible:
			Hud.safe_pad(col)
			Hud.safe_pad(_odds_btn)
			Hud.safe_pad(_purse))
	_odds = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.09, 0.98)
	sb.border_color = Color(0.6, 0.55, 0.7, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(18)
	_odds.add_theme_stylebox_override("panel", sb)
	_odds.set_anchors_preset(Control.PRESET_CENTER)
	_odds.visible = false
	_odds.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_show_odds(false))
	_odds_text = Hud.label("", 16, Color(0.8, 0.78, 0.86), HORIZONTAL_ALIGNMENT_LEFT)
	_odds_text.custom_minimum_size = Vector2(400, 0)
	var odds_col := VBoxContainer.new()
	odds_col.add_theme_constant_override("separation", 14)
	var odds_head := Hud.label("WHAT'S INSIDE A BONE DROP", 22, Color(1, 0.85, 0.55))
	odds_head.autowrap_mode = TextServer.AUTOWRAP_OFF   # a wrapping label with no width grows one letter per line
	odds_col.add_child(odds_head)
	# Version 121: the odds as a table, each kind in its own colour (it was a wall of text).
	_odds_grid = GridContainer.new()
	_odds_grid.columns = 4
	_odds_grid.add_theme_constant_override("h_separation", 18)
	_odds_grid.add_theme_constant_override("v_separation", 8)
	odds_col.add_child(_odds_grid)
	odds_col.add_child(_odds_text)
	var close_b := Hud.button("CLOSE", 20)
	close_b.custom_minimum_size = Vector2(160, 64)
	close_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_b.pressed.connect(func(): _show_odds(false))
	odds_col.add_child(close_b)
	_odds.add_child(odds_col)
	_odds_dim = ColorRect.new()
	_odds_dim.color = Color(0.0, 0.0, 0.02, 0.8)
	_odds_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_odds_dim.visible = false
	_odds_dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_show_odds(false))
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Hud.full(_fx)
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	add_child(_odds_dim)
	add_child(_odds)
	gui_input.connect(func(e: InputEvent):
		# (Touches arrive as mouse clicks too: Godot's emulate-mouse-from-touch.)
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_tap())


var _one_by_one := 0
var _one_by_one_coins := 0

## Shows the screen with `waiting` drops to open.
func open_screen(waiting: int, is_casket := false) -> void:
	casket = is_casket
	_plain_stage()
	_one_by_one = 0
	_one_by_one_coins = 0
	_offer = {}
	_offer_layout(false)
	_look.show_back = false
	_look.front_turn = 0.0
	_look.fit_weapon = false
	_look.hide_shield = false
	_look.steps = false
	_look.portrait = false
	_feat_mode = false
	_feat_queue.clear()
	_left = waiting
	visible = waiting > 0
	if visible:
		_ready_next()


## Bug-fix pass (Dec 1): Android Back with the odds panel open closes just the panel (it
## closed the whole Bone Drop screen).
func back() -> void:
	if visible and _odds.visible:
		_show_odds(false)
		return
	close()


func close() -> void:
	if not visible:
		return
	if _step == Step.OPENING:
		_finish()   # the prize was already given; show it before leaving
		return
	_land_all()
	_end_seal()
	_show_look(false)
	_haul_on = false
	_haul.clear()
	_look.show_back = false
	_look.front_turn = 0.0
	_look.fit_weapon = false
	_look.hide_shield = false
	_look.steps = false
	_look.portrait = false
	_odds.visible = false
	_odds_dim.visible = false
	_feat_mode = false
	_feat_queue.clear()
	_offer = {}
	_offer_layout(false)
	_calm()
	_dim.color.a = 0.0
	visible = false
	_chest.reset()   # (nothing of the opening is kept: the hand, the hero on its palm)
	closed.emit()


func _on_wear() -> void:
	var look: Array = _result.get("look", [])
	if look.size() < 2:
		return
	if not _offer.is_empty() and not _offer.get("owned", false):
		buy_look.emit(str(look[0]), str(look[1]))
		return
	wear.emit(str(_result.get("hero", "")), str(look[0]), str(look[1]))
	if _offer.get("legend", false):
		# (a Legend Vault look's button puts it on or takes it off: see Game._legend_wear)
		_offer.worn = not _offer.get("worn", false)
		_wear.text = "WEARING!" if _offer.worn else "TAKEN OFF"
	else:
		_wear.text = "WEARING!"
	_lock_wear(false)
	_wear.disabled = true
	Sfx.play("upgrade")


## A Feat's look gets the same big reveal as a lucky drop (version 116: it was a small
## toast only): the hero wearing it on the pedestal, its name, WEAR IT and NEXT.
func reveal_feats(list: Array) -> void:
	if list.is_empty():
		return
	_offer = {}
	_offer_layout(false)
	_land_all()   # (v719: an OPEN ALL shelf of winnings stayed under the Feat, its words pushed off the screen)
	_haul_on = false
	_haul.clear()
	_plain_stage()
	_feat_queue = list.duplicate()
	_feat_mode = true
	visible = true
	_set_purse(Game.coins)   # v216: the real coins, not the last screen's number
	_next_feat()


## The Bone Bazaar's look on show: the hero wearing it, its name and price, BUY and BACK.
## o: {name, kind, look, hero, preview, price, owned, afford}
var _save_bar: Hud.TileBar


const OUTFIT_TURN := 1.15
const WEAPON_TURN := -0.3


func show_offer(o: Dictionary) -> void:
	_offer = o
	_offer_layout(true)
	# Version 638 (12-critic review of 633: the OPEN ALL shelf of winnings stayed over every
	# Vault and Bazaar look opened after it, over its name and price): an offer starts clean.
	_land_all()
	_haul_on = false
	_haul.clear()
	_wear.modulate.a = 1.0   # (a vault moment left before its end hides the button: _vault_moment)
	_wear.scale = Vector2.ONE
	_feat_mode = false
	_feat_queue.clear()
	visible = true
	_result = {"kind": "look", "look": o.look, "hero": o.hero, "preview": o.preview, "tier": 3, "color": BAZAAR}
	_step = Step.OPEN
	_t = 0.0
	_shown_at = 0.0
	_await_reveal = false
	_flash = 0.0
	_pop = 0.0
	_set_purse(Game.coins)
	var legend: bool = o.get("legend", false)   # version 312: a Legend Vault look
	_head.text = "LEGEND VAULT" if legend else "BONE BAZAAR"
	_head.label_settings.font_color = Legends.GOLD if legend else BAZAAR
	_count.text = "%s  ·  every hero can wear it" % str(o.kind)
	_pity.text = ""
	# (v721: in the wide page's side column "THE BONE / EMPEROR" left a word alone; its words
	# are a size smaller there, two lines, not three)
	_rarity.label_settings.font_color = (Legends.GOLD if legend else BAZAAR).lightened(0.3)
	_offer_words()
	_odds.visible = false   # (v388: the Bone Drop's odds never stay open over a look on sale)
	_odds_dim.visible = false
	var slot := str(Legends.def(str(o.look[1])).get("slot", "")) if legend and o.look.size() >= 2 else ""
	# (Version 397: the Bone Emperor faces the camera, sitting on the throne.)
	var seated: bool = legend and o.look.size() >= 2 and str(o.look[1]) == "emperor"
	# Version 426 (re-review of v420, fix 9): a grand set faces you, turned three-quarters so
	# the mantle spreads behind the shoulder (from behind, the Starfall Mantle read as a cape
	# on nobody).
	_look.show_back = slot == "wings" and not seated
	_look.front_turn = 1.0 if slot == "grand" and not seated else 0.0
	_offer_room(slot)
	if not legend and o.look.size() >= 1 and str(o.look[0]) == "hold":
		# (v439, 12-critic review fix 9: a weapon for sale pointed straight at the camera,
		# a huge flat blade; the hero turns so it is seen side-on in their hand)
		_look.front_turn = WEAPON_TURN
	if not legend and o.look.size() >= 2 and str(o.look[0]) == "outfit":
		# (v454, review of 446 fix 8: an outfit's own shapes sit on the shoulders and back;
		# from the front Toxic read as a lime-painted hero. Turned well round, its tanks show.)
		_look.front_turn = OUTFIT_TURN
	_look.fit_weapon = not legend and o.look.size() >= 1 and str(o.look[0]) == "hold"
	_look.back_angle = 0.9 if slot == "grand" else HeroStage.BACK   # (v407: grand from three-quarters behind: the mantle spread, not a sliver)
	# (v407: the shield hid the look on sale; v439: a Bazaar outfit or hat too, where the
	# knight's shield stood right over the face and chest it was selling)
	_look.hide_shield = legend or (o.look.size() >= 1 and str(o.look[0]) != "hold")
	_look.steps = slot == "steps"
	_look.portrait = false
	# Version 606 (12-critic review of 598, fix 8): each look on sale in a place of its own,
	# the Vault's by price, the Bazaar's by what they are (MenuBackdrop), and the hero on a
	# pedestal that says the price (HeroStage.set_pedestal).
	_end_seal()
	var full := int(o.get("full", o.price))
	MenuBackdrop.of(self).set_look(offer_place(o, full, slot))
	_look.set_pedestal(("sky" if slot == "wings" else ("dais" if full >= THRONE_PRICE else ("gold" if full >= TREASURY_PRICE else ""))) if legend else "")
	if full > int(o.price) and not o.get("owned", false):
		# (round-2 review: no "% off" on coin looks; the shelf's pick says what it is)
		_count.text = "%s  ·  %s" % [str(o.kind), "look of the week" if o.get("legend", false) else "back-room pick"]
	_show_look(true)
	_clip.show_look(str(o.look[1]) if legend and o.look.size() >= 2 else "")
	_wear.visible = true
	_offer_buttons()
	_prize_plate(true)
	_action.text = "BACK"
	_action.modulate = Color(0.8, 0.76, 0.84)   # (v436: BUY is the big bright one, BACK steps back)
	_show_later(false)
	_odds_btn.visible = false
	Sfx.play("click")


## The look's name and words, for the page as it stands (wide or tall).
func _offer_words() -> void:
	var nm := str(_offer.get("name", "")).to_upper()
	_rarity.text = Hud.no_widow(nm) if _split_on else nm
	_prize.label_settings.font_size = 20 if _split_on else 22


## (v721: the wide stage shows the whole wingspan; the edges fade, so a little more round any look)
func _offer_room(slot: String) -> void:
	if _split_on:
		_look.min_half_w = 1.5 if slot == "wings" or slot == "pet" else 1.15


## (Dec 23 2026: a Fold closed while a look on sale was open kept the wide page, and its name,
## price and BUY ran off the narrow screen) The page follows the screen when its shape changes.
func _refit_offer() -> void:
	if not visible or _offer.is_empty() or _feat_mode:
		return
	var was := _split_on
	_offer_layout(true)
	if _split_on == was:
		return
	_offer_words()
	var look: Array = _offer.get("look", [])
	_offer_room(str(Legends.def(str(look[1])).get("slot", "")) if _offer.get("legend", false) and look.size() >= 2 else "")


func _offer_buttons() -> void:
	var owned: bool = _offer.get("owned", false)
	var afford: bool = _offer.get("afford", false)
	var legend: bool = _offer.get("legend", false)
	_wear.disabled = not owned and not afford
	_wear.text = ("TAKE IT OFF" if legend and _offer.get("worn", false) else "WEAR IT") if owned else (("BUY  %s" if afford else "%s") % Hud.thousands(int(_offer.price)))
	if legend and owned:
		# (v551, review of 539 fix 9: "every hero" was said twice, here and in the line under
		# the title; this line now says what to do)
		_prize.text = "Worn now, on every run." if _offer.get("worn", false) else "Yours for good. Tap WEAR IT."
	else:
		_prize.text = "Yours! Wear it from the Style screen." if owned else \
				("Buy it once, keep it for good." if afford else ("Every run earns coins." if int(_offer.price) > 0 else ""))   # (v439: the bar under it shows how far)
		# (v446, road to 9.5 rebuild 7: a Vault look you don't own yet says what it does, in
		# its own words, not filler; the bar under it still shows how far your coins have come)
		# (v454, review of 446 fix 8: and so does a Bazaar look)
		if not owned and str(_offer.get("text", "")) != "":
			_prize.text = str(_offer.text)
	_prize.label_settings.font_color = Color(0.7, 1, 0.7) if owned else (Color(0.9, 0.88, 0.95) if afford else Color(0.75, 0.7, 0.68))
	_save_bar.visible = not owned and not afford and int(_offer.price) > 0
	if _save_bar.visible:
		_save_bar.set_ratio(maxf(0.06, float(Game.coins) / float(int(_offer.price))))
		_save_bar.text = "%s / %s" % [Hud.thousands(Game.coins), Hud.thousands(int(_offer.price))]
	_lock_wear(not owned and not afford)


## Version 439 (12-critic review fix 9): a look you can't afford yet has a grey, locked
## price button with a padlock (the disabled green one still looked like a live BUY).
var _wear_off: StyleBox
var _wear_pad: Control


func _lock_wear(on: bool) -> void:
	if _wear_off == null:
		_wear_off = _wear.get_theme_stylebox("disabled")
		var g := PlateBox.make(Color(0.22, 0.22, 0.26), Color(0.09, 0.09, 0.11))
		_wear.set_meta("locked_box", g)
		_wear_pad = StyleScreen.Padlock.new()
		_wear_pad.custom_minimum_size = Vector2(46, 46)
		_wear_pad.size = Vector2(46, 46)
		_wear.add_child(_wear_pad)
	_wear.add_theme_stylebox_override("disabled", _wear.get_meta("locked_box") if on else _wear_off)
	_wear.add_theme_color_override("font_disabled_color", Color(0.66, 0.66, 0.72) if on else Color(0.8, 0.8, 0.85))
	_wear_pad.visible = on
	if on:
		# just left of the price, centred on the button's height
		var font: Font = _wear.get_theme_font("font")
		var fs := _wear.get_theme_font_size("font_size")
		var tw := font.get_string_size(_wear.text.strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var w := maxf(_wear.size.x, _wear.custom_minimum_size.x)
		var h := maxf(_wear.size.y, _wear.custom_minimum_size.y)
		_wear_pad.position = Vector2(w * 0.5 - tw * 0.5 - 58.0, h * 0.5 - 27.0)


## Version 606: where a look on sale stands. The Legend Vault by price (wings under the
## sky); the Bazaar by the look itself; anything else in the treasure cave.
const TREASURY_PRICE := 60000   # (fix 3, Dec 19: the Vault's prices came down; the same looks in each tier)
const THRONE_PRICE := 175000   # (repair 19i: Wyrm, Starfall, Emperor on the dais, as before the price cut)
const PLACE_OF := {"sunforged": "forge", "tidecaller": "sea", "abyssal": "sea", "nightbloom": "grove",
	"fireflies": "grove", "toxic": "plague", "plaguebone": "plague", "bubbles": "plague", "prism": "frost",
	"snowfall": "frost", "antlers": "bone", "phantom_horns": "bone", "bone_crown": "bone",
	"golden_souls": "vault", "gilded": "vault", "wisp": "teal", "spectral": "teal", "eclipse": "curse",
	"voidsteel": "curse"}

static func offer_place(o: Dictionary, full: int, slot: String) -> String:
	if o.get("legend", false):
		if slot == "wings":
			return "sky"
		return "throne" if full >= THRONE_PRICE else ("treasury" if full >= TREASURY_PRICE else "vault")
	var look: Array = o.get("look", [])
	return str(PLACE_OF.get(str(look[1]) if look.size() >= 2 else "", "cave"))


## Back to the treasure cave and the plain drum (the Bone Drops and feat reveals).
const PRIZE_W := 410.0

## Version 721 (12-critic review of 708, fix 3c: "wide Event and Legend Vault are a centred
## phone column; compose each wide screen as a stage plus a panel"): on a wide phone a look on
## sale stands on a big stage on the left, its name, words, price and buttons beside it.
const SPLIT_STAGE := 0.5
## (Dec 23 2026: the ring and the Crypt Raven's wing faded out at the stage's edge) On the wide
## page the picture runs on this share of the stage's width past each side of it.
const LOOK_PAST := 0.35
var _look_box: Control   # the stage's place on the wide page, the picture in it
var _split: HBoxContainer
var _side: VBoxContainer
var _split_on := false


## How wide the prize words may run: the column's middle, or the wide page's side.
func _prize_w() -> float:
	return clampf(_side_w() - 8.0, 240.0, PRIZE_W) if _split_on else PRIZE_W


func _side_w() -> float:
	return floorf((size.x - 40.0) * (1.0 - SPLIT_STAGE)) - 12.0


func _offer_layout(on: bool) -> void:
	on = on and Hud.is_wide(self)
	if on == _split_on:
		if on:
			_size_split()
		return
	_split_on = on
	var moving: Array[Control] = [_rarity, _prize, _save_bar.get_parent() as Control, _wear.get_parent() as Control, _action.get_parent() as Control]
	if on:
		if _split == null:
			_split = HBoxContainer.new()
			_split.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_split.alignment = BoxContainer.ALIGNMENT_CENTER
			_split.add_theme_constant_override("separation", 12)
			_side = VBoxContainer.new()
			_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_side.alignment = BoxContainer.ALIGNMENT_CENTER
			_side.add_theme_constant_override("separation", 14)
			_split.add_child(_side)
			# (the picture drawn at the stage's own tall shape: the hero as tall as it is)
			_look_box = Control.new()
			_look_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_look_box.resized.connect(_fit_look_box)
			_split.add_child(_look_box)
			_split.move_child(_look_box, 0)
			MenuBackdrop.of(self).show_off([_art, _look_box, _look], Vector2(0.5, 0.5), 0.8, 0.82)
		_col.add_child(_split)
		_col.move_child(_split, _look.get_index())
		_look.reparent(_look_box, false)
		for c in moving:
			c.reparent(_side, false)
		_look.custom_minimum_size = Vector2.ZERO
		_look_box.custom_minimum_size.y = LOOK_TALL
		_size_split()
		_look.min_half_w = 0.95
		_fit_look_box()
	else:
		var at := _split.get_index()
		_look.reparent(_col, false)
		_col.move_child(_look, at)
		at = _haul.get_index()
		for c in moving:
			c.reparent(_col, false)
			at += 1
			_col.move_child(c, at)
		_col.remove_child(_split)
		_look.seen_w = 0.0
		_clip.position = Vector2(4, 6)
		_look.custom_minimum_size = Vector2(440, LOOK_TALL)
		_prize.custom_minimum_size.x = PRIZE_W
		_save_bar.custom_minimum_size.x = 420.0
		_wear.custom_minimum_size.x = 340.0
		_look.min_half_w = 0.0
		_look.fit_to(Vector2(320, 320))

## The wide page's two halves, as wide as the screen is now.
func _size_split() -> void:
	var sw := _side_w()
	_side.custom_minimum_size.x = sw
	_look_box.custom_minimum_size.x = floorf((size.x - 40.0) * SPLIT_STAGE)
	_prize.custom_minimum_size.x = _prize_w()
	_save_bar.custom_minimum_size.x = minf(420.0, sw - 6.0)
	_wear.custom_minimum_size.x = minf(340.0, sw - 6.0)


## The wide page's picture, laid over its place and past both sides of it.
func _fit_look_box() -> void:
	var sz := _look_box.size
	if not _split_on or sz.x < 40.0 or sz.y < 40.0:
		return
	var past := roundf(sz.x * LOOK_PAST)
	_look.position = Vector2(-past, 0.0)
	_look.size = Vector2(sz.x + past * 2.0, sz.y)
	_look.seen_w = sz.x
	_look.fit_to(_look.size)
	_clip.position = Vector2(past + 4.0, 6.0)   # (its film stays in the stage's own corner)


## (v610) The dark plate under the words of a look on sale (false takes it off).
func _prize_plate(on: bool) -> void:
	if not on:
		_prize.remove_theme_stylebox_override("normal")
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.02, 0.05, 0.62)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 8.0
	_prize.add_theme_stylebox_override("normal", sb)


func _plain_stage() -> void:
	_prize_plate(false)
	MenuBackdrop.of(self).set_look("cave")
	if _look:
		_look.set_pedestal("")


## Bought: coins fly out of the purse, and BUY turns into WEAR IT.
func offer_bought(coins_left: int) -> void:
	_offer.owned = true
	# (v617, the copy pass: a bought look still said "25% off today")
	_count.text = "%s  ·  every hero can wear it" % str(_offer.get("kind", "Look"))
	var legend: bool = _offer.get("legend", false)
	if legend:
		_offer.worn = false   # (v469: WEAR IT ends the moment; Game._legend_buy no longer wears it)
		if LegendUnlock.wants(int(_offer.get("full", _offer.get("price", 0)))) and _offer.look.size() >= 2:
			_gate_moment(coins_left)   # (v690: the six dearest open in 3D)
		else:
			_seal_moment(coins_left)
		return
	_set_purse(coins_left)
	_offer_buttons()
	_unlocked(legend)


func _unlocked(legend: bool, gated := false) -> void:
	_head.text = "UNLOCKED!" if legend else "YOURS!"
	_flash = 1.0 if legend else 0.8
	_pop = 1.0
	_white_flash(0.2 if gated else (0.6 if legend else 0.4), 0.35 if legend else 0.4)   # (v690: soft after the gate) (v551: was 0.85 for 0.9 s on a Vault look: a milky veil hid the prize for half the moment)
	var show := 0.0
	if _offer.look.size() >= 2:
		if legend and gated:
			_look.reveal(str(_offer.look[0]), false, false)   # (v690: the gate's walk-out was the show) (v711: no spin; it ended on the face)
		elif legend:
			# Version 629 (12-critic review of 609, fix 5): a Vault look's first wearing is a
			# show that grows with its price (HeroStage.first_wear): it rises into the light,
			# a gold ring runs up the hero, the dais skulls light one by one.
			var full := int(_offer.get("full", _offer.get("price", 0)))
			show = _look.first_wear(0 if full < TREASURY_PRICE else (1 if full < THRONE_PRICE else 2), str(_offer.look[0]))
		else:
			_look.reveal(str(_offer.look[0]))
	Sfx.play("victory", 0.8)
	if Game.vibration:
		Input.vibrate_handheld(60 if not legend else 140)
	if legend:
		_vault_moment(show, not gated)


## Version 606 (12-critic review of 598, fix 8: "the unlock has no build-up: UNLOCKED!, the
## name and Yours for good are on screen from the first frame; the purse reads 200,000 from
## the first frame to the last"): a Vault look comes sealed. The name and words go, the hero
## goes dim behind a gold seal on crossed chains, and coins pour out of the purse into it
## while the purse counts down; it cracks and shakes as the last coins go in, then bursts,
## and only then the hero, UNLOCKED! and the name. The dearer the look, the longer it holds.
var _seal: _VaultSeal
var _seal_tw: Tween
## (773 bug sweep: BACK during a Vault unlock, then a look you can't afford: the unlock's
## WEAR IT step still ran, and the grey locked price button turned live green) the vault
## moment's own steps, ended with the seal's when another look opens or the screen closes
var _moment_tw: Tween

func _seal_moment(coins_left: int) -> void:
	var from := _purse_shown
	var full := int(_offer.get("full", _offer.get("price", 0)))
	var hold := 1.0 if full < TREASURY_PRICE else (1.35 if full < THRONE_PRICE else 1.8)
	_end_seal()
	_wear.disabled = true
	_wear.modulate.a = 0.0
	_action.disabled = true
	_save_bar.visible = false
	_head.text = "BREAKING THE SEAL"
	_count.modulate.a = 0.0   # (v646, the phone-shape check: the seal's chains ran through the line under the title)
	_rarity.modulate.a = 0.0
	_prize.modulate.a = 0.0
	_look.modulate = Color(0.4, 0.38, 0.45)
	_seal = _VaultSeal.new()
	Hud.full(_seal)
	add_child(_seal)
	move_child(_seal, get_child_count() - 1)
	var lr := (_look_box as Control if _split_on else _look as Control).get_global_rect()
	_seal.centre = lr.get_center() - get_global_rect().position + Vector2(0, lr.size.y * 0.04)
	_seal.radius = minf(lr.size.x, lr.size.y) * 0.3
	_seal.purse_at = _purse_icon.get_global_rect().get_center() - get_global_rect().position
	var n := 14 if hold < 1.3 else (20 if hold < 1.7 else 26)
	for i in n:
		_seal.throw_coin(0.2 + hold * float(i) / n)
	Sfx.play("chest_rattle", 0.7, 0.9)
	var tw := create_tween()
	_seal_tw = tw
	tw.tween_property(_seal, "appear", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var drain := func(k: float) -> void:
		var shown := roundi(lerpf(from, coins_left, k))
		if shown != _purse_shown:
			_purse_shown = shown
			_purse_label.text = Hud.thousands(shown)
		if _seal == null:
			return
		_seal.cracks = k
		_seal.shake = k * k
		var tick := int(k * n)
		if tick > _ticks:
			_ticks = tick
			Sfx.play("chest_tick" if Sfx.has("chest_tick") else "coin", 0.45, 0.9 + 0.5 * k)
	tw.tween_method(drain, 0.0, 1.0, hold).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_set_purse(coins_left)
		if _seal == null:
			return
		_seal.broken = 0.0
		Sfx.play("chest_snap" if Sfx.has("chest_snap") else "boom", 1.0)
		Sfx.play("boom", 0.5)
		_look.modulate = Color.WHITE
		_action.disabled = false
		_offer_buttons()   # (WEAR IT, and "Yours for good" under the name)
		_prize.modulate.a = 0.0
		_unlocked(true)
		_rarity.pivot_offset = _rarity.size * 0.5
		_rarity.scale = Vector2(1.35, 1.35)
		var nt := create_tween()
		nt.tween_interval(0.15)
		nt.tween_property(_rarity, "modulate:a", 1.0, 0.2)
		nt.parallel().tween_property(_rarity, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		nt.tween_property(_prize, "modulate:a", 1.0, 0.3))
	tw.tween_property(_seal, "broken", 1.0, 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if _seal != null and is_instance_valid(_seal):
			_seal.queue_free()
		_seal = null)
	_ticks = 0


## Version 690 (12-critic review of 686, fix 1: "a 3D unlock for the top six: chains snap,
## the gate lifts, the hero walks out wearing it"): the six dearest looks open in a place of
## their own over the whole screen (LegendUnlock); the purse is paid under it, and its end
## lands on this page with the look on show and WEAR IT on its way.
var _gate: LegendUnlock

func _gate_moment(coins_left: int) -> void:
	_end_seal()
	_end_gate()
	_wear.disabled = true
	_wear.modulate.a = 0.0
	_action.disabled = true
	_save_bar.visible = false
	_head.text = "UNLOCKED!"
	_set_purse(coins_left)
	_offer_buttons()
	_action.disabled = true
	_wear.disabled = true
	_wear.modulate.a = 0.0
	_gate = LegendUnlock.new()
	_gate.def = _offer.get("preview", {})
	_gate.legend_id = str(_offer.look[1])
	_gate.price = int(_offer.get("price", 0))
	add_child(_gate)
	move_child(_gate, get_child_count() - 1)
	_gate.finished.connect(func() -> void:
		_gate = null
		if not is_visible_in_tree():
			return
		_action.disabled = false
		_unlocked(true, true))


func _end_gate() -> void:
	if _gate != null and is_instance_valid(_gate):
		_gate.queue_free()
	_gate = null


func _end_seal() -> void:
	if _seal_tw != null and _seal_tw.is_valid():
		_seal_tw.kill()
	_seal_tw = null
	if _moment_tw != null and _moment_tw.is_valid():
		_moment_tw.kill()
	_moment_tw = null
	if _seal != null and is_instance_valid(_seal):
		_seal.queue_free()
	_seal = null
	_rarity.modulate.a = 1.0
	_rarity.scale = Vector2.ONE
	_prize.modulate.a = 1.0
	_look.modulate = Color.WHITE
	_action.disabled = false


## Version 469 (review of 456, fix 10, "a vault unlock moment ending on WEAR IT"): a Legend
## Vault look bought for a fortune got the same 0.4 s flash and still "YOURS!" screen as a
## 1,100-coin Bazaar outfit, its big green button TAKE IT OFF. Now: a long white burst, a ring
## of gold light racing out from the pedestal, a second chime as the hero turns to show it,
## and only then WEAR IT pops up, big and green.
func _vault_moment(show := 0.0, rings := true) -> void:   # (v629: `show`, how long the first-wear show runs; WEAR IT waits for its end)
	_wear.disabled = true
	_wear.modulate.a = 0.0
	# (v711: not after the gate: the critics saw "gold rings sit over the hero's face")
	if rings:
		var ring := _VaultRing.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Hud.full(ring)
		add_child(ring)
		move_child(ring, get_child_count() - 1)
		ring.centre = _look.get_global_rect().get_center() - get_global_rect().position if _look else size * 0.4
		var tw := create_tween()
		tw.tween_property(ring, "t", 1.0, 1.7).set_ease(Tween.EASE_OUT)   # (v629 lab: stretched over the show, its rays hid the rise)
		tw.tween_callback(ring.queue_free)
	var later := create_tween()
	_moment_tw = later
	later.tween_interval(maxf(0.9, show - 1.0))
	later.tween_callback(func() -> void:
		Sfx.play("upgrade", 0.9)
		_white_flash(0.2, 0.2))
	later.tween_interval(0.7)
	later.tween_callback(func() -> void:
		_wear.disabled = false
		_wear.pivot_offset = _wear.size * 0.5
		_wear.scale = Vector2(0.6, 0.6))
	later.tween_property(_wear, "modulate:a", 1.0, 0.15)
	later.parallel().tween_property(_wear, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The gold rings racing out from the pedestal in the vault moment.
class _VaultRing extends Control:
	var centre := Vector2.ZERO
	var t := 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw() -> void:
		var far := size.length() * 0.6
		# Version 492 (review of 489, fix 3, "a 1M-coin buy looks like browsing"): the crypt
		# goes dark round a pool of light on the hero, and gold rays turn behind them, under
		# the rings racing out; then it all lifts.
		var dark := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.75, 1.0, t))
		if dark > 0.0:
			var pool := 230.0 + 40.0 * t
			var steps := 14
			for i in steps:
				var r0 := pool + i * (far * 1.4 / steps)
				var w := far * 1.4 / steps + 2.0
				var a := dark * 0.78 * minf(1.0, float(i + 1) / 4.0)
				draw_arc(centre, r0 + w * 0.5, 0.0, TAU, 96, Color(0.02, 0.01, 0.04, a), w, true)
			var rays := 14
			for i in rays:
				var ang := TAU * float(i) / rays + t * 0.9
				var inner := 150.0
				var outer := inner + 260.0 + 220.0 * t
				var half := 0.07
				var pts := PackedVector2Array([
					centre + Vector2.from_angle(ang - half) * inner, centre + Vector2.from_angle(ang - half * 1.8) * outer,
					centre + Vector2.from_angle(ang + half * 1.8) * outer, centre + Vector2.from_angle(ang + half) * inner])
				draw_colored_polygon(pts, Color(1.0, 0.82, 0.35, 0.22 * dark))
		for k in 3:
			var u := clampf(t * 1.25 - k * 0.12, 0.0, 1.0)
			if u <= 0.0:
				continue
			var a := (1.0 - u) * 0.9
			draw_arc(centre, 40.0 + far * u, 0.0, TAU, 96, Color(1.0, 0.84, 0.4, a), 18.0 * (1.0 - u) + 3.0, true)
		# (v551, review of 539 fix 9: this burst was a see-through white bubble over the prize
		# for most of the moment; now a quick flash that is gone within a fifth of it)
		var burst := 1.0 - smoothstep(0.0, 0.18, t)
		if burst > 0.0:
			draw_circle(centre, 160.0 * burst, Color(1.0, 0.95, 0.8, burst * 0.5))


## Version 606 (12-critic review of 598, fix 8: "the unlock has no build-up: UNLOCKED!, the
## name and Yours for good are on screen at the first frame, and the purse reads 200,000
## from first frame to last"): the Vault's seal over the hero. Coins stream out of the purse
## into it while the purse counts down; it cracks, shakes and bursts, and only then does
## the hero step out with the name. A dearer look holds the seal longer.
class _VaultSeal extends Control:
	var centre := Vector2.ZERO
	var radius := 150.0
	var purse_at := Vector2.ZERO
	var cracks := 0.0      # 0 whole .. 1 about to burst
	var broken := -1.0     # -1 whole; 0..1 the shards flying out
	var shake := 0.0
	var appear := 0.0      # 0..1 it drops in
	var coins: Array[Dictionary] = []
	var _t := 0.0
	var _seed := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_seed = randi()

	func _process(delta: float) -> void:
		_t += delta
		for i in range(coins.size() - 1, -1, -1):
			var c: Dictionary = coins[i]
			c.t += delta
			if c.t >= c.dur:
				coins.remove_at(i)
		queue_redraw()

	func throw_coin(delay: float) -> void:
		coins.append({"t": -delay, "dur": 0.42, "lift": randf_range(60.0, 150.0), "x": randf_range(-40.0, 40.0)})

	func _draw() -> void:
		var gold := Color(1.0, 0.8, 0.3)
		var deep := Color(0.42, 0.22, 0.05)
		var c := centre + Vector2(sin(_t * 61.0), cos(_t * 47.0)) * 7.0 * shake
		# coins streaming from the purse up into the seal
		for k: Dictionary in coins:
			if k.t < 0.0:
				continue
			var f: float = k.t / k.dur
			var mid := purse_at.lerp(c, 0.5) + Vector2(k.x, -k.lift)
			var p := purse_at.lerp(mid, f).lerp(mid.lerp(c, f), f)
			var sx := absf(cos(k.t * 14.0))
			draw_set_transform(p, 0.0, Vector2(maxf(0.25, sx), 1.0) * lerpf(1.0, 0.6, f))
			Hud.draw_coin(self, Vector2.ZERO, 18.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if broken >= 0.0:
			_draw_shards(c, gold, deep)
			return
		var s := ease(appear, 0.4) * (1.0 + 0.05 * cracks * sin(_t * 30.0))
		var r := radius * s
		if r < 2.0:
			return
		# the dark veil round it, so the seal is the one bright thing
		draw_circle(c, r * 1.9, Color(0.02, 0.01, 0.04, 0.45 * appear))
		# chains crossed behind it, out to the screen's edges
		for ang: float in [PI * 0.25, PI * 0.75]:
			var dir := Vector2.from_angle(ang)
			var n := 16
			for i in range(-n, n + 1):
				var p := c + dir * (i * r * 0.2)
				if i % 2 == 0:
					draw_set_transform(p, ang, Vector2.ONE)
					draw_rect(Rect2(-r * 0.12, -r * 0.055, r * 0.24, r * 0.11), Color(0.08, 0.06, 0.07), false, r * 0.03)
					draw_rect(Rect2(-r * 0.1, -r * 0.04, r * 0.2, r * 0.08), Color(0.62, 0.55, 0.5), false, r * 0.018)
				else:
					draw_set_transform(p, ang, Vector2.ONE)
					draw_rect(Rect2(-r * 0.12, -r * 0.014, r * 0.24, r * 0.028), Color(0.62, 0.55, 0.5))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# the seal: a gold disc with a raised rim, a ring of studs and the crowned skull
		draw_circle(c, r * 1.04, Color(0.05, 0.03, 0.02))
		draw_circle(c, r, deep)
		draw_circle(c, r * 0.93, gold)
		draw_circle(c, r * 0.8, gold.darkened(0.22))
		draw_arc(c, r * 0.8, 0.0, TAU, 64, deep, r * 0.035, true)
		for i in 16:
			draw_circle(c + Vector2.from_angle(TAU * i / 16.0) * r * 0.865, r * 0.035, gold.lightened(0.35))
		_skull(c + Vector2(0, r * 0.06), r * 0.42, deep)
		# a glint sweeping over it
		var g := fmod(_t * 0.7, 1.6) - 0.3
		if g > 0.0 and g < 1.0:
			var gx := lerpf(-r, r, g)
			draw_line(c + Vector2(gx - r * 0.3, -r * 0.7), c + Vector2(gx + r * 0.1, r * 0.7), Color(1, 1, 0.9, 0.35), r * 0.12, true)
		# cracks, growing out from the middle as coins pour in
		if cracks > 0.0:
			var rng := RandomNumberGenerator.new()
			rng.seed = _seed
			for i in 7:
				var a := TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
				var p := c
				var steps := 5
				var reach := r * 0.95 * clampf(cracks * 1.3 - i * 0.06, 0.0, 1.0)
				for j in steps:
					var q := c + Vector2.from_angle(a + rng.randf_range(-0.35, 0.35)) * reach * float(j + 1) / steps
					draw_line(p, q, Color(0.1, 0.03, 0.0), r * 0.05, true)
					draw_line(p, q, Color(1.0, 0.95, 0.7, 0.9 * cracks), r * 0.018, true)
					p = q
			# light leaking through
			draw_circle(c, r * 0.3 * cracks, Color(1.0, 0.95, 0.75, 0.35 * cracks))

	func _skull(at: Vector2, s: float, ink: Color) -> void:
		# a crowned skull, in the seal's deep gold
		draw_circle(at + Vector2(0, -s * 0.15), s * 0.55, ink)
		draw_rect(Rect2(at.x - s * 0.32, at.y + s * 0.15, s * 0.64, s * 0.38), ink)
		for side in [-1.0, 1.0]:
			draw_circle(at + Vector2(side * s * 0.22, -s * 0.12), s * 0.15, Color(1.0, 0.86, 0.45))
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, s * 0.05), at + Vector2(-s * 0.08, s * 0.2), at + Vector2(s * 0.08, s * 0.2)]), Color(1.0, 0.86, 0.45))
		for i in 4:
			draw_line(at + Vector2(-s * 0.22 + i * s * 0.147, s * 0.3), at + Vector2(-s * 0.22 + i * s * 0.147, s * 0.5), Color(1.0, 0.86, 0.45), s * 0.05)
		var crown := PackedVector2Array([at + Vector2(-s * 0.45, -s * 0.62), at + Vector2(-s * 0.5, -s * 1.0),
				at + Vector2(-s * 0.22, -s * 0.8), at + Vector2(0, -s * 1.12), at + Vector2(s * 0.22, -s * 0.8),
				at + Vector2(s * 0.5, -s * 1.0), at + Vector2(s * 0.45, -s * 0.62)])
		draw_colored_polygon(crown, ink)

	func _draw_shards(c: Vector2, gold: Color, deep: Color) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = _seed + 7
		var k := ease(broken, 0.5)
		var fade := 1.0 - smoothstep(0.55, 1.0, broken)
		for i in 14:
			var a := TAU * i / 14.0 + rng.randf_range(-0.2, 0.2)
			var dist := radius * (0.3 + 2.6 * k * rng.randf_range(0.7, 1.3))
			var p := c + Vector2.from_angle(a) * dist + Vector2(0, 260.0 * broken * broken)
			var sz := radius * rng.randf_range(0.22, 0.36) * (1.0 - 0.4 * k)
			var spin := a + broken * rng.randf_range(-8.0, 8.0)
			var pts := PackedVector2Array()
			for j in 3:
				pts.append(p + Vector2.from_angle(spin + TAU * j / 3.0 + rng.randf_range(-0.4, 0.4)) * sz)
			draw_colored_polygon(pts, Color(gold.darkened(0.1 * (i % 3)), fade))
			pts.append(pts[0])
			draw_polyline(pts, Color(deep, fade), 3.0, true)
		# the burst of light the seal held
		var b := 1.0 - smoothstep(0.0, 0.45, broken)
		if b > 0.0:
			draw_circle(c, radius * (0.6 + 1.6 * k), Color(1.0, 0.95, 0.8, 0.55 * b))


func _next_feat() -> void:
	var f: Dictionary = _feat_queue.pop_front()
	_result = {"kind": "look", "look": f.look, "hero": f.hero, "preview": f.preview, "tier": 4, "color": Color(0.5, 0.95, 1.0)}
	_step = Step.OPEN
	_t = 0.0
	_shown_at = 0.0
	_await_reveal = false
	_flash = 1.0
	_pop = 1.0
	_head.text = str(f.get("head", "FEAT COMPLETE"))   # (a light event's own outfit: its name)
	_head.label_settings.font_color = Color(0.5, 0.95, 1.0)
	_count.text = str(f.text)
	_pity.text = ""
	_rarity.text = str(f.name).to_upper()
	_rarity.label_settings.font_color = Hud.GOLD
	_prize.text = "%s\nWear it now, or later in Style." % str(f.get("won", "NEW LOOK: %s" % str(f.label)))   # (v709, review of 708 critic L: three lines, "STYLE." alone on the last)
	_prize.label_settings.font_color = Color(0.75, 0.97, 1.0)
	_prize.label_settings.font_size = 22
	_odds.visible = false
	_odds_dim.visible = false
	_look.show_back = false
	_look.front_turn = 0.0
	_look.fit_weapon = false
	_look.hide_shield = false
	_look.steps = false
	_show_look(true)
	_wear.visible = true
	_wear.disabled = false
	_wear.text = "WEAR IT"
	_action.text = "NEXT" if not _feat_queue.is_empty() else "DONE"
	_action.modulate = Color.WHITE
	_save_bar.visible = false
	_show_later(false)
	_odds_btn.visible = false
	Sfx.play("victory", 0.8)
	if Game.vibration:
		Input.vibrate_handheld(60)


## LATER fades out instead of leaving the layout (version 121: hiding it made the whole
## column drop 30 px the moment you tapped open).
func _show_later(on: bool) -> void:
	_later.modulate.a = 1.0 if on else 0.0
	_later.disabled = not on
	_later.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	# (v563: OPEN ALL only before a drop opens, with two or more waiting, never a casket or offer)
	var all_on := on and _step == Step.CLOSED and _left >= 2 and not casket and _offer.is_empty() and not _feat_mode
	_all.visible = all_on
	if all_on:
		_all.text = "OPEN ALL %d" % _left
	_all.disabled = not all_on


## Version 563: opens every waiting drop. Each one's coins and finds are given as it is
## opened (the opener does that); the best of them is then opened on screen in the normal way,
## its rarity's full moment, with the others summed up under its prize.
func _open_all() -> void:
	if _step != Step.CLOSED or _left < 2 or not opener.is_valid():
		return
	var all: Array = []
	while _left > 0:
		var r: Dictionary = opener.call()
		if r.is_empty():
			break
		all.append(r)
		_left -= 1
	if all.is_empty():
		return
	var best: Dictionary = all[0]
	for r: Dictionary in all:
		var rank := int(r.get("tier", 0)) + (10 if r.get("kind", "") == "look" else 0)
		var brank := int(best.get("tier", 0)) + (10 if best.get("kind", "") == "look" else 0)
		if rank > brank:
			best = r
	var coins := 0
	var looks := 0
	var extras := 0
	var extra_names := {}
	var total := 0
	var reel: Array = []
	for r: Dictionary in all:
		total += int(r.get("coins", 0))
		if str(r.get("kind", "")) == "look" and r.has("preview"):
			if is_same(r, best):
				reel.push_front(r)
			else:
				reel.append(r)
		if is_same(r, best):
			continue
		coins += int(r.get("coins", 0))
		match str(r.get("kind", "")):
			"look": looks += 1
			"coins": pass
			_:
				extras += 1
				# Version 601 (12-critic review of 598, fix 3: "'2 more prizes' never says what
				# they are"): each extra prize by its own name (LUCKY START, FREE ARMORY UPGRADE).
				var nm := str(r.get("text", "")).split("\n")[0].capitalize()
				extra_names[nm] = int(extra_names.get(nm, 0)) + 1
	# Version 589 (12-critic review of 582, fix 2: "OPEN ALL never moves the purse, and hides 11
	# looks"): the purse starts from what you had before the drops, and every coin they held
	# flies into it at the reveal, whatever the best prize was. Every new look is shown in turn
	# on the hero (a reel, WEAR IT wears the one on show), and the summary is two short lines.
	if total > 0:
		_set_purse(maxi(0, Game.coins - total))
	var out := best.duplicate()
	var line_a := "%d drops opened" % all.size()
	var line_b: Array[String] = []
	if str(best.get("kind", "")) == "coins":
		out.coins = int(best.get("coins", 0)) + coins
		out.text = "+%s COINS" % Hud.thousands(int(out.coins))
	else:
		if coins > 0:
			line_a += "  ·  +%s\u00a0coins" % Hud.thousands(coins)
			out.batch_coins = coins
		if str(best.get("kind", "")) == "look":
			out.text = str(out.text).split("\n")[0]
	if reel.size() >= 2:
		out.reel = reel
		if str(best.get("kind", "")) == "look":
			# (the count is in "NEW LOOK 1 of 11", so the summary stays one line under it)
			out.text = "%s  ·  1 of %d" % [str(out.text).trim_prefix("NEW LOOK: "), reel.size()]
		else:
			line_b.append("%d\u00a0new\u00a0looks" % reel.size())
	elif looks > 0:
		line_b.append("%d more new look%s" % [looks, "" if looks == 1 else "s"])
	if extras > 0:
		for nm: String in extra_names:
			var n := int(extra_names[nm])
			line_b.append((nm if n == 1 else "%s x%d" % [nm, n]).replace(" ", "\u00a0"))   # (v628: a prize's words stay on one line)
	if str(best.get("kind", "")) == "look" and not line_b.is_empty():
		# (Version 664, re-review of 662: "the Bone Drop reveal caption runs 4 lines": with a
		# reel of looks the other prizes wait for the haul at the end, which lists them all)
		if reel.size() < 2:
			line_a += "  ·  " + "  ·  ".join(line_b)
		line_b.clear()
	out.text = str(out.text) + "\n" + line_a + ("\n" + "  ·  ".join(line_b) if not line_b.is_empty() else "")
	# (v628: everything won, for the shelf OPEN ALL ends on: the coins in one heap, each new
	# look by itself, best first, and the other prizes counted)
	var haul: Array = []
	var total_all := 0
	for r: Dictionary in all:
		total_all += int(r.get("coins", 0))
	if total_all > 0:
		haul.append({"kind": "coins", "n": total_all, "color": Hud.GOLD})
	var looks_won := all.filter(func(r: Dictionary) -> bool: return str(r.get("kind", "")) == "look")
	looks_won.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("tier", 0)) > int(b.get("tier", 0)))
	# (v652, review of 633 fix 4: "the same Knight in different glows" stands as one fanned
	# group, its count and kind under it, not a row of lookalikes)
	var groups := {}
	for r: Dictionary in looks_won:
		var lk: Array = r.get("look", [])
		var gk := "%s:%s" % [str(r.get("hero", "")), str(lk[0]) if lk.size() >= 1 else ""]
		if groups.has(gk):
			var g: Dictionary = groups[gk]
			g.n = int(g.n) + 1
			(g.more as Array).append(lk)
			continue
		var e := {"kind": "look", "hero": r.get("hero", ""), "look": lk, "color": r.get("color", Color.WHITE), "n": 1, "more": []}
		groups[gk] = e
		haul.append(e)
	var counted := {}
	for r: Dictionary in all:
		var k := str(r.get("kind", ""))
		if k == "coins" or k == "look":
			continue
		if not counted.has(k):
			counted[k] = {"kind": k, "n": 0, "color": r.get("color", Color.WHITE), "name": str(r.get("text", "")).split("\n")[0].capitalize()}
			haul.append(counted[k])
		counted[k].n = int(counted[k].n) + 1
	var parts: Array[String] = []
	if total_all > 0:
		parts.append("+%s coins" % Hud.thousands(total_all))
	if not looks_won.is_empty():
		parts.append("%d new look%s" % [looks_won.size(), "" if looks_won.size() == 1 else "s"])
	for k: String in counted:
		var n := int(counted[k].n)
		parts.append(str(counted[k].name) if n == 1 else "%s x%d" % [counted[k].name, n])
	out.haul = haul
	var kept: Array[String] = []
	for p: String in parts:
		kept.append(p.replace(" ", "\u00a0"))
	out.haul_text = "%d drops opened\n%s" % [all.size(), "  ·  ".join(kept)]
	out.haul_head = "%d drops opened" % all.size()
	out.haul_parts = kept
	_begin_open(out)


## `parts` joined by dots into lines no wider than `room` at size `fs`: each line holds whole
## parts, so no line ends on a dot (version 661).
static func pack_parts(parts: Array, font: Font, fs: int, room: float) -> String:
	var lines: Array[String] = []
	var line := ""
	for p in parts:
		var t := str(p)
		var joined := t if line == "" else line + "  ·  " + t
		if line != "" and font.get_string_size(joined, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			lines.append(line)
			line = t
		else:
			line = joined
	if line != "":
		lines.append(line)
	return "\n".join(lines)


func _begin_open(r: Dictionary) -> void:
	_result = r
	_step = Step.OPENING
	_t = 0.0
	_plan(int(_result.get("tier", 0)))
	var won: Array = _result.get("look", [])
	_chest.begin(int(_result.get("tier", 0)), str(_result.get("kind", "coins")), _result.get("preview", {}),
			str(won[0]) if won.size() >= 1 else "")
	_show_later(false)
	_action.text = "OPENING"
	_action.modulate = Color(0.65, 0.65, 0.7)
	_prize.text = ""
	Sfx.play("click")
	_sound("chest_rattle", 0.9)


func _show_look(on: bool) -> void:
	_clip.show_look("")   # (a Vault page sets its film after this)
	_look.visible = on
	_art.visible = not on
	_chest.visible = not on
	_look.set_active(on)
	if on:
		# (fix 5 of the Jan 1 2027 review) an outfit found in the chest: the hero up close in it
		_look.portrait = (_result.get("look", []) as Array).size() >= 2 and str(_result.look[0]) == "outfit"
		_look.show_hero(_result.preview, false)
		# Version 131: the new look is shown off (a spin, the camera in close on it, the
		# glow flaring), so a glow or a small hat can't go unnoticed.
		var look: Array = _result.get("look", [])
		if look.size() >= 2:
			_look.reveal(str(look[0]))


func _ready_next() -> void:
	_shown_at = 0.0
	_land_all()
	_set_purse(Game.coins)
	_show_look(false)
	_haul_on = false
	_haul.clear()
	_wear.visible = false
	_odds_btn.visible = true
	_head.label_settings.font_color = Color(1, 0.85, 0.55)
	_calm()
	_chest.style = style
	if style > 0:
		_chest_full()
	else:
		_chest_small()
	_chest.casket_look(casket)
	_chest.reset()
	_chest.check()
	_step = Step.CLOSED
	_t = 0.0
	_result = {}
	_shown_tier = 0
	_pop = 0.0
	_head.text = Events.word("casket").to_upper() if casket else "BONE DROP"
	_count.text = "%d waiting" % _left if _left > 1 else (("Won in " + str(Events.pick("the Blood Moon", "Frostfall", "Lantern Night"))) if casket else "Earned by brave runs")
	if casket:
		_head.label_settings.font_color = Events.pick(Color(1.0, 0.42, 0.36), Color(0.6, 0.88, 1.0), Color(1.0, 0.74, 0.34))
		_odds_btn.visible = false
	_rarity.text = ""
	_prize.text = ""   # (the button under it says TAP TO OPEN)
	_prize.label_settings.font_color = Color(0.8, 0.78, 0.85)
	_prize.label_settings.font_size = 22
	_action.text = "TAP TO OPEN"
	_action.modulate = Color.WHITE
	_save_bar.visible = false
	_show_later(true)
	_update_pity()
	_art.queue_redraw()


func _show_odds(on: bool) -> void:
	_odds.visible = on
	_odds_dim.visible = on
	if on:
		var cfg := Game._load_save()
		_odds_text.text = Drops.odds_notes(cfg)
		for c in _odds_grid.get_children():
			_odds_grid.remove_child(c)
			c.queue_free()
		for h in ["KIND", "CHANCE", "COINS", "NEW LOOK"]:
			_odds_grid.add_child(Hud.label(h, 14, Color(0.6, 0.56, 0.68), HORIZONTAL_ALIGNMENT_LEFT if h == "KIND" else HORIZONTAL_ALIGNMENT_RIGHT))
		for r: Dictionary in Drops.odds_rows(cfg):
			var col: Color = r.color
			var name_l := Hud.label(str(r.name), 19, col, HORIZONTAL_ALIGNMENT_LEFT)
			name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_odds_grid.add_child(name_l)
			_odds_grid.add_child(Hud.label("%d%%" % int(r.chance), 19, Color(0.92, 0.9, 0.96), HORIZONTAL_ALIGNMENT_RIGHT))
			_odds_grid.add_child(Hud.label(str(r.coins), 19, Hud.GOLD, HORIZONTAL_ALIGNMENT_RIGHT))
			_odds_grid.add_child(Hud.label("%d%%" % int(r.look) if int(r.look) >= 0 else "-", 19, col.lightened(0.2) if int(r.look) >= 0 else Color(0.45, 0.42, 0.5), HORIZONTAL_ALIGNMENT_RIGHT))
		for c: Label in _odds_grid.get_children():
			c.autowrap_mode = TextServer.AUTOWRAP_OFF   # one line each, so the columns line up
		var vw := get_viewport_rect().size.x
		_odds_text.custom_minimum_size.x = minf(440.0, vw - 76.0)
		_odds.reset_size()
		_odds.position = (get_viewport_rect().size - _odds.size) * 0.5
		_place_odds.call_deferred()
	Sfx.play("click")


## The table's labels only know their size once laid out: size and centre the panel again
## a frame later, or it keeps the tall size it had while they were still wrapping.
func _place_odds() -> void:
	await get_tree().process_frame
	if not _odds.visible:
		return
	_odds.size = Vector2.ZERO
	_odds.reset_size()
	_odds.position = (get_viewport_rect().size - _odds.size) * 0.5


func _update_pity() -> void:
	_pity.text = "" if casket else Drops.pity_text(Game._load_save())


func _tap() -> void:
	if _odds.visible:
		_show_odds(false)
		return
	match _step:
		Step.CLOSED:
			_result = opener.call() if opener.is_valid() else {}
			if _result.is_empty():
				visible = false
				closed.emit()
				return
			_left -= 1
			_result = _fold_commons(_result)
			_begin_open(_result)
		Step.OPENING:
			if _t > 0.2:
				_finish()   # a second tap skips to the prize
		Step.OPEN:
			if _t < 0.35 or _await_reveal or _t < _shown_at + 0.35:
				return   # a quick double tap shouldn't open the next one by mistake
			if not _offer.is_empty():
				close()
				return
			if _reel_i < (_result.get("reel", []) as Array).size() - 1:
				_reel_step()   # (v601: a tap shows the next new look)
				return
			if _result.has("haul") and not _haul_on:
				_show_haul()   # (v628: OPEN ALL ends on the shelf of everything won)
				return
			if _feat_mode:
				if not _feat_queue.is_empty():
					_next_feat()
				else:
					_feat_mode = false
					close()
				return
			if _left > 0:
				_ready_next()
				if _staged:
					_chest.arrive()   # the next one drops onto the plinth
			else:
				close()


## v589: OPEN ALL's look reel. Each new look takes a turn on the hero, 1.8 s each, with its
## name and count on the first line; WEAR IT wears the one on show.
var _reel_i := 0
var _reel_t := 0.0

func _tick_reel(delta: float) -> void:
	var reel: Array = _result.get("reel", [])
	var held := _staged and _chest.holds_look()
	if _step != Step.OPEN or reel.size() < 2 or not (_look.visible or held):
		return
	if _look.visible and _look.revealing():
		return
	if _reel_i >= reel.size() - 1:
		return   # (v601: the reel stops on the last look, it no longer loops)
	_reel_t += delta
	if _reel_t < REEL_STEP:
		return
	_reel_step()


## Version 601 (12-critic review of 598, fix 3: "OPEN ALL stamps every look LEGENDARY, and
## the reel loops every 1.8 s, a slideshow"): each look shows its own rarity, in its own
## colour and burst, a tap brings the next one (or it moves on by itself after a while), and
## the reel ends on the last look with all of them counted.
const REEL_STEP := 2.6

func _reel_step() -> void:
	var reel: Array = _result.get("reel", [])
	if _reel_i >= reel.size() - 1:
		return
	var held := _staged and _chest.holds_look()
	_reel_t = 0.0
	_haul_wait = 0.0
	_reel_i += 1
	var e: Dictionary = reel[_reel_i]
	var tier := clampi(int(e.get("tier", 0)), 0, Drops.TIERS.size() - 1)
	_result.tier = tier
	_result.name = e.get("name", Drops.TIERS[tier].name)
	_result.color = e.get("color", Drops.TIERS[tier].color)
	_shown_tier = tier
	_rarity.text = str(_result.name)
	_rarity.label_settings.font_color = _result.color
	_rarity.pivot_offset = _rarity.size * 0.5
	_rarity.scale = Vector2(1.6, 1.6)
	create_tween().tween_property(_rarity, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_burst = 0.55 + 0.15 * tier
	_fx.queue_redraw()
	Sfx.play("upgrade" if tier < 3 else "victory", 0.45)
	_result.look = e.get("look", [])
	_result.hero = e.get("hero", "")
	_result.preview = e.get("preview", {})
	if held:
		_chest.swap_look(_result.preview, str(_result.look[0]) if (_result.look as Array).size() >= 1 else "")
	else:
		_look.portrait = (_result.look as Array).size() >= 2 and str(_result.look[0]) == "outfit"
		_look.show_hero(_result.preview, false)
		if (_result.look as Array).size() >= 2:
			_look.reveal(str(_result.look[0]), true)
	var lines := _prize.text.split("\n")
	# (Version 664, re-review of 662: "NEW LOOK 11 of 11: Phantom Horns · all 11 are yours" ran
	# over two lines and left "are yours" alone: the header already says NEW LOOK, so the line
	# is the look's name and the count)
	var look_name := str(e.get("text", "")).split("\n")[0].trim_prefix("NEW LOOK: ")
	if _reel_i == reel.size() - 1:
		lines[0] = "%s  ·  all %d found" % [look_name, reel.size()]
	else:
		lines[0] = "%s  ·  %d of %d" % [look_name, _reel_i + 1, reel.size()]
	_prize.text = "\n".join(lines)
	_wear.disabled = false
	_wear.text = "WEAR IT"


func _process(delta: float) -> void:
	if not visible:
		return
	if _prize.text != _bal_text or _prize.has_theme_stylebox_override("normal") != _bal_plate:
		# (v617, the copy pass: even lines, no word left alone on the last one)
		_bal_text = _prize.text
		_bal_plate = _prize.has_theme_stylebox_override("normal")
		Hud.balance(_prize, _prize_w(), 160.0)
	_t += delta
	_clock += delta
	_flash = move_toward(_flash, 0.0, delta * 3.0)
	_pop = move_toward(_pop, 0.0, delta * 2.5)
	if _burst > 0.0:
		_burst = move_toward(_burst, 0.0, delta * 1.4)
		_fx.queue_redraw()
	_tick_reel(delta)
	MenuBackdrop.of(self).lean(_look.lean_in() if _look.visible else 0.0)
	if _step == Step.OPEN and not _haul_on and not _await_reveal and _result.has("haul"):
		var reel: Array = _result.get("reel", [])
		if reel.size() < 2 or _reel_i >= reel.size() - 1:
			_haul_wait += delta
			if _haul_wait >= HAUL_AFTER + (ChestShow.hold_for(_shown_tier) if _staged else 0.0):
				_show_haul()
	if _step == Step.OPENING:
		var goal: int = _result.get("tier", 0)
		var reach := 0
		for at: float in _climb:
			if _t >= at:
				reach += 1
		reach = mini(reach, goal)
		if reach > _shown_tier:
			_shown_tier = reach
			_flash = 0.6
			Sfx.play("upgrade", 0.5, 0.8 + 0.15 * reach)
			if Game.vibration:
				Input.vibrate_handheld(25)
			if style > 0:
				_chest.hit()
		if _t >= _open_at:
			_finish()
	if _staged:
		if _art.visible:
			_anchor = _art.global_position + _art.size * 0.5 + Vector2(0, -40) - global_position
		_chest.set_full(size, _anchor, _sharp())
	if _chest.visible or not _staged:
		_chest.animate(_step, _t / _open_at, _tier_color(), _shown_tier, delta, _t, _open_at - _t)
	_stage_light(delta)
	_art.queue_redraw()
	_fly(delta)


func _finish() -> void:
	_step = Step.OPEN
	_action.modulate = Color.WHITE
	_t = 0.0
	_shown_tier = _result.get("tier", 0)
	var c: Color = _result.get("color", Color.WHITE)
	_chest.open_up(c, _shown_tier)
	get_tree().create_timer(0.1).timeout.connect(func(): _sound("chest_lid", 0.9))
	if style > 0 and _staged:
		# A big opening: the chest bursts now, and the prize comes out of it a moment later.
		_await_reveal = true
		_sound("slam", 1.0, 0.8)
		_sound("boom", 0.8)
		if Game.vibration:
			Input.vibrate_handheld(70)
		return
	_reveal()


## The prize is out: its rarity and what it is, coins flying to the purse, the buttons.
func _reveal() -> void:
	_await_reveal = false
	_shown_at = _t
	var big := style > 0 and _staged
	_flash = 1.0
	_pop = 1.0
	var c: Color = _result.get("color", Color.WHITE)
	# v495 (review of 489, fix 6, "each rarity its own colour burst"): the prize comes out in
	# a burst of its rarity's colour (rings and rays that rush out), so a Rare reads blue and
	# an Epic purple at a glance, not only in the word under it.
	_burst = 1.0
	_burst_col = c
	_burst_at = (_chest.spot(_chest.prize_at()) if _staged else _art.global_position + _art.size * Vector2(0.5, 0.38) - _fx.global_position)
	_head.text = Events.word("casket").to_upper() if casket else "BONE DROP"
	_rarity.text = str(_result.get("name", ""))
	_rarity.label_settings.font_color = c
	_prize.text = str(_result.get("text", ""))
	# Version 219: the coin count-up rewrote the whole prize text, so a casket's other prize
	# ("BONE DROP", "+25 MOON SHARDS") vanished the moment coins started to fly. It now stays
	# under the counting coins.
	_prize_extra = ""
	for ln in _prize.text.split("\n"):
		if not ln.contains("COINS"):
			_prize_extra += "\n" + ln
	# Version 601 (12-critic review of 598, fix 3: "seven '+30 COINS' in a row, the same card
	# every time"): opening drops one by one keeps a running count under the coins, so a row
	# of small ones adds up to something you can see grow.
	if not _result.has("reel") and (not _result.has("batch_coins") or _result.has("folded")) and _offer.is_empty() and not _feat_mode:
		_one_by_one += 1 + int(_result.get("folded", 0)) - (1 if _result.has("folded") and _folded_alone(_result) else 0)
		_one_by_one_coins += int(_result.get("coins", 0)) + int(_result.get("batch_coins", 0))
		if _one_by_one >= 2 and _one_by_one_coins > 0:
			# (v719, the two-line copy pass: "+80 COINS / Rare + 1 Common / 2 opened" was three
			# lines; the running count holds the folded Commons too, so it takes their line)
			if _result.has("folded") and str(_result.get("kind", "")) == "coins":
				var keep := Array(_prize_extra.split("\n", false))
				keep.pop_back()
				_prize_extra = "" if keep.is_empty() else "\n" + "\n".join(keep)
			_prize_extra += "\n%d opened  ·  +%s coins" % [_one_by_one, Hud.thousands(_one_by_one_coins)]   # (v646: "so far" left "far" alone on a line of its own)
	_prize.label_settings.font_color = Hud.GOLD if _result.get("kind", "") == "coins" else c.lightened(0.35)
	_prize.label_settings.font_size = 34 if _result.get("kind", "") == "coins" else 22
	# (v719: fitted at once, not a frame late at the last prize's width, where a won look read
	# "NEW LOOK: Bubbles / aura / Wear it from / Style." for a frame)
	_bal_text = _prize.text
	_bal_plate = _prize.has_theme_stylebox_override("normal")
	Hud.balance(_prize, _prize_w(), 160.0)
	# Version 651 (review of 633, fix 4): a Legendary (and, shorter, an Epic) is held alone in
	# the dark before the writing comes back: the rarity slams in and the coins fly then.
	var hold := ChestShow.hold_for(_shown_tier) if big else 0.0
	if big:
		# The rarity slams in.
		_rarity.pivot_offset = _rarity.size * 0.5
		_rarity.scale = Vector2(2.4, 2.4)
		create_tween().tween_property(_rarity, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(hold)
	# The prize pops in; coins fly out of the chest into your purse and count up.
	_prize.pivot_offset = _prize.size * 0.5
	_prize.scale = Vector2(0.4, 0.4)
	create_tween().tween_property(_prize, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.12 + hold)
	var shower := 0
	var counts := true
	if _result.get("kind", "") == "coins" and int(_result.get("coins", 0)) > 0:
		shower = int(_result.coins)
	elif int(_result.get("batch_coins", 0)) > 0:
		shower = int(_result.batch_coins)   # (v589: OPEN ALL's other coins, into the purse)
		counts = false
	if shower > 0 and hold <= 0.0:
		_coin_shower(shower, counts)
	elif shower > 0:
		var r0 := _result
		get_tree().create_timer(hold).timeout.connect(func():
			if _result == r0 and visible:
				_coin_shower(shower, counts))
	_reel_i = 0
	_reel_t = 0.0
	_haul_wait = 0.0
	# Version 122: Epic and Legendary get a bigger moment: the chest lifts and bursts twice
	# (three times for Legendary) under a beam, the screen flashes white, and a sting plays.
	if _shown_tier >= 3:
		if not big:   # (a big opening brings its own flash)
			_white_flash(0.85 if _shown_tier >= 4 else 0.5)
		Sfx.play("sting", 0.9)
	if _result.get("kind", "") == "look":
		_head.text = "NEW LOOK!"
		if big and _chest.holds_look():
			pass   # (the hand is holding the hero out, wearing it)
		elif _shown_tier >= 3 or big:
			# Let the chest's moment play before the hero steps out wearing the look.
			var r := _result
			get_tree().create_timer(0.8).timeout.connect(func():
				if _step == Step.OPEN and _result == r and visible and not _haul_on:
					_show_look(true))
		else:
			_show_look(true)
		_wear.visible = true
		_wear.disabled = false
		_wear.text = "WEAR IT"
	_count.text = "%d more waiting" % _left if _left > 0 else "All opened!"
	_update_pity()
	_action.text = "OPEN NEXT" if _left > 0 else "DONE"
	_action.modulate = Color.WHITE
	_save_bar.visible = false
	_show_later(_left > 0)
	Sfx.play("victory" if _shown_tier >= 3 else ("upgrade" if _shown_tier >= 1 else "coin"), 0.7)
	if _result.get("kind", "") == "coins":
		get_tree().create_timer(0.22).timeout.connect(func(): _sound("chest_coins", 0.8))
	if Game.vibration:
		Input.vibrate_handheld(90 if _shown_tier >= 4 else (60 if _shown_tier >= 3 else 35))


## Version 688 (12-critic review of 686, fix 1: "opening 77 drops begins with seven identical
## COMMON +30 COINS frames"): Commons fold into one quick count. A Common opened while more
## drops wait opens the next one at once, and so on until something rarer comes up (or none
## are left, at most 20 at a time). The chest then climbs to that one, and every Common's coins
## come out with it in one count. `r` is the drop just opened.
func _fold_commons(r: Dictionary) -> Dictionary:
	if casket or not _common(r) or _left <= 0 or not opener.is_valid() or not _offer.is_empty() or _feat_mode:
		return r
	var commons := 1
	var coins_c := int(r.get("coins", 0))
	var stop := {}
	while _left > 0 and commons < 20:
		var n: Dictionary = opener.call()
		if n.is_empty():
			break
		_left -= 1
		if _common(n):
			commons += 1
			coins_c += int(n.get("coins", 0))
			continue
		stop = n
		break
	if commons == 1 and stop.is_empty():
		return r
	var out: Dictionary
	if stop.is_empty():
		out = r.duplicate()
		out.coins = coins_c
		out.text = "+%s COINS\n%d Commons in one" % [Hud.thousands(coins_c), commons]
	else:
		out = stop.duplicate()
		var plural := "s" if commons > 1 else ""
		if str(stop.get("kind", "")) == "coins":
			out.coins = int(stop.get("coins", 0)) + coins_c
			out.text = "+%s COINS\n%s + %d Common%s" % [Hud.thousands(int(out.coins)), str(stop.get("name", "")).capitalize(), commons, plural]
		else:
			out.batch_coins = coins_c
			var first := str(stop.get("text", "")).split("\n")[0] if str(stop.get("kind", "")) == "look" else str(stop.get("text", ""))
			out.text = first + "\n+%s coins from %d Common%s" % [Hud.thousands(coins_c), commons, plural]
	out.folded = commons
	print("[drop] %d Commons folded in (%s coins)%s" % [commons, coins_c, "" if stop.is_empty() else ", then " + str(stop.get("name", ""))])
	return out


static func _common(r: Dictionary) -> bool:
	return int(r.get("tier", 0)) == 0 and str(r.get("kind", "")) == "coins"


## A fold of Commons alone (nothing rarer came up): one drop in the count per Common.
static func _folded_alone(r: Dictionary) -> bool:
	return r.has("folded") and _common(r)


## Plays a chest sound if this build has it (falls back to nothing).
## v628: the chest makes way for the cabinet, and every prize flies out of it onto a shelf.
func _show_haul() -> void:
	_haul_on = true
	_land_all()
	var from := global_position + Vector2(size.x * 0.5, size.y * 0.3)
	if _staged:
		from = _fx.global_position + _chest.spot(_chest.prize_at())
	elif _art.visible:
		from = _art.global_position + _art.size * Vector2(0.5, 0.4)
	_look.visible = false
	_look.set_active(false)
	_art.visible = false
	_chest.visible = false
	_burst = 0.0
	_haul.custom_minimum_size = Vector2(0, maxf(_art.custom_minimum_size.y, 240.0))
	_haul.fill(_result.get("haul", []), from)
	_head.text = "YOUR HAUL"
	_head.label_settings.font_color = Color(1, 0.85, 0.55)
	_rarity.text = ""
	_prize.label_settings.font_color = Hud.GOLD
	_prize.label_settings.font_size = 24
	_prize.text = str(_result.get("haul_text", ""))
	if _result.has("haul_parts"):
		# Version 661 (the v660 check: "104 drops opened · +coins ·" wrapped with a dot left
		# hanging at a line's end): the parts are packed into lines whole, a dot only between
		# two parts on the same line.
		var room := _prize.size.x if _prize.size.x > 40.0 else get_viewport_rect().size.x * 0.86
		var font: Font = _prize.label_settings.font if _prize.label_settings.font else ThemeDB.fallback_font
		# (v719, the two-line copy pass: "72 drops opened / +3,140 coins · 11 new looks / Lucky
		# Start x2" was three lines) the count goes in line with the parts; if two lines still
		# can't hold it all, the count goes (the shelf above shows every drop).
		var w := room - _prize.label_settings.outline_size * 2.0
		var parts: Array = _result.haul_parts
		var packed := pack_parts([str(_result.get("haul_head", ""))] + parts, font, 24, w)
		if packed.count("\n") >= 2:
			packed = pack_parts(parts, font, 24, w)
		_prize.text = "\n".join(packed.split("\n").slice(0, 2))
	_wear.visible = false
	_action.text = "OPEN NEXT" if _left > 0 else "DONE"
	_fx.queue_redraw()
	Sfx.play("victory", 0.5)


func _sound(n: String, vol := 1.0, pitch := 1.0) -> void:
	if Sfx.has(n):
		Sfx.play(n, vol, pitch)


# ---------------------------------------------------------------- coins into the purse

var _purse: PanelContainer
var _purse_icon: Control
var _purse_label: Label
var _purse_shown := 0
var _purse_to := 0
var _fx: Control
var _flying: Array[Dictionary] = []
var _counting := {}   # the prize line counting up: {from, to, t, dur}
var _ticks := 0


## Version 397 (visual review of 388, fix 7): with a look on sale the coins sit under BACK,
## in the middle. Top left they covered the first letter of LEGEND VAULT and BONE BAZAAR.
var _purse_low := false

func _place_purse() -> void:
	var low := not _offer.is_empty()
	if low:
		var y := _action.get_global_rect().end.y - get_global_rect().position.y + 16.0
		# (v721: on the wide page, under BACK in the side column, off the stage)
		var x := (_action.get_global_rect().get_center().x - get_global_rect().position.x - _purse.size.x * 0.5) if _split_on else (size.x - _purse.size.x) * 0.5
		_purse.position = Vector2(x, minf(y, size.y - _purse.size.y - 6.0))
	elif _purse_low:
		_purse.position = Vector2(20, 24)
		_purse.remove_meta("safe_base")
		Hud.safe_pad(_purse)
	_purse_low = low


func _set_purse(n: int) -> void:
	_purse_shown = n
	_purse_to = n
	_purse_label.text = Hud.thousands(n)


## Throws `amount` coins out of the chest's mouth, each arcing into the purse.
func _coin_shower(amount: int, count := true) -> void:
	_purse_to = maxi(Game.coins, _purse_shown + amount)
	var n := clampi(amount / 20, 8, 18)
	var from := _art.global_position + _art.size * Vector2(0.5, 0.38) - _fx.global_position
	if _staged:
		from = _chest.spot(_chest.prize_at())   # out of the prize itself
	var to := _purse_icon.global_position + _purse_icon.size * 0.5 - _fx.global_position
	var left := amount
	for i in n:
		var share := left if i == n - 1 else amount / n
		left -= share
		var burst := from + Vector2(randf_range(-150, 150), randf_range(-170, -60))
		_flying.append({"a": from, "b": burst, "c": to, "t": -0.3 - i * 0.045, "dur": 0.75,
				"amt": share, "r": randf_range(17.0, 23.0), "spin": randf_range(-9.0, 9.0)})
	_ticks = 0
	if count:
		_counting = {"from": 0, "to": amount, "t": -0.3, "dur": 0.3 + n * 0.045 + 0.75}
		_prize.text = "+0 COINS" + _prize_extra
	_fx.queue_redraw()


func _fly(delta: float) -> void:
	if not _counting.is_empty():
		_counting.t += delta
		var f := clampf(float(_counting.t) / float(_counting.dur), 0.0, 1.0)
		_prize.text = "+%s COINS" % Hud.thousands(roundi(lerpf(_counting.from, _counting.to, ease(f, 0.6)))) + _prize_extra
		if f >= 1.0:
			_counting = {}
			_prize.scale = Vector2(1.25, 1.25)
			create_tween().tween_property(_prize, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _flying.is_empty():
		return
	for i in range(_flying.size() - 1, -1, -1):
		var c: Dictionary = _flying[i]
		c.t += delta
		if c.t >= c.dur:
			_flying.remove_at(i)
			_land(int(c.amt))
	_fx.queue_redraw()


func _land(amt: int) -> void:
	_purse_shown = mini(_purse_shown + amt, _purse_to)
	if _flying.is_empty():
		_purse_shown = _purse_to
	_purse_label.text = Hud.thousands(_purse_shown)
	_purse.pivot_offset = _purse.size * Vector2(0.2, 0.5)
	_purse.scale = Vector2(1.12, 1.12)
	create_tween().tween_property(_purse, "scale", Vector2.ONE, 0.12)
	_ticks += 1
	if _ticks % 2 == 1:
		if Sfx.has("chest_tick"):
			Sfx.play("chest_tick", 0.5, 1.0 + 0.02 * _ticks)
		else:
			Sfx.play("coin", 0.25, 1.4 + 0.03 * _ticks)


## Skips the shower: every coin lands now (a fast tap to the next drop, or closing).
func _land_all() -> void:
	_flying.clear()
	if not _counting.is_empty():
		_prize.text = "+%s COINS" % Hud.thousands(int(_counting.to)) + _prize_extra
		_counting = {}
	if _purse_to != _purse_shown:
		_set_purse(_purse_to)
	_fx.queue_redraw()


## Where the rarity and prize words sit, in the effects layer's space (a little wider).
func _words_rect() -> Rect2:
	var r := Rect2()
	for l: Label in [_rarity, _prize]:
		if l == null or not l.is_visible_in_tree() or l.text.strip_edges() == "":
			continue
		var g := l.get_global_rect()
		# (the line's own width, not its box's: a short word in a wide box)
		var font: Font = l.label_settings.font if l.label_settings and l.label_settings.font else ThemeDB.fallback_font
		var fs := l.label_settings.font_size if l.label_settings else 16
		var w := 0.0
		for line: String in l.text.split("\n"):
			w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		w = minf(w + 24.0, g.size.x)
		var lr := Rect2(g.position.x + (g.size.x - w) * 0.5, g.position.y, w, g.size.y)
		lr.position -= _fx.global_position
		r = lr if r.size == Vector2.ZERO else r.merge(lr)
	return r.grow(10.0) if r.size != Vector2.ZERO else r


## Draws the line through `pts`, left out where it crosses `keep` (the words).
func _draw_clear_of(pts: PackedVector2Array, keep: Rect2, c: Color, w: float) -> void:
	var run := PackedVector2Array()
	for p: Vector2 in pts:
		if keep.size != Vector2.ZERO and keep.has_point(p):
			if run.size() >= 2:
				_fx.draw_polyline(run, c, w, true)
			run.clear()
		else:
			run.append(p)
	if run.size() >= 2:
		_fx.draw_polyline(run, c, w, true)


func _draw_fx() -> void:
	# Version 628 (12-critic review of 609, fix 5: the burst's rings and rays covered the hero
	# held out in the new look): they start outside the hero.
	var held_r := 150.0 if _staged and _chest.holds_look() and not _haul_on else 0.0
	if _burst > 0.0:
		var k := 1.0 - _burst
		var bc := _burst_col
		# Version 693 (12-critic review of 686, fix 2: "the burst ring's lines cut through EPIC
		# and the caption"): the rings and rays break round the rarity and prize words.
		var words := _words_rect()
		for j in 3:
			var kk := clampf(k * 1.3 - j * 0.15, 0.0, 1.0)
			if kk > 0.0 and kk < 1.0:
				var rr := 60.0 + held_r + 360.0 * kk
				var ring_pts := PackedVector2Array()
				for q in 65:
					ring_pts.append(_burst_at + Vector2.from_angle(TAU * q / 64.0) * rr)
				# (a wide faint band under a narrow bright one: a ring of light, not of paint)
				var rw := 14.0 * (1.0 - kk) + 2.0
				for soft: Array in [[4.0, 0.08], [2.4, 0.14], [1.2, 0.24], [0.4, 0.5]]:
					_draw_clear_of(ring_pts, words, Color(bc.lightened(0.25 + 0.5 * float(soft[1])), float(soft[1]) * (1.0 - kk)), rw * float(soft[0]))
		# (sparks thrown outward, each with its own speed; sixteen even strokes read as clip art)
		for i in 26:
			var ang := TAU * (i + 0.7 * sin(i * 2.7)) / 26.0
			var far := (90.0 + held_r) + (260.0 + 130.0 * sin(i * 5.1)) * ease(k, 0.45)
			var at := _burst_at + Vector2.from_angle(ang) * far + Vector2(0, 70.0 * k * k)
			if words.size != Vector2.ZERO and words.grow(8.0).has_point(at):
				continue
			var sr := (9.0 + 5.0 * sin(i * 3.3)) * (0.35 + 0.65 * _burst)
			var a := clampf(_burst * 1.6, 0.0, 1.0)
			_fx.draw_texture_rect(U.soft_circle(), Rect2(at - Vector2.ONE * sr * 2.2, Vector2.ONE * sr * 4.4), false, Color(bc, 0.45 * a))
			_fx.draw_texture_rect(U.soft_circle(), Rect2(at - Vector2.ONE * sr * 0.8, Vector2.ONE * sr * 1.6), false, Color(bc.lightened(0.75), a))
	for c: Dictionary in _flying:
		if c.t < 0.0:
			continue
		var f: float = c.t / c.dur
		# Out of the chest fast, a moment's hang, then swept into the purse.
		var p: Vector2
		if f < 0.3:
			p = (c.a as Vector2).lerp(c.b, ease(f / 0.3, 0.4))
		else:
			var g := ease((f - 0.3) / 0.7, 2.2)
			# (v495, fix 6: they rise into the purse's coin from under it and shrink as they
			# drop in, so the number beside it is never covered)
			var mid: Vector2 = Vector2((c.c as Vector2).x - 20.0, (c.c as Vector2).y + 160.0)
			p = (c.b as Vector2).lerp(mid, g).lerp(mid.lerp(c.c, g), g)
		var r: float = c.r * lerpf(1.0, 0.75, f) * (1.0 - 0.6 * clampf((f - 0.75) / 0.25, 0.0, 1.0))
		# A coin turning: squash it across as it spins.
		var sx := absf(cos(c.t * float(c.spin)))
		_fx.draw_set_transform(p, 0.0, Vector2(maxf(0.25, sx), 1.0))
		Hud.draw_coin(_fx, Vector2.ZERO, r)
	_fx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


var _white: ColorRect

func _white_flash(strength: float, dur := 0.4) -> void:
	if _white == null:
		_white = ColorRect.new()
		_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Hud.full(_white)
		add_child(_white)
	move_child(_white, get_child_count() - 1)
	_white.color = Color(1, 1, 1, strength)
	create_tween().tween_property(_white, "color:a", 0.0, dur).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- the reliquary

func _tier_color() -> Color:
	# (A big opening ends its climb on the prize's own colour: a Moon Casket's are its own.)
	if _staged and _step != Step.CLOSED and _result.has("color") and _shown_tier >= int(_result.get("tier", 0)):
		return _result.color
	return Drops.TIERS[clampi(_shown_tier, 0, Drops.TIERS.size() - 1)].color


static var _soft: GradientTexture2D

## A soft round glow (bright middle, fading to nothing), drawn tinted.
static func _soft_glow() -> GradientTexture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.45))
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 128
		_soft.height = 128
	return _soft


## Behind the 3D chest (version 137: soft light, not flat rings): a halo of the current
## colour that swells as the rarity climbs, and soft rays turning once it's open.
func _draw_art() -> void:
	if _staged:
		return   # (the chest has the whole screen: its light is drawn under it, _draw_under)
	var a := _art
	var c := a.size * 0.5 + Vector2(0, -10)
	var col := _tier_color()
	var open := _step == Step.OPEN
	var k := 1.0 + 0.18 * ease(_pop, 0.5)
	var glow := 0.3 + 0.12 * _shown_tier + 0.45 * _flash
	if _step == Step.CLOSED:
		glow = 0.16 + 0.04 * sin(_clock * 2.2)
		col = _waiting_light()
	var r := 210.0 * k
	a.draw_texture_rect(_soft_glow(), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col, glow))
	if open:
		var spin := _clock * 0.35
		var tip := Color(col, 0.0)
		var base := Color(col.lightened(0.3), 0.3 + 0.3 * _flash)
		for i in 14:
			var ang := spin + TAU * i / 14.0
			var len := (230.0 if i % 2 == 0 else 170.0) * k
			var w := 0.07 if i % 2 == 0 else 0.05
			a.draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(ang - w) * len, c + Vector2.from_angle(ang + w) * len]),
					PackedColorArray([base, tip, tip]))
	# The colour flashes as it climbs and opens.
	if _flash > 0.0:
		var fr := 240.0
		a.draw_texture_rect(_soft_glow(), Rect2(c - Vector2(fr, fr), Vector2(fr, fr) * 2.0), false, Color(col.lightened(0.4), _flash * 0.6))


# ---------------------------------------------------------------- the big openings

## Works out this opening's beats from the rarity inside: the rarer, the longer it builds.
func _plan(goal: int) -> void:
	_await_reveal = false
	if style == 0 or not _staged:
		_climb = CLIMB
		_open_at = OPEN_AT
		return
	var pl := ChestShow.plan(goal)
	_climb = pl.beats
	_open_at = pl.open


## Everything back to rest (a new drop, or the screen closing).
func _calm() -> void:
	_await_reveal = false
	_rarity.scale = Vector2.ONE
	_scrim.modulate.a = 0.0
	_col.modulate.a = 1.0
	_purse.modulate.a = 1.0
	_odds_btn.modulate.a = 1.0
	_under.queue_redraw()


## The chest in its own small picture inside the column (the first opening).
func _chest_small() -> void:
	if _chest.get_parent() != _art:
		_chest.get_parent().remove_child(_chest)
		_art.add_child(_chest)
	_staged = false
	_chest.set_small()
	Hud.full(_chest)
	# Its picture reaches past the art box (the lid, the beam and the plinth's edge), so
	# nothing is cut off by a straight line.
	_chest.offset_top = -110
	_chest.offset_bottom = 30
	_chest.offset_left = -50
	_chest.offset_right = 50


## The chest drawn over the whole screen, under the writing, standing just where the small
## picture shows it. The camera can then go anywhere.
func _chest_full() -> void:
	if _chest.get_parent() != _stage:
		_chest.get_parent().remove_child(_chest)
		_stage.add_child(_chest)
	_staged = true
	_anchor = size * Vector2(0.5, 0.42)
	if size.x > 0.0:
		_chest.set_full(size, _anchor, _sharp())


## How many real pixels the chest's picture gets for each point of the screen: as sharp as
## the screen itself, up to what a cheap phone can fill without slowing down.
func _sharp() -> float:
	if Game.graphics_level <= 0 or Game.low_memory_phone():
		return 1.0
	var k := float(SharpScreen.draw_size(self).x) / maxf(1.0, get_viewport_rect().size.x)
	return clampf(minf(k, sqrt(1500000.0 / maxf(1.0, size.x * size.y))), 1.0, 3.0)


## Each frame of a big opening: the dark, the writing fading out and back, the flash, and
## the moment the prize is out.
var _head_aside := 0.0   # (see _fit_head)

## Version 223: on a short (16:9) screen the title sits level with the coin counter, and a
## long one ("MOON CASKET") ran under it. It shrinks until it clears the counter. Taller
## phones have room above the title and keep the full size.
func _fit_head() -> void:
	var want := HEAD_SIZE
	var aside := 0.0   # (over 0: the title stands in the gap beside the counter, this far from the right)
	if size.y < 1040.0 and _purse.visible and _offer.is_empty():   # (at a look on sale the counter is under BACK, not beside the title)
		var font := _head.get_theme_font("font") if _head.label_settings.font == null else _head.label_settings.font
		var wide := font.get_string_size(_head.text, HORIZONTAL_ALIGNMENT_LEFT, -1, HEAD_SIZE).x + 12.0
		# (the counter as wide as it will be once the coins have flown in)
		var pfont := _purse_label.get_theme_font("font") if _purse_label.label_settings.font == null else _purse_label.label_settings.font
		var now := pfont.get_string_size(_purse_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var then := pfont.get_string_size(Hud.thousands(maxi(_purse_to, Game.coins)), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var edge := _purse.position.x + _purse.size.x + maxf(then - now, 0.0)
		var free := (size.x * 0.5 - edge - 8.0) * 2.0   # (centred: the same room on each side)
		if wide > free:
			want = clampi(int(HEAD_SIZE * free / wide), 32, HEAD_SIZE)
			# Dec 23 2026 ("RED ENVELOPE" is longer than "BONE DROP": even at 32 its first letters
			# sat under 108,975 coins): a title that would have to go smaller than that leaves the
			# middle for the gap between the counter and the right edge (or the "?").
			if wide * 32.0 / HEAD_SIZE > free:
				var right := (_odds_btn.position.x if _odds_btn.visible else size.x - 20.0) - 8.0
				var gap := right - edge - 8.0
				want = clampi(int(HEAD_SIZE * gap / wide), 24, 40)
				aside = maxf(1.0, _col.position.x + _col.size.x - right + (gap - wide * want / HEAD_SIZE) * 0.5)
	if aside != _head_aside:
		_head_aside = aside
		var sb := StyleBoxEmpty.new()
		sb.content_margin_right = aside
		_head.add_theme_stylebox_override("normal", sb)
		_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if aside > 0.0 else HORIZONTAL_ALIGNMENT_CENTER
	if _head.label_settings.font_size != want:
		_head.label_settings.font_size = want


## Version 226: on a short (16:9) screen a won look with its words, WEAR IT and DONE made
## the column taller than the screen, and FEAT DONE! sat cut off at the very top. The
## hero's picture gives up height until everything fits (it keeps its shape).
func _fit_look() -> void:
	var want := LOOK_TALL
	if _split_on:   # (v721: the wide page's stage as tall as the page leaves it)
		want = maxf(LOOK_TALL, size.y - 40.0 - (_col.get_combined_minimum_size().y - _split.get_combined_minimum_size().y) - 24.0)
		want = minf(want, size.y * 0.72)
	elif _look.visible:
		var room := size.y - 40.0
		var need := _col.get_combined_minimum_size().y - _look.custom_minimum_size.y + LOOK_TALL
		if need > room:
			want = maxf(LOOK_SHORT, LOOK_TALL - (need - room))
	var stage: Control = _look_box if _split_on else _look
	if absf(stage.custom_minimum_size.y - want) > 1.0:
		stage.custom_minimum_size.y = want


func _stage_light(delta: float) -> void:
	var dark := 0.0
	var ui := 1.0
	if _staged and not _feat_mode and _offer.is_empty():
		dark = _chest.dark
		ui = _chest.ui
		if _look.visible:
			dark = minf(dark, 0.55)
			ui = 1.0
		if _chest.flash > 0.0:
			_white_flash(_chest.flash, 0.22)   # (a quick blink: the show goes on behind it)
			_chest.flash = 0.0
		if _await_reveal and _chest.revealed:
			_reveal()
	var to := dark * 0.95
	_dim.color.a = to if to > _dim.color.a else move_toward(_dim.color.a, to, delta * 3.0)
	_col.modulate.a = ui
	_purse.modulate.a = ui
	_odds_btn.modulate.a = ui
	_odds_btn.disabled = ui < 0.5
	_fit_head()
	_fit_look()
	_place_purse()
	# The prize hangs where the two small lines above the chest are: they make room for it.
	var room := 0.0 if _staged and _step == Step.OPEN and _art.visible and not _feat_mode and _offer.is_empty() else 1.0
	if _seal != null and is_instance_valid(_seal) and _seal.broken < 0.5:
		room = 0.0   # (v646: and so does the line under the title while the Vault's seal is up)
	_count.modulate.a = move_toward(_count.modulate.a, room, delta * 6.0)
	_pity.modulate.a = _count.modulate.a
	var shade := 1.0 if _staged and _step == Step.OPEN and not _await_reveal and _chest.visible and _chest.holds_look() else 0.0
	_scrim.modulate.a = move_toward(_scrim.modulate.a, shade, delta * 2.5)
	if _scrim.modulate.a > 0.0:
		var top := _art.global_position.y + _art.size.y - global_position.y - 150.0
		_scrim.position = Vector2(0, top)
		_scrim.size = Vector2(size.x, maxf(1.0, size.y - top))
	_under.queue_redraw()


## The light a closed drop waits in: the event's own for a casket.
func _waiting_light() -> Color:
	return Events.pick(Color(1.0, 0.3, 0.25), Color(0.45, 0.8, 1.0), Color(1.0, 0.62, 0.24)) if casket else Color(0.6, 0.5, 1.0)


## Light under the chest's picture when it has the whole screen: the halo it waits in.
func _draw_under() -> void:
	if not _staged or not _chest.visible or not _art.visible:
		return
	var a := _under
	var c := _anchor + Vector2(0, 30)
	if _step == Step.CLOSED:
		var col := _waiting_light()
		var r := 210.0
		a.draw_texture_rect(_soft_glow(), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col, 0.16 + 0.04 * sin(_clock * 2.2)))


## A pile of coins, a star (Lucky Start) or an arrow (a free Armory level).
func _prize_icon(a: Control, p: Vector2, kind: String, col: Color) -> void:
	var gold := Color(1.0, 0.8, 0.3)
	var edge := Color(0.55, 0.36, 0.08)
	match kind:
		"lucky":
			var pts := PackedVector2Array()
			for i in 10:
				var r := 30.0 if i % 2 == 0 else 13.0
				pts.append(p + Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * r)
			a.draw_colored_polygon(pts, Color.WHITE.lerp(col, 0.25))
			pts.append(pts[0])
			a.draw_polyline(pts, col.darkened(0.5), 3.0)
		"armory":
			var arrow := PackedVector2Array([p + Vector2(0, -30), p + Vector2(26, -2), p + Vector2(11, -2),
					p + Vector2(11, 28), p + Vector2(-11, 28), p + Vector2(-11, -2), p + Vector2(-26, -2)])
			a.draw_colored_polygon(arrow, gold)
			arrow.append(arrow[0])
			a.draw_polyline(arrow, edge, 3.0)
		_:
			for c: Vector2 in [Vector2(-22, 12), Vector2(22, 12), Vector2(0, -6)]:
				a.draw_circle(p + c, 19.0, edge)
				a.draw_circle(p + c, 16.0, gold)
				a.draw_circle(p + c, 9.0, gold.lightened(0.3))


func _box(a: Control, r: Rect2, fill: Color, edge: Color, radius: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(radius)
	a.draw_style_box(sb, r)
	# Bone-coloured corner studs.
	for p in [r.position + Vector2(14, 14), r.position + Vector2(r.size.x - 14, 14),
			r.position + Vector2(14, r.size.y - 14), r.position + r.size - Vector2(14, 14)]:
		a.draw_circle(p, 5.0, edge.lightened(0.25))
