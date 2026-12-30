# layer.py OLD NEW OUT [hp_new] : old roar (body, soft-saturated) + new AI roar (bite, high-passed)
import sys, subprocess, numpy as np
from scipy.signal import butter, sosfilt
R=44100
def load(f):
    raw=subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(R),'-f','f32le','-'],capture_output=True).stdout
    return np.frombuffer(raw,np.float32).astype(np.float64)
old=load(sys.argv[1]); new=load(sys.argv[2]); out=sys.argv[3]; hp=float(sys.argv[4]) if len(sys.argv)>4 else 150
new=sosfilt(butter(4,hp,'hp',fs=R,output='sos'),new)
old=sosfilt(butter(2,45,'hp',fs=R,output='sos'),old)
old=np.tanh(2.2*old/ (np.abs(old).max()+1e-9))   # harmonics so the body reaches a phone speaker
rms=lambda a: np.sqrt((a**2).mean())+1e-9
new=new*(rms(old)/rms(new))*0.9
n=max(len(old),len(new)); m=np.zeros(n); m[:len(old)]+=old; m[:len(new)]+=new
f=int(0.25*R); m[-f:]*=np.linspace(1,0,f)
m=m/np.abs(m).max()
g=1.0
while 20*np.log10(rms(np.tanh(g*m)/np.tanh(g)))< -15.5 and g<12: g*=1.15
m=np.tanh(g*m)/np.tanh(g)*10**(-2.0/20)
p=subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(R),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',out],input=m.astype(np.float32).tobytes())
