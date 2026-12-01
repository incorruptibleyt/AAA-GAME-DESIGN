class_name NetRace
extends Node
## Online Crypt Race (part B of the live race plan): the phone's side of the race server
## (server/src/index.js, on Cloudflare). The server gives this phone a player ID, keeps its
## trophies, pairs it with a real rival, and referees the race. Only small messages go back
## and forth: where you are on the track, falls, surges, the boss, the finish.
##
## Nothing here runs until the player opens the Crypt Race, and nothing personal is sent: a
## random player ID made by the server, the hero picked, trophies and race progress.
##
## When nobody is found in SEARCH_TIME seconds (or the phone is offline, or the server is
## off), the race is against a bot, marked BOT, as before. Those results are sent to the
## server afterwards too (/botresult), so the trophies stay one number.

const SECTION := "net"
## The server's address (printed by the "Race server" GitHub workflow when it deploys).
## Empty switches online racing off (bots only, as in part A). A robot run can point
## elsewhere with `netrace=URL`.
const SERVER_URL := ""
const SEARCH_TIME := 8.0
const SEND_EVERY := 0.5        # progress messages, at most this often
const RESULT_WAIT := 3.0       # after crossing the line, wait this long for the server's word
const MAX_PENDING := 10

static var instance: NetRace
static var url_override := ""

signal matched(info: Dictionary)
signal search_failed(why: String)

var _http_hello: HTTPRequest
var _http_bot: HTTPRequest
var _lobby: WebSocketPeer
var _race_ws: WebSocketPeer
var _race_url := ""
var _lobby_state := WebSocketPeer.STATE_CLOSED
var _race_state := WebSocketPeer.STATE_CLOSED
var _searching := false
var _rival: NetRival
var _hello_done := false
var _bot_busy := false
var online_count := 0          # how many are searching (from the lobby)
var go_at_ms := -1             # Time.get_ticks_msec() of the server's GO (-1: not yet)
var race_info := {}            # the "match" message
var result := {}               # the server's "result" for this race ({} until it comes)
var voided := ""               # the server called the race off ("no_show", ...)
var _last_send := 0.0
var _last_sent_legs := -1
var _last_sent_frac := -1.0
var _reconnect_t := 0.0


func _ready() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http_hello = HTTPRequest.new()
	_http_hello.timeout = 10.0
	_http_hello.request_completed.connect(_on_hello)
	add_child(_http_hello)
	_http_bot = HTTPRequest.new()
	_http_bot.timeout = 10.0
	_http_bot.request_completed.connect(_on_bot_result)
	add_child(_http_bot)


static func base_url() -> String:
	if url_override != "":
		return url_override.strip_edges().trim_suffix("/")
	return SERVER_URL.strip_edges().trim_suffix("/")


static func configured() -> bool:
	return base_url().begins_with("http")


static func _ws_url() -> String:
	return base_url().replace("https://", "wss://").replace("http://", "ws://")


## True once this phone has an ID from the server (a hello went through).
func ready_online() -> bool:
	var cfg := Game._load_save()
	return configured() and str(cfg.get_value(SECTION, "id", "")) != "" and _hello_done


# ---------------------------------------------------------------- hello and trophies

## Says hello to the server (once a session, or again after a failure): gets or checks this
## phone's ID, and takes the server's trophies as the true count.
func hello() -> void:
	if not configured() or _http_hello.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var cfg := Game._load_save()
	var body := {"trophies": Race.trophies(cfg)}
	var id := str(cfg.get_value(SECTION, "id", ""))
	if id != "":
		body.id = id
		body.secret = str(cfg.get_value(SECTION, "secret", ""))
	_http_hello.request(base_url() + "/hello", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))


