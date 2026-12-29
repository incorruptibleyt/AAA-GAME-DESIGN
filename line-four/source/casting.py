import sys,time,torch,soundfile as sf
torch.set_num_threads(2)
from qwen_tts import Qwen3TTSModel
who=sys.argv[1];seeds=[int(x) for x in sys.argv[2:]]
P=dict(gil=("Well, good evening, Night Owls! It's two in the morning, I'm Gil Pruitt, and boy, have we got a show for you tonight! Oh. Oh, that's a great voice. So, how's the family? Good? Good. That's... that's really good to hear. You know, I should have called. I thought about it. I'm sorry. I really am.",
"An American man in his late fifties, a small-town late-night TV host who never made it big. Warm, slightly raspy, lived-in baritone with a smile in it. Very natural and human, like a real actor in an animated comedy, never like an announcer reading. He starts with big corny showman energy, then becomes chatty and a little thrown, and finally drops to a quiet, regretful, almost whispered honesty."),
bev=("Gil. Nobody watches this. You know that, right? It's raining, I've been driving since ten, and you're wearing the brown suit again. No. No, I'm not mad. I'm tired. Who was that on the phone? Okay, fine. Move over. I'll stay for one more hour.",
"An American woman in her late forties, the practical younger sister of a failed TV host. Dry, deadpan, low and slightly husky voice, tired but fond underneath. Very natural, casual and human, like a real actress in an animated comedy, understated, with small sighs and real pauses, never like an announcer reading."))[who]
t=time.time();m=Qwen3TTSModel.from_pretrained('models/VoiceDesign',device_map='cpu',dtype=torch.bfloat16);print('load',time.time()-t,flush=True)
for s in seeds:
    torch.manual_seed(s);t=time.time();w,r=m.generate_voice_design(text=P[0],language='English',instruct=P[1],max_new_tokens=500)
    sf.write(f'cast/{who}{s}.wav',w[0],r);print(who,s,'sec',round(len(w[0])/r,1),'took',round(time.time()-t),flush=True)
