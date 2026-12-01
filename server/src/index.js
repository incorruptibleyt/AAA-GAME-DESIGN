// Bone Chain race server: the online Crypt Race referee.
//
// Each racer fights the same seeded crypt on their own phone. The server only:
//   1. gives each phone a player ID (no account, no email) and keeps its trophies (Ledger),
//   2. pairs two players with close trophies (Lobby),
//   3. runs each race (RaceRoom): one clock for both, passes progress / falls / surges between
//      the two phones, rejects finishes that can't happen, and decides the winner,
//   4. lists the top racers (GET /top).
//
// Routes
//   GET  /                 health check
//   POST /hello            {id?, secret?, name?, trophies?} -> {id, secret, name, trophies, ...}
//   POST /botresult        {id, secret, won, t} -> trophies after a race against a bot
//                          (nobody was online). Bot wins pay at most BOT_WINS_A_DAY a day.
//   GET  /top              top 100 by trophies
//   GET  /lobby            WebSocket, ?id=&secret=&hero=        (find a rival)
//   GET  /race/<rid>       WebSocket, ?id=&ticket=              (one race)
//
// The rules below mirror scripts/race.gd (WIN, STREAK_*, LOSS, SAFE_UNDER, LEAGUES). Keep them
// in step if the game's change.

import { DurableObject } from "cloudflare:workers";

const VERSION = 1;

// Trophies (scripts/race.gd).
const WIN = 20;
const STREAK_STEP = 2;
const STREAK_MAX = 10;
const LOSS = 10;
const SAFE_UNDER = 100;
const LEAGUE_FLOORS = [0, 200, 500, 900, 1400];
// Trophies brought from an offline save the first time a phone says hello (bot races count).
const IMPORT_MAX = 1500;
// Races against bots (nobody online) still count, but only this many wins a day pay trophies.
const BOT_WINS_A_DAY = 15;

// Matching: trophies apart allowed, growing the longer the longest waiter has waited.
const MATCH_BASE = 100;
const MATCH_PER_S = 60;

// Race room timings (ms).
const JOIN_WAIT = 15000;        // both must join this soon after the match, or no race
const COUNTDOWN = 3500;         // 3-2-1 GO
const AWAY_GRACE = 10000;       // a dropped racer may come back this soon
const RACE_MAX = 10 * 60000;    // a race still running after this is called off

// What can't happen (all in seconds from GO). Our fastest robot runs finish in ~55 s.
const LEGS = 5;
const MIN_LEG_S = 3.0;          // no leg (room or boss) is cleared faster than this
const MIN_RACE_S = 30.0;        // no race is won faster than this
const MIN_SURGE_GAP_S = 4.0;    // surges need 16 kill points; not more often than this
const MIN_PROGRESS_GAP_MS = 150;

const HEROES = new Set(["knight", "barbarian", "mage", "rogue"]);

// ---------------------------------------------------------------------------------------------

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;
    try {
      if (path === "/" || path === "/health") {
        return json({ ok: true, server: "bone-chain-race", version: VERSION });
      }
      if (path === "/hello" && request.method === "POST") {
        const body = await readJson(request);
        const out = await ledger(env).hello(body || {});
        return json(out, out.error ? 400 : 200);
      }
      if (path === "/botresult" && request.method === "POST") {
        const body = await readJson(request);
        const out = await ledger(env).botResult(body || {});
        return json(out, out.error ? 400 : 200);
      }
      if (path === "/top" && request.method === "GET") {
        return json({ top: await ledger(env).top(100) });
      }
      if (path === "/lobby") {
        if (request.headers.get("Upgrade") !== "websocket") return json({ error: "websocket only" }, 426);
        return env.LOBBY.get(env.LOBBY.idFromName("main")).fetch(request);
      }
      const m = path.match(/^\/race\/([A-Za-z0-9-]{8,64})$/);
      if (m) {
        if (request.headers.get("Upgrade") !== "websocket") return json({ error: "websocket only" }, 426);
        return env.RACE.get(env.RACE.idFromName(m[1])).fetch(request);
      }
      return json({ error: "not found" }, 404);
    } catch (e) {
      console.error("fetch error", path, e && e.stack);
      return json({ error: "server error" }, 500);
    }
  },
};

