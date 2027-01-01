// Reeling, second design: a duel. The same two presses as on the wave: left half, right half.
// The fish runs to one side: hold the OTHER side and the rod drags it round and in. It thrashes on the spot: let go, or the line wears out.
// Numbers only, so node can run it.
const DUEL = {
  from: 56, near: 19, away: 80, // studs from the dock: where the fight starts, where it is won, where the fish is gone
  run: [1.55, .95], thrash: [.95, .75], turn: .32, // seconds; [start, end of the fight]. turn: the shape swings round before every run
  grip: .28, haul: 12, slip: 6, drag: 18, // seconds until the rod bites; studs a second won and lost; a thrash tears line off
  wear: { same: .36, thrash: .62, heal: .13 }, // share of the line a second
  wide: 25, // how far out to the side a run goes
};
class Duel {
  constructor(rnd, hard = .4) { this.rnd = rnd; this.hard = hard; this.t = 0; this.d = DUEL.from; this.x = 0; this.vx = 0; this.side = 1; this.mood = 'turn'; this.m = 0; this.n = 0; this.line = 1; this.bite = 0; this.steer = 0; this.over = null; this.events = []; this.pull = 0; }
  say(n) { this.events.push({ n, t: this.t }); }
  step(dt, steer) {
    if (this.over) return; this.t += dt; this.m += dt; this.steer = steer;
    const D = DUEL, u = Math.max(0, Math.min(1, (D.from - this.d) / (D.from - D.near))), lerp = (p) => p[0] + (p[1] - p[0]) * u;
    if (this.mood === 'turn' && this.m > D.turn * (1 - .35 * this.hard)) { this.mood = 'run'; this.m = 0; this.for = lerp(D.run) * (.85 + .3 * this.rnd()); this.say('run'); }
    else if (this.mood === 'run' && this.m > this.for) { this.n++; this.m = 0; if (this.n % 3 === 2) { this.mood = 'thrash'; this.for = lerp(D.thrash); this.say('thrash'); } else { this.mood = 'turn'; this.side = this.rnd() < .85 ? -this.side : this.side; this.say('turn'); } }
    else if (this.mood === 'thrash' && this.m > this.for) { this.mood = 'turn'; this.m = 0; this.side = -this.side; this.say('turn'); }
    const right = this.mood === 'run' && steer === -this.side, wrong = this.mood === 'thrash' ? steer !== 0 : this.mood === 'run' && steer === this.side;
    this.bite = right ? Math.min(1, this.bite + dt / D.grip) : Math.max(0, this.bite - dt * 5); this.pull += ((right ? this.bite : 0) - this.pull) * Math.min(1, dt * 12);
    if (right) this.d -= D.haul * this.bite * (1 - .25 * this.hard) * dt; else if (this.mood === 'thrash') this.d += D.drag * (steer ? .4 : .28) * dt; else if (this.mood === 'run') this.d += D.slip * dt;
    this.line = wrong ? this.line - (this.mood === 'thrash' ? D.wear.thrash : D.wear.same) * (1 + this.hard) * dt : Math.min(1, this.line + D.wear.heal * dt); this.wrong = wrong;
    const want = this.mood === 'run' ? this.side * D.wide * (right ? .62 : 1) : this.mood === 'thrash' ? this.x : this.x * .7; this.vx += ((want - this.x) * 3.2 - this.vx) * Math.min(1, dt * 5); this.x += this.vx * dt;
    if (this.line <= 0) this.over = 'snap'; else if (this.d > D.away) this.over = 'away'; else if (this.d <= D.near) this.over = 'won';
  }
}
// a player who is a little late; late: seconds
function duellist(late = .22) { let was = '', at = 0, held = 0; return (g) => { const k = g.mood + g.side; if (k !== was) { was = k; at = g.t; } if (g.t - at >= late * (g.mood === 'thrash' ? 1.35 : 1)) held = g.mood === 'run' ? -g.side : g.mood === 'thrash' ? 0 : held; return held; }; }
if (typeof module !== 'undefined') module.exports = { Duel, DUEL, duellist };
