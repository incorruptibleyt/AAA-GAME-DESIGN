// Robot test for the race server: two (or more) fake phones race each other.
// Run the server first:  npx wrangler dev --port 8787 --var TIME_SCALE:0.1
// then:                  node test/two_racers.mjs [http://127.0.0.1:8787]
// With TIME_SCALE 0.1 every limit is 10x smaller (min race 3 s, min leg 0.3 s, away grace 1 s).

const BASE = process.argv[2] || "http://127.0.0.1:8787";
const WS = BASE.replace(/^http/, "ws");
const K = 0.1;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let failed = 0;

function check(ok, what) {
  console.log((ok ? "  ok   " : "  FAIL ") + what);
  if (!ok) failed++;
}

async function hello(body) {
  const r = await fetch(BASE + "/hello", { method: "POST", body: JSON.stringify(body) });
  return r.json();
}

// A socket that collects every message, with wait(type) to await the next one of a type.
function sock(url) {
  const ws = new WebSocket(url);
  const got = [];
  const waiters = [];
  ws.addEventListener("message", (e) => {
    const m = JSON.parse(e.data);
    got.push(m);
    for (const w of [...waiters]) if (w.t === m.t) { waiters.splice(waiters.indexOf(w), 1); w.res(m); }
  });
  const open = new Promise((res, rej) => { ws.addEventListener("open", res); ws.addEventListener("error", rej); });
  const closed = new Promise((res) => ws.addEventListener("close", (e) => res(e.code)));
  return {
    ws, got, open, closed,
    send: (o) => ws.send(JSON.stringify(o)),
    wait(t, ms = 8000) {
      const seen = got.find((m) => m.t === t && !m._used);
      if (seen) { seen._used = true; return Promise.resolve(seen); }
      return new Promise((res, rej) => {
        const w = { t, res: (m) => { m._used = true; res(m); } };
        waiters.push(w);
        setTimeout(() => rej(new Error("timeout waiting for " + t)), ms);
      });
    },
  };
}

async function pairUp(a, b, heroA = "knight", heroB = "mage") {
  const la = sock(`${WS}/lobby?id=${a.id}&secret=${a.secret}&hero=${heroA}`);
  await la.open;
  await sleep(100);
  const lb = sock(`${WS}/lobby?id=${b.id}&secret=${b.secret}&hero=${heroB}`);
  const [ma, mb] = await Promise.all([la.wait("match"), lb.wait("match")]);
  return [ma, mb];
}

function joinRace(p, m) {
  return sock(`${WS}/race/${m.race}?id=${p.id}&ticket=${m.ticket}`);
}

// Plays a clean race: legs every legS seconds, a surge on the way, then the finish.
async function run(r, legS) {
  for (let leg = 0; leg < 5; leg++) {
    r.send({ t: "p", legs: leg, frac: 0.5 });
    if (leg === 2) r.send({ t: "surge" });
    if (leg === 4) r.send({ t: "boss" });
    await sleep(legS * 1000);
  }
  r.send({ t: "finish" });
}

