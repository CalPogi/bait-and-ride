// SITE=kit SIZE=800x360 node gshoot.js 0.5,1.2 OUT   or  START=0 END=10 FPS=30 node gshoot.js range OUT
const {chromium}=require('playwright'),fs=require('fs'),http=require('http'),path=require('path');
(async()=>{const S=process.env.SITE||'/tmp/f6/kit';const srv=http.createServer((q,r)=>{const f=path.join(S,q.url==='/'?'index.html':q.url.split('?')[0]);if(!fs.existsSync(f)){r.writeHead(404);return r.end();}const T={'.html':'text/html','.js':'text/javascript','.json':'application/json','.webp':'image/webp'};r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream'});r.end(fs.readFileSync(f));}).listen(0);
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const [w,h]=(process.env.SIZE||'800x360').split('x').map(Number);
const p=await b.newPage({viewport:{width:w,height:h}});p.on('console',m=>m.type()==='error'&&console.log(m.text().slice(0,600)));p.on('pageerror',e=>console.log('ERR',e.stack.slice(0,900)));
await p.addInitScript(()=>{window.__step=1});await p.goto('http://localhost:'+srv.address().port);
await p.addStyleTag({content:'body{padding:0!important;display:block!important;overflow:hidden}#frame{width:100vw!important;height:100vh!important;aspect-ratio:auto!important;border-radius:0!important}#bar2{display:none!important}'});
await p.waitForFunction(()=>window.__film,null,{timeout:12000});await p.waitForTimeout(300);
const info=await p.evaluate(()=>{window.__len=plan();const c=document.getElementById('gl');return {len:__len,cut:CUT.map(q=>[q.s.name,+q.at.toFixed(2),+q.end.toFixed(2)])}});console.log(JSON.stringify(info));
if(process.argv[2]==='none'){await b.close();srv.close();return;}
let ts;if(process.argv[2]==='range'){ts=[];for(let i=Math.round(+process.env.START*30);i<Math.round(+process.env.END*30);i++)ts.push(i/30);}else if(process.argv[2]==='mid'){ts=info.cut.flatMap(([n,a,e])=>[a+(e-a)*.3,a+(e-a)*.75]);}else ts=process.argv[2].split(',').map(Number);
const out=process.argv[3];fs.mkdirSync(out,{recursive:true});
for(const t of ts){await p.evaluate(t=>window.__g(t),t);await p.screenshot({path:`${out}/${String(Math.round(t*30)).padStart(5,'0')}.jpg`,type:'jpeg',quality:93});}
await b.close();srv.close();})().catch(e=>{console.error(e);process.exit(1)});
