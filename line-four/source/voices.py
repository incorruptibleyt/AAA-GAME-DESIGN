import json,re,numpy as np,soundfile as sf,parselmouth
from parselmouth.praat import call
from kokoro_onnx import Kokoro
k=Kokoro('kok/kokoro-v1.0.onnx','kok/voices-v1.0.bin');V=k.get_voice_style
G=.55*V('am_fenrir')+.25*V('am_puck')+.20*V('am_michael')
B=.55*V('af_heart')+.45*V('af_kore')
# name, voice, speed, pitch shift, pitch range, text
L=[('g1',G,1.0,1.03,1.25,"It's two A.M., and you're watching Night Owls! I'm Gil Pruitt."),
('g2',G,1.0,1.04,1.3,"Phones are open!"),
('g3',G,.88,1.0,1.1,"Phones are still open."),
('b1',B,1.0,.95,1.05,"Gil. I sold the tower."),
('g4',G,1.02,1.04,1.3,"My sister Bev, everybody! Huge fan."),
('b2',B,1.0,.95,1.05,"Nobody has called this show in eleven years."),
('b3',B,.92,.96,1.1,"That phone isn't plugged in."),
('g5',G,1.05,1.05,1.3,"Line four! You're on the air!"),
('c1',G,.88,.95,.95,"Hi, Gil. Long-time listener. First-time caller."),
('g6',G,1.0,1.05,1.3,"Great voice!"),
('c2',G,.88,.95,.95,"Thanks. It's yours."),
('c3',G,.90,.95,1.0,"I'm the Gil who took the job in Cleveland."),
('g7',G,.86,1.0,1.1,"Oh. How is Cleveland?"),
('c4',G,.90,.95,1.0,"I have a network show, and two boats."),
('g8',G,1.0,1.06,1.35,"Bev! I have two boats!"),
('b4',B,1.0,.95,1.05,"You get seasick."),
('c5',G,.80,.95,1.05,"Wait. Was that Bev?"),
('g9',G,1.0,1.0,1.1,"Yeah?"),
('c6',G,.76,.94,.95,"She still talks to you?"),
('m1',G,.85,.88,1.0,"Is she there?"),
('m2',G,.82,1.0,1.0,"How is she?"),
('m3',G,.80,.91,1.0,"Is she still funny?"),
('m4',G,.76,.95,.9,"Tell her I'm sorry."),
('b5',B,.98,.95,1.05,"Who was it?"),
('g10',G,.80,.98,.95,"Wrong number."),
('b6',B,.86,.95,1.0,"Fine. One more hour."),
('g11',G,.95,1.02,1.2,"Folks, we're back.")]
def shape(a,r,sh,rg):
    s=parselmouth.Sound(a.astype('float64'),r);m=call(s,'To Manipulation',.01,65,420);p=call(m,'Extract pitch tier')
    med=call(s.to_pitch(.01,65,420),'Get quantile',0,0,.5,'Hertz')
    call(p,'Formula',f'{med*sh}*(self/{med})^{rg}');call([p,m],'Replace pitch tier');return call(m,'Get resynthesis (overlap-add)').values[0]
for n,v,s,sh,rg,t in L:
    a,r=k.create(t,voice=v,speed=s);a=shape(a,r,sh,rg)
    e=np.convolve(np.abs(a),np.ones(480)/480,'same');i=np.where(e>.006)[0];a=a[max(0,i[0]-480):i[-1]+1400]
    a=a/np.sqrt(np.mean(a[np.abs(a)>.02]**2))*.13;a=np.tanh(a*1.2)/1.2
    a[-600:]*=np.linspace(1,0,600);sf.write(f'voice/{n}.wav',a,r);print(n,round(len(a)/r,2),end='  ')
json.dump({l[0]:l[5] for l in L},open('voice/text.json','w'))
