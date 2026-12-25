class_name Telemetry
extends Node
## Automatic, anonymous reports. At the end of every run (and when the game hits an
## error, or seems to have crashed last time) it posts a short text report to a Google
## Form, whose answers land in a Google Sheet. No account, ad ID or personal data:
## just a random install number made on the phone, the build, the phone model and
## the run report. It's off until the player says yes (they're asked once, after a run),
## and can be switched either way in the pause menu ("Send reports"). SEND FEEDBACK in the
## pause menu posts a typed note the same way, even with reports off.
##
## To point it at a different form, change FORM_ID and ENTRY (from the form's
## "Get pre-filled link"). Leaving FORM_ID empty switches reports off completely.

const FORM_ID := "1FAIpQLSfn55v80P_BKC4IcLw9wsS7d9d2618GsHbo8ktg1IbYK3eogw"
const ENTRY := "entry.999248691"
const QUEUE_PATH := "user://report_queue.json"
const MAX_QUEUE := 50   # reports waiting offline; the oldest goes first (20 before version 520)
## Version 520: the longest report that goes out, in characters. The form's answer lands in
## one Google Sheet cell (50,000 characters at most), and the answer travels URL-encoded, so
## this keeps well clear of both. A longer one is cut at the end and says so.
const MAX_CHARS := 8000
## Version 520: Jesse's own installs (install numbers from COPY REPORT / the pause menu).
## Their reports say dev=1, so the sheet can leave them out of player numbers. A phone can
## also be marked from the title: tap the build number at the bottom 7 times.
const DEV_INSTALLS := ["7033cefd", "4a7483ce", "0011108d"]
const PLAY_STORE := "com.android.vending"
const MAX_ERRORS := 5   # error reports per session, so one bug can't spam
const STEPS := "steps"         # the save section for the first-week steps (version 157)
const STEP_DAYS := 8           # steps stop this many days after the first launch

static var instance: Telemetry

var _http: HTTPRequest
var _queue: Array = []
var _busy := false
## Version 568 (report check of Dec 2): failed tries of the report at the front of the queue
## that most likely reached Google anyway (it timed out or the answer got lost on the way).
var _lost_answers := 0
var _retry_at := 0   # ms: when to try the queue again after a failure (0: no try waiting)
var _errors: Array = []
var _errors_sent := 0
var _mutex := Mutex.new()
var _seen := {}
static var _installer := "?"   # who installed the game (looked up once a launch)
static var _emulator := false


class ErrorCatcher extends Logger:
	var owner: Telemetry

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return   # warnings are noise on players' phones
		if file.begins_with("core/io/stream_peer") or file.begins_with("core/io/http") or file.begins_with("modules/mbedtls"):
			return   # (no signal for a moment: not the game's fault, and it used up one of the five)
		var text := "ERROR %s (%s:%d %s)" % [rationale if rationale != "" else code, file, line, function]
		if not script_backtraces.is_empty():
			text += "\n" + script_backtraces[0].format()
		owner.catch_error(text)

	func _log_message(_message: String, _error: bool) -> void:
		pass


static func configured() -> bool:
	return FORM_ID != "" and ENTRY != ""


var _away := false


func _ready() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	# Version 568 (report check of Dec 2): the same report arrived 2-8 times. Google saved
	# each copy, but the answer came back while the launch warm-up held up the game's frames,
	# so the 15 s clock ran out first, the game called it a failure and sent it again (and the
	# queue waited behind it). The request now runs on its own thread with a longer clock,
	# sends wait until the warm-up is over, and each report carries its own number ("id"),
	# so a copy that still slips through can be told apart in the sheet.
	_http.use_threads = true
	_http.timeout = 40.0
	_http.request_completed.connect(_on_done)
	add_child(_http)
	_look_up_install()   # (before the error catcher: a Java hiccup here isn't a game error)
	_crumb_read = FileAccess.get_file_as_string(CRUMB_FILE) if FileAccess.file_exists(CRUMB_FILE) else ""
	if _crumbs_wanted():
		_crumb_start()
	if not active():
		if "autoplay" in OS.get_cmdline_user_args():
			_steps_begin()   # (printed, not sent: lets the robot check the steps)
			var why := exit_reason()   # (the pretend phone checks that Android answers)
			if why != "":
				print("[telemetry] " + why.strip_edges())
		return
	var catcher := ErrorCatcher.new()
	catcher.owner = self
	OS.add_logger(catcher)
	_load_queue()
	_check_last_session()
	session_open(true)
	_steps_begin()


