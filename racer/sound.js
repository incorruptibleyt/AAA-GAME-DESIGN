// All sound is synthesised: a small sequencer for the music and short tones for the effects.
export function createSound() {
  let ac, out, music, filter, timer, step = 0, next = 0, on = true, tune = true, playing = false, drive = 0, key = 0;
  const SONGS = [[45, 41, 48, 43], [43, 46, 39, 41], [40, 47, 45, 42], [48, 52, 45, 50]], RUNS = [[0, 7, 12, 15, 19, 15, 12, 7], [0, 12, 3, 12, 7, 12, 10, 12], [0, 7, 14, 7, 12, 7, 14, 15], [0, 4, 7, 12, 16, 12, 7, 4]], hz = n => 440 * 2 ** ((n - 69) / 12);
  function start() {
    if (ac) { ac.resume?.(); return; }
    const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return;
    ac = new AC(); out = ac.createGain(); out.gain.value = on ? .55 : 0; const c = ac.createDynamicsCompressor(); out.connect(c); c.connect(ac.destination);
    filter = ac.createBiquadFilter(); filter.type = 'lowpass'; filter.frequency.value = 900; music = ac.createGain(); music.gain.value = tune ? .5 : 0; filter.connect(music); music.connect(out);
    next = ac.currentTime + .05; timer = setInterval(plan, 60);
  }
  function note(f, t, d, type, g, to = out, end) {
    const o = ac.createOscillator(), v = ac.createGain(); o.type = type; o.frequency.setValueAtTime(f, t); if (end) o.frequency.exponentialRampToValueAtTime(end, t + d);
    v.gain.setValueAtTime(0.0001, t); v.gain.exponentialRampToValueAtTime(g, t + .008); v.gain.exponentialRampToValueAtTime(0.0001, t + d); o.connect(v); v.connect(to); o.start(t); o.stop(t + d + .03);
  }
  let hiss; function noise(t, d, g, f, q = 1, end) {
    if (!hiss) { hiss = ac.createBuffer(1, ac.sampleRate, ac.sampleRate); const a = hiss.getChannelData(0); for (let i = 0; i < a.length; i++) a[i] = Math.random() * 2 - 1; }
    const s = ac.createBufferSource(), b = ac.createBiquadFilter(), v = ac.createGain(); s.buffer = hiss; s.loop = true; b.type = 'bandpass'; b.frequency.setValueAtTime(f, t); if (end) b.frequency.exponentialRampToValueAtTime(end, t + d); b.Q.value = q; v.gain.setValueAtTime(g, t); v.gain.exponentialRampToValueAtTime(0.0001, t + d); s.connect(b); b.connect(v); v.connect(out); s.start(t); s.stop(t + d);
  }
  function plan() {
    if (ac.state !== 'running') return; if (next < ac.currentTime) next = ac.currentTime + .02;
    while (next < ac.currentTime + .16) {
      const s = step % 16, r = SONGS[key][(step >> 4) % 4];
      if (!tune) { /* music off */ } else if (playing) {
        if (s % 4 === 0) note(120, next, .16, 'sine', .5, out, 42);
        if (s % 4 === 2) noise(next, .05, .07, 8000);
        if (s === 4 || s === 12) noise(next, .13, .16, 1900, .7);
        note(hz(r - 12 + (s % 8 === 6 ? 12 : 0)), next, .13, 'sawtooth', .2, filter);
        const arp = RUNS[key][s % 8]; if (drive > .5 || s % 2 === 0) note(hz(r + 12 + arp), next, .16, 'square', .055, filter);
      } else if (s % 8 === 0) for (const k of [0, 7, 15]) note(hz(r + 12 + k), next, 1.7, 'triangle', .045, filter);
      next += 60 / 128 / 4; step++;
    }
  }
  const fx = {
    spark: (t, n) => note(hz(84 + [0, 2, 4, 7, 9, 12][n % 6]), t, .09, 'triangle', .13), steer: t => noise(t, .09, .06, 1400, .8, 500),
    boost: t => { note(110, t, .5, 'sawtooth', .13, out, 520); noise(t, .6, .16, 500, .7, 5000); }, cruise: t => note(420, t, .25, 'sawtooth', .07, out, 130),
    capsule: t => [0, 4, 7, 12].forEach((k, i) => note(hz(72 + k), t + i * .055, .2, 'square', .08)), smash: t => { noise(t, .5, .4, 3500, .5, 900); note(1500, t, .3, 'triangle', .12, out, 300); },
    crash: t => { noise(t, .5, .55, 300, .5, 70); note(130, t, .4, 'square', .2, out, 38); }, blocked: t => { note(900, t, .35, 'sine', .22, out, 220); noise(t, .2, .12, 2500); },
    jump: t => note(220, t, .28, 'sine', .2, out, 700), land: t => note(140, t, .1, 'sine', .22, out, 60), powerEnd: t => note(500, t, .3, 'triangle', .1, out, 200),
    over: t => [12, 8, 5, 0].forEach((k, i) => note(hz(57 + k), t + i * .17, .4, 'triangle', .17)), close: t => { noise(t, .22, .2, 900, 1.2, 4200); note(1050, t, .12, 'triangle', .09); }, pad: t => { note(160, t, .4, 'sawtooth', .1, out, 900); note(320, t, .4, 'sine', .16, out, 1300); },
    chain: t => [0, 5, 12].forEach((k, i) => note(hz(76 + k), t + i * .06, .16, 'square', .07)), trail: t => note(hz(91), t, .14, 'triangle', .1), empty: t => note(330, t, 1.1, 'sawtooth', .1, out, 45),
    saved: t => [0, 7, 12, 19, 24].forEach((k, i) => note(hz(64 + k), t + i * .05, .3, 'square', .08)), zone: t => [0, 7, 12].forEach((k, i) => note(hz(57 + k), t + i * .09, .7, 'triangle', .13)),
    count: t => note(520, t, .1, 'triangle', .16), buy: t => [0, 4, 7, 11, 14].forEach((k, i) => note(hz(69 + k), t + i * .06, .25, 'triangle', .13)), tap: t => note(640, t, .05, 'triangle', .09), low: t => { note(880, t, .09, 'square', .07); note(880, t + .14, .09, 'square', .07); },
  };
  let chain = 0, lastSpark = 0;
  return {
    start, play(n) { if (!ac || ac.state !== 'running' || !on || !fx[n]) return; const t = ac.currentTime; if (n === 'spark') { chain = t - lastSpark < .4 ? chain + 1 : 0; lastSpark = t; } fx[n](t, chain); },
    set racing(v) { playing = v; }, set zone(z) { key = z % 4; }, get music() { return tune; }, set music(v) { tune = v; if (music) music.gain.setTargetAtTime(v ? .5 : 0, ac.currentTime, .05); }, set boost(v) { drive = v ? 1 : 0; filter?.frequency.setTargetAtTime(v ? 3600 : 1100, ac.currentTime, .15); },
    wake() { if (ac && ac.state !== 'running' && !document.hidden) ac.resume(); },   // iOS can stop sound after a call or an alarm
    get on() { return on; }, set on(v) { on = v; if (out) out.gain.setTargetAtTime(v ? .55 : 0, ac.currentTime, .02); }, sleep(v) { if (ac) v ? ac.suspend() : ac.resume(); },
  };
}
