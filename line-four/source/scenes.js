const SH='Shrikhand',BU='Bungee',PH='"Patrick Hand"';
const TL=[50.7,51.35,51.85,52.25,52.58,52.86,53.1,53.32];
let t=0,td=0; // t: smooth time for camera and light. td: held time for drawings (on twos)
const act=(n)=>speak(n,td),during=(...n)=>{for(const k of n){const l=LINES[k];if(td>=l.t-.05&&td<l.end+.02)return k}return null};
const sayer=(...n)=>{const k=during(...n);return k?act(k):['_',0]};
const nod=v=>v[1]*5*(VIS[v[0]][1]),br=()=>Math.sin(td*1.9);
function cam(x,y,z,r,fn){X.save();X.translate(W/2,H/2);X.rotate(r||0);X.scale(z,z);X.translate(-x,-y);fn();X.restore()}
function vig(a=.55,c='#0a0618'){X.save();X.globalAlpha=a;const g=X.createRadialGradient(W/2,H*.47,H*.42,W/2,H*.5,H*1.12);g.addColorStop(0,'rgba(0,0,0,0)');g.addColorStop(1,c);X.fillStyle=g;X.fillRect(0,0,W,H);X.restore()}
// ================= exterior
function owl(x,y,s,o={}){at(x,y,s,o.r||0,()=>{P('M -52 -40 C -66 -96 -52 -108 -36 -84 C -14 -96 14 -96 36 -84 C 52 -108 66 -96 52 -40 C 74 30 54 96 0 98 C -54 96 -74 30 -52 -40 Z','#8f6b45');P('M -34 10 C -34 70 34 70 34 10 C 14 -6 -14 -6 -34 10 Z','#d9b98a',null,0);for(let i=0;i<5;i++)P(`M ${-18+(i%3)*18} ${24+(i>2?20:0)} l 6 8 l 6 -8`,null,'#8f6b45',4);
  for(const s of[-1,1]){E(s*25,-38,24,24,'#f6ecd0');E(s*25+(o.look||0),-38,9,10,INK,null,0);if(s==1&&!o.live)P('M 8 -56 L 44 -46',null,INK,5)}P('M -8 -22 L 8 -22 L 0 -4 Z','#e0a02e',INK,5);P('M -26 54 L -26 82 L 26 54 L 26 82 Z','#c23b3b',INK,5)})}
function tower(x,y,h,pulse){X.strokeStyle='#120d26';X.lineCap='round';const w0=h*.11,n=13;X.lineWidth=9;X.beginPath();X.moveTo(x-w0,y);X.lineTo(x-7,y-h);X.moveTo(x+w0,y);X.lineTo(x+7,y-h);X.stroke();X.lineWidth=4.5;for(let i=0;i<n;i++){const k=i/n,k2=(i+1)/n,a=mix(w0,7,k),b=mix(w0,7,k2),y1=y-h*k,y2=y-h*k2;X.beginPath();X.moveTo(x-a,y1);X.lineTo(x+b,y2);X.moveTo(x+a,y1);X.lineTo(x-b,y2);X.moveTo(x-b,y2);X.lineTo(x+b,y2);X.stroke()}X.lineWidth=7;X.beginPath();X.moveTo(x,y-h);X.lineTo(x,y-h-90);X.stroke();for(const s of[-1,1]){X.lineWidth=2;X.beginPath();X.moveTo(x+s*8,y-h*.93);X.lineTo(x+s*h*.42,y+20);X.stroke()}
  for(const k of[1.1,.62]){E(x,y-h*k,8,8,pulse>.5?'#ff5a48':'#7a2030','#120d26',4);if(pulse>.02){glow(x,y-h*k,190,'#ff3a2c',pulse*.85)}}}