function ledger(env) {
  return env.LEDGER.get(env.LEDGER.idFromName("main"));
}

function json(obj, status = 200) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { "content-type": "application/json", "cache-control": "no-store" },
  });
}

async function readJson(request) {
  try {
    const text = await request.text();
    if (text.length > 4096) return null;
    return JSON.parse(text);
  } catch {
    return null;
  }
}

function token(bytes = 18) {
  const a = new Uint8Array(bytes);
  crypto.getRandomValues(a);
  return [...a].map((b) => b.toString(16).padStart(2, "0")).join("");
}

async function sha256(text) {
  const d = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

function cleanName(n) {
  const s = String(n || "").replace(/[^A-Za-z0-9 _-]/g, "").trim().slice(0, 14);
  return s.length >= 2 ? s : "";
}

function leagueFloor(t) {
  let f = 0;
  for (const at of LEAGUE_FLOORS) if (t >= at) f = at;
  return f;
}

function send(ws, obj) {
  try {
    ws.send(JSON.stringify(obj));
  } catch {
    /* gone */
  }
}

// ---------------------------------------------------------------------------------------------
// Ledger: players and their trophies. One instance ("main"), SQLite storage.

export class Ledger extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.sql = ctx.storage.sql;
    this.sql.exec(`CREATE TABLE IF NOT EXISTS players (
      id TEXT PRIMARY KEY, secret TEXT NOT NULL, name TEXT NOT NULL,
      trophies INTEGER NOT NULL DEFAULT 0, best INTEGER NOT NULL DEFAULT 0,
      streak INTEGER NOT NULL DEFAULT 0, wins INTEGER NOT NULL DEFAULT 0,
      losses INTEGER NOT NULL DEFAULT 0, races INTEGER NOT NULL DEFAULT 0,
      flags INTEGER NOT NULL DEFAULT 0, created INTEGER NOT NULL, seen INTEGER NOT NULL)`);
    this.sql.exec(`CREATE INDEX IF NOT EXISTS players_trophies ON players (trophies DESC)`);
    this.sql.exec(`CREATE TABLE IF NOT EXISTS results (
      race TEXT PRIMARY KEY, winner TEXT, loser TEXT, why TEXT, time REAL, at INTEGER NOT NULL)`);
  }

  _row(id) {
    const rows = this.sql.exec(`SELECT * FROM players WHERE id = ?`, id).toArray();
    return rows[0] || null;
  }

  _public(p) {
    return { id: p.id, name: p.name, trophies: p.trophies, best: p.best, streak: p.streak,
             wins: p.wins, losses: p.losses, races: p.races };
  }

  // A phone says hello. New phone (no id): make one. Known phone: check its secret.
  async hello({ id, secret, name, trophies }) {
    const now = Date.now();
    if (id && secret) {
      const p = this._row(String(id));
      if (p && p.secret === (await sha256(String(secret)))) {
        const nm = cleanName(name);
        if (nm && nm !== p.name) this.sql.exec(`UPDATE players SET name = ? WHERE id = ?`, nm, p.id);
        this.sql.exec(`UPDATE players SET seen = ? WHERE id = ?`, now, p.id);
        return { ...this._public(this._row(p.id)), version: VERSION };
      }
      // Unknown or wrong secret: fall through and give a fresh ID (the old one stays as it was).
    }
    const newId = token(9);
    const newSecret = token(18);
    const t = Math.max(0, Math.min(IMPORT_MAX, Math.floor(Number(trophies) || 0)));
    const nm = cleanName(name) || "Racer" + String(Math.floor(1000 + Math.random() * 9000));
    this.sql.exec(
      `INSERT INTO players (id, secret, name, trophies, best, created, seen) VALUES (?, ?, ?, ?, ?, ?, ?)`,
      newId, await sha256(newSecret), nm, t, t, now, now);
    return { ...this._public(this._row(newId)), secret: newSecret, created: true, version: VERSION };
  }

  // For the lobby: is this the real player? Returns the public row or null.
  async auth(id, secret) {
    if (!id || !secret) return null;
    const p = this._row(String(id));
    if (!p || p.secret !== (await sha256(String(secret)))) return null;
    return this._public(p);
  }

  // A race ended. Applies trophies once per race. Returns {winnerId: {...}, loserId: {...}}.
  async result({ race, winner, loser, why, time, flagged }) {
    const done = this.sql.exec(`SELECT race FROM results WHERE race = ?`, race).toArray();
    if (done.length) return { repeat: true };
    this.sql.exec(`INSERT INTO results (race, winner, loser, why, time, at) VALUES (?, ?, ?, ?, ?, ?)`,
      race, winner || null, loser || null, why || "", time || 0, Date.now());
    const out = {};
    const w = winner ? this._row(winner) : null;
    const l = loser ? this._row(loser) : null;
    if (w) {
      const gain = WIN + Math.min(STREAK_MAX, STREAK_STEP * w.streak);
      const after = w.trophies + gain;
      this.sql.exec(`UPDATE players SET trophies = ?, best = MAX(best, ?), streak = streak + 1,
        wins = wins + 1, races = races + 1 WHERE id = ?`, after, after, w.id);
      out[w.id] = { before: w.trophies, after, delta: gain, streak_bonus: gain - WIN };
    }
    if (l) {
      const before = l.trophies;
      const after = before < SAFE_UNDER ? before : Math.max(leagueFloor(before), before - LOSS);
      this.sql.exec(`UPDATE players SET trophies = ?, streak = 0, losses = losses + 1,
        races = races + 1 WHERE id = ?`, after, l.id);
      out[l.id] = { before, after, delta: after - before, streak_bonus: 0 };
    }
    for (const id of flagged || []) {
      this.sql.exec(`UPDATE players SET flags = flags + 1 WHERE id = ?`, id);
    }
    return out;
  }

  // A race against a bot ended. The phone says who won; the server can only check that the
  // race took a believable time, so bot wins are capped a day.
  async botResult({ id, secret, won, t }) {
    if (!(await this.auth(id, secret))) return { error: "unknown_player" };
    const p = this._row(String(id));
    const day = new Date().toISOString().slice(0, 10);
    this.sql.exec(`CREATE TABLE IF NOT EXISTS botdays (id TEXT, day TEXT, wins INTEGER, PRIMARY KEY (id, day))`);
    const row = this.sql.exec(`SELECT wins FROM botdays WHERE id = ? AND day = ?`, p.id, day).toArray()[0];
    const winsToday = row ? row.wins : 0;
    const time = Number(t) || 0;
    let delta = 0;
    let streak = p.streak;
    let note = "";
    if (won && time >= MIN_RACE_S && winsToday < BOT_WINS_A_DAY) {
      delta = WIN + Math.min(STREAK_MAX, STREAK_STEP * p.streak);
      streak += 1;
      this.sql.exec(`INSERT INTO botdays (id, day, wins) VALUES (?, ?, 1)
        ON CONFLICT (id, day) DO UPDATE SET wins = wins + 1`, p.id, day);
    } else if (won) {
      note = time < MIN_RACE_S ? "too_fast" : "bot_cap";
    } else {
      const after = p.trophies < SAFE_UNDER ? p.trophies : Math.max(leagueFloor(p.trophies), p.trophies - LOSS);
      delta = after - p.trophies;
      streak = 0;
    }
    const after = p.trophies + delta;
    this.sql.exec(`UPDATE players SET trophies = ?, best = MAX(best, ?), streak = ?, wins = wins + ?,
      losses = losses + ?, races = races + 1, seen = ? WHERE id = ?`,
      after, after, streak, won && delta > 0 ? 1 : 0, won ? 0 : 1, Date.now(), p.id);
    return { before: p.trophies, after, delta, note };
  }

  async top(n = 100) {
    return this.sql.exec(
      `SELECT name, trophies, wins FROM players WHERE races > 0 AND flags < 3
       ORDER BY trophies DESC, wins DESC LIMIT ?`, Math.min(200, n)).toArray();
  }
}

