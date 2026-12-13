// Injects the SVG filters the UI uses (CSS can only reference same-document filters in Chrome).
// Load with a classic <script src="../lib/fx.js"></script> as the first thing in <body>.
(function () {
  const svg = `
  <svg width="0" height="0" style="position:absolute" aria-hidden="true">
    <defs>
      <!-- rock: roughens a rim's edges so it reads as worn stone, not a CSS box -->
      <filter id="rock" x="-6%" y="-6%" width="112%" height="112%">
        <feTurbulence type="fractalNoise" baseFrequency="0.045" numOctaves="2" seed="7" result="n"/>
        <feDisplacementMap in="SourceGraphic" in2="n" scale="9" xChannelSelector="R" yChannelSelector="G"/>
      </filter>
      <filter id="rock-sm" x="-8%" y="-8%" width="116%" height="116%">
        <feTurbulence type="fractalNoise" baseFrequency="0.07" numOctaves="2" seed="3" result="n"/>
        <feDisplacementMap in="SourceGraphic" in2="n" scale="5" xChannelSelector="R" yChannelSelector="G"/>
      </filter>
    </defs>
  </svg>`;
  document.body.insertAdjacentHTML('afterbegin', svg);
})();