function ext(o){const z=o.z,px=o.p;
  X.fillStyle=lin(0,0,0,H,'#0d0b2b','#1f1f52','#3c3a72','#8a5470','#d98a5e');X.fillRect(0,0,W,H);
  for(let i=0;i<150;i++){const a=.35+.65*Math.abs(Math.sin(t*(.6+hsh(i,3)*1.6)+i));E(hsh(i)*W,hsh(i,1)*H*.62,1+hsh(i,2)*2,1+hsh(i,2)*2,`rgba(255,240,214,${a*.9})`,null,0)}
  E(1530-px*20,215,86,86,'#f8e6bd',null,0);E(1500-px*20,196,12,12,'#e3c795',null,0);E(1556-px*20,248,20,18,'#e3c795',null,0);E(1562-px*20,186,8,8,'#e3c795',null,0);glow(1530-px*20,215,420,'#f7c98a',.38);
  // clouds
  for(let i=0;i<4;i++){const x=(hsh(i,9)*2300+t*7*(1+i*.3))%2400-240,y=300+i*88;X.globalAlpha=.32;P(`M ${x-230} ${y} C ${x-160} ${y-34} ${x-90} ${y-14} ${x-50} ${y-32} C ${x} ${y-64} ${x+80} ${y-40} ${x+110} ${y-18} C ${x+180} ${y-26} ${x+230} ${y-8} ${x+260} ${y} Z`,'#b06a80',null,0);X.globalAlpha=1}
  // hills
  P(`M 0 760 C 240 640 460 720 700 700 C 980 660 1240 760 1500 690 C 1700 650 1820 690 1920 670 L 1920 1080 L 0 1080 Z`,'#33295c',null,0);
  // town
  for(let i=0;i<46;i++){const x=40+i*41+hsh(i,5)*22-px*34,y=846-Math.sin(i*.35)*20+hsh(i,6)*26,w=34+hsh(i,7)*22,h=34+hsh(i,8)*38;R(x,y-h,w,h+60,'#231c47');X.fillStyle='#1a1438';X.beginPath();X.moveTo(x-6,y-h);X.lineTo(x+w/2,y-h-20);X.lineTo(x+w+6,y-h);X.fill();
    const on=o.town>hsh(i,11)||(hsh(i,12)>.9&&o.town>=0);if(on){R(x+w*.28,y-h+10,13,15,'#ffc95e');if(o.town>0)glow(x+w*.28+6,y-h+17,46,'#ff9a3c',.55)}}
  P(`M 0 900 C 300 850 560 880 820 846 C 1100 800 1400 800 1920 860 L 1920 1080 L 0 1080 Z`,'#1c1640',null,0);
  cam(960+px*30,540,z,0,()=>{
    P(`M -200 1120 C 100 1000 420 940 760 930 C 1100 900 1420 960 2200 1060 L 2200 1300 L -200 1300 Z`,'#140f2c',null,0);
    const pulse=o.pulse;
    if(o.waves)for(let k=0;k<5;k++){const r=((t*230+k*230)%1150);X.globalAlpha=.5*(1-r/1150)*o.waves;X.strokeStyle='#ffb25e';X.lineWidth=5;X.beginPath();X.arc(620,190,r,0,7);X.stroke();X.globalAlpha=1}
    tower(620,950,660,pulse);
    // station
    P('M 800 958 L 800 800 L 1190 800 L 1190 958 Z','#2a2148','#0f0a22',7);P('M 780 804 L 1210 804 L 1196 776 L 794 776 Z','#1a1433','#0f0a22',7);
    R(850,838,104,72,'#ffcf6b','#0f0a22',7);R(900,838,5,72,'#0f0a22');X.save();X.beginPath();X.rect(854,842,96,64);X.clip();E(880,900,20,24,'#a8642e',null,0);E(880,872,15,17,'#a8642e',null,0);X.restore();R(1100,842,56,116,'#3a2f60','#0f0a22',6);E(1144,902,4,4,'#ffcf6b',null,0);
    glow(902,874,260,'#ff9d3a',.5);X.globalAlpha=.16;X.fillStyle='#ffcf6b';X.beginPath();X.moveTo(850,910);X.lineTo(954,910);X.lineTo(1040,1040);X.lineTo(760,1040);X.fill();X.globalAlpha=1;
    R(968,836,116,62,'#c23b3b','#0f0a22',6,8);T('CH. 4',1026,869,38,BU,(Math.sin(t*23)>.93)?'#8a5a50':'#fff1cf');
    at(1130,776,1,-.5+.02*Math.sin(t),()=>{P('M -56 -40 C -40 10 40 10 56 -40 Z','#4b3f78','#0f0a22',6);P('M 0 -20 L 0 -62',null,'#0f0a22',5);E(0,-64,6,6,'#c23b3b','#0f0a22',4)});
    // Bev's car
    P('M 1300 984 C 1300 950 1330 950 1350 948 L 1374 914 L 1470 914 L 1500 950 C 1540 952 1546 960 1546 984 Z','#3f5a78','#0f0a22',6);P('M 1380 946 L 1394 926 L 1424 926 L 1424 946 Z M 1436 946 L 1436 926 L 1462 926 L 1478 946 Z','#1a1433','#0f0a22',4);for(const x of[1348,1494]){E(x,986,21,21,'#0f0a22',null,0);E(x,986,8,8,'#6b6390',null,0)}
    for(let i=0;i<60;i++){const x=-60+i*36+hsh(i,20)*20,y=1010+hsh(i,21)*50,s=Math.sin(t*1.3+i)*4;P(`M ${x} ${y+20} L ${x+s-4} ${y-10-hsh(i,22)*16}`,null,'#0d0920',4)}
  });
}
// ================= the booth
function mic(){P('M -40 560 L 120 330 L 420 300',null,INK,22);P('M -40 560 L 120 330 L 420 300',null,'#6d6a7a',11);E(120,330,15,15,'#4a4758');at(430,302,1,.08,()=>{R(-14,-46,96,92,'#4a4758',INK,7,34);for(let i=0;i<4;i++)P(`M ${4+i*18} -38 L ${4+i*18} 38`,null,'#8d8a9c',5);R(24,-62,20,124,'#e0a02e',INK,5,6)})}
function onair(x,y,on){R(x,y,250,92,on?'#e8402f':'#4a2030',INK,8,14);T('ON AIR',x+125,y+50,50,BU,on?'#fff0d0':'#7d4a50');if(on)glow(x+125,y+46,420,'#ff2e1c',.5)}
function boothBG(o={}){
  X.fillStyle=lin(0,0,0,900,'#143b42','#1b5054');X.fillRect(-600,-400,3200,2000);
  for(let i=-8;i<34;i++){P(`M ${i*78} -400 L ${i*78} 1200`,null,'#113439',7);if(i%3==0){X.globalAlpha=.14;R(i*78,-400,78,1700,'#4fa09a');X.globalAlpha=1}}
  // night owls banner
  X.save();X.translate(o.bx||0,0);
  P('M 520 92 C 800 40 1130 40 1410 92 L 1420 236 C 1130 186 800 186 510 236 Z','#e0a02e',INK,8);P('M 540 112 C 810 62 1120 62 1392 112',null,'#fbe2a0',5);
  const s='NIGHT OWLS';X.font=`96px ${SH}`;let w=0;for(const c of s)w+=X.measureText(c).width;let x=965-w/2;for(let i=0;i<s.length;i++){const cw=X.measureText(s[i]).width,cx=x+cw/2,k=(cx-965)/450;at(cx,136+k*k*42+(i==7?6:0),1,k*.11+(i==7?.13:0),()=>T(s[i],0,0,96,SH,'#7c2730','center','#fbe2a0',7));x+=cw}
  X.restore();
  // clock
  if(!o.bx){E(330,190,86,86,'#f4ead0',INK,9);for(let i=0;i<12;i++){const a=i*PI/6;P(`M ${330+70*Math.sin(a)} ${190-70*Math.cos(a)} L ${330+60*Math.sin(a)} ${190-60*Math.cos(a)}`,null,INK,5)}P(`M 330 190 L ${330+40*Math.sin(PI/3)} ${190-40*Math.cos(PI/3)}`,null,INK,10);P(`M 330 190 L 332 130`,null,INK,6);E(330,190,7,7,'#c23b3b',INK,3)}
  // shelf
  R(90,560,390,26,'#7a4a2c',INK,7);P('M 130 560 L 134 512 L 186 512 L 190 560 Z','#c9743c',INK,6);for(const k of[-1,0,1])P(`M ${160+k*6} 512 C ${160+k*20} 470 ${160+k*46} 460 ${160+k*56} ${498-Math.abs(k)*-14}`,null,'#7d8a4a',7);
  P('M 234 560 L 234 540 L 286 540 L 286 560 Z','#4a4758',INK,5);P('M 238 470 C 238 530 282 530 282 470 Z','#e0a02e',INK,6);P('M 260 516 L 260 540',null,INK,10);T('5th',260,489,24,PH,INK);
  owl(400,464,.98,{r:-.05,look:o.owl||0,live:o.owlLive});
  onair(1470,250,1);
  // corkboard
  R(1500,420,300,220,'#b98a55','#5a3826',12,4);R(1526,446,96,72,'#f4ead0',INK,4);T('CALLERS',1574,466,22,PH,INK);T('TODAY: 0',1574,494,24,PH,'#c23b3b');at(1706,520,1,.06,()=>{R(-50,-66,100,132,'#f7f1de',INK,4);R(-40,-54,80,72,'#9fc4c0',INK,3);E(-15,-14,12,14,'#e6a878',INK,3);E(-15,-28,13,8,'#b5633a',INK,3);E(17,-8,11,12,'#eab08a',INK,3);E(17,-20,12,7,'#b5633a',INK,3);T('GIL + BEV',0,42,20,PH,INK)});at(1566,574,1,-.08,()=>{R(-46,-30,92,58,'#f2c230',INK,4);T('RENT!!',0,2,28,PH,INK)});
}
function phoneSmall(x,y,lit4){at(x,y,1,0,()=>{P('M -170 60 L -140 -50 L 150 -50 L 180 60 Z','#d9c9a0');P('M -160 -28 C -160 -74 -60 -74 -60 -28 L -72 34 C -72 48 -166 48 -166 34 Z','#c4b186');for(let i=0;i<8;i++){const on=i==3&&lit4;R(-26+(i%4)*42,-30+(i>3)*38,32,25,on?'#ff4a36':'#8f8260',INK,4,5);if(on)glow(-10+3*42,-18,130,'#ff2e1c',.9)}})}
function desk(o={}){P('M -600 846 L 2600 846 L 2600 1500 L -600 1500 Z','#8a5230',INK,9);for(let i=0;i<5;i++)P(`M -600 ${890+i*44} C 200 ${880+i*46} 1200 ${902+i*42} 2600 ${886+i*46}`,null,'#784426',5);R(-600,850,3200,14,'#b87545');
  X.save();X.translate(o.mug||0,0);
  E(560,900,64,18,'#6a3c22',null,0);P('M 506 800 L 514 892 C 520 910 600 910 606 892 L 614 800 Z','#f4ead0');P('M 612 820 C 660 816 660 876 608 876',null,INK,13);P('M 612 820 C 660 816 660 876 608 876',null,'#f4ead0',5);T('#1 HOST',560,848,24,PH,'#c23b3b');E(560,800,54,13,'#3b2018',INK,6);
  for(let i=0;i<3;i++){X.globalAlpha=.22;const y0=780-i*4;P(`M ${545+i*16} ${y0} C ${530+i*16+8*Math.sin(t*2+i)} ${y0-40} ${566+i*16} ${y0-60} ${548+i*16+10*Math.sin(t*1.6+i)} ${y0-104}`,null,'#fff',7);X.globalAlpha=1}
  X.restore();
  if(!o.nophone)phoneSmall(1410,880,o.l4)}