// ---------------------------------------------------------------------------------------------
// Lobby: players waiting for a rival. Pairs the two closest in trophies, then hands both a race.

export class Lobby extends DurableObject {
  async fetch(request) {
    const url = new URL(request.url);
    const id = url.searchParams.get("id");
    const secret = url.searchParams.get("secret");
    const hero = HEROES.has(url.searchParams.get("hero")) ? url.searchParams.get("hero") : "knight";
    const me = await ledger(this.env).auth(id, secret);
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    if (!me) {
      server.accept();
      send(server, { t: "error", why: "unknown_player" });
      server.close(4001, "unknown player");
      return new Response(null, { status: 101, webSocket: client });
    }
    // One search per player: a second one replaces the first.
    for (const old of this.ctx.getWebSockets(me.id)) {
      send(old, { t: "error", why: "replaced" });
      try { old.close(4002, "replaced"); } catch { /* */ }
    }
    this.ctx.acceptWebSocket(server, [me.id]);
    server.serializeAttachment({ id: me.id, name: me.name, hero, trophies: me.trophies, since: Date.now() });
    send(server, { t: "wait", online: this._waiting().length });
    await this._match();
    return new Response(null, { status: 101, webSocket: client });
  }

  _waiting() {
    const out = [];
    for (const ws of this.ctx.getWebSockets()) {
      const a = ws.deserializeAttachment();
      if (a && !a.matched) out.push({ ws, a });
    }
    return out.sort((x, y) => x.a.since - y.a.since);
  }

