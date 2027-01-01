class_name WordCheck
## The word robot (Version 675, 12-critic review of Version 662, fix 3: "one copy pass with a
## robot check: at most 2 lines on every shape, every number read from the item's own data").
## Every build runs it (-- autoplay wordcheck) and fails if any line here fails:
##  1. No number is typed by hand into a blessing, Curse, Daily rule, Omen or Armory line:
##     each number comes from the item's own "n" list, shown as {0}, {1} (and the game reads
##     the same list when it does the thing).
##  2. Every blessing card's words fit on 2 lines at 15 px or more, and its name on 2 lines.
##  3. (Version 719) Every other list of words a screen shows, all of it, keeps to its lines
##     and never leaves one word alone on its last line (BOXES below).
## The menu robot (the 6-shape screen check) holds every other screen to the same 2 lines.

const MIN_WORDS_PX := 15


static func run(hud: Hud) -> int:
	var fails: Array[String] = []
	var digit := RegEx.create_from_string("[0-9]")
	var hole := RegEx.create_from_string("\\{([0-9]+)\\}")
	var sets := {
		"blessing": Upgrades.LIST + Upgrades.SYNERGIES + Upgrades.ENDLESS,
		"form": FinalForms.LIST,
		"relic": Relics.LIST,
		"curse": Curses.LIST + Curses.RULES,
		"omen": Loops.OMENS,
		"armory": Armory.LIST,
	}
	var lines := 0
	for kind: String in sets:
		for d: Dictionary in sets[kind]:
			var n: Array = d.get("n", [])
			for key: String in ["text", "short"]:
				if not d.has(key):
					continue
				var t := str(d[key])
				lines += 1
				for m in hole.search_all(t):
					if int(m.get_string(1)) >= n.size():
						fails.append("%s %s: {%s} has no number in its list" % [kind, d.id, m.get_string(1)])
				if digit.search(hole.sub(t, "", true)) != null:
					fails.append("%s %s: a number typed into its words: '%s'" % [kind, d.id, t])
	# Every blessing on a real card, sized the way the pick screen sizes it.
	var b: Button = hud._cards[0]
	var title := b.get_node("Words/Title") as Label
	var desc := b.get_node("Words/Desc") as Label
	var w := Hud.CARD_SIZE.x - 12.0
	var cards := []
	for u: Dictionary in sets.blessing:
		cards.append([u.id, str(u.title), Upgrades.card_text(u)])
	cards.append(["vitality deep", "Vitality", "+999 max health and heal 999"])   # (its number grows with the floor)
	for c: Array in cards:
		title.text = c[1]
		desc.text = c[2]
		hud._fit_card_words(b)
		var ds: int = desc.label_settings.font_size
		var dl := Hud.lines_at(desc, ds, w)
		var ts: int = title.label_settings.font_size
		var tl := Hud.lines_at(title, ts, w)
		print("[words] %s: %d line%s at %d px, name %d line%s  '%s'" % [c[0], dl, "" if dl == 1 else "s", ds, tl, "" if tl == 1 else "s", str(c[2])])
		if dl > 2 or ds < MIN_WORDS_PX:
			fails.append("blessing %s: its words need %d lines at %d px: '%s'" % [c[0], dl, ds, str(c[2])])
		if tl > 2:
			fails.append("blessing %s: its name needs %d lines" % [c[0], tl])
	var boxed := _boxes(fails)
	_voices(fails)
	for f in fails:
		print("[words] FAIL ", f)
	print("[words] %s: %d lines read, %d blessing cards and %d other entries fitted, %d failed" % ["OK" if fails.is_empty() else "FAILED", lines, cards.size(), boxed.size(), fails.size()])
	return fails.size()


## Version 719 (12-critic review of 708, fix 3, part b: "a copy pass with a two-line limit and
## a robot that fails 3-line labels"): the menu robot only reads what a screen happens to show
## that day (one Daily theme, three Bazaar looks, the Vault blessings you own), so a long entry
## could wait weeks to turn up. Here every entry of each list is laid out at the size and the
## narrowest width its screen gives it on the three phone shapes (1080 x 1920, 1080 x 2400 and
## 1440 x 1920, read off the menu robot), and fails on more lines than the screen allows or a
## word alone on the last line. [font px, width, most lines, the screen binds the last two
## words, the screen evens the lines (Hud.balance)]
const BOXES := {
	"vault blessing": [16, 140.0, 2, true],   # Armory, Vault badges (hud.gd _badge_grid): 142 wide on a phone, 182 wide
	"curse tile": [16, 132.0, 2, true],       # Curses, the line on each tablet (hud.gd _curse_card): 134, 140
	"special": [16, 250.0, 2, true],          # Heroes screen, SPECIAL (hero_screen.gd): 472, 330; 252 in the wide panel (v721)
	"bazaar look": [22, 404.0, 2, false, true],     # a Bazaar look on show (drop_screen.gd PRIZE_W 410, less its edge)
	"bazaar look wide": [20, 314.0, 2, false, true],   # (v721) the same on a wide phone, in the column beside the stage (_prize_w 320)
	"vault look wide": [20, 314.0, 2, false, true],    # (v721) a Vault look you don't own yet, what it does, in that column
	"daily theme": [18, 278.0, 2, true],      # Daily Crypt, the day's line (hud.gd _daily_words): 290, 280 wide (v721; was 226)
	"daily heroes": [18, 278.0, 2, false],    # its hero line, the score on a line of its own when it won't fit (_daily_fit)
}


