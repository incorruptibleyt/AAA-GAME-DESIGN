import json,numpy as np,soundfile as sf
from kokoro_onnx import Kokoro
from scipy.signal import butter,sosfilt
k=Kokoro('kok/kokoro-v1.0.onnx','kok/voices-v1.0.bin');G='am_fenrir';B='af_heart';rng=np.random.default_rng(5)
# name, voice, speed, breath in before the line (0-1), text the way a person would say it
L=[('g1',G,1.0,0,"It's two A.M., and you're watching Night Owls! I'm Gil Pruitt."),
('g2',G,1.0,.5,"Phones are open!"),
('g3',G,.86,0,"Phones... are still open."),
('b1',B,.97,.8,"Gil. I sold the tower."),
('g4',G,1.03,0,"My sister Bev, everybody! Huge fan."),
('b2',B,.98,.6,"Gil, nobody has called this show in eleven years."),
('b3',B,.9,0,"Um... that phone isn't plugged in."),
('g5',G,1.08,.7,"Line four! You're on the air!"),
('c1',G,.88,.7,"Hi, Gil. Uh, long-time listener. First-time caller."),
('g6',G,1.0,0,"Oh, great voice!"),
('c2',G,.9,0,"Thanks. It's yours."),
('c3',G,.92,.5,"I'm the Gil who took the job in Cleveland."),
('g7',G,.86,0,"Oh. How is Cleveland?"),
('c4',G,.95,.4,"I've got a network show. Two boats."),
('g8',G,1.04,0,"Bev! I have two boats!"),
('b4',B,.94,0,"You get seasick."),
('c5',G,.84,.6,"Wait. Was that Bev?"),
('g9',G,.95,0,"Yeah?"),
('c6',G,.76,.9,"She still talks to you?"),
('m1',G,.84,0,"Is she there?"),
('m2',G,.8,0,"How is she?"),
('m3',G,.8,0,"Is she still funny?"),
('m4',G,.74,.6,"Tell her I'm sorry."),
('b5',B,.98,0,"Who was it?"),
('g10',G,.8,.9,"Wrong number."),
('b6',B,.86,1.,"Okay, fine. One more hour."),
('g11',G,.92,.6,"Folks, we're back.")]
bp=lambda x,a,b,r:sosfilt(butter(2,[a,b],'band',fs=r,output='sos'),x)
def breath(r,amt,fem):
    d=.26+.16*amt;n=int(d*r);u=np.arange(n)/n;x=rng.standard_normal(n);q=1.18 if fem else 1.
    y=bp(x,350*q,1100*q,r)*.55+bp(x,1500*q,2700*q,r)*.9+bp(x,3200*q,5200*q,r)*.35
    return y/np.abs(y).max()*np.sin(np.pi*u**.75)**1.6*(.012+.024*amt)
T={}
for n,v,s,br,t in L:
    a,r=k.create(t,voice=v,speed=s);e=np.convolve(np.abs(a),np.ones(480)/480,'same');i=np.where(e>.005)[0];a=a[max(0,i[0]-360):i[-1]+1900]
    a=a/np.sqrt(np.mean(a[np.abs(a)>.02]**2))*.125;hi=np.tanh(sosfilt(butter(2,3800,'high',fs=r,output='sos'),a)*6)/6;a=a+hi*.18   # a little air back on top
    a[-900:]*=np.linspace(1,0,900)**1.5;pre=0
    if br:b=breath(r,br,v==B);g=np.zeros(int(.05*r));a=np.concatenate([b,g,a]);pre=(len(b)+len(g))/r
    sf.write(f'voice/{n}.wav',a,r);T[n]=dict(text=t,pre=round(pre,3));print(n,round(len(a)/r-pre,2),round(pre,2),end=' | ')
json.dump(T,open('voice/text.json','w'))
