// ---- drawing kit: every contour is jittered slightly on each held drawing, like hand-inked cels
let X,boilF=0,INK='#2a1420';
const W=1920,H=1080,PI=Math.PI,cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),mix=(a,b,k)=>a+(b-a)*k,ez=k=>{k=cl(k);return k*k*(3-2*k)};
const hsh=(a,b=0,c=0)=>{let h=Math.sin(a*127.1+b*311.7+c*74.7)*43758.5453;return h-Math.floor(h)};
const kf=(t,ks)=>{if(t<=ks[0][0])return ks[0][1];for(let i=1;i<ks.length;i++)if(t<ks[i][0])return mix(ks[i-1][1],ks[i][1],ez((t-ks[i-1][0])/(ks[i][0]-ks[i-1][0])));return ks[ks.length-1][1]};
let boilAmt=1;
function geo(d,seed=1){let n=0;return new Path2D(d.replace(/-?\d+(\.\d+)?/g,m=>(+m+(hsh(++n,boilF%3,seed)-.5)*2*boilAmt).toFixed(2)))}
function P(d,f,s=INK,w=6,seed=1){const p=geo(d,seed);if(f){X.fillStyle=f;X.fill(p)}if(s&&w){X.strokeStyle=s;X.lineWidth=w;X.lineCap=X.lineJoin='round';X.stroke(p)}return p}
function clipd(p,fn){X.save();X.clip(p);fn();X.restore()}
function E(x,y,a,b,f,s=INK,w=6,r=0){X.beginPath();X.ellipse(x,y,Math.max(.1,a),Math.max(.1,b),r,0,7);if(f){X.fillStyle=f;X.fill()}if(s&&w){X.strokeStyle=s;X.lineWidth=w;X.stroke()}}
function R(x,y,w,h,f,s=null,lw=6,r=0){X.beginPath();X.roundRect(x,y,w,h,r);if(f){X.fillStyle=f;X.fill()}if(s){X.strokeStyle=s;X.lineWidth=lw;X.lineJoin='round';X.stroke()}}
function at(x,y,s,r,fn){X.save();X.translate(x,y);X.rotate(r);X.scale(s,s);fn();X.restore()}
function T(s,x,y,size,font,f,al='center',st,sw){X.font=`${size}px ${font}`;X.textAlign=al;X.textBaseline='middle';if(st){X.strokeStyle=st;X.lineWidth=sw;X.lineJoin='round';X.strokeText(s,x,y)}X.fillStyle=f;X.fillText(s,x,y)}
function glow(x,y,r,c,a,m='screen'){X.save();X.globalCompositeOperation=m;X.globalAlpha=Math.min(1,a*1.3);const g=X.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,c);for(const[p,k]of[[.25,.58],[.5,.26],[.75,.075]])g.addColorStop(p,`rgb(${hex(c).map(v=>Math.round(v*k))})`);g.addColorStop(1,'#000');X.fillStyle=g;X.fillRect(x-r,y-r,2*r,2*r);X.restore()}
function lin(x0,y0,x1,y1,...c){const g=X.createLinearGradient(x0,y0,x1,y1);c.forEach((k,i)=>g.addColorStop(i/(c.length-1),k));return g}
// draw fn on its own layer, then add hard-edged shade on one side and a coloured rim on the other
const pool=[];let depth=0;
function lit(fn,{shade='#241a4d',sa=.42,sx=-26,sy=-12,rim=null,ra=.8,rx=9,ry=5,tint=null,ta=0}={}){
  const get=()=>{const c=pool[depth]||(pool[depth]=new OffscreenCanvas(W,H));depth++;const g=c.getContext('2d');g.setTransform(1,0,0,1,0,0);g.globalAlpha=1;g.globalCompositeOperation='source-over';g.clearRect(0,0,W,H);return g};
  const M=X.getTransform(),out=X,g=get();g.setTransform(M);X=g;fn();
  const k=Math.hypot(M.a,M.b);
  const side=(c,a,dx,dy)=>{const e=get();e.fillStyle=c;e.fillRect(0,0,W,H);e.globalCompositeOperation='destination-out';e.drawImage(g.canvas,dx*k,dy*k);e.globalCompositeOperation='source-over';const ph=Math.ceil(Math.abs(dy*k))+1,pw=Math.ceil(Math.abs(dx*k))+1;e.clearRect(0,H-ph,W,ph);e.clearRect(0,0,pw,H);e.clearRect(W-pw,0,pw,H);g.setTransform(1,0,0,1,0,0);g.globalCompositeOperation='source-atop';g.globalAlpha=a;g.drawImage(e.canvas,0,0);depth--};
  side(shade,sa,sx,sy);if(rim)side(rim,ra,rx,ry);
  if(tint){g.setTransform(1,0,0,1,0,0);g.globalCompositeOperation='source-atop';g.globalAlpha=ta;g.fillStyle=tint;g.fillRect(0,0,W,H)}
  X=out;X.save();X.setTransform(1,0,0,1,0,0);X.drawImage(g.canvas,0,0);X.restore();depth--;
}
// ---- mouths
const VIS={_:[1,.0,0],M:[.82,.0,0],F:[.8,.2,1],A:[.95,1,1],E:[1.02,.62,1],I:[1.15,.42,1],O:[.62,.92,0],U:[.45,.55,0],L:[.9,.5,1],S:[1,.3,1]};
function speak(name,t){const l=LINES[name];if(!l)return['_',0];for(const v of l.v)if(t>=v[0]-.04&&t<v[1]-.04)return[v[2],v[3]];return['_',0]}
function mouth(x,y,s,[v,en],smile=0,lip='#7a2f35',veneer=0){
  const q=VIS[v],w=46*q[0]*(1+Math.max(0,smile)*.25),h=46*q[1]*(.45+.75*en),c=-smile*13;
  at(x,y,s,0,()=>{
    if(h<4){P(`M ${-w} ${c} C ${-w*.4} ${-c*.7+3} ${w*.4} ${-c*.7+3} ${w} ${c}`,null,INK,7);if(v=='M')P(`M ${-w*.5} 12 C -8 16 8 16 ${w*.5} 12`,null,lip,4);return}
    const p=geo(`M ${-w} ${c*.7} C ${-w*.6} ${-h*.5-4} ${w*.6} ${-h*.5-4} ${w} ${c*.7} C ${w*.9} ${h*1.05} ${-w*.9} ${h*1.05} ${-w} ${c*.7} Z`);
    X.fillStyle='#3f0f22';X.fill(p);
    clipd(p,()=>{E(v=='L'?0:4,h*(v=='L'?.35:.85),w*.62,h*.42+4,'#d1586a',null,0);if(q[2])R(-w,-h*.6-14,2*w,h*.34+(v=='F'||v=='S'||v=='I'?18:16),veneer?'#ffffff':'#f7ecd2');if((v=='S'||v=='I')&&!veneer)R(-w,h*.52,2*w,30,'#eadfc4')});
    X.strokeStyle=INK;X.lineWidth=6;X.stroke(p)})
}
function eye(x,y,a,b,px,py,lid,skin,low=0){if(lid>.9){E(x,y,a*.94,b*.8,skin,null,0);P(`M ${x-a} ${y+3} C ${x-a*.5} ${y+b*.62} ${x+a*.5} ${y+b*.62} ${x+a} ${y+3}`,null,INK,7);return}const p=geo(`M ${x-a} ${y} C ${x-a} ${y-b*1.3} ${x+a} ${y-b*1.3} ${x+a} ${y} C ${x+a} ${y+b*1.3} ${x-a} ${y+b*1.3} ${x-a} ${y} Z`);X.fillStyle='#fdf6e3';X.fill(p);
  clipd(p,()=>{E(x+px*a*.55,y+py*b*.5,9.5,11,INK,null,0);E(x+px*a*.55+3,y+py*b*.5-4,2.8,2.8,'#fff',null,0);R(x-a-6,y-b-10,2*a+12,2*b*lid+10,skin);X.strokeStyle=INK;X.lineWidth=5;X.beginPath();X.moveTo(x-a-4,y-b+2*b*lid);X.lineTo(x+a+4,y-b+2*b*lid);X.stroke();if(low)R(x-a-6,y+b-2*b*low,2*a+12,60,skin)});
  X.strokeStyle=INK;X.lineWidth=5.5;X.stroke(p)}
