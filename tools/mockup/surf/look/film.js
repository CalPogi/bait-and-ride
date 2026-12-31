// node film.js ride|chase  part parts : frames of the film as jpg, 30 a second
const {chromium}=require('playwright');const fs=require('fs');
const [,,which,part,parts,one]=process.argv;
const RIDE=[[1,3.4,'sea'],[3.4,4.5,null],[4.5,6.4,'air'],[6.4,10.3,null],[10.3,12.3,'ahead'],[12.3,13.6,'low'],[13.6,17.2,null],[17.2,19.4,'sea']];
const CHASE=JSON.parse(process.env.CUTS||'[[-2,9],[14,24],[33,37],[-100,-90]]');
(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage({viewport:{width:1280,height:720}});p.on('pageerror',e=>console.log('ERR',e.message));
const dir=`/tmp/film/${which}`;fs.mkdirSync(dir,{recursive:true});
if(which==='ride'){await p.goto('http://localhost:8123/surf.html');await p.waitForFunction('window.g');await p.evaluate(()=>{document.fonts.ready;g.api.film();g.api.shot(null)});
 const F=[];for(const [a,z,s] of RIDE)for(let t=a;t<z-1e-6;t+=1/30)F.push([t,s]);const lo=Math.floor(F.length*part/parts),hi=Math.floor(F.length*(+part+1)/parts);let first=true;
 for(let i=one?+one:lo;i<(one?+one+1:hi);i++){const f=`${dir}/${String(i).padStart(5,'0')}.jpg`;await p.evaluate(([t,s,pre])=>{const a=g.api;a.shot(s);const go=(T,d)=>{while(a.sim.t<T-1e-6){for(let k=0;k<2&&a.sim.t<T-1e-6;k++)a.sim.step({steer:0,jump:false},true);if(d)a.draw()}};if(pre)go(t-.8,false);go(t,pre);a.draw()},[F[i][0],F[i][1],first]);first=false;await p.screenshot({path:f,type:'jpeg',quality:93})}
 console.log('ride',F.length)}
else{await p.goto('http://localhost:8131/chase.html');await p.waitForFunction('window.game');await p.evaluate(async()=>{const a=game.api;a.manual();await a.ready;await document.fonts.ready;a.restart(3);a.auto()});
 // the length of the whole chase first
 const won=await p.evaluate(()=>{const s=game.api.sim;while(!s.done&&s.t<90)s.step({steer:0,jump:false},true);const w=s.wonAt;game.api.restart(3);game.api.auto();return w});
 const cuts=CHASE.map(([a,z])=>a===-100?[won-5,won+5.5]:[a,z]);const F=[];for(const [a,z] of cuts)for(let t=a;t<z-1e-6;t+=1/30)F.push(t);const lo=Math.floor(F.length*part/parts),hi=Math.floor(F.length*(+part+1)/parts);let prev=null;
 for(let i=one?+one:lo;i<(one?+one+1:hi);i++){const t=F[i],pre=prev===null||t-prev>.1;await p.evaluate(([t,pre])=>{const a=game.api,s=a.sim;const st=()=>s.step({steer:0,jump:false},true);if(pre){while(s.t<t-.8)st();for(let k=0;s.t<t-1e-6;k++){st();if(k%6===0)a.draw()}}else while(s.t<t-1e-6)st();a.draw()},[t,pre]);prev=t;await p.screenshot({path:`${dir}/${String(i).padStart(5,'0')}.jpg`,type:'jpeg',quality:93})}
 console.log('chase',F.length,won)}
await b.close()})()
