class_name Sfx
extends Node
## Sound effects: real CC0 recordings in audio/sfx (Kenney's packs, plus creature cries and
## fire from OpenGameArt; see audio/sfx/CREDITS.md), named <sound>_<n>.ogg, one picked at
## random each time. The code-made sounds below are only fallbacks for a sound with no files;
## the Frost Wraith's cry and beam and the Cinder Skeleton's burst ("wraith", "beam",
## "ignite") are files only. The low-health heartbeat ("heart") is code-made on purpose.
## Game sounds play through the "Effects" bus (a short crypt echo); menu sounds and the
## announcer skip it (see make_buses).

## Code-made sounds are worked out at CD quality (version 136; was 22050).
const RATE := 44100

static var _instance: Sfx
var _clips := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


static var enabled := true

## Most copies of one sound allowed to start in a single frame. A big crowd dying at once
## used to start ten copies of "die" and cut off every other sound in the 10-player pool.
const PER_FRAME := {"hit": 2, "shoot": 2, "die": 3, "voice": 1, "cracker": 2, "clack": 1,
		"shoot_rogue": 2, "shoot_knight": 2, "shoot_barbarian": 2, "shoot_mage": 2, "step": 1}
static var _frame := -1
static var _started := {}

## Sounds that are the game talking to the player (menus, the announcer) skip the echo.
const DRY := ["click", "play", "whoosh", "upgrade", "victory", "vo_prepare", "vo_win", "vo_lose", "vo_combo", "voice",
		"chest_rattle", "chest_snap", "chest_lid", "chest_coins", "chest_tick"]


## First 30 seconds polish (Dec 16 2026): every button taps on touch (Hud.button), and many
## screens also play "click" when the press lands, so one tap would sound twice. A menu
## sound within UI_GAP of the last one is left out.
const UI := ["click", "play"]
const UI_GAP := 0.35
static var _ui_at := -10.0


static func play(sound: String, volume := 1.0, pitch := 1.0) -> void:
	if not enabled or _instance == null:
		return
	if sound in UI:
		var now := Time.get_ticks_msec() / 1000.0
		if now - _ui_at < UI_GAP:
			return
		_ui_at = now
	if not _instance._clips.has(sound):
		# Version 251: a skeleton family's own death ("die_frost") or a boss's own roar
		# ("roar_lich") falls back to the shared one when it has no files.
		var base := sound.get_slice("_", 0)
		if (base != "die" and base != "roar") or not _instance._clips.has(base):
			return
		sound = base
	var group := "die" if sound.begins_with("die") else sound   # every death shares the cap of 3
	if PER_FRAME.has(group):
		var f := Engine.get_process_frames()
		if f != _frame:
			_frame = f
			_started.clear()
		var n: int = _started.get(group, 0)
		if n >= PER_FRAME[group]:
			return
		_started[group] = n + 1
	var clip = _instance._clips[sound]
	_instance._start(clip.pick_random() if clip is Array else clip, &"Master" if sound in DRY else &"Effects", volume, pitch)


## Whether `sound` has anything to play (a hero's own shot falls back to "shoot").
static func has(sound: String) -> bool:
	return _instance != null and _instance._clips.has(sound)


## A hero's recorded line (build 989, Heroes.speak): dry, like the announcer, and only one at a
## time (a new line cuts the last one off, so two never talk over each other).
static var _voice_player: AudioStreamPlayer

static func play_voice(stream: AudioStream, volume := 1.0) -> void:
	if not enabled or _instance == null or stream == null:
		return
	if _voice_player == null or not is_instance_valid(_voice_player):
		_voice_player = AudioStreamPlayer.new()
		_voice_player.bus = &"Master"
		_instance.add_child(_voice_player)
	_voice_player.stream = stream
	_voice_player.volume_db = linear_to_db(volume)
	_voice_player.play()


## Plays a sound made elsewhere (the room tone's drips and pops) through the echo.
static func play_stream(stream: AudioStream, volume := 1.0, pitch := 1.0) -> void:
	if enabled and _instance != null and stream != null:
		_instance._start(stream, &"Effects", volume, pitch)


func _start(stream: AudioStream, bus: StringName, volume: float, pitch: float) -> void:
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.bus = bus
	p.volume_db = linear_to_db(volume * randf_range(0.85, 1.0))
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()


