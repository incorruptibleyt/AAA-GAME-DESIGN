# hitlayer.py OLDHIT CRACK OUT : keeps Jesse's chosen hit, adds a crisp crack on top
import sys, subprocess, numpy as np
from scipy.signal import butter, sosfilt
R=44100
def load(f):
    raw=subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(R),'-f','f32le','-'],capture_output=True).stdout
    return np.frombuffer(raw,np.float32).astype(np.float64)
o=load(sys.argv[1]); c=load(sys.argv[2])
c=sosfilt(butter(4,1500,'hp',fs=R,output='sos'),c)
a=np.abs(c); i0=np.where(a>a.max()*0.1)[0][0]; c=c[i0:i0+int(0.18*R)]
c*=np.exp(-np.arange(len(c))/(0.05*R))
rms=lambda v: np.sqrt((v**2).mean())+1e-9
c=c*(rms(o[:len(c)])/rms(c))*0.55
m=o.copy(); m[:len(c)]+=c
m=m*rms(o)/rms(m)*1.12; L=10**(-3/20); m=np.tanh(m/L)*L   # about 1 dB louder, soft ceiling -3 dB
subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(R),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',sys.argv[3]],input=m.astype(np.float32).tobytes())
