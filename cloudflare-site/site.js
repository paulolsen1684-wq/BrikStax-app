// Shared by every page: the logo, and the parts lookup.

// Same numbers as docs/brand/export.html. Bottom row first, so each block
// lands on something.
const BLOCKS=[[0,0,132,9,9],[140,0,90,34,9],[0,69,88,9,9],[164,69,88,9,9],[0,138,96,9,9],[104,138,128,9,9],[0,207,88,9,9],[180,207,88,9,9],[0,276,150,9,9],[158,276,94,9,34]],ORDER=[8,9,6,7,4,5,2,3,0,1];
document.querySelectorAll('.logo').forEach(e=>e.innerHTML=BLOCKS.map(([x,y,w,a,b],i)=>`<path class="${i==7?'gain':''}" style="animation-delay:${.15+ORDER.indexOf(i)*.08}s${i==7?',1.35s':''}" fill="${i==7?'#2ECC71':'#F5B942'}" d="M${x+9} ${y}H${x+w-a}a${a} ${a} 0 0 1 ${a} ${a}V${y+62-b}a${b} ${b} 0 0 1 ${-b} ${b}H${x+9}a9 9 0 0 1 -9 -9V${y+9}a9 9 0 0 1 9 -9Z"/>`).join(''));

const esc=s=>String(s??'').replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';');
const setId=n=>n.includes('-')?n:n+'-1';

// Rebrickable's firewall blocks our server, so pages ask it directly, like
// the app does. This is the app's public key: read-only catalog access.
const RB_KEY='b42853a0b20a0be42e774e2ab88fa739';
async function rebrickable(path,tries=0){
  let r;
  try{r=await fetch('https://rebrickable.com/api/v3/lego/'+path,{headers:{Authorization:'key '+RB_KEY}})}
  catch{throw Error("Couldn't reach Rebrickable. Check your connection and try again.")}
  if(r.status===429&&tries<3){await new Promise(f=>setTimeout(f,2000*(tries+1)));return rebrickable(path,tries+1)}
  if(r.status===404)throw Error('not found');
  if(!r.ok)throw Error("Rebrickable didn't answer properly ("+r.status+'). Try again in a moment.');
  return r.json();
}
async function setParts(num){
  const id=encodeURIComponent(setId(num));let rows=[],page=1,d;
  do{d=await rebrickable(`sets/${id}/parts/?page_size=1000&inc_minifig_parts=1&page=${page++}`);rows=rows.concat(d.results)}while(d.next);
  if(!rows.length)throw Error('not found');
  return rows;
}
function saveFile(text,type,name){
  const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([text],{type}));a.download=name;a.style.display='none';
  document.body.appendChild(a);a.click();a.remove();
  // Chrome keeps writing the file (.crdownload) while it asks or scans; revoking early breaks it.
  setTimeout(()=>URL.revokeObjectURL(a.href),120000);
}
