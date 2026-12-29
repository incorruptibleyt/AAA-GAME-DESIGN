const SH='Shrikhand',BU='Bungee',PH='"Patrick Hand"';let t=0,td=0;
const during=(...n)=>{for(const k of n){const l=LINES[k];if(td>=l.t-.05&&td<l.end+.02)return k}return null};
const say=(...n)=>{const k=during(...n);return k?speak(k,td):['_',0]};
const nod=v=>v[1]*7*VIS[v[0]][1],br=(p=0)=>Math.sin(td*1.9+p),env=x=>{const i=Math.round(x*50);return((ENV[i-1]||0)+2*(ENV[i]||0)+(ENV[i+1]||0))/4},soft=x=>{let s=0;for(let k=-14;k<=14;k++)s+=ENV[Math.round(x*50)+k]||0;return s/29};
const vel=(f,d=.12)=>cl((f(td)-f(td-d))/d*.35,-1,1);
function cam(x,y,z,r,fn){X.save();X.translate(W/2,H/2);X.rotate(r||0);X.scale(z,z);X.translate(-x,-y);fn();X.restore()}
const fade=(a,c='0,0,0')=>{if(a<=0)return;X.setTransform(1,0,0,1,0,0);X.fillStyle=`rgba(${c},${cl(a)})`;X.fillRect(0,0,W,H)};
const TEAL=['#17474c','#1f5a5b','#123c44','#28696a','#1b4f58'],WOOD=['#8a4f2c','#9c5e35','#74401f','#a96b3e','#6a3820'],NIGHT=['#1a1a4a','#24245c','#15153c','#2f2c6a'];
// ================= BOOTH, painted
function boothArt(){return cache('booth',2600,1400,()=>{X.translate(340,160);
  X.fillStyle=lin(0,-160,0,1000,'#123840','#1f5a5a','#16424a');X.fillRect(-340,-160,2600,1400);strokes(-340,-160,2600,1300,1500,TEAL,{len:220,wd:40,ang:PI/2,va:.06,a:.2,seed:11});
  for(let i=-5;i<30;i++){X.globalAlpha=.55;X.fillStyle='#0c2a32';X.fillRect(i*78,-160,6,1200);X.globalAlpha=.16;X.fillStyle='#7cc7b8';X.fillRect(i*78+7,-160,4,1200);X.globalAlpha=1}
  // small wet window, left
  paint(rect(54,300,250,190),'#101a3c',NIGHT,{n:60,box:[54,300,250,190],ink:'#3a2014',lw:18});X.fillStyle='#3a2014';X.fillRect(174,300,10,190);paint(rect(36,488,286,22),'#8a4f2c',WOOD,{n:30,box:[36,488,286,22]});
  // shelf
  paint(rect(40,640,340,24),'#8a4f2c',WOOD,{n:40,box:[40,640,340,24]});for(const x of[80,330])paint(`M ${x} 664 L ${x+20} 664 L ${x} 700 Z`,'#6a3820',WOOD,{n:4});
  paint('M 70 640 L 74 594 L 126 594 L 130 640 Z','#c9743c',['#d98a4e','#b0602e'],{n:20,box:[60,590,80,50]});for(const k of[-1,0,1])P(`M ${100+k*6} 594 C ${100+k*20} 552 ${100+k*46} 542 ${100+k*56} ${584+Math.abs(k)*12}`,null,'#7d8a4a',7);
  P('M 172 640 L 172 622 L 226 622 L 226 640 Z','#4a4758',INK,4);P('M 176 550 C 176 612 222 612 222 550 Z','#e0a02e',INK,5);P('M 199 596 L 199 622',null,INK,9);T('5th',199,569,24,PH,INK);
  // posters
  at(104,168,.86,-.04,()=>{paint(rect(-78,-104,156,208),'#d9c9a0',['#e8dbb8','#c9b88c'],{n:50,box:[-78,-104,156,208]});E(0,-24,46,46,'#c23b3b',INK,4);for(const s of[-1,1])E(s*17,-30,14,14,'#fff',INK,3),E(s*17,-30,5,5,INK,null,0);T('OWL-A-THON',0,48,18,BU,'#6b2a2c');T('24 HOURS. 1 DONOR.',0,80,18,PH,INK)});
  at(1090,590,1,.03,()=>{X.fillStyle='#b98a55';X.fillRect(-74,-64,148,128);X.strokeStyle='#5a3826';X.lineWidth=9;X.strokeRect(-74,-64,148,128);at(-28,-14,1,-.08,()=>{R(-34,-34,66,64,'#f4ead0',INK,3);T('CALLERS',0,-16,16,PH,INK);T('0',0,10,30,BU,'#c23b3b')});at(36,10,1,.07,()=>{R(-32,-42,64,82,'#f7f1de',INK,3);R(-25,-35,50,46,'#9fc4c0',INK,2);E(-9,-8,8,10,'#e6a878',INK,2);E(-9,-17,9,5,'#b5633a',INK,2);E(12,-5,7,8,'#eab08a',INK,2);E(12,-12,8,5,'#b5633a',INK,2);T('GIL+BEV',0,26,14,PH,INK)})});
  // door frame
  paint(rect(1420,190,400,800),'#5a3020',WOOD,{n:120,box:[1420,190,400,800],ang:PI/2,lw:7});
  // clock
  E(800,330,0,0);
  // corners fall off
  for(const[x,y,r,a]of[[-200,1000,900,.8],[2200,-100,1000,.75],[-250,-150,800,.7],[2150,1050,900,.7]])shade(x,y,r,'#06101c',a)})}