func _ready() -> void:
	_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	make_buses()
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

	# Recorded and pre-made files first; a sound is only worked out here when it has none
	# (version 136: the code-made ones are saved as files by tools/audio, so start-up is quicker).
	_load_samples()
	_make("shoot", 0.12, func(t): return _sweep(t, 900, 300) * _env(t, 0.12) * 0.3)
	_make("hit", 0.1, func(t): return (_noise() * 0.6 + _square(t, 140) * 0.4) * _env(t, 0.1) * 0.45)
	_make("die", 0.3, func(t): return (_noise() * 0.7 + _sweep(t, 400, 60) * 0.3) * _env(t, 0.3) * 0.5)
	_make("hurt", 0.25, func(t): return _square(t, 110 - t * 200) * _env(t, 0.25) * 0.35)
	_make("door", 0.6, func(t): return (_noise() * 0.3 + _square(t, 55) * 0.2) * _env(t, 0.6) * 0.5)
	_make("upgrade", 0.45, func(t): return (_sine(t, 523) + _sine(t, 784 if t > 0.15 else 659)) * _env(t, 0.45) * 0.22)
	_make("warn", 0.15, func(t): return _sine(t, 1200) * _env(t, 0.15) * 0.12)
	_make("boom", 0.5, func(t): return _noise() * _env(t, 0.5) * 0.55)
	_make("roar", 1.1, func(t): return (_square(t, 70 + sin(t * 30) * 8) * 0.5 + _noise() * 0.3) * _env(t, 1.1) * 0.5)
	_make("coin", 0.18, func(t): return (_sine(t, 1320 if t > 0.05 else 990)) * _env(t, 0.18) * 0.25)
	_make("click", 0.06, func(t): return _sine(t, 700) * _env(t, 0.06) * 0.25)
	_make("dash", 0.22, func(t): return (_noise() * 0.6 + _sweep(t, 300, 1400) * 0.25) * _env(t, 0.22) * 0.4)
	_make("slam", 0.9, func(t): return (_sweep(t, 120, 35) * 0.7 + _noise() * 0.35 * exp(-t * 8.0)) * _env(t, 0.9) * 0.6)
	# Version 233: the Knight's sword swing (a quick whoosh) and his shield stopping a shot
	# (a bright clang of steel).
	_make("swing", 0.22, func(t): return (_noise() * 0.75 * exp(-pow((t - 0.06) / 0.045, 2.0)) + _sweep(t, 520, 160) * 0.22 * exp(-t * 14.0)) * _env(t, 0.22) * 0.55)
	_make("block", 0.45, func(t): return (_sine(t, 1180) * 0.4 + _sine(t, 1730) * 0.3 + _sine(t, 2610) * 0.18 + _sine(t, 3920) * 0.1 * exp(-t * 20.0) + _noise() * exp(-t * 70.0) * 0.7) * exp(-t * 8.0) * clampf(t / 0.002, 0.0, 1.0) * 0.45)
	# Version 234: the Barbarian catching his axe: a dull slap of a handle into a palm.
	_make("catch", 0.18, func(t): return (_sine(t, 150.0 - t * 260.0) * 0.6 * exp(-t * 30.0) + _noise() * exp(-t * 95.0) * 0.55) * clampf(t / 0.002, 0.0, 1.0) * 0.55)
	# Version 235: the Mage letting a charged orb go: a rising whoosh.
	_make("cast", 0.32, func(t): return (_sweep(t, 260, 980) * 0.35 + _noise() * 0.25 * exp(-t * 12.0)) * _env(t, 0.32) * 0.5)
	# Version 243: a blizzard's first gust: a rush of wind that swells and falls away.
	_make("gust", 1.5, func(t): return (_noise() * 0.6 * sin(PI * minf(t / 1.5, 1.0)) * (0.7 + 0.3 * sin(t * 23.0)) + _sweep(t, 180, 520) * 0.12 * exp(-t * 2.0)) * _env(t, 1.5) * 0.5)
	_make("crack", 0.35, func(t): return (_noise() * exp(-t * 30.0) * 0.9 + _square(t, 220 - t * 300) * 0.3 * exp(-t * 10.0) + _sine(t, 1760) * 0.25 * exp(-t * 12.0)) * _env(t, 0.35) * 0.6)
	# A heartbeat for low health (code-made on purpose: two soft low thumps).
	# Water: a wash of noise that dies away with a little rising bloop (the Drowned Vault).
	_make("splash", 0.5, func(t): return (_noise() * exp(-t * 7.0) * 0.55 + _sweep(t, 260, 760) * exp(-t * 16.0) * 0.3) * _env(t, 0.5) * 0.5)
	# Version 128, the Glowcap Grotto: a soft "pff" of spores (breathy noise that swells and
	# dies, over a low hollow pop), and roots tearing through the floor (a creak that bends
	# down, under crackling grit).
	_make("spore", 0.55, func(t): return (_noise() * (1.0 - exp(-t * 60.0)) * exp(-t * 7.5) * 0.5 \
			+ _sine(t, 150.0 - t * 120.0) * exp(-t * 18.0) * 0.45 + _sine(t, 620.0 + t * 300.0) * exp(-t * 26.0) * 0.12) * _env(t, 0.55) * 0.6)
	_make("roots", 0.6, func(t): return (_square(t, 95.0 - t * 60.0 + sin(t * 70.0) * 9.0) * 0.28 * exp(-t * 3.5) \
			+ _noise() * (0.35 + 0.4 * float(sin(t * 210.0) > 0.7)) * exp(-t * 6.0) * 0.6) * _env(t, 0.6) * 0.55)
	# Version 304 (Supercell review): two sounds that were asked for but never made, so the
	# Archivist's Turning Page slammed in silence and snowballs and the Gift Thief made no
	# sound. "book_slam": a huge book shutting (a deep thump, a slap of leather, a flutter of
	# pages after it). "pff": a short soft puff of snow.
	_make("book_slam", 0.8, func(t): return (_sweep(t, 95, 38) * 0.75 * exp(-t * 5.0) + _noise() * exp(-t * 55.0) * 0.9 \
			+ _noise() * 0.22 * float(sin(t * 180.0) > 0.2) * exp(-pow((t - 0.2) / 0.12, 2.0))) * _env(t, 0.8) * 0.65)
	_make("pff", 0.22, func(t): return (_noise() * (1.0 - exp(-t * 90.0)) * exp(-t * 16.0) * 0.6 \
			+ _sine(t, 240.0 - t * 300.0) * exp(-t * 30.0) * 0.25) * _env(t, 0.22) * 0.5)
	# Version 307: Static Shots' spark of lightning, a short electric snap.
	_make("zap", 0.2, func(t): return (_square(t, 1500.0 - t * 4000.0) * 0.35 + _noise() * 0.55) * exp(-t * 24.0) * _env(t, 0.2) * 0.55)
	_make("heart", 0.5, func(t): return (_thump(t) + _thump(t - 0.17) * 0.7) * 0.8)
	# Version 122: a short tick for numbers counting up, and a rising three-note sting for
	# Epic and Legendary drops.
	_make("tick", 0.04, func(t): return _sine(t, 1800) * _env(t, 0.04) * 0.18)
	_make("sting", 1.0, func(t): return (_sine(t, 659) * float(t < 0.18) + _sine(t, 880) * float(t >= 0.18 and t < 0.36) \
			+ (_sine(t, 1047) + _sine(t, 1319) * 0.6) * float(t >= 0.36)) * _env(t, 1.0) * 0.22)
	# Version 129: the heroes' chatter. Not words: little sung syllables, one every few
	# letters while a hero's speech bubble types out, at that hero's own pitch (Heroes.LIST
	# "voice"). Three vowel colours, picked at random, so a line sounds like talk.
	var vowels := [[1.0, 2.6], [1.0, 3.4], [1.0, 1.9]]
	var syllables := []
	for v in (vowels if not _clips.has("voice") else []):
		var f1: float = 300.0 * v[0]
		var f2: float = 300.0 * v[1]
		syllables.append(_synth(0.075, func(t): return (_sine(t, f1 + t * 400.0) * 0.55 + _square(t, f1 + t * 400.0) * 0.12 \
				+ _sine(t, f2) * 0.25) * minf(t * 160.0, 1.0) * exp(-t * 22.0) * 0.5))
	if not _clips.has("voice"):
		_clips["voice"] = syllables
	# Version 131: a look's reveal on the pedestal: two bright rising tones that shimmer,
	# over a soft swell of air.
	_make("shimmer", 1.1, func(t): return (_sine(t, 1568.0 + t * 500.0) * (0.55 + 0.45 * sin(t * 90.0)) * 0.35 \
			+ _sine(t, 2093.0 + t * 700.0) * (0.55 + 0.45 * sin(t * 70.0 + 1.3)) * 0.22 \
			+ _noise() * (1.0 - exp(-t * 6.0)) * exp(-t * 4.0) * 0.12) * _env(t, 1.1) * 0.35)
	_make("victory", 1.2, func(t): return (_sine(t, 523) + _sine(t, 659) * float(t > 0.3) + _sine(t, 784) * float(t > 0.6)) * _env(t, 1.2) * 0.2)