const blink=(t,s)=>{for(let k=0;k<30;k++){const b=k*2.9+hsh(k,s)*1.7+.6;if(t>=b&&t<b+.17)return 1}return 0};
// ---- arms and hands: strokes twice, so the outline merges
function limb(p,w,f){for(const[lw,c]of[[w+12,INK],[w,f]]){X.strokeStyle=c;X.lineWidth=lw;X.lineCap='round';X.lineJoin='round';X.stroke(geo(p,3))}}
function hand(x,y,r,s,pose,skin,flip=1){at(x,y,s,r,()=>{X.scale(flip,1);
  const F={open:[[-26,-20,-44,-66],[-6,-28,-10,-84],[16,-26,24,-78],[34,-14,54,-54],[-34,10,-70,-4]],point:[[-14,-24,-18,-98],[8,-22,14,-34],[26,-14,32,-24],[-30,12,-52,2]],rest:[[-26,10,-40,38],[-8,16,-12,48],[12,16,14,48],[30,8,38,36]],fist:[[-22,-12,-24,8],[-4,-16,-4,8],[14,-14,15,8],[28,-6,30,10]],hold:[[-30,-14,10,-26],[-32,4,14,-4],[-28,22,12,18]]}[pose];
  for(const pass of[0,1]){X.strokeStyle=X.fillStyle=pass?skin:INK;X.lineCap='round';for(const f of F){X.lineWidth=pass?21:32;X.beginPath();X.moveTo(f[0],f[1]);X.lineTo(f[2],f[3]);X.stroke()}X.beginPath();X.ellipse(0,8,pass?37:43,pass?34:40,0,0,7);X.fill()}
  if(pose=='fist'||pose=='hold'||pose=='rest'){X.strokeStyle=INK;X.globalAlpha=.55;X.lineWidth=4;for(let i=0;i<F.length-1;i++){const a=F[i],b=F[i+1];X.beginPath();X.moveTo((a[0]+b[0])/2,(a[1]+b[1])/2);X.lineTo((a[2]+b[2])/2,(a[3]+b[3])/2-6);X.stroke()}X.globalAlpha=1}})}

