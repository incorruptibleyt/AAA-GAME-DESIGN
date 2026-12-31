class_name Heroes
## The heroes you can play. The Rogue is free; the others are unlocked with coins on the
## title screen. To add one: copy an entry in LIST (the KayKit model name goes in "key",
## and "hide" lists the extra weapons in that model you don't want shown). "ring" is the
## hero's own colour: the ring at their feet and the glow around their edges.
## Version 477 (review of 469, fix 8): each hero's shots are in a colour no enemy uses: the
## Barbarian's axes spin in steel (amber rings read as coin gold), the Mage's orbs are
## electric cyan (violet was the Lich's and the Crystal Tyrant's magic).

const LIST := [
	# (v693, review of 686 fix 2: "the Rogue's description runs to 3 lines" on a wide phone: each
	# "text" is under 75 letters now, two lines in the wide Heroes column)
	{"id": "rogue", "difficulty": 2, "title": "Rogue", "text": "The only hero who fights on the run: knives moving, bolts standing still.", "cost": 0,
		"key": "Rogue_Hooded", "hide": ["Knife", "Knife_Offhand", "2H_Crossbow", "Throwable"], "attack_anim": "1H_Ranged_Shoot",
		"body": Color(0.25, 0.45, 0.78), "hood": true, "ring": Color(0.3, 0.6, 1.0),
		"health": 100.0, "move_speed": 5.2, "damage": 12.0, "rate": 1.8, "bolt_speed": 17.0, "bolt_size": 0.22,
		"bolt_color": Color(0.55, 0.85, 1.0), "run_fire": 0.7,
		"special": "Shadow Volley", "special_text": "Three rings of bolts in every direction.",
		# Version 129: names and personality. "about" sits under the name; "pick" lines are
		# said on the Heroes screen, "hello" at the start of a run, "win" over a beaten boss.
		"name": "Wren", "about": "Quick, cheeky and never quiet for long.", "voice": 1.32,
		"pick": ["Quick hands, quicker feet.", "They won't even hear me coming.", "Bones? I'll take the noisy ones."],
		"hello": ["Stay sharp, stay quiet.", "In and out. Easy.", "Let's see what's down here."],
		"win": ["Too easy. Next!", "Didn't even break a sweat.", "Who's counting? Me. I'm counting.", "Next one's mine too.", "Blink and you missed it.", "Bones down. Loot up.", "Is that all the crypt's got?", "Quick and quiet. My favourite."],
		# (v709, 12-critic review of 708: "Wren T-poses on the Victory pedestal": mid-jump her arms
		# fling straight out, which the sculpted body's long arms read as a T-pose; she cheers
		# with the crossbow raised now, then reloads)
		"emote": ["Cheer", "1H_Ranged_Reload"]},
	{"id": "knight", "difficulty": 1, "title": "Knight", "text": "Sword up close, sword waves from afar. Stand still: his shield blocks shots.", "cost": 100,
		"key": "Knight", "hide": ["1H_Sword_Offhand", "Badge_Shield", "Rectangle_Shield", "Spike_Shield", "2H_Sword"],
		"attack_anim": "1H_Melee_Attack_Slice_Horizontal", "body": Color(0.6, 0.62, 0.7), "helmet": true, "ring": Color(1.0, 0.85, 0.35), "sil": Color(1.0, 0.72, 0.16),
		"health": 150.0, "move_speed": 4.7, "damage": 22.0, "rate": 1.0, "bolt_speed": 13.0, "bolt_size": 0.4,
		"bolt_color": Color(1.0, 0.86, 0.5), "pierce": 1, "armor": 0.15, "melee": 2.6, "guard": true,
		"special": "Shield Slam", "special_text": "A huge shockwave that slows and shoves everything nearby.",
		"name": "Sir Bram", "about": "Steady, kind, and polite to a fault.", "voice": 0.86,
		"pick": ["Shield up. I've got you.", "No skeleton gets past me.", "For the living!"],
		"hello": ["Stay behind my shield.", "Steady now. Forward!", "On my honour, we'll clear it."],
		"win": ["Duty done. Onward!", "A fair fight, fairly won.", "Rest now, old bones.", "Stand down, foul thing.", "For the living!", "The crypt grows quieter.", "Shield up, head high.", "One less tyrant below."],
		"emote": ["Block", "Cheer"]},
	{"id": "barbarian", "difficulty": 2, "title": "Barbarian", "text": "Axes fly out and back, cutting both ways. Every kill heals a little.", "cost": 200,
		"key": "Barbarian", "hide": ["1H_Axe_Offhand", "Barbarian_Round_Shield", "2H_Axe", "Mug"], "attack_anim": "Throw",
		"body": Color(0.7, 0.45, 0.3), "horns": true, "ring": Color(0.35, 1.0, 0.5), "shot": Color(0.25, 0.95, 0.42),
		"health": 120.0, "move_speed": 5.0, "damage": 17.0, "rate": 1.2, "bolt_speed": 15.0, "bolt_size": 0.3, "pierce": 1,
		"bolt_color": Color(0.86, 0.94, 1.0), "push": 9.0, "heal_on_kill": 2.0, "boomerang": 6.0,
		"special": "Whirlwind", "special_text": "Spin with your axes, shredding and healing as you go.",
		"name": "Bjorn", "about": "Loud, happy, and hungry for a fight.", "voice": 0.72,
		"pick": ["MORE SKELETONS! MORE! MORE!", "I'll crack every bone in here!", "Axes ready. Belly full. GO!"],
		"hello": ["Come out, bones! Bjorn is here!", "Smells like a fight. Good!", "Last one down is a skeleton!"],
		"win": ["HA! Who's next?!", "That one was crunchy!", "Bring me a bigger one!", "MORE!", "Smashed it flat!", "Nice crown. Mine now.", "Bones for breakfast!", "Again! AGAIN!"],
		# (v709, same review: "Bjorn's arms stay out for about 1.5 s": the spin holds both arms
		# out level; he cheers first now, then chops)
		"emote": ["Cheer", "2H_Melee_Attack_Chop"]},
	{"id": "mage", "difficulty": 3, "title": "Mage", "text": "Fragile. Orbs blast whole groups. Move to charge: the next orb is huge.", "cost": 300,
		"key": "Mage", "hide": ["Spellbook", "Spellbook_open", "1H_Wand"], "attack_anim": "Spellcast_Shoot",
		"body": Color(0.45, 0.3, 0.75), "hat": true, "ring": Color(0.68, 0.5, 1.0), "shot": Color(0.2, 0.85, 1.0),
		"health": 80.0, "move_speed": 5.4, "damage": 11.0, "rate": 1.7, "bolt_speed": 14.0, "bolt_size": 0.3,
		"bolt_color": Color(0.55, 0.95, 1.0), "splash": 1.8, "charge": true,
		"special": "Meteor", "special_text": "A great rock crushes the biggest pack, then bursts.",
		"name": "Quill", "about": "Clever, curious, and fond of showing off.", "voice": 1.12,
		"pick": ["Bones are just puzzles that walk.", "Stand back. This gets bright.", "This crypt? Badly written."],
		"hello": ["Let's make this interesting.", "Mind the sparks.", "Fascinating. And smelly."],
		"win": ["As calculated.", "Was that the boss? Huh.", "Write that one down!", "Textbook.", "Note to self: they burst.", "Science wins again.", "Hm. Shorter than expected.", "Another chapter closed."],
		"emote": ["Spellcast_Raise", "Spellcast_Long"]},
	# Version 729 (Jesse, Dec 8 2026): the fifth hero, only with the Crypt Pass ("pass"). He
	# plays differently, not stronger: his chain lashes a whole line and drags them in
	# (hero.gd _lash), past it he throws a weak hook; Chain Slam heaps a pack and slams it.
	# Built on the Rogue's KayKit file, renamed Warden_* (HeroSculpt.WARDEN).
	{"id": "warden", "difficulty": 2, "title": "Warden", "text": "His chain hits a whole line and drags them in. Weak past its reach.", "cost": 0, "pass": true,
		"key": "Warden", "hide": ["Knife", "Knife_Offhand", "1H_Crossbow", "2H_Crossbow", "Throwable", "Warden_Cape"], "attack_anim": "1H_Melee_Attack_Slice_Diagonal",
		"body": Color(0.1, 0.45, 0.45), "ring": Color(0.15, 0.95, 0.78), "shot": Color(0.2, 0.95, 0.8),
		"health": 125.0, "move_speed": 5.0, "damage": 16.0, "rate": 1.15, "bolt_speed": 15.0, "bolt_size": 0.26,
		"bolt_color": Color(0.45, 1.0, 0.86), "chain": 6.0, "push": 3.0,
		"special": "Chain Slam", "special_text": "Hooks every foe near you, heaps them up and slams.",
		"name": "Hollis", "about": "Calm, wry, and never lets go.", "voice": 0.94,
		"pick": ["Nobody gets away from me.", "Come here. All of you.", "Keys, chain, patience. That's the job."],
		"hello": ["Lock up behind me.", "Every bone in here is under arrest.", "Right. Who's first?"],
		"win": ["Case closed.", "Should've stayed buried.", "Chained, slammed, done.", "Under arrest. Permanently.", "One less on the list.", "Locked up for good.", "Time served.", "Nobody slips the chain."],
		"emote": ["Cheer", "1H_Melee_Attack_Chop"]},
]

