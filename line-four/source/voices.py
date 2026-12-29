import sys,json
from kokoro_onnx import Kokoro
import soundfile as sf, numpy as np
k=Kokoro('kok/kokoro-v1.0.onnx','kok/voices-v1.0.bin')
print('timings',k.has_timings)
G='am_fenrir';B='af_kore'
L=[('g1',G,1.0,"It's two A.M., and you're watching Night Owls! I'm Gil Pruitt."),
('g2',G,.97,"Nobody has called this show in eleven years. So tonight's theme... is patience."),
('b1',B,1.05,"Gil. I sold the tower. Get your coat."),
('g3',G,1.0,"My sister Bev, everybody! Huge fan of the show."),
('b2',B,.97,"That phone isn't plugged in."),
('g4',G,1.08,"Line four! You're on the air!"),
('c1',G,.88,"Hi, Gil. Long-time listener. First-time caller."),
('g5',G,1.0,"Great voice!"),
('c2',G,.88,"Thanks. It's yours. I'm the Gil who took the job in Cleveland."),
('g6',G,.86,"Oh. How's... Cleveland?"),
('c3',G,.88,"Network show. Two boats."),
('g7',G,.98,"Bev! I have two boats!"),
('c4',G,.8,"Wait. Was that Bev?"),
('g8',G,1.0,"Yeah?"),
('c5',G,.76,"She still talks to you?"),
('b3',B,1.0,"Who was it?"),
('g9',G,.82,"Wrong number.")]
for n,v,s,t in L:
    a,r=k.create(t,voice=v,speed=s)
    e=np.convolve(np.abs(a),np.ones(480)/480,'same'); i=np.where(e>.006)[0]; a=a[max(0,i[0]-480):i[-1]+1200]
    a=a/np.abs(a).max()*.8
    sf.write(f'voice/{n}.wav',a,r)
    print(n,round(len(a)/r,2))
import importlib
json.dump({n:t for n,v,s,t in L},open('voice/text.json','w'))
