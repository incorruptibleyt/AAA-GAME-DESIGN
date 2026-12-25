# The Glutton's voice (Bone Feast): made from nothing but numbers. Writes audio/sfx/<name>_<i>.ogg
import numpy as np, subprocess, sys, os
SR=44100; rng=np.random.default_rng(7)
out=sys.argv[1]
def env(n,a,d): 
    t=np.arange(n)/SR; T=n/SR
    return np.minimum(1,t/a)*np.minimum(1,np.maximum(0,(T-t))/d)
def reson(x,f,bw):
    # a two-pole ring at f (Hz, may move), bandwidth bw
    y=np.zeros_like(x); f=np.broadcast_to(f,x.shape); r=np.exp(-np.pi*bw/SR); a1=2*r*np.cos(2*np.pi*f/SR); a2=-r*r; g=(1-r)
    y1=y2=0.0
    for i in range(len(x)):
        v=g*x[i]+a1[i]*y1+a2*y2; y[i]=v; y2=y1; y1=v
    return y
def noise(n): return rng.uniform(-1,1,n)
def voice(T,f0,rough,forms,breath=.15):
    n=int(T*SR); t=np.arange(n)/SR
    f=np.interp(t/T,np.linspace(0,1,len(f0)),f0)
    # flutter: a throat that flaps, never quite in time
    g=np.arange(0,T+.05,.02); fl=np.interp(t,g,1+rough*rng.uniform(-1,1,len(g)))
    ph=np.cumsum(f*fl)/SR
    p=(ph%1); src=np.where(p<.35,np.sin(np.pi*p/.35),0)-.3
    g=np.arange(0,T+.05,.031); amp=1-rough*.9*np.interp(t,g,rng.random(len(g)))
    src=src*amp+breath*noise(n)*(src>0)
    y=np.zeros(n)
    for (fa,bw,g) in forms:
        fr=np.interp(t/T,np.linspace(0,1,len(fa)),fa); y+=g*reson(src,fr,bw)
    return y
def save(name,i,x,peak=.8):
    x=np.tanh(x/np.max(np.abs(x))*1.6); x=x/np.max(np.abs(x))*peak
    p=f'{out}/{name}_{i}.ogg'
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','4',p],input=x.astype('f4').tobytes(),check=True)
    print(name,i,round(len(x)/SR,2))
for i in range(3):   # burp
    T=.85+.15*i; y=voice(T,[95+6*i,72,64,58],.32,[([420,620,520,380],90,1.0),([900,1050,980,800],120,.55),([2300,2500,2300],220,.12)])
    save('burp',i,y*env(len(y),.02,.16))
for i in range(2):   # his roar: deeper, longer, with a chest under it
    T=1.35; n=int(T*SR); y=voice(T,[62,88-4*i,80,54],.38,[([500,780,700,420],110,1.0),([1000,1300,1150,850],150,.7),([2500],260,.2)],.3)
    t=np.arange(n)/SR; y=y/np.max(np.abs(y))+.45*np.sin(2*np.pi*np.cumsum(np.interp(t/T,[0,.3,1],[48,60,38]))/SR)
    save('roar_glutton',i,y*env(n,.05,.35),.9)
for i in range(3):   # chomp: a bite through bones, cracks inside a wet clap
    T=.24; n=int(T*SR); t=np.arange(n)/SR; y=np.zeros(n)
    for k in range(9):
        at=int(n*min(.7,abs(rng.normal(.12,.14)))); m=n-at; f=rng.uniform(900,3400)
        y[at:]+=rng.uniform(.4,1)*np.exp(-np.arange(m)/SR*rng.uniform(90,220))*(np.sin(2*np.pi*f*np.arange(m)/SR)+.8*noise(m))
    y+=1.3*np.exp(-t*38)*np.sin(2*np.pi*(150-160*t)*t)+.5*reson(noise(n),700.,300)*np.exp(-t*30)*8
    save('chomp',i,y*env(n,.002,.05))
for i in range(2):   # gulp: a drop sliding down a throat
    T=.42; n=int(T*SR); t=np.arange(n)/SR
    f=np.interp(t/T,[0,.25,.45,1],[210+20*i,95,330,120]); y=np.sin(2*np.pi*np.cumsum(f)/SR)*np.interp(t/T,[0,.08,.35,.45,.6,1],[0,1,.5,1,.5,0])
    y+=.25*reson(noise(n),f*3,90)*6*np.exp(-t*9); save('gulp',i,y)
for i in range(2):   # choke: three coughs climbing
    y=np.zeros(int(1.0*SR))
    for k in range(3):
        c=voice(.2,[120+25*k,160+20*k,95],.45,[([700,900,600],140,1.),([1500,1700],200,.6)],.7); c=c/np.max(np.abs(c))*env(len(c),.006,.08); at=int((.02+.28*k+.03*i)*SR); y[at:at+len(c)]+=c*(.8+.1*k)
    save('choke',i,y)