## Version 157. The first launch of a new save turns the steps on; an older save (one that
## has played) never sends any. Later launches say which day the player came back on.
func _steps_begin() -> void:
	var cfg := Game._load_save()
	var now := int(Time.get_unix_time_from_system())
	if not cfg.has_section(STEPS):
		var fresh := int(cfg.get_value("stats", "best_room", 0)) == 0 and int(cfg.get_value("stats", "wins", 0)) == 0 \
				and not bool(cfg.get_value("stats", "first_run_done", false))
		cfg.set_value(STEPS, "on", fresh)
		cfg.set_value(STEPS, "t0", now)
		Game.write_save(cfg)
		step("opened")
		return
	var day := int((now - int(cfg.get_value(STEPS, "t0", now))) / 86400)
	if day >= 1 and day <= 7:
		step("day%d" % (day + 1))   # day2 = came back the day after the first launch


## One first-week step (see the note at the top). Each name goes once per install.
static func step(what: String) -> void:
	var t := instance
	if t == null or not (t.active() or "autoplay" in OS.get_cmdline_user_args()):
		return
	var cfg := Game._load_save()
	if not bool(cfg.get_value(STEPS, "on", false)) or cfg.has_section_key(STEPS, what):
		return
	if cfg.has_section_key("settings", "reports") and not bool(cfg.get_value("settings", "reports", false)):
		return   # they said no: nothing more goes
	var secs := maxi(0, int(Time.get_unix_time_from_system()) - int(cfg.get_value(STEPS, "t0", 0)))
	if secs > STEP_DAYS * 86400:
		return
	cfg.set_value(STEPS, what, secs)
	Game.write_save(cfg)
	# Version 520: the same header as every other report. Version 213 (hardest review fix #2):
	# the phone details only once they've said yes to reports, as the privacy policy promises
	# (before that the phone columns say "-").
	var line := header("step", cfg, bool(cfg.get_value("settings", "reports", false))) + "\n%s | %d s" % [what, secs]
	# Version 167: the launch steps say how long the warm-up took, so a slow start can be told
	# apart from Google's test phones.
	if what in ["title", "intro_end"] and bool(cfg.get_value("settings", "reports", false)):
		line += " | warm-up %d ms%s | FPS %d" % [Warmup.last_ms, " (first floor only)" if Warmup.last_core else "", Engine.get_frames_per_second()]
	if not t.active():
		print("[step] " + line.replace("\n", " | "))   # the test robot: shown, never sent
		return
	t._push(line)


## Reports go out only from a real install with a form set up, and never from the test robot.
func active() -> bool:
	return configured() and not "autoplay" in OS.get_cmdline_user_args() and OS.has_feature("template")


func enabled() -> bool:
	return active() and bool(Game._load_save().get_value("settings", "reports", false))


func send(kind: String, body: String) -> void:
	if not enabled() or (Game.bench and kind != "bench"):
		return   # (a SPEED TEST sends only its own result, never a run report)
	_post(kind, body)


## A note the player typed in SEND FEEDBACK. Sent even with reports off, because pressing
## SEND is asking for it to go; it carries the same anonymous header as a report.
## False where nothing can be sent (the robot, the editor, or no form set up).
func send_feedback(note: String) -> bool:
	if not active():
		return false
	_post("feedback", note + "\nWhere: " + Game.where_text())
	return true


func _post(kind: String, body: String) -> void:
	_push(header(kind, Game._load_save()) + "\n" + body)


## The first line of every report (version 520: the same for every kind):
##   kind | build B | install ID | model | Android V | GPU | RAM N GB | src=INSTALLER | dev=0/1
## `phone` false (a first-week step before the reports question is answered) leaves the phone
## columns as "-", as the privacy policy promises.
static func header(kind: String, cfg: ConfigFile, phone := true) -> String:
	var dev := "dev=%d" % (1 if is_dev(cfg) else 0)
	if not phone:
		# Dec 19 2026 (80-critic review bug 7, parent seat): before the player has said yes to
		# reports, a first-week step carries no install number either, only the step's name.
		return "%s | build %s | install - | - | Android - | - | RAM - | src=%s | %s" % [kind, Game.BUILD, _installer, dev]
	return "%s | build %s | install %s | %s | Android %s | %s | RAM %s | src=%s | %s" % [kind, Game.BUILD, install_id(cfg),
		OS.get_model_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), Game.ram_text(), _installer, dev]