## Version 150 (coins review, fix 3): how hard each hero is to play, shown on the Heroes
## screen. New players were buying the 300-coin Mage, the most fragile hero, before the Armory.
const DIFFICULTY := ["", "★ Easy", "★★ Normal", "★★★ Hard"]


static func difficulty_text(def: Dictionary) -> String:
	return DIFFICULTY[clampi(int(def.get("difficulty", 2)), 1, 3)]


const SAVE_SECTION := "heroes"


## How a hero looks (CharacterVisual.build), in a run and on the Heroes screen.
## `stage`: drawn big on a pedestal or a reveal. Only there do Feat, Bone Drop and Pass glows
## shine at full strength; in a run (and on the title) they stay soft, so the hero's face and
## facing still read (version 121: the strong rim turned the hero into a yellow ball in fights).
static func look(def: Dictionary, stage := false) -> Dictionary:
	var l := {"key": def.key, "height": 2.1, "body": def.body, "accent": Color(0.85, 0.75, 0.5), "eyes": Color(0.6, 0.9, 1.0),
		"hide": def.hide, "attack_anim": def.attack_anim, "rim": Color(def.ring, 0.9)}
	# Version 175 (critics: glows repainted the hero): every glow is a thin line of light at
	# the hero's outline now. The wide rims tinted skin green or yellow and bleached pale
	# outfits to white, so a mixed look turned into a blob. Special glows are a brighter
	# line, not a wider one, and a pale outfit gets a softer line ("rim_soft").
	var soft := float(def.get("rim_soft", 1.0))
	if def.get("rim_strong", false):
		if stage:
			l.rim = Color(def.ring.r * 1.15, def.ring.g * 1.15, def.ring.b * 1.15, 0.95 * soft)
			l.rim_power = 3.4
		else:
			l.rim = Color(def.ring, 0.45 * soft)
			l.rim_power = 3.4
	elif def.get("rim_legend", false):
		l.rim = Color(def.ring, (0.95 if stage else 0.8) * soft)
		l.rim_power = 3.2
	else:
		l.rim = Color(def.ring, 0.8 * soft)
		l.rim_power = 3.0
	if def.has("ring2"):
		var k: float = l.rim.r / maxf(0.001, def.ring.r) if def.ring.r > 0.01 else 1.0
		l.rim2 = Color(def.ring2.r * k, def.ring2.g * k, def.ring2.b * k, l.rim.a)
	for extra in ["hood", "helmet", "hat", "horns", "style", "aura"]:
		if def.has(extra):
			l[extra] = def[extra]
	if l.has("style") and not stage:
		# Version 177: in a run the weapons are drawn much bigger than on the pedestal. From
		# the camera far above they were hidden under the hero's own head and hat.
		l.style = (l.style as Dictionary).duplicate()
		l.style.weapon_size = float(HeroStyle.WEAPON_SIZE_RUN.get(str(def.id), 1.6))
	return l


