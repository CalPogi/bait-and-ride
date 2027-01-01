const R = new T3.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); R.setSize(innerWidth, innerHeight); R.domElement.style.display = 'block'; document.body.append(R.domElement);
const cam = new T3.PerspectiveCamera(62, innerWidth / innerHeight, .3, 9000);
window.still = (f) => { const S = new Function('PO', 'V', 'past', 'return ' + f)(PO, V, past); S.t ??= 20; S.z ??= -500; GW.z = S.z - S.q; S.hist ??= past(S, S.slope || 0); show(S, cam); R.render(scene, cam); return GW.triangles + ' tri ' + GW.at(S.z, S.k).n.toArray().map((x) => x.toFixed(2)); };
