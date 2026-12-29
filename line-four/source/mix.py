import json,numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt,fftconvolve,resample_poly
from kokoro_onnx.tokenizer import Tokenizer
SR=48000;DUR=60.0;N=int(SR*DUR);rng=np.random.default_rng(4)
T=dict(g1=2.1,g2=6.0,b1=11.3,g3=13.6,b2=17.75,g4=19.6,c1=21.3,g5=24.5,c2=25.8,g6=29.6,c3=31.5,g7=33.1,c4=35.0,g8=36.75,c5=38.7,b3=45.6,g9=47.4)
txt=json.load(open('voice/text.json'));tok=Tokenizer()
# ---------- mouth shapes from phonemes, fitted to the voiced stretches of each line
def vis(p):
    if p in 'mbp':return 'M'
    if p in 'fv':return 'F'
    if p in 'ɑaæʌɐ':return 'A'
    if p in 'ɛeəɜɚʔ':return 'E'
    if p in 'iɪj':return 'I'
    if p in 'oɔO':return 'O'
    if p in 'uʊwɹr':return 'U'
    if p in 'lθðnd':return 'L'
    if p in 'szʃʒtkɡgŋhɾ':return 'S'
    return None
W=dict(M=.8,F=.9,A=1.5,E=1.1,I=1.1,O=1.5,U=1.0,L=.7,S=.8)
lines={};dry={}
for n,t in T.items():
    a,r=sf.read(f'voice/{n}.wav');e=np.convolve(np.abs(a),np.ones(720)/720,'same');hop=r//100
    E=e[::hop];v=E>.022
    # close gaps shorter than 90ms
    i=0;segs=[]
    while i<len(v):
        if v[i]:
            j=i
            while j<len(v) and (v[j:j+9].any()):j+=1
            segs.append([i/100,j/100]);i=j
        i+=1
    ph=tok.phonemize(txt[n],'en-us');parts=[];cur=[]
    for c in ph:
        if c in '.,!?…;:—':
            if cur:parts.append(cur);cur=[]
        else:
            q=vis(c)
            if q:cur.append(q)
    if cur:parts.append(cur)
    from itertools import combinations
    K=min(len(segs),len(parts));best=None;tw=sum(W[q] for p in parts for q in p);td=sum(y-x for x,y in segs)
    cuts=lambda n:[(0,)+c+(n,) for c in combinations(range(1,n),K-1)]
    for cs in cuts(len(segs)):
        S=[[segs[x][0],segs[y-1][1]] for x,y in zip(cs,cs[1:])];D=[sum(b-a for a,b in segs[x:y]) for x,y in zip(cs,cs[1:])]
        for cp in cuts(len(parts)):
            P=[sum(parts[x:y],[]) for x,y in zip(cp,cp[1:])];cost=sum((d/td-sum(W[q] for q in p)/tw)**2 for d,p in zip(D,P))
            if best is None or cost<best[0]:best=(cost,S,P)
    segs,parts=best[1],best[2]
    out=[]
    for s,p in zip(segs,parts):
        w=np.array([W[q] for q in p]);b=np.concatenate([[0],np.cumsum(w)/w.sum()])*(s[1]-s[0])+s[0]
        for q,x,y in zip(p,b,b[1:]):
            en=E[int(x*100):max(int(x*100)+1,int(y*100))].max()/E.max();out.append([round(t+x,3),round(t+y,3),q,round(float(en),2)])
    lines[n]=dict(t=t,end=round(t+len(a)/r,3),v=out)
    dry[n]=resample_poly(a,2,1)
json.dump(lines,open('lines.json','w'))
def put(b,s,t,g=1.):
    i=int(t*SR);s=s[:max(0,N-i)];b[i:i+len(s)]+=s*g
