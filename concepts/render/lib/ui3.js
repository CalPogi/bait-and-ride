// Small builders shared by the v3 screens.
export const I = k => `../../../assets/art/icons/${k}.png`;
export const coin = (sm) => `<span class="coin${sm ? ' sm' : ''}"></span>`;
export const lock = `<span class="ico" style="background-image:url(${I('ui-lock')})"></span>`;
// card({ tier, icon, pill, pillCls, pill2, rar, name, meta, extra, btn })
export function card(o) {
  return `<div class="card ${o.tier}${o.sel ? ' sel' : ''}"><div class="art">${o.pill ? `<span class="pill ${o.pillCls || ''}">${o.pill}</span>` : ''}${o.pill2 ? `<span class="pill r ${o.pill2Cls || ''}">${o.pill2}</span>` : ''}<img src="${I(o.icon)}"${o.sil ? ' class="sil"' : ''}></div>
    <div class="body">${o.rar ? `<span class="rar">${o.rar}</span>` : ''}<h3>${o.name}</h3>${o.meta ? `<span class="meta">${o.meta}</span>` : ''}${o.extra || ''}<span class="grow"></span>${o.btn || ''}</div></div>`;
}
export const panel = (title, x, y, w, h, inner, closeTop = -104) =>
  `<div class="panel" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px"><div class="ribbon${title.length > 10 ? ' long' : ''}"><span class="gt">${title}</span></div><b class="xbtn" style="right:-6px;top:${closeTop}px"></b><div class="in">${inner}</div></div>`;
// Where each fish lives (shown on tiles next to the rarity band).
export const ZONE = { clownfish: 'Reef', goatfish: 'Shallows', sardine: 'Open sea', cod: 'Open sea', pufferfish: 'Reef', mandarinfish: 'Reef', lionfish: 'Reef',
  hammerhead: 'Reef', salmon: 'Open sea', 'moray-eel': 'Reef', 'blue-tang': 'Reef', flounder: 'Shallows', seahorse: 'Reef', mackerel: 'Open sea',
  angelfish: 'Reef', butterflyfish: 'Reef', wrasse: 'Reef', grouper: 'Reef' };
export const rband = r => `<div class="rband">${r}</div>`;
export const zone = k => ZONE[k] ? `<span class="zone">${ZONE[k]}</span>` : '';