const amber={shade:'#2a1650',sa:.4,sx:-30,sy:-16,rim:'#ffcf7a',ra:.55,rx:9,ry:6};
function boothLight(){glow(700,-60,1250,'#ffb04a',.34);X.save();X.globalAlpha=.5;X.globalCompositeOperation='multiply';X.fillStyle=lin(0,-200,0,1180,'#fff','#fff','#8a7fc0');X.fillRect(-600,-400,3200,2000);X.restore()}
function booth(g,o={}){const g0=g.press?{...g,arms:[g.arms[0]]}:g;boothBG(o);X.save();X.globalAlpha=.35;E(985,860,330,60,'#0c2226',null,0);X.restore();at(960,470,1.12,0,()=>lit(()=>gil(g0),amber));desk(o);if(g.press)at(960,470,1.12,0,()=>lit(()=>gil({...g,only:1,arms:[g.arms[1]]}),amber));if(!o.nomic)mic();boothLight()}
// arms helpers
const deskArms=[{s:-1,ex:-330,ey:480,x:-190,y:398,r:-.2,pose:'rest'},{s:1,ex:330,ey:480,x:190,y:398,r:.2,pose:'rest',flip:-1}];
function gilMed(){const k=during('g1','g2','g3','g4'),v=sayer('g2','g3','g4');let turn=0,brow=.4,smile=.7,sad=0,tilt=0,px=0,arms=deskArms,lid=.18;
  if(td<11){ // hosting
    const b=td>=8.9;turn=kf(td,[[5.6,-.1],[6.6,.15],[8.4,-.15],[9.2,0]]);tilt=kf(td,[[5.6,-.03],[7,.04],[8.8,-.03],[9.4,.05]]);brow=kf(td,[[6,.3],[6.6,1.1],[8.2,.3],[9.6,.2],[9.9,1.3]]);smile=kf(td,[[5.6,.9],[8,.6],[9.5,.4],[10.2,1.1]]);
    const u=ez((td-6.2)/.35)*(1-ez((td-8.3)/.3)),w=ez((td-9.5)/.3);
    arms=[deskArms[0],{s:1,ex:mix(330,360,u+w),ey:mix(480,400,u+w),x:mix(190,mix(300,250,w),u+w),y:mix(398,mix(170,210,w)+Math.sin(td*9)*9*u,u+w),r:mix(.2,.35,u+w),pose:u+w>.4?(w>.4?'point':'open'):'rest',flip:-1}];
  }else if(td<17){const g=ez((td-13.5)/.3),q=ez((td-14.9)/.4);turn=kf(td,[[13.3,.7],[13.6,.8],[14.8,.7],[15.2,-.1]]);px=turn*.7;brow=kf(td,[[13.3,1.2],[15,.6],[15.4,1.1],[16.4,.6]]);smile=1.1;tilt=kf(td,[[13.4,.06],[15,.02],[15.4,-.05]]);
    arms=[deskArms[0],{s:1,ex:380,ey:430,x:mix(210,mix(330,250,q),g),y:mix(398,mix(190,250,q),g),r:mix(.2,mix(1.1,.3,q),g),pose:'open',flip:-1}]
  }else{const g=ez((td-19.0)/.22),r=ez((td-19.62)/.25);turn=kf(td,[[19,.5],[19.3,.55],[19.7,.1]]);px=turn;tilt=kf(td,[[19,.1],[19.7,-.04]]);brow=1.2;smile=1.2;
    arms=[deskArms[0],{s:1,ex:mix(400,420,g)-r*20,ey:mix(360,215,g)+r*130,x:mix(270,515,g)-r*170,y:mix(150,232,g)-r*60,r:mix(.3,3.0,g)*(1-r)+r*.4,pose:g>.9&&r<.3?'point':g>.9?'open':'point',flip:-1}]}
  return{press:td>=17,v,turn,brow,smile,sad,tilt,px,lid,arms,bob:nod(v)+br()*2,breath:br(),bl:blink(td,1)}}
