// ---- drawing kit: every contour is jittered slightly on each held drawing, like hand-inked cels
let X,boilF=0,INK='#2a1420';
const W=1920,H=1080,PI=Math.PI,cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),mix=(a,b,k)=>a+(b-a)*k,ez=k=>{k=cl(k);return k*k*(3-2*k)};
const hsh=(a,b=0,c=0)=>{let h=Math.sin(a*127.1+b*311.7+c*74.7)*43758.5453;return h-Math.floor(h)};
const kf=(t,ks)=>{if(t<=ks[0][0])return ks[0][1];for(let i=1;i<ks.length;i++)if(t<ks[i][0])return mix(ks[i-1][1],ks[i][1],ez((t-ks[i-1][0])/(ks[i][0]-ks[i-1][0])));return ks[ks.length-1][1]};
let boilAmt=.55;
function geo(d,seed=1){let n=0;return new Path2D(d.replace(/-?\d+(\.\d+)?(e[-+]?\d+)?/g,m=>(+m+(hsh(++n,boilF%3,seed)-.5)*2*boilAmt).toFixed(2)))}
function P(d,f,s=INK,w=6,seed=1){const p=geo(d,seed);if(f){X.fillStyle=f;X.fill(p)}if(s&&w){X.strokeStyle=s;X.lineWidth=w;X.lineCap=X.lineJoin='round';X.stroke(p)}return p}
function clipd(p,fn){X.save();X.clip(p);fn();X.restore()}
function E(x,y,a,b,f,s=INK,w=6,r=0){X.beginPath();X.ellipse(x,y,Math.max(.1,a),Math.max(.1,b),r,0,7);if(f){X.fillStyle=f;X.fill()}if(s&&w){X.strokeStyle=s;X.lineWidth=w;X.stroke()}}
function R(x,y,w,h,f,s=null,lw=6,r=0){X.beginPath();X.roundRect(x,y,w,h,r);if(f){X.fillStyle=f;X.fill()}if(s){X.strokeStyle=s;X.lineWidth=lw;X.lineJoin='round';X.stroke()}}
function at(x,y,s,r,fn){X.save();X.translate(x,y);X.rotate(r);X.scale(s,s);fn();X.restore()}
function T(s,x,y,size,font,f,al='center',st,sw){X.font=`${size}px ${font}`;X.textAlign=al;X.textBaseline='middle';if(st){X.strokeStyle=st;X.lineWidth=sw;X.lineJoin='round';X.strokeText(s,x,y)}X.fillStyle=f;X.fillText(s,x,y)}
function glow(x,y,r,c,a,m='screen'){X.save();X.globalCompositeOperation=m;X.globalAlpha=Math.min(1,a*.8);const g=X.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,c);for(const[p,k]of[[.25,.58],[.5,.26],[.75,.075]])g.addColorStop(p,`rgb(${hex(c).map(v=>Math.round(v*k))})`);g.addColorStop(1,'#000');X.fillStyle=g;X.fillRect(x-r,y-r,2*r,2*r);X.restore()}
function lin(x0,y0,x1,y1,...c){const g=X.createLinearGradient(x0,y0,x1,y1);c.forEach((k,i)=>g.addColorStop(i/(c.length-1),k));return g}
// draw fn on its own layer, then add hard-edged shade on one side and a coloured rim on the other
const pool=[];let depth=0;
let castOn=1;
function lit(fn,{shade='#241a4d',sa=.42,sx=-26,sy=-12,rim=null,ra=.8,rx=9,ry=5,tint=null,ta=0,key='#ffcf8a',ka=.20,cast=0}={}){
  const get=()=>{const c=pool[depth]||(pool[depth]=new OffscreenCanvas(W,H));depth++;const g=c.getContext('2d');g.setTransform(1,0,0,1,0,0);g.globalAlpha=1;g.filter='none';g.globalCompositeOperation='source-over';g.clearRect(0,0,W,H);return g};
  LQ=sx<0?1:-1;const M=X.getTransform(),out=X,g=get();g.setTransform(M);X=g;fn();const k=Math.hypot(M.a,M.b);
  const side=(c,a,dx,dy,bl)=>{const e=get();e.fillStyle=c;e.fillRect(0,0,W,H);e.globalCompositeOperation='destination-out';e.drawImage(g.canvas,dx*k,dy*k);e.globalCompositeOperation='source-over';const ph=Math.ceil(Math.abs(dy*k))+1,pw=Math.ceil(Math.abs(dx*k))+1;e.clearRect(0,H-ph,W,ph);e.clearRect(0,0,pw,H);e.clearRect(W-pw,0,pw,H);g.setTransform(1,0,0,1,0,0);g.globalCompositeOperation='source-atop';g.globalAlpha=a;if(bl*k>.7)g.filter=`blur(${(bl*k).toFixed(1)}px)`;g.drawImage(e.canvas,0,0);g.filter='none';depth--};
  if(k>.3){g.setTransform(M);g.globalCompositeOperation='source-atop';const d=Math.sign(sx)||-1,q=g.createLinearGradient(d*250,-150,-d*250,330);q.addColorStop(0,key+'00');q.addColorStop(0,key);q.addColorStop(.42,key+'00');g.globalAlpha=ka*1.1;g.fillStyle=q;g.fillRect(-1400,-900,2800,2600)}
  side(shade,sa*.72,sx*1.15,sy*.8,3.2);if(rim){const l=Math.hypot(rx,ry)||1,q=7.5*k,ux=rx/l*q,uy=ry/l*q,e=get();e.fillStyle=rim;e.fillRect(0,0,W,H);e.globalCompositeOperation='destination-in';e.drawImage(g.canvas,ux,uy);e.drawImage(g.canvas,0,0);e.globalCompositeOperation='destination-out';e.drawImage(g.canvas,ux+rx*k,uy+ry*k);e.globalCompositeOperation='source-over';const ph=Math.ceil(Math.abs(uy+ry*k))+2,pw=Math.ceil(Math.abs(ux+rx*k))+2;e.clearRect(0,H-ph,W,ph);e.clearRect(0,0,pw,H);e.clearRect(W-pw,0,pw,H);g.setTransform(1,0,0,1,0,0);g.globalCompositeOperation='overlay';g.globalAlpha=Math.min(1,ra*1.1);g.filter=`blur(${Math.max(.4,.6*k).toFixed(1)}px)`;g.drawImage(e.canvas,0,0);g.filter='none';depth--}
  if(tint){g.setTransform(1,0,0,1,0,0);g.globalCompositeOperation='source-atop';g.globalAlpha=ta;g.fillStyle=tint;g.fillRect(0,0,W,H)}
  X=out;X.save();X.setTransform(1,0,0,1,0,0);
  if(cast&&k>.3&&castOn){const e=get();e.drawImage(g.canvas,0,0);e.globalCompositeOperation='source-in';e.fillStyle='#04101a';e.fillRect(0,0,W,H);X.globalAlpha=cast;X.filter=`blur(${(17*k).toFixed(1)}px)`;X.drawImage(e.canvas,-Math.sign(sx)*62*k,26*k);X.filter='none';X.globalAlpha=1;depth--}
  X.drawImage(g.canvas,0,0);X.restore();depth--;
}
// ---- cloth: small tiles, laid over the flat colour
const TX={};function cloth(kind){if(!TX[kind]){const c=new OffscreenCanvas(64,64),g=c.getContext('2d');g.lineCap='round';
  if(kind=='cord')for(let i=0;i<8;i++){const q=g.createLinearGradient(i*8,0,i*8+8,0);q.addColorStop(0,'rgba(20,0,10,.55)');q.addColorStop(.45,'rgba(255,210,180,.34)');q.addColorStop(1,'rgba(20,0,10,.40)');g.fillStyle=q;g.fillRect(i*8,0,8,64);for(let j=0;j<22;j++){g.fillStyle=`rgba(${hsh(i,j)>.5?'255,220,190':'20,0,10'},.13)`;g.fillRect(i*8+hsh(i,j,1)*7,hsh(i,j,2)*64,2,4)}}
  if(kind=='knit')for(let y=0;y<8;y++)for(let x=0;x<8;x++){g.lineWidth=2.6;g.strokeStyle='rgba(255,255,255,.30)';g.beginPath();g.moveTo(x*8+1,y*8);g.quadraticCurveTo(x*8+2,y*8+5,x*8+4,y*8+7);g.quadraticCurveTo(x*8+6,y*8+5,x*8+7,y*8);g.stroke();g.lineWidth=1.4;g.strokeStyle='rgba(0,20,30,.45)';g.beginPath();g.moveTo(x*8+4,y*8);g.lineTo(x*8+4,y*8+5);g.moveTo(x*8,y*8+1);g.lineTo(x*8,y*8+7);g.stroke()}
  if(kind=='weave')for(let y=0;y<16;y++)for(let x=0;x<16;x++){g.fillStyle=(x+y)%2?'rgba(255,255,255,.13)':'rgba(20,16,60,.13)';g.fillRect(x*4,y*4,4,4)}
  TX[kind]=c}return X.createPattern(TX[kind],'repeat')}
