class_name Warmup
## Phones turn each new look (a material on a kind of mesh, a particle effect, the damage
## numbers) into a graphics program the first time it's drawn, and with this game's
## renderer the game waits for it: the first hit, the first enemy shot and each new kind
## of skeleton, fire or floor froze play for up to a second (frame rate "lowest 9" in run
## reports). Godot keeps the programs in user://shader_cache, so it happened once per
## install or update, just when a new player is making up their mind. At launch, behind
## the black screen, this draws one of everything for a few frames and removes it all, so
## the wait happens there instead. The first launch after an install or update takes
## longest; run reports say how long the last one took ("warm-up").

const FOES := ["m", "w", "a", "g", "x", "t", "s", "f", "j", "e", "d", "p", "r", "L", "K", "C", "T", "S", "A", "v", "u", "l", "z", "y", "P", "M", "B", "k", "F", "b", "h", "Q", "q", "o", "n", "i", "Y"]

## Version 165: the skeletons, floor and effects of the first floor. A new player's first
## launch warms only these (with the hero they play), and the rest waits for the black
## screen after the tutorial: on a cheap phone (an Adreno 619) the whole set took 53 s on
## the first launch, nearly a minute before the title. Once the whole set has been drawn
## for a build, later launches warm only these too (the phone keeps the rest ready).
const FIRST_FOES := ["m", "w", "a", "g", "x", "t", "s", "K"]

## Dec 23 2026 ("first fight sooner"): a brand-new player's launch goes straight into the
## tutorial and prepares only what the tutorial draws (TUTORIAL): counted in the lab, the whole
## tutorial needs 126 graphics programs, and the launch used to make 219 before its first room
## (45 of them for the title). The rest of the first floors' (SECOND) waits for the black screen
## before floor 2 (Game._descend), or for the full warm-up if the player goes to the title.
const TUTORIAL_FOES := ["m", "w", "a", "t", "K"]
const SECOND_FOES := ["g", "x", "s", "f", "L"]
enum Part { ALL, TUTORIAL, SECOND }

## Dec 23 2026: 9 s (was 12), now that what a run needs first is drawn first: what is left
## then is other floors and the Heroes screen's looks, and the next launch carries on with them.
const BUDGET_MS := 9000
const SECOND_MS := 6000   # (the wait before floor 2, once)

static var last_ms := 0
static var last_core := false
## The slowest steps of the last one and where it stopped, for the run report ("step 28: 900
## ms"): the phone's own word on what makes the loading long.
static var last_slow := ""
## Version 221: the step a full warm-up stopped at when it ran out of time (see mark_full),
## and whether this session has already shown the full one (it shows once a session).
static var last_stop := 0
static var full_tried := false
## True while the launch screen's warm-up runs (its "Waking the dead..." bar is meant to
## show over the black: the robot's fade check leaves it alone).
static var busy := false


## Which warm-up this launch needs: true for the short one (see FIRST_FOES).
static func core_only(cfg: ConfigFile) -> bool:
	return str(cfg.get_value("stats", "warmed_build", "")) == Game.BUILD or Game.first_run_pending()


## Notes how far this build's full warm-up got (see core_only and resume_step).
## Version 221 (v219 review): only a finished one marks the build. One that ran out of time
## saves the step it stopped at, and the next launch carries on from there, so a slow phone
## sees the loading bar once a launch and each one gets further. Before, it started again
## from the first step after every run, up to 3 times (3 black screens on update day).
static func mark_full(cfg: ConfigFile, finished := true) -> void:
	if finished:
		cfg.set_value("stats", "warmed_build", Game.BUILD)
		if cfg.has_section_key("stats", "warm_step"):
			cfg.erase_section_key("stats", "warm_step")
	else:
		cfg.set_value("stats", "warm_step", "%s|%d" % [Game.BUILD, last_stop])
	if cfg.has_section_key("stats", "warm_tries"):
		cfg.erase_section_key("stats", "warm_tries")   # (versions 218-220 counted tries)


## Where this build's full warm-up carries on from (0: from the start).
static func _skipped(count: int) -> Array:
	var cfg := Game._load_save()
	var parts := str(cfg.get_value("stats", "warm_skip", "")).split("|")
	var out := []
	if parts.size() == 2 and parts[0] == "%s:%d" % [Game.BUILD, count]:
		for k in parts[1].split(",", false):
			out.append(int(k))
	var note := str(Telemetry.instance._crumb_read) if Telemetry.instance else ""
	var re := RegEx.create_from_string("Last step: loading (\\d+)/(\\d+)[^\\n]*NOT finished")
	var m := re.search(note)
	if m and int(m.get_string(2)) == count and not out.has(int(m.get_string(1)) - 1):
		out.append(int(m.get_string(1)) - 1)
		cfg.set_value("stats", "warm_skip", "%s:%d|%s" % [Game.BUILD, count, ",".join(out.map(func(x): return str(x)))])
		Game.write_save(cfg)
	return out


static func resume_step(cfg: ConfigFile) -> int:
	var parts := str(cfg.get_value("stats", "warm_step", "")).split("|")
	if parts.size() == 2 and parts[0] == Game.BUILD:
		return maxi(0, int(parts[1]))
	return 0