// ================= control room
function mini(x,y,w,h,seed){R(x,y,w,h,'#0d1f2c',INK,8,10);X.save();X.beginPath();X.roundRect(x+6,y+6,w-12,h-12,8);X.clip();X.fillStyle='#1d6066';X.fillRect(x,y,w,h);R(x+w*.18,y+h*.06,w*.64,h*.13,'#e0a02e');const b=boilAmt;boilAmt=.5;at(x+w/2,y+h*.52,h/640,0,()=>gil({turn:.15*Math.sin(td*.8),smile:1,brow:.6,bl:blink(td,seed),v:['_',0],bob:br()*3}));boilAmt=b;X.globalAlpha=.16;for(let i=0;i<h/6;i++)R(x,y+i*6,w,2.5,'#000');X.globalAlpha=.2;R(x,y+((t*70+seed*50)%(h+40))-30,w,26,'#bff');X.restore();glow(x+w/2,y+h/2,w*.95,'#3fb8c0',.25)}
function controlBG(){X.fillStyle=lin(0,0,0,1080,'#1e3546','#2a4a58');X.fillRect(-300,-300,2600,1700);for(let i=0;i<7;i++)P(`M -300 ${i*170} L 2300 ${i*170}`,null,'#1a2f3e',6);
  R(-60,60,560,1000,'#27303f',INK,9);mini(0,110,430,300,1);for(let j=0;j<4;j++){R(0,450+j*120,430,96,'#3a4557',INK,6,6);for(let i=0;i<9;i++)E(34+i*30,480+j*120,9,9,hsh(i,j,Math.floor(td*3))>.6?'#ff6a3c':'#5b6a52',INK,3);for(let i=0;i<4;i++){E(320+i*28,518+j*120,11,11,'#8d8a9c',INK,4)}P(`M 24 ${524+j*120} L 290 ${524+j*120}`,null,INK,6)}
  R(1420,80,620,1000,'#27303f',INK,9);mini(1470,130,430,300,2);R(1470,470,430,250,'#7a4a2c',INK,7);for(let i=0;i<11;i++)R(1480+i*37,492+hsh(i)*26,33,222-hsh(i)*26,['#c23b3b','#e0a02e','#3f7a78','#f4ead0','#55507a'][i%5],INK,5,3);T('TAPES 1994–2025',1685,752,34,PH,'#d8d2e8');
  R(620,40,660,46,'#e8fff4',INK,7,10);glow(950,70,900,'#a8f0e0',.34);R(530,150,400,190,'#1a2f3e',INK,6,6);T('DAYS SINCE LAST CALLER',730,186,34,PH,'#9fc4c0');T('4,018',730,268,108,BU,'#ffb23e');}
const cool={shade:'#122048',sa:.42,sx:26,sy:-14,rim:'#b8fff0',ra:.6,rx:-9,ry:7};
function control(){controlBG();const v=sayer('b1'),h=ez((td-11.75)/.25),c=ez((td-12.55)/.3),turn=kf(td,[[10.9,.1],[11.2,-.35],[12.5,-.35],[12.8,0]]);
  const y=mix(560,300,h);
  at(1110,560,1.35,0,()=>lit(()=>bev({v,turn,px:turn,brow:kf(td,[[11.2,0],[11.8,.6],[12.6,-.4]]),lid:.36,smile:-.45,tilt:kf(td,[[11.2,0],[12.5,-.03],[12.8,.05]]),bob:nod(v)*.8,breath:br(),bl:blink(td,5),
    arms:[{s:-1,ex:-290,ey:450,x:-250,y,r:-.1,pose:'fist',prop:()=>at(-262,y-130,1,-.07+.02*Math.sin(td*7),()=>{R(-120,-120,230,270,'#f7f1de',INK,6,4);T('BILL OF SALE',-5,-90,30,PH,INK);R(-90,-66,170,6,'#b9b3a2');R(-90,-48,140,6,'#b9b3a2');R(-90,-30,160,6,'#b9b3a2');at(-5,42,1,-.22,()=>{R(-88,-36,176,76,null,'#c23b3b',8,8);T('SOLD',0,4,62,BU,'#c23b3b')})})},
      {s:1,ex:300,ey:470,x:mix(170,210,c),y:mix(430,330,c),r:mix(.1,.7,c),pose:c>.5?'point':'rest',flip:-1}]}),cool));glow(950,60,1200,'#8ff0e0',.16)}
