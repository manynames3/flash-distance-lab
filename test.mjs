// Checks the sums in lab.js against known photographic values. Run: node test.mjs
import {readFileSync} from 'node:fs';import vm from 'node:vm';import assert from 'node:assert/strict';
const L=vm.runInNewContext(readFileSync(new URL('lab.js',import.meta.url),'utf8')+';({film,light,WHITE,readLink,flashStops,roomStops,litShare,powerFor,frameH,distFor,focalFor,focus,blurAt,power,ev,SW,FN})',{URLSearchParams});
const near=(a,b,t=1e-6)=>assert.ok(Math.abs(a-b)<=t,`${a} should be ${b}`);
// flash and room
near(L.flashStops(-2,5,0),0);near(L.flashStops(0,7,0),0);          // 1/4, f/5.6, ISO 100 is the reference
near(L.flashStops(-1,5,0),1);near(L.flashStops(-2,4,0),1);near(L.flashStops(-2,5,1),1);
near(L.roomStops(15,8,7,0),0);                                  // sunny 16: f/16 at 1/125 (2^7) in EV 15
near(L.roomStops(8,5,6,0)-L.roomStops(8,5,7,0),1);              // one stop slower, one stop more room
near(L.roomStops(5,2,6,3),0);near(L.roomStops(7,3,7,3),0);near(L.roomStops(9,3,23/3,5/3),0); // the no-flash settings the lab suggests for lamps, office and window
near(L.litShare(2+17/3),1);near(L.litShare(5),1);near(L.litShare(2+17/3+1),.5);
for(let A=1;A<=8;A+=1/3)for(let i=0;i<=5;i+=1/3)near(L.flashStops(L.powerFor(A,i),A,i),0,1e-9);
// framing goes there and back
for(const f of[.024,.05,.085,.2])for(const h of[.5,1.085,3]){const d=L.distFor(f,h);near(L.frameH(f,d),h,1e-9);near(L.focalFor(d,h),f,1e-9)}
// depth of field: 50 mm f/8 at 3 m is about 2.34 m to 4.19 m; focused at the hyperfocal distance it reaches infinity from half of it
{const{near:n,far}=L.focus(.05,8,3);near(n,2.337,.01);near(far,4.19,.02)}
{const H=.05**2/(8*.00003)+.05,q=L.focus(.05,8,H);assert.equal(q.far,Infinity);near(q.near,H/2,.001)}
// something at the edge of the sharp zone has a blur disc of exactly the allowed size
{const q=L.focus(.085,2.8,4);near(L.blurAt(.085,2.8,4,q.far),.00003,1e-7);near(L.blurAt(.085,2.8,4,q.near),.00003,1e-7)}
// real lenses reach the lens lab's blur goal, 2.8% of the frame at the gate 42 m behind her
for(const[f,N]of[[.2,2.8],[.135,2],[.085,1.4]]){const d=L.distFor(f,1.085);assert.ok(L.blurAt(f,N,d,d+42)/L.SW>=.028,`${f} f/${N}`)}
assert.equal(L.power(-4),'1/16');assert.equal(L.power(-3.667),'1/16 +0.3');assert.equal(L.ev(-1.96),'−2.0 EV');assert.equal(L.FN.length,22);
// highlights: the photo comes back unchanged at normal exposure; bright skin (.52) holds for over a stop before it is white
for(let y=0;y<=.99;y+=.01)near(L.film(L.light(y)),y,1e-9);
assert.ok(L.light(.52)*2<L.WHITE&&L.light(.52)*8>L.WHITE);
// links: a good one loads, a damaged or out-of-range one is ignored
{const r={d:[2,16],p:[-7,0]},read=h=>JSON.stringify(L.readLink(h,r));assert.equal(read('#d=8&p=-2.333'),'{"d":8,"p":-2.333}');
  for(const h of['','#','#t0','#d=8','#d=8&p=','#d=99&p=-2','#d=x&p=-2','#d=NaN&p=-2','#d=Infinity&p=0'])assert.equal(read(h),'null',h)}
console.log('ok');
