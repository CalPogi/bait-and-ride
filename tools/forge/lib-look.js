// The lookout on the hilltop beside the lighthouse (2026-12-27): one deck flush with the Summit, and a nose that hangs over the waterfall's stream.
import {plat} from './lib-yard.js';
const cut=(a,b,w)=>({a:[...a,48],b:[...b,48],w,th:1.5}); // from the middle of a cut edge inwards
const box=(x0,y0,x1,y1)=>({at:[(x0+x1)/2,(y0+y1)/2,46.5],size:[x1-x0,y1-y0,1.5]});
plat('Lookout',[[-33,54,10,82]],48,{seed:31,outline:[[-27,54],[-20,54],[-20,39],[-15.5,34],[-5.5,34],[-1,39],[-1,54],[10,54],[10,82],[-26.5,82],[-33,75],[-33,60]],
  sheet:[[[-27,54],[10,54],[10,82],[-26.5,82],[-33,75],[-33,60]],[[-20,39],[-15.5,34],[-5.5,34],[-1,39],[-1,54],[-20,54]]],
  stubs:[[-19.2,39.6,38],[-1.8,39.6,38],[-15.2,35,38],[-5.8,35,38],[-19.2,47,38],[-1.8,47,38],[-32,60.5,38],[-32,74.5,38],[-26.2,81,36],[-14,81.2,34],[-2,81.2,34],[8,81.2,34],[-26.6,55,38]],
  solids:[box(-26.5,54,10,82),box(-33,60,-26.5,75),box(-20,39,-1,54),box(-15.5,34,-5.5,39),
    cut([-30.0,57.0],[-26.93,60.07],8.49),cut([-29.75,78.5],[-26.19,75.19],9.55),cut([-17.75,36.5],[-15.19,38.8],6.73),cut([-3.25,36.5],[-5.81,38.8],6.73)]}); // four boxes, and a slanted strip along each cut corner: the floor ends with the planks, so nobody who jumps the rope stands on air
