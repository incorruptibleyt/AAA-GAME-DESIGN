class_name TrustClock
extends Node
## Version 212 (critic fix #9): the event's days come from Google's clock when the phone is
## online, not only from the phone's own clock, which anyone can move.
##
## - On each launch it asks Google for the time (the "Date" of an empty reply, no data sent)
##   and keeps the difference to the phone's clock in the save.
## - Offline, the days never go back past the latest one this phone has seen, so stepping the
##   date forward and back can't pay an event's daily prizes twice.
## - An event is only wrapped up (its prizes paid out, Events.settle) on Google's word, or a
##   good while after its end, so moving the clock past the end doesn't close it early.
## - Version 213 (hardest review fix #1): once Google answered, time is counted from Google's
##   answer on the game's own stopwatch (which the phone's date setting can't move), the day
##   never goes back past the latest one seen, and the check runs again on every return to
##   the game (the stopwatch can stop while the phone sleeps).

const SECTION := "clock"
const URL := "https://www.google.com/generate_204"
## Without Google's word, an ended event is wrapped up this many days after its end.
const SETTLE_OFFLINE_DAYS := 14

## Seconds to add to the phone's clock (Google's time minus the phone's).
static var offset := 0
## True once Google answered since the game last came back to the front.
static var confirmed := false
## Google's time (unix seconds) and the stopwatch (Time.get_ticks_msec) when it answered.
static var _sync_unix := 0
static var _sync_ticks := 0
## The latest event day (unix seconds of its start) seen on this phone.
static var latest_day := 0
## Round-6 fix 4 ("moving the phone's date forward offline still pays Today goals, Quick Play
## drops and event caskets once per fake day"): the day Google's clock last gave, kept in the
## save. Until Google answers again the day never runs past it, so a date moved on offline
## pays nothing extra: a new day's goals, drops and caskets wait for Google's word. (A phone
## that has never reached Google keeps the old rule: its request may not work there at all.)
static var trusted_day := 0

signal synced

var _http: HTTPRequest


## The time to count days by: the phone's clock, put right by Google's when known.
static func now() -> int:
	if confirmed:
		return _sync_unix + int((Time.get_ticks_msec() - _sync_ticks) / 1000)
	return int(Time.get_unix_time_from_system()) + offset


## A day's start (unix seconds) as Curses works it out, never before the latest one seen.
## (Google's answer resets the latest day to the true one, see _on_done.)
static func guard_day(day_start: int) -> int:
	var d := maxi(day_start, latest_day)
	return trusted_day if _holds(d) else d


## True while a new day waits for Google's word (offline, or the first moment of a launch).
static func held() -> bool:
	return _holds(maxi(Curses.day_start_now(), latest_day))


static func _holds(day: int) -> bool:
	return not confirmed and trusted_day > 0 and day > trusted_day


## Called by Game.write_save: remembers the latest day seen, and the offset.
static func note(cfg: ConfigFile, today_start: int) -> void:
	if _holds(today_start):
		today_start = trusted_day   # (fix 4: a day Google hasn't given is never written down)
	elif confirmed and today_start > trusted_day:
		trusted_day = today_start   # (a day turned while the game ran on Google's time)
	if today_start > latest_day:
		latest_day = today_start
	cfg.set_value(SECTION, "latest_day", latest_day)
	cfg.set_value(SECTION, "trusted_day", trusted_day)
	cfg.set_value(SECTION, "offset", offset)


func _ready() -> void:
	var cfg := Game._load_save()
	offset = int(cfg.get_value(SECTION, "offset", 0))
	latest_day = int(cfg.get_value(SECTION, "latest_day", 0))
	trusted_day = int(cfg.get_value(SECTION, "trusted_day", 0))
	if trusted_day > 0 and latest_day > trusted_day:
		latest_day = trusted_day   # (a day an older build let a moved clock write down)
	if OS.has_feature("editor") and not "clocksync" in OS.get_cmdline_user_args():
		return
	if DisplayServer.get_name() == "headless" and not "clocksync" in OS.get_cmdline_user_args():
		return   # the robot keeps the phone's clock
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	add_child(_http)
	_http.request_completed.connect(_on_done)
	ask()