function deskArt(){return cache('desk',2600,520,()=>{X.translate(340,20);paint('M -400 0 L 2300 0 L 2300 500 L -400 500 Z','#8a4f2c',WOOD,{n:900,box:[-340,0,2600,500],len:320,wd:16,va:.03,a:.3,lw:8,jit:10});X.globalAlpha=.7;X.fillStyle='#d99a5c';X.fillRect(-340,4,2600,8);X.globalAlpha=.4;X.fillStyle='#3a1a12';X.fillRect(-340,100,2600,6);X.globalAlpha=1;for(const x of[300,1500])E(x,190,18,14,'#e0a02e',INK,4);X.fillStyle=lin(0,60,0,500,'rgba(20,8,20,0)','rgba(20,8,20,.75)');X.fillRect(-340,0,2600,500)})}
function owl(x,y,s,o={}){at(x,y,s,o.r||0,()=>{P('M -52 -40 C -66 -96 -52 -108 -36 -84 C -14 -96 14 -96 36 -84 C 52 -108 66 -96 52 -40 C 74 30 54 96 0 98 C -54 96 -74 30 -52 -40 Z',lin(0,-90,0,100,'#a8815a','#7a5636'),INK,5);P('M -34 10 C -34 70 34 70 34 10 C 14 -6 -14 -6 -34 10 Z','#d9b98a',null,0);for(let i=0;i<5;i++)P(`M ${-18+(i%3)*18} ${24+(i>2?20:0)} l 6 8 l 6 -8`,null,'#8f6b45',4);
  for(const s of[-1,1]){E(s*25,-38,24,24,'#f6ecd0',INK,5);E(s*25+(o.look||0),-38+(o.ly||0),9,10,INK,null,0)}P('M 8 -56 L 44 -46',null,INK,5);P('M -8 -22 L 8 -22 L 0 -4 Z','#e0a02e',INK,4);P('M -26 54 L -26 82 L 26 54 L 26 82 Z','#c23b3b',INK,4)})}
function sign(x,y,s,on=1){at(x,y,s,0,()=>{P('M -430 -62 C -160 -112 160 -112 430 -62 L 440 74 C 160 26 -160 26 -440 74 Z','#6b2020',INK,8);P('M -410 -50 C -150 -96 150 -96 410 -50 L 418 56 C 150 12 -150 12 -418 56 Z',on?'#d8922a':'#5a4030','#3a1014',5);
  for(let i=0;i<24;i++){const k=i/23*2-1,lit=on&&((i+Math.floor(t*5))%3!=0);for(const s2 of[-1,1]){const bx=k*420,by=(s2<0?-88+k*k*34:36+k*k*38);E(bx,by,7,7,lit?'#fff3c0':'#8a6030',INK,2.5);if(lit&&i%3==0)glow(bx,by,34,'#ffb040',.5)}}
  const w='NIGHT OWLS';X.font=`100px ${SH}`;let tw=0;for(const c of w)tw+=X.measureText(c).width;let u=-tw/2;for(let i=0;i<w.length;i++){const cw=X.measureText(w[i]).width,cx=u+cw/2,k=cx/430;at(cx,-24+k*k*38+(i==7?6:0),1,k*.11+(i==7?.13:0),()=>T(w[i],0,0,100,SH,on?'#7c1f28':'#2a1a1c','center',on?'#ffe9b0':'#6a5040',7));u+=cw}})}
