// The Instagram page: rooms for the app itself, color blocks for the talk.
// Loaded by build.js after posts.html. Listed as the
// finished grid shows them; the number in each id is the posting order.
//   green = prices, violet = questions, blue = how-to, gold = new sets, red = retiring
const BLOCK={gold:['#F5B942','#17120A','#5C430C'],green:['#2ECC71','#07210F','#0D4A25'],blue:['#4C8DFF','#06132B','#0E2D63'],violet:['#8B5CF6','#FFFFFF','#E9E0FF'],red:['#F0573F','#260803','#5E180D']};
const TILES=[
 {id:'1_new_look',from:'launch_1',pin:1},
 {id:'9_sealed_is_not_open',col:'green',t:['Sealed is','not open.'],s:'X-Wing Starfighter 75355',vs:[['Sealed','$237','text'],['Opened','$217','green']],note:'Average eBay sales, December 2026',who:['pirate']},
 {id:'8_rooms_cover',reel:1,t:['52 rooms.'],s:'Which is yours?',room:'reef',left:.24,who:['diver']},
 {id:'7_missing_a_piece',col:'blue',t:['Missing','a piece?'],s:'Check a used set before you buy',who:['jungle']},
 {id:'6_82_pieces_1',t:['82 pieces.','All redrawn.'],s:'Swipe to see them all',room:'castlehall',left:.2,who:['knight','pirate','diver']},
 {id:'5_guess_the_price_1',col:'green',t:['Guess','the price.'],s:'Galaxy Explorer 10497, sealed',vs:[['Retail','$100','text'],['Sells for','?','green']],note:'Answer on the next slide',who:['space']},
 {id:'4_new_year_cover',reel:1,t:['Happy','New Year'],s:'Free fireworks, Dec 31 to Jan 10',room:'observatory',left:.05,who:['cosy'],item:['item_fireworks',5]},
 {id:'3_sealed_or_displayed',col:'violet',t:['Sealed or','displayed?'],s:'Pick a side in the comments',who:['worker','plain']},
 {id:'2_two_sets_cover',reel:1,t:['Two sets','that move.'],s:'Earned, never bought',room:'shadowrealm',left:.1,who:['neon'],item:['item_arcade',5]},
];
const EXTRA=[
 {id:'5_guess_the_price_2',col:'green',t:['It sells','for $106.'],s:'Galaxy Explorer 10497, sealed',vs:[['Retail','$100','text'],['Sells for','$106','green']],note:'Average eBay sales, December 2026',who:['space']},
 {id:'template_new_this_month',col:'gold',t:['New this','month.'],s:'Sets worth knowing about',list:[['Set name','00000 · 0,000 pcs','$000'],['Set name','00000 · 0,000 pcs','$000'],['Set name','00000 · 0,000 pcs','$000']]},
 {id:'template_retiring_soon',col:'red',t:['Retiring','soon.'],s:'About to leave the shelves',list:[['Set name','00000 · 0,000 pcs','Mon 0000'],['Set name','00000 · 0,000 pcs','Mon 0000'],['Set name','00000 · 0,000 pcs','Mon 0000']]},
];
function versus(g,vs,y){const w=450,h=230;vs.forEach(([l,v,c],i)=>{const x=72+i*(w+36);g.fillStyle='#0F141A';g.beginPath();g.roundRect(x,y,w,h,32);g.fill();text(g,l,x+36,y+72,38,600,C.mute);text(g,v,x+36,y+180,100,800,C[c])})}
function cast(g,T,foot,s,cx,gap){const p=(i,x,f)=>person(g,W[T.who[i]],x,f,s,.55);if(T.who.length===3){p(1,cx,foot-60);p(0,cx-gap,foot);p(2,cx+gap,foot)}else if(T.who.length===2){p(0,cx-gap*.6,foot);p(1,cx+gap*.6,foot)}else p(0,cx,foot)}
// up: reel covers are 1920 tall; the grid shows the middle, so everything moves down.
function tile(g,T,up=0){const H=1350+up*2,ty=226+up,many=T.who?.length>1;
 if(T.from)return POSTS[T.from].draw(g);
 if(T.room){drawRoom(g,T.room,H,T.left);g.fillStyle=grad(g,up,680+up,'#0A0F16F5','#0A0F1600');g.fillRect(0,up,1080,H);if(up){g.fillStyle='#0A0F16F5';g.fillRect(0,0,1080,up)}
  lines(g,T.t,72,ty,132);text(g,T.s,72,ty+(T.t.length-1)*143+78,46,600,C.gold);if(T.item)item(g,T.item[0],800,1270+up,T.item[1],.95);return cast(g,T,1270+up,many?4:5,T.item?330:many?540:400,290)}
 const [bg,fg,sub]=BLOCK[T.col];g.fillStyle=bg;g.fillRect(0,0,1080,H);lines(g,T.t,72,ty,148,1.04,800,fg);text(g,T.s,72,ty+(T.t.length-1)*154+80,46,600,sub);
 if(T.vs){versus(g,T.vs,500);text(g,T.note,72,786,36,600,sub)}
 T.list?.forEach(([n,d,tag],i)=>{const y=500+i*216;g.fillStyle='#0F141A';g.beginPath();g.roundRect(72,y,936,192,32);g.fill();text(g,n,112,y+88,54,700);text(g,d,112,y+142,36,500,C.mute);text(g,tag,968,y+116,54,800,bg,'right')});
 if(T.list)text(g,'BrikStax',72,1262,58,800,fg);if(T.who)cast(g,T,T.vs?1600:many?1450:1440,many||T.vs?5:6,540,330)}
