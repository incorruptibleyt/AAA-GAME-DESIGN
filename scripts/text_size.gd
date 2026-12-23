class_name TextSize
## 80-critic re-review (Dec 19 2026, menus + phones panels: "add a Text size setting; small
## grey menu text is too small"): the Text setting. "Big" makes every small and middle text
## (under 26 px: titles and big numbers already read; not buttons) 20% bigger, and lifts the smallest
## text to 15 px. It works on every screen at once: each Label remembers its own
## size (on its LabelSettings, or on the control for a theme size) and is set from that, so
## switching back and forth never grows anything twice. New screens pick it up as they are
## added (SceneTree.node_added, one frame later, after their builder set their size).

const BIG := 1.2
const BIG_FLOOR := 15
const TOP := 26
const SENTENCE := 24   # (characters: shorter labels keep their size)   # (sizes from here up are titles and big numbers: left alone)

static var scale := 1.0
static var _hooked := false


static func set_big(on: bool, tree: SceneTree) -> void:
	scale = BIG if on else 1.0
	if tree == null:
		return
	if not _hooked:
		_hooked = true
		tree.node_added.connect(func(n: Node):
			if scale != 1.0 and n is Control:
				_fix.call_deferred(n))
	_walk(tree.root)


static func size_for(base: int) -> int:
	if scale == 1.0 or base >= TOP:
		return base
	return clampi(roundi(base * scale), BIG_FLOOR, TOP - 1)


## A whole new screen (the game calls this when its state changes, with Big on): labels whose
## text was filled while they were hidden are checked again.
static func refresh(tree: SceneTree) -> void:
	if scale != 1.0 and tree != null:
		_walk(tree.root)


static func _walk(n: Node) -> void:
	if n is Control:
		_fix(n)
	for c in n.get_children():
		_walk(c)


static func _fix(ref) -> void:   # (untyped: a label freed before the deferred call came in was an engine error)
	if not is_instance_valid(ref):
		return
	var n: Node = ref
	if n is Label:
		var l := n as Label
		if l.has_meta("fit_top"):
			return   # (it fits its own width: Hud._fit_label)
		# Only sentences grow (the small explaining lines): short labels (badges, prices,
		# names in cards, tabs) sit in boxes sized for them and would spill or push the
		# screen wider; one-line labels can't wrap to make room.
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF or _skipped(l):
			return
		if l.text.length() < SENTENCE:
			# Dec 19 2026 (80-critic review bug 6: Big grew 3 lines on 9 screens): many sentence
			# labels are built empty and filled later, so they were checked once while empty and
			# never again. A wrapping label that is still short is looked at again when it is
			# shown or its size changes (new text wraps to a new height).
			if not l.has_meta("ts_watch"):
				l.set_meta("ts_watch", true)
				var again := func(): if is_instance_valid(l) and scale != 1.0: _fix.call_deferred(l)
				l.visibility_changed.connect(again)
				l.resized.connect(again)
			return
		var s := l.label_settings
		if s != null:
			if not s.has_meta("ts_base"):
				s.set_meta("ts_base", s.font_size)
			var want := size_for(int(s.get_meta("ts_base")))
			if s.font_size != want:
				s.font_size = want
			return
	# (buttons keep their size: they are bold already and sit in fixed rows that would spill)
	if (n is RichTextLabel or n is Label) and not _skipped(n):
		var c := n as Control
		var key := "normal_font_size" if n is RichTextLabel else "font_size"
		if not c.has_meta("ts_base"):
			if not c.has_theme_font_size_override(key):
				return
			c.set_meta("ts_base", c.get_theme_font_size(key))
		var want := size_for(int(c.get_meta("ts_base")))
		if c.get_theme_font_size(key) != want:
			c.add_theme_font_size_override(key, want)


## A screen that shrinks itself to fit the phone's height (the Crypt Pass poster) sets meta
## "ts_skip": taller text there only makes the whole poster smaller.
static func _skipped(n: Node) -> bool:
	var p := n
	while p != null:
		if p.has_meta("ts_skip"):
			return true
		p = p.get_parent()
	return false