  async _match() {
    const now = Date.now();
    const list = this._waiting();
    const used = new Set();
    for (let i = 0; i < list.length; i++) {
      if (used.has(i)) continue;
      const A = list[i];
      const window = MATCH_BASE + MATCH_PER_S * ((now - A.a.since) / 1000);
      let best = -1;
      let bestGap = Infinity;
      for (let j = i + 1; j < list.length; j++) {
        if (used.has(j) || list[j].a.id === A.a.id) continue;
        const gap = Math.abs(list[j].a.trophies - A.a.trophies);
        if (gap <= window && gap < bestGap) { best = j; bestGap = gap; }
      }
      if (best < 0) continue;
      used.add(i);
      used.add(best);
      await this._start(A, list[best]);
    }
    if (this._waiting().length >= 2) {
      await this.ctx.storage.setAlarm(Date.now() + 1000);
    }
  }

  async _start(A, B) {
    const rid = crypto.randomUUID();
    const seed = crypto.getRandomValues(new Uint32Array(1))[0] & 0x7fffffff;
    const racers = [A, B].map(({ a }) => ({ id: a.id, name: a.name, hero: a.hero, trophies: a.trophies, ticket: token(12) }));
    await this.env.RACE.get(this.env.RACE.idFromName(rid)).setup({ rid, seed, racers });
    for (const [k, { ws, a }] of [A, B].entries()) {
      a.matched = true;
      ws.serializeAttachment(a);
      const r = racers[1 - k];
      send(ws, { t: "match", race: rid, seed, ticket: racers[k].ticket,
                 rival: { name: r.name, hero: r.hero, trophies: r.trophies } });
      // The phone closes the lobby itself once it has read this (a close sent right after
      // can arrive first on some clients and the match would be lost).
    }
  }

  async alarm() {
    await this._match();
  }

  async webSocketMessage(ws, msg) {
    let m;
    try { m = JSON.parse(msg); } catch { return; }
    if (m.t === "cancel") {
      try { ws.close(1000, "cancelled"); } catch { /* */ }
    } else if (m.t === "ping") {
      send(ws, { t: "wait", online: this._waiting().length });
    }
  }

  async webSocketClose(ws) {
    const a = ws.deserializeAttachment();
    if (a) { a.matched = true; ws.serializeAttachment(a); }
  }

  async webSocketError(ws) {
    await this.webSocketClose(ws);
  }
}

// ---------------------------------------------------------------------------------------------
// RaceRoom: one race between two players. State lives in storage, so it survives hibernation.

export class RaceRoom extends DurableObject {
  async _load() {
    return (await this.ctx.storage.get("s")) || null;
  }

  async _save(s) {
    await this.ctx.storage.put("s", s);
  }

  // Called by the lobby when two players are paired.
  async setup({ rid, seed, racers }) {
    const s = {
      rid, seed, phase: "wait", created: Date.now(), go_at: 0, winner: null,
      racers: Object.fromEntries(racers.map((r) => [r.id, {
        ...r, joined: false, legs: 0, frac: 0, leg_t: [], last_p: 0, last_surge: -1e9,
        away_at: 0, left: false, finished: 0, rejected: false,
      }])),
    };
    await this._save(s);
    await this.ctx.storage.setAlarm(Date.now() + JOIN_WAIT * this._k);
    return true;
  }

