"""Sound for the opening cinematic: the game's boss music + the game's own sound effects.
Usage: python3 mix.py OUT.wav"""
import sys, subprocess
G = '/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/game'
DUR = 18.5
MUSIC_AT = 4.33   # music time at video 0: puts strong beats on the King's roar (9.65) and the title slam (15.65)
# (time s, sound, volume)
CUES = [
    (0.05, 'boom_1', 0.55), (0.12, 'ignite_0', 0.9), (0.35, 'clink_0', 0.8), (0.9, 'clink_1', 0.5), (0.5, 'crack_2', 0.4),
    (1.55, 'ignite_0', 0.9), (1.9, 'ignite_1', 0.8),
    (4.05, 'hush_0', 0.5), (4.4, 'shimmer_0', 0.45), (4.72, 'shimmer_0', 0.4), (5.05, 'shimmer_0', 0.35), (5.4, 'crack_0', 0.5), (5.62, 'ignite_0', 0.9), (5.68, 'ignite_1', 0.7), (5.75, 'boom_0', 0.4),
    (6.5, 'dash_0', 0.8), (7.0, 'dash_1', 0.8), (7.5, 'dash_2', 0.8), (8.0, 'dash_3', 0.8),
    (8.75, 'crack_1', 0.7), (9.65, 'roar_king_0', 1.0), (9.65, 'boom_0', 0.8), (9.7, 'slam_0', 0.7),
    (11.65, 'dash_1', 0.9), (12.1, 'shoot_rogue_0', 1.0),
    (12.55, 'hit_0', 0.9), (12.55, 'die_0', 0.7), (12.62, 'lash_0', 0.8),
    (12.97, 'hit_1', 0.8), (12.97, 'die_1', 0.6), (13.04, 'lash_1', 0.7),
    (13.39, 'hit_2', 0.8), (13.39, 'die_2', 0.6), (13.46, 'lash_0', 0.7),
    (13.81, 'hit_0', 0.8), (13.81, 'die_3', 0.6), (13.88, 'lash_1', 0.7),
    (14.23, 'hit_1', 0.9), (14.23, 'die_4', 0.7), (14.65, 'boom_2', 0.9),
    (15.6, 'slam_0', 1.0), (15.6, 'boom_1', 0.9), (15.65, 'burn_word_0', 0.7),
]

def main():
    out = sys.argv[1]
    import os
    ins = ['-i', f'{G}/audio/music/bc_boss.ogg']
    parts = ['[0:a]atrim=%.2f:%.2f,asetpts=PTS-STARTPTS,afade=t=in:st=0:d=1.5,afade=t=out:st=%.2f:d=1.2,volume=0.55[m]' % (MUSIC_AT, MUSIC_AT + DUR, DUR - 1.2)]
    labels = ['[m]']
    k = 1
    for t, name, vol in CUES:
        f = f'{G}/audio/sfx/{name}.ogg'
        if not os.path.exists(f):
            print('missing', name); continue
        ins += ['-i', f]
        ms = int(t * 1000)
        parts.append(f'[{k}:a]aresample=44100,aformat=channel_layouts=stereo,volume={vol},adelay={ms}|{ms}[s{k}]')
        labels.append(f'[s{k}]'); k += 1
    parts.append(''.join(labels) + f'amix=inputs={len(labels)}:normalize=0,atrim=0:{DUR},loudnorm=I=-15:TP=-1.5[out]')
    cmd = ['ffmpeg', '-v', 'error', '-y'] + ins + ['-filter_complex', ';'.join(parts), '-map', '[out]', '-ar', '44100', out]
    subprocess.run(cmd, check=True)

if __name__ == '__main__':
    main()