function dress(p,kind,a=.5){X.save();X.clip(p);X.globalAlpha=a;X.fillStyle=cloth(kind);X.fillRect(-420,60,840,860);X.restore()}
// ---- mouths
const VIS={_:[1,.0,0],M:[.82,.0,0],F:[.8,.2,1],A:[.95,1,1],E:[1.02,.62,1],I:[1.15,.42,1],O:[.62,.92,0],U:[.45,.55,0],L:[.9,.5,1],S:[1,.3,1]};
let wet=1; // the rain stops while she makes up her mind
function speak(name){const t=rtd,l=LINES[name];if(!l)return['_',0];let cur='_',en=0,w=0,W0=0,H0=0,T0=0;const R=.052;for(const v of l.v){if(t>=v[0]-.03&&t<v[1]-.03){cur=v[2];en=v[3]}const o=Math.min(t+.03+R,v[1])-Math.max(t+.03-R,v[0]);if(o>0){const q=VIS[v[2]];w+=o;W0+=q[0]*o;H0+=q[1]*(.42+.7*v[3])*o;T0+=q[2]*o}}const g=2*R-w;if(g>0){W0+=g;w+=g}return[cur,en,[W0/w,H0/w,T0/w>.45?1:0],H0/w]}
function mouth(x,y,s,V,smile=0,lip='#7a2f35',veneer=0){
  const[v,en]=V,q=V[2]||VIS[v],w=46*q[0]*(1+Math.max(0,smile)*.25),h=V[2]?46*V[3]*1.12:46*q[1]*(.45+.75*en),c=-smile*13;
  at(x,y,s,0,()=>{
    if(h<4){P(`M ${-w} ${c} C ${-w*.4} ${-c*.7+3} ${w*.4} ${-c*.7+3} ${w} ${c}`,null,INK,7);if(v=='M')P(`M ${-w*.5} 12 C -8 16 8 16 ${w*.5} 12`,null,lip,4);return}
    const p=geo(`M ${-w} ${c*.7} C ${-w*.6} ${-h*.5-4} ${w*.6} ${-h*.5-4} ${w} ${c*.7} C ${w*.9} ${h*1.05} ${-w*.9} ${h*1.05} ${-w} ${c*.7} Z`);
    X.lineWidth=17;X.strokeStyle=lip;X.globalAlpha=.55;X.stroke(p);X.globalAlpha=1;X.fillStyle=lin(0,-h*.5,0,h,'#1c0510','#5a1a2c');X.fill(p);
    clipd(p,()=>{E(v=='L'?0:4,h*(v=='L'?.35:.85),w*.62,h*.42+4,'#d1586a',null,0);if(q[2])R(-w,-h*.6-14,2*w,h*.34+(v=='F'||v=='S'||v=='I'?18:16),veneer?'#ffffff':'#f7ecd2');if((v=='S'||v=='I')&&!veneer)R(-w,h*.52,2*w,30,'#eadfc4')});
    X.strokeStyle=INK;X.lineWidth=6;X.stroke(p)})
}
function eye(x,y,a,b,px,py,lid,skin,low=0){const L=cl(lid);if(L>.93){E(x,y,a*.94,b*.8,skin,null,0);P(`M ${x-a} ${y+3} C ${x-a*.5} ${y+b*.62} ${x+a*.5} ${y+b*.62} ${x+a} ${y+3}`,null,INK,6.5);return}
  const p=geo(`M ${x-a} ${y} C ${x-a} ${y-b*1.3} ${x+a} ${y-b*1.3} ${x+a} ${y} C ${x+a} ${y+b*1.3} ${x-a} ${y+b*1.3} ${x-a} ${y} Z`);X.fillStyle=lin(0,y-b,0,y+b,'#d8d0c4','#fffaf0','#efe2d0');X.fill(p);
  clipd(p,()=>{const ix=x+px*a*.55,iy=y+py*b*.5;E(ix,iy,14.5,15.5,'#5a7f86','#24383f',3);E(ix,iy+4,10,8,'rgba(150,205,205,.55)',null,0);E(ix,iy,7.6,8.4,'#120a14',null,0);E(ix+4.5,iy-5.5,4,4.4,'#fff',null,0);E(ix-4.5,iy+5.5,1.9,1.9,'rgba(255,255,255,.75)',null,0);
    const ly=y-b+2*b*L;X.fillStyle=lin(0,ly,0,ly+20,'rgba(50,22,44,.55)','rgba(50,22,44,0)');X.fillRect(x-a-6,ly,2*a+12,20);
    X.fillStyle=lin(0,y-b-6,0,ly,'#b9744f',skin);X.beginPath();X.moveTo(x-a-8,y-b-12);X.lineTo(x+a+8,y-b-12);X.lineTo(x+a+8,ly+2);X.quadraticCurveTo(x,ly-5+L*12,x-a-8,ly+2);X.fill();X.strokeStyle=INK;X.lineWidth=6;X.beginPath();X.moveTo(x-a-8,ly+2);X.quadraticCurveTo(x,ly-5+L*12,x+a+8,ly+2);X.stroke();if(low){X.fillStyle=skin;X.beginPath();X.moveTo(x-a-6,y+b+30);X.lineTo(x-a-6,y+b-2*b*low+5);X.quadraticCurveTo(x,y+b-2*b*low-8,x+a+6,y+b-2*b*low+5);X.lineTo(x+a+6,y+b+30);X.fill()}});
  X.save();if(L>.55){X.beginPath();X.rect(x-a-20,y-b+2*b*L-2,2*a+40,3*b);X.clip()}X.strokeStyle=INK;X.lineWidth=4.5;X.stroke(p);X.restore()}
