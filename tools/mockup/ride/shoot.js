// Takes stills of the film: SITE=built-folder FILM=easy|medium|hard SIZE=1280x720 node shoot.js 0.5,9.2,24 OUT_DIR (needs Playwright)
const {chromium}=require('playwright'),fs=require('fs'),http=require('http'),path=require('path');
(async()=>{const S=process.env.SITE;const srv=http.createServer((q,r)=>{const f=path.join(S,q.url==='/'?'index.html':q.url.split('?')[0]);if(!fs.existsSync(f)){r.writeHead(404);return r.end();}const T={'.html':'text/html','.js':'text/javascript','.json':'application/json','.webp':'image/webp'};r.writeHead(200,{'content-type':T[path.extname(f)]});r.end(fs.readFileSync(f));}).listen(0);
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const [w,h]=(process.env.SIZE||'960x540').split('x').map(Number);
const p=await b.newPage({viewport:{width:w,height:h}});p.on('console',m=>['error','warning'].includes(m.type())&&console.log(m.type(),m.text().slice(0,900)));p.on('pageerror',e=>console.log('ERR',e.stack));
await p.addInitScript(()=>{window.__step=1});
await p.goto('http://localhost:'+srv.address().port);
await p.addStyleTag({content:'body{padding:0!important}#frame{width:100vw!important;border-radius:0!important}#bar2{display:none!important}'});
await p.waitForFunction(()=>window.__film,null,{timeout:25000});
if(process.env.FILM)await p.evaluate(l=>__film.film(l),process.env.FILM);
console.log(await p.evaluate(()=>JSON.stringify([__film.end,__film.marks])));
let ts=process.argv[2].split(',').map(Number);const out=process.argv[3];fs.mkdirSync(out,{recursive:true});
for(const t of ts){const a=Date.now();if(process.env.LOOK)await p.evaluate(s=>{window.__look=eval(s)},process.env.LOOK);await p.evaluate(t=>__film.at(t),t);if(process.env.LOOK)await p.evaluate(t=>__film.at(t),t);await p.screenshot({path:`${out}/${t.toFixed(3).padStart(7,'0')}.jpg`,type:'jpeg',quality:90});if(ts.length<30)console.log(t,Date.now()-a,await p.evaluate(()=>__film.info().triangles));}
await b.close();srv.close();})().catch(e=>{console.error(e);process.exit(1)});
