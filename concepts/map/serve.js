// static server: /m/* -> saltwind models, /ui/* -> ui pack, else render folder
const http=require('http'),fs=require('fs'),path=require('path');
const D='C:/Users/titus/Desktop/Game Dev/fishing-assets-src/downloads/';
const map={'/m/':D+'saltwind-harbor/SaltwindHarbor_GLB/models/','/i/':'C:/Users/titus/Desktop/Game Dev/bait-and-ride/assets/art/icons/','/l/':'C:/Users/titus/Desktop/Game Dev/bait-and-ride/assets/art/ui/layers/'};
http.createServer((q,r)=>{let u=decodeURIComponent(q.url.split('?')[0]);let f=path.join(__dirname,u);
for(const k in map) if(u.startsWith(k)) f=path.join(map[k],u.slice(k.length));
fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}const t={'.html':'text/html','.js':'text/javascript','.glb':'model/gltf-binary','.png':'image/png'}[path.extname(f)]||'application/octet-stream';r.writeHead(200,{'Content-Type':t});r.end(b)})}).listen(8765);