## Returns true when every step was drawn (false when it ran out of time).
## Version 221: `from` skips the steps an earlier launch already drew (the phone keeps them).
static func run(core := false, from := 0, part := Part.ALL) -> bool:
	if not core:
		full_tried = true
	var room := Room.current
	var hero: Hero = Game.hero
	if room == null or hero == null or Game.world == null:
		return false
	var finished := true
	var started := Time.get_ticks_msec()
	var bus := AudioServer.get_bus_index("Master")
	var muted := AudioServer.is_bus_mute(bus)
	AudioServer.set_bus_mute(bus, true)   # warnings and pickups make sounds as they appear
	var old_room := _ids(room)
	var old_world := _ids(Game.world)
	var holder := Node3D.new()
	holder.name = "Warmup"
	room.add_child(holder)   # skeletons only stand still on the title screen
	var at := hero.global_position
	var spots: Array[Vector3] = []
	# (Version 243: 6 rows, for the Frostfall skeletons. Version 272: enough for every kind of
	# skeleton and then every hero; from version 269 the new skeletons pushed the last heroes
	# past the end, and their step stopped before warming them.)
	for i in maxi(30, FOES.size() + Heroes.LIST.size() + 1):
		spots.append(at + Vector3((i % 5 - 2) * 1.3, 0, (i / 5 - 1) * 1.3))
	var tree := Game.get_tree()
	var made: Array = []
	# A few things a frame rather than everything at once: on a new install a slow phone can
	# take many seconds to prepare it all, and one frame that long looks frozen (Android may
	# even offer to close the app). Between batches a loading bar shows how far it has got.
	# First 30 seconds polish: the launch carries on with the screen the game put up on its
	# first frame (LoadScreen); a later warm-up makes its own.
	var shared := is_instance_valid(LoadScreen.current)
	var bar: LoadScreen = LoadScreen.current if shared else (LoadScreen.new(false, "Down to the next crypt") if part == Part.SECOND else LoadScreen.new())
	# Version 568 (report check of Dec 2): a phone with little memory (the Nokia G310 with
	# 4 GB, which closed twice during this loading) lets each batch of skeletons go once it
	# has been drawn and hit, instead of keeping all of them until the end (and from hard pass
	# fix 1c, each dressed hero once drawn).
	var lean := Game.low_memory_phone()
	busy = true
	# Everything is warmed in a run's light: the moon and the hero's own lights on, the title's
	# spotlights out (hero.gd _hero_lights_tick, game.gd _lobby_on).
	if Game._moon != null:
		Game._moon.visible = true
	if not shared:
		Game.add_child(bar)
	if part == Part.SECOND:
		await bar.appear(0.18)   # (at once: the first batch alone can hold a slow phone's frame for seconds)
	# Dec 23 2026: what a run needs in its first minute comes first (the heroes, the first
	# floors' skeletons, the shots, warnings and effects, this floor), then the Heroes screen,
	# the chest and the other floors' skeletons, then the rest. A phone that runs out of time
	# used to stop before the effects, so its first fights stuttered.
	var steps: Array[Callable] = []
	var soon: Array[Callable] = []
	var later: Array[Callable] = []
	var looks_last: Array[Callable] = []

	# Every kind of skeleton (and a golden elite) with its health bar and a damage number,
	# then every hero with its glow.
	var foes: Array[Enemy] = []
	var tutorial := part == Part.TUTORIAL
	var second := part == Part.SECOND
	var kinds: Array = TUTORIAL_FOES if tutorial else (SECOND_FOES if second else (FIRST_FOES if core else FOES))
	for k in range(0, kinds.size(), 4):
		(steps if k < 8 else soon).append(func():
			for i in range(k, mini(k + 4, kinds.size())):
				var e := Enemy.create(kinds[i], holder, spots[i])
				e._spawn_timer = 0.0
				if kinds[i] == ("x" if second else "w") and not tutorial:
					e.make_elite("ward")   # version 237: its bubble and name tag compile here too
					if e._tag:
						e._tag.visible = true
					if e._bubble:
						e._bubble.visible = true
				if kinds[i] == "Q":
					(e as BloodQueen)._ghost(1.0)   # her Eclipse shadow (version 221)
				if e._bar:
					e._bar.reveal()
				if e.visual and not e.is_boss:
					e.visual.set_thin(1)   # (v442: the see-through look of a skeleton in front of the hero)
				DamageNumber.hit(e, 1234567890.0, kinds[i] == "K")
				if i == 0:
					Fx.hit_burst(spots[i] + Vector3.UP, 1.0, hero.shot_tint.lightened(0.35))   # (v443: a boss hit's burst)
					ShotLook.danger_outline_set(ShotLook.danger_outline(holder, Vector2(1.2, 1.2), true), 1.0)   # (v452: the danger edge on harmful zones)
					if e.visual and not e.is_boss:
						e.visual.hit()   # (v453: a skeleton's painted amber hit pop)
				foes.append(e))
	var heroes: Array[CharacterVisual] = []
	# Version 218: the heroes first (their hit flash is the first thing a run needs).
	if not second: steps.push_front(func():
		for i in Heroes.LIST.size():
			if core and Heroes.LIST[i].id != hero.hero_id:
				continue   # (the short warm-up: only the hero being played)
			var v := CharacterVisual.new()
			v.outline_me = true   # so the outline shader is ready before the first run
			holder.add_child(v)
			v.position = spots[FOES.size() + i]
			# (The first in an outfit, so the outfit shader is ready: hero_style.gd.)
			var picks := {"outfit": "crimson"} if i == 0 else {}
			if i == 1 and Store.owned():
				# A Pass owner's Crypt King set (its crown, gold outfit and sigil shaders).
				for slot: String in HeroStyle.PASS_SLOTS:
					picks[slot] = HeroStyle.pass_key(slot)
			var def := HeroStyle.dressed(Heroes.LIST[i], picks)
			v.build(Heroes.look(def))
			if def.has("aura") and def.aura.get("sigil", false):
				CryptSigil.make(v)
			heroes.append(v)
		# Version 239: the Rogue's Shadow Step shadow (its see-through glass on a moving body).
		if not core or hero.hero_id == "rogue":
			var sv := CharacterVisual.new()
			holder.add_child(sv)
			sv.position = spots[spots.size() - 1] + Vector3(1.3, 0, 0)
			sv.build(Heroes.look(Heroes.get_hero("rogue")))
			var sm := ShadowStep.material()
			for g: GeometryInstance3D in sv._meshes:
				if is_instance_valid(g):
					g.material_override = sm
		# Version 312: the Legend Vault pets (the ghost's see-through body, the lantern's light
		# on the floor). The short warm-up: only the pet being worn.
		var worn_pet := str(Legends.worn(Game._load_save()).get("pet", ""))
		var n_pet := 0
		for d: Dictionary in Legends.LIST:
			if d.slot != "pet" or not d.ready or (core and d.id != worn_pet):
				continue
			var anchor := Node3D.new()
			holder.add_child(anchor)
			anchor.position = spots[n_pet % spots.size()] + Vector3(-1.3, 0, 1.2)
			var pet := LegendPet.new()
			pet.kind = str(d.id)
			anchor.add_child(pet)
			if pet.kind == "wyrm":
				pet._breath = 0.6   # (its violet fire, at once)
			n_pet += 1
		# Version 314: the Legend Vault finishers (the gold coins, the soul's glow).
		var worn_fin := str(Legends.worn(Game._load_save()).get("finisher", ""))
		for d: Dictionary in Legends.LIST:
			if d.slot != "finisher" or not d.ready or (core and d.id != worn_fin):
				continue
			if hero:
				LegendFinish.play(str(d.id), spots[0] + Vector3(0.0, 0.0, 1.0), holder, hero)
		DamageNumber.healed(hero, 9876543210.0))

	# Every Feat and Bone Drop look: the headwear's flame, ghost and glow materials, the
	# patterned outfits and the auras (version 115 left these out, so the first Legendary
	# reveal froze while its head was prepared).
	var keys := {}
	var looks: Array[CharacterVisual] = []
	var most := 0
	for slot: String in ["head", "outfit", "glow", "aura", "hold"]:
		keys[slot] = HeroStyle.EXTRA[slot].keys()
		most = maxi(most, keys[slot].size())
	# Hard pass fix 1c: the Nokia G310 (4 GB) closed at "loading 12/44", the step that built
	# 10 dressed heroes at once. Now a few a step (one on a phone with little memory, where each
	# is let go once drawn, like the skeletons below), and the aura effects in a step of their own.
	var per := 1 if lean else 4
	if not core:
		for first in range(0, most, per):
			looks_last.append(func():
				for i in range(first, mini(most, first + per)):
					var v := CharacterVisual.new()
					v.outline_me = true
					holder.add_child(v)
					v.position = spots[i % spots.size()] + Vector3(0, 0, 2.6)
					var picks := {}
					for slot: String in keys:
						picks[slot] = keys[slot][i % keys[slot].size()]
					v.build(Heroes.look(HeroStyle.dressed(Heroes.LIST[i % Heroes.LIST.size()], picks)))
					looks.append(v))
	if not core: later.append(func():
		var g := Fx.aura_ground(Color.CYAN, Color.WHITE, 6)
		holder.add_child(g)
		g.position = at + Vector3(0, 0.04, 2.0)
		# Version 172: an aura's column of light (LookFx.shell).
		var sh := LookFx.shell(Color.CYAN, Color.WHITE)
		holder.add_child(sh)
		sh.position += at + Vector3(1.5, 0, 2.0)
		var wv := LookFx.wave(Color.CYAN, Color.WHITE)
		holder.add_child(wv)
		wv.position = at + Vector3(-1.5, 0.03, 2.0)
		# Version 174: every kind of column, the circling lights and the sunburst.
		for kind in 4:
			var fx := LookFx.aura_fx({"ink": Color.CYAN, "shine": true, "motif": ["wisps", "motes", "stars", "storm"][kind]})
			holder.add_child(fx)
			fx.position = at + Vector3(kind - 1.5, 0, 3.2)
		# Version 252: the level-20 auras' own shapes (blades, mane, lightning, orrery), and
		# version 254's Bone Chain (the Bone Road's last prize).
		for kind in 5:
			var mo := Fx.motif(["blades", "mane", "lightning", "orrery", "bonechain"][kind], Color.CYAN, 1.4)
			holder.add_child(mo)
			mo.position = at + Vector3(kind - 2.0, 0.3, 4.2)
		# Version 607: the Mastery auras' charms (one shader for all of them).
		var cm := Fx.charm({"form": "sun", "move": "orbit"}, Color.CYAN, Color.WHITE)
		holder.add_child(cm)
		cm.position = at + Vector3(0, 0.3, 5.2)
		# Version 713: an aura's things in the round (solid, glass bubbles, see-through wings).
		for kind in 3:
			var th := AuraThings.make({"ink": Color.CYAN, "motif": ["sun", "bubbles", "fireflies"][kind]})
			holder.add_child(th)
			th.position = at + Vector3(kind - 1.0, 0.0, 6.2)
		# Dec 14 aura re-score fix 1: the top prizes' solid pieces (their rimmed materials and
		# the storm stones' own shader).
		for kind in 2:
			var pc := PrizePiece.make({"motif": ["lightning", "mane"][kind]}, false)
			holder.add_child(pc)
			pc.position = at + Vector3(kind - 0.5, 0.0, 7.2))

	# Hard pass fix 1c (the Nokia G310 closed on the first frame of floors 5 and 7): what a
	# floor's rooms draw that the title never shows. The skeletons' place skins and dress (the
	# Tomb's, Library's and Foundry's whole-body skins), a sculpted centre piece with its light
	# and moving part, and the Warden's chain lash.
	if not core: soon.append(func():
		var n := 0
		for where: String in PlaceDress.TINT:
			var e := Enemy.create("a", holder, spots[n % spots.size()] + Vector3(0, 0, -2.6))
			e._spawn_timer = 0.0
			PlaceDress.undo(e)
			if PlaceDress.dress(e, where):
				e.visual.rescan_meshes()
			foes.append(e)
			n += 1
		CentrePiece.build(holder, at + Vector3(0, 0, -5.2), "ember")
		BossArena.warm(holder, at + Vector3(-0.6, 0, -4.4))   # (build 987)
		ChainLash.lash(hero, Vector3.BACK, 3.0, Color(0.55, 0.85, 1.0)))

	# The Heroes/Style pedestal and the Bone Drop chest: each has its own little 3D world with
	# its own lights, so their shaders differ from the room's (version 119: the first reveal
	# and the first chest could stall while these were prepared). Drawn behind the loading
	# screen, on a layer under it.
	if not core: soon.push_front(func():
		var layer := CanvasLayer.new()
		layer.layer = -1
		Game.add_child(layer)
		made.append(layer)
		var stage := HeroStage.new(Vector2(240, 300))
		layer.add_child(stage)
		var picks := {"head": "flame_crown", "outfit": "tidecaller", "glow": "aurora", "aura": "nightlord"}   # (a grade 4 aura: its lights and sunburst too)
		var worn := HeroStyle.dressed(Heroes.LIST[0], picks)
		worn.style.extras = ["flame_crown", "candle_crown", "moon_crown"]   # (a sculpted head, and the built ones' candle flames, gold and glow)
		stage.show_hero(worn)
		LanternLooks.prime(stage)
		stage.set_active(true)
		stage.reveal("glow", true)   # its sparks (version 131)
		var chest := ChestShow.new()
		chest.size = Vector2(240, 240)
		chest.position = Vector2(250, 0)
		layer.add_child(chest)
		chest.reset()
		chest.open_up(Color(1.0, 0.8, 0.3), 2, true)
		chest.warm()   # (version 223: the great hand, its prizes and the dark crypt's floor)
		# The lit wall behind the menus (version 130), with its torch and dust.
		var wall := ColorRect.new()
		wall.color = Color(0, 0, 0, 1)
		wall.size = Vector2(300, 300)
		wall.position = Vector2(0, 310)
		layer.add_child(wall)
		var bd := MenuBackdrop.add_to(wall)
		bd.show_off(stage, Vector2(0.5, 0.4), 0.8, 0.3)
		# the candle shrine under short lists (version 136)
		var shrine := MenuBackdrop._Shrine.new()
		shrine.visible = true
		wall.add_child(shrine)
		shrine.place(Rect2(0, 0, 300, 260), 240.0, Color.WHITE))

	# Shots, warnings, fire, pickups and every particle effect: a few at a time, so a slow
	# phone never spends long on one frame (Android closes an app that stops answering),
	# and a report from a phone that dies here names the very effect (Game.loading).
	var fight: Array[Callable] = []   # (drawn already when only the second part is left)
	fight.append(func():
		for i in 6:   # every hero's shot (the Barbarian's axe model loads here too)
			Projectile.fire(Actor.Team.HERO, at + Vector3(-1 - i * 0.4, 1, 1), Vector3.FORWARD, 0.0, 0.0, hero.bolt_color, 0.3, "Shot",
				["bolt", "wave", "axe", "orb", "shard", "volley"][i]))
	fight.append(func():
		Fx.impact(at + Vector3.UP, hero.bolt_color)
		Projectile.fire(Actor.Team.UNDEAD, at + Vector3(1, 1, 1), Vector3.FORWARD, 0.0, 0.0, Color.WHITE))
	fight.append(func():
		Telegraph.circle(at + Vector3(-1.5, 0, 0), 1.0, 9.0, func(): pass)
		Telegraph.line(at, Vector3.FORWARD, 3.0, 1.0, 9.0, func(): pass)
		# Version 242: the Trap Hall's rows (its spikes are one instanced mesh per row).
		var hall := TrapHall.lay(holder)
		hall.set_process(false)
		hall.position = Vector3(0, 0, at.z - 4.0)
		for r: Dictionary in hall._rows:
			(r.spikes as Node3D).position.y = 0.0
		FirePatch.spawn(at + Vector3(1.5, 0, 0), 1.0, 9.0)
		Pickup.drop(at + Vector3(0, 0, 1))
		Pickup.drop_coins(at + Vector3(0, 0, -1), 3))
	fight.append(func():
		Fx.sparks(at + Vector3.UP)
		Fx.bones(at)
		Fx.bone_chunks(at))   # v339: the kill's flying bones
	fight.append(func():
		Fx.dust(at)
		Fx.trail(at + Vector3.UP, Color(0.45, 0.8, 1.0)))
	fight.append(func():
		Fx.magic(at + Vector3.UP, Color(1, 0.6, 0.2))
		Fx.shockwave(at, Color(1, 0.9, 0.6), 2.0)
		Fx.slam_wave(at, Color(1, 0.9, 0.6), 2.0)   # v386: the specials' thick wave and cracks
		Fx.floor_cracks(at, Color(1, 0.9, 0.6), 2.0)
		Fx.floor_swirl(at, Color(1, 0.9, 0.6), 2.0)   # v393: Whirlwind's and the meteor's marks
		Fx.floor_crater(at, Color(1, 0.55, 0.15), 2.0))
	fight.append(func():
		Fx.flame(holder, Vector2(0.5, 0.7), at + Vector3(0, 0, 0.6))
		Fx.wisps(holder, Color(0.6, 1.0, 0.85), 2, 1.0, 1.0))   # the room's wisps (version 136)

	if not second:
		steps.append_array(fight)

	# Each floor's own flagstones and props (the Frozen Ossuary's ice, the Ember
	# Catacomb's fire seams and braziers, the Drowned Vault's water and falling water), and
	# the Tidecaller's wave.
	var here := Floors.THEMES.find(Floors.current())
	for i in Floors.THEMES.size():
		if core and i != here:
			continue
		# (a floor a step: all of them in one was the longest step of all)
		(steps if i == here else soon).append(func():
			U.floor_quad(holder, Vector2(1, 1), Room._floor_material(Floors.THEMES[i]), spots[i] + Vector3(0, 0.02, 0.6))
			# Each crypt's own walls (version 134).
			U.box(holder, Vector3(0.6, 0.6, 0.6), Room._wall_material(Floors.THEMES[i], U.mat(Color.GRAY)), spots[i] + Vector3(0.6, 0.3, 0.6)))
	steps.append(func():
		# (round-6 fix 5: the shader a room's merged still pieces share, both of its kinds)
		var wm := RoomBatch.warm_materials()
		for j in wm.size():
			U.box(holder, Vector3(0.4, 0.4, 0.4), wm[j], spots[j] + Vector3(-0.6, 0.2, 0.6)))
	# Dec 23 2026: what nothing above brings with it (hit flashes, pits, a door's light...).
	if tutorial:
		steps.append(func(): WarmMore.tutorial(holder, spots))
	else:
		steps.append(func(): WarmMore.soon(holder, spots))
		# Build 958: a boss's chest, in the room's light (the chest above has lights of its own).
		if not core:
			soon.append(func():
				var spot := Node3D.new()
				holder.add_child(spot)
				spot.position = spots[7] + Vector3.UP
				for g in WinWarm.chest(spot):
					g.show())
		(steps if core else soon).append(func(): WarmMore.plain(holder, spots))
	if second:
		steps.append(func():   # floor 2, the Frozen Ossuary
			Props._mesh(holder, Props._ice_block()).position = spots[25] + Vector3(0.6, 0, 0.6)
			Props._mesh(holder, Props._frost_urn()).position = spots[28] + Vector3(0.6, 0, 0.6)
			IcePatch.warm(holder, spots[22] + Vector3(0, 0, 0.6)))
	if not core: soon.append(func(): WarmMore.later(holder, spots))
	if not core: later.append(func():
		var props := [Props._skull_pile(true), Props._skull_pile(false), Props._crystals(), Props._icicles(), Props._brazier(), Props._grate(),
			Props._kelp_column(), Props._spout()]
		for i in props.size():
			Props._mesh(holder, props[i]).position = spots[5 + i] + Vector3(0, 0, -0.6)
		U.floor_quad(holder, Vector2(1, 1), Props._splash_mat(), spots[14] + Vector3(0, 0.03, 0))
		U.floor_quad(holder, Vector2(1, 1), Props._foam_mat(), spots[16] + Vector3(0, 0.03, 0))
		U.box(holder, Vector3(1, 0.6, 0.3), Tidecaller._foam_material(), spots[15] + Vector3(0, 0.3, 0)))
	# Version 243, Frostfall: the timber post, a snowball, a frost ring, a brazier with its
	# warm ring, the ring of cold round the hero and the block of ice.
	if not core: later.append(func():
		var post := MeshInstance3D.new()
		post.mesh = Props.timber_post()
		holder.add_child(post)
		post.position = spots[2] + Vector3(0, 0, -0.6)
		var ball := MeshInstance3D.new()
		ball.mesh = Snowball._mesh()
		holder.add_child(ball)
		ball.position = spots[3] + Vector3(0, 0.4, 0)
		FrostRing.warm_up(holder, spots[1])
		Blizzard.warm_up(holder, spots[4]))
	# The Sandfall Tomb (version 247): a sandfall (its falling-sand shader and the dust where
	# it lands) and a lotus column.
	if not core: later.append(func():
		var fall := Node3D.new()
		holder.add_child(fall)
		fall.position = spots[25] + Vector3(0, 0, -0.6)
		Props._add_sandfall(fall)
		Props._mesh(holder, Props.lotus_column()).position = spots[26] + Vector3(0, 0, -0.6))
	# The Whispering Library (version 249): a lectern with its flying pages (their shader turns
	# them) and a bookcase pillar.
	if not core: later.append(func():
		var lect := Node3D.new()
		holder.add_child(lect)
		lect.position = spots[27] + Vector3(0, 0, -0.6)
		Props._mesh(lect, Props._lectern())
		Props._add_pages(lect, Vector3.ZERO)
		Props._mesh(holder, Props.bookcase_column()).position = spots[28] + Vector3(0, 0, -0.6))
	# The Clockwork Foundry (version 250): an iron column with its turning gear collar (the
	# moving-metal shader) and a piston pumping.
	if not core: later.append(func():
		var col := Node3D.new()
		holder.add_child(col)
		col.position = spots[29] + Vector3(0, 0, -0.6)
		Props.add_iron_column(col)
		var pis := Node3D.new()
		holder.add_child(pis)
		pis.position = spots[24] + Vector3(0, 0, 0.6)
		Props._add_piston(pis))
	# The Starfall Abyss (version 255): a broken column floating apart and a standing stone's
	# floating top (the floating-stone shader), and a brazier of cold star fire.
	if not core: later.append(func():
		var col := Node3D.new()
		holder.add_child(col)
		col.position = spots[27] + Vector3(0.6, 0, -0.6)
		Props.add_drift_column(col)
		var stone := Node3D.new()
		holder.add_child(stone)
		stone.position = spots[26] + Vector3(0.6, 0, 0.6)
		Props._add_monolith(stone)
		Props._add_star_brazier(stone))
	# Version 256, each floor its own cover: the Frozen Ossuary's block of clear ice with a
	# skeleton frozen inside and its frosted urn of skulls (see-through ice); version 262, the
	# Whispering Library's hourglass (see-through glass).
	if not core: later.append(func():
		Props._mesh(holder, Props._ice_block()).position = spots[25] + Vector3(0.6, 0, 0.6)
		Props._mesh(holder, Props._frost_urn()).position = spots[28] + Vector3(0.6, 0, 0.6)
		Props._mesh(holder, Props._hourglass()).position = spots[29] + Vector3(0.6, 0, 0.6))
	# The Glowcap Grotto (version 128): its mushrooms and shelf fungus, the glow under them,
	# a spore cloud, crawling roots and the Sporemother's pod.
	if core: steps.append(func():
		Props._mesh(holder, Props._skull_pile(true)).position = spots[5] + Vector3(0, 0, -0.6)
		Props._mesh(holder, Props._skull_pile(false)).position = spots[6] + Vector3(0, 0, -0.6))
	if not core: later.append(func():
		Props._mesh(holder, Props._mushroom_clump()).position = spots[21]
		Props._mesh(holder, Props._shelf_fungus()).position = spots[22]
		Props._glow_pool(holder, 1.0)
		SporeCloud.spawn(spots[23], 1.0, 0.5)
		RootCrawl._burst(spots[23] + Vector3(0.5, 0, 0), 1.0, 0.2)
		var pod := U.sphere(holder, 0.28, U.mat(Color(1.0, 0.42, 0.82), 0.4, 0.7))
		pod.position = spots[24] + Vector3(0, 1, 0))
	# Version 271: the Hush Keeper's circle of letters, sealed, with its curtain of light.
	if not core: later.append(func():
		HushCircle.warm(holder, spots[22] + Vector3(0, 0.035, 0)))
	# Version 274: the Sand Pharaoh's sand (pouring, and in mounds), sunbeam and scarabs.
	if not core: later.append(func():
		SandMound.warm(holder, spots[21] + Vector3(0, 0, 0.6))
		SandPharaoh.warm(holder, spots[23] + Vector3(0, 0, 0.6)))
	# Version 284: the Sandfall Tomb's quicksand pits.
	if not core: later.append(func():
		Quicksand.warm(holder, spots[24] + Vector3(0, 0, 0.6)))
	# Version 285: the Amethyst Mine's gas vent and cloud.
	if not core: later.append(func():
		MineGas.warm(holder, spots[23] + Vector3(0, 0, 0.6)))
	# Version 286: the Whispering Library's rolling bookcase on its rails.
	if not core: later.append(func():
		RollingStacks.warm(holder, spots[22] + Vector3(0, 0, 0.6)))
	# Version 287: the Clockwork Foundry's magnet coil, lit.
	if not core: later.append(func():
		ElectroMagnet.warm(holder, spots[24] + Vector3(0, 0, 0.6)))
	# Version 288: the Starfall Abyss's loose plate and the void under it.
	if not core: later.append(func():
		FallingPlates.warm(holder, spots[21] + Vector3(0, 0, 0.6)))
	# Version 290: the Frozen Ossuary's black ice.
	if not core: later.append(func():
		IcePatch.warm(holder, spots[22] + Vector3(0, 0, 0.6)))
	# Version 291: the Ember Catacomb's fire seam, burning.
	if not core: later.append(func():
		FireSeam.warm(holder, spots[23] + Vector3(0, 0, 0.6)))
	# Version 292: the Glowcap Grotto's bounce cap.
	if not core: later.append(func():
		BounceCap.warm(holder, spots[24] + Vector3(0, 0, 0.6)))
	# Version 293: the Drowned Vault's tide.
	if not core: later.append(func():
		TideSurge.warm(holder, spots[25] + Vector3(0, 0, 0.6)))
	# Version 275: the Crystal Tyrant's spires (standing and cracking), ripple and cart.
	if not core: later.append(func():
		CrystalTyrant.warm(holder, spots[22] + Vector3(0, 0, 0.6)))
	# Version 276: the Archivist's page wings, a flying book, a footprint of its Retelling
	# and a burnt stroke of its words.
	if not core: later.append(func():
		Archivist.warm(holder, spots[21] + Vector3(0, 0, 0.6)))
	# Version 281: the Forgemaster's press, saw blade, ingot, running belt and pendulum.
	if not core: later.append(func():
		Forgemaster.warm(holder, spots[23] + Vector3(0, 0, 0.6)))

	# Lantern Night, only while it runs (other weeks every phone would wait for looks
	# it never sees): its two skeletons, the dragon, the paper lanterns and their halos, the
	# incense smoke, the city below and a rocket's streak. The short warm-up draws them too, since
	# the phone may have drawn everything else for this build before the event began.
	if Events.active() and Events.lantern() and not Game.first_run_pending() and not second:
		steps.append(func():
			for i in 2:
				var e := Enemy.create(["c", "R"][i], holder, spots[22 + i])
				e._spawn_timer = 0.0
				if e._bar:
					e._bar.reveal()
				if e.visual:
					e.visual.set_thin(1)
				foes.append(e))
		steps.append(func():
			var d := DragonShow.new()
			holder.add_child(d)
			d.scale = Vector3.ONE * 0.4
			d.position = spots[24]
			LanternDress.put(holder, "SmallLantern", spots[25] + Vector3.UP)
			LanternDress.put(holder, "Pillar", spots[26])
			LanternDress._halos(holder, [spots[25] + Vector3.UP] as Array[Vector3])
			U.floor_quad(holder, Vector2(1, 1), LanternDress._city(), spots[27] + Vector3(0, 0.05, 0))
			var smoke := U.floor_quad(holder, Vector2(1, 1), LanternDress._smoke(), spots[28] + Vector3(0, 1.0, 0))
			smoke.rotation = Vector3.ZERO
			var s := Firework.streak(Firework.COLS[0])
			holder.add_child(s)
			s.position = spots[29] + Vector3.UP)
		# What its looks and its Red Envelope draw (Dec 23 2026): the two sculpted dragons, the
		# paper lanterns and fireworks of the glows, the envelope with its cloud and gold print.
		steps.append(func():
			for i in 5:
				var fx: Node3D = [LanternLooks.paper_dragon(1.0, false), LanternLooks.jade_dragon(1.0, false),
					LanternLooks.Lamps.new(true), LanternLooks.Bursts.new(true), LanternLooks.Pearls.new(true)][i]
				holder.add_child(fx)
				fx.position = spots[20 + i]
				fx.scale = Vector3.ONE * 0.6)
		steps.append(func():
			var layer := CanvasLayer.new()   # (behind the loading screen, as the chest and pedestal above)
			layer.layer = -1
			Game.add_child(layer)
			made.append(layer)
			var stage := HeroStage.new(Vector2(240, 300))
			layer.add_child(stage)
			stage.show_hero(HeroStyle.dressed(Heroes.LIST[0], {"head": "lion_head", "outfit": "lion_dance", "glow": "lanterns", "aura": "paper_dragon"}))
			stage.set_active(true)
			var gift := ChestShow.new()
			gift.size = Vector2(240, 240)
			gift.position = Vector2(250, 0)
			layer.add_child(gift)
			gift.casket_look(true)
			gift.reset()
			gift.open_up(Color(1.0, 0.8, 0.3), 2, true)
			gift.warm())

	# Bone Feast, only while it runs (build 973): the Glutton, the hall's dishes, its post,
	# floor and wall, the bones with their ring and his circles.
	if FeastHall.live() and not Game.first_run_pending() and not second:
		steps.append(func():
			var e := Enemy.create("E", holder, spots[22])
			e._spawn_timer = 0.0
			foes.append(e)
			FeastHall.warm(holder, [spots[23], spots[24], spots[25]]))
	# And Hunter's Week's (build 984): the Bone Stag, the wood, its floor and wall, the ghosts.
	if HuntHall.live() and not Game.first_run_pending() and not second:
		steps.append(func():
			var e := Enemy.create("H", holder, spots[22])
			e._spawn_timer = 0.0
			foes.append(e)
			HuntHall.warm(holder, [spots[23], spots[24], spots[25]]))

	steps.append_array(soon)
	steps.append_array(later)
	steps.append_array(looks_last)

	# Draw each batch for two frames. Frames, not frame_post_draw: that signal never comes
	# without a screen (robot test runs).
	if from > 0:
		print("[warmup] carrying on from step %d of %d" % [from, steps.size()])
	# Version 568 (report check of Dec 2): a brand-new player's first launch waits 8 s at
	# most (new installs saw the title 17-38 s after opening, and some left before it).
	var budget := 8000 if core and Game.first_run_pending() else (SECOND_MS if second else BUDGET_MS)
	var took: Array[Vector2i] = []   # (each step's ms and its number)
	var noted := -1000
	# Dec 31 2026 (Jesse's Fold, build 992: the app died at "loading 67/68" on every launch, so
	# the game never opened): a step that killed the last launch of this build is skipped from
	# then on. What it would have prepared is prepared the first time it is drawn instead.
	var skip := _skipped(steps.size())
	for n in range(mini(from, steps.size()), steps.size()):
		if skip.has(n):
			print("[warmup] skipping step %d: it closed the game last time" % (n + 1))
			continue
		# Version 167: never more than 12 s (9 since Dec 23 2026). A phone this slow (or one of Google's test phones,
		# drawing in software) would wait up to a minute; whatever is left is prepared the
		# first time it is drawn instead, with a short pause then, or by the next launch
		# (version 221: it carries on from this step).
		if Time.get_ticks_msec() - started > budget:
			print("[warmup] stopped at step %d of %d (over %d ms)" % [n, steps.size(), budget])
			finished = false
			last_stop = n
			break
		Game.loading = "loading %d/%d" % [n + 1, steps.size()]
		var step_ms := Time.get_ticks_msec()
		if step_ms - noted > 400:
			# If a phone dies while loading, the report says at which step. (It writes the save, so
			# a quick phone, drawing several steps in this time, doesn't do it at every one.)
			noted = step_ms
			Game.note_spot()
		var foes_before := foes.size()
		var looks_before := looks.size()
		var heroes_before := heroes.size()
		steps[n].call()
		# Shots, warnings, fire and pickups land in the room: they mustn't hurt or be collected.
		for c in _new(room, old_room) + _new(Game.world, old_world):
			if not made.has(c):
				made.append(c)
				if c.get_parent() == room and c != holder:
					c.process_mode = Node.PROCESS_MODE_DISABLED
		bar.progress((n + 1.0) / (steps.size() + 1.0), Time.get_ticks_msec() - started)
		for i in 2:
			await tree.process_frame
		# Dec 23 2026 (run reports: the first loading after an update grew from 5 s to 15 s on a
		# Galaxy Fold): what a batch needed drawn has been drawn, so its bodies go out of sight.
		# They used to stay until the end, and by then every frame drew 80 of them. A phone with
		# little memory lets them go altogether (version 568).
		if looks.size() > looks_before:
			for v in looks.slice(looks_before):
				_drawn(v, lean)
			looks.resize(looks_before)
		if foes.size() > foes_before or heroes.size() > heroes_before:
			var batch := foes.slice(foes_before)
			for e in batch:
				if is_instance_valid(e):
					e.take_damage(1.0, Vector3.ZERO, 0.0)   # (their white hit flash, drawn now)
					if e._bar:
						# Half-empty and low enough to be in view (they float above tall skeletons).
						e._bar.process_mode = Node.PROCESS_MODE_DISABLED
						e._bar.visible = true
						e._bar.global_position = e.global_position + Vector3(0, 1.0, 0.5)
						e._bar._fill.scale = Vector3(0.5, 1, 1)
			for i in range(heroes_before, heroes.size()):
				heroes[i].soft_flash = i == 1   # so a boss's softer flash is ready too
				# Version 217 (review 3 fix #6): and the hero's red rim flash (v216), on the last one
				# (the only one in the short warm-up), so the first hit in a run never stutters.
				heroes[i].hero_flash = i == heroes.size() - 1 and i != 1
				heroes[i].hit()
			for i in 2:
					await tree.process_frame
			for e in batch:
				if is_instance_valid(e):   # (a freed one can't even be handed over: a script error)
					_drawn(e, lean)
			for i in range(heroes_before, heroes.size()):
				_drawn(heroes[i], false)
			foes.resize(foes_before)
		took.append(Vector2i(Time.get_ticks_msec() - step_ms, n + 1))

	made += _new(Game.world, old_world).filter(func(c): return not made.has(c))
	for i in 3:
		await tree.process_frame
	bar.progress(1.0, Time.get_ticks_msec() - started)
	Game.loading = ""

	# (Dec 23 2026: numbers wait hidden to be used again, so one shown here may be older than
	# the warm-up and not in `made`: "2469135781" floated over floor 2's first room)
	DamageNumber.clear_all()
	for c in made:
		if is_instance_valid(c):
			c.queue_free()
	if not shared:
		if second:
			bar.finish(0.3)   # (the new floor is built and fades in after it)
		else:
			bar.queue_free()   # (the launch one is faded into the title by the game)
	# (hard pass fix 1c: the warmed place dress, see-through copies and centre piece aren't kept
	# for the title; let go once everything drawn with them is gone, a frame later)
	await tree.process_frame
	FoeSculpt.forget()
	CentrePiece.forget()
	busy = false
	AudioServer.set_bus_mute(bus, muted)
	last_ms = Time.get_ticks_msec() - started
	last_core = core
	took.sort()
	took.reverse()
	last_slow = "" if finished else "stopped at %d of %d, " % [last_stop, steps.size()]
	last_slow += "slowest steps " + ", ".join(took.slice(0, 3).map(func(t: Vector2i): return "%d: %d ms" % [t.y, t.x]))
	print("[warmup] %d ms%s, graphics %d MB (textures %d MB), %s" % [last_ms, " (first floor only)" if core else "",
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0), last_slow])
	return finished


## A warmed body that has been drawn: out of sight for the rest of the warm-up (or gone).
static func _drawn(n: Node3D, gone: bool) -> void:
	if not is_instance_valid(n):
		return
	if gone:
		n.queue_free()
	else:
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED


## What was added under `parent` since the warm-up began (only that is removed afterwards).
static func _new(parent: Node, old: Dictionary) -> Array:
	return parent.get_children().filter(func(c): return not old.has(c.get_instance_id()))


static func _ids(parent: Node) -> Dictionary:
	var ids := {}
	for c in parent.get_children():
		ids[c.get_instance_id()] = true
	return ids