func _on_hello(res: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if res != HTTPRequest.RESULT_SUCCESS or code != 200:
		print("[net] hello failed (%d, %d)" % [res, code])
		return
	var d = JSON.parse_string(body.get_string_from_utf8())
	if not d is Dictionary or not d.has("id"):
		return
	var cfg := Game._load_save()
	cfg.set_value(SECTION, "id", str(d.id))
	if d.has("secret"):
		cfg.set_value(SECTION, "secret", str(d.secret))
	cfg.set_value(SECTION, "name", str(d.get("name", "")))
	_take_trophies(cfg, int(d.get("trophies", Race.trophies(cfg))), int(d.get("best", 0)))
	Game.write_save(cfg)
	_hello_done = true
	print("[net] hello: player %s, trophies %d" % [str(d.id), Race.trophies(cfg)])
	_flush_bot_results()


## The server's count wins (it can't be edited on the phone).
static func _take_trophies(cfg: ConfigFile, t: int, best := 0) -> void:
	cfg.set_value(Race.SECTION, "trophies", maxi(0, t))
	if maxi(t, best) > Race.best(cfg):
		cfg.set_value(Race.SECTION, "best", maxi(t, best))


## A race against a bot ended: queue its result for the server.
func queue_bot_result(won: bool, t: float) -> void:
	if not configured():
		return
	var cfg := Game._load_save()
	var q: Array = cfg.get_value(SECTION, "pending", [])
	q.append({"won": won, "t": snappedf(t, 0.1)})
	while q.size() > MAX_PENDING:
		q.pop_front()
	cfg.set_value(SECTION, "pending", q)
	Game.write_save(cfg)
	_flush_bot_results()


func _flush_bot_results() -> void:
	if _bot_busy or not _hello_done:
		return
	var cfg := Game._load_save()
	var q: Array = cfg.get_value(SECTION, "pending", [])
	if q.is_empty():
		return
	var r: Dictionary = q[0]
	var body := {"id": str(cfg.get_value(SECTION, "id", "")), "secret": str(cfg.get_value(SECTION, "secret", "")),
		"won": bool(r.won), "t": float(r.t)}
	_bot_busy = _http_bot.request(base_url() + "/botresult", ["Content-Type: application/json"],
		HTTPClient.METHOD_POST, JSON.stringify(body)) == OK


func _on_bot_result(res: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	_bot_busy = false
	if res != HTTPRequest.RESULT_SUCCESS:
		return   # offline: try again later
	var cfg := Game._load_save()
	var q: Array = cfg.get_value(SECTION, "pending", [])
	if not q.is_empty():
		q.pop_front()   # sent (a 400 is dropped too, so one bad entry can't block the rest)
	cfg.set_value(SECTION, "pending", q)
	var d = JSON.parse_string(body.get_string_from_utf8())
	if code == 200 and d is Dictionary and d.has("after"):
		_take_trophies(cfg, int(d.after))
	Game.write_save(cfg)
	if not q.is_empty():
		_flush_bot_results()


# ---------------------------------------------------------------- finding a rival

## Starts looking for a real rival. `matched` fires with the race, or `search_failed` when
## the server can't be reached (the caller races a bot instead; it also gives up itself
## after SEARCH_TIME).
func search(hero_id: String) -> bool:
	if not ready_online():
		hello()
		return false
	cancel_search()
	leave_race()
	var cfg := Game._load_save()
	var url := "%s/lobby?id=%s&secret=%s&hero=%s" % [_ws_url(), str(cfg.get_value(SECTION, "id", "")),
		str(cfg.get_value(SECTION, "secret", "")), hero_id]
	_lobby = WebSocketPeer.new()
	if _lobby.connect_to_url(url) != OK:
		_lobby = null
		return false
	_searching = true
	online_count = 0
	return true


func cancel_search() -> void:
	_searching = false
	if _lobby:
		if _lobby.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_lobby.send_text(JSON.stringify({"t": "cancel"}))
		_lobby.close()
	_lobby = null


func searching() -> bool:
	return _searching


# ---------------------------------------------------------------- one race

## The rival for a matched race (call after `matched`).
func make_rival(info: Dictionary) -> NetRival:
	var r := NetRival.new()
	var rv: Dictionary = info.get("rival", {})
	r.name = str(rv.get("name", "Rival"))
	r.hero_id = str(rv.get("hero", "knight"))
	if not Heroes.LIST.any(func(h) -> bool: return str(h.id) == r.hero_id):
		r.hero_id = "knight"
	r.trophies = int(rv.get("trophies", 0))
	_rival = r
	return r


func _join_race(info: Dictionary) -> void:
	race_info = info
	result = {}
	voided = ""
	go_at_ms = -1
	_last_sent_legs = -1
	_last_sent_frac = -1.0
	var cfg := Game._load_save()
	_race_url = "%s/race/%s?id=%s&ticket=%s" % [_ws_url(), str(info.race), str(cfg.get_value(SECTION, "id", "")), str(info.ticket)]
	_race_ws = WebSocketPeer.new()
	_race_ws.connect_to_url(_race_url)


func in_race() -> bool:
	return _race_ws != null


## Milliseconds to the server's GO (a big number while it hasn't said).
func ms_to_go() -> int:
	return 999999 if go_at_ms < 0 else go_at_ms - Time.get_ticks_msec()


func send(msg: Dictionary) -> void:
	if _race_ws and _race_ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_race_ws.send_text(JSON.stringify(msg))


## Where this racer is on the track (sent at most every SEND_EVERY, and at once on a new room).
func send_progress(legs: int, frac: float, t: float) -> void:
	legs = clampi(legs, 0, Race.LEGS - 1)
	frac = snappedf(clampf(frac, 0.0, 0.97), 0.01)
	if legs != _last_sent_legs or (t - _last_send >= SEND_EVERY and absf(frac - _last_sent_frac) >= 0.02):
		_last_send = t
		_last_sent_legs = legs
		_last_sent_frac = frac
		send({"t": "p", "legs": legs, "frac": frac})


func leave_race(walked_out := false) -> void:
	if walked_out:
		send({"t": "leave"})
	if _race_ws:
		_race_ws.close()
	_race_ws = null
	_rival = null


# ---------------------------------------------------------------- the sockets

func _process(delta: float) -> void:
	if _lobby:
		_lobby.poll()
		while _lobby and _lobby.get_available_packet_count() > 0:
			_on_lobby(_lobby.get_packet().get_string_from_utf8())
		if _lobby and _lobby.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			if _searching:
				_searching = false
				print("[net] lobby closed (%d %s)" % [_lobby.get_close_code(), _lobby.get_close_reason()])
				search_failed.emit("closed %d" % _lobby.get_close_code())
			_lobby = null
	if _race_ws:
		_race_ws.poll()
		while _race_ws and _race_ws.get_available_packet_count() > 0:
			_on_race(_race_ws.get_packet().get_string_from_utf8())
		if _race_ws and _race_ws.get_ready_state() == WebSocketPeer.STATE_CLOSED and result.is_empty() and voided == "":
			# Dropped (tunnel, lift, a phone call): try again every 2 s; the server waits 10 s.
			_reconnect_t += delta
			if _reconnect_t >= 2.0:
				_reconnect_t = 0.0
				print("[net] reconnecting to the race")
				_race_ws = WebSocketPeer.new()
				_race_ws.connect_to_url(_race_url)


func _on_lobby(text: String) -> void:
	var m = JSON.parse_string(text)
	if not m is Dictionary:
		return
	match str(m.get("t", "")):
		"wait":
			online_count = int(m.get("online", 0))
		"match":
			if not _searching:
				return   # gave up already (raced a bot): the server calls that race off
			_searching = false
			_lobby.close()
			_lobby = null
			_join_race(m)
			matched.emit(m)
		"error":
			print("[net] lobby: %s" % str(m.get("why", "")))
			if str(m.get("why", "")) == "unknown_player":
				_hello_done = false
				var cfg := Game._load_save()
				cfg.set_value(SECTION, "id", "")
				Game.write_save(cfg)
				hello()


func _on_race(text: String) -> void:
	var m = JSON.parse_string(text)
	if not m is Dictionary:
		return
	var t := str(m.get("t", ""))
	match t:
		"hello":
			if m.get("go_in") != null:
				go_at_ms = Time.get_ticks_msec() + int(m.go_in)
		"go":
			go_at_ms = Time.get_ticks_msec() + int(m.get("go_in", 3500))
		"p":
			if _rival:
				_rival.net_legs = int(m.get("legs", 0))
				_rival.net_frac = float(m.get("frac", 0.0))
		"down", "up", "surge", "boss", "rival_away", "rival_back":
			if _rival:
				_rival.events.append(t)
		"result":
			if not result.is_empty():
				return   # (said again after a reconnect)
			result = m
			if _rival and not bool(m.get("won", false)):
				_rival.events.append("finish")   # they crossed the line first
			elif _rival and str(m.get("why", "")) != "finish":
				_rival.events.append("won")      # they left or dropped out (our own finish is handled at the line)
		"void":
			if voided != "" or not result.is_empty():
				return
			voided = str(m.get("why", "void"))
			if _rival:
				_rival.events.append("void")
		"rejected":
			print("[net] the server rejected this race: %s" % str(m.get("why", "")))
		"error":
			print("[net] race: %s" % str(m.get("why", "")))
			if voided != "" or not result.is_empty():
				return
			voided = str(m.get("why", "error"))
			if _rival:
				_rival.events.append("void")