// ================= painting: cached canvases built from many layered strokes
const eb=k=>{k=cl(k);const c=1.9;return 1+(c+1)*Math.pow(k-1,3)+c*Math.pow(k-1,2)};
const ks=(t,a)=>{if(t<=a[0][0])return a[0][1];let v=a[0][1];for(let i=1;i<a.length;i++){const[t0,x,d=.32]=a[i];if(t>=t0)v=mix(v,x,eb((t-t0)/d))}return v}; // snap to pose with overshoot
const CA={};function cache(n,w,h,fn){if(!CA[n]){const c=new OffscreenCanvas(w,h),o=X;X=c.getContext('2d');X.lineCap=X.lineJoin='round';fn(w,h);X=o;CA[n]=c}return CA[n]}
function blurred(n,r){const k=n+'~'+r;if(!CA[k]){const s=CA[n],c=new OffscreenCanvas(s.width,s.height),g=c.getContext('2d');g.filter=`blur(${r}px)`;g.drawImage(s,0,0);g.filter='none';g.globalCompositeOperation='destination-over';g.drawImage(s,0,0);CA[k]=c}return CA[k]}
const hex=h=>[1,3,5].map(i=>parseInt(h.slice(i,i+2),16));
function strokes(x,y,w,h,n,cols,{len=90,wd=22,ang=0,va=.25,a=.16,seed=1,jit=18}={}){X.save();X.lineCap='round';for(let i=0;i<n;i++){const px=x+hsh(i,seed)*w,py=y+hsh(i,seed,1)*h,c=hex(cols[Math.floor(hsh(i,seed,2)*cols.length)]),j=(hsh(i,seed,3)-.5)*2*jit,an=ang+(hsh(i,seed,4)-.5)*2*va,l=len*(.4+hsh(i,seed,5));X.globalAlpha=a*(.4+hsh(i,seed,6));X.strokeStyle=`rgb(${c.map(v=>cl(Math.round(v+j),0,255))})`;X.lineWidth=wd*(.3+hsh(i,seed,7));X.beginPath();X.moveTo(px-l/2*Math.cos(an),py-l/2*Math.sin(an));X.quadraticCurveTo(px+(hsh(i,seed,8)-.5)*14,py+(hsh(i,seed,9)-.5)*14,px+l/2*Math.cos(an),py+l/2*Math.sin(an));X.stroke()}X.restore()}
// a painted object: flat base, strokes inside it, dark lower edge, light upper edge
function paint(d,base,cols,o={}){const p=new Path2D(d);X.fillStyle=base;X.fill(p);X.save();X.clip(p);const b=o.box||[0,0,1920,1080];strokes(b[0],b[1],b[2],b[3],o.n||140,cols,{len:o.len||80,wd:o.wd||18,ang:o.ang||0,va:o.va||.3,a:o.a||.2,seed:o.seed||3,jit:o.jit||12});X.restore();if(o.ink!==0){X.strokeStyle=o.ink||'rgba(18,8,24,.75)';X.lineWidth=o.lw||5;X.stroke(p)}return p}
const rect=(x,y,w,h)=>`M ${x} ${y} L ${x+w} ${y} L ${x+w} ${y+h} L ${x} ${y+h} Z`;
function shade(x,y,r,c,a){X.save();X.globalAlpha=a;const g=X.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,c);g.addColorStop(1,c+'00');X.fillStyle=g;X.fillRect(x-r,y-r,2*r,2*r);X.restore()}
let small,grain;
function post(o={}){const g=X;if(!small){small=new OffscreenCanvas(240,135);grain=new OffscreenCanvas(960,540);const h=grain.getContext('2d'),d=h.createImageData(960,540);for(let i=0;i<d.data.length;i+=4){const n=128+(Math.random()-.5)*70+(Math.random()-.5)*50;d.data[i]=d.data[i+1]=d.data[i+2]=n;d.data[i+3]=255}h.putImageData(d,0,0);h.globalAlpha=.5;h.lineWidth=1;for(let i=0;i<2600;i++){h.strokeStyle=hsh(i)>.5?'#fff':'#000';h.globalAlpha=.10;h.beginPath();const x=hsh(i,1)*960,y=hsh(i,2)*540,a=hsh(i,3)*6;h.moveTo(x,y);h.lineTo(x+Math.cos(a)*16,y+Math.sin(a)*16);h.stroke()}}
  g.setTransform(1,0,0,1,0,0);const s=small.getContext('2d');s.globalCompositeOperation='source-over';s.globalAlpha=1;s.filter='blur(3px)';s.drawImage(g.canvas,0,0,240,135);s.filter='none';s.globalCompositeOperation='multiply';s.drawImage(small,0,0);
  g.save();g.imageSmoothingQuality='high';g.globalCompositeOperation='screen';g.globalAlpha=o.bloom??.42;g.drawImage(small,0,0,W,H);
  if(o.lo){g.globalCompositeOperation='soft-light';g.globalAlpha=o.ga??.35;g.fillStyle=lin(0,0,0,H,o.hi||'#fff',o.lo);g.fillRect(0,0,W,H)}
  g.globalCompositeOperation='overlay';g.globalAlpha=.14;const k=boilF%4;g.drawImage(grain,-k*31,-k*17,W+130,H+80);g.restore();
  g.save();g.globalAlpha=o.vig??.7;const v=g.createRadialGradient(W/2,H*.46,H*.4,W/2,H*.5,H*1.1);v.addColorStop(0,'rgba(8,4,20,0)');v.addColorStop(1,'#080414');g.fillStyle=v;g.fillRect(0,0,W,H);g.restore()}