// ================= the phone
const DY=1000;
function phoneSet(o){const cy=o.cy;X.save();X.translate(0,-cy);
  X.fillStyle=lin(0,0,0,DY,'#123238','#1b5054');X.fillRect(0,-200,W,DY+300);for(let i=0;i<26;i++)P(`M ${i*78} -200 L ${i*78} ${DY}`,null,'#113439',7);
  // wall under the desk
  X.fillStyle=lin(0,DY,0,DY+1100,'#0b1c22','#16343a');X.fillRect(0,DY+120,W,1200);for(let i=0;i<26;i++)P(`M ${i*78} ${DY+120} L ${i*78} ${DY+1200}`,null,'#0d242a',7);
  const sw=(o.ringing?Math.sin(td*26)*.07:0)+Math.sin(t*1.7)*.05;
  // outlet, empty
  R(560,DY+350,190,270,'#e9dfc4',INK,8,14);for(const k of[0,1]){R(604,DY+392+k*108,16,38,INK,null,0,4);R(690,DY+392+k*108,16,38,INK,null,0,4);E(655,DY+446+k*108,9,9,INK,null,0)}
  // desk
  P(`M -50 ${DY-240} L 1970 ${DY-240} L 1970 ${DY+40} L -50 ${DY+40} Z`,'#8a5230',INK,9);for(let i=0;i<5;i++)P(`M -50 ${DY-200+i*46} C 600 ${DY-212+i*48} 1300 ${DY-186+i*44} 1970 ${DY-202+i*48}`,null,'#784426',5);P(`M -50 ${DY+40} L 1970 ${DY+40} L 1970 ${DY+130} L -50 ${DY+130} Z`,'#6a3c22',INK,9);
  // cord over the edge
  const cx=1290;const cord=`M 1190 ${DY-90} C 1330 ${DY-60} 1350 ${DY-30} ${cx} ${DY+44} C ${cx-14} ${DY+120} ${cx+sw*300} ${DY+240} ${cx+sw*520} ${DY+400}`;P(cord,null,INK,24);P(cord,null,'#d9c9a0',12);
  at(cx+sw*520,DY+400,1.25,-sw*1.4,()=>{P('M -16 74 L -16 116 M 16 74 L 16 116',null,INK,17);P('M -16 74 L -16 112 M 16 74 L 16 112',null,'#c9ced6',8);P('M -14 -10 L 14 -10 L 40 26 L 40 76 L -40 76 L -40 26 Z','#d9c9a0');P('M -18 40 L 18 40',null,'#a8976c',6)});
  // phone body
  const jx=o.ringing?Math.sin(td*75)*5:0,jy=o.ringing?-Math.abs(Math.sin(td*60))*7:0,rr=o.ringing?Math.sin(td*70)*.012:0;
  E(960,DY-72,560,46,'rgba(40,14,20,.55)',null,0);
  at(960+jx,DY-330+jy,1.18,rr,()=>lit(()=>{
    P('M -420 200 L -360 -150 C -350 -178 340 -178 356 -150 L 424 200 C 426 232 -424 232 -420 200 Z','#e6d7b0',INK,9);P('M -408 176 C -200 198 200 198 412 176',null,'#bfae82',7);
    for(let j=0;j<4;j++)for(let i=0;i<3;i++)R(168+i*58-(3-j)*3,-84+j*54,46,40,'#f7f1de',INK,5,8);const kk='123456789*0#';for(let j=0;j<4;j++)for(let i=0;i<3;i++)T(kk[j*3+i],191+i*58-(3-j)*3,-63+j*54,28,PH,INK);
    for(let i=0;i<8;i++){const on=o.lines[i],x=-138+(i%2)*142,y=-92+(i>>1)*62;R(x,y,54,42,on?'#ff4a36':'#8f8260',INK,6,9);if(on)R(x+9,y+7,24,9,'#ffd0b8',null,0,4);R(x+62,y+6,66,30,'#f7f1de',INK,4,3);T(['MOM','DAD','ADS','4','PIZZA','BEV','???','GOD'][i],x+95,y+22,i==3?30:22,PH,i==3?'#c23b3b':INK)}
    // handset
    P('M -396 -122 C -404 -204 -190 -206 -186 -122 C -186 -92 -214 -84 -216 -50 L -216 96 C -214 124 -184 130 -186 160 C -192 236 -412 232 -408 156 C -406 128 -376 120 -374 96 L -374 -50 C -374 -84 -394 -92 -396 -122 Z','#cdb98a',INK,9);P('M -352 -70 L -352 100',null,'#efe0b8',9)
  },{shade:'#3a1a50',sa:.38,sx:-22,sy:-14,rim:'#ffe9b8',ra:.6,rx:7,ry:7}));
  for(let i=0;i<8;i++)if(o.lines[i])glow(960+(-111+(i%2)*142)*1.18,DY-330+(-70+(i>>1)*62)*1.18,o.all?150:280,'#ff2e1c',(o.all?.42:.62)*o.lines[i]);
  if(o.lines[3]&&!o.all)T('',0,0,1,PH,'#000');
  X.restore();glow(300,-cy,1100,'#ffb04a',.3)}
