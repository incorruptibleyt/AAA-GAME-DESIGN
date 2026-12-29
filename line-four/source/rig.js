// ================= GIL, all of him
const COST={
 home:{co:'#93403a',cd:'#6b2a2c',hi:'#b85a48',sh:'#f0e4c8',tie:'#e0a02e',st:1,hair:'comb'},
 cle:{co:'#dfe0f2',cd:'#aeb0d4',hi:'#ffffff',turtle:'#23213a',hair:'slick',ven:1},
 chef:{co:'#f4efe4',cd:'#c9c0ae',turtle:'#f4efe4',hat:'chef',st:1,hair:'comb'},
 cow:{co:'#a86a34',cd:'#7a4720',sh:'#c9d8d4',tie:'#b83a34',hat:'cow',st:1,hair:'slick'},
 astro:{co:'#e8edf0',cd:'#a9b8c4',turtle:'#e8edf0',hat:'astro',hair:'slick'},
 magic:{co:'#2c2540',cd:'#151022',sh:'#f0e4c8',tie:'#c23b4b',hat:'top',st:1,hair:'slick'},
 rock:{co:'#3a2a52',cd:'#20142f',turtle:'#d8b04a',hair:'long',st:0},
 mayor:{co:'#34507a',cd:'#22365a',sh:'#f0e4c8',tie:'#c23b3b',sash:1,st:1,hair:'slick'},
 capt:{co:'#2b4566',cd:'#1b2d48',sh:'#f0e4c8',tie:'#e0a02e',hat:'capt',beard:1,st:1,hair:'slick'},
 box:{co:'#c23b3b',cd:'#8a2430',turtle:'#e6a878',hair:'slick',band:1,st:0},
 nurse:{co:'#6fb0a8',cd:'#4b8a86',turtle:'#6fb0a8',hat:'scrub',st:1,hair:'comb'},
 clown:{co:'#e0a02e',cd:'#b5702a',sh:'#f0e4c8',tie:'#4a8ab0',hair:'clown',nose:'#e0302e',st:0}};
