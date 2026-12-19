// usage: node shot.js <url> <out.png> <w> <h>   waits for window.DONE, prints window.LOG
const {spawn}=require('child_process'),fs=require('fs');
const [url,out,w='1600',h='1000']=process.argv.slice(2);
const E='C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const p=spawn(E,['--headless=new','--remote-debugging-port=9333','--user-data-dir='+__dirname+'/prof2',`--window-size=${w},${h}`,'--use-angle=swiftshader','--enable-unsafe-swiftshader','about:blank']);
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
(async()=>{let t;for(let i=0;i<40;i++){try{t=(await (await fetch('http://127.0.0.1:9333/json')).json()).find(x=>x.type==='page');if(t)break}catch{}await sleep(250)}
const ws=new WebSocket(t.webSocketDebuggerUrl);await new Promise(r=>ws.onopen=r);let id=0;const pend={};
ws.onmessage=m=>{const d=JSON.parse(m.data);if(d.id&&pend[d.id]){pend[d.id](d.result||d);delete pend[d.id]}};
const cmd=(method,params={})=>new Promise(r=>{pend[++id]=r;ws.send(JSON.stringify({id,method,params}))});
await cmd('Emulation.setDeviceMetricsOverride',{width:+w,height:+h,deviceScaleFactor:1,mobile:false});
await cmd('Page.navigate',{url});
let r;for(let i=0;i<240;i++){await sleep(500);r=await cmd('Runtime.evaluate',{expression:'JSON.stringify([!!window.DONE,window.LOG||""])',returnByValue:true});const [d,l]=JSON.parse(r.result.value);if(d){console.log(l);break}if(i==239)console.log('TIMEOUT',l)}
const s=await cmd('Page.captureScreenshot',{format:'png'});fs.writeFileSync(out,Buffer.from(s.data,'base64'));ws.close();p.kill();process.exit(0)})().catch(e=>{console.error(e);p.kill();process.exit(1)});