static func get_hero(id: String) -> Dictionary:
	for h: Dictionary in LIST:
		if h.id == id:
			return h
	return LIST[0]


## One of a hero's lines ("pick", "hello" or "win"), never the same one twice in a row.
static var _last_line := {}

## Dec 17 (Jesse's Boss Rush recording: "Case closed." 4 times and "Chained, slammed, done."
## 3 times in one rush): lines are dealt from a shuffled deck per hero and kind, so every line
## comes once before any comes again, and never the same one twice in a row.
static var _decks := {}

## Item 2 of the Higgsfield plan (build 989): every hero line has a recorded voice
## (audio/voice/<hero>_<kind>_<n>.ogg, made by tools/audio/higgsfield/voices.py). Plays the one for
## `text` and says whether it did, so the speech bubble leaves out its made-up chatter.
static func speak(def: Dictionary, text: String) -> bool:
	var id := str(def.get("id", ""))
	var h := get_hero(id)
	for kind in ["pick", "hello", "win"]:
		var i: int = (h.get(kind, []) as Array).find(text)
		if i < 0:
			continue
		var path := "res://audio/voice/%s_%s_%d.ogg" % [id, kind, i]
		if not ResourceLoader.exists(path):
			return false
		Sfx.play_voice(load(path))
		return true
	return false