// ================= Cleveland
function cleBG(tv){X.fillStyle=lin(0,0,0,1080,'#a9a4cc','#cfc8e2');X.fillRect(-700,-400,3400,2100);
  R(120,-60,1700,700,'#1a1c44','#f4f0fa',22);X.save();X.beginPath();X.rect(130,-50,1680,680);X.clip();X.fillStyle=lin(0,-50,0,640,'#14143c','#3f3a78','#7d5f94');X.fillRect(120,-60,1700,720);
  for(let i=0;i<17;i++){const x=100+i*106,h=140+hsh(i,30)*330;R(x,640-h,92,h,i%2?'#1d1b48':'#28245a');for(let j=0;j<h/34-1;j++)for(let k=0;k<3;k++)if(hsh(i,j,k+40)>.62)R(x+14+k*26,652-h+j*34,12,16,'#d9c8f0')}
  R(0,600,2000,60,'#46518c');X.globalAlpha=.8;P('M 1290 604 L 1310 628 L 1420 628 L 1446 600 Z','#f4f0fa');P('M 1350 600 L 1350 548 L 1400 596',null,'#f4f0fa',5);P('M 1500 610 L 1520 636 L 1640 636 L 1668 606 Z','#f4f0fa');P('M 1570 606 L 1570 550 L 1624 602',null,'#f4f0fa',5);X.globalAlpha=1;X.restore();
  for(const x of[680,1250])R(x,-50,16,680,'#f4f0fa');R(-700,650,3400,1100,'#bdb6d6');P('M -700 652 L 2700 652',null,'#8f88b4',8);
}
const cold={shade:'#2a2466',sa:.5,sx:26,sy:-12,tint:'#5a62c8',ta:.13,rim:'#a8d4ff',ra:.9,rx:-12,ry:3};
function handset(x,y,r){at(x,y,1,r,()=>{P('M -20 -96 C -56 -96 -58 -44 -26 -42 L -26 42 C -58 44 -56 96 -20 96 C 14 96 18 60 14 40 L 14 -40 C 18 -60 14 -96 -20 -96 Z','#2c2836',INK,6)})}
function cleGil(){const v=sayer('c2','c3','c4','c5'),A=td<34.5;let turn,brow,smile,sad,py=0,px,tilt,lid;
  if(A){turn=kf(td,[[25,-.35],[28,-.2],[30,-.4],[31.5,-.3],[33,.1]]);brow=kf(td,[[25.8,.4],[26.8,1],[28,.3],[31.4,.4],[31.9,1.1],[33.2,.2]]);smile=kf(td,[[25,1],[32.8,1],[33.7,.3],[34.5,-.1]]);sad=0;px=-.5;tilt=kf(td,[[25,.05],[27,-.02],[31.5,.05]]);lid=.34}
  else{turn=kf(td,[[34.5,-.1],[35.1,-.5],[37.4,-.3],[40.4,-.2]]);brow=kf(td,[[34.5,0],[35.1,1.1],[37.4,.2]]);smile=kf(td,[[34.5,.1],[35.2,0],[38,-.3],[40.4,-.5]]);sad=kf(td,[[34.6,0],[35.6,.5],[37.6,.75],[39,1]]);px=-.4;py=kf(td,[[37.4,.1],[38.3,.75],[38.7,.1],[40.6,.35]]);tilt=kf(td,[[35,.02],[36,.07],[39,.1]]);lid=kf(td,[[34.5,.3],[35,.14],[38,.3]])}
  return{cle:1,v,turn,brow,smile,sad,px,py,tilt,lid,bob:nod(v)+br()*2,breath:br(),bl:blink(td,9),arms:[{s:1,ex:330,ey:420,x:150,y:120,r:-.15,pose:'hold',flip:-1,prop:()=>handset(132,54,.12)}]}}
