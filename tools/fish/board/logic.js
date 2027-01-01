const LOOKS = __LOOKS__;  // the side each fish shows on its icon: turn, height
const weigh = (kg) => `${(+kg.toPrecision(2)).toLocaleString('en-US')} kg`;
class Component extends DCLogic {
  state = { fish: 'phoenix-fish', rarity: 'Mythic', group: 0, slow: false, list: null, busy: false };
  canvas = null;
  hold = (el) => { this.canvas = el; };
  yaw = __YAW__; pitch = __PITCH__; t = 0;
  async componentDidMount() {
    this.still = matchMedia('(prefers-reduced-motion: reduce)');
    this.onStill = () => this.wake();
    this.still.addEventListener('change', this.onStill);
    try {
      const v = new FishView(this.canvas);
      const files = __FILES__;
      await v.load((name) => files[name]);
      this.v = v;
      this.setState({ list: v.list });
      await this.show(this.state);
      if (this.gone) return;
      this.canvas.style.opacity = 1;
      this.wake();
    } catch (e) { console.warn('3D view unavailable', e); }
  }
  componentWillUnmount() { this.gone = true; cancelAnimationFrame(this.raf); this.still?.removeEventListener('change', this.onStill); this.v?.g.getExtension('WEBGL_lose_context')?.loseContext(); }
  // loads what is asked for, then swaps it in, so the old picture stays until the new one is ready
  async show({ fish, group }) {
    this.asked = `${fish} ${group}`;
    const names = __TANK__ ? groups(this.v.list)[group] : [fish], turn = this.turn = (this.turn || 0) + 1;
    const wait = setTimeout(() => turn === this.turn && !this.gone && this.setState({ busy: true }), 200);
    try { await this.v.need(...names); } catch (e) { console.warn('could not load', names, e); }
    clearTimeout(wait);
    if (this.gone || turn !== this.turn) return;
    if (names.every((n) => this.v.fish[n])) { this.shown = names; this.lanes = __TANK__ ? lanes(this.v, names) : null; this.t = 0; if (!__TANK__) [this.yaw, this.pitch] = LOOKS[fish + ' swims'] || LOOKS[fish] || LOOKS['']; }
    this.setState({ busy: false, failed: !names.every((n) => this.v.fish[n]) });
    this.wake();
  }
  // the board passes only the old props here, never the old state, so compare with what was last asked for
  componentDidUpdate() { if (this.v && this.asked !== undefined && this.asked !== `${this.state.fish} ${this.state.group}`) this.show(this.state); else this.wake(); }
  wake() { cancelAnimationFrame(this.raf); this.last = 0; if (this.v && this.shown) this.raf = requestAnimationFrame(this.frame); }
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
    const list = this.state.list || {}, tab = (on) => on ? { background: '#0f5f73', color: '#ffffff' } : { background: '#ffffff', color: '#173a47' };
    const all = Object.entries(list), sets = this.state.list ? groups(list) : [[]], rarities = ['Common', 'Uncommon', 'Rare', 'Epic', 'Legendary', 'Mythic'];
    return {
      hold: this.hold, down: this.down, drag: this.drag, up: this.up,
      rarities: rarities.map((id) => ({ id, look: tab(this.state.rarity === id), pressed: this.state.rarity === id, pick: () => this.setState({ rarity: id, fish: all.find(([, f]) => f.rarity === id)?.[0] || this.state.fish }) })),
      tabs: all.filter(([, f]) => f.rarity === this.state.rarity).map(([id, f]) => ({ id, label: f.name, look: tab(this.state.fish === id), pressed: this.state.fish === id, pick: () => { if (this.state.failed) this.asked = ''; this.setState({ fish: id }); } })),
      hint: list[this.state.fish]?.rarity === 'Mythic' || !this.state.list ? '#ffffff' : '#173a47', name: list[this.state.fish]?.name || 'Phoenix Fish',
      note: this.state.busy ? 'Loading' : this.state.failed ? 'This fish did not load. Pick it again.' : `${list[this.state.fish] ? `${list[this.state.fish].kg.map(weigh).join(' to ')}. ` : ''}Drag to turn it`,
      who: sets[this.state.group].map((n) => `${list[n].name}${list[n].kg ? ` ${weigh(usual(list[n].kg))}` : ''}`).join(', '), count: `${this.state.group + 1} of ${sets.length}`,
      next: () => this.setState({ group: (this.state.group + 1) % sets.length }), back: () => this.setState({ group: (this.state.group + sets.length - 1) % sets.length }),
      slowLook: tab(this.state.slow), slowOn: this.state.slow, slow: () => this.setState({ slow: !this.state.slow }),
    };
  }
}
