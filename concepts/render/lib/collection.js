// Renders a collection board from a config object (see screens/roster.html, update1.html, update2.html).
// cfg: { theme, height, eyebrow, title, sub, count, countSub, cols, sideWidth, rows: [...], side: [html...] }
// row: { cls, word, pips, dist, big, items: [[iconKey, name, tierOverride?], ...], after: html }
export function renderCollection(cfg) {
  document.body.className = cfg.theme;
  document.body.style.height = cfg.height + 'px';
  document.documentElement.style.height = cfg.height + 'px';
  const icon = k => `../../../assets/art/icons/${k}.png`;
  const rowsHtml = cfg.rows.map(r => {
    const tiles = r.items.map(([k, n, tier]) => {
      const t = tier || r.cls;
      const chip = tier ? `<span class="chip">${t}</span>` : '';
      return `<div class="tile ${t}"><div class="art">${chip}<img src="${icon(k)}" alt=""></div><div class="name">${n}</div></div>`;
    }).join('');
    const cols = r.cols || (r.big ? r.items.length : cfg.cols);
    return `<section class="row ${r.cls}${r.big ? ' big' : ''}">
      <div class="label ${r.cls}"><b>${r.word}</b><div class="pips">${'<i></i>'.repeat(r.pips)}</div><span>${r.dist}${r.items.length ? ' · ' + r.items.length : ''}</span></div>
      <div class="right"><div class="tiles" style="--cols:${cols}">${tiles}${r.inGrid || ''}</div>${r.after || ''}</div>
    </section>`;
  }).join('');
  const total = cfg.rows.reduce((n, r) => n + r.items.length, 0);
  document.body.innerHTML = `<div class="sheet">
    <header>
      <div><div class="eyebrow">${cfg.eyebrow}</div><h1>${cfg.title}</h1>${cfg.sub ? `<p class="sub">${cfg.sub}</p>` : ''}</div>
      <div class="count"><b>${total} ${cfg.countNoun || 'creatures'}</b><span>${cfg.countSub || ''}</span></div>
    </header>
    <div class="rule"></div>
    <div class="body" style="grid-template-columns:${cfg.side ? `1fr ${cfg.sideWidth || 460}px` : '1fr'}">
      <div class="rows">${rowsHtml}</div>
      ${cfg.side ? `<aside class="side">${cfg.side.join('')}</aside>` : ''}
    </div>
  </div>`;
  document.title = cfg.title + ' · ' + total;
}
