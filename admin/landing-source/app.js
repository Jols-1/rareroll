const find = selector => document.querySelector(selector);
const canvas = find('.artwork');
const ctx = canvas.getContext('2d');
let seed = 821;
function random() { seed = (1664525 * seed + 1013904223) >>> 0; return seed / 4294967296; }
function rect(x,y,w,h,color){ctx.fillStyle=color;ctx.fillRect(x,y,w,h);}
rect(0,0,192,204,'#dbd9b6');
ctx.fillStyle='#f6e8bc';ctx.beginPath();ctx.arc(113,67,44,0,Math.PI*2);ctx.fill();
for(let layer=0;layer<4;layer++){
 for(let x=0;x<192;x+=2){
 const y=92+layer*22+Math.floor(13*Math.sin(x*.04+layer)+8*Math.sin(x*.08+layer*2));
 rect(x,y,2,204-y,['#b5bc97','#97a784','#758d70','#546e59'][layer]);
 }
}
for(let i=0;i<1900;i++){rect(Math.floor(random()*192),Math.floor(random()*204),1,1,random()>.5?'#fff4':'#293b2412');}
for(let x=32;x<159;x+=4){
 const distance=Math.abs(x-96)/65;
 const top=122+Math.floor(distance*distance*10+random()*3);
 const depth=Math.floor((1-distance)*(35+random()*18));
 rect(x,top,4,depth+4,['#635d43','#4c513c','#746548'][Math.floor(random()*3)]);
 rect(x,top-4,4,8,['#859351','#9da85d','#687f48'][Math.floor(random()*3)]);
}
rect(90,86,7,36,'#53643b');rect(94,91,4,29,'#788253');
function leaf(x,y,direction){
 const rows=[6,12,16,19,20,19,16,13,9,5];
 rows.forEach((width,i)=>{let start=x+direction*i*2;rect(direction>0?start:start-width,y+i*2,width,3,'#496944');rect(direction>0?start:start-width,y+i*2,width-3,2,i<5?'#acb46a':'#829653');});
}
leaf(64,69,1);leaf(124,65,-1);
for(let i=0;i<32;i++){const x=Math.floor(random()*185),y=Math.floor(random()*190);rect(x,y,1,3,'#f5edbf');rect(x-1,y+1,3,1,'#f5edbf');}
const art=canvas.toDataURL();
for(const selector of ['#detail']){const img=new Image();img.src=art;img.alt='Two-leaf sprout above a floating moss island';find(selector).append(img);}
const card=find('#featured'), stage=find('.stage'), dialog=find('dialog');
if(matchMedia('(hover:hover) and (prefers-reduced-motion:no-preference)').matches){
 stage.onpointermove=e=>{const r=stage.getBoundingClientRect();card.style.setProperty('--y',((e.clientX-r.left)/r.width*26-13)+'deg');card.style.setProperty('--x',(10-(e.clientY-r.top)/r.height*20)+'deg');};
 stage.onpointerleave=()=>card.removeAttribute('style');
}
card.onclick=()=>inspectStudy(0);
find('#close').onclick=()=>dialog.close();
dialog.onclick=e=>{if(e.target===dialog&&!e.target.matches(':hover'))dialog.close();};
find('#open').onclick=async function(){
 this.disabled=true;
 try{
 if(!matchMedia('(prefers-reduced-motion:reduce)').matches){
 await find('.wrapper').animate([{transform:'rotate(8deg)'},{transform:'rotate(-6deg) scale(1.06)'},{transform:'rotateY(180deg)',opacity:0}],{duration:600}).finished;
 }
 find('#result').textContent='You revealed Card 001 · Common';
 this.textContent='Open another preview ↗';inspectStudy(0); reconstruct();
 } finally {this.disabled=false;}
};
const observer=new IntersectionObserver(entries=>card.style.animationPlayState=entries[0].isIntersecting?'running':'paused');
observer.observe(stage);

