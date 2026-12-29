# picks one take per line, trims it, tightens it slightly where the cut needs it, and matches levels
import json,subprocess,numpy as np,soundfile as sf
P=dict(g1=(2,1.05),g2=(3,1),g3=(1,1),b1=(3,1),g4=(3,1.06),b2=(4,1),b3=(4,1),g5=(6,1),c1=(2,1.05),g6=(6,1),c2=(2,1),c3=(2,1),g7=(1,1.05),c4=(2,1),g8=(1,1),b4=(3,1),c5=(4,1),g9=(8,1),c6=(6,1),m1=(4,1),m2=(4,1),m3=(1,1),m4=(7,1),b5=(5,1),g10=(3,1),b6=(1,1),g11=(2,1))
L=json.load(open('refs.json'))['lines'];T={}
for n,(k,s) in P.items():
    a,r=sf.read(f'take/{n}_{k}.wav',dtype='float32')
    if s!=1:
        a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-f','f32le','-ar',str(r),'-ac','1','-i','-','-af',f'atempo={s}','-f','f32le','-'],input=a.tobytes(),capture_output=True).stdout,np.float32)
    a=a/np.abs(a).max();e=np.convolve(np.abs(a),np.ones(480)/480,'same');i=np.where(e>.012)[0];a=a[max(0,i[0]-600):i[-1]+2600].copy();a[:240]*=np.linspace(0,1,240);a[-1800:]*=np.linspace(1,0,1800)
    if n=='g3':   # hold after "Phones..."
        e=np.convolve(np.abs(a),np.ones(480)/480,'same');lo=int(.25*r);q=lo+int(np.argmin(e[lo:int(.75*r)]));f=np.linspace(1,0,480);h=a[:q].copy();h[-480:]*=f;t=a[q:].copy();t[:480]*=f[::-1];a=np.concatenate([h,np.zeros(int(.38*r)),t])
    a=a/np.sqrt(np.mean(a[np.abs(a)>.03]**2))*.125;p=np.abs(a).max()
    if p>.8:a=np.tanh(a/.8)*.8
    sf.write(f'voice/{n}.wav',a,r);T[n]=dict(text=L[n][1],pre=0.);print(n,round(len(a)/r,2),end=' | ')
json.dump(T,open('voice/text.json','w'))
