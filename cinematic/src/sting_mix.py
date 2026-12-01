"""Sound for the startup sting: boss music (a strong beat on the logo slam) + game sfx.
Usage: python3 sting_mix.py OUT.wav DUR"""
import sys, os, subprocess
G = '/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/game'
SLAM = 3.65
MUSIC_AT = 13.98 - SLAM
CUES = [(0.05, 'boom_1', 0.5), (0.1, 'ignite_0', 0.8), (0.3, 'clink_0', 0.8), (0.85, 'clink_1', 0.6),
        (1.45, 'crack_1', 0.6), (1.55, 'ignite_0', 0.9), (1.62, 'ignite_1', 0.7), (2.15, 'roar_king_0', 1.0),
        (SLAM, 'slam_0', 1.0), (SLAM, 'boom_1', 0.9), (SLAM + 0.05, 'burn_word_0', 0.7), (SLAM + 0.55, 'shimmer_0', 0.45)]

def main():
    out, dur = sys.argv[1], float(sys.argv[2])
    ins = ['-i', f'{G}/audio/music/bc_boss.ogg']
    parts = ['[0:a]atrim=%.2f:%.2f,asetpts=PTS-STARTPTS,afade=t=in:st=0:d=0.8,afade=t=out:st=%.2f:d=0.5,volume=0.5[m]'
             % (MUSIC_AT, MUSIC_AT + dur, dur - 0.5)]
    labels = ['[m]']; k = 1
    for t, name, vol in CUES:
        f = f'{G}/audio/sfx/{name}.ogg'
        if not os.path.exists(f):
            print('missing', name); continue
        ins += ['-i', f]; ms = int(t * 1000)
        parts.append(f'[{k}:a]aresample=44100,aformat=channel_layouts=stereo,volume={vol},adelay={ms}|{ms}[s{k}]')
        labels.append(f'[s{k}]'); k += 1
    parts.append(''.join(labels) + f'amix=inputs={len(labels)}:normalize=0,apad,atrim=0:{dur},afade=t=out:st={dur-0.4}:d=0.4,loudnorm=I=-15:TP=-1.5[out]')
    subprocess.run(['ffmpeg', '-v', 'error', '-y'] + ins + ['-filter_complex', ';'.join(parts), '-map', '[out]', '-ar', '44100', out], check=True)

if __name__ == '__main__':
    main()