## Works out a sound in code, unless a file for it was loaded.
func _make(sound: String, seconds: float, wave: Callable) -> void:
	if not _clips.has(sound):
		_clips[sound] = _synth(seconds, wave)


## Looks for audio/sfx/<name>_0.ogg, _1.ogg ... and uses them instead of the synth.
func _load_samples() -> void:
	# Version 136: each hero's own shot (made by tools/audio/design.py from Kenney's
	# recordings layered with made sounds): the Rogue's crossbow, the Knight's sword wave, the
	# Barbarian's spinning axe and the Mage's chiming orb.
	for sound in ["shoot", "shoot_rogue", "shoot_knight", "shoot_barbarian", "shoot_mage", "hit", "die", "hurt", "door", "upgrade", "coin", "click", "dash", "slam", "crack", "pickup",
			"warn", "boom", "roar", "victory", "wraith", "beam", "ignite", "vo_prepare", "vo_win", "vo_lose", "vo_combo",
			"splash", "spore", "roots", "heart", "tick", "sting", "shimmer", "voice",
			# Version 137: the Bone Drop chest's own sounds (tools/audio/chest.py).
			"chest_rattle", "chest_snap", "chest_lid", "chest_coins", "chest_tick",
			# Version 155: the Crypt Race's own sounds (tools/audio/race.py).
			"race_count", "race_go", "race_lead", "race_lost", "race_surge", "race_hit", "race_final", "race_win", "race_lose",
			# Version 251: each skeleton family's own death and each boss's own roar
			# (tools/audio/voices.py; see Enemy.die_sound and roar_sound).
			"die_armour", "die_archer", "die_mage", "die_spider", "die_frost", "die_cinder", "die_drowned",
			"die_spore", "die_root", "die_bat", "die_howler", "die_shade", "die_snow", "die_bell", "die_thief", "die_void", "die_clock", "die_hush",
			# Version 271: the Hush Keeper's quill writing its circle, and the hush as it closes.
			"quill", "hush",
			# Version 272: the Geode Guard: shots clinking off its geode, and its death.
			"clink", "die_geode",
			# Version 273: the Tomb Mummy: its bandage lashing out, torn by a dash, and its death.
			"lash", "snap", "die_mummy",
			# Version 274: the Sand Pharaoh: sand pouring down, its scarab swarm skittering.
			"sandfall", "scarab",
			# Version 275: the Crystal Tyrant: spires of crystal bursting up, crystal smashing,
			# its runaway mine carts.
			"crystal_rise", "shatter", "cart",
			# Version 276: the Archivist: its books flapping, its written words burning, ink
			# splashing (its retold footprints, its ink double), a page torn out.
			"flutter", "burn_word", "ink", "tear",
			# Version 281: the Forgemaster: its presses stamping, its saw blades, its conveyor
			# belts, its pendulum swinging.
			"press", "saw", "belt", "pendulum",
			# First 30 seconds polish (Dec 16 2026): menu taps, PLAY and screens opening
			# (tools/audio/ui.py).
			"whoosh", "play",
			# Lantern Night (Dec 2026): the paper dragon's drums, its firecrackers, rockets, the
			# Lion Dancer's jaws, Ninelink's roar; and Death's swing, which had no sound.
			"dance", "cracker", "rocket", "clack", "swing", "roar_dragon", "roar_glutton", "burp", "chomp", "gulp", "choke",
			# Hunter's Week (build 984, tools/blender/code_sculpt/hunt/sounds.py): the Bone Stag, its hooves, trees, the horn, the hounds.
			"bellow", "hoof", "antler_hit", "treefall", "horn", "hound",
			# Higgsfield sound pack (build 988): the Ghost Hound's bones (it had no sound at all), the boss
			# chest's magic (it fell back to "pickup"), and recorded versions of six code-made beeps.
			"bones", "magic", "block", "cast", "catch", "zap", "book_slam", "gust",
			# Build 989: each boss says one of two lines as its card comes up (game.gd _boss_intro).
			"taunt_king", "taunt_lich", "taunt_colossus", "taunt_spore", "taunt_pharaoh", "taunt_tide", "taunt_tyrant",
			"taunt_archivist", "taunt_forge", "taunt_star", "taunt_dragon", "taunt_glutton", "taunt_krampus", "taunt_queen",
			"roar_king", "roar_lich", "roar_colossus", "roar_tide", "roar_spore", "roar_queen", "roar_krampus", "roar_star", "roar_pharaoh", "roar_tyrant", "roar_archivist", "roar_forge",
			# Fix 4 of the Jan 1 2027 review: the hero's footsteps (Hero._footsteps; tools/audio/
			# higgsfield/room_tone.py), six walking and four running steps on stone.
			"step"]:
		var found := []
		for i in 10:
			var path := "res://audio/sfx/%s_%d.ogg" % [sound, i]
			if not ResourceLoader.exists(path):
				break
			found.append(load(path))
		if not found.is_empty():
			_clips[sound] = found