function strands(n,f,cols,w=2.4,a=.5){X.save();X.globalAlpha=a;X.lineCap='round';for(let i=0;i<n;i++){X.strokeStyle=cols[i%cols.length];X.lineWidth=w*(.6+hsh(i,401)*.8);X.beginPath();f(i/(n-1),i);X.stroke()}X.restore()}
function gilHead(o){const c=COST[o.k||'home'],{turn=0,brow=0,sad=0,px=0,py=0,v=['_',0],smile=0,bl=0}=o,open=v[3]??VIS[v[0]][1]*v[1],j=open*18,fx=turn*38,sq=smile>.5?(smile-.5)*.22:0,lid=Math.max(bl,o.lid??.2);
  const sk='#eab083',sd='#cf8a5e',hr='#b9623a',hd='#8f4428',hl='#e09a63';
  if(c.hair=='long')P('M -108 -60 C -190 40 -170 190 -150 250 L -70 230 L 70 230 L 150 250 C 172 190 188 40 108 -60 Z',hr);
  if(c.hair=='clown')for(const s of[-1,1])for(let i=0;i<4;i++)E(s*(104+i%2*26),-96+i*34,38,36,'#d8452e',INK,5);
  for(const s of[-1,1]){const x=s*104-fx*.6;E(x,14,23,35,sd,INK,5);P(`M ${x-s*2} -4 C ${x+s*12} 0 ${x+s*12} 22 ${x} 30`,null,'#a8643f',4)}
  const p=P(`M -92 -60 C -98 -174 98 -174 94 -60 C 98 0 ${116-sq*20} ${60+j*.4} ${104} ${118+j} C 92 ${178+j} -92 ${178+j} -102 ${118+j} C ${-116+sq*20} ${60+j*.4} -96 0 -92 -60 Z`,lin(-60,-160,60,180,'#f4bd8e',sk,'#dd9a6c'),INK,6);
  clipd(p,()=>{shade(-66+fx*1.2,60,58,'#e8705a',.5);shade(78+fx*1.2,60,56,'#e8705a',.5);shade(-36+fx*1.15,-22,58,'#a85a48',.34);shade(46+fx*1.15,-22,58,'#a85a48',.34);shade(fx*1.6+30,48,64,'#a4503c',.40);shade(-58+fx*1.2,28,34,'#ffe2c0',.55);shade(fx*1.2-14,-112,70,'#ffe0bc',.5);shade(0,176+j,112,'#a4553f',.55);shade(fx*1.4,146+j,24,'#ffd8b4',.5);shade(-108,40,52,'#a4553f',.35);shade(110,40,60,'#8f4438',.5);
    X.globalAlpha=.15+Math.max(0,brow)*.24;for(const k of[0,1,2])P(`M ${-50+fx*1.2+k*5} ${-118+k*13-brow*4} Q ${fx*1.2} ${-126+k*13-brow*7} ${52+fx*1.2-k*5} ${-118+k*13-brow*4}`,null,'#8f4a34',3.2);X.globalAlpha=1;
    X.globalAlpha=.32;for(const s of[-1,1])P(`M ${fx*1.7+s*36} 48 Q ${fx*1.5+s*70} ${72} ${fx*1.45+s*(74+smile*5)} ${108+j*.4}`,null,'#a8583e',4);X.globalAlpha=1;
    if(!c.nose&&!c.beard){X.fillStyle='rgba(96,52,50,.30)';for(let i=0;i<150;i++){const a=hsh(i,301)*PI,r=.55+hsh(i,302)*.5;X.fillRect(fx*1.1+Math.cos(a)*98*r,96+j*.8+Math.sin(a)*66*r,2.1,2.1)}}X.globalAlpha=.16;E(fx*1.3,122+j,84,48,'#8a5a50',null,0);X.globalAlpha=1;
    if(c.st||c.beard){X.globalAlpha=.25;E(fx*1.55,104,74,14,'#8a4030',null,0);X.globalAlpha=1}
    if(smile>.5)for(const s of[-1,1])P(`M ${s*92+fx*1.3} ${66} C ${s*104+fx*1.3} ${84} ${s*100+fx*1.3} ${104} ${s*88+fx*1.3} ${116}`,null,sd,5)});
  for(const s of[-1,1]){const far=Math.max(0,s*turn),x=s*43+fx*1.15-s*far*19,a=31*(1-.3*far);
    P(`M ${x-a*.8} ${10} C ${x-a*.4} ${24} ${x+a*.4} ${24} ${x+a*.8} ${10}`,null,sd,5);eye(x,-26,a,34*(1+(o.wide||0)*.16),px,py,lid,'#dd9a6c',sq*.9);
    if(lid<.9)P(`M ${x-a*.8} ${-62} C ${x-a*.4} ${-72} ${x+a*.4} ${-72} ${x+a*.8} ${-62}`,null,sd,4);
    const by=-82-brow*20,i=s*18+fx*1.15,u=s*82+fx*1.1-s*far*24,w=11;P(`M ${i} ${by+10-sad*26} C ${mix(i,u,.4)} ${by-14-sad*4} ${mix(i,u,.8)} ${by-8+sad*8} ${u} ${by+16+sad*13} C ${mix(i,u,.8)} ${by+10+sad*8} ${mix(i,u,.4)} ${by+w-sad*4} ${i} ${by+10+w*1.5-sad*26} Z`,hr,hd,5)}
  mouth(fx*1.45,(c.st?108:98)+j*.35,c.ven?1.08:.95,v,smile,'#9a4a3a',c.ven);
  P(`M ${fx*1.4-8} -22 C ${fx*1.7-16} 6 ${fx*2.1-42} 14 ${fx*2.1-35} 38 C ${fx*2.1-28} 62 ${fx*2.1+28} 62 ${fx*2.1+35} 38 C ${fx*2.1+39} 16 ${fx*1.7+18} 8 ${fx*1.5+12} -16`,c.nose||lin(0,-20,0,64,'#eaa678','#d07f58'),INK,5.5);shade(fx*2.1-10,28,20,'#fff0d8',.9);shade(fx*2.1+14,46,24,'#a84a38',.5);for(const s of[-1,1])E(fx*2.1+s*13,53,5.5,3.2,'rgba(90,30,30,.55)',null,0);
  if(c.beard)P(`M ${-100} 60 C -96 200 -40 ${220+j} 0 ${224+j} C 40 ${220+j} 100 200 104 60 C 84 96 66 104 ${fx+50} 100 C ${fx+40} ${150+j} ${fx-40} ${150+j} ${fx-50} 100 C -66 104 -84 96 -100 60 Z`,'#d9cfc0');
  if(c.st){const m=-open*7-smile*3,x=fx*1.6,w=80,q=c.beard?'#d9cfc0':hr;P(`M ${x-w} ${100+m-smile*9} C ${x-w+4} ${62+m} ${x-24} ${50+m} ${x} ${64+m} C ${x+24} ${50+m} ${x+w-4} ${62+m} ${x+w} ${100+m-smile*9} C ${x+50} ${90+m} ${x+22} ${103+m} ${x} ${92+m} C ${x-22} ${103+m} ${x-50} ${90+m} ${x-w} ${100+m-smile*9} Z`,q,INK,5.5);
    strands(30,(q,i)=>{const k=(q-.5)*140,e=Math.abs(k)/70;X.moveTo(x+k*.62,60+m+e*8+hsh(i,404)*4);X.quadraticCurveTo(x+k*.95,72+m+e*6,x+k*1.06,92+m+e*5-smile*7*e-hsh(i,405)*6)},c.beard?['#fff','#b5a894','#f0e8dc']:[hd,hl,'#d9824e',hd,'#f0b27a'],2.6,.62)}
  if(c.hair=='slick'||c.hair=='long'){P(`M -100 -28 C -112 -152 -66 -200 14 -196 C 98 -192 118 -120 102 -30 C 94 -70 92 -100 66 -118 C 20 -140 -46 -138 -72 -112 C -92 -90 -90 -60 -100 -28 Z`,hr);clipd(geo(`M -100 -28 C -112 -152 -66 -200 14 -196 C 98 -192 118 -120 102 -30 C 94 -70 92 -100 66 -118 C 20 -140 -46 -138 -72 -112 C -92 -90 -90 -60 -100 -28 Z`),()=>{strands(24,(q,i)=>{const z=(hsh(i,403)-.5)*8;X.moveTo(-90+q*70,-92-q*42+z);X.bezierCurveTo(-60+q*70,-176+q*8,10+q*50,-188+q*14,96-q*6,-92-q*4+z)},[hd,hl,'#d9824e',hd,'#ffd0a0'])});}
  else if(c.hair=='comb'){P('M -98 -16 C -130 -24 -126 -88 -98 -100 C -90 -70 -92 -46 -98 -16 Z',hr);P('M 100 -16 C 130 -28 126 -88 98 -100 C 90 -70 94 -46 100 -16 Z',hr);
    P(`M -104 -92 C -112 -170 -10 -208 64 -172 C 96 -156 112 -122 98 -94 C 78 -122 44 -132 2 -130 C -44 -130 -80 -116 -104 -92 Z`,hr);clipd(geo(`M -104 -92 C -112 -170 -10 -208 64 -172 C 96 -156 112 -122 98 -94 C 78 -122 44 -132 2 -130 C -44 -130 -80 -116 -104 -92 Z`),()=>{strands(26,(q,i)=>{const k=q*3.4,z=(hsh(i,402)-.5)*7;X.moveTo(-95+k*9,-100-k*14+z);X.bezierCurveTo(-50+k*10,-142-k*12+z,20+k*10,-150-k*9,82+k*1.5,-110-k*15+z)},[hd,hl,'#d9824e',hd,'#f0b27a'])});
    const b=(o.lag||0);P(`M 36 -178 C ${54+b*20} -214 ${78+b*50} -214 ${88+b*64} ${-196+Math.abs(b)*10}`,null,INK,7);P(`M 36 -178 C ${54+b*20} -214 ${78+b*50} -214 ${88+b*64} ${-196+Math.abs(b)*10}`,null,hr,3)}
  const h=c.hat;
  if(h=='chef'){P('M -90 -120 L -96 -190 C -170 -210 -140 -310 -70 -286 C -40 -340 50 -340 70 -286 C 140 -306 166 -212 96 -190 L 92 -120 Z','#fbf7ee');P('M -92 -140 C -40 -124 40 -124 92 -140',null,'#c9c0ae',6)}
  if(h=='cow'){P('M -80 -128 C -90 -260 -50 -270 0 -244 C 50 -270 94 -260 82 -128 Z','#8a5228');P('M -210 -150 C -130 -90 130 -90 212 -150 C 150 -128 90 -140 0 -140 C -90 -140 -150 -128 -210 -150 Z','#a86a34');P('M -82 -146 C -30 -132 30 -132 84 -146',null,'#3a1f14',12)}
  if(h=='top'){P('M -80 -140 L -92 -320 C -40 -336 40 -336 92 -320 L 82 -140 Z','#2c2540');P('M -84 -168 C -30 -156 30 -156 86 -168',null,'#c23b4b',18);P('M -140 -136 C -60 -110 60 -110 142 -136 C 80 -156 -80 -156 -140 -136 Z','#2c2540')}
  if(h=='capt'){P('M -118 -150 C -130 -240 130 -240 120 -150 C 60 -130 -60 -130 -118 -150 Z','#f0ece0');P('M -100 -132 C -40 -96 40 -96 102 -132 L 98 -156 C 40 -136 -40 -136 -98 -156 Z','#1b2d48');E(0,-172,16,16,'#e0a02e',INK,5)}
  if(h=='scrub')P('M -104 -84 C -118 -210 118 -210 104 -84 C 60 -110 -60 -110 -104 -84 Z','#4b8a86');
  if(h=='astro'){X.globalAlpha=.16;E(0,-6,186,204,'#bfe8ff',null,0);X.globalAlpha=1;E(0,-6,186,204,null,'#e8edf0',18);E(0,-6,196,214,null,INK,5);P('M -120 -120 C -90 -160 -60 -174 -30 -182',null,'rgba(255,255,255,.8)',12)}
  if(c.band)P('M -102 -92 C -40 -112 40 -112 102 -92',null,INK,30),P('M -102 -92 C -40 -112 40 -112 102 -92',null,'#f0e4c8',20)
}
function sleeve(s,sx,sy,ex,ey,x,y,c,w=88){limb(`M ${sx} ${sy} Q ${ex} ${ey} ${x} ${y}`,w,c.co);X.globalAlpha=.55;for(const k of[.42,.5,.58]){const a=(1-k)**2,b=2*k*(1-k),d=k*k,mx=a*sx+b*ex+d*x,my=a*sy+b*ey+d*y;P(`M ${mx-16} ${my-10} Q ${mx} ${my+6} ${mx+16} ${my-6}`,null,c.cd,4)}X.globalAlpha=1}
function arm(a,c,sk,b){const s=a.s||1,r=a.r||0,cs=Math.cos(r),sn=Math.sin(r);sleeve(s,s*222,302+b,a.ex,a.ey,a.x,a.y,c);if(a.prop)a.prop();for(const[w,k]of[[32,INK],[20,c.sh||c.turtle||'#f0e4c8']])P(`M ${a.x-32*cs} ${a.y-32*sn} L ${a.x+32*cs} ${a.y+32*sn}`,null,k,w);X.save();if(a.turn<1){X.translate(a.x,a.y);X.rotate(r);X.scale(1,a.turn);X.rotate(-r);X.translate(-a.x,-a.y)}hand(a.x+30*sn,a.y-30*cs,r,1.08,a.pose,sk,a.flip||1);X.restore()}
function alive(o,s){if(o.only)return o;const e=Math.floor(t*1.6+s*2.7);return{...o,tilt:(o.tilt||0)+.010*wob(t,s,.9),turn:(o.turn||0)+.035*wob(t,s+2,.7),lean:(o.lean||0)+.005*wob(t,s+4,.6),px:(o.px||0)+(hsh(e,s,1)-.5)*.09,py:(o.py||0)+(hsh(e,s,2)-.5)*.07,brow:(o.brow||0)+(o.v&&o.v[1]>.55?.16*o.v[1]:0)}}
function gil(o){o=alive(o,o.k?COST[o.k].co.length+o.k.length:1);const c=COST[o.k||'home'],b=(o.breath||0)*4,sk='#eab083';X.save();X.translate(0,640);X.rotate(o.lean||0);X.translate(0,-640);
  if(!o.only){
  const p=P(`M -66 168 C -150 ${186+b} -232 ${200+b} -258 ${318+b} L -300 860 L 300 860 L 258 ${318+b} C 232 ${200+b} 150 ${186+b} 66 168 Z`,lin(0,170,0,700,c.hi||c.co,c.co,c.cd),INK,6);
  if(o.k=='home'||!o.k)clipd(p,()=>{X.globalAlpha=.6;for(let i=-9;i<10;i++)P(`M ${i*30} ${220+Math.abs(i)*8} L ${i*35} 860`,null,c.cd,4);X.globalAlpha=1});
  dress(p,(!o.k||o.k=='home')?'cord':'weave',(!o.k||o.k=='home')?.5:.8);clipd(p,()=>{shade(-170,330,150,'#ffffff',.10);shade(190,560,260,'#1a0820',.42);shade(-60,620,220,'#1a0820',.25)});
  if(c.turtle){P('M -62 112 L -74 192 C -30 216 30 216 74 192 L 62 112 Z',c.turtle);P(`M -64 188 L -8 430 L 0 860 L 8 430 L 64 188 C 30 214 -30 214 -64 188 Z`,c.turtle)}
  else{P('M -50 116 L -56 192 L 56 192 L 50 116 Z','#c98058');P('M -64 174 L 0 430 L 64 174 L 40 178 L 0 230 L -40 178 Z',c.sh);const tw=(o.lag||0)*14;P(`M -17 220 L 17 220 L 11 250 L ${34+tw} 404 L ${tw} 446 L ${-34+tw} 404 L -11 250 Z`,c.tie);if(!o.k||o.k=='home')for(let i=0;i<4;i++)E((i%2?9:-9)+tw*i/4,278+i*36,6,6,'#93403a',null,0)}
  P(`M -72 170 L -106 222 L -78 246 L -96 272 L -8 452 C -30 344 -52 240 -54 178 Z`,c.co,INK,5.5);P(`M 72 170 L 106 222 L 78 246 L 96 272 L 8 452 C 30 344 52 240 54 178 Z`,c.co,INK,5.5);
  if(c.sash)P('M -170 206 L -120 192 L 180 760 L 100 800 Z','#e0b03e');
  X.save();X.beginPath();X.rect(-64,120,128,120);X.clip();shade(6,150,92,'#2a0a1c',.75);X.restore();
  const st=1+(o.sq||0);X.save();X.translate(0,150+(o.bob||0));X.rotate(o.tilt||0);X.scale(1/Math.sqrt(st),st);X.translate((o.hx||0),-150);gilHead(o);X.restore()}
  for(const a of o.arms||[])arm(a,c,sk,b);X.restore()}
