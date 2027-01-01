module.exports=async(pg,snap)=>{const E=(f,a)=>pg.evaluate(f,a);
 // whole catches by a careful player: records phases, results and screen pieces
 const r=await E(()=>{const out=[];let ph='',n=0;const g=()=>__play.game;for(let i=0;i<900&&n<2;i++){const G=g();if(G.phase!==ph){ph=G.phase;out.push(ph+':'+__play.hud().join(','));if(ph==='land'||ph==='lost'){n++;out.push(G.why||'caught');}}
  if(ph==='idle')H(innerWidth/2);else if(ph==='power')H(G.power>.9?null:innerWidth/2);else if(ph==='bite')H(G.t>.3?innerWidth/2:null);else if(ph==='reel')H(G.fish.mood==='rest'?innerWidth/2:null);else if(ph==='drag')bot(G);else H(null);__play.step(.1);}return out;});console.log(r.join('\n'));await snap('end');};
