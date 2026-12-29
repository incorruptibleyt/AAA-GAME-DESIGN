import sys,time,json,os,torch,soundfile as sf,numpy as np
torch.set_num_threads(2)
from qwen_tts import Qwen3TTSModel
cfg=json.load(open('refs.json'));seeds=[int(x) for x in sys.argv[2].split(',')];names=sys.argv[1].split(',')
m=Qwen3TTSModel.from_pretrained('models/Base',device_map='cpu',dtype=torch.bfloat16);os.makedirs('take',exist_ok=True)
pr={};L=cfg['lines']
def pmt(k):
    if k not in pr:
        f,a,b,t=cfg['refs'][k];w,r=sf.read(f,dtype='float32');pr[k]=m.create_voice_clone_prompt(ref_audio=(w[int(a*r):int(b*r)],r),ref_text=t)[0]
    return pr[k]
emb=lambda w,r:np.array(m.create_voice_clone_prompt(ref_audio=(w,r),x_vector_only_mode=True)[0].ref_spk_embedding.float().cpu()).ravel()
R={}
for s in seeds:
    for i in range(0,len(names),5):
        N=names[i:i+5];torch.manual_seed(s*100+i);t=time.time()
        W,r=m.generate_voice_clone(text=[L[n][1] for n in N],language=['English']*len(N),voice_clone_prompt=[pmt(L[n][0]) for n in N],max_new_tokens=90)
        for n,w in zip(N,W):
            sf.write(f'take/{n}_{s}.wav',w,r);k=L[n][0];v=emb(np.asarray(w,dtype='float32'),r);q=R.setdefault(k,np.array(pr[k].ref_spk_embedding.float().cpu()).ravel());json.dump(float(v@q/np.linalg.norm(v)/np.linalg.norm(q)),open(f'take/{n}_{s}.json','w'))
        print(s,N,round(time.time()-t),flush=True)
