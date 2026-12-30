import sys, subprocess, numpy as np
def load(f):
    raw=subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar','44100','-f','f32le','-'],capture_output=True).stdout
    return np.frombuffer(raw,np.float32)
for f in sys.argv[1:]:
    x=load(f); X=np.abs(np.fft.rfft(x))**2; fr=np.fft.rfftfreq(len(x),1/44100); t=X.sum()+1e-12
    lo=X[fr<150].sum()/t; mid=X[(fr>=150)&(fr<1000)].sum()/t; hi=X[fr>=1000].sum()/t
    rms=20*np.log10(np.sqrt((x**2).mean())+1e-9)
    print(f"{f.split('/')[-1]:28s} {len(x)/44100:4.2f}s low{lo*100:4.0f}% mid{mid*100:4.0f}% high{hi*100:4.0f}% peak{20*np.log10(np.abs(x).max()+1e-9):6.1f} rms{rms:6.1f}")