const blink=(t,s)=>{for(let k=0;k<37;k++){const b=k*2.9+hsh(k,s)*1.7+.6,u=t-b;if(u>=0&&u<.27)return u<.075?u/.075:u<.125?1:1-(u-.125)/.145}return 0};
const wob=(t,s,f=1)=>(Math.sin(t*f*1.13+s*3.1)+Math.sin(t*f*1.87+s*7.7)*.6+Math.sin(t*f*3.1+s*1.3)*.3)/1.9;
// ---- arms and hands: strokes twice, so the outline merges
function limb(p,w,f){for(const[lw,c]of[[w+11,INK],[w,f]]){X.strokeStyle=c;X.lineWidth=lw;X.lineCap='round';X.lineJoin='round';X.stroke(geo(p,3))}X.save();X.globalAlpha=.16;X.strokeStyle='#fff';X.lineWidth=w*.3;X.translate(-w*.17,-w*.13);X.stroke(geo(p,3));X.globalAlpha=.15;X.strokeStyle='#200a28';X.translate(w*.38,w*.3);X.lineWidth=w*.28;X.stroke(geo(p,3));X.restore()}
function hand(x,y,r,s,pose,skin,flip=1){at(x,y,s,r,()=>{X.scale(flip,1);
  const F={open:[[-26,-20,-44,-66],[-6,-28,-10,-84],[16,-26,24,-78],[34,-14,54,-54],[-34,10,-70,-4]],point:[[-14,-24,-18,-98],[8,-22,14,-34],[26,-14,32,-24],[-30,12,-52,2]],rest:[[-26,10,-40,38],[-8,16,-12,48],[12,16,14,48],[30,8,38,36]],fist:[[-20,-6,-22,-20],[-4,-10,-5,-27],[13,-8,12,-24],[25,0,26,-13],[-28,14,-44,-14]],hold:[[-30,-14,10,-26],[-32,4,14,-4],[-28,22,12,18]],relax:[[-24,-14,-34,-52],[-7,-22,-10,-68],[12,-20,15,-64],[28,-10,35,-44],[-34,12,-56,-12]],two:[[-14,-22,-28,-90],[10,-24,24,-90],[22,-8,10,6],[30,4,14,16],[-26,10,2,10]],pinch:[[-18,-10,-14,-36],[0,-14,1,-34],[16,-10,16,-27],[27,-2,28,-15],[-30,10,-40,-34]]}[pose];
  for(const pass of[0,1]){X.strokeStyle=X.fillStyle=pass?skin:INK;X.lineCap='round';for(const f of F){X.lineWidth=pass?21:32;X.beginPath();X.moveTo(f[0],f[1]);X.lineTo(f[2],f[3]);X.stroke()}X.beginPath();X.ellipse(0,8,pass?37:43,pass?34:40,0,0,7);X.fill()}
  X.save();X.beginPath();X.ellipse(0,8,36,33,0,0,7);X.clip();shade(16,26,42,'#a8553c',.42);shade(-12,-4,30,'#ffdcb8',.42);X.restore();if(['open','point','rest','relax','two'].includes(pose))F.forEach((f,i)=>{const l=Math.hypot(f[2]-f[0],f[3]-f[1])||1,ux=(f[2]-f[0])/l,uy=(f[3]-f[1])/l;X.globalAlpha=.6;E(f[2]+ux*2,f[3]+uy*2,5.6,7.4,'#ffdcc4','rgba(140,70,50,.7)',1.6,Math.atan2(uy,ux)+PI/2);X.globalAlpha=.38;X.strokeStyle='#8f4a34';X.lineWidth=2.4;X.beginPath();const mx=mix(f[0],f[2],.52),my=mix(f[1],f[3],.52);X.moveTo(mx-uy*7,my+ux*7);X.lineTo(mx+uy*7,my-ux*7);X.stroke();X.globalAlpha=1});
  if(pose=='fist'||pose=='pinch'){X.strokeStyle='#7a3c2c';X.globalAlpha=.75;X.lineWidth=4;for(let i=0;i<3;i++){const a=F[i],b=F[i+1],q=(a[2]+b[2])/2;X.beginPath();X.moveTo(q,(a[3]+b[3])/2-9);X.quadraticCurveTo(q+2,-14,q-1,-3);X.stroke()}X.beginPath();X.moveTo(-34,-6);X.quadraticCurveTo(-20,6,-16,18);X.stroke();X.globalAlpha=1}
  if(pose=='hold'||pose=='rest'){X.strokeStyle=INK;X.globalAlpha=.55;X.lineWidth=4;for(let i=0;i<F.length-1;i++){const a=F[i],b=F[i+1];X.beginPath();X.moveTo((a[0]+b[0])/2,(a[1]+b[1])/2);X.lineTo((a[2]+b[2])/2,(a[3]+b[3])/2-6);X.stroke()}X.globalAlpha=1}})}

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
  g.save();g.imageSmoothingQuality='high';g.globalCompositeOperation='screen';g.globalAlpha=(o.bloom??.42)*.42;g.drawImage(small,0,0,W,H);
  if(o.lo){g.globalCompositeOperation='soft-light';g.globalAlpha=(o.ga??.35)*.7;g.fillStyle=lin(0,0,0,H,o.hi||'#fff',o.lo);g.fillRect(0,0,W,H)}
  g.globalCompositeOperation='overlay';g.globalAlpha=.065;const k=boilF%4;g.drawImage(grain,-k*31,-k*17,W+130,H+80);g.restore();
  g.save();g.globalAlpha=(o.vig??.7)*.55;const v=g.createRadialGradient(W/2,H*.46,H*.4,W/2,H*.5,H*1.1);v.addColorStop(0,'rgba(8,4,20,0)');v.addColorStop(1,'#080414');g.fillStyle=v;g.fillRect(0,0,W,H);g.restore()}

// many strokes, softened once so they melt together like wet paint
function softly(w,h,r,fn){const c=new OffscreenCanvas(w,h),o=X;X=c.getContext('2d');X.lineCap=X.lineJoin='round';fn();X=o;X.save();X.filter=`blur(${r}px)`;X.drawImage(c,0,0);X.restore()}
