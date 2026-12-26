class Component extends DCLogic {
  state = { fish: 'phoenix-fish', slow: false };
  canvas = null;
  hold = (el) => { this.canvas = el; };
  yaw = __YAW__; pitch = __PITCH__; t = 0;
  async componentDidMount() {
    this.still = matchMedia('(prefers-reduced-motion: reduce)');
    this.onStill = () => this.wake();
    this.still.addEventListener('change', this.onStill);
    try {
      const v = new FishView(this.canvas);
      await v.load('__DATA__');
      if (this.gone) return;
      this.v = v;
      this.canvas.style.opacity = 1;
      this.wake();
    } catch (e) { console.warn('3D view unavailable', e); }
  }
  componentWillUnmount() { this.gone = true; cancelAnimationFrame(this.raf); this.still?.removeEventListener('change', this.onStill); this.v?.g.getExtension('WEBGL_lose_context')?.loseContext(); }
  componentDidUpdate() { this.wake(); }
  wake() { cancelAnimationFrame(this.raf); this.last = 0; if (this.v) this.raf = requestAnimationFrame(this.frame); }
  frame = (now) => {
    const dt = this.last ? Math.min(.1, (now - this.last) / 1000) : 0;
    this.last = now;
    if (!this.still.matches) this.t += dt * (this.state.slow ? .3 : 1);
    __DRAW__
    if (!this.still.matches) this.raf = requestAnimationFrame(this.frame);
  };
  down = (e) => { this.from = [e.clientX, e.clientY, this.yaw, this.pitch]; e.currentTarget.setPointerCapture?.(e.pointerId); };
  drag = (e) => { if (!this.from) return; const [x, y, a, b] = this.from; this.yaw = __CLAMP__; this.pitch = Math.max(__LOW__, Math.min(1.1, b + (e.clientY - y) * .006)); if (this.still?.matches) this.wake(); };
  up = () => { this.from = null; };
  renderVals() {
    const names = [['clownfish', 'Clownfish'], ['bluefin-tuna', 'Bluefin Tuna'], ['hammerhead', 'Hammerhead'], ['moray-eel', 'Moray Eel'], ['octopus', 'Octopus'], ['phoenix-fish', 'Phoenix Fish']];
    const tab = (on) => on ? { background: '#0f5f73', color: '#ffffff' } : { background: '#ffffff', color: '#173a47' };
    return {
      hold: this.hold, down: this.down, drag: this.drag, up: this.up,
      tabs: names.map(([id, label]) => ({ id, label, look: tab(this.state.fish === id), pressed: this.state.fish === id, pick: () => this.setState({ fish: id }) })),
      hint: this.state.fish === 'phoenix-fish' ? '#ffffff' : '#173a47',
      slowLook: tab(this.state.slow), slowOn: this.state.slow, slow: () => this.setState({ slow: !this.state.slow }),
    };
  }
}