  _other(s, id) {
    return Object.keys(s.racers).find((k) => k !== id);
  }

  _ws(id) {
    return this.ctx.getWebSockets(id)[0] || null;
  }

  _tell(id, obj) {
    for (const ws of this.ctx.getWebSockets(id)) send(ws, obj);
  }

  // TIME_SCALE (test runs only, `wrangler dev --var TIME_SCALE:0.1`) shrinks the waits and limits.
  get _k() {
    const k = Number(this.env.TIME_SCALE || 1);
    return k > 0 && k <= 1 ? k : 1;
  }

  _since_go(s) {
    return (Date.now() - s.go_at) / 1000;
  }

  async fetch(request) {
    const url = new URL(request.url);
    const id = url.searchParams.get("id");
    const ticket = url.searchParams.get("ticket");
    const s = await this._load();
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    const r = s && s.racers[id];
    if (!r || r.ticket !== ticket || (s.phase === "done" && !(s.results && s.results[id]))) {
      server.accept();
      send(server, { t: "error", why: s && s.phase === "done" ? "race_over" : "bad_ticket" });
      server.close(4003, "no");
      return new Response(null, { status: 101, webSocket: client });
    }
    if (s.phase === "done") {
      // Came back after the end (the result was missed): say it again.
      server.accept();
      send(server, s.results[id]);
      return new Response(null, { status: 101, webSocket: client });
    }
    for (const old of this.ctx.getWebSockets(id)) {
      try { old.close(4002, "replaced"); } catch { /* */ }
    }
    this.ctx.acceptWebSocket(server, [id]);
    const other = this._other(s, id);
    const back = r.joined && r.away_at > 0;
    r.joined = true;
    r.away_at = 0;
    const o = s.racers[other];
    send(server, {
      t: "hello", phase: s.phase, seed: s.seed,
      rival: { name: o.name, hero: o.hero, trophies: o.trophies, legs: o.legs, frac: o.frac },
      go_in: s.phase === "wait" ? null : s.go_at - Date.now(),
    });
    if (back) this._tell(other, { t: "rival_back" });
    if (s.phase === "wait" && o.joined) {
      s.phase = "race";
      s.go_at = Date.now() + COUNTDOWN;
      for (const k of Object.keys(s.racers)) this._tell(k, { t: "go", go_in: COUNTDOWN });
      await this.ctx.storage.setAlarm(s.go_at + RACE_MAX);
    }
    await this._save(s);
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(ws, msg) {
    if (typeof msg !== "string" || msg.length > 512) return;
    let m;
    try { m = JSON.parse(msg); } catch { return; }
    const [id] = this.ctx.getTags(ws);
    const s = await this._load();
    if (!s || !s.racers[id]) return;
    if (m.t === "ping") { send(ws, { t: "pong", c: m.c, go_in: s.go_at ? s.go_at - Date.now() : null }); return; }
    if (s.phase !== "race") return;
    const me = s.racers[id];
    const other = this._other(s, id);
    const t = this._since_go(s);
    if (m.t === "leave") {
      me.left = true;
      await this._end(s, other, id, "left");
      return;
    }
    if (t < 0 || me.finished || me.rejected) return;
    switch (m.t) {
      case "p": {
        const now = Date.now();
        if (now - me.last_p < MIN_PROGRESS_GAP_MS * this._k) return;
        me.last_p = now;
        const legs = Math.max(0, Math.min(LEGS - 1, Math.floor(Number(m.legs) || 0)));
        const frac = Math.max(0, Math.min(0.97, Number(m.frac) || 0));
        if (legs < me.legs) return;               // never backwards
        if (legs > me.legs + 1 || !this._leg_ok(me, legs, t)) {
          this._reject(s, id, "too_fast");
          break;
        }
        while (me.leg_t.length < legs) me.leg_t.push(t);
        me.legs = legs;
        me.frac = frac;
        this._tell(other, { t: "p", legs, frac });
        break;
      }
      case "down": case "up": case "boss":
        this._tell(other, { t: m.t });
        break;
      case "surge": {
        if (t - me.last_surge < MIN_SURGE_GAP_S * this._k) return;
        me.last_surge = t;
        this._tell(other, { t: "surge", big: !!m.big && s.racers[other].legs >= LEGS - 1 });
        break;
      }
      case "finish": {
        if (me.legs < LEGS - 1 || t < MIN_RACE_S * this._k || !this._leg_ok(me, LEGS, t)) {
          this._reject(s, id, "too_fast");
          break;
        }
        while (me.leg_t.length < LEGS) me.leg_t.push(t);
        me.legs = LEGS;
        me.finished = t;
        await this._end(s, id, other, "finish");
        return;
      }
      default:
        return;
    }
    await this._save(s);
  }

  // Is reaching `legs` legs done at time t possible? Each leg takes at least MIN_LEG_S.
  _leg_ok(me, legs, t) {
    const prev = me.leg_t.length ? me.leg_t[me.leg_t.length - 1] : 0;
    const newLegs = legs - me.leg_t.length;
    if (newLegs <= 0) return true;
    return t - prev >= (MIN_LEG_S * newLegs - 0.25) * this._k;
  }

  // A result that can't happen: that racer can no longer win this race. The rival is told
  // nothing (they just keep racing) and wins at the finish, or when time runs out.
  _reject(s, id, why) {
    const me = s.racers[id];
    me.rejected = true;
    s.flagged = [...(s.flagged || []), id];
    this._tell(id, { t: "rejected", why });
    console.log("race", s.rid, "rejected", id, why);
  }

  async _end(s, winner, loser, why) {
    if (s.phase === "done") return;
    s.phase = "done";
    s.winner = winner;
    const time = winner ? s.racers[winner].finished || this._since_go(s) : 0;
    await this._save(s);
    const res = await ledger(this.env).result({ race: s.rid, winner, loser, why, time, flagged: s.flagged || [] });
    s.results = {};
    for (const k of Object.keys(s.racers)) {
      const r = res[k] || { before: s.racers[k].trophies, after: s.racers[k].trophies, delta: 0, streak_bonus: 0 };
      s.results[k] = { t: "result", won: k === winner, why, time: Math.round(time * 10) / 10, ...r };
      // Not closed from here: the phone closes once it has read the result (a close sent
      // straight after can overtake it on some clients).
      this._tell(k, s.results[k]);
    }
    await this._save(s);
    await this.ctx.storage.deleteAlarm();
  }

  async _void(s, why) {
    if (s.phase === "done") return;
    s.phase = "done";
    await this._save(s);
    s.results = {};
    for (const k of Object.keys(s.racers)) {
      s.results[k] = { t: "void", why };
      this._tell(k, s.results[k]);
    }
    await this._save(s);
  }

  async alarm() {
    const s = await this._load();
    if (!s || s.phase === "done") return;
    const now = Date.now();
    if (s.phase === "wait") {
      await this._void(s, "no_show");    // the rival never came: the phone races a bot instead
      return;
    }
    if (now >= s.go_at + RACE_MAX) {
      const live = Object.keys(s.racers).filter((k) => !s.racers[k].rejected);
      if (live.length === 1) await this._end(s, live[0], this._other(s, live[0]), "time");
      else await this._void(s, "time");
      return;
    }
    const ids = Object.keys(s.racers);
    const gone = ids.filter((k) => s.racers[k].away_at && now - s.racers[k].away_at >= AWAY_GRACE * this._k);
    if (gone.length === 2) { await this._void(s, "both_away"); return; }
    if (gone.length === 1) { await this._end(s, this._other(s, gone[0]), gone[0], "away"); return; }
    await this._arm(s);
  }

  async _arm(s) {
    const aways = Object.values(s.racers).filter((r) => r.away_at).map((r) => r.away_at + AWAY_GRACE * this._k);
    const next = Math.min(s.go_at + RACE_MAX, ...aways);
    await this.ctx.storage.setAlarm(next);
  }

  async webSocketClose(ws) {
    const [id] = this.ctx.getTags(ws);
    const s = await this._load();
    if (!s || s.phase !== "race" || !s.racers[id]) return;
    if (this.ctx.getWebSockets(id).some((w) => w !== ws && w.readyState === 1)) return;   // replaced
    s.racers[id].away_at = Date.now();
    this._tell(this._other(s, id), { t: "rival_away", back_in: AWAY_GRACE * this._k });
    await this._save(s);
    await this._arm(s);
  }

  async webSocketError(ws) {
    await this.webSocketClose(ws);
  }
}