## Asks Google for the time again. Called on launch and each time the game comes back.
func ask() -> void:
	if _http == null:
		return
	# Until Google answers, the phone's clock (with Google's last offset and the latest-day
	# guard) is used, because the stopwatch may have stopped while the phone slept.
	# (Version 216, review 2 fix #2: the offset is no longer re-measured from the stopwatch here;
	# after a long sleep that put the game hours behind.)
	confirmed = false
	_tries = 0
	_http.cancel_request()
	if _http.request(URL, [], HTTPClient.METHOD_HEAD) != OK:
		print("[clock] couldn't ask for the time")


## Fix 4: with a new day waiting on Google's word, a failed ask is tried again a few times
## (a phone just off the train, a slow first answer) rather than only at the next return.
const RETRY_SECONDS := 30.0
const RETRIES := 4
var _tries := 0


func _on_done(result: int, _code: int, headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		print("[clock] offline, using the phone's clock (offset %d s)%s" % [offset, ", new day held" if held() else ""])
		_retry()
		return
	var t := -1
	for h in headers:
		if h.to_lower().begins_with("date:"):
			t = parse_http_date(h.substr(5).strip_edges())
	if t <= 0:
		return
	var was := offset
	offset = t - int(Time.get_unix_time_from_system())
	if absi(offset) < 120:
		offset = 0   # a phone a minute out is fine; only a moved clock counts
	_sync_unix = t
	_sync_ticks = Time.get_ticks_msec()
	confirmed = true
	# Google's word replaces whatever latest day a moved clock left behind.
	latest_day = Curses.day_start_now()
	trusted_day = latest_day
	var cfg := Game._load_save()
	_clamp_day_keys(cfg)
	Game.write_save(cfg)
	print("[clock] Google's time: phone is %d s off (was %d)" % [offset, was])
	synced.emit()


func _retry() -> void:
	if _tries >= RETRIES or not is_inside_tree():
		return
	_tries += 1
	get_tree().create_timer(RETRY_SECONDS, true).timeout.connect(func():
		if not confirmed and _http != null and _http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
			var n := _tries
			ask()
			_tries = n)


## Version 218 (review 4): a clock moved forward offline wrote future days ("won today"
## on a day still to come), which then locked an honest player out of those prizes until
## that day. Once Google's time is known, any saved day later than today becomes today.
static func _clamp_day_keys(cfg: ConfigFile) -> void:
	var today := Curses.today()
	var re := RegEx.create_from_string("^\\d{4}-\\d{2}-\\d{2}$")
	var n := 0
	for sec in cfg.get_sections():
		for key in cfg.get_section_keys(sec):
			# (round-6 fix 4: and plain "day", Today's goals and Quick Play's drops: left in the
			# future, a phone back online was paid today's goals and drops a second time)
			if not (key.ends_with("_day") or key == "day" or key.begins_with("won_")):
				continue
			var v = cfg.get_value(sec, key)
			if v is String and re.search(v) != null and v > today:
				cfg.set_value(sec, key, today)
				n += 1
	if n > 0:
		print("[clock] %d future day%s set back to today" % [n, "" if n == 1 else "s"])


## "Thu, 19 Nov 2026 06:10:00 GMT" -> unix seconds, or -1.
static func parse_http_date(s: String) -> int:
	var p := s.split(" ", false)
	if p.size() < 5:
		return -1
	var months := ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
	var m := months.find(p[2].to_lower().left(3))
	if m < 0 or not p[1].is_valid_int() or not p[3].is_valid_int():
		return -1
	var iso := "%04d-%02d-%02dT%s" % [int(p[3]), m + 1, int(p[1]), p[4]]
	var t := Time.get_unix_time_from_datetime_string(iso)
	return t if t > 1600000000 else -1
