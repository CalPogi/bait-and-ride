// Every sound is made here from tones and noise, no recordings. The same code plays live and writes the video's soundtrack.
class Sound {
  constructor(ctx) {
    this.ctx = ctx; this.out = ctx.createGain(); this.out.gain.value = 1.5; const c = ctx.createDynamicsCompressor(); c.threshold.value = -14; c.ratio.value = 9; this.out.connect(c); c.connect(ctx.destination);
    const n = this.noise = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate), d = n.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = rand(i * .731) * 2 - 1;
    // held sounds: rushing water, and the line singing as it tightens
    const src = ctx.createBufferSource(); src.buffer = n; src.loop = true; this.rushF = ctx.createBiquadFilter(); this.rushF.type = 'bandpass'; this.rushF.Q.value = .5; this.rush = ctx.createGain(); this.rush.gain.value = 0; src.connect(this.rushF).connect(this.rush).connect(this.out); src.start();
    this.sing = ctx.createOscillator(); this.sing.type = 'triangle'; this.singV = ctx.createGain(); this.singV.gain.value = 0; this.sing.connect(this.singV).connect(this.out); this.sing.start();
    this.rumbleO = ctx.createOscillator(); this.rumbleO.frequency.value = 46; this.rumble = ctx.createGain(); this.rumble.gain.value = 0; this.rumbleO.connect(this.rumble).connect(this.out); this.rumbleO.start(); this.tick = 0;
  }
  env(w, vol, dur, rise = .005) { const g = this.ctx.createGain(); g.gain.setValueAtTime(.0001, w); g.gain.linearRampToValueAtTime(vol, w + rise); g.gain.exponentialRampToValueAtTime(.0001, w + Math.max(dur, rise + .02)); g.connect(this.out); return g; }
  tone(w, f, to, dur, vol = .3, type = 'sine', rise) { const o = this.ctx.createOscillator(); o.type = type; o.frequency.setValueAtTime(f, w); o.frequency.exponentialRampToValueAtTime(to, w + dur); o.connect(this.env(w, vol, dur, rise)); o.start(w); o.stop(w + dur + .05); }
  hiss(w, f, to, dur, vol = .3, q = .8, rise) { const s = this.ctx.createBufferSource(), b = this.ctx.createBiquadFilter(); s.buffer = this.noise; s.loop = true; b.type = 'bandpass'; b.Q.value = q; b.frequency.setValueAtTime(f, w); b.frequency.exponentialRampToValueAtTime(to, w + dur); s.connect(b).connect(this.env(w, vol, dur, rise)); s.start(w, (f % 100) / 80); s.stop(w + dur + .05); }
  chord(w, notes, dur, vol = .14, gap = .05) { notes.forEach((n, i) => { const f = 440 * Math.pow(2, (n - 69) / 12); this.tone(w + i * gap, f, f, dur, vol, 'triangle', .01); this.tone(w + i * gap, f * 2, f * 2, dur * .6, vol * .35, 'sine', .01); }); }
  play(name, p, w) {
    const S = {
      whip: () => this.hiss(w, 500, 3800, .28, .5, 1.4), perfect: () => this.chord(w, [76, 81, 88], .5), plop: () => { this.tone(w, 520, 110, .16, .4); this.hiss(w, 1800, 500, .35, .4); }, nib: () => this.tone(w, 340, 170, .09, .3),
      bite: () => { this.tone(w, 220, 70, .3, .6); this.hiss(w, 2400, 500, .5, .6); this.chord(w, [79, 86], .3, .22, .07); }, yank: () => { this.hiss(w, 900, 4200, .3, .4, 2); this.tone(w, 130, 260, .4, .25, 'sawtooth'); }, splash: () => { this.hiss(w, 2600, 420, .8 * p + .2, .55 * p + .1); this.tone(w, 120, 45, .3, .5 * p); },
      warn: () => { this.tone(w, 880, 880, .09, .2, 'square'); this.tone(w + .16, 1175, 1175, .11, .2, 'square'); }, dash: () => { this.hiss(w, 500, 2600, .9, .5, .7, .12); this.tone(w, 90, 60, .5, .45); },
      coil: () => this.tone(w, 90, 170, .38, .3, 'sawtooth', .2), leap: () => { this.hiss(w, 500, 3000, .55, .5, 1); this.tone(w, 260, 620, .3, .22, 'triangle'); }, clack: () => { this.tone(w, 620, 300, .07, .5, 'square'); this.tone(w, 1500, 900, .05, .25); }, slamdown: () => { this.tone(w, 150, 34, .5, 1); S.splash(p = 1); }, tight: () => { this.tone(w, 200, 720, .28, .3, 'sawtooth', .2); this.hiss(w + .2, 600, 3200, .7, .5); },
      ramp: () => this.hiss(w, 300, 900, .4, .45, 2), jump: () => { this.hiss(w, 700, 2600, .5, .3); this.chord(w + .28, [72 + p * 2, 76 + p * 2, 79 + p * 2, 84 + p * 2], .4, .15); }, land: () => S.splash(p = .9), coin: () => { this.tone(w, 1319, 1319, .07, .13, 'square'); this.tone(w + .06, 1760, 1760, .2, .13, 'square'); },
      snap: () => { this.hiss(w, 6000, 1200, .12, .9, .6); this.tone(w, 900, 120, .25, .5, 'sawtooth'); this.chord(w + .35, [64, 61, 57], .6, .16, .16); }, away: () => this.chord(w, [64, 61, 57], .6, .16, .16), tired: () => { this.tone(w, 300, 60, 1.1, .3); this.hiss(w, 1600, 200, 1.2, .35); },
      heart: () => { this.tone(w, 74, 46, .16, .8 * p); this.tone(w + .22, 66, 42, .2, .6 * p); }, ask: () => this.tone(w, 660, 990, .16, .16),
      heave: () => { this.tone(w, 110 + p * 26, 48, .45, .9); this.tone(w, 160 + 40 * p, 330 + 80 * p, .55, .22, 'sawtooth', .05); this.hiss(w, 1200 + 500 * p, 400, .6, .5); this.chord(w + .08, [[64, 71], [67, 74, 79], [71, 76, 83, 88]][p], .7, .14, .04); },
      riser: () => { this.hiss(w, 200, 5200, .85, .5, 1.6, .75); this.tone(w, 110, 660, .85, .24, 'sawtooth', .75); }, burst: () => { this.tone(w, 160, 32, .7, 1); this.hiss(w, 3800, 300, 1.3, .9, .4); }, freeze: () => { this.tone(w, 70, 40, .55, .8); this.chord(w, [40, 47], .55, .3, 0); }, reveal: () => { this.hiss(w, 6500, 2500, .7, .4); this.chord(w, [72, 76, 79, 84, 88, 91], 1.8, .17, .045); this.tone(w, 120, 45, .5, .8); },
      slam: () => { this.tone(w, 190, 50, .3, .9); this.hiss(w, 1500, 300, .2, .5); }, held: () => { this.tone(w, 130, 55, .25, .7); this.hiss(w, 1800, 500, .5, .4); this.chord(w + .1, [60, 64, 67, 72], .28, .18, 0); this.chord(w + .38, [65, 69, 72, 77], .28, .18, 0); this.chord(w + .66, [67, 71, 74, 79, 83], 1.5, .18, 0); },
      card: () => { this.hiss(w, 900, 300, .3, .4); this.tone(w + .25, 200, 90, .16, .5); }, count: () => this.tone(w, 900 + p * 60, 900 + p * 60, .04, .10, 'square'), click: () => this.tone(w, 520, 260, .09, .4),
    };
    S[name]?.();
  }
  // everything that starts between two moments of the film
  cues() {
    const L = [[LETGO, 'whip'], [LETGO + .1, 'perfect'], [PLOP, 'plop'], [6.7, 'nib'], [7.2, 'nib'], [BITE, 'bite'], [HOOK, 'yank'], [LEAVE + .02, 'coil'], [BURST, 'splash', .5], [JUMP, 'leap'], [MEET, 'clack'], [SLAM, 'slamdown'], [ON - .25, 'tight'], ...run.events.map((e) => [ON + e.t, e.name, e.p])];
    if (DONE < NEVER) { for (let i = 0; i < 2; i++) L.push([DONE + .5 + i * .72, 'heart', .7 + .2 * i]); L.push([DONE + OPEN[0], 'ask']); }
    HEAVES.forEach((h, i) => { L.push([h, 'heave', i]); if (i < 2) L.push([h + OPEN[i + 1], 'ask']); });
    if (LEAP < NEVER) { L.push([LEAP - .85, 'riser'], [LEAP, 'burst'], [LEAP + FREEZE[0], 'freeze'], [LEAP + FREEZE[1], 'reveal'], [LEAP + 1.1, 'slam'], [LEAP + HELD, 'held'], [CARD, 'card'], [CARD + 3.2, 'click'], [CARD + .35, 'click'], [CARD + 1.9, 'coin'], [TANK + .3, 'perfect']); for (let i = 0; i < 12; i++) L.push([CARD + .55 + i * .11, 'count', i]); for (let i = 1; i < 9; i++) L.push([TANK + .8 + i * .5, 'coin']); }
    return L;
  }
  frame(a, b, w) {
    for (const [t, name, p] of this.cues()) if (t >= a && t < b) this.play(name, p, w + (t - a));
    const e = b > ON && b < LEAP ? now(b) : null, fight = e && b < DONE && b < FAIL, set = (p, v, s = .06) => p.setTargetAtTime(v, w, s);
    set(this.rush.gain, b > TANK ? .02 : e ? (e.f ? .05 : .06 + .26 * e.v / 60) : b > LEAP ? .03 : .05); set(this.rushF.frequency, e ? 500 + e.v * 16 : 500);
    set(this.singV.gain, fight ? .10 * ease(.45, 1, e.T) : 0); set(this.sing.frequency, fight ? 180 + 520 * e.T * e.T : 180);
    const n = b > DONE && b < LEAP ? lift(b) : 0; set(this.rumble.gain, n * .16); set(this.rumbleO.frequency, 40 + n * 9);
    if (e?.reel && fight) { this.tick += (b - a) * (13 + 12 * (1 - e.T)); while (this.tick > 1) { this.tick--; this.tone(w, 2100 - 700 * e.T, 1500, .018, .10, 'square'); } }
  }
}
