// The size charts: NODE_PATH=$(npm root -g) node sizes.js BOARD_DIR OUT_DIR  (needs Playwright)
// sizes.jpg has every fish at its usual weight beside a player; grow.jpg has a few from Small to Colossal
const fs=require('fs'),{chromium}=require('playwright'),http=require('http');const D=__dirname+'/',[dir,out]=process.argv.slice(2);
const pg=`<body style="margin:0"><canvas id=c style="display:block;width:1600px;height:900px"></canvas><script>${fs.readFileSync(D+'engine.js','utf8')}
const LOOKS=${fs.readFileSync(D+'looks.json','utf8')};
lids=()=>0;gulp=()=>0;
const S=48;
window.go=async()=>{window.v=new FishView(document.getElementById('c'));await v.load(n=>'/d/'+n);await v.need(...Object.keys(v.list))};
function cutout(n,kg){v.plain=true;v.bare=true;const f=v.fish[n];f.posed=false;const [a,b]=f.box,m=a.map((q,i)=>(q+b[i])/2),k=grown(f,kg),y=.35,p=.1,d=100;
 v.begin([d*Math.sin(y)*Math.cos(p),-d*Math.cos(y)*Math.cos(p),d*Math.sin(p)],[0,0,0],12);
 v.drawFish(n,mul(size(k),move(-m[0],-m[1],-m[2])),1.3,swim(1.3,0),0);
 const g=document.createElement('canvas');g.width=v.c.width;g.height=v.c.height;const x=g.getContext('2d',{willReadFrequently:true});x.drawImage(v.c,0,0);const D=x.getImageData(0,0,g.width,g.height).data;let l=1e9,r=0,t=1e9,w=0;for(let j=0;j<g.height;j++)for(let i=0;i<g.width;i++)if(D[(j*g.width+i)*4+3]>100){l=Math.min(l,i);r=Math.max(r,i);t=Math.min(t,j);w=Math.max(w,j)}
 const px=g.height/(2*d*Math.tan(6*RAD));return {g,l,t,w:r-l,h:w-t,z:S/px,n,kg}}
const weigh=kg=>(+kg.toPrecision(2)).toLocaleString('en-US')+' kg';
function player(x,X,base){const u=S,c='#6b8794',r=(a,b,w,h,q=6)=>{x.fillStyle=c;x.beginPath();x.roundRect(X+a*u,base-b*u,w*u,h*u,q);x.fill()};r(1,2,.95,2);r(2.05,2,.95,2);r(1,4,2,1.95);r(0,4,.92,1.95);r(3.08,4,.92,1.95);r(1.4,5.1,1.2,1.05,14);}
window.chart=()=>{const W=2400,o=document.createElement('canvas');const all=Object.keys(v.list).map(n=>cutout(n,usual(v.list[n].kg))).sort((a,b)=>usual(v.list[a.n].kg)-usual(v.list[b.n].kg));
 const rows=[];let row=[],w=0;for(const c of all){const q=Math.max(c.w*c.z,110)+34;if(w+q>W-(rows.length?80:330)){rows.push(row);row=[];w=0}row.push(c);w+=q}rows.push(row);
 const hs=rows.map((r,i)=>Math.max(...r.map(c=>c.h*c.z),i?0:5.1*S)+84);o.width=W;o.height=110+hs.reduce((a,b)=>a+b,0)+20;const x=o.getContext('2d');x.imageSmoothingQuality='high';x.fillStyle='#cfe6f4';x.fillRect(0,0,W,o.height);x.fillStyle='#173a47';x.font='600 40px Fredoka,sans-serif';x.fillText('Every fish at its usual weight, beside a player',40,66);
 let y=100;rows.forEach((r,i)=>{const base=y+hs[i]-64;let X=40;const tot=r.reduce((s,c)=>s+Math.max(c.w*c.z,110),0)+(i?0:4*S+20),gap=Math.min(i==rows.length-1?120:999,(W-80-tot)/(r.length-(i?1:0)));if(!i){player(x,X,base);x.textAlign='center';x.fillStyle='#173a47';x.font='500 19px Fredoka,sans-serif';x.fillText('Player',X+2*S,base+26);X+=4*S+20+gap}
  for(const c of r){const q=Math.max(c.w*c.z,110),ww=c.w*c.z,hh=c.h*c.z;x.drawImage(c.g,c.l,c.t,c.w,c.h,X+(q-ww)/2,base-hh,ww,hh);x.textAlign='center';x.fillStyle='#173a47';x.font='500 19px Fredoka,sans-serif';x.fillText(v.list[c.n].name,X+q/2,base+26);x.font='400 18px Fredoka,sans-serif';x.fillText(weigh(c.kg),X+q/2,base+48);X+=q+gap}x.textAlign='left';y+=hs[i]});return o.toDataURL('image/jpeg',.9)};
window.grow=(names)=>{const W=2400,t=[.1,.4,.7,.875,.99],L=['Small','Normal','Big','Huge','Colossal'],o=document.createElement('canvas');const R=names.map(n=>{const[a,b]=v.list[n].kg;return t.map(q=>cutout(n,a+(b-a)*q))}),hs=R.map(r=>Math.max(...r.map(c=>c.h*c.z))+80);o.width=W;o.height=130+hs.reduce((a,b)=>a+b,0);const x=o.getContext('2d');x.fillStyle='#cfe6f4';x.fillRect(0,0,W,o.height);x.fillStyle='#173a47';x.textAlign='center';x.font='600 34px Fredoka,sans-serif';L.forEach((l,i)=>x.fillText(l,W/5*(i+.5),60));let y=90;R.forEach((r,j)=>{const base=y+hs[j]-50;r.forEach((c,i)=>{const X=W/5*(i+.5);x.drawImage(c.g,c.l,c.t,c.w,c.h,X-c.w*c.z/2,base-c.h*c.z,c.w*c.z,c.h*c.z);x.font='500 21px Fredoka,sans-serif';x.fillText(weigh(c.kg),X,base+30)});y+=hs[j]});return o.toDataURL('image/jpeg',.9)};
</script>`;
(async()=>{const s=http.createServer((q,r)=>{const f=q.url.split('/')[2];if(!f){r.setHeader('content-type','text/html');return r.end(pg)}r.end(fs.readFileSync(dir+'/'+f))}).listen(0);await new Promise(r=>s.once('listening',r));
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']}),p=await b.newPage({viewport:{width:1600,height:900}});p.on('pageerror',e=>console.log(e));await p.goto(`http://127.0.0.1:${s.address().port}/`);await p.evaluate('go()');
const save=(n,u)=>fs.writeFileSync(n,Buffer.from(u.split(',')[1],'base64'));
save(out+'/sizes.jpg',await p.evaluate('chart()'));save(out+'/grow.jpg',await p.evaluate("grow(['clownfish','salmon','great-white','phoenix-fish'])"));await b.close();s.close()})()
