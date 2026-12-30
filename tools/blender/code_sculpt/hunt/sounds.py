# Hunter's Week: the Bone Stag's bellow, hooves, a tree that cracks and falls, the hunting horn, ghost hounds. Made from nothing but numbers.
# python sounds.py OUTDIR  -> <name>_<i>.ogg
import sys,os,io,contextlib
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','feast','sounds.py')).read().split("for i in range(3):   # burp")[0]
exec(src)
def tail(y,wet=.35,ms=(47,71,113,167,233,310),fall=.62):    # a big hollow room behind it
    n=len(y)+int(.75*SR); o=np.zeros(n); o[:len(y)]=y
    for k,m in enumerate(ms):
        d=int(m*SR/1000); g=wet*fall**k; w=np.zeros(n); w[d:min(n,d+len(y))]=y[:min(len(y),n-d)]
        w=np.convolve(w,np.ones(14+6*k)/(14+6*k),'same'); o+=g*w
    return o*np.minimum(1,np.arange(n)[::-1]/(SR*.25))
def sweep(f): return np.sin(2*np.pi*np.cumsum(f)/SR)
for i in range(2):      # the bellow: a hollow groan that climbs, breaks and sinks, a stag's in the rut
    T=1.5; f0=[140,205+12*i,262+14*i,250,196,132]; y=voice(T,f0,.16,[([380,560,640,600,420],80,1.0),([820,1050,1180,1000,760],120,.7),([2300,2500,2300],240,.14)],.22)
    n=len(y); t=np.arange(n)/SR; y=y/np.max(np.abs(y)); f=np.interp(t/T,np.linspace(0,1,6),f0)
    y+=.30*sweep(f*2.01)*np.interp(t/T,[0,.3,.6,1],[0,1,.7,0])+.35*sweep(f*.5)
    S=np.fft.rfft(y); S[np.fft.rfftfreq(n,1/SR)<70]=0; y=np.fft.irfft(S,n)     # (nothing a phone cannot play)
    save('bellow',i,tail(y*env(n,.07,.4)),.9)
for i in range(3):      # one beat of the gallop: two hooves on earth
    T=.22; n=int(T*SR); t=np.arange(n)/SR; y=np.zeros(n)
    for at,g in ((0,1.),(.062+.012*i,.7)):
        k=int(at*SR); s=t[:n-k]; y[k:]+=g*(np.exp(-s*34)*np.sin(2*np.pi*(118-9*i-190*s)*s)+.35*np.exp(-s*130)*noise(n-k)+.25*np.exp(-s*70)*np.sin(2*np.pi*(520+60*i)*s))
    save('hoof',i,y*env(n,.002,.05),.8)
def cracks(n,m,a,b,lo,hi):
    y=np.zeros(n)
    for _ in range(m):
        k=int(rng.uniform(a,b)*SR); q=n-k
        if q<=0: continue
        s=np.arange(q)/SR; f=rng.uniform(lo,hi); y[k:]+=rng.uniform(.3,1)*np.exp(-s*rng.uniform(60,190))*(np.sin(2*np.pi*f*s)+.9*noise(q))
    return y
for i in range(2):      # antlers into a trunk: a blow, then the wood splits
    T=.75; n=int(T*SR); t=np.arange(n)/SR; y=1.6*np.exp(-t*22)*np.sin(2*np.pi*(105-60*t)*t)+cracks(n,16,.0,.16,420,2600)+.6*cracks(n,14,.12,.5,700,3400)
    save('antler_hit',i,tail(y*env(n,.001,.2),.25),.9)
for i in range(2):      # a tree goes over: a long creak that speeds up, then the crash and its leaves
    T=1.55; n=int(T*SR); t=np.arange(n)/SR; y=np.zeros(n); at=.0; gap=.085
    while at<.80:       # (wood that creaks is a row of small slips, closer and closer)
        k=int(at*SR); s=np.arange(n-k)/SR; f=rng.uniform(260,340)*(1+.5*at); y[k:]+=.45*np.exp(-s*70)*(np.sin(2*np.pi*f*s)+.6*np.sin(2*np.pi*f*2.7*s)); at+=gap; gap=max(.012,gap*.87)
    k=int(.84*SR); s=np.arange(n-k)/SR; y[k:]+=2.1*np.exp(-s*13)*np.sin(2*np.pi*(74-30*s)*s)+1.0*cracks(n-k,22,0,.25,300,2200); lv=noise(n-k)*np.interp(s,[0,.03,.25,.7],[0,1,.35,0]); y[k:]+=.45*(lv-np.convolve(lv,np.ones(9)/9,'same'))
    save('treefall',i,tail(y*env(n,.004,.25),.25),.9)
def brass(T,f,bright=1.):       # a horn: many harmonics that open with the breath
    n=int(T*SR); t=np.arange(n)/SR; f=np.interp(t,np.linspace(0,T,len(f)),f)*(1+.006*np.sin(2*np.pi*5.3*t)*np.clip(t/.4,0,1)); a=np.interp(t,[0,.05,.16,T-.18,T],[0,1.,.85,.8,0]); y=np.zeros(n)
    for h in range(1,13): y+=np.sin(2*np.pi*np.cumsum(f*h)/SR+h*.3)*(a**(1+.25*h))*bright**h/h**.85*np.exp(-((f*h-620)/1500)**2)
    return y+.03*noise(n)*a
for i in range(2):      # the hunt is on: low, low, high and long
    b=[196.,196.,294.,294.] if i==0 else [220.,220.,330.,330.]; parts=[(0,.20,[b[0]]*2),(.24,.20,[b[1]]*2),(.48,1.05,[b[2]*.97,b[2],b[3],b[3]*.985])]; y=np.zeros(int(1.6*SR))
    for at,T,f in parts: q=brass(T,f); k=int(at*SR); y[k:k+len(q)]+=q
    save('horn',i,tail(y,.45),.85)
for i in range(3):      # a ghost hound: a far, airy howl
    T=.85+.12*i; n=int(T*SR); t=np.arange(n)/SR; f=np.interp(t/T,[0,.18,.55,.8,1],[300+30*i,520+40*i,560+45*i,500,360]); y=(sweep(f)+.35*sweep(f*2.0)+.12*sweep(f*3.01))*np.interp(t/T,[0,.12,.7,1],[0,1,.8,0])+.5*reson(noise(n),f,60)*7
    save('hound',i,tail(y*env(n,.05,.25),.5),.75)