function cleveland(o={}){const fl=.5+.22*Math.sin(t*9)+.16*Math.sin(t*23.7)+.1*Math.sin(t*41);cleBG();
  P('M -420 560 C -420 500 -330 500 -320 540 L 2050 540 C 2060 500 2150 500 2150 560 L 2150 1400 L -420 1400 Z','#ece8f4','#5a5288',9);P('M 520 552 L 520 1400 M 1260 552 L 1260 1400',null,'#bcb4d8',8);P('M -420 900 C 300 870 1500 870 2150 900',null,'#bcb4d8',8);
  if(o.wide){ // photograph beside him
    R(1500,760,420,30,'#6f67a0','#3a3266',7,6);R(1690,790,30,400,'#6f67a0','#3a3266',7);
    at(1690,650,1.15,.04,()=>{R(-92,-104,184,206,'#c9a24a','#3a3266',7,6);R(-72,-84,144,166,'#cfe0d4','#3a3266',4);E(-26,-6,27,32,'#e6a878',INK,5);P('M -54 -14 C -50 -58 0 -58 2 -14 C -16 -32 -36 -32 -54 -14 Z','#b5633a',INK,5);E(30,14,23,25,'#eab08a',INK,5);E(30,-22,14,12,'#b5633a',INK,5);P('M 6 8 C 8 -16 50 -16 54 8 C 40 -4 20 -4 6 8 Z','#b5633a',INK,5);for(const x of[21,40])E(x,13,8,8,null,INK,4);P('M -38 6 C -30 14 -20 14 -14 6 M 24 28 L 38 26',null,INK,4);E(-34,-8,3,4,INK,null,0);E(-17,-8,3,4,INK,null,0);P('M -56 82 C -54 34 4 34 6 82 Z','#8a3b34',INK,5);P('M 8 82 C 10 44 54 44 58 82 Z','#f0762e',INK,5)});}
  X.save();X.globalCompositeOperation='multiply';X.globalAlpha=.6;X.fillStyle=lin(-300,0,2100,0,'#a8b4e8','#7a74b8');X.fillRect(-700,-400,3400,2100);X.restore();
  at(o.x||960,o.y||470,o.s||1.12,0,()=>lit(()=>gil(cleGil()),cold));
glow(100,1000,1700,'#5c9cff',.30+.18*fl)}
// ================= wide two-shot
function wide(){boothBG({bx:-365,owl:kf(td,[[44,0],[49.6,0],[49.9,10]])});
  const lamp=1;R(1090,150,800,640,'#7a4a2c',INK,10,6);X.save();X.beginPath();X.rect(1116,176,748,588);X.clip();X.translate(1040,150);X.scale(.62,.62);X.translate(-230,0);controlBG();
  const v=sayer('b3'),s=ez((td-48.6)/.6),turn=kf(td,[[44.5,.35],[45.2,.35],[45.5,-.55],[48.5,-.5],[49,.1]]);
  at(1010,590,1.42,0,()=>lit(()=>bev({v,turn,px:turn*1.1,brow:kf(td,[[45,0],[45.6,.9],[47.6,.5],[48.6,.1]]),lid:.28,smile:kf(td,[[45,-.3],[48.3,-.2],[49,.35]]),sad:kf(td,[[45,.1],[46,.5]]),bob:nod(v)+s*6,breath:br(),bl:blink(td,6),arms:[{s:-1,ex:-300,ey:460,x:-120,y:360,r:.5,pose:'hold',prop:()=>{for(let i=0;i<4;i++)E(-70,392,96-i*13,72-i*11,null,INK,16);for(let i=0;i<4;i++)E(-70,392,96-i*13,72-i*11,null,'#e0a02e',7)}},{s:1,ex:290,ey:470,x:120+Math.sin(td*5)*10*(td<45.3),y:400,r:-.4,pose:'fist'}]}),cool));X.restore();
  X.globalAlpha=.1;P('M 1180 764 L 1420 176 L 1500 176 L 1260 764 Z','#fff',null,0);P('M 1300 764 L 1540 176 L 1560 176 L 1320 764 Z','#fff',null,0);X.globalAlpha=1;R(1116,176,748,588,null,INK,7);
  const g=sayer('g9'),tu=kf(td,[[44.5,.75],[46.6,.75],[47.1,.05],[48.2,.1],[48.7,.8]]);
  at(610,500,1.2,0,()=>lit(()=>gil({v:g,turn:tu,px:tu*.9,py:kf(td,[[46.6,0],[47.1,.7],[48.3,.6],[48.8,0]]),brow:kf(td,[[44.5,.3],[46.8,.1],[47.4,.6]]),sad:kf(td,[[44.5,.8],[47,.6],[49,.35]]),smile:kf(td,[[44.5,-.2],[47.3,.2],[48.6,.35],[49.4,.65]]),lid:.26,tilt:kf(td,[[44.5,.02],[47,-.05],[48.8,.04]]),bob:nod(g)+br()*2,breath:br(),bl:blink(td,3),arms:deskArms}),amber));
  desk({mug:-385});boothLight()}