def bp(x,lo,hi,o=3):return sosfilt(butter(o,[lo,hi],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2):return sosfilt(butter(o,f,fs=SR,output='sos'),x)
def ir(d,f):n=int(d*SR);return lp(rng.standard_normal(n)*np.exp(-np.arange(n)/SR*6.9/d),f)
norm=lambda x:x/np.sqrt((x**2).sum())
vo=np.zeros(N);wet=np.zeros(N)
for n,a in dry.items():
    if n[0]=='c':
        a=bp(a,350,3000,4);a=np.tanh(a*5)/2.4;a=a+bp(rng.standard_normal(len(a)),500,2500)*.010;g=.62
    elif n in('b1','b2','b3'):a=bp(a,180,6500,2);g=.80     # Bev talks through the intercom
    elif n=='g1':a=bp(a,220,4500,2);g=.72                  # first line comes off a TV signal
    else:g=.86
    put(vo,a,T[n],g)
room=fftconvolve(vo,norm(ir(.35,5000)))[:N]*.13
L=vo+room;R=vo+np.roll(room,331)
# ---------- score
mus=np.zeros((N,2));hz=lambda m:440*2**((m-69)/12)
def ep(m,d,vel=1):   # electric piano
    t=np.arange(int(d*SR))/SR;f=hz(m)*(1+.0012*np.sin(2*np.pi*.9*t))
    p=2*np.pi*np.cumsum(f)/SR;return vel*np.sin(p+1.1*np.exp(-t*5)*np.sin(p)+.25*np.exp(-t*18)*np.sin(14*p))*np.exp(-t*1.5)*np.minimum(1,t/.004)
def bass(m,d):
    t=np.arange(int(d*SR))/SR;p=2*np.pi*hz(m)*t;return (np.sin(p)+.25*np.sin(2*p))*np.exp(-t*2.2)*np.minimum(1,t/.008)
def pm(s,t,g,pan=0):
    i=int(t*SR);s=s[:max(0,N-i)];mus[i:i+len(s),0]+=s*g*(1-pan*.5);mus[i:i+len(s),1]+=s*g*(1+pan*.5)
def brush(d=.14):n=int(d*SR);return bp(rng.standard_normal(n),3000,11000)*np.exp(-np.arange(n)/SR*28)
beat=60/84
ch=[(38,[53,57,60,64]),(43,[53,57,59,64]),(36,[52,55,59,62]),(45,[55,58,61,64])]
mel=[(0,76),(1.5,74),(2,72),(3,69),(4.5,71),(5,72),(6,67),(8,71),(9.5,72),(10,74),(11,67),(12.5,70),(13,69),(14,64)]
def lounge(t0,bars,g,stop=None):
    for b in range(bars):
        r,c=ch[b%4];tb=t0+b*4*beat
        for k,o in enumerate((0,1.67,2.67)):
            if stop and tb+o*beat>=stop:continue
            for j,m in enumerate(c):pm(ep(m,2.2,.8 if k else 1),tb+o*beat+j*.012,.05*g,(-.6+.4*j))
        for o,m in((0,r),(2,r+7),(3.67,r+10)):
            if not(stop and tb+o*beat>=stop):pm(bass(m,.9),tb+o*beat,.13*g)
        for q in range(8):
            o=q/2+(.17 if q%2 else 0)
            if not(stop and tb+o*beat>=stop):pm(brush(),tb+o*beat,(.035 if q%4==2 else .016)*g,.3)
    for o,m in mel:
        if o<bars*4 and not(stop and t0+o*beat>=stop):pm(ep(m,1.8),t0+o*beat,.075*g,.25)
lounge(.55,6,1.,16.55)
i=int(16.5*SR);f=int(.12*SR);keep=mus[:].copy();mus[i:i+f]*=np.linspace(1,0,f)[:,None];mus[i+f:]=0   # phone kills the music
# the turn: sparse high notes over a low held fifth
for t,m in((36.1,76),(37.5,71),(39.9,72),(40.9,67),(42.3,64),(43.6,71),(45.0,67),(48.7,64),(49.6,60)):pm(ep(m,4,.9),t,.085,.2)
tt=np.arange(int(13.5*SR))/SR;pad=sum(np.sin(2*np.pi*hz(m)*tt*(1+d)+d*900) for m in(45,52,57) for d in(-.0015,.0015))
pad=lp(pad,700)*np.minimum(1,tt/3)*np.minimum(1,(13.5-tt)/2);pm(pad,36.2,.018)
lounge(54.6,2,1.25);pm(ep(48,5),54.6,.1)
mus=np.stack([mus[:,k]+fftconvolve(mus[:,k],norm(ir(1.1,3500)))[:N]*.25 for k in(0,1)],1)
# ---------- effects
fx=np.zeros((N,2))
def pf(s,t,g,pan=0):
    i=int(t*SR);s=s[:max(0,N-i)];fx[i:i+len(s),0]+=s*g*(1-pan*.6);fx[i:i+len(s),1]+=s*g*(1+pan*.6)
def ring(d=1.1,base=1180):
    t=np.arange(int((d+.5)*SR))/SR;s=np.zeros(len(t));k=0
    while k/22<d:
        i=int(k/22*SR);u=t[:len(t)-i];f=base*(1 if k%2 else 1.19)
        s[i:]+=(np.sin(2*np.pi*f*u)+.6*np.sin(2*np.pi*f*2.41*u)+.3*np.sin(2*np.pi*f*3.9*u))*np.exp(-u*11);k+=1
    return s
def click(f=1800,d=.03):t=np.arange(int(d*SR))/SR;return np.sin(2*np.pi*f*t)*np.exp(-t*220)+rng.standard_normal(len(t))*.5*np.exp(-t*400)
pf(ring(1.0),16.6,.085,.2);pf(ring(.9),18.75,.05,.2)
pf(click(1300),19.55,.5);pf(click(700,.05),41.55,.4)
for t in(41.9,42.45):   # line drops
    u=np.arange(int(.28*SR))/SR;pf((np.sin(2*np.pi*480*u)+np.sin(2*np.pi*620*u))*np.minimum(1,np.minimum(u,.28-u)/.01),t,.035)
pf(click(900,.05),49.2,.3,.4)
TL=[50.7,51.35,51.85,52.25,52.58,52.86,53.1,53.32]
for j,t in enumerate(TL):
    pf(click(2100),t,.35);pf(ring(max(.3,54.35-t),[784,988,1175,1480,1319,1760,1568,1976][j]),t+.05,.026,(-1)**j*.6)
i=int(54.45*SR);fx[i:i+400]*=np.linspace(1,0,400)[:,None];fx[i+400:]=0
hum=(np.sin(2*np.pi*60*np.arange(N)/SR)+.5*np.sin(2*np.pi*120*np.arange(N)/SR))*.0035
wind=lp(rng.standard_normal(N),420)*(1+.6*np.sin(2*np.pi*.17*np.arange(N)/SR));tm=np.arange(N)/SR
g=np.interp(tm,[0,5.5,5.7,54.4,54.6,60],[1,1,.12,.12,1,.9]);amb=hum+wind*.05*g
fx=np.stack([fx[:,k]+fftconvolve(fx[:,k],norm(ir(.5,6000)))[:N]*.2+amb for k in(0,1)],1)
# duck music under dialogue
env=np.convolve(np.abs(vo),np.ones(7200)/7200,'same');duck=1/(1+env*9)
out=np.stack([L,R],1)+mus*duck[:,None]*1.15+fx
out*=np.interp(tm,[0,.4,58.6,60],[0,1,1,0])[:,None]
out=np.tanh(out*1.25/np.percentile(np.abs(out),99.9)*.8);out*=.89/np.abs(out).max()
sf.write('mix.wav',out,SR);print('peak',np.abs(out).max(),'rms',np.sqrt((out**2).mean()))