function clock(x,y){E(x,y,60,60,'#f4ead0',INK,7);for(let i=0;i<12;i++){const a=i*PI/6;P(`M ${x+48*Math.sin(a)} ${y-48*Math.cos(a)} L ${x+40*Math.sin(a)} ${y-40*Math.cos(a)}`,null,INK,4)}P(`M ${x} ${y} L ${x+26*Math.sin(1.08)} ${y-26*Math.cos(1.08)}`,null,INK,8);P(`M ${x} ${y} L ${x+4} ${y-42}`,null,INK,5);const s=Math.floor(t)*PI/30;X.strokeStyle='#c23b3b';X.lineWidth=3;X.beginPath();X.moveTo(x,y);X.lineTo(x+44*Math.sin(s),y-44*Math.cos(s));X.stroke()}
function onair(x,y,on){R(x,y,196,72,on?'#e8402f':'#3a1a24',INK,7,12);T('ON AIR',x+98,y+39,39,BU,on?'#fff0d0':'#6a444a');if(on)glow(x+98,y+36,330,'#ff2e1c',.42)}
function door(o){const k=o.door||0;X.fillStyle='#0c1420';X.fillRect(1450,220,340,770);X.fillStyle=lin(0,220,0,990,'#d8b878','#8a6a4a');X.globalAlpha=.25+.75*k;X.fillRect(1450,220,340,770);X.globalAlpha=1;
  const w=340*(1-k*.82);paint(`M 1790 220 L ${1790-w} ${220-k*26} L ${1790-w} ${990+k*26} L 1790 990 Z`,'#7a4426',WOOD,{n:60,box:[1450,190,340,830],ang:PI/2,lw:6});const gx=1790-w*.84,gw=w*.68;X.fillStyle='#e8c98a';X.globalAlpha=.65;X.fillRect(gx,270,gw,250);X.globalAlpha=1;X.strokeStyle=INK;X.lineWidth=6;X.strokeRect(gx,270,gw,250);if(k<.3)T('STUDIO A',gx+gw/2,398,36*(1-k),BU,'#6b2a2c');E(1790-w*.9,620,13,13,'#e0a02e',INK,5);if(k>.1)glow(1600,600,700,'#ffca7a',.3*k)}
