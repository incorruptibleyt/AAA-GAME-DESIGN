import subprocess,numpy as np,sys
SR=44100
def load(f):
    r=subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout
    return np.frombuffer(r,np.float32).reshape(-1,2).copy()
for k in sys.argv[1:]:
    x=load(f'raw_{k}.mp3')
    rms=np.sqrt((x**2).mean(1)); w=SR//2
    env=np.array([rms[i:i+w].mean() for i in range(0,len(rms)-w,w)])
    med=np.median(env)
    # cut a fading end: last half-second block still above 60% of the median
    good=np.where(env>0.6*med)[0]; end=(good[-1]+1)*w
    start=np.where(env>0.6*med)[0][0]*w
    x=x[start:end]; F=int(3.0*SR); N=len(x)
    t=np.linspace(0,np.pi/2,F)[:,None]
    y=x[F:].copy(); y[-F:]=x[N-F:]*np.cos(t)+x[:F]*np.sin(t)
    y*=10**((-14-20*np.log10(np.sqrt((y**2).mean())+1e-9))/20)*0.66  # ~ -20 dB RMS
    y=np.tanh(y*1.2)/1.2
    p=subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-c:a','libvorbis','-q:a','4',f'bc_boss_{k}.ogg'],input=y.astype(np.float32).tobytes())
    print(k,f"start {start/SR:.1f}s end {end/SR:.1f}s loop {len(y)/SR:.1f}s endfade {env[-6:].mean()/med:.2f}")
