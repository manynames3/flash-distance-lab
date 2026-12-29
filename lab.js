// Shared by the three labs. The sums at the top have no page in them, so test.mjs can run them in Node.

// ---- exposure, in stops. A = aperture (0 at f/1), T = shutter (0 at 1 s), iso = stops over ISO 100, p = flash power (0 = full) ----
const thirds=v=>Math.round(v*3)/3;
const SYNC=2+17/3; // 1/200 s, in shutter stops
// Bare flash at 4 ft: 1/16 power meters f/5.6 at ISO 100, as in the distance lab. No T in it: the flash is over before the shutter closes.
const flashStops=(p,A,iso)=>(p+2)+(5-A)+iso; // a speedlight in a small softbox at 4 ft: full power gives f/11 at ISO 100
const roomStops=(room,A,T,iso)=>room+iso-A-T; // room is its EV at ISO 100
const litShare=T=>Math.min(1,2**(SYNC-T));    // share of the frame the flash reaches; above sync the second curtain covers the rest
const powerFor=(A,iso)=>thirds(A-7-iso);      // flash power that exposes her correctly

// ---- optics, in metres. A full-frame sensor cropped to the shape of the picture ----
const SW=.036,SH=SW*941/1672,COC=.00003;
const frameH=(f,d)=>SH*(d-f)/f;       // height of the picture, measured at her
const distFor=(f,h)=>f*(1+h/SH);      // where to stand for a frame h tall
const focalFor=(d,h)=>d/(1+h/SH);
function focus(f,N,d){const H=f*f/(N*COC)+f;return{near:d*(H-f)/(H+d-2*f),far:d>=H?Infinity:d*(H-f)/(H-d)}}
const blurAt=(f,N,d,z)=>f*f/(N*(d-f))*Math.abs(z-d)/z; // width of the blur disc on the sensor for something z away

// ---- a camera's highlight curve: straight up to KNEE, then easing towards white, so skin holds for about a stop before it clips.
// The photo already has such a curve in it. light() takes it out, the exposure changes in real light, and film() puts it back. ----
const KNEE=.3;
const film=x=>x<KNEE?x:1-(1-KNEE)*Math.exp((KNEE-x)/(1-KNEE));
const light=y=>y<KNEE?y:KNEE-(1-KNEE)*Math.log((1-Math.min(y,.998))/(1-KNEE));
const WHITE=light(.985); // from here up it is as good as pure white

// ---- wording ----
const PW={'-7':'1/128','-6':'1/64','-5':'1/32','-4':'1/16','-3':'1/8','-2':'1/4','-1':'1/2','0':'1/1'};
const FN=['1.4','1.6','1.8','2','2.2','2.5','2.8','3.2','3.5','4','4.5','5','5.6','6.3','7.1','8','9','10','11','13','14','16']; // third stops from f/1.4
const ev=v=>(Math.abs(v)<.05?'±0.0':(v>0?'+':'−')+Math.abs(v).toFixed(1))+' EV';
function power(p){p=thirds(p);let w=Math.floor(p+1e-6),t=Math.round((p-w)*3);return PW[w]+(t?` +${(t/3).toFixed(1)}`:'')}

// ---- a setup in a link, after the '#'. People edit and cut links, so an incomplete or out-of-range one is ignored ----
function readLink(hash,range){
  const q=new URLSearchParams(hash.slice(1)),o={};
  for(const[k,[a,b]]of Object.entries(range)){const v=parseFloat(q.get(k));if(!(v>=a&&v<=b))return null;o[k]=v}
  return o}

// ---- page helpers ----
const $=id=>document.getElementById(id);
function takeLink(range){
  addEventListener('hashchange',()=>{if(readLink(location.hash,range))location.reload()}); // a link pasted into an open lab
  const o=readLink(location.hash,range);
  if(o)history.replaceState(null,'',location.pathname); // so a reload keeps later changes
  return o}
function shareButton(setup){
  const b=$('shareBtn');
  b.onclick=async()=>{
    const q=Object.entries(setup()).map(([k,v])=>[k,+(+v).toFixed(3)]),url=location.origin+location.pathname+'#'+new URLSearchParams(q);
    if(navigator.share&&matchMedia('(pointer:coarse)').matches)return navigator.share({title:document.title,url}).catch(()=>{});
    try{await navigator.clipboard.writeText(url);b.textContent=$('sr').textContent='Link copied';setTimeout(()=>{b.textContent='Share'},2000)}
    catch(e){prompt('Copy this link',url)}}}
