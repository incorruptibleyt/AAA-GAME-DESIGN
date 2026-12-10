class_name Deals
## Version 606 (12-critic review of 598, fix 8: "once upgrades are maxed, the Upgrades tab
## fills up with things from other tabs: the Bazaar's featured look and the vault's next
## look, so two tabs each show a featured look"): with every Armory upgrade bought, the
## Upgrades tab becomes the day's deal shelf, with things no other tab shows.
##
## - The Vault deal: one Legend Vault look (of the three cheapest still to own) at a
##   quarter off, for today only.
## - The Bazaar's back room: a look from the Bazaar that is not on today's shelf, at a
##   fifth off (a chance at a look the daily three may not bring for weeks).
##
## Both are picked once a day and kept in the save, so buying one doesn't swap in another
## until the next day.
##
## Archero 2 review repairs (Dec 10): "VAULT DEAL · 25% OFF TODAY" was the same hurry-up trick
## players hate in Archero 2's shop, coins or not. The deals now last a week (from Monday) and
## no tag says "today".

const SECTION := "deals"
const VAULT_OFF := 0.25
const BACK_ROOM_OFF := 0.2


## This week's deals: {"vault": legend id or "", "back": [slot, key] or []}.
static func today(cfg: ConfigFile, day := "") -> Dictionary:
	var real := day if day != "" else Curses.today()
	day = week(real)
	if str(cfg.get_value(SECTION, "day", "")) == day:
		return {"vault": str(cfg.get_value(SECTION, "vault", "")), "back": cfg.get_value(SECTION, "back", [])}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("deals" + day)
	# The Vault: one of the three cheapest Legend looks still to own.
	var left := Legends.LIST.filter(func(d: Dictionary) -> bool: return bool(d.ready) and not Legends.owns(cfg, str(d.id)))
	left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.price) < int(b.price))
	var vault := ""
	if not left.is_empty():
		vault = str(left[rng.randi() % mini(3, left.size())].id)
	# The back room: a Bazaar look you don't have that today's shelf doesn't show.
	var shelf := Bazaar.today(cfg, real)   # (the real day: Bazaar.today saves its key)
	var back_left := Bazaar.pool().filter(func(l: Array) -> bool:
		return not Bazaar.has(cfg, l[0], l[1]) and not shelf.has(l))
	var back: Array = []
	if not back_left.is_empty():
		back = back_left[rng.randi() % back_left.size()]
	cfg.set_value(SECTION, "day", day)
	cfg.set_value(SECTION, "vault", vault)
	cfg.set_value(SECTION, "back", back)
	return {"vault": vault, "back": back}


## What Legend look `id` costs today (a quarter off when it's the day's Vault deal).
static func legend_price(cfg: ConfigFile, id: String) -> int:
	var full := int(Legends.def(id).get("price", 0))
	if full > 0 and str(today(cfg).vault) == id:
		return roundi(full * (1.0 - VAULT_OFF) / 50.0) * 50
	return full


## What Bazaar look [slot, key] costs today (a fifth off when it's the back room's look).
static func bazaar_price(cfg: ConfigFile, slot: String, key: String) -> int:
	var full := Bazaar.price(slot, key)
	if full > 0 and today(cfg).back == [slot, key]:
		return roundi(full * (1.0 - BACK_ROOM_OFF) / 10.0) * 10
	return full


## True when look [slot, key] can be bought today: on the Bazaar's shelf or in its back room.
static func bazaar_on_sale(cfg: ConfigFile, slot: String, key: String) -> bool:
	return Bazaar.today(cfg).has([slot, key]) or today(cfg).back == [slot, key]


## The Monday that starts the week of `day` (today when ""), as "2026-12-07": the deals' key.
static func week(day := "") -> String:
	if day == "":
		day = Curses.today()
	var t := Time.get_unix_time_from_datetime_string(day)
	var wd := int(Time.get_datetime_dict_from_unix_time(t).weekday)   # 0 = Sunday
	return Time.get_date_string_from_unix_time(t - ((wd + 6) % 7) * 86400)