// ================= cut list
function draw(time){t=time;td=Math.floor(time*12+1e-4)/12;boilF=Math.floor(time*8+1e-4);depth=0;X=C;X.setTransform(1,0,0,1,0,0);X.globalAlpha=1;X.globalCompositeOperation='source-over';X.fillStyle='#000';X.fillRect(0,0,W,H);
  if(t<5.6){const p=ez(t/6.2);ext({z:1+.16*p,p,pulse:Math.max(0,Math.sin(t*2.4))**3,town:0});
    vig(.5);const a=cl((t-.5)/.5)*cl((2.5-t)/.4);if(a>0){X.globalAlpha=a;T('2:00 A.M.',1500,520,92,SH,'#ffe3a6','center','#140f2c',14);X.globalAlpha=1}X.fillStyle=`rgba(0,0,0,${1-cl(t/.7)})`;X.fillRect(0,0,W,H)}
  else if(t<10.95){cam(960,mix(545,535,(t-5.6)/5.3),mix(1.02,1.1,(t-5.6)/5.3),0,()=>booth(gilMed()));vig()}
  else if(t<13.3){cam(950,mix(545,535,(t-10.95)/2.3),mix(1.02,1.06,(t-10.95)/2.3),0,control);vig()}
  else if(t<16.5){cam(975,540,1.04,0,()=>booth(gilMed()));vig()}
  else if(t<19){const k=ez((t-17.35)/.95),r=t<17.75||t>18.7;phoneSet({cy:mix(40,770,k),ringing:r,lines:[0,0,0,Math.sin(t*20)>-.3?1:0,0,0,0,0]});vig()}
  else if(t<20.9){const k=ez((t-19.55)/.12)*(1-ez((t-19.7)/.4));cam(1030,560,1.08+.03*k,0,()=>booth(gilMed(),{l4:td<19.6?Math.sin(t*20)>0:1}));vig()}
  else if(t<25.2){const v=sayer('g5'),g=td>24.45;
    cam(960,mix(440,425,(t-20.9)/4.3),mix(1.62,1.74,(t-20.9)/4.3),0,()=>booth({v,turn:kf(td,[[21,.35],[24.2,.3],[24.5,-.05]]),px:kf(td,[[21,.5],[24.3,.4],[24.5,0]]),py:kf(td,[[21,.5],[24.3,.3],[24.5,0]]),brow:kf(td,[[21,.6],[21.6,1.2],[22.8,.9],[24.4,1.4]]),smile:kf(td,[[21,.5],[23.6,1],[24.5,1.3]]),lid:g?.05:.16,tilt:kf(td,[[21,.07],[24.3,.09],[24.55,-.04]]),bob:nod(v)+br()*2,breath:br(),bl:td<24?blink(td,2):0,arms:[]},{nomic:1,l4:1}));vig()}
  else if(t<37.35){const s=ez((t-25.2)/.3),half=(sd,fn)=>{X.save();X.beginPath();const a=mix(sd<0?W+120:W+120,1020,s),b=mix(W+20,900,s);if(sd<0){X.moveTo(-9,-9);X.lineTo(a,-9);X.lineTo(b,H+9);X.lineTo(-9,H+9)}else{X.moveTo(a,-9);X.lineTo(W+9,-9);X.lineTo(W+9,H+9);X.lineTo(b,H+9)}X.closePath();X.clip();fn();X.restore();return[a,b]};
    const v=sayer('g6','g7','g8'),bo=td>32.75&&td<34.6,st=td>31.95&&td<32.75;
    const gl={v,turn:kf(td,[[25.2,.3],[28,.35],[32.4,.3],[32.75,-.8],[34.3,-.8],[34.8,.35]]),px:kf(td,[[25.2,.4],[32.5,.4],[32.8,-1],[34.4,-1],[34.8,.5]]),brow:kf(td,[[25.2,1.3],[26.6,.8],[27.2,1.5],[28.5,.7],[29.5,1],[31.8,.6],[32,1.6],[34.6,1.4],[35.5,.6]]),smile:kf(td,[[25.2,1.1],[26.5,.8],[27.4,.1],[29.6,.35],[31.8,.1],[32.6,1.3],[34.8,1.1],[36,.5]]),sad:kf(td,[[27,0],[28.4,.35],[31.8,.3],[32.1,0]]),lid:st?.0:.14,tilt:kf(td,[[25.2,.03],[27.4,-.05],[32.5,-.03],[32.8,-.12],[34.5,-.1],[35,.05]]),bob:nod(v)*1.2+br()*2,breath:br(),bl:st?0:blink(td,2),arms:bo?[{s:1,ex:320,ey:340,x:150,y:215,r:-.5+.1*Math.sin(td*14),pose:'open',flip:-1}]:[]};
    half(-1,()=>cam(mix(960,1340,s)-20,440,mix(1.74,1.42,s),0,()=>booth(gl,{nomic:1,l4:1})));
    const[a,b]=half(1,()=>{X.save();X.translate(470,0);cam(960,440,1.42,0,()=>cleveland());X.restore()});
    X.strokeStyle='#f4ead0';X.lineWidth=16;X.beginPath();X.moveTo(a,-20);X.lineTo(b,H+20);X.stroke();
    if(t>25.9&&t<29.3){const q=cl((t-25.9)/.25)*cl((29.3-t)/.25);X.globalAlpha=q;R(1470,954,380,70,'#1d1224',null,0,10);T('CLEVELAND',1660,991,46,BU,'#a8d4ff');R(70,954,400,70,'#1d1224',null,0,10);T('NOT CLEVELAND',270,991,38,BU,'#ffcf7a');X.globalAlpha=1}vig(.5)}
  else if(t<41.55){const k=(t-37.35)/4.2;cam(mix(1100,1120,k),mix(560,548,k),mix(1.0,1.09,k),0,()=>cleveland({wide:1,x:800,y:500,s:1.0}));vig(.62,'#0a0a30')}
  else if(t<44.7){const k=(t-41.55)/3.1;cam(960,mix(430,420,k),mix(1.6,1.86,k),0,()=>booth({v:['_',0],turn:kf(td,[[41.5,.2],[43.1,.15],[43.6,.7]]),px:kf(td,[[41.5,.1],[43,.1],[43.4,.95]]),py:kf(td,[[41.5,.3],[43,.45],[43.4,-.05]]),brow:kf(td,[[41.5,.9],[42.8,.2]]),sad:kf(td,[[41.5,.1],[42.9,.8],[44,.95]]),smile:kf(td,[[41.5,.7],[42.2,.5],[43,-.15]]),lid:kf(td,[[41.5,.1],[43,.24]]),tilt:kf(td,[[41.5,.03],[43,-.03],[43.7,.04]]),bob:br()*2,breath:br()*1.3,bl:td>42.75&&td<42.95?1:0,arms:[]},{nomic:1}));vig(.7)}
  else if(t<50.1){cam(970,540,mix(1,1.04,(t-44.7)/5.4),0,wide);vig()}
  else if(t<54.45){const n=TL.filter(x=>t>=x).length;const zz=ez((t-52.3)/2);cam(mix(960,1010,zz),mix(540,705,zz),mix(1,1.75,zz),0,()=>phoneSet({cy:mix(40,0,(t-50.1)/4.3),ringing:t>50.75,all:1,lines:TL.map((x,i)=>{const o=[3,6,0,4,2,7,1,5].indexOf(i);return t>=TL[o]?(Math.sin(t*20+o)>-.75?1:.35):0})}));vig(.6-.05*n)}
  else{const k=t-54.45;ext({z:mix(1.2,1.04,ez(k/5)),p:1-ez(k/5)*.6,pulse:Math.max(0,Math.sin(k*3.6))**2,town:cl(k/2.6)*1.02+.001,waves:cl(k/.8)});vig(.45);
    const a=ez((k-.25)/.35);if(a>0)at(1130,400,mix(1.25,1,a),-.035,()=>{X.globalAlpha=cl(a*1.4);T('LINE',-70,-80,250,SH,'#140f2c','center','#140f2c',44);T('FOUR',90,130,250,SH,'#140f2c','center','#140f2c',44);T('LINE',-70,-80,250,SH,'#ffe3a6','center','#c23b3b',18);T('FOUR',90,130,250,SH,'#ffb23e','center','#c23b3b',18);X.globalAlpha=1});
    const b=cl((k-1.5)/.5);if(b){X.globalAlpha=b;T('Every life you didn’t live has your number.',1130,690,50,PH,'#fff1cf','center','#140f2c',12);X.globalAlpha=1}
    X.fillStyle=`rgba(0,0,0,${cl((k-4.9)/.6)})`;X.fillRect(0,0,W,H)}
}
