const {chromium}=require('playwright'),fs=require('fs'),http=require('http'),path=require('path');
const HIGH={p:[-108,150,352],t:[0,9,128],fov:37,sun:[-.35,.8,.45]};
const SHOTS={
 before:['before','before',HIGH], after:['after','after',HIGH],
 players:['after','players',{p:[-4,15.5,43],t:[0,20,150],fov:62,sun:[-.4,.75,-.5],shadow:{c:[0,0,130],h:110}}],
 storm:['storm','storm',{p:[-47,25,167],t:[6,19,208],fov:64,sun:[-.5,.6,-.6],shadow:{c:[0,0,185],h:100}}],
 top:['after','top',{p:[0,470,142],t:[0,0,142],up:[0,0,1],fov:28,sun:[-.4,.85,-.3]}],
};
const MARKS=[[1,0,5,112],[2,0,5,158],[3,0,40,178],[4,0,30,73],[5,21,17,82],[6,43,3,205],[7,-22,6,128],[8,22,8,134],[9,28,2,112]];
(async()=>{
 const root='/tmp/pier';const srv=http.createServer((q,r)=>{const f=path.join(root,decodeURIComponent(q.url.split('?')[0]));fs.readFile(f,(e,d)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':{'.html':'text/html','.js':'text/javascript','.json':'application/json','.webp':'image/webp','.woff2':'font/woff2'}[path.extname(f)]});r.end(d)})}).listen(0);
 const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 for(const name of process.argv.slice(2)){
  const p=await b.newPage({viewport:{width:1600,height:900}});p.on('console',m=>{if(m.type()!=='log')console.log(m.type(),m.text().slice(0,400))});p.on('pageerror',e=>console.log('ERR',e.message));
  await p.goto(`http://localhost:${srv.address().port}/build/page.html`);await p.waitForFunction('window.ready',{timeout:60000});
  const [mode,shot,cam]=SHOTS[name];const t=Date.now();
  const res=await p.evaluate(a=>run(...a),[mode,shot,cam,name==='top'?MARKS:null]);
  await p.screenshot({path:`${root}/dist/pier-${name}.jpg`,type:'jpeg',quality:88,timeout:120000});
  console.log(name,(Date.now()-t)/1000,'s',JSON.stringify(res));
  if(name==='after'){const l=await p.evaluate(()=>PIER.layout());l.triangles=res.stats;fs.writeFileSync(root+'/layout.json',JSON.stringify(l,null,1));}
  await p.close();
 }
 await b.close();srv.close();
})();
