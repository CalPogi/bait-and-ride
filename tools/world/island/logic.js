const SPOTS = { // eye, what it looks at, lens
  all: [[38, -80, 47], [-3, -2, 9], .6], dock: [[0, -58, 13], [-6, 0, 14], .8], bridge: [[19, 55, 17], [-4, 4, 12], .85], glass: [[-4.8, -20, 14.4], [-12.6, 10.4, 18.6], 1.0], above: [[0, -12, 128], [0, 0, 0], .62] };
class Component extends DCLogic {
  state = { spot: 'all' };
  canvas = null;
  hold = (el) => { this.canvas = el; };
  t = 0; seen = true;
  now = SPOTS.all.map((q) => q.slice?.() ?? q);
  async componentDidMount() {
    this.still = matchMedia('(prefers-reduced-motion: reduce)');
    try {
      const v = new IslandView(this.canvas), d = await (await fetch(FILES.island)).json();
      await Promise.all(['wood', 'nature', 'sea', ...Object.keys(d.fish)].map((n) => v.image(n, FILES[n])));
      if (this.gone) return;
      v.load(d); this.view = v;
      this.eye = new IntersectionObserver((q) => { this.seen = q.at(-1).isIntersecting; this.wake(); }); this.eye.observe(this.canvas);
      this.onShow = () => this.wake(); document.addEventListener('visibilitychange', this.onShow);
      this.wake();
    } catch (e) { console.warn('3D view not available', e); } // the picture under it stays
  }
  componentWillUnmount() { this.gone = true; cancelAnimationFrame(this.frame); this.eye?.disconnect(); document.removeEventListener('visibilitychange', this.onShow); }
  wake() { if (this.view && !this.frame && this.seen && !document.hidden) { this.last = 0; this.frame = requestAnimationFrame(this.tick); } }
  tick = (ms) => {
    this.frame = 0;
    const c = this.canvas, dt = this.last ? Math.min(.05, (ms - this.last) / 1000) : 0, sharp = Math.min(2, devicePixelRatio || 1); this.last = ms;
    if (c.width !== 1600 * sharp) { c.width = 1600 * sharp; c.height = 900 * sharp; }
    if (!this.still.matches) this.t += dt;
    const k = this.still.matches ? 1 : 1 - Math.exp(-dt * 5);
    if (this.to) { const mix = (a, b) => a + (b - a) * k; let off = 0; for (const i of [0, 1]) this.now[i] = this.now[i].map((q, j) => { off += Math.abs(q - this.to[i][j]); return mix(q, this.to[i][j]); }); this.now[2] = mix(this.now[2], this.to[2]); if (off < .05) this.to = null; }
    else if (this.orbit) this.circle(k);
    this.view.draw(this.now[0], this.now[1], this.t, this.now[2]); c.style.opacity = 1;
    const more = !this.still.matches || this.to || this.orbit;
    if (more && this.seen && !document.hidden) this.frame = requestAnimationFrame(this.tick);
  };
  go(spot) { this.setState({ spot }); this.to = SPOTS[spot]; this.orbit = null; this.wake(); }
  // a drag circles the island from far enough out to clear the trees and posts: from a close view the camera first glides back
  down = (e) => { this.from = [e.clientX, e.clientY]; this.to = null; e.currentTarget.setPointerCapture?.(e.pointerId);
    const [eye, at] = this.now, d = eye.map((q, i) => q - at[i]), far = Math.hypot(...d); this.orbit = { yaw: Math.atan2(d[1], d[0]), pitch: Math.asin(d[2] / far), far, at }; this.setState({ spot: '' }); this.wake(); };
  drag = (e) => { if (!this.from) return; const o = this.orbit, pace = 1600 / (this.canvas.getBoundingClientRect().width || 1600) * .005;
    o.yaw -= (e.clientX - this.from[0]) * pace; o.pitch = Math.max(.06, Math.min(1.5, o.pitch + (e.clientY - this.from[1]) * pace)); this.from = [e.clientX, e.clientY]; this.wake(); };
  circle(k) { const o = this.orbit, all = SPOTS.all, mix = (a, b) => a + (b - a) * k; let off = 0; const step = (a, b) => { off += Math.abs(a - b); return mix(a, b); };
    o.far = o.far < 88 ? step(o.far, 88) : o.far; o.pitch = Math.max(o.pitch, step(o.pitch, Math.max(.06, o.pitch))); o.at = o.at.map((q, i) => step(q, all[1][i])); const c = Math.cos(o.pitch) * o.far;
    this.now = [[o.at[0] + Math.cos(o.yaw) * c, o.at[1] + Math.sin(o.yaw) * c, o.at[2] + Math.sin(o.pitch) * o.far], o.at, step(this.now[2], all[2])]; if (off < .05 && !this.from) this.orbit = null; }
  up = () => { this.from = null; };
  renderVals() {
    const { hold, down, drag, up } = this;
    return { hold, down, drag, up, spots: [['all', 'Whole island'], ['dock', 'From the dock'], ['bridge', 'From the bridge'], ['glass', 'At the glass'], ['above', 'From above']].map(([k, label]) => ({ label, on: this.state.spot === k, go: () => this.go(k), back: this.state.spot === k ? '#0f5f73' : '#ffffff', ink: this.state.spot === k ? '#ffffff' : '#173a47' })) };
  }
}