const still = matchMedia('(prefers-reduced-motion: reduce)');
const sky = find('.sky');
const skyCtx = sky.getContext('2d');
const stars = Array.from({length:65},()=>({x:random(),y:random(),phase:random()*6.28}));
let frame=0, visible=false;
function paintSky(time){
 const w=sky.width,h=sky.height;
 skyCtx.clearRect(0,0,w,h);
 for(const s of stars){
 const t=still.matches?0:time*.00018;
 const x=s.x*w+Math.sin(t+s.phase)*8,y=((s.y+1-t*.027)%1+1)%1*h;
 skyCtx.globalAlpha=.4+.35*Math.sin(t*3+s.phase);
 skyCtx.fillStyle='#8e8147';skyCtx.fillRect(x-2,y,5,1);skyCtx.fillRect(x,y-2,1,5);
 }
 frame=visible&&!document.hidden&&!still.matches?requestAnimationFrame(paintSky):0;
}
function refreshSky(){cancelAnimationFrame(frame);if(visible&&!document.hidden)paintSky(0);}
new ResizeObserver(()=>{sky.width=Math.max(1,sky.clientWidth);sky.height=Math.max(1,sky.clientHeight);refreshSky();}).observe(sky);
new IntersectionObserver(([entry])=>{visible=entry.isIntersecting;refreshSky();}).observe(stage);
document.addEventListener('visibilitychange',refreshSky);still.addEventListener('change',refreshSky);
card.addEventListener('pointermove',e=>{const r=card.getBoundingClientRect();card.style.setProperty('--light',((e.clientX-r.left)/r.width*100)+'%');card.style.setProperty('--height',((e.clientY-r.top)/r.height*100)+'%');});
function reconstruct(){
 if(still.matches)return;
 const holder=find('#detail'), img=holder.querySelector('img');
 img.animate([{opacity:0},{opacity:0,offset:.5},{opacity:1}],600);
 const pixels=ctx.getImageData(0,0,192,204).data;
 const count=innerWidth<660?70:160;
 for(let i=0;i<count;i++){
 const x=Math.floor(random()*192),y=Math.floor(random()*204),p=(192*y+x)*4;
 const speck=document.createElement('i');
 speck.style.cssText='left:'+x/192*100+'%;top:'+y/204*100+'%;background:rgb('+[pixels[p],pixels[p+1],pixels[p+2]].join(',')+')';
 holder.append(speck);
 const a=speck.animate([{transform:'translate('+((random()-.5)*200)+'px,'+((random()-.5)*160)+'px) rotate(130deg) scale(.4)',opacity:0},{opacity:1,offset:.25},{transform:'translate(0,0) scale(1.3)',opacity:1},{opacity:0}],{duration:500+random()*230,easing:'ease-out'});
 a.onfinish=()=>speck.remove();
 }
}
// Refract the original pixel plate at the moving edge of a moonlit colour wash.
function setupLiquidReveal(){
 const toggle=find('.reveal-toggle');
 const {width,height}=canvas;
 const original=ctx.getImageData(0,0,width,height);
 const output=ctx.createImageData(width,height);
 const source=original.data, dest=output.data;
 let x=width/2,y=height/2,targetX=x,targetY=y,radius=0,targetRadius=0;
 let pinned=false,request=0,previous=0;
 function render(time){
  request=0;
  const dt=previous?Math.min(60,time-previous):16;
  previous=time;
  const ease=still.matches?1:1-Math.exp(-dt/70);
  x+=(targetX-x)*ease;y+=(targetY-y)*ease;
  radius+=(targetRadius-radius)*ease;
  dest.set(source);
  if(radius>.1){
   const extent=Math.ceil(radius*1.18+5);
   for(let py=Math.max(0,Math.floor(y-extent));py<Math.min(height,y+extent);py++){
    for(let px=Math.max(0,Math.floor(x-extent));px<Math.min(width,x+extent);px++){
     const dx=px-x,dy=py-y,angle=Math.atan2(dy,dx),distance=Math.hypot(dx,dy);
     const edge=radius*(1+.09*Math.sin(3*angle+x*.026)+.055*Math.cos(5*angle-y*.027))-distance;
     if(edge<=0)continue;
     const mix=Math.min(1,edge/4),rim=Math.max(0,1-Math.abs(edge-4)/5);
     const sx=Math.max(0,Math.min(width-1,Math.round(px+rim*4*Math.cos(angle))));
     const sy=Math.max(0,Math.min(height-1,Math.round(py+rim*4*Math.sin(angle))));
     const sample=(sy*width+sx)*4,i=(py*width+px)*4;
     for(let c=0;c<3;c++)dest[i+c]+=mix*(mothPixels[sample+c]+rim*55-dest[i+c]);    }
   }
  }
  ctx.putImageData(output,0,0);
  if(Math.max(Math.abs(targetX-x),Math.abs(targetY-y),Math.abs(targetRadius-radius))>.08)request=requestAnimationFrame(render);
  else previous=0;
 }
 function update(){if(!request)request=requestAnimationFrame(render);}
 canvas.addEventListener('pointermove',event=>{
  if(pinned||event.pointerType==='touch')return;
  targetX=event.offsetX*width/canvas.clientWidth;targetY=event.offsetY*height/canvas.clientHeight;
  targetRadius=43;update();
 });
 canvas.addEventListener('pointerleave',()=>{if(!pinned){targetRadius=0;update();}});
 toggle.onclick=()=>{
  pinned=!pinned;toggle.setAttribute('aria-pressed',String(pinned));
  targetX=width/2;targetY=height/2;targetRadius=pinned?180:0;update();
 };
}