// On phones the controls come straight after the photo. The meter is moved, not reordered in CSS, so the tab order matches.
function phoneOrder(){
  const m=matchMedia('(max-width:760px)'),a=document.querySelector('.lab>aside'),put=()=>a[m.matches?'append':'prepend'](a.querySelector('.meter'));
  m.addEventListener('change',put);put()}

// Practice: guess, try it on the set, then see why. T: {name,ask,a:[choices],r:right one,go:what to do,ok:solved?,why}.
// Returns the check that the page runs on every change; it adds to done, which the page saves.
function practice(T,key,done,up){
  let g={},fresh=-1;try{g=JSON.parse(localStorage.getItem(key))||{}}catch(e){}
  const box=$('tasks'),said=i=>T[i].a[g[i]],open=i=>$('t'+i).firstChild;
  box.innerHTML=T.map((t,i)=>`<li id="t${i}"><details name="practice"><summary><i class="box"></i><span>${t.name}<span class="sr"></span></span></summary><div></div></details></li>`).join('');
  const show=i=>{const t=T[i],fin=done.includes(i),mine=said(i);
    $('t'+i).classList.toggle('done',fin);$('t'+i).querySelector('.sr').textContent=fin?', done':'';
    open(i).lastChild.innerHTML=`<p>${t.ask}</p>`+(fin?`<p><b>${!mine?t.a[t.r]+'.':g[i]===t.r?`You said “${mine}”. Right.`:`You said “${mine}”. It is “${t.a[t.r]}”.`}</b> ${t.why}</p>`
      :mine?`<p><b>You said “${mine}”. Now find out.</b> ${t.go}</p><a class="jump" href="#controls">Go to the controls</a>`
      :`<div class="chips">${t.a.map((c,j)=>`<button data-i="${i}" data-j="${j}">${c}</button>`).join('')}</div>`)};
  // The open challenge is repeated under the photo, so it can be read from the controls.
  const goal=()=>{const i=T.findIndex((_,k)=>open(k).open),h=i<0?'':fresh===i?`<b>Solved.</b> <a href="#t${i}">See why</a>`:said(i)&&!done.includes(i)?`<b>Try it:</b> ${T[i].go}`:'';
    if($('goal').innerHTML!==h)$('goal').innerHTML=h};
  T.forEach((_,i)=>show(i));const first=T.findIndex((_,i)=>!done.includes(i));if(first>=0)open(first).open=true;goal();
  box.addEventListener('toggle',goal,true);
  box.onclick=e=>{const b=e.target.closest('button');if(!b)return;const i=+b.dataset.i;g[i]=+b.dataset.j;
    try{localStorage.setItem(key,JSON.stringify(g))}catch(e){}
    show(i);open(i).firstChild.focus({preventScroll:true});goal();up()};
  return st=>T.forEach((t,i)=>{if(done.includes(i)||!said(i)||!t.ok(st))return;done.push(i);fresh=i;show(i);T.forEach((_,k)=>{open(k).open=k===i});goal()})}

// The studio photo as scene light, with the cut-out mask that separates her from the wall
const dec=new Float32Array(256).map((_,i)=>{const c=i/255;return light(c<=.04045?c/12.92:((c+.055)/1.055)**2.4)});
const ENC=new Uint8ClampedArray(24577).map((_,i)=>{const l=film(i/4096);return Math.round(255*(l<=.0031308?12.92*l:1.055*l**(1/2.4)-.055))});
const enc=v=>ENC[v>=6?24576:(v*4096)|0];
function loadImg(src){return new Promise((ok,no)=>{const i=new Image();i.onload=()=>ok(i);i.onerror=no;i.src=src})}
async function loadPhoto(dir,W=1200,H=675){
  const[im,mk]=await Promise.all([loadImg(dir+'studio.jpg'),loadImg(dir+'subject-mask.png')]);
  const c=document.createElement('canvas');c.width=W;c.height=H;const g=c.getContext('2d',{willReadFrequently:true});
  g.drawImage(im,0,0,W,H);const a=g.getImageData(0,0,W,H).data;
  g.clearRect(0,0,W,H);g.drawImage(mk,0,0,W,H);const b=g.getImageData(0,0,W,H).data;
  const N=W*H,lin=new Float32Array(N*3),mask=new Float32Array(N);let maskN=0;
  for(let i=0;i<N;i++){lin[i*3]=dec[a[i*4]];lin[i*3+1]=dec[a[i*4+1]];lin[i*3+2]=dec[a[i*4+2]];mask[i]=b[i*4]/255;maskN+=mask[i]>.5}
  return{W,H,lin,mask,maskN}}