## Queues one report (cut to MAX_CHARS) and starts sending. Offline, the queue keeps its last
## MAX_QUEUE: an old step goes first, so a step can't push out a crash or run report (version
## 158), then the oldest report. Nothing here waits on the network: the game plays on.
func _push(text: String) -> void:
	text = fit(text)
	var nl := text.find("\n")
	var tag := " | id %08x" % (randi() & 0x7fffffff)
	text = (text + tag) if nl < 0 else (text.left(nl) + tag + text.substr(nl))
	_queue.append(text)
	while _queue.size() > MAX_QUEUE:
		var old := -1
		for k in _queue.size() - 1:
			if str(_queue[k]).begins_with("step |"):
				old = k
				break
		_queue.remove_at(old if old >= 0 else 0)
	_save_queue()
	_flush()


## A report cut to MAX_CHARS (the header line is always kept whole).
static func fit(text: String) -> String:
	if text.length() <= MAX_CHARS:
		return text
	var note := "\n[cut %d characters to fit the form]" % (text.length() - MAX_CHARS)
	return text.left(MAX_CHARS - note.length()) + note


## Version 520: dev=1 marks a report from a test install, not a player: a debug build, an
## emulator (Google's test robots), one of Jesse's installs, or a phone marked from the title.
static func is_dev(cfg: ConfigFile) -> bool:
	return OS.is_debug_build() or _emulator or install_id(cfg) in DEV_INSTALLS \
			or bool(cfg.get_value("telemetry", "dev", false))


## The title's hidden switch (7 taps on the build number): marks this install as a test
## phone for good (another 7 taps unmarks it). Returns the new setting.
static func toggle_dev() -> bool:
	var cfg := Game._load_save()
	var on := not bool(cfg.get_value("telemetry", "dev", false))
	cfg.set_value("telemetry", "dev", on)
	Game.write_save(cfg)
	return on


static func installer() -> String:
	return _installer


## Who installed the game, from Android's package manager: com.android.vending = Google Play,
## anything else (or "none") = sideloaded, such as the test APK. "pc" off Android.
## Also notes an emulator (model sdk_gphone..., or a "generic" build fingerprint).
func _look_up_install() -> void:
	_emulator = OS.get_model_name().to_lower().contains("sdk_gphone")
	if OS.get_name() != "Android":
		_installer = "pc"
		return
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	if activity == null:
		return
	var builds = JavaClassWrapper.wrap("android.os.Build")
	if builds:
		var fp = builds.get("FINGERPRINT")
		if fp is String and (fp as String).to_lower().contains("generic"):
			_emulator = true
	var pm = activity.getPackageManager()
	if pm == null:
		return
	var pkg = activity.getPackageName()
	var who = null
	if int(OS.get_version().get_slice(".", 0)) >= 30:   # Android 11 (get_version starts with the API level)
		var info = pm.getInstallSourceInfo(pkg)
		if info:
			who = info.getInstallingPackageName()
	else:
		who = pm.getInstallerPackageName(pkg)
	_installer = str(who) if who is String and who != "" else "none"


## Called by the logger, possibly from another thread: just remember it for _process.
func catch_error(text: String) -> void:
	_mutex.lock()
	if _errors.size() < MAX_ERRORS and not _seen.has(text):
		_seen[text] = true   # the same error every frame is reported once
		_errors.append(text)
	_mutex.unlock()


func _process(delta: float) -> void:
	if _crumb_thread != null:
		_crumb_lock.lock()
		_frames += 1
		if Time.get_ticks_msec() > 2000:
			_longest_ms = maxi(_longest_ms, roundi(delta * 1000.0))
		_crumb_screen = Game.State.keys()[Game.state] if Game.state >= 0 and Game.state < Game.State.size() else "?"
		_crumb_lock.unlock()
	_retry_check()
	if _errors.is_empty():
		return
	_mutex.lock()
	var list := _errors.duplicate()
	_errors.clear()
	_mutex.unlock()
	for e in list:
		if _errors_sent < MAX_ERRORS:
			_errors_sent += 1
			send("error", e + "\nWhere: " + Game.where_text())