function mic(x,y,s=1){at(x,y,s,0,()=>{P('M -120 230 L -60 60 L 60 10',null,INK,20);P('M -120 230 L -60 60 L 60 10',null,'#77748a',10);E(-60,60,13,13,'#4a4758',INK,5);at(74,2,1,.5,()=>{R(-30,-58,66,104,lin(-30,0,36,0,'#8d8a9c','#4a4758'),INK,6,30);for(let i=0;i<4;i++)P(`M -24 ${-36+i*18} L 30 ${-36+i*18}`,null,'#2c2836',4);R(-36,8,78,18,'#e0a02e',INK,5,6)})})}
function lamp(x,y,on){P(`M ${x} ${y} L ${x+4} ${y-120} L ${x+70} ${y-190}`,null,INK,17);P(`M ${x} ${y} L ${x+4} ${y-120} L ${x+70} ${y-190}`,null,'#c23b3b',8);E(x,y,58,14,'#93302c',INK,6);P(`M ${x+36} ${y-226} L ${x+104} ${y-210} L ${x+136} ${y-128} L ${x-6} ${y-160} Z`,'#c23b3b',INK,6);if(on){E(x+66,y-146,32,12,'#fff3c0',null,0,.23)}}
function lampLight(x,y){X.save();X.globalCompositeOperation='screen';const g=X.createRadialGradient(x+66,y-146,10,x+90,y,520);g.addColorStop(0,'rgba(255,190,96,.75)');g.addColorStop(1,'rgba(0,0,0,0)');X.fillStyle=g;X.beginPath();X.moveTo(x+6,y-156);X.lineTo(x+128,y-130);X.lineTo(x+560,y+330);X.lineTo(x-330,y+330);X.fill();X.restore();glow(x+70,y-130,520,'#ff9c3a',.36);for(let i=0;i<26;i++){const px=x-160+hsh(i,71)*460+Math.sin(t*.4+i)*20,py=y-120+((hsh(i,72)*300-t*9*(1+hsh(i,73)))%300+300)%300-60;E(px,py,2.4,2.4,`rgba(255,226,170,${.25+.35*Math.sin(t+i)**2})`,null,0)}}
function phoneS(x,y,o={}){at(x,y,o.s||1,0,()=>{E(0,62,196,16,'rgba(20,8,20,.45)',null,0);P('M -170 60 L -140 -50 L 150 -50 L 180 60 Z',lin(0,-50,0,60,'#f0e2b8','#cdb98a'),INK,6);P('M -160 -28 C -160 -74 -60 -74 -60 -28 L -72 34 C -72 48 -166 48 -166 34 Z','#c4b186',INK,6);for(let i=0;i<8;i++){const on=(o.lit||[])[i];R(-26+(i%4)*42,-30+(i>3)*38,32,25,on?'#ff4a36':'#8f8260',INK,4,5);if(on)glow(-10+(i%4)*42,-18+(i>3)*38,150,'#ff2e1c',.85*on)}})}
function mug(x,y){E(x,y+100,64,16,'rgba(20,8,20,.45)',null,0);P(`M ${x+50} ${y+20} C ${x+100} ${y+14} ${x+100} ${y+76} ${x+46} ${y+76}`,null,INK,22);P(`M ${x+50} ${y+20} C ${x+100} ${y+14} ${x+100} ${y+76} ${x+46} ${y+76}`,null,'#f0e2c4',11);P(`M ${x-54} ${y} L ${x-46} ${y+92} C ${x-40} ${y+108} ${x+40} ${y+108} ${x+46} ${y+92} L ${x+54} ${y} Z`,lin(x-54,0,x+54,0,'#fff4da','#cfb896'),INK,6);T('#1 HOST',x,y+50,24,PH,'#c23b3b');E(x,y,54,13,'#3b2018',INK,5);for(let i=0;i<3;i++){X.globalAlpha=.2;P(`M ${x-15+i*16} ${y-18} C ${x-30+i*16+8*Math.sin(t*2+i)} ${y-58} ${x+6+i*16} ${y-78} ${x-12+i*16+10*Math.sin(t*1.6+i)} ${y-124}`,null,'#fff',8);X.globalAlpha=1}}
const warm={shade:'#2a1244',sa:.46,sx:-28,sy:-15,rim:'#ffd68a',ra:.75,rx:9,ry:6},hall={shade:'#2a1244',sa:.4,sx:24,sy:-13,rim:'#ffd68a',ra:.7,rx:-9,ry:5};
const GX=690,GY=452,BX=1330;
// g: Gil's pose, b: Bev's pose (or null)
function booth(g,b,o={}){const on=o.dark?0:1,art=o.blur?(boothArt(),blurred('booth',o.blur)):boothArt();X.drawImage(art,-340,-160);
  // rain on the little window
  X.save();X.beginPath();X.rect(62,308,234,174);X.clip();if(o.flash)glow(180,390,300,'#cfe0ff',o.flash);for(let i=0;i<9;i++){const y=300+((hsh(i,81)*200+t*(26+hsh(i,82)*50))%200);P(`M ${70+i*26} ${y-26} L ${70+i*26} ${y}`,null,'rgba(170,200,255,.45)',3)}X.restore();
  sign(690,120,.98,on);clock(1090,250);owl(316,548,.94,{look:o.owl||0,ly:o.owly||0});onair(1190,60,o.dark?0:1);door(o);
  if(o.dark){X.save();X.globalCompositeOperation='multiply';X.globalAlpha=.9;X.fillStyle='#2c3a78';X.fillRect(-340,-160,2600,1500);X.restore()}
  if(b&&!b.front)at(b.x??BX,b.y??392,b.s||1,0,()=>lit(()=>bev(b),b.light||hall));
  if(g){X.globalAlpha=.4;E(GX+20,860,320,50,'#0a1a20',null,0);X.globalAlpha=1;const main=g.front?{...g,arms:g.arms.filter(a=>!a.front)}:g;at(GX+(g.x||0),GY+(g.y||0),1.08,0,()=>lit(()=>gil(main),warm))}
  if(b&&b.front)at(b.x??BX,b.y??392,b.s||1,0,()=>lit(()=>bev(b),b.light||hall));
  X.drawImage(deskArt(),-340,826);if(o.dark){X.save();X.globalCompositeOperation='multiply';X.globalAlpha=.9;X.fillStyle='#2c3a78';X.fillRect(-340,840,2600,600);X.restore()}
  mug(420,800);if(o.mug2)mug2(1310,806);lamp(170,900,on);if(!o.nomic)mic(500,680,.0001);phoneS(1010,884,{lit:o.lines});
  if(g&&g.front)at(GX+(g.x||0),GY+(g.y||0),1.08,0,()=>lit(()=>gil({...g,only:1,arms:g.arms.filter(a=>a.front)}),warm));
  if(on)lampLight(170,900);if(o.after)o.after()}
