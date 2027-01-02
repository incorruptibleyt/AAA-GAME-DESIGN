import json,subprocess,numpy as np,soundfile as sf,mido,sys
from itertools import combinations
from scipy.signal import butter,sosfilt,fftconvolve,resample_poly
from kokoro_onnx.tokenizer import Tokenizer
SR=48000;DUR=108.;N=int(SR*DUR);rng=np.random.default_rng(7)
# the score was first written to a shorter cut. Z moves a moment in that cut to its place in this one; times above 1000 are already in this one
ZP=((0,0),(59.9,59.9),(61.4,61.9),(63.42,64.1),(65.4,66.1),(68.62,70.82),(72,74.2),(74.88,78.25),(81.6,86.3),(102,108));Z=lambda t:float(np.interp(t,[p[0] for p in ZP],[p[1] for p in ZP])) if t<900 else t-1000
T=dict(g1=6.85,g2=11.3,g3=14.3,b1=17.3,g4=18.97,b2=21.74,b3=26.55,g5=29.35,c1=31.62,g6=35.55,c2=37.5,c3=39.0,g7=42.38,c4=44.25,g8=46.6,b4=48.2,c5=50.7,g9=52.56,c6=54.25,m1=58.4,m2=59.9,m3=61.4,m4=63.42,b5=70.3,g10=72.4,b6=77.5,g11=80.15)
T={k:Z(v) for k,v in T.items()};T.update(g10=75.6,b6=81.65,g11=84.95)
meta=json.load(open('voice/text.json'));txt={k:v['text'] for k,v in meta.items()};pre={k:v['pre'] for k,v in meta.items()};tok=Tokenizer()
M={'M':'mbp','F':'fv','A':'ɑaæʌɐ','E':'ɛeəɜɚʔA','I':'iɪjIY','O':'oɔOW','U':'uʊwɹrQ','L':'lθðnd','S':'szʃʒtkɡgŋhɾTʤʧ'}
vis=lambda p:next((k for k,s in M.items() if p in s),None);Wt=dict(M=.8,F=.9,A=1.5,E=1.1,I=1.1,O=1.5,U=1.0,L=.7,S=.8)
lines={};dry={}
for n,t in T.items():
    full,r=sf.read(f'voice/{n}.wav');a=full[int(pre[n]*r):];e=np.convolve(np.abs(a),np.ones(720)/720,'same');E=e[::r//100];v=E>.02;segs=[];i=0
    while i<len(v):
        if v[i]:
            j=i
            while j<len(v) and v[j:j+9].any():j+=1
            segs.append([i/100,j/100]);i=j
        i+=1
    parts=[];cur=[]
    for c in tok.phonemize(txt[n],'en-us'):
        if c in '.,!?…;:—':
            if cur:parts.append(cur)
            cur=[]
        elif vis(c):cur.append(vis(c))
    if cur:parts.append(cur)
    K=min(len(segs),len(parts));best=None;tw=sum(Wt[q] for p in parts for q in p);tds=sum(y-x for x,y in segs);cuts=lambda n:[(0,)+c+(n,) for c in combinations(range(1,n),K-1)]
    for cs in cuts(len(segs)):
        S=[[segs[x][0],segs[y-1][1]] for x,y in zip(cs,cs[1:])];D=[sum(b-a for a,b in segs[x:y]) for x,y in zip(cs,cs[1:])]
        for cp in cuts(len(parts)):
            Pp=[sum(parts[x:y],[]) for x,y in zip(cp,cp[1:])];co=sum((d/tds-sum(Wt[q] for q in p)/tw)**2 for d,p in zip(D,Pp))
            if best is None or co<best[0]:best=(co,S,Pp)
    out=[]
    for s,p in zip(best[1],best[2]):
        w=np.array([Wt[q] for q in p]);b=np.concatenate([[0],np.cumsum(w)/w.sum()])*(s[1]-s[0])+s[0]
        for q,x,y in zip(p,b,b[1:]):out.append([round(t+x,3),round(t+y,3),q,round(float(E[int(x*100):max(int(x*100)+1,int(y*100))].max()/E.max()),2)])
    lines[n]=dict(t=t,end=round(t+len(a)/r,3),v=out);dry[n]=resample_poly(full,2,1)
json.dump(lines,open('lines.json','w'))
def put(b,s,t,g=1.):i=int(t*SR);s=s[:max(0,N-i)];b[i:i+len(s)]+=s*g
bp=lambda x,lo,hi,o=3:sosfilt(butter(o,[lo,hi],'band',fs=SR,output='sos'),x,axis=0)
lp=lambda x,f,o=2:sosfilt(butter(o,f,fs=SR,output='sos'),x,axis=0)
hp=lambda x,f,o=2:sosfilt(butter(o,f,'high',fs=SR,output='sos'),x,axis=0)
def ir(d,f):n=int(d*SR);return lp(rng.standard_normal(n)*np.exp(-np.arange(n)/SR*6.9/d),f)
unit=lambda x:x/np.sqrt((x**2).sum());tm=np.arange(N)/SR;at=lambda *p:np.interp(tm,[Z(q[0]) for q in p],[q[1] for q in p])
vo=np.zeros((N,2));far=np.zeros((N,2))
def voice(b,a,t,g,pan):
    i=int(t*SR);a=a[:N-i];b[i:i+len(a),0]+=a*g*min(1,1-pan);b[i:i+len(a),1]+=a*g*min(1,1+pan)
for n,a in dry.items():
    T[n]-=pre[n]
    pan={'g':-.12,'b':.22,'c':0,'m':0}[n[0]]
    if n[0] in 'cm':
        a=bp(a,320,3300,4);a=np.tanh(a*3.2)/2.2;a+=bp(rng.standard_normal(len(a)),600,2600)*.006
        voice(vo if n[0]=='c' else far,a,T[n],1.2 if n[0]=='c' else 1.65,{'m1':-.65,'m2':.65,'m3':-.4,'m4':0}.get(n,0))
    elif n=='g1':   # from inside the building, clearing as we come through the glass
        k=np.clip((np.arange(len(a))/SR+T[n]-7.2)/2.6,0,1);voice(vo,(lp(a,900)*(1-k)*1.5+a*k)*(.75+.25*k),T[n],1,-.05)
    else:voice(vo,a,T[n],1.5 if n=='g6' else 1.05,pan)
room=np.stack([fftconvolve(vo[:,k],unit(ir(.26,6200)))[:N] for k in(0,1)],1)*.15
big=np.stack([fftconvolve(far[:,k],unit(ir(2.8,3600)))[:N] for k in(0,1)],1)*.5
speech=vo+room+far+big
env=np.convolve(np.abs(vo.sum(1)+far.sum(1)),np.ones(960)/960,'same')[::960];json.dump([round(float(x/env.max()),3) for x in env],open('env.json','w'))
# ================= score
class Cue:
    def __init__(s):s.ev=[];s.ch={}
    def n(s,p,t,m,d,v=80):
        if p not in s.ch:s.ch[p]=9 if p=='dr' else [c for c in range(16) if c!=9][len([q for q in s.ch if q!='dr'])]
        c=s.ch[p];j=rng.normal(0,.006);t,d=Z(t),Z(t+d)-Z(t);t=max(0,t+j);s.ev+=[(t,1,c,m,int(np.clip(v+rng.normal(0,3),1,127))),(t+d,0,c,m,0)]
    def cc(s,p,t,v,c=11):s.n(p,t,1,.01,1) if p not in s.ch else None;s.ev.append((Z(t),2,s.ch[p],c,int(v)))
    def swell(s,p,t0,t1,a,b):[s.cc(p,t0+(t1-t0)*k/16,a+(b-a)*k/16) for k in range(17)]
    def render(s,name,gain=.55):
        mf=mido.MidiFile(ticks_per_beat=500);tr=mido.MidiTrack();mf.tracks.append(tr)
        for p,c in s.ch.items():
            if p!='dr':tr.append(mido.Message('program_change',channel=c,program=p))
            else:tr.append(mido.Message('program_change',channel=9,program=40))
        last=0
        for t,k,c,m,v in sorted(s.ev,key=lambda e:(e[0],e[1])):
            q=int(t*1000);d=q-last;last=q
            tr.append(mido.Message('note_on' if k==1 else 'note_off',channel=c,note=m,velocity=v,time=d) if k<2 else mido.Message('control_change',channel=c,control=m,value=min(127,max(0,v)),time=d))
        mf.save(name+'.mid');subprocess.run(['fluidsynth','-ni','-q','-g',str(gain),'-r',str(SR),'-o','synth.chorus.active=0','-o','synth.reverb.active=0','-F',name+'.wav','/usr/share/sounds/sf2/FluidR3_GM.sf2',name+'.mid'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
        a,_=sf.read(name+'.wav');o=np.zeros((N,2));o[:min(N,len(a))]=a[:N];return o
PNO,EPN,BASS,STR,TREM,VIB,CEL,HARP,CHO,MARI,HORN,CLAR,CELLO,TIMP,PAD=0,4,32,48,44,11,8,46,52,12,60,71,42,47,89
b=60/88
prog=[(36,[52,55,59,62]),(45,[55,60,64,67]),(38,[53,57,60,64]),(43,[53,57,59,64])] # Cmaj9 Am7 Dm9 G13
motif=[67,72,76,74]    # the tune: up, up, back a step
def combo(c,t0,bars,lead,vel=1.,full=False,stop=1e9,off=0):
    def n(p,t,m,d,v):
        if t<stop:c.n(p,t,m,d,v*vel)
    sw=lambda q:q+(.16 if q%1 else 0)
    for i in range(bars):
        r,ch=prog[(i+off)%4];z=t0+i*4*b;nx=prog[(i+off+1)%4][0]
        for q,m in((0,r),(1,r+7),(2,r+12),(3,nx+(1 if nx<r else -1))):n(BASS,z+q*b,m if m<50 else m-12,b*.92,88)
        for q in((0,1.5) if i%2 else (.5,2.5)):
            for m in ch:n(EPN,z+sw(q)*b,m,b*(.6 if q else 1.1),54)
        for q in range(4):n('dr',z+q*b,51,.2,54 if q%2 else 44);
        for q in(1.5,3.5):n('dr',z+sw(q)*b,51,.2,36)
        for q in(1,3):n('dr',z+q*b,44,.1,46);n('dr',z+q*b,40,.2,34 if not full else 56)
        if full:
            for q in(0,2.5):n('dr',z+sw(q)*b,36,.2,58)
    for q,m,d,v in lead:n(VIB if not full else PNO,t0+q*b,m,d*b*1.1,v);(n(CLAR,t0+q*b,m,d*b*.95,66) if full else None)
leadA=[(0,67,.6,72),(.66,72,.6,76),(1.5,76,1.2,82),(2.66,74,1.6,74),(4.66,72,.5,66),(5.5,71,.5,70),(6,69,1.6,74),(8,65,.6,70),(8.66,69,.6,72),(9.5,72,1.2,78),(10.66,71,1.4,72),(12.66,74,.5,70),(13.5,71,.5,66),(14,67,1.8,70),(16,67,.6,72),(16.66,72,.6,76),(17.5,79,1.2,84),(18.66,76,1.6,74),(21,74,.6,68),(22,72,1.8,72)]
A=Cue();combo(A,5.6,7,leadA,.92,stop=24.15)
S=Cue()
# night: low strings, a horn far off, harp spelling out the tune
S.swell(STR,0,5,30,84);S.swell(STR,5.2,8.5,84,10)
for m in(45,52,57,60,64,71):S.n(STR,.3,m,8,58)
S.swell(CELLO,0,4,50,90)
S.n(CELLO,.5,33,7,70)
for i,m in enumerate(motif):S.n(HARP,1.1+i*.62,m,3,66);S.n(CEL,1.12+i*.62,m+12,2,34)
S.n(HORN,3.9,60,1.1,48);S.n(HORN,5.0,64,2.2,52)
# the wire
z=30.9;st=.1333
for i in range(44):
    p=[57,64,69,72,76,72,69,64] if i<16 else [53,60,65,69,72,76,72,65] if i<30 else [55,62,67,71,74,79,83,86]
    S.n(MARI,z+i*st,p[i%8]+(12 if i>36 else 0),.3,46+i*1.1);S.n(HARP,z+i*st,p[(i*3)%8]+12,.5,34+i*.9) if i%2 else None
S.swell(TREM,31,36.7,25,122)
for m,t0,d in((45,30.9,2.2),(57,30.9,2.2),(64,30.9,2.2),(41,33.05,1.9),(57,33.05,1.9),(65,33.05,1.9),(43,34.9,1.9),(59,34.9,1.9),(67,34.9,1.9),(74,34.9,1.9)):S.n(TREM,t0,m,d,82)
for i in range(16):S.n(TIMP,35.0+i*.115,43,.2,28+i*4.6)
for m in(33,45):S.n(CELLO,36.85,m,5,84)
S.n(PNO,36.85,33,5,88);S.n(PNO,36.85,45,5,70)
# Cleveland: glassy and empty
S.swell(PAD,36.9,39,20,74);S.swell(PAD,53,56,74,40)
for m in(57,64,71,72):S.n(PAD,36.9,m,9,50)
for m in(53,60,67,72):S.n(PAD,49.4,m,7,54)
for t,m in((38.2,76),(41.4,72),(41.9,71),(42.5,64),(45.9,79),(50.0,71),(51.9,72),(52.5,67),(56.0,64)):S.n(CEL,t,m,3,48);S.n(PNO,t+.02,m-12,3,30)
# every window
z=57.0;h=2.3
seq=[(45,[57,60,64,71]),(41,[57,60,65,72]),(48,[55,60,64,74]),(43,[55,59,62,74]),(41,[57,60,65,76])]
S.swell(STR,56.8,65.5,34,127);S.swell(STR,65.6,68.6,127,70);S.swell(CHO,58,65.5,20,112);S.swell(CHO,65.6,68.6,112,50)
for i,(r,ch) in enumerate(seq):
    t0=z+i*h;d=h*1.04
    for m in ch:S.n(STR,t0,m,d,70+i*9);(S.n(CHO,t0,m,d,58+i*9) if i else None)
    S.n(CELLO,t0,r,d,86);S.n(BASS,t0,r-12 if r>41 else r,d,66)
    for q in range(8):S.n(PNO,t0+q*h/8,([r+12]+ch+[ch[-1]+12]+ch[::-1])[q%9],h/3,40+i*8+q)
for t,m,d,v in((57.0,67,.7,72),(57.6,72,.7,76),(58.2,76,1.2,82),(59.3,74,1.5,78),(61.6,67,.6,84),(62.2,72,.6,88),(62.8,79,1.2,98),(63.9,76,1.5,94),(65.4,81,.8,104),(66.2,79,.8,100),(67.0,76,1.7,92)):
    S.n(PNO,t,m,d+.6,v);S.n(PNO,t,m+12,d+.4,v-16);S.n(STR,t,m+12,d,v+8);S.n(HORN,t,m-12,d,v-6) if t>61 else None
for i in range(14):S.n(TIMP,63.7+i*.12,45,.2,26+i*4)
S.n('dr',65.4,49,2,72)
# only one of them still has her
for t,m,d,v in((74.88,67,1,50),(75.15,72,1,54),(75.9,76,2,58),(77.0,74,2.4,50),(79.0,71,1,46),(79.8,72,2,50)):S.n(PNO,t,m,d+.8,v)
for t,ch in((74.88,(48,55,64)),(75.9,(45,52,60)),(77.0,(41,53,60)),(79.0,(43,53,59))):[S.n(PNO,t+i*.07,m,2.4,36) for i,m in enumerate(ch)]
S.swell(STR,74.9,79,0,60);[S.n(STR,t,m,2,44) for t,ch in((75.9,(57,60,64)),(77.6,(57,60,65)),(79.2,(55,59,65))) for m in ch]
# the phone lights up, and the band plays us out of the building until we are too far away to hear it
K=1000;F=Cue();combo(F,K+86.6,3,[(q,m,d,v+10) for q,m,d,v in leadA if q<8]+[(8,69,.6,84),(8.66,72,.6,88),(9.5,76,1.2,94),(10.66,74,1.3,88)],1.0,full=True)
# her own line, then the last bar of the tune carries her smile into the title
e=102.33;E=Cue()
for t,m in((94.0,67),(94.8,72),(95.7,76)):E.n(VIB,K+t,m,2.6,54)
for m in(48,55,64,74):E.n(PNO,K+98.62,m,2,52)
E.n(VIB,K+98.62,74,2,62);E.n(CEL,K+98.66,86,2,40)
G=Cue();z=K+e-4*b;h=K+e
G.swell(STR,K+98.7,h,24,112);[G.n(STR,K+98.75,m,e-98.75,60) for m in(55,59,64,67)];[G.n(CHO,z,m,4*b,52) for m in(59,65,67)]
combo(G,z,1,[(0,79,1.4,88),(1.5,76,.5,80),(2,74,1.6,86)],1.0,full=True,off=3)
for m in(36,48,55,59,64,67,74,79):G.n(PNO,h,m,5,86);G.n(STR,h,m,3.8,70) if m>50 else None
G.n(BASS,h,36,3,96);G.n('dr',h,49,2,84);G.n('dr',h,36,.3,90)
for i,m in enumerate(motif):G.n(VIB,h+.9+i*.42,m+12,2.5,58)
a=A.render('cueA');s=S.render('cueS');f=F.render('cueF');e2=E.render('cueE');g9=G.render('cueG')
rev=lambda x,d,fq,w:x+np.stack([fftconvolve(x[:,k],unit(ir(d,fq)))[:N] for k in(0,1)],1)*w
# tape stop on the ring
i=int(24.15*SR);L=int(.42*SR);src=a[i-int(1*SR):i].copy();ph=np.cumsum(np.linspace(1,0,L)**1.3);ph=ph[ph<len(src)-2];stop=np.stack([np.interp(ph,np.arange(len(src)),src[:,k]) for k in(0,1)],1)*np.linspace(1,.2,len(ph))[:,None];a[i:]=0;a[i:i+len(stop)]=stop
w=at((0,0),(7,0),(10.3,1))[:,None];a=lp(a,650)*(1-w)*1.2+a*w;a*=at((5.4,0),(8,.7),(10.6,1),(11.2,.75),(24,.75))[:,None]
s=rev(s,2.4,4200,.42);s*=at((0,1),(68.62,1),(68.72,0),(74.78,0),(74.88,1))[:,None]
s*=at((0,1),(46.2,1),(46.4,.12),(49.2,.12),(49.5,1))[:,None]
f=rev(f,1.1,5200,.24);w=at((0,0),(K+89.5,0),(K+91.4,1),(K+108,1))[:,None];f=f*(1-w)+lp(f,520)*w*1.3;f*=at((0,1),(K+90.6,1),(K+92.9,0),(K+108,0))[:,None];e2=rev(e2,2.2,4000,.4);g9=rev(g9,1.3,5200,.28)
norm=lambda x,l:x/np.percentile(np.abs(x[np.abs(x).max(1)>1e-4]),99)*l
for q0,q1,g in((35.4,36.95,.2),(58.25,59.35,.6),(59.75,60.9,.6),(61.25,62.8,.55),(63.3,65.4,.36)):s*=at((q0-.35,1),(q0,g),(q1,g),(q1+.45,1))[:,None]
mus=norm(a,.30)+norm(s,.42)+norm(f,.42)+norm(e2,.22)+norm(g9,.42)
# ================= sound effects
fx=np.zeros((N,2))
def pf(x,t,g,pan=0):
    if x.ndim==1:x=np.stack([x*min(1,1-pan),x*min(1,1+pan)],1)
    i=int(Z(t)*SR);x=x[:max(0,N-i)];fx[i:i+len(x)]+=x*g
nz=lambda d:rng.standard_normal(int(d*SR));tt=lambda d:np.arange(int(d*SR))/SR
def rainy(lo,hi):
    x=np.stack([bp(rng.standard_normal(N),lo,hi,2) for _ in(0,1)],1);d=np.zeros((N,2));k=rng.integers(0,N-500,9000)
    for j in k:d[j:j+240,rng.integers(0,2)]+=rng.random()**3*np.exp(-np.arange(240)/40)*np.sin(np.arange(240)*(.12+rng.random()*.3))
    return x*.35+d*.8
out_,in_=rainy(500,9000),lp(rainy(200,1600),900)
fx+=out_*at((0,0),(.8,.085),(9.2,.075),(10.5,0),(30.6,0),(31,.05),(33,0))[:,None]
fx+=in_*at((9.4,0),(10.6,.15),(30.6,.13),(30.8,0),(41.4,0),(41.5,.10),(44,.10),(44.1,0),(46.2,0),(46.3,.1),(49.4,.1),(49.5,0),(68.6,0),(68.8,.09),(80,.05),(86,0))[:,None]
def thunder(d=5.):x=lp(nz(d),130,3);u=tt(d);return x*(np.exp(-u*1.1)+.7*np.exp(-((u-.9)/.4)**2)+.4*np.exp(-((u-2)/.6)**2))*np.minimum(1,u/.05)
th=lambda:thunder()/.12
pf(th(),1.5,.10,-.3);pf(th(),4.6,.05,.4);pf(lp(th(),90),24.9,.06);pf(th(),32.0,.04)
u=tt(3.4);pf(bp(nz(3.4),150,1400)*np.sin(np.pi*u/3.4)**2*(1+.0*u),4.4,.10,.5);pf(np.sin(2*np.pi*(52+6*np.sin(u*3))*u)*np.sin(np.pi*u/3.4),4.4,.05,.5)
def thump(f=90,d=.18):u=tt(d);return np.sin(2*np.pi*f*u*(1-.3*u/d))*np.exp(-u*30)+lp(nz(d),900)*np.exp(-u*60)*.6
def click(f=1800,d=.03):u=tt(d);return np.sin(2*np.pi*f*u)*np.exp(-u*220)+nz(d)[:len(u)]*.4*np.exp(-u*400)
for k in range(11,25):pf(click(2600 if k%2 else 2200,.02),k,.045 if not 12.2<k<14.4 else .12,.3)   # the clock gets louder when nobody calls
pf(bp(nz(.35),300,2500)*np.sin(np.pi*tt(.35)/.35)*.5,15.95,.12,.6);pf(thump(70,.3),16.05,.35,.6);pf(thump(80,.3),17.0,.3,.6)
for q,x in((16.4,.5),(16.75,.42),(17.05,.36)):pf(thump(120,.1),q,.22,x)
def ring(d=1.1,base=1180):
    u=tt(d+.7);x=np.zeros(len(u))
    for k in range(int(d*22)):
        i=int(k/22*SR);w=u[:len(u)-i];f0=base*(1 if k%2 else 1.19);x[i:]+=(np.sin(2*np.pi*f0*w)+.6*np.sin(2*np.pi*f0*2.41*w)+.3*np.sin(2*np.pi*f0*3.9*w)+.25*np.sin(2*np.pi*f0*5.1*w)*np.exp(-w*20))*np.exp(-w*9)
    return x
pf(ring(1.15),24.3,.10);pf(ring(.9),26.2,.05,.1);pf(ring(.75),28.45,.075,.1)
pf(click(1300),29.28,.5);pf(thump(110,.1),29.28,.3)
u=tt(6.1);pf(bp(nz(6.1),200,3500)*(u/6.1)**2*(1+.5*np.sin(2*np.pi*(2+u*1.6)*u)),30.7,.10);pf(np.sin(2*np.pi*(60*u+14*u**2))*(u/6.1)**1.5,30.7,.06)
for k in range(9):pf(bp(nz(.4),300,2500)*np.sin(np.pi*tt(.4)/.4)**2,31.2+5.2*(1-(1-k/9)**1.7) if 0 else 31.1+(k/9)**.62*5.2,.12,-.5+(k%2))
pf(thump(48,.9),36.85,.6)
hum=np.sin(2*np.pi*60*tm)+.4*np.sin(2*np.pi*180*tm);fx+=(hum*.004*at((0,0),(36.8,0),(37,1),(41.4,1),(41.5,.2),(44,1),(46.2,1),(46.3,.2),(49.4,1),(57,1),(60,0)))[:,None]
u=tt(9);pf(lp(nz(9),500)*np.sin(np.pi*u/9)**1.5,56.8,.09)
pf(click(700,.05),68.62,.6);pf(thump(100,.08),68.62,.3)
for q in(69.05,69.5):u=tt(.26);pf((np.sin(2*np.pi*480*u)+np.sin(2*np.pi*620*u))*np.minimum(1,np.minimum(u,.26-u)/.01),q,.022)
sw=lambda d,lo,hi:bp(nz(d),lo,hi)*np.sin(np.pi*tt(d)/d)**2
# the door, and then not the door
pf(click(900,.05),K+80.3,.25,.5);pf(sw(.5,200,900),K+80.35,.05,.5);pf(thump(70,.3),K+81.5,.32,.5);pf(click(700,.05),K+81.52,.3,.5)
# the coat: off, up, on the hook. Then a chair and a mug
pf(sw(.55,400,4000),K+82.25,.10,.3);pf(sw(.45,300,2500),K+82.72,.10,.4);pf(thump(210,.09),K+83.14,.2,.55);pf(sw(.5,500,3000),K+83.15,.05,.55);pf(thump(75,.3),K+83.7,.28,.2);pf(thump(300,.06),K+84.2,.24,.2);pf(thump(95,.16),K+84.98,.4,-.1)
TL=[86.6,87.28,87.62,87.96,88.3,88.64,88.98]
for j,q in enumerate(TL):pf(click(2100),K+q,.3);pf(ring(.32,[784,1047,1319,1175,1568,1976,2093][j]),K+q,.03,(-1)**j*.5)
pf(sw(2.4,200,2500),K+89.2,.10);pf(click(800,.06),K+92.5,.22);pf(thump(46,1.1),h,.55)
for q,d in((93.6,.62),(95.2,.62),(96.8,.34)):
    x=ring(d,1180);c=int(.42*SR)
    if d<.5:x[c:]*=np.exp(-np.arange(len(x)-c)/SR*60)
    pf(x,K+q,.034,.05)
pf(click(1000),K+97.22,.5);pf(thump(110,.1),K+97.22,.25);u=tt(3.4);pf(bp(nz(3.4),500,2600)*np.minimum(1,u/.05)*np.minimum(1,(3.4-u)/1.2)*(1+.4*np.sin(u*7)),K+97.3,.011)
fx+=lp(np.stack([rng.standard_normal(N)]*2,1),300)*.0025
duck=1/(1+np.convolve(np.abs(vo).sum(1)+far.sum(1).__abs__()*.6,np.ones(9600)/9600,'same')*6)
mixd=speech*1.0+mus*duck[:,None]*.95+fx
mixd=hp(mixd,28);mixd*=at((0,0),(.5,1),(K+106.7,1),(K+108,0))[:,None]
mixd=np.tanh(mixd*1.35)/1.15;mixd*=.9/np.abs(mixd).max();sf.write('mix.wav',mixd,SR)
seg=lambda a,b:round(20*np.log10(np.sqrt((mixd[int(a*SR):int(b*SR)]**2).mean())+1e-9),1)
print('end hit',round(e,2),'levels',{k:seg(*v) for k,v in dict(open=(1,5),lounge=(12.3,14.2),ring=(24.3,25.4),talk=(39,41),wire=(35,36.8),peak=(64,68),hush=(71.2,73),lights=(86.6,89.3),away=(90,92.5),answer=(97.5,99.5),title=(102.3,105)).items()})