static func line(def: Dictionary, kind: String) -> String:
	var lines: Array = get_hero(str(def.get("id", "rogue"))).get(kind, [])
	if lines.is_empty():
		return ""
	var key: String = str(def.get("id", "")) + "/" + kind
	var deck: Array = _decks.get(key, [])
	if deck.is_empty():
		deck = lines.duplicate()
		deck.shuffle()
		if deck.size() > 1 and deck[deck.size() - 1] == _last_line.get(key, ""):
			deck.reverse()   # (dealt from the back: not the last deck's final line first)
		_decks[key] = deck
	var pick: String = deck.pop_back()
	_last_line[key] = pick
	return pick


## The name a hero goes by, and the name with the class ("Wren the Rogue").
## 40-critic review of 759, fix 5 ("melee heroes are told to shoot"): each hero's own word
## for the attack (the tutorial and the title say "Lift to swing" for Sir Bram) and the thing
## the blessing cards call a shot (Twin Shots is Twin Waves for him, Twin Axes for Bjorn).
const VERB := {"rogue": "shoot", "knight": "swing", "barbarian": "throw", "mage": "cast", "warden": "lash"}
const SHOT := {"knight": ["wave", "waves"], "barbarian": ["axe", "axes"], "mage": ["orb", "orbs"], "warden": ["lash", "lashes"]}


## (40-critic review of 766, fix 5: "enemy tips still talk about shots to heroes who don't
## shoot": Sir Bram read "MINE GAS: any shot blows it up"): the part of hero `id`'s attack that
## flies, the part that lights mine gas and that a magnet bends ("any shot", "shots").
const FLYING := {"rogue": ["any shot", "shots"], "knight": ["a sword wave", "sword waves"],
	"barbarian": ["a thrown axe", "thrown axes"], "mage": ["any orb", "orbs"],
	"warden": ["a long chain throw", "long chain throws"]}


static func flying(id: String, many := false) -> String:
	return str(FLYING.get(id, FLYING.rogue)[1 if many else 0])


static func verb(id: String) -> String:
	return str(VERB.get(id, "shoot"))


## `text` with "shot"/"Shots" said the way hero `id` attacks ("Fan of Shots" -> "Fan of Axes").
static func shot_words(text: String, id: String) -> String:
	var w: Array = SHOT.get(id, [])
	if w.is_empty() or not text.containsn("shot"):
		return text
	var re := RegEx.create_from_string("\\b([Ss])hot(s?)\\b")
	var out := ""
	var at := 0
	for m in re.search_all(text):
		var word: String = str(w[1]) if m.get_string(2) == "s" else str(w[0])
		if m.get_string(1) == "S":
			word = word.capitalize()
		out += text.substr(at, m.get_start() - at) + word
		at = m.get_end()
	return out + text.substr(at)


static func hero_name(def: Dictionary) -> String:
	return str(get_hero(str(def.get("id", "rogue"))).get("name", def.get("title", "")))


static func full_name(def: Dictionary) -> String:
	var h := get_hero(str(def.get("id", "rogue")))
	return "%s the %s" % [h.get("name", h.title), h.title]


## Whether hero `id` comes only with the Crypt Pass (v729: the Warden).
static func pass_only(id: String) -> bool:
	return bool(get_hero(id).get("pass", false))


## Bought with coins, or every hero with the Crypt Pass.

static func unlocked(cfg: ConfigFile, id: String) -> bool:
	if get_hero(id).get("pass", false):
		return Store.owned(cfg)   # (v729: the Warden comes only with the Crypt Pass)
	return get_hero(id).cost == 0 or Store.owned(cfg) or bool(cfg.get_value(SAVE_SECTION, id, false))


static func selected(cfg: ConfigFile) -> String:
	var id := str(cfg.get_value(SAVE_SECTION, "selected", "rogue"))
	return id if unlocked(cfg, id) else "rogue"