## Marks the game as running. If it's still marked next launch, the game didn't close
## normally (a crash, or Android killing it while open), so the next launch reports it.
## With reports on, one short note a day when the game opens (Game.open_text), so testers
## who play without finishing a run still show up.
func daily_open() -> void:
	if not enabled():
		return
	var cfg := Game._load_save()
	var today := Time.get_date_string_from_system(true)
	if str(cfg.get_value("telemetry", "open_day", "")) == today:
		return
	cfg.set_value("telemetry", "open_day", today)
	Game.write_save(cfg)
	send("open", Game.open_text())


func session_open(open: bool) -> void:
	if not active() or (open and _away):
		return
	var cfg := Game._load_save()
	cfg.set_value("telemetry", "open", open)
	cfg.set_value("telemetry", "where", Game.where_text())
	Game.write_save(cfg)


## The game went to the background (or came back). While away, Android may close it at any
## time without a crash, so the marker stays off; loading steps that finish in the background
## (note_spot) can't turn it back on until the player returns.
func set_away(away: bool) -> void:
	_crumb_lock.lock()
	_crumb_away = Time.get_ticks_msec() / 1000.0 if away else -1.0
	_crumb_lock.unlock()
	_away = false
	session_open(not away)
	_away = away
	if not away:
		retry()


func _check_last_session() -> void:
	var cfg := Game._load_save()
	if not bool(cfg.get_value("telemetry", "open", false)):
		return
	send("possible crash", "The game didn't close normally last time.\n%sLast seen: %s\n%s%s" % [exit_reason(), cfg.get_value("telemetry", "where", "?"),
		"Last notes: " + _crumb_read.strip_edges() + "\n" if _crumb_read.strip_edges() != "" else "", _last_log()])


## Dec 23 2026 (the Nokia G310's sheet: nearly every session ended as a "possible crash", most
## of them just after a won floor, with the frames moving to the end: a crash, Android short of
## memory, or the player swiping the game away?). Android 11 and later keeps its own note of
## why it ended each of an app's processes: the first line of the report, in words.
const EXIT_WORDS := {0: "unknown", 1: "the game closed itself", 2: "killed by a signal", 3: "LOW MEMORY",
	4: "crash (Java)", 5: "CRASH (native)", 6: "NOT RESPONDING", 7: "failed to start", 8: "a permission changed",
	9: "used too much of the phone", 10: "closed by the player", 11: "the phone's user was stopped",
	12: "something it needs died", 13: "other", 14: "froze in the background", 15: "the app was changed", 16: "the app was updated"}


static func exit_reason() -> String:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return ""
	if int(OS.get_version().get_slice(".", 0)) < 30:   # (Android 11: get_version starts with the API level)
		return ""
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if activity == null:
		return ""
	var manager = activity.getSystemService("activity")
	if manager == null:
		return ""
	var list = manager.getHistoricalProcessExitReasons(activity.getPackageName(), 0, 1)
	if list == null or int(list.size()) < 1:
		return ""
	# (not list.get(0): that is Godot's own Object.get, which wins and answers null)
	var all = list.toArray()
	if not all is Array or (all as Array).is_empty() or all[0] == null:
		return ""
	var x = all[0]
	return exit_words(int(x.getReason()), int(x.getStatus()), int(x.getImportance()), int(x.getRss()), str(x.getDescription()),
			Time.get_unix_time_from_system() - float(x.getTimestamp()) / 1000.0)


## "Android says: LOW MEMORY (3, status 0), while on screen, using 1,104 MB, 312 s before this launch."
static func exit_words(reason: int, status: int, importance: int, rss_kb: int, note: String, ago: float) -> String:
	return "Android says: %s (%d, status %d), while %s, using %d MB, %.0f s before this launch.%s\n" % [
		"killed, often low memory" if reason == 2 and status == 9 else EXIT_WORDS.get(reason, "reason"), reason, status, "on screen" if importance <= 100 else "in the background (%d)" % importance,
		rss_kb / 1024, ago, " Its note: " + note.left(120) if note != "" and note != "<null>" else ""]


# ---------------------------------------------------------------- the last step