static func _boxes(fails: Array[String]) -> Array:
	var lists := {
		"vault blessing": [], "curse tile": [], "special": [], "bazaar look": [], "bazaar look wide": [], "vault look wide": [], "daily theme": [], "daily heroes": [],
	}
	for u: Dictionary in Upgrades.LIST:
		if u.get("vault", false):
			lists["vault blessing"].append([u.id, Upgrades.badge_words(u)])
	for c: Dictionary in Curses.LIST:
		if c.id != "heroic":   # (Heroic has its own wide gold row over the tablets)
			lists["curse tile"].append([c.id, Curses.short_words(c)])
	for h: Dictionary in Heroes.LIST:
		lists["special"].append([h.id, str(h.special_text)])
		lists["daily heroes"].append([h.id, Hud.daily_meta(str(h.title), "1.45").replace(" · score", "\nscore")])
	for k: String in Bazaar.SAYS:
		lists["bazaar look"].append([k, str(Bazaar.SAYS[k])])
		lists["bazaar look wide"].append([k, str(Bazaar.SAYS[k])])
	for d: Dictionary in Legends.LIST:
		if str(d.get("text", "")) != "":
			lists["vault look wide"].append([d.id, str(d.text)])
	for t: Dictionary in Curses.THEMES:
		lists["daily theme"].append([t.name, str(t.text)])
	var font := ThemeDB.fallback_font
	var out := []
	for kind: String in BOXES:
		var b: Array = BOXES[kind]
		for e: Array in lists[kind]:
			var text: String = Hud.no_widow(str(e[1])) if b[3] else str(e[1])
			var lines := lines_of(text, font, int(b[0]), float(b[1]))
			if b.size() > 4 and b[4] and lines.size() >= 2:
				# as Hud.balance lays it: the narrowest width that keeps as many lines
				var lo := float(b[1]) * 0.4
				var hi := float(b[1])
				for k in 9:
					var mid := (lo + hi) * 0.5
					if lines_of(text, font, int(b[0]), mid).size() > lines.size():
						lo = mid
					else:
						hi = mid
				lines = lines_of(text, font, int(b[0]), minf(float(b[1]), hi + 2.0))
			var why := ""
			if lines.size() > int(b[2]):
				why = "%d lines (at most %d)" % [lines.size(), int(b[2])]
			elif lines.size() >= 2 and lines[-1].replace("\u00a0", " ").split(" ", false).size() == 1 and lines[-2].replace("\u00a0", " ").split(" ", false).size() >= 2:
				why = "'%s' alone on its last line" % lines[-1]
			print("[words] %s %s: %s  '%s'" % [kind, e[0], why if why != "" else "%d line%s" % [lines.size(), "" if lines.size() == 1 else "s"], " / ".join(lines)])
			if why != "":
				fails.append("%s %s: %s: '%s'" % [kind, e[0], why, " / ".join(lines)])
			out.append(e)
	return out


## The lines a word-wrapping Label (AUTOWRAP_WORD_SMART) breaks `text` into at this size and width.
static func lines_of(text: String, font: Font, px: int, width: float) -> Array[String]:
	var tp := TextParagraph.new()
	tp.add_string(text, font, px)
	tp.width = width
	tp.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var out: Array[String] = []
	for i in tp.get_line_count():
		var r := tp.get_line_range(i)
		out.append(text.substr(r.x, r.y - r.x).strip_edges())
	return out


## (Jan 1 2027) Every voice line must hold real sound. Builds 989-1002 shipped 102 voice files
## that were a click and then silence (about 1,900 bytes a second): a spoken line packs about
## 8,000 or more. A file under MIN_VOICE_BYTES_PER_S fails the build.
const MIN_VOICE_BYTES_PER_S := 4000.0


static func _voices(fails: Array[String]) -> void:
	var files: Array[String] = []
	for f in DirAccess.get_files_at("res://audio/voice"):
		if f.ends_with(".ogg"):
			files.append("res://audio/voice/" + f)
	for f in DirAccess.get_files_at("res://audio/sfx"):
		if f.ends_with(".ogg") and (f.begins_with("taunt_") or f.begins_with("vo_")):
			files.append("res://audio/sfx/" + f)
	var quiet := 0
	for path in files:
		var st := AudioStreamOggVorbis.load_from_file(path)
		var sec := st.get_length() if st != null else 0.0
		var bytes := FileAccess.get_file_as_bytes(path).size()
		if sec <= 0.0 or bytes / sec < MIN_VOICE_BYTES_PER_S:
			quiet += 1
			fails.append("voice %s: almost no sound in it (%d bytes for %.2f s)" % [path.get_file(), bytes, sec])
	print("[words] voices: %d files checked, %d nearly silent" % [files.size(), quiet])
