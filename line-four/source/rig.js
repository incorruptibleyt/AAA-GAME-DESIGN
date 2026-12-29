// ---- drawing kit: every contour is jittered slightly on each held drawing, like hand-inked cels
let X,boilF=0,INK='#1d1224';
const W=1920,H=1080,PI=Math.PI,cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),mix=(a,b,k)=>a+(b-a)*k,ez=k=>{k=cl(k);return k*k*(3-2*k)};
const hsh=(a,b=0,c=0)=>{let h=Math.sin(a*127.1+b*311.7+c*74.7)*43758.5453;return h-Math.floor(h)};
const kf=(t,ks)=>{if(t<=ks[0][0])return ks[0][1];for(let i=1;i<ks.length;i++)if(t<ks[i][0])return mix(ks[i-1][1],ks[i][1],ez((t-ks[i-1][0])/(ks[i][0]-ks[i-1][0])));return ks[ks.length-1][1]};
let boilAmt=1.3;
function geo(d,seed=1){let n=0;return new Path2D(d.replace(/-?\d+(\.\d+)?/g,m=>(+m+(hsh(++n,boilF%3,seed)-.5)*2*boilAmt).toFixed(2)))}
function P(d,f,s=INK,w=6,seed=1){const p=geo(d,seed);if(f){X.fillStyle=f;X.fill(p)}if(s&&w){X.strokeStyle=s;X.lineWidth=w;X.lineCap=X.lineJoin='round';X.stroke(p)}return p}
function clipd(p,fn){X.save();X.clip(p);fn();X.restore()}
function E(x,y,a,b,f,s=INK,w=6,r=0){X.beginPath();X.ellipse(x,y,Math.max(.1,a),Math.max(.1,b),r,0,7);if(f){X.fillStyle=f;X.fill()}if(s&&w){X.strokeStyle=s;X.lineWidth=w;X.stroke()}}
function R(x,y,w,h,f,s=null,lw=6,r=0){X.beginPath();X.roundRect(x,y,w,h,r);if(f){X.fillStyle=f;X.fill()}if(s){X.strokeStyle=s;X.lineWidth=lw;X.lineJoin='round';X.stroke()}}
function at(x,y,s,r,fn){X.save();X.translate(x,y);X.rotate(r);X.scale(s,s);fn();X.restore()}
function T(s,x,y,size,font,f,al='center',st,sw){X.font=`${size}px ${font}`;X.textAlign=al;X.textBaseline='middle';if(st){X.strokeStyle=st;X.lineWidth=sw;X.lineJoin='round';X.strokeText(s,x,y)}X.fillStyle=f;X.fillText(s,x,y)}
function glow(x,y,r,c,a,m='screen'){X.save();X.globalCompositeOperation=m;X.globalAlpha=a;const g=X.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,c);g.addColorStop(1,m=='multiply'?'#fff':'#000');X.fillStyle=g;X.fillRect(x-r,y-r,2*r,2*r);X.restore()}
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
// ---- GIL. home: walrus moustache, comb-over, corduroy. cle: the Gil who took the job
function gilHead(o){const{turn=0,brow=0,sad=0,lid=.22,px=0,py=0,v=['_',0],smile=0,cle=0,bl=0}=o,fx=turn*36,sk=cle?'#eda673':'#e6a878',sk2=cle?'#d4824f':'#cf8a5e',hr=cle?'#8d3f1d':'#b5633a',hr2=cle?'#b8602f':'#d98d58';
  E(-104-fx*.55,14,24,36,sk2);E(106-fx*.55,14,24,36,sk2);
  const hp='M -92 -60 C -98 -172 98 -172 94 -60 C 98 0 118 60 106 118 C 94 176 -92 176 -104 118 C -118 60 -96 0 -92 -60 Z',p=P(hp,sk,INK,7);
  clipd(p,()=>{E(-70+fx*1.2,58,36,24,cle?'#f29a72':'#ef9a78',null,0);E(76+fx*1.2,58,34,24,cle?'#f29a72':'#ef9a78',null,0)});
  // eyes
  const L=Math.max(bl,lid);
  for(const s of[-1,1]){const far=Math.max(0,s*turn),x=s*43+fx*1.15-s*far*19,a=31*(1-.3*far);P(`M ${x-26} ${8} C ${x-12} ${22} ${x+12} ${22} ${x+26} ${8}`,null,sk2,5);eye(x,-26,a,33,px,py,L,cle?'#de935f':'#d99868');
    const by=-80-brow*20,i=s*20+fx*1.15,u=s*80+fx*1.1-s*far*24;P(`M ${i} ${by+12-sad*26} C ${mix(i,u,.4)} ${by-12-sad*4} ${mix(i,u,.8)} ${by-6+sad*8} ${u} ${by+14+sad*12}`,null,hr,cle?14:19)}
  // nose
  P(`M ${fx*1.4-8} -20 C ${fx*1.7-16} 6 ${fx*2-40} 14 ${fx*2-34} 36 C ${fx*2-28} 60 ${fx*2+28} 60 ${fx*2+34} 36 C ${fx*2+38} 16 ${fx*1.7+18} 8 ${fx*1.5+12} -14`,sk2,INK,6);
  if(!cle)E(fx*2-10,30,7,5,'#f2b898',null,0,-.5);
  mouth(fx*1.45,cle?98:110,cle?1.05:.92,v,smile,'#9a4a3a',cle);
  if(!cle){const m=v[0]!='_'?-VIS[v[0]][1]*v[1]*5:-smile*3,c=fx*1.55;P(`M ${c-78} ${98+m-smile*8} C ${c-72} ${62+m} ${c-24} ${50+m} ${c} ${64+m} C ${c+24} ${50+m} ${c+72} ${62+m} ${c+78} ${98+m-smile*8} C ${c+48} ${86+m} ${c+22} ${98+m} ${c} ${88+m} C ${c-22} ${98+m} ${c-48} ${86+m} ${c-78} ${98+m-smile*8} Z`,hr);
    for(const k of[-46,-24,24,46])P(`M ${c+k*.8} ${68+m} L ${c+k} ${86+m}`,null,hr2,4)}
  // hair
  if(cle){P(`M -100 -28 C -112 -150 -66 -196 14 -192 C 96 -190 116 -120 102 -30 C 94 -70 92 -100 66 -118 C 20 -140 -46 -138 -72 -112 C -92 -90 -90 -60 -100 -28 Z`,hr,INK,7);for(const k of[0,1,2])P(`M ${-66+k*22} ${-124-k*4} C ${-40+k*24} ${-172} ${20+k*18} ${-178} ${60+k*10} ${-138+k*12}`,null,hr2,5)}
  else{P('M -98 -20 C -128 -26 -124 -86 -98 -98 C -90 -70 -92 -46 -98 -20 Z',hr);P('M 100 -20 C 128 -30 124 -88 98 -98 C 90 -70 94 -46 100 -20 Z',hr);
    P(`M -104 -92 C -112 -168 -10 -204 64 -170 C 96 -154 112 -122 98 -94 C 78 -122 44 -132 2 -130 C -44 -130 -80 -116 -104 -92 Z`,hr,INK,7);for(const k of[0,1,2])P(`M ${-90+k*8} ${-108-k*14} C ${-50+k*10} ${-150-k*12} ${20+k*10} ${-158-k*8} ${76+k*3} ${-120-k*14}`,null,hr2,5);P(`M 40 -176 C 60 -206 84 -204 92 -192`,null,INK,6)}
}
function gil(o){const c=o.cle,co=c?'#e9e4ee':'#8a3b34',cd=c?'#cfc6dc':'#6e2b2b',b=(o.breath||0)*4,sk=c?'#eda673':'#e6a878';
  if(!o.only){
  P(`M -70 170 C -150 ${188+b} -236 ${204+b} -262 ${320+b} L -300 760 L 300 760 L 262 ${320+b} C 236 ${204+b} 150 ${188+b} 70 170 Z`,co,INK,7);
  if(!c)for(let i=-7;i<8;i++)P(`M ${i*34} ${230+Math.abs(i)*9} L ${i*38} 760`,null,cd,4);
  if(c){P('M -66 118 L -72 190 C -30 214 30 214 72 190 L 66 118 Z','#26202e');P('M -62 186 L -6 420 L 0 760 L 6 420 L 62 186 C 30 212 -30 212 -62 186 Z','#26202e')}
  else{P('M -52 120 L -56 190 L 56 190 L 52 120 Z','#cf8a5e');P('M -64 172 L 0 420 L 64 172 L 40 176 L 0 226 L -40 176 Z','#f4ead0');P('M -18 218 L 18 218 L 12 250 L 34 400 L 0 440 L -34 400 L -12 250 Z','#e0a02e');for(let i=0;i<4;i++)E((i%2?9:-9),276+i*36,7,7,'#8a3b34',null,0)}
  P(`M -74 170 L -104 220 L -76 244 L -92 268 L -8 440 C -30 340 -54 240 -56 176 Z`,cd,INK,6);P(`M 74 170 L 104 220 L 76 244 L 92 268 L 8 440 C 30 340 54 240 56 176 Z`,cd,INK,6);
  if(o.back)o.back();
  at(0,(o.bob||0),1,o.tilt||0,()=>gilHead(o));}
  for(const a of o.arms||[]){const s=a.s||1;limb(`M ${s*228} ${300+b} C ${a.ex} ${a.ey} ${a.ex} ${a.ey} ${a.x} ${a.y}`,86,co);if(a.prop)a.prop();P(`M ${a.x-34*Math.cos(a.r||0)} ${a.y-34*Math.sin(a.r||0)} L ${a.x+34*Math.cos(a.r||0)} ${a.y+34*Math.sin(a.r||0)}`,null,INK,30);P(`M ${a.x-34*Math.cos(a.r||0)} ${a.y-34*Math.sin(a.r||0)} L ${a.x+34*Math.cos(a.r||0)} ${a.y+34*Math.sin(a.r||0)}`,null,c?'#26202e':'#f4ead0',18);hand(a.x+28*Math.sin(a.r||0),a.y-28*Math.cos(a.r||0),a.r||0,1.05,a.pose,sk,a.flip||1)}
}
// ---- BEV: same nose, same ginger, opposite geometry
function bev(o){const{turn=0,brow=0,sad=0,lid=.34,px=0,py=0,v=['_',0],smile=-.2,tilt=0,bob=0,bl=0}=o,fx=turn*32,b=(o.breath||0)*3,sk='#eab08a',sk2='#d08f68',hr='#b5633a',hr2='#d98d58';
  P(`M -70 140 C -170 ${150+b} -214 ${186+b} -230 ${290+b} L -250 760 L 250 760 L 230 ${290+b} C 214 ${186+b} 170 ${150+b} 70 140 Z`,'#3f5a78',INK,7);
  for(let i=0;i<5;i++)P(`M -236 ${290+i*76} C -120 ${312+i*76} 120 ${312+i*76} 236 ${290+i*76}`,null,'#2f4460',6);
  const vest=P(`M -92 150 C -140 168 -150 200 -150 260 L -166 760 L -14 760 L -10 300 L -52 148 Z`,'#f0762e'),v2=P(`M 92 150 C 140 168 150 200 150 260 L 166 760 L 14 760 L 10 300 L 52 148 Z`,'#f0762e');
  clipd(vest,()=>R(-200,400,400,40,'#e9efc9'));clipd(v2,()=>R(-200,400,400,40,'#e9efc9'));
  P('M -62 128 C -70 168 -40 196 0 196 C 40 196 70 168 62 128 Z','#2f4460');
  P('M -44 190 L -6 330 M 44 190 L 6 330',null,'#e8d9a0',7);R(-32,326,64,80,'#f7f1de',INK,5,6);R(-20,340,40,30,'#e6a878');
  at(0,bob,1,tilt,()=>{
    E(0,-152,46,40,hr,INK,7);P('M -26 -168 C -10 -150 14 -146 30 -160',null,hr2,5);P('M -70 -176 L 62 -138',null,INK,17);P('M -70 -176 L 62 -138',null,'#f2c230',9);P('M 62 -138 L 74 -134',null,'#f0a08c',10);
    E(-100-fx*.5,10,18,28,sk2);E(100-fx*.5,10,18,28,sk2);
    const p=P('M -92 -80 C -92 -124 92 -124 92 -80 L 98 52 C 98 112 44 130 0 130 C -44 130 -98 112 -98 52 Z',sk,INK,7);
    clipd(p,()=>{for(const[x,y]of[[-66,44],[-52,56],[-78,60],[62,44],[76,56],[54,60]])E(x+fx,y,4,4,'#c67a52',null,0)});
    P(`M -98 -34 C -112 -132 -40 -142 0 -140 C 40 -142 112 -132 98 -34 C 90 -72 74 -96 ${20+fx} -98 C ${-40+fx} -98 -84 -80 -98 -34 Z`,hr,INK,7);
    for(const s of[-1,1]){const x=s*46+fx*1.15;eye(x,-14,27,26,px,py,Math.max(bl,lid),'#d99868',.04);const by=-62-brow*16,i=s*18+fx*1.15,u=s*76+fx*1.1;P(`M ${i} ${by+14*(1-sad)-sad*8} L ${u} ${by-4+sad*14}`,null,hr,14)}
    const gx=fx*1.15;for(const s of[-1,1]){X.beginPath();X.roundRect(gx+s*46-40,-50,80,70,20);X.fillStyle='rgba(190,235,240,.16)';X.fill();X.strokeStyle='#2a1830';X.lineWidth=10;X.stroke();P(`M ${gx+s*46-22} ${-34} L ${gx+s*46-6} ${-40}`,null,'rgba(255,255,255,.75)',6)}
    P(`M ${gx-7} -20 L ${gx+7} -20`,null,'#2a1830',10);
    P(`M ${fx*1.6-8} 2 C ${fx*2-34} 14 ${fx*2-30} 48 ${fx*2} 48 C ${fx*2+30} 48 ${fx*2+34} 14 ${fx*1.6+10} 2`,sk2,INK,6);
    mouth(fx*1.45,84,.8,v,smile,'#a8504a')});
  for(const a of o.arms||[]){const s=a.s||1;limb(`M ${s*200} ${270+b} C ${a.ex} ${a.ey} ${a.ex} ${a.ey} ${a.x} ${a.y}`,78,'#3f5a78');if(a.prop)a.prop();hand(a.x+20*Math.sin(a.r||0),a.y-20*Math.cos(a.r||0),a.r||0,.92,a.pose,sk,a.flip||1);if(a.over)a.over()}
}