## Round-6 fix 5 ("a 'last step' note"): a Galaxy S24+ closed twice at the title, 3 s and
## 16 s after launch, and its reports could only say "loading 1/44": a crash, a freeze, or
## the player swiping a slow launch away? With reports on, the game now keeps a tiny note on
## the phone: the step it is in (when it began, whether it finished), the longest frame, and
## whether it went to the background. For the first two minutes after launch, and whenever a
## step is running or the frames stop, a helper thread rewrites it once a second, with how
## long the frames have been stuck (the game's own loop can't write while it is frozen). The
## next launch's "didn't close normally" report carries it: frames stuck for many seconds in
## a step that never finished = it froze there; frames moving to the end = a crash, or
## Android closing it.
const CRUMB_FILE := "user://last_step.txt"
const CRUMB_SECS := 120.0
static var _crumb_lock := Mutex.new()
static var _crumb_step := ""
static var _crumb_from := 0.0
static var _crumb_done := true
static var _crumb_away := -1.0
static var _crumb_screen := "TITLE"
## Dec 19 2026 (80-critic review, fix 2: "the Nokia's crash notes all say 'room change: first
## frame', but nothing updates the note once the fight starts, so those may be mid-fight
## closes"): where in the fight the game is (floor, room, wave, memory), set by the game every
## wave and every 20 s of play. A change is written even after the first two minutes.
static var _crumb_place := ""
static var _crumb_place_t := 0.0
static var _frames := 0
static var _longest_ms := 0
var _crumb_thread: Thread
var _crumb_quit := false
var _crumb_read := ""   # the last session's note, read once at launch


func _crumbs_wanted() -> bool:
	return enabled()


## The step the game is in now (Game.loading: "loading 3/44", "room change to 2: building";
## "" = that step finished).
static func place(text: String) -> void:
	_crumb_lock.lock()
	_crumb_place = text
	_crumb_place_t = Time.get_ticks_msec() / 1000.0
	_crumb_lock.unlock()


static func crumb(step: String) -> void:
	_crumb_lock.lock()
	if step == "":
		_crumb_done = true
	else:
		_crumb_step = step
		_crumb_from = Time.get_ticks_msec() / 1000.0
		_crumb_done = false
	_crumb_lock.unlock()


func _crumb_start() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CRUMB_FILE))
	_crumb_thread = Thread.new()
	_crumb_thread.start(_crumb_loop)


func _crumb_loop() -> void:
	var seen := -1
	var stuck := 0
	var quiet := false
	var place_seen := ""
	var at_seen := ""   # (the screen and whether it is in the background: a change is written too)
	while not _crumb_quit:
		for i in 4:
			if _crumb_quit:
				return
			OS.delay_msec(250)
		var now := Time.get_ticks_msec() / 1000.0
		_crumb_lock.lock()
		var f := _frames
		var step := _crumb_step
		var from := _crumb_from
		var done := _crumb_done
		var away := _crumb_away
		var screen := _crumb_screen
		var longest := _longest_ms
		var where := _crumb_place
		var where_t := _crumb_place_t
		_crumb_lock.unlock()
		stuck = stuck + 1 if f == seen else 0
		seen = f
		var busy := not done or stuck > 0
		var in_play := "" if where == "" else " In play: %s (at %.0f s)." % [where, where_t]
		if now > CRUMB_SECS and not busy:
			var at := "%s %.0f" % [screen, away]
			if not quiet or where != place_seen or at != at_seen:
				quiet = true
				place_seen = where
				at_seen = at
				_crumb_write(_crumb_text(now, step, from, done, away, screen, longest, stuck) + in_play + " Notes paused (they resume while a step runs).")
			continue
		quiet = false
		place_seen = where
		_crumb_write(_crumb_text(now, step, from, done, away, screen, longest, stuck) + in_play)


static func _crumb_text(now: float, step: String, from: float, done: bool, away: float, screen: String, longest: int, stuck: int) -> String:
	var t := "%.0f s after launch, on %s." % [now, screen]
	if step != "":
		t += " Last step: %s, began at %.1f s, %s." % [step, from, "finished" if done else "NOT finished"]
	t += " Frames %s." % ("moving" if stuck == 0 else "stuck for %d s" % stuck)
	t += " Longest frame %d ms." % longest
	if away >= 0.0:
		t += " Went to the background at %.0f s." % away
	return t


