// node docs/brand/social/build.js [post ...]   Draws posts.html in headless
// Edge and saves PNGs and MP4s in docs/brand/social/out/ready/.
const http=require('http'),fs=require('fs'),path=require('path'),os=require('os'),{spawn}=require('child_process');
const ROOT=path.resolve(__dirname,'../../..'),OUT=path.join(__dirname,'out');fs.mkdirSync(OUT,{recursive:true});
const read=(f)=>fs.readFileSync(path.join(ROOT,f),'utf8');
// Every hat, top and pair of pants in the catalog that has new art.
const art=Object.fromEntries([...read('lib/modules/avatar/widgets/base_avatar_figure.dart').matchAll(/'(px_\w+)': '((?:hat|torso|legs)_\w+)'/g)].map(m=>[m[1],m[2]]));
const ids=[...read('lib/modules/avatar/data/pixel_cosmetics.dart').matchAll(/id: '(px_(?:hat|torso|legs)_\w+)'/g)].map(m=>m[1]);
const missing=ids.filter(i=>!art[i]);if(missing.length)console.log('no new art:',missing);
const by=(p)=>ids.map(i=>art[i]).filter(n=>n&&n.startsWith(p));const a=[by('hat'),by('torso'),by('legs')],wall=[];
while(a.some(x=>x.length)){a.sort((x,y)=>y.length-x.length);wall.push(a[0].shift())}
const only=process.argv.slice(2);
// Finished files go to out/ready under their posting name, the rest to out/.
const READY={'trophy_sets.mp4':'2_two_sets_reel.mp4','new_year.mp4':'4_new_year_reel.mp4','rooms.mp4':'8_rooms_reel.mp4','wardrobe.png':'6_82_pieces_2.png'};
fs.mkdirSync(path.join(OUT,'ready'),{recursive:true});
const finished=(n)=>{if(n==='page_preview.png')return path.join(__dirname,n);const m=READY[n]||(n.startsWith('launch_')?n.replace('launch_','1_new_look_'):n.startsWith('page_')?n.slice(5):0);return path.join(OUT,m?'ready/'+m:n)};
const page=()=>fs.readFileSync(path.join(__dirname,'posts.html'),'utf8').replace('<script>',()=>`<script>window.WALL_ITEMS=${JSON.stringify(wall)};</script><script>`)+'<script>'+fs.readFileSync(path.join(__dirname,'page.js'),'utf8')+'</script>'+`<script>
const FPS=30,send=(n,b)=>fetch('/save/'+n,{method:'POST',body:b});
const u32=(...v)=>new Uint8Array(v.flatMap(n=>[n>>>24&255,n>>>16&255,n>>>8&255,n&255])),u16=(...v)=>new Uint8Array(v.flatMap(n=>[n>>8&255,n&255])),cat=(...p)=>{const o=new Uint8Array(p.reduce((s,x)=>s+x.length,0));let i=0;for(const x of p){o.set(x,i);i+=x.length}return o};
const str=(s)=>new TextEncoder().encode(s),box=(t,...p)=>{const b=cat(...p);return cat(u32(b.length+8),str(t),b)},full=(t,f,...p)=>box(t,u32(f),...p);
const MX=u32(65536,0,0,0,65536,0,0,0,1073741824);
function mp4(ch,desc,w,h){const n=ch.length,T=FPS*512,dur=n*512,ftyp=box('ftyp',str('isom'),u32(512),str('isomiso2avc1mp41'));
 const make=(off)=>box('moov',full('mvhd',0,u32(0,0,T,dur,65536),u16(256,0),u32(0,0),MX,u32(0,0,0,0,0,0,2)),box('trak',full('tkhd',3,u32(0,0,1,0,dur,0,0),u16(0,0,0,0),MX,u32(w*65536,h*65536)),box('mdia',full('mdhd',0,u32(0,0,T,dur),u16(0x55c4,0)),full('hdlr',0,u32(0),str('vide'),u32(0,0,0),str('Video\\0')),box('minf',full('vmhd',1,u32(0,0)),box('dinf',full('dref',0,u32(1),full('url ',1))),
  box('stbl',full('stsd',0,u32(1),box('avc1',u32(0),u16(0,1),u32(0,0,0,0),u16(w,h),u32(0x480000,0x480000,0),u16(1),new Uint8Array(32),u16(24,65535),box('avcC',desc),box('colr',str('nclx'),u16(1,1,1),new Uint8Array([0])))),full('stts',0,u32(1,n,512)),full('stss',0,u32(ch.filter(c=>c.key).length,...ch.map((c,i)=>c.key?i+1:0).filter(Boolean))),full('stsc',0,u32(1,1,n,1)),full('stsz',0,u32(0,n,...ch.map(c=>c.data.length))),full('stco',0,u32(1,off)))))));
 const off=ftyp.length+make(0).length+8;return cat(ftyp,make(off),box('mdat',...ch.map(c=>c.data)))}
async function video(name){const p=POSTS[name],c=await show(name,0),g=c.getContext('2d'),ch=[];let desc,bad;
 const e=new VideoEncoder({output:(k,m)=>{const d=new Uint8Array(k.byteLength);k.copyTo(d);ch.push({key:k.type==='key',data:d});if(m.decoderConfig?.description)desc=new Uint8Array(m.decoderConfig.description)},error:(x)=>bad=x});
 e.configure({codec:'avc1.640028',width:p.w,height:p.h,bitrate:4.6e6,framerate:FPS,latencyMode:'realtime',avc:{format:'avc'}});
 for(let i=0;i<p.secs*FPS;i++){if(bad)throw bad;p.draw(g,i/FPS+1e-4);const f=new VideoFrame(c,{timestamp:i*1e6/FPS,duration:1e6/FPS});e.encode(f,{keyFrame:i%FPS===0});f.close();while(e.encodeQueueSize>4)await new Promise(r=>setTimeout(r,2))}
 await e.flush();await send(name+'.mp4',new Blob([mp4(ch,desc,p.w,p.h)]))}
(async()=>{const only=${JSON.stringify(only)};for(const [n,p] of Object.entries(POSTS)){if(only.length&&!only.some(o=>n.startsWith(o)))continue;try{const c=await show(n,p.cover);await send(n+(p.secs?'_cover':'')+'.png',await new Promise(r=>c.toBlob(r)));if(p.secs)await video(n)}catch(x){await send('ERROR',n+': '+(x.message||x))}}await send('DONE','')})();
</script>`;
const prof=fs.mkdtempSync(path.join(os.tmpdir(),'bx_social_'));let edge;
const end=(code)=>{edge?.kill();srv.close();setTimeout(()=>{try{fs.rmSync(prof,{recursive:true,force:true})}catch{}process.exit(code)},800)};
let failed=0;const srv=http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);
 if(u.startsWith('/save/')){const b=[];q.on('data',d=>b.push(d)).on('end',()=>{r.end();const n=path.basename(u),d=Buffer.concat(b);if(n==='DONE')return end(failed);if(n==='ERROR'){failed=1;return console.log('ERROR',d+'')}fs.writeFileSync(finished(n),d);console.log(n,(d.length/1024|0)+' KB')});return}
 if(u==='/docs/brand/social/')return r.end(page());
 const f=path.join(ROOT,u);if(!f.startsWith(ROOT)||!/\.png$/.test(f)||!fs.existsSync(f)){r.statusCode=404;return r.end()}fs.createReadStream(f).pipe(r)});
srv.listen(0,'127.0.0.1',()=>{edge=spawn('C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',['--headless=new','--user-data-dir='+prof,'--no-first-run',`http://127.0.0.1:${srv.address().port}/docs/brand/social/`],{stdio:'ignore'})});
setTimeout(()=>{console.log('timed out');end(1)},170000).unref();