function mug2(x,y){P(`M ${x-46} ${y+16} C ${x-92} ${y+10} ${x-92} ${y+70} ${x-42} ${y+70}`,null,INK,20);P(`M ${x-46} ${y+16} C ${x-92} ${y+10} ${x-92} ${y+70} ${x-42} ${y+70}`,null,'#7fb8b0',10);P(`M ${x-48} ${y} L ${x-42} ${y+88} C ${x-36} ${y+100} ${x+36} ${y+100} ${x+42} ${y+88} L ${x+48} ${y} Z`,'#7fb8b0',INK,6);E(x,y,48,11,'#3b2018',INK,5)}
// ---- arms
const rest=[{s:-1,ex:-330,ey:470,x:-170,y:404,r:-.25,pose:'rest'},{s:1,ex:330,ey:470,x:170,y:404,r:.25,pose:'rest',flip:-1}];
const armR=(k,a,b)=>({s:1,flip:-1,ex:mix(a.ex,b.ex,k),ey:mix(a.ey,b.ey,k),x:mix(a.x,b.x,k),y:mix(a.y,b.y,k),r:mix(a.r,b.r,k),pose:k>.5?b.pose:a.pose,front:b.front}),armL=(k,a,b)=>({...armR(k,a,b),s:-1,flip:1});
// ================= exterior
const SX=1180,SY=2760,WIN=[SX-96,SY-54,192,108];
function rain(a,n=170,ang=.16){X.save();X.setTransform(1,0,0,1,0,0);for(let l=0;l<3;l++){X.strokeStyle=`rgba(178,200,255,${a*(.16+l*.13)})`;X.lineWidth=1.4+l*1.3;X.beginPath();for(let i=0;i<n/(l+1);i++){const sp=1500+l*900,L=34+l*42,y=((hsh(i,l,90)*1400+t*sp)%1400)-160,x=(hsh(i,l,91)*2300-y*ang)%2300;X.moveTo(x,y);X.lineTo(x-L*ang,y+L)}X.stroke()}X.restore()}
function towerArt(){return cache('tower',900,2700,()=>{const x=450,y=2690,h=2480,w0=230,n=26;X.lineCap='round';for(const[c,k]of[['#0c0820',1],['#4a3a78',.35]]){X.strokeStyle=c;X.lineWidth=20*k;const d=(1-k)*-5;X.beginPath();X.moveTo(x-w0+d,y);X.lineTo(x-15+d,y-h);X.moveTo(x+w0+d,y);X.lineTo(x+15+d,y-h);X.stroke();X.lineWidth=9*k;for(let i=0;i<n;i++){const a=i/n,b=(i+1)/n,p=mix(w0,15,a),q=mix(w0,15,b),y1=y-h*a,y2=y-h*b;X.beginPath();X.moveTo(x-p+d,y1);X.lineTo(x+q+d,y2);X.moveTo(x+p+d,y1);X.lineTo(x-q+d,y2);X.moveTo(x-q+d,y2);X.lineTo(x+q+d,y2);X.stroke()}}X.strokeStyle='#0c0820';X.lineWidth=13;X.beginPath();X.moveTo(x,y-h);X.lineTo(x,y-h-180);X.stroke();for(const[s,yy]of[[-1,700],[1,1000],[-1,1500]]){E(x+s*60,yy,44,60,'#2a2148','#0c0820',7,s*.3);E(x+s*72,yy,30,46,'#5a4a88',null,0,s*.3)}})}
function skyArt(){return cache('sky',2400,2000,()=>{X.fillStyle=lin(0,0,0,2000,'#0c0a2a','#191a4c','#2c2a66','#4d3a70','#8a5068','#c97a58');X.fillRect(0,0,2400,2000);strokes(0,0,2400,1500,900,['#15154a','#22205a','#2e2a6c','#100e34'],{len:420,wd:90,va:.12,a:.14,seed:21});strokes(0,1300,2400,700,500,['#6a4470','#8a5068','#b56a5c','#4d3a70'],{len:500,wd:60,va:.05,a:.16,seed:22})})}
function cloudArt(){return cache('cloud',3000,900,()=>{for(let k=0;k<70;k++){const x=hsh(k,31)*3000,y=120+hsh(k,32)*640,r=120+hsh(k,33)*200;shade(x,y,r*1.5,['#2a2660','#1c1a4a','#3a3070'][k%3],.5)}strokes(0,60,3000,760,900,['#34306e','#221f54','#4a3c7a','#191744'],{len:260,wd:60,va:.16,a:.16,seed:33})})}
function landArt(){return cache('land',3200,1100,()=>{const hill=(y,a,c,cs,s)=>{let d=`M 0 1100 L 0 ${y}`;for(let i=0;i<=32;i++)d+=` L ${i*100} ${y+Math.sin(i*.5+s)*a+Math.sin(i*1.3+s*2)*a*.4}`;paint(d+' L 3200 1100 Z',c,cs,{n:500,box:[0,y-a*1.6,3200,700],len:260,wd:40,a:.22,va:.1,ink:0,seed:s*7|0})};
  hill(300,46,'#332a5e',['#3c3068','#2a2450'],1.2);
  for(let i=0;i<96;i++){const x=20+i*33+hsh(i,5)*20,y=470+Math.sin(i*.2)*26+hsh(i,6)*24,w=36+hsh(i,7)*26,h=36+hsh(i,8)*44;X.fillStyle=hsh(i,9)>.5?'#1d183f':'#241d4a';X.fillRect(x,y-h,w,h+90);X.fillStyle='#151133';X.beginPath();X.moveTo(x-7,y-h);X.lineTo(x+w/2,y-h-24);X.lineTo(x+w+7,y-h);X.fill()}
  hill(530,30,'#1b1540',['#241c4c','#140f32'],2.6)})}
