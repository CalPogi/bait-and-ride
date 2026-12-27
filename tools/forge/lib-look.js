// The lookout on the hilltop beside the lighthouse (2026-12-27): one deck flush with the Summit, and a nose that hangs over the waterfall's stream.
import {plat} from './lib-yard.js';
const box=(x0,y0,x1,y1)=>({at:[(x0+x1)/2,(y0+y1)/2,46.5],size:[x1-x0,y1-y0,1.5]});
plat('Lookout',[[-33,54,10,82]],48,{seed:31,outline:[[-27,54],[-20,54],[-20,39],[-15.5,34],[-5.5,34],[-1,39],[-1,54],[10,54],[10,82],[-26.5,82],[-33,75],[-33,60]],
  sheet:[[[-27,54],[10,54],[10,82],[-26.5,82],[-33,75],[-33,60]],[[-20,39],[-15.5,34],[-5.5,34],[-1,39],[-1,54],[-20,54]]],
  stubs:[[-19.2,39.6,38],[-1.8,39.6,38],[-15.2,35,38],[-5.8,35,38],[-19.2,47,38],[-1.8,47,38],[-32,60.5,38],[-32,74.5,38],[-26.2,81,36],[-14,81.2,34],[-2,81.2,34],[8,81.2,34],[-26.6,55,38]],
  solids:[box(-33,54,10,82),box(-20,34,-1,54)]}); // the corners reach under the cut ones, where the rail stops anyone