async function main() {
  console.log("Server:", BASE);
  const health = await (await fetch(BASE + "/")).json();
  check(health.ok === true, "health check");

  console.log("1. Two new phones say hello (bringing offline trophies)");
  const A = await hello({ name: "Robot A", trophies: 150 });
  const B = await hello({ name: "Robot B", trophies: 160 });
  check(A.created && A.secret && A.trophies === 150, "A gets an ID, secret and its 150 trophies");
  const A2 = await hello({ id: A.id, secret: A.secret });
  check(A2.id === A.id && !A2.secret && A2.trophies === 150, "A says hello again: same ID, no new secret");
  const fake = await hello({ id: A.id, secret: "wrong" });
  check(fake.id !== A.id, "wrong secret gets a fresh ID, not A's");
  const greedy = await hello({ trophies: 999999 });
  check(greedy.trophies === 1500, "imported trophies are capped at 1500");

  console.log("2. Lobby pairs A and B");
  const [ma, mb] = await pairUp(A, B);
  check(ma.race === mb.race && ma.seed === mb.seed, "same race and seed for both");
  check(ma.rival.name === "Robot B" && mb.rival.hero === "knight", "each sees the other as rival");

  console.log("3. A clean race: A is quicker");
  const ra = joinRace(A, ma);
  const rb = joinRace(B, mb);
  const [ga, gb] = await Promise.all([ra.wait("go"), rb.wait("go")]);
  check(ga.go_in > 3000 && gb.go_in > 0, "both get GO with a countdown");
  await sleep(ga.go_in);
  await Promise.all([run(ra, 0.8), run(rb, 1.2)]);
  const [resA, resB] = await Promise.all([ra.wait("result"), rb.wait("result")]);
  check(resA.won && resA.delta === 20 && resA.after === 170, `A wins +20 (got ${resA.delta}, ${resA.after})`);
  check(!resB.won && resB.delta === -10 && resB.after === 150, `B loses -10 (got ${resB.delta}, ${resB.after})`);
  check(rb.got.some((m) => m.t === "p" && m.legs === 3), "B saw A's progress");
  check(rb.got.some((m) => m.t === "surge"), "B got A's surge");
  check(resA.time >= 3, `server time used (${resA.time} s)`);

  console.log("4. A cheat: C claims the finish at once; D races fairly and wins");
  const C = await hello({ name: "Cheater" });
  const D = await hello({ name: "Fair" });
  const [mc, md] = await pairUp(C, D);
  const rc = joinRace(C, mc);
  const rd = joinRace(D, md);
  const gc = await rc.wait("go");
  await sleep(gc.go_in + 50);
  rc.send({ t: "p", legs: 4, frac: 0.9 });
  rc.send({ t: "finish" });
  const rej = await rc.wait("rejected");
  check(rej.why === "too_fast", "C's impossible progress is rejected");
  await run(rd, 0.8);
  const [resC, resD] = await Promise.all([rc.wait("result"), rd.wait("result")]);
  check(resD.won && !resC.won, "D wins, C does not");

  console.log("5. A dropped phone: F's connection goes, E wins after the grace time");
  const E = await hello({ name: "Stayer" });
  const F = await hello({ name: "Dropper" });
  const [me_, mf] = await pairUp(E, F);
  const re = joinRace(E, me_);
  const rf = joinRace(F, mf);
  const ge = await re.wait("go");
  await sleep(ge.go_in + 50);
  re.send({ t: "p", legs: 0, frac: 0.3 });
  rf.ws.close();
  const away = await re.wait("rival_away");
  check(away.back_in === 10000 * K, "E is told the rival is away");
  const resE = await re.wait("result", 5000);
  check(resE.won && resE.why === "away", "E wins when F doesn't come back");

  console.log("6. Comes back in time: H drops and rejoins, race goes on");
  const G = await hello({ name: "G" });
  const H = await hello({ name: "H" });
  const [mg, mh] = await pairUp(G, H);
  const rg = joinRace(G, mg);
  let rh = joinRace(H, mh);
  const gg = await rg.wait("go");
  await sleep(gg.go_in + 50);
  rh.ws.close();
  await rg.wait("rival_away");
  await sleep(300);
  rh = joinRace(H, mh);
  const hh = await rh.wait("hello");
  check(hh.phase === "race" && hh.go_in < 0, "H rejoins the running race");
  await rg.wait("rival_back");
  check(true, "G is told H is back");
  rh.send({ t: "leave" });
  const [resG, resH] = await Promise.all([rg.wait("result"), rh.wait("result")]);
  check(resG.won && !resH.won && resH.why === "left", "leaving is a loss");

  console.log("7. No-show: J never joins, I's race is called off (phone races a bot)");
  const I = await hello({ name: "I" });
  const J = await hello({ name: "J" });
  const [mi] = await pairUp(I, J);
  const ri = joinRace(I, mi);
  const v = await ri.wait("void", 5000);
  check(v.why === "no_show", "void: no_show");

  console.log("8. Lobby: a lone searcher can cancel; bad secrets are turned away");
  const L = await hello({ name: "Lonely" });
  const ll = sock(`${WS}/lobby?id=${L.id}&secret=${L.secret}&hero=rogue`);
  const w = await ll.wait("wait");
  check(typeof w.online === "number", `lobby says who's waiting (${w.online})`);
  ll.send({ t: "cancel" });
  check((await ll.closed) === 1000, "cancel closes the search");
  const bad = sock(`${WS}/lobby?id=${L.id}&secret=nope`);
  const err = await bad.wait("error");
  check(err.why === "unknown_player", "wrong secret can't search");

  console.log("9. Leaderboard");
  const top = (await (await fetch(BASE + "/top")).json()).top;
  check(Array.isArray(top) && top.length >= 2 && top[0].trophies >= top[1].trophies, `top list sorted (${top.length} racers)`);
  check(!JSON.stringify(top).includes("secret") && !JSON.stringify(top).includes(A.id), "top list shows no IDs or secrets");

  console.log("10. Bot races (nobody online) count, within limits");
  const M = await hello({ name: "Botter", trophies: 300 });
  const post = (b) => fetch(BASE + "/botresult", { method: "POST", body: JSON.stringify(b) }).then((r) => r.json());
  const b1 = await post({ id: M.id, secret: M.secret, won: true, t: 80 });
  check(b1.delta === 20 && b1.after === 320, "bot win +20");
  const b2 = await post({ id: M.id, secret: M.secret, won: true, t: 5 });
  check(b2.delta === 0 && b2.note === "too_fast", "an impossible bot win pays nothing");
  const b3 = await post({ id: M.id, secret: M.secret, won: false, t: 90 });
  check(b3.delta === -10 && b3.after === 310, "bot loss -10");
  let last;
  for (let i = 0; i < 16; i++) last = await post({ id: M.id, secret: M.secret, won: true, t: 80 });
  check(last.note === "bot_cap", "bot wins stop paying after 15 a day");
  const b4 = await post({ id: M.id, secret: "x", won: true, t: 80 });
  check(b4.error === "unknown_player", "bot result needs the secret");

  console.log(failed ? `\n${failed} check(s) FAILED` : "\nAll checks passed");
  process.exit(failed ? 1 : 0);
}

main().catch((e) => { console.error("FAIL", e); process.exit(1); });