func _synth(seconds: float, wave: Callable) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := clampf(wave.call(i / float(RATE)), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


## Coins picked up in quick succession chime up a major scale; a pause starts it again.
const COIN_SCALE := [0, 2, 4, 5, 7, 9, 11, 12]
static var _coin_step := 0
static var _coin_at := -10.0

static func coin(volume := 1.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_coin_step = mini(_coin_step + 1, COIN_SCALE.size() - 1) if now - _coin_at < 0.45 else 0
	_coin_at = now
	play("coin", volume, pow(2.0, COIN_SCALE[_coin_step] / 12.0))


## Two buses under Master. "Effects" has a short, quiet echo, as if the sounds bounce off
## crypt stone, then a low-pass filter that dulls everything for a moment in slow motion.
## "Music" has a low-pass filter that Music turns down to muffle the music (and the room
## tone) while the game is paused, a blessing is being picked or the death screen shows.
## Music works both filters and switches each off when it's not in use.
static func make_buses() -> void:
	if AudioServer.get_bus_index(&"Effects") == -1:
		var echo := AudioEffectReverb.new()
		echo.room_size = 0.5
		echo.damping = 0.6
		echo.spread = 0.6
		echo.hipass = 0.2
		echo.predelay_msec = 35.0
		echo.predelay_feedback = 0.15
		echo.dry = 1.0
		echo.wet = 0.14
		_add_bus(&"Effects", echo)
		var dull := AudioEffectLowPassFilter.new()
		dull.cutoff_hz = 20000.0
		var fx := AudioServer.get_bus_index(&"Effects")
		AudioServer.add_bus_effect(fx, dull)
		AudioServer.set_bus_effect_enabled(fx, 1, false)
	if AudioServer.get_bus_index(&"Music") == -1:
		var low := AudioEffectLowPassFilter.new()
		low.cutoff_hz = 20000.0
		_add_bus(&"Music", low)
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(&"Music"), 0, false)


static func _add_bus(bus_name: StringName, effect: AudioEffect) -> void:
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, &"Master")
	AudioServer.add_bus_effect(i, effect)


static func _thump(t: float) -> float:
	if t < 0.0:
		return 0.0
	# 62 Hz is felt in headphones; the overtones keep it audible on a phone speaker.
	return (sin(TAU * 62.0 * t) * 0.8 + sin(TAU * 124.0 * t) * 0.35 + sin(TAU * 190.0 * t) * 0.15) \
		* clampf(t / 0.004, 0.0, 1.0) * exp(-t * 22.0)


static func _noise() -> float: return randf() * 2.0 - 1.0
static func _sine(t: float, hz: float) -> float: return sin(TAU * hz * t)
static func _square(t: float, hz: float) -> float: return signf(sin(TAU * hz * t))
static func _sweep(t: float, from: float, to: float) -> float: return sin(TAU * lerpf(from, to, t * 4.0) * t)
static func _env(t: float, length: float) -> float: return clampf(t / 0.005, 0.0, 1.0) * pow(1.0 - clampf(t / length, 0.0, 1.0), 2.0)