const HI=[['Start here',(g,r)=>mark(g,-.4*r,-.5*r,r,false)],['Outfits',(g,r)=>pix(g,'thumb_hat_neon',r*1.45)],['Rooms',(g,r)=>{const im=pic(room('glaciercave'));g.imageSmoothingQuality='high';g.drawImage(im,640,250,330,330,-1.05*r,-1.05*r,2.1*r,2.1*r)}],['Prices',(g,r)=>[[-.56,.34],[-.18,.64],[.2,1]].forEach(([x,h],i)=>{g.fillStyle=i===2?'#07210F':'#0F6B36';g.beginPath();g.roundRect(x*r,(.5-h)*r,.32*r,h*r,.06*r);g.fill()})],['Events',(g,r)=>{const im=pic(ROOT+'avatar_base/item_fireworks_f09.png');g.imageSmoothingEnabled=false;g.drawImage(im,6,4,46,46,-.85*r,-.85*r,1.7*r,1.7*r);g.imageSmoothingEnabled=true}]];
const HC=[C.panel,BLOCK.violet[0],C.panel,BLOCK.green[0],C.panel];
function pix(g,n,w){const im=pic(ROOT+'avatar_base/'+n+'.png'),k=w/im.width;g.imageSmoothingEnabled=false;g.drawImage(im,-w/2,-im.height*k/2,w,im.height*k);g.imageSmoothingEnabled=true}
function highlight(g,i,x,y,r){g.save();g.beginPath();g.arc(x,y,r,0,7);g.clip();g.fillStyle=HC[i];g.fillRect(x-r,y-r,2*r,2*r);g.translate(x,y);HI[i][1](g,r);g.restore()}
function profile(g,x,y,r){g.fillStyle=grad(g,y-r,y+r,'#2B3A50','#121922');g.beginPath();g.arc(x,y,r,0,7);g.fill();const h=1.06*r;mark(g,x-h*.397,y-h/2,h,false)}
function page(g){g.fillStyle='#000';g.fillRect(0,0,1080,2510);text(g,'brikstax',48,92,52,700);profile(g,170,272,122);
 [['9','posts'],['146','followers'],['51','following']].forEach(([a,b],i)=>{const x=440+i*225;text(g,a,x,262,50,700,C.text,'center');text(g,b,x,310,34,500,C.text,'center')});
 text(g,'BrikStax: Brick Set Tracker',48,462,38,700);["Know what you own. Know what it's worth.",'📱 Out now on iPhone','🤖 Android testers wanted, message me'].forEach((s,i)=>text(g,s,48,514+i*50,37,500));text(g,'🔗 Get BrikStax on the App Store',48,664,37,600,'#A9C4FF');
 ['Follow','Message'].forEach((s,i)=>{g.fillStyle=i?'#262626':'#4A5DF9';g.beginPath();g.roundRect(48+i*498,700,486,84,20);g.fill();text(g,s,48+i*498+243,754,36,600,C.text,'center')});
 HI.forEach(([n],i)=>{const x=128+i*206;g.strokeStyle='#3A3A3A';g.lineWidth=3;g.beginPath();g.arc(x,898,86,0,7);g.stroke();highlight(g,i,x,898,78);text(g,n,x,1028,30,500,C.text,'center')});
 TILES.forEach((T,i)=>{const c=document.createElement('canvas');c.width=1080;c.height=1350;tile(c.getContext('2d'),T);const x=(i%3)*361,y=1070+(i/3|0)*480,w=358;g.imageSmoothingQuality='high';g.drawImage(c,34,0,1012,1350,x,y,w,477);g.fillStyle='#fff';
  if(T.reel){g.beginPath();g.roundRect(x+w-52,y+16,36,36,9);g.fill();g.fillStyle='#000';g.beginPath();g.moveTo(x+w-39,y+25);g.lineTo(x+w-24,y+34);g.lineTo(x+w-39,y+43);g.fill()}
  if(T.pin){g.save();g.translate(x+w-34,y+34);g.rotate(.7);g.fillRect(-9,-18,18,20);g.fillRect(-14,2,28,5);g.fillRect(-2,7,4,14);g.restore()}})}
const tileNeed=(T)=>T.from?POSTS[T.from].need():[...(T.room?[load(room(T.room))]:[]),...dressed(...(T.who||[])),...(T.item?needArt(T.item[0]):[])];
const hiNeed=()=>[load(ROOT+'avatar_base/thumb_hat_neon.png'),load(room('glaciercave')),...needArt('item_fireworks')];
for(const T of [...TILES,...EXTRA])if(!T.from)POSTS['page_'+T.id]={w:1080,h:T.reel?1920:1350,need:()=>tileNeed(T),draw:(g)=>tile(g,T,T.reel?285:0)};
HI.forEach(([n],i)=>POSTS['page_highlight_'+n.toLowerCase().replace(' ','_')]={w:1080,h:1920,need:hiNeed,draw(g){g.fillStyle=HC[i];g.fillRect(0,0,1080,1920);highlight(g,i,540,960,330)}});
POSTS.page_profile_picture={w:1080,h:1080,need:()=>[],draw(g){g.fillStyle=grad(g,0,1080,'#2B3A50','#121922');g.fillRect(0,0,1080,1080);profile(g,540,540,540)}};
POSTS.page_preview={w:1080,h:2510,need:()=>[...TILES.flatMap(tileNeed),...hiNeed()],draw:page};