function makeStudy(kind){
 const plate=document.createElement('canvas');plate.width=192;plate.height=204;
 const g=plate.getContext('2d');
 const box=(x,y,w,h,color)=>{g.fillStyle=color;g.fillRect(x,y,w,h);};
 const shape=(points,color)=>{g.fillStyle=color;g.beginPath();points.forEach(([x,y],i)=>i?g.lineTo(x,y):g.moveTo(x,y));g.closePath();g.fill();};
 const moth=kind==='moth';
 box(0,0,192,204,moth?'#253b43':'#643e37');
 for(let i=0;i<260;i++)box(random()*192,random()*204,1,1,'#e4d6ac77');
 g.strokeStyle='#d1ae7755';
 for(const radius of [51,57,78]){g.beginPath();g.arc(96,103,radius,0,Math.PI*2);g.stroke();}
 if(moth){
 for(const side of [-1,1]){
 g.save();g.translate(96,103);g.scale(side,1);
 shape([[0,0],[18,-29],[66,-49],[57,-15],[38,6],[54,39],[28,34],[14,62],[9,25]],'#bec9a9');
 shape([[4,0],[26,-21],[57,-40],[42,-12],[17,6]],'#708e83');
 shape([[8,10],[32,8],[46,32],[28,21],[16,41]],'#8caa97');
 g.fillStyle='#d8b773';g.beginPath();g.arc(34,-15,7,0,7);g.fill();box(32,-18,4,6,'#394c4a');
 shape([[0,-7],[3,-20],[13,-28],[6,-18]],'#dbc488');g.restore();
 }
 box(93,89,6,37,'#cbb17b');
 }else{
 shape([[94,167],[86,134],[72,112],[61,76],[74,99],[91,118],[97,83],[102,106],[125,76],[110,112],[103,144],[110,167]],'#c99b6e');
 for(let i=0;i<630;i++){const a=random()*Math.PI*2,r=Math.sqrt(random());box(94+Math.cos(a)*53*r,80+Math.sin(a)*35*r,4,5,['#ae5738','#d68749','#e9b86c','#914737'][i%4]);}
 shape([[66,168],[112,161],[134,172],[115,179],[76,176]],'#d1a372');
 }
 return plate;
}
const mothPlate=makeStudy('moth');
const mothPixels=mothPlate.getContext('2d').getImageData(0,0,192,204).data;
const studies=[
 {name:'Card 001',label:'Common',image:art},
 {name:'Lunar moth',label:'Artwork study',image:mothPlate.toDataURL()},
 {name:'Ember canopy',label:'Artwork study',image:makeStudy('tree').toDataURL()}
];
function inspectStudy(index){
 const s=studies[index], img=find('#detail img');
 img.src=s.image;img.alt=s.name;find('dialog h2').textContent=s.name;find('dialog p').textContent=s.label;dialog.showModal();
}
let selected=0;
const wheel=find('.wheel');
const slides=studies.map((s,i)=>{
 const b=document.createElement('button');b.className='slide';
 b.innerHTML='<small>RAREROLL　✦</small><img alt=""><strong></strong><small class="meta"></small>';
 b.querySelector('img').src=s.image;b.querySelector('strong').textContent=s.name;b.querySelector('.meta').textContent=s.label;
 b.onclick=()=>i===selected?inspectStudy(i):select(i);wheel.append(b);return b;
});
function select(index){
 selected=(index+slides.length)%slides.length;
 slides.forEach((b,i)=>{const offset=(i-selected+4)%3-1;b.style.setProperty('--slot',offset);b.dataset.active=String(!offset);b.setAttribute('aria-label',(offset?'Select ':'Inspect ')+studies[i].name);});
 find('#position').textContent=(selected+1)+' / 3　·　'+studies[selected].name;
}
find('#prev').onclick=()=>select(selected-1);find('#next').onclick=()=>select(selected+1);
find('#collection').onkeydown=e=>{if(['ArrowLeft','ArrowRight'].includes(e.key)){e.preventDefault();select(selected+(e.key==='ArrowRight'?1:-1));}};
select(0);setupLiquidReveal();