func _crumb_write(text: String) -> void:
	var f := FileAccess.open(CRUMB_FILE, FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()


func _exit_tree() -> void:
	if _crumb_thread != null:
		_crumb_quit = true
		_crumb_thread.wait_to_finish()
		_crumb_thread = null
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CRUMB_FILE))   # (closed normally)


## The end of the previous session's log file, if Godot kept one.
func _last_log() -> String:
	# Version 127 (audit #14): release builds keep no log file, and one left by an older
	# version would be about a different session.
	if not bool(ProjectSettings.get_setting("debug/file_logging/enable_file_logging", false)):
		return ""
	var dir := DirAccess.open("user://logs")
	if dir == null:
		return ""
	var files := Array(dir.get_files()).filter(func(f: String): return f.ends_with(".log") and f != "godot.log")
	if files.is_empty():
		return ""
	files.sort()
	var text := FileAccess.get_file_as_string("user://logs/" + files[-1])
	var lines := text.split("\n")
	return "Log tail:\n" + "\n".join(lines.slice(maxi(0, lines.size() - 30)))


static func install_id(cfg: ConfigFile) -> String:
	var id := str(cfg.get_value("telemetry", "id", ""))
	if id == "":
		id = "%08x" % (randi() & 0x7fffffff)
		cfg.set_value("telemetry", "id", id)
		Game.write_save(cfg)
	return id


func _flush() -> void:
	# With reports off only typed feedback can be waiting here (switching reports off
	# clears the rest), and the player asked for that to go.
	if _busy or _queue.is_empty() or not active():
		return
	if Warmup.busy:
		_retry_in(3000)   # (the warm-up holds up the frames: the answer would come too late)
		return
	_busy = true
	var url := "https://docs.google.com/forms/d/e/%s/formResponse" % FORM_ID
	var data := "%s=%s" % [ENTRY, (_queue[0] as String).uri_encode()]
	if _http.request(url, ["Content-Type: application/x-www-form-urlencoded"], HTTPClient.METHOD_POST, data) != OK:
		_busy = false


func _on_done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_busy = false
	# Version 568: the report went out but its answer was lost (a timeout, a cut-off answer).
	# Google has most likely saved it, so after a second such try it counts as sent rather
	# than going again and again. (No connection at all keeps it queued: it never left.)
	var lost := result in [HTTPRequest.RESULT_TIMEOUT, HTTPRequest.RESULT_NO_RESPONSE,
			HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED, HTTPRequest.RESULT_CHUNKED_BODY_SIZE_MISMATCH,
			HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED]
	if lost:
		_lost_answers += 1
	var sent := result == HTTPRequest.RESULT_SUCCESS and (code < 400 or (code < 500 and code not in [408, 429]))
	if sent or (lost and _lost_answers >= 2):
		_lost_answers = 0
		_tries = 0
		# Sent, or (version 520) refused for good by the form (too long, say): either way it
		# goes, so one bad report can't hold up the rest of the queue forever.
		if code >= 400:
			print("[telemetry] the form refused a report (HTTP %d); dropped it" % code)
		_queue.pop_front()
		_save_queue()
		_flush()
		return
	# Version 568: try again by itself a little later (20 s, then 1 and 3 minutes), so the
	# queue doesn't sit stuck until the next report or launch.
	_retry_in([20000, 60000, 180000][mini(_tries, 2)])
	_tries += 1
	# Otherwise (offline, a timeout, Google busy) it stays queued and goes with the next report,
	# when the game comes back from the background, or on the next launch.


## Version 520: the game came back to the front: try the waiting reports again.
func retry() -> void:
	_flush()


var _tries := 0

func _retry_in(ms: int) -> void:
	var at := Time.get_ticks_msec() + ms
	if _retry_at == 0 or at < _retry_at:
		_retry_at = at


func _retry_check() -> void:
	if _retry_at != 0 and Time.get_ticks_msec() >= _retry_at:
		_retry_at = 0
		_flush()


func _load_queue() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(QUEUE_PATH)) if FileAccess.file_exists(QUEUE_PATH) else null
	_queue = parsed if parsed is Array else []
	_flush()


## Reports were switched off: drop any still waiting to be sent (typed feedback stays).
func clear_queue() -> void:
	_queue = _queue.filter(func(q): return str(q).begins_with("feedback |"))
	_save_queue()


func _save_queue() -> void:
	var f := FileAccess.open(QUEUE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_queue))
