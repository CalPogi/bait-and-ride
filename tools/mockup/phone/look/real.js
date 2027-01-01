// frames through the real index.html + play.js, stepped by its test hook. usage: SITE=built-folder OUT=pictures node real.js name w h script.js
const {chromium}=require('playwright'),serve=require('./serve');
(async()=>{const [name,w,h,file]=process.argv.slice(2);const s=await serve();const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-webgl','--ignore-gpu-blocklist']});
try{const pg=await b.newPage({viewport:{width:+w,height:+h}});pg.setDefaultTimeout(200000);const errs=[];pg.on('pageerror',e=>errs.push(e.stack));
await pg.goto(`http://localhost:${s.address().port}/index.html`);await pg.waitForFunction(()=>window.__play&&window.__play.state()&&window.__play.state().ready,null,{timeout:90000});
await pg.evaluate(()=>{const P=window.__play;P.pause(true);P.start(0);
 // helpers: play n thirtieths, hold or lift a finger, go to a phase
 let held=null;window.H=(x)=>{if(x===held)return;held=x;if(x===null)P.lift();else P.press(x,200);};
 window.go=(n,f)=>{for(let i=0;i<n;i++){if(f&&f(P.game))return true;P.step(1/30);}return false;};
 window.toBite=()=>{H(null);go(400,g=>g.phase==='idle');H(innerWidth*.5);go(400,g=>g.power>.9);H(null);go(600,g=>g.phase==='bite');};
 window.toReel=()=>{toBite();go(5);H(innerWidth*.5);go(2);H(null);};
 window.toDrag=()=>{toReel();go(10);P.game.fish.r=263;P.game.toYank();go(200,g=>g.phase==='drag');};
 // a simple rider: steer off whatever is ahead, else back to the middle
 window.bot=(g)=>{const m=g.me;let side=0;const o=g.course.blocks.find(o=>o.hit===null&&o.r>m.r+4&&o.r<m.r+80&&Math.abs(m.x-blockX(o,g.ride))<o.half+2.5);if(o){const d=m.x-blockX(o,g.ride);side=Math.abs(m.x)>13?-Math.sign(m.x):Math.sign(d||1);}else if(Math.abs(m.x)>7)side=-Math.sign(m.x);H(side===0?null:innerWidth*(side<0?.2:.8));};
});
const shots=[];const snap=async(label)=>shots.push([label,'data:image/png;base64,'+(await pg.screenshot({timeout:200000})).toString('base64')]);
await require(require('path').resolve(file))(pg,snap,+w,+h);
const cols=+w>+h?(shots.length>12?3:2):4,z=+w>+h?.75:.75,W=Math.round(w*z),H=Math.round(h*z);const sheet=await b.newPage({viewport:{width:cols*W,height:10}});
await sheet.setContent('<body style="margin:0;display:flex;flex-wrap:wrap;background:#000;width:'+cols*W+'px">'+shots.map(([l,d])=>`<div style="position:relative;width:${W}px;height:${H}px"><img src="${d}" width=${W-2} height=${H-2}><b style="position:absolute;left:4px;top:2px;font:12px sans-serif;background:#000a;color:#fff">${l}</b></div>`).join(''));
await sheet.screenshot({path:`${process.env.OUT||'.'}/${name}.png`,fullPage:true});console.log('wrote',name,shots.length,errs.length?errs:'no errors');
}finally{await b.close();s.close();}})();