function handset(x,y,r,c='#2c2836'){at(x,y,1,r,()=>{P('M -20 -96 C -56 -96 -58 -44 -26 -42 L -26 42 C -58 44 -56 96 -20 96 C 14 96 18 60 14 40 L 14 -40 C 18 -60 14 -96 -20 -96 Z',c,INK,5.5);P('M 4 -34 L 4 34',null,'rgba(255,255,255,.35)',5)})}
const onPhone=(c)=>[{s:1,ex:356,ey:420,x:152,y:124,r:-.15,pose:'hold',flip:-1,prop:()=>handset(132,56,.12,c)}];
// ================= BEV
function bev(o){o=alive(o,5);const{turn=0,brow=0,sad=0,px=0,py=0,v=['_',0],smile=-.2,bl=0,coat=1}=o,open=v[3]??VIS[v[0]][1]*v[1],j=open*14,fx=turn*34,b=(o.breath||0)*3,sk='#efb890',sd='#d08f68',hr='#b9623a',hd='#8f4428',hl='#e09a63',lid=Math.max(bl,o.lid??.3),C=coat?{co:'#f0b52c',cd:'#b9781c',hi:'#ffd65e'}:{co:'#4a8a86',cd:'#2f5f63',hi:'#66aaa2'};
  X.save();X.translate(0,640);X.rotate(o.lean||0);X.translate(0,-640);
  if(!o.only){
  if(coat)P(`M -120 170 C -150 70 -60 60 0 70 C 60 60 150 70 120 170 C 60 216 -60 216 -120 170 Z`,C.cd);
  const p=P(coat?`M -66 150 C -160 ${160+b} -218 ${190+b} -236 ${300+b} L -286 860 L 286 860 L 236 ${300+b} C 218 ${190+b} 160 ${160+b} 66 150 Z`:`M -60 146 C -140 ${160+b} -186 ${186+b} -204 ${290+b} L -218 860 L 218 860 L 204 ${290+b} C 186 ${186+b} 140 ${160+b} 60 146 Z`,lin(0,150,0,760,C.hi,C.co,C.cd),INK,6);
  clipd(p,()=>{if(coat){P('M -40 180 L -30 860 M 40 180 L 30 860',null,C.cd,6);X.fillStyle='#4a8a86';X.fill(new Path2D('M -40 170 L -30 860 L 30 860 L 40 170 Z'));P('M -40 170 L -30 860 M 40 170 L 30 860',null,INK,5);for(let i=0;i<4;i++){E(-62,300+i*96,9,9,C.cd,INK,3)}
      X.globalAlpha=.75;for(let i=0;i<34;i++){const x=(hsh(i,51)-.5)*460,y=190+hsh(i,52)*520;P(`M ${x} ${y} l 0 ${7+hsh(i,53)*12}`,null,'#fff3c4',4.5)}X.globalAlpha=1}
    else{X.globalAlpha=.5;for(let i=0;i<14;i++)P(`M -240 ${220+i*38} C -80 ${240+i*38} 80 ${240+i*38} 240 ${220+i*38}`,null,C.cd,4);X.globalAlpha=1}});
  P('M -56 128 C -64 170 -36 192 0 192 C 36 192 64 170 56 128 Z',coat?'#4a8a86':C.hi,INK,5.5);
  if(!coat){P('M -44 184 L -6 330 M 44 184 L 6 330',null,'#e8d9a0',6);R(-32,326,64,80,'#f7f1de',INK,4,6);R(-20,340,40,30,'#e6a878')}
  X.save();X.beginPath();X.rect(-70,110,140,100);X.clip();shade(4,132,80,'#1a1020',.75);X.restore();clipd(p,()=>{shade(180,560,260,'#1a0820',.40);if(coat){for(const[x,y,h]of[[-168,250,210],[-120,470,260],[128,240,250],[196,420,240]]){X.globalAlpha=.42;P(`M ${x} ${y} q ${-10+wob(t,x)*3} ${h*.5} ${6} ${h}`,null,'#fff8d8',9);X.globalAlpha=1}for(const[x,y]of[[-206,330],[214,300],[-92,300],[96,420]]){X.globalAlpha=.35;P(`M ${x} ${y} q 26 40 6 120`,null,'#8a5412',7);X.globalAlpha=1}}});if(!coat)dress(p,'knit',.62);
  const st=1+(o.sq||0);X.save();X.translate(0,140+(o.bob||0));X.rotate(o.tilt||0);X.scale(1/Math.sqrt(st),st);X.translate(o.hx||0,-140);
    const lg=(o.lag||0)*16;E(lg,-156,47,42,hr,INK,6);for(const k of[0,1,2])P(`M ${-34+lg+k*8} ${-150-k*14} C ${-14+lg} ${-138-k*16} ${18+lg} ${-138-k*16} ${36+lg-k*6} ${-152-k*13}`,null,k%2?hl:hd,4);
    for(const[w,q]of[[17,INK],[9,'#f2c230']])P(`M ${-70+lg} -180 L ${62+lg} -142`,null,q,w);P(`M ${62+lg} -142 L ${74+lg} -138`,null,'#f0a08c',9);
    for(const s of[-1,1])E(s*98-fx*.55,10,17,27,sd,INK,5);
    const h=P(`M -92 -80 C -92 -124 92 -124 92 -80 L 97 ${50+j*.5} C 97 ${112+j} 44 ${130+j} 0 ${130+j} C -44 ${130+j} -97 ${112+j} -97 ${50+j*.5} Z`,lin(-50,-130,50,140,'#f8c8a0',sk,'#dd9f76'),INK,6);
    clipd(h,()=>{shade(-60+fx,50,52,'#e8705a',.46);shade(66+fx,50,52,'#e8705a',.46);shade(-40+fx,-12,52,'#b0644e',.30);shade(50+fx,-12,52,'#b0644e',.30);shade(fx*1.6+26,40,52,'#b0583f',.36);shade(-52+fx,24,30,'#ffe8cc',.55);shade(fx-10,-78,60,'#ffe4c4',.45);shade(0,140+j,96,'#a85a44',.5);shade(fx*1.4,112+j,22,'#ffdcbc',.5);shade(98,30,54,'#94483c',.45);X.globalAlpha=.28;for(const s of[-1,1])P(`M ${fx*1.6+s*32} 44 Q ${fx*1.45+s*58} 60 ${fx*1.45+s*(56+smile*4)} ${84+j*.3}`,null,'#a8583e',3.4);X.globalAlpha=1;for(const[x,y]of[[-66,40],[-52,50],[-78,54],[-60,62],[62,40],[76,52],[54,54],[68,64]])E(x+fx,y,3.6,3.6,'#b86a48',null,0)});
    P(`M -98 -30 C -112 -132 -40 -144 0 -142 C 40 -144 112 -132 98 -30 C 90 -72 74 -96 ${22+fx} -98 C ${-38+fx} -98 -84 -80 -98 -30 Z`,hr);clipd(geo(`M -98 -30 C -112 -132 -40 -144 0 -142 C 40 -144 112 -132 98 -30 C 90 -72 74 -96 ${22+fx} -98 C ${-38+fx} -98 -84 -80 -98 -30 Z`),()=>{strands(26,(q,i)=>{const d=q<.5?-1:1,u=d<0?q*2:(q-.5)*2;X.moveTo(d*(92-u*8),-46-u*36);X.bezierCurveTo(d*(84-u*20),-92-u*22,d*(50-u*16),-124,d*(14-u*8)+fx*.3,-134+u*18)},[hd,hl,'#d9824e',hd,'#f0b27a'])});
    if(coat)P(`M ${-70+fx*.6} -90 C ${-82+fx*.6} -70 ${-80+fx*.6} -52 ${-86+fx*.6} -40 M ${64+fx*.6} -92 C ${76+fx*.6} -76 ${74+fx*.6} -62 ${82+fx*.6} -48`,null,hr,7);
    for(const s of[-1,1]){const far=Math.max(0,s*turn),x=s*46+fx*1.15-s*far*12;eye(x,-14,27*(1-.2*far),27*(1+(o.wide||0)*.16),px,py,lid,'#dd9f76',.04);const by=-64-brow*16,i=s*18+fx*1.15,u=s*78+fx*1.1-s*far*18;P(`M ${i} ${by+13*(1-sad)-sad*9} Q ${mix(i,u,.5)} ${by-8} ${u} ${by-2+sad*14}`,null,hd,15);P(`M ${i} ${by+13*(1-sad)-sad*9} Q ${mix(i,u,.5)} ${by-8} ${u} ${by-2+sad*14}`,null,hr,9)}
    for(const s of[-1,1]){const far=Math.max(0,s*turn),gx=fx*1.15+s*46-s*far*12,w=80*(1-.18*far);X.beginPath();X.roundRect(gx-w/2,-51,w,72,20);X.fillStyle='rgba(190,235,240,.14)';X.fill();X.strokeStyle='#2a1420';X.lineWidth=10;X.stroke();P(`M ${gx-22} -34 L ${gx-6} -41`,null,'rgba(255,255,255,.8)',6);if(coat){E(gx+16,2,4,5,'rgba(255,255,255,.75)',null,0);E(gx-14,8,3,4,'rgba(255,255,255,.6)',null,0)}}
    P(`M ${fx*1.15-7} -20 L ${fx*1.15+7} -20`,null,'#2a1420',10);
    mouth(fx*1.45,84+j*.35,.82,v,smile,'#a8504a');
    P(`M ${fx*1.6-8} 2 C ${fx*2-34} 14 ${fx*2-30} 48 ${fx*2} 48 C ${fx*2+30} 48 ${fx*2+34} 14 ${fx*1.6+10} 2`,lin(0,0,0,50,'#eaa678','#d58c64'),INK,5.5);shade(fx*2-8,22,17,'#fff0dc',.9);shade(fx*2+11,38,20,'#a84a38',.45);for(const s of[-1,1])E(fx*2+s*11,42,4.6,2.7,'rgba(90,30,30,.5)',null,0);X.restore()}
  for(const a of o.arms||[]){const s=a.s||1;limb(`M ${s*(coat?206:176)} ${282+b} Q ${a.ex} ${a.ey} ${a.x} ${a.y}`,coat?86:72,C.co);if(a.prop)a.prop();const r=a.r||0;P(`M ${a.x-32*Math.cos(r)} ${a.y-32*Math.sin(r)} L ${a.x+32*Math.cos(r)} ${a.y+32*Math.sin(r)}`,null,INK,24);P(`M ${a.x-32*Math.cos(r)} ${a.y-32*Math.sin(r)} L ${a.x+32*Math.cos(r)} ${a.y+32*Math.sin(r)}`,null,C.cd,13);hand(a.x+24*Math.sin(r),a.y-24*Math.cos(r),r,.95,a.pose,sk,a.flip||1);if(a.over)a.over()}X.restore()}
