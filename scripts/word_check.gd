class_name WordCheck
## The word robot (Version 675, 12-critic review of Version 662, fix 3: "one copy pass with a
## robot check: at most 2 lines on every shape, every number read from the item's own data").
## Every build runs it (-- autoplay wordcheck) and fails if any line here fails:
##  1. No number is typed by hand into a blessing, Curse, Daily rule, Omen or Armory line:
##     each number comes from the item's own "n" list, shown as {0}, {1} (and the game reads
##     the same list when it does the thing).
##  2. Every blessing card's words fit on 2 lines at 15 px or more, and its name on 2 lines.
## The menu robot (the 6-shape screen check) holds every other screen to the same 2 lines.

const MIN_WORDS_PX := 15


static func run(hud: Hud) -> int:
	var fails: Array[String] = []
	var digit := RegEx.create_from_string("[0-9]")
	var hole := RegEx.create_from_string("\\{([0-9]+)\\}")
	var sets := {
		"blessing": Upgrades.LIST + Upgrades.SYNERGIES + Upgrades.ENDLESS,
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
	for f in fails:
		print("[words] FAIL ", f)
	print("[words] %s: %d lines read, %d blessing cards fitted, %d failed" % ["OK" if fails.is_empty() else "FAILED", lines, cards.size(), fails.size()])
	return fails.size()
