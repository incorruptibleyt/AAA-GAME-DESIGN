# fin.py IN OUT [target_rms_db] [hp] : trim, high-pass, soft-limit to a loudness, ceiling -2 dB, fade
import sys, subprocess, numpy as np
from scipy.signal import butter, sosfilt
R=44100
raw=subprocess.run(['ffmpeg','-v','error','-i',sys.argv[1],'-ac','1','-ar',str(R),'-f','f32le','-'],capture_output=True).stdout
x=np.frombuffer(raw,np.float32).astype(np.float64)
tgt=float(sys.argv[3]) if len(sys.argv)>3 else -16; hp=float(sys.argv[4]) if len(sys.argv)>4 else 60
x=sosfilt(butter(2,hp,'hp',fs=R,output='sos'),x)
a=np.abs(x); th=a.max()*0.02; idx=np.where(a>th)[0]; x=x[max(idx[0]-80,0):min(idx[-1]+2000,len(x))]
x=x/np.abs(x).max(); rms=lambda v: np.sqrt((v**2).mean())+1e-9; g=1.0
while 20*np.log10(rms(np.tanh(g*x)/np.tanh(g)))<tgt and g<12: g*=1.15
x=np.tanh(g*x)/np.tanh(g)*10**(-2.0/20)
f=min(int(0.05*R),len(x)//4); x[-f:]*=np.linspace(1,0,f)
subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(R),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',sys.argv[2]],input=x.astype(np.float32).tobytes())