function townLights(k,dx,dy){for(let i=0;i<96;i++){const x=20+i*33+hsh(i,5)*20,y=470+Math.sin(i*.2)*26+hsh(i,6)*24,w=36+hsh(i,7)*26,h=36+hsh(i,8)*44;if(k>hsh(i,11)||hsh(i,12)>.86){const u=dx+x+w*.3,v=dy+y-h+10;X.fillStyle='#ffcf6b';X.fillRect(u,v,12,15);if(k>0)glow(u+6,v+7,52,'#ff9a3c',.6)}}}
function groundArt(){return cache('ground',2600,900,()=>{paint('M 0 200 C 500 90 900 60 1300 66 C 1800 70 2200 120 2600 190 L 2600 900 L 0 900 Z','#17112e',['#211a3e','#0f0b22','#2a2048'],{n:900,box:[0,60,2600,840],len:200,wd:30,a:.3,va:.12,ink:0,seed:41});for(let i=0;i<260;i++){const x=hsh(i,42)*2600,y=130+hsh(i,43)*500;P(`M ${x} ${y+26} Q ${x-4} ${y+6} ${x+(hsh(i,44)-.5)*20} ${y-10}`,null,hsh(i,45)>.5?'#0c0820':'#2e2450',4)}
  for(const[x,y,a]of[[1120,250,170],[1560,300,120],[700,270,110]]){E(x,y,a,a*.13,'#3a3468',null,0);E(x-10,y+3,a*.8,a*.08,'#5a4a80',null,0)}})}
