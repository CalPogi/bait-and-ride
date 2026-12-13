// Gear boards: big item cards (art on a rarity tile, name, stat, how you get it), grouped in sections.
// cfg: { theme, height, eyebrow, title, sub, count, countSub, cols, sections: [{ title, note, items: [[icon, name, stat, tier, srcType, srcText]] }], foot: html }
const css = `
  .sec h2 { margin: 0 0 14px; display: flex; align-items: baseline; gap: 12px; font: 800 28px/1 'Baloo 2'; }
  .sec h2 span { font: 700 15px/1 'Nunito'; color: var(--ink-3); }
  .gcards { display: grid; gap: 16px; }
  .gcard { border-radius: 18px; overflow: hidden; background: var(--pearl); box-shadow: 0 8px 18px rgba(0, 0, 0, .35); position: relative; }
  .gcard .art { height: var(--ah, 150px); position: relative; display: grid; place-items: center;
    background: radial-gradient(circle at 50% 30%, rgba(255, 255, 255, .35), transparent 55%), linear-gradient(160deg, var(--a), var(--b)); }
  .gcard .art img { height: calc(var(--ah, 150px) - 16px); width: 88%; object-fit: contain; filter: drop-shadow(0 5px 5px rgba(0, 0, 0, .3)); position: relative; z-index: 1; }
  .gcard.divine .art { background: radial-gradient(circle at 50% 30%, rgba(255, 255, 255, .45), transparent 55%), linear-gradient(150deg, #8ff3e6, #a68bff 52%, #ff9fd8); }
  .gcard .ginfo { padding: 12px 14px 14px; color: var(--slate); }
  .gcard b { display: block; font: 800 19px/1.05 'Baloo 2'; }
  .gcard .gstat { display: block; margin-top: 4px; font: 800 13.5px/1.25 'Nunito'; color: #4d5967; }
  .gcard .src { display: inline-block; margin-top: 9px; padding: 6px 10px; border-radius: 999px; font: 900 12px/1 'Nunito'; }
  .src.coins { background: #ffe7a3; color: #6b4a00; }
  .src.quest { background: #d4ebff; color: #154a85; }
  .src.pass { background: #e8dcff; color: #4a2a8a; }
  .src.free { background: #dff3e4; color: #1d5e33; }
`;
export function renderGear(cfg) {
  document.body.className = cfg.theme;
  document.documentElement.style.height = document.body.style.height = cfg.height + 'px';
  const style = document.createElement('style'); style.textContent = css; document.head.appendChild(style);
  const I = k => `../../../assets/art/icons/${k}.png`;
  const card = ([k, name, stat, tier, st, sx]) => `<div class="gcard ${tier}"><div class="art"><img src="${I(k)}" alt=""></div>
    <div class="ginfo"><b>${name}</b><span class="gstat">${stat}</span><span class="src ${st}">${sx}</span></div></div>`;
  const total = cfg.sections.reduce((n, s) => n + s.items.length, 0);
  document.body.innerHTML = `<div class="sheet">
    <header><div><div class="eyebrow">${cfg.eyebrow}</div><h1>${cfg.title}</h1>${cfg.sub ? `<p class="sub">${cfg.sub}</p>` : ''}</div>
      <div class="count"><b>${total} items</b><span>${cfg.countSub || ''}</span></div></header>
    <div class="rule"></div>
    ${cfg.sections.map(s => `<section class="sec"><h2>${s.title}<span>${s.note || ''}</span></h2>
      <div class="gcards" style="grid-template-columns:repeat(${s.cols || cfg.cols}, minmax(0, 1fr));--ah:${s.ah || 150}px">${s.items.map(card).join('')}</div></section>`).join('')}
    ${cfg.foot || ''}
  </div>`;
}
