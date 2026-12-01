"""Sound for the AI version: the AI clip's own score for 0-15.1 s, the game's King roar on top,
then the game's slam/boom/burn on the title card. Usage: python3 mix_ai.py OUT.wav"""
import sys, os, subprocess
S = '/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad'
G = S + '/game'
DUR = 18.1
AI_END = 15.1
CUES = [
    (13.7, 'roar_king_0', 0.55),
    (14.95, 'boom_0', 0.7),
    (15.12, 'slam_0', 1.0), (15.12, 'boom_1', 0.9), (15.2, 'burn_word_0', 0.7),
    (15.68, 'shimmer_0', 0.45),
]

def main():
    out = sys.argv[1]
    ins = ['-i', f'{S}/ai/ai_audio.wav']
    parts = ['[0:a]atrim=0:%.2f,afade=t=out:st=%.2f:d=0.35,volume=1.0[m]' % (AI_END, AI_END - 0.35)]
    labels = ['[m]']; k = 1
    for t, name, vol in CUES:
        f = f'{G}/audio/sfx/{name}.ogg'
        if not os.path.exists(f):
            print('missing', name); continue
        ins += ['-i', f]; ms = int(t * 1000)
        parts.append(f'[{k}:a]aresample=44100,aformat=channel_layouts=stereo,volume={vol},adelay={ms}|{ms}[s{k}]')
        labels.append(f'[s{k}]'); k += 1
    parts.append(''.join(labels) + f'amix=inputs={len(labels)}:normalize=0,apad,atrim=0:{DUR},afade=t=out:st={DUR-0.6}:d=0.6,loudnorm=I=-15:TP=-1.5[out]')
    subprocess.run(['ffmpeg', '-v', 'error', '-y'] + ins + ['-filter_complex', ';'.join(parts), '-map', '[out]', '-ar', '44100', out], check=True)

if __name__ == '__main__':
    main()