function stationArt(){return cache('station',2700,1500,()=>{X.scale(3,3);X.translate(-SX+450,-SY+230); // three times life size, so the push-in stays crisp
  paint(rect(SX-260,SY-110,560,250),'#5a4a7a',['#64538a','#4c3e6a','#6f5c92'],{n:300,box:[SX-260,SY-110,560,250],len:40,wd:12,a:.3,lw:4});
  X.globalAlpha=.35;X.strokeStyle='#2a2048';X.lineWidth=1.6;for(let r=0;r<17;r++){const y=SY-110+r*15;X.beginPath();X.moveTo(SX-260,y);X.lineTo(SX+300,y);for(let c=0;c<20;c++){const x=SX-260+c*30+(r%2)*15;X.moveTo(x,y);X.lineTo(x,y+15)}X.stroke()}X.globalAlpha=1;
  paint(`M ${SX-290} ${SY-108} L ${SX+330} ${SY-108} L ${SX+312} ${SY-138} L ${SX-272} ${SY-138} Z`,'#2c2350',['#382c60','#221a40'],{n:60,box:[SX-290,SY-138,620,30],lw:4});
  // door
  paint(rect(SX+180,SY-46,76,186),'#93403a',['#a84c42','#7a302e'],{n:40,box:[SX+180,SY-46,76,186],ang:PI/2,lw:4});E(SX+242,SY+52,4,4,'#e0a02e',INK,1.5);X.fillStyle='#e8c98a';X.fillRect(SX+196,SY-30,44,40);X.strokeStyle=INK;X.lineWidth=3;X.strokeRect(SX+196,SY-30,44,40);
  // window surround (the hole itself is cut out)
  X.fillStyle='#d9c9a0';X.fillRect(WIN[0]-12,WIN[1]-12,WIN[2]+24,WIN[3]+24);X.strokeStyle=INK;X.lineWidth=3.5;X.strokeRect(WIN[0]-12,WIN[1]-12,WIN[2]+24,WIN[3]+24);X.fillRect(WIN[0]-20,WIN[1]+WIN[3]+8,WIN[2]+40,11);X.strokeRect(WIN[0]-20,WIN[1]+WIN[3]+8,WIN[2]+40,11);X.clearRect(...WIN);X.strokeRect(...WIN);
  P(`M ${SX-248} ${SY-106} L ${SX-248} ${SY+138}`,null,'#2c2350',9);
  X.fillStyle=lin(0,SY+40,0,SY+142,'rgba(16,8,32,0)','rgba(16,8,32,.6)');X.fillRect(SX-260,SY+40,560,100)})}
