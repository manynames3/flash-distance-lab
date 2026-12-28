// Shared by the three labs. The sums at the top have no page in them, so test.mjs can run them in Node.

// ---- exposure, in stops. A = aperture (0 at f/1), T = shutter (0 at 1 s), iso = stops over ISO 100, p = flash power (0 = full) ----
const thirds=v=>Math.round(v*3)/3;
const SYNC=2+17/3; // 1/200 s, in shutter stops
// Bare flash at 4 ft: 1/16 power meters f/5.6 at ISO 100, as in the distance lab. No T in it: the flash is over before the shutter closes.
const flashStops=(p,A,iso)=>(p+4)+(5-A)+iso;
const roomStops=(room,A,T,iso)=>room+iso-A-T; // room is its EV at ISO 100
const litShare=T=>Math.min(1,2**(SYNC-T));    // share of the frame the flash reaches; above sync the second curtain covers the rest
const powerFor=(A,iso)=>thirds(A-9-iso);      // flash power that exposes her correctly

// ---- optics, in metres. A full-frame sensor cropped to the shape of the picture ----
const SW=.036,SH=SW*941/1672,COC=.00003;
const frameH=(f,d)=>SH*(d-f)/f;       // height of the picture, measured at her
const distFor=(f,h)=>f*(1+h/SH);      // where to stand for a frame h tall
const focalFor=(d,h)=>d/(1+h/SH);
function focus(f,N,d){const H=f*f/(N*COC)+f;return{near:d*(H-f)/(H+d-2*f),far:d>=H?Infinity:d*(H-f)/(H-d)}}
const blurAt=(f,N,d,z)=>f*f/(N*(d-f))*Math.abs(z-d)/z; // width of the blur disc on the sensor for something z away

// ---- wording ----
const PW={'-7':'1/128','-6':'1/64','-5':'1/32','-4':'1/16','-3':'1/8','-2':'1/4','-1':'1/2','0':'1/1'};
const FN=['1.4','1.6','1.8','2','2.2','2.5','2.8','3.2','3.5','4','4.5','5','5.6','6.3','7.1','8','9','10','11','13','14','16']; // third stops from f/1.4
const ev=v=>(Math.abs(v)<.05?'±0.0':(v>0?'+':'−')+Math.abs(v).toFixed(1))+' EV';
function power(p){p=thirds(p);let w=Math.floor(p+1e-6),t=Math.round((p-w)*3);return PW[w]+(t?` +${(t/3).toFixed(1)}`:'')}

// ---- page helpers ----
const $=id=>document.getElementById(id);
const drawTasks=T=>{$('tasks').innerHTML=T.map((t,i)=>`<li id="t${i}"><div class="box"></div><div><b>${t[0]}</b><span>${t[1]}</span></div></li>`).join('')};
const markTasks=(T,st,done)=>T.forEach((tk,i)=>{if(!done.includes(i)&&tk[2](st))done.push(i);$('t'+i).classList.toggle('done',done.includes(i))});

// The studio photo as linear light, with the cut-out mask that separates her from the wall
const dec=new Float32Array(256).map((_,i)=>{const c=i/255;return c<=.04045?c/12.92:((c+.055)/1.055)**2.4});
const ENC=new Uint8ClampedArray(4097).map((_,i)=>{const l=i/4096;return Math.round(255*(l<=.0031308?12.92*l:1.055*l**(1/2.4)-.055))});
function loadImg(src){return new Promise((ok,no)=>{const i=new Image();i.onload=()=>ok(i);i.onerror=no;i.src=src})}
async function loadPhoto(dir,W=1200,H=675){
  const[im,mk]=await Promise.all([loadImg(dir+'studio.jpg'),loadImg(dir+'subject-mask.png')]);
  const c=document.createElement('canvas');c.width=W;c.height=H;const g=c.getContext('2d',{willReadFrequently:true});
  g.drawImage(im,0,0,W,H);const a=g.getImageData(0,0,W,H).data;
  g.clearRect(0,0,W,H);g.drawImage(mk,0,0,W,H);const b=g.getImageData(0,0,W,H).data;
  const N=W*H,lin=new Float32Array(N*3),mask=new Float32Array(N);let maskN=0;
  for(let i=0;i<N;i++){lin[i*3]=dec[a[i*4]];lin[i*3+1]=dec[a[i*4+1]];lin[i*3+2]=dec[a[i*4+2]];mask[i]=b[i*4]/255;maskN+=mask[i]>.5}
  return{W,H,lin,mask,maskN}}