function ext(c,o){ // c: {x,y,z}
  X.setTransform(1,0,0,1,0,0);const sy=mix(0,-900,cl((c.y-500)/2300));X.drawImage(skyArt(),-240,sy+(o.sky||0));
  const sa=o.stars||0;if(sa)for(let i=0;i<190;i++)E(hsh(i)*W,hsh(i,1)*H*.8,1+hsh(i,2)*2.2,1+hsh(i,2)*2.2,`rgba(255,240,214,${sa*(.3+.7*Math.abs(Math.sin(t*(.6+hsh(i,3)*1.6)+i)))})`,null,0);
  if(o.moon){X.globalAlpha=o.moon;E(310,215,78,78,'#f8e6bd',null,0);for(const[a,b,r]of[[-30,-18,12],[24,32,17],[30,-26,8],[-14,34,7]])E(310+a,215+b,r,r*.9,'#e3c795',null,0);X.globalAlpha=1;glow(310,215,440,'#f7c98a',.42*o.moon)}
  X.globalAlpha=o.cloud??1;for(const[s,v,y]of[[1,9,-60],[1.3,17,-260]])X.drawImage(cloudArt(),-((t*v)%900)-100,y+sy*.5*s-c.y*.02+120,3000*s,900*s);X.globalAlpha=1;
  if(o.flash){glow(520,200,1300,'#cdd8ff',o.flash);}
  const pz=1+(Math.min(c.z,3)-1)*.35;cam(960+(c.x-960)*.35,540+(c.y-2560)*.45,pz,0,()=>{X.drawImage(landArt(),-640,420);townLights(o.town||0,-640,420)});
  X.fillStyle=`rgba(60,50,110,${o.haze??.16})`;X.fillRect(0,0,W,H);
  cam(c.x,c.y,c.z,0,()=>{X.drawImage(towerArt(),250,220);const p=o.pulse;for(const y of[250,1250,2050]){E(700,y,17,17,p>.5?'#ff6a50':'#7a2030','#120d26',5);if(p>.02)glow(700,y,y==250?520:300,'#ff3a2c',p*.8)}
    if(o.waves)for(let k=0;k<6;k++){const r=((t*300+k*300)%1800);X.globalAlpha=.42*(1-r/1800)*o.waves;X.strokeStyle='#ffb25e';X.lineWidth=7;X.beginPath();X.arc(700,250,r,0,7);X.stroke();X.globalAlpha=1}
    X.drawImage(groundArt(),-340,2720);
    // what is inside the window
    X.save();X.beginPath();X.rect(...WIN);X.clip();const ia=cl((c.z-1.7)/1.1);if(ia>0){X.save();X.translate(WIN[0],WIN[1]);X.scale(.1,.1);o.inside();X.restore()}if(ia<1){const sil=cache('sil'+(o.two?2:1),576,324,()=>{X.scale(3,3);X.translate(-WIN[0],-WIN[1]);X.fillStyle='#ffc562';X.fillRect(...WIN);E(SX-26,SY+34,17,22,'#a8542e',null,0);E(SX-26,SY+6,11,15,'#a8542e',null,0);if(o.two){E(SX+35,SY+36,15,20,'#a8542e',null,0);E(SX+35,SY+9,10,13,'#a8542e',null,0);E(SX+35,SY-6,5,5,'#a8542e',null,0)}X.fillStyle='#7c3a20';X.fillRect(WIN[0],SY+38,192,20)});X.globalAlpha=1-ia;X.drawImage(sil,...WIN);X.globalAlpha=1}X.restore();
    X.drawImage(stationArt(),SX-450,SY-230,900,500);
    if(c.z<9){X.globalAlpha=cl((9-c.z)/4);X.fillStyle='#d9c9a0';X.fillRect(SX-3,WIN[1],6,WIN[3]);X.fillRect(WIN[0],SY-20,WIN[2],5);X.globalAlpha=1}
    // roof sign and dish
    if(c.z<5){at(SX-60,SY-178,1,0,()=>{P('M -120 42 L -120 0 M 120 42 L 120 0',null,INK,8);R(-150,-38,300,62,'#c23b3b',INK,5,8);T('CHANNEL 4',0,-5,42,BU,Math.sin(t*23)>.93?'#8a5a50':'#fff1cf');glow(0,-6,260,'#ff5a3c',.3)});at(SX+230,SY-156,1,-.5+.03*Math.sin(t),()=>{P('M -56 -40 C -40 10 40 10 56 -40 Z','#8a7ab8',INK,5);P('M 0 -20 L 0 -62',null,INK,5);E(0,-64,6,6,'#c23b3b',INK,3)})
      const g=Math.max(0,1-(c.z-1)/3);X.save();X.globalCompositeOperation='screen';X.globalAlpha=.3*g+.1;X.fillStyle='#ffb85a';X.beginPath();X.moveTo(WIN[0],SY+54);X.lineTo(WIN[0]+192,SY+54);X.lineTo(SX+260,SY+330);X.lineTo(SX-260,SY+330);X.fill();X.restore();glow(SX,SY,420,'#ff9d3a',.42*g+.08);
      if(o.car!=null)at(o.car,SY+142,1.15,0,()=>{const sp=o.carv||0;E(0,8,170,12,'rgba(5,2,14,.6)',null,0);P('M -136 0 C -140 -34 -112 -38 -90 -40 L -62 -78 L 50 -78 L 84 -40 C 128 -38 138 -28 136 0 Z',lin(0,-80,0,0,'#5a7ea8','#2f4a70'),INK,5);P('M -80 -42 L -56 -70 L -14 -70 L -14 -42 Z M -2 -42 L -2 -70 L 44 -70 L 68 -42 Z','#1c1a40',INK,4);if(!o.two){E(-36,-52,11,12,'#efb890',INK,3);E(-36,-66,9,7,'#b9623a',INK,3)}for(const x of[-84,86]){E(x,2,24,24,'#120c22',INK,3);E(x,2,9,9,'#6b6390',null,0)}E(-134,-20,7,8,'#fff3c0',INK,3);if(o.head)X.save(),X.globalCompositeOperation='screen',X.globalAlpha=.5*o.head,X.fillStyle=lin(-136,0,-620,0,'#ffe9b0','#000'),X.beginPath(),X.moveTo(-136,-22),X.lineTo(-640,-90),X.lineTo(-640,60),X.lineTo(-136,-12),X.fill(),X.restore(),glow(-136,-20,130,'#ffe9b0',.8*o.head)})}
  })}
const pushT=(k)=>({z:Math.exp(mix(Math.log(.86),Math.log(10),k)),k}); // exponential zoom reads as constant speed
function winCam(k,x0,y0){const z=Math.exp(mix(Math.log(.86),Math.log(10),k)),f=(1-k)*.86/z*1.0;return{x:SX+(x0-SX)*mix(1,f,ez(k*3)),y:SY+(y0-SY)*mix(1,f,ez(k*3)),z}}
