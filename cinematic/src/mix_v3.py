"""Sound for intro v3 "Wake-Up Call". Times come from edit_v3's timeline.
Usage: python3 mix_v3.py OUT.wav [film|sting]"""
import sys, os, subprocess
sys.path.insert(0, '/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/tools')
import edit_v3 as V
S = V.S
G = S + '/game'
F = 30.0
MUSIC_SLAM = 13.98       # bc_boss.ogg has a strong onset here

def build(mode):
    seg = V.STING_SEG if mode == 'sting' else V.SEG
    st, N = V.starts(seg)
    first = {n: a for n, a, _ in seg}
    T = lambda shot, f: (st[shot] + f - first[shot]) / F
    tl = V.STING_TITLE if mode == 'sting' else V.TITLE_LEN
    dur = (N + tl) / F
    slam = N / F + 0.15
    cues = []      # (time, sfx, volume)
    beds = []      # (file, src_start, at, length, vol, fade_in, fade_out)
    synth = []     # (lavfi source, at, vol)
    if mode == 'film':
        # 1 the King asleep: low drone + snores
        beds.append(('music/bc_abyss.ogg', 0.0, 0.0, T('door_top', 3), 0.40, 0.6, 0.15))
        for t in (0.05, 1.7):        # on the King's inhales (his breathing loop is 2.2 s)
            synth.append(('snore', t, 0.9))
        # 2 the gate bursts, eyes wake in a wave
        g = T('door_top', 3 + 8)
        cues += [(g - 0.05, 'door_1', 1.0), (g, 'boom_0', 0.8), (g + 0.1, 'dash_1', 0.7)]
        for r in range(7):
            cues.append((T('door_top', 30 + int(r * 0.17 * 30)), 'clink_%d' % (r % 3), 0.35 + 0.05 * r))
        beds.append(('music/bc_crypt_fight.ogg', 0.0, g, T('bonk', 0) - g + 0.1, 0.45, 0.2, 0.3))
        # 3 the chain kills four, the fifth is knocked into the pit
        for i in range(5):
            t = T('chain_pit', int((1.05 + i * 0.42) * 30))
            cues += [(t, 'lash_%d' % (i % 3), 0.8), (t + 0.03, 'die_%d' % i, 0.7)]
        cues.append((T('chain_pit', int(2.73 * 30)) + 0.05, 'hit_3', 0.9))
        cues.append((T('chain_pit', 112), 'flutter_0', 0.5))
        # 4 falling past the floors
        cues.append((T('fall', 0), 'dash_0', 0.8))
        for p, s in zip(V.FALL_PASS, ['sandfall_0', 'crystal_rise_0', 'press_0', 'dash_2']):
            cues += [(T('fall', p) - 0.1, 'dash_%d' % (V.FALL_PASS.index(p) % 4), 0.6), (T('fall', p) + 0.15, s, 0.45)]
    b0 = T('bonk', 0) if 'bonk' in st else 0.0
    bt = lambda f: T('bonk', f)
    # 5 bonk: whistle down, BONK, crown rings up and lands, silence, eyes ignite, roar
    cues += [(bt(max(V.BONK_HIT - 14, first['bonk'])), 'dash_3', 0.6), (bt(V.BONK_HIT), 'hit_4', 1.0), (bt(V.BONK_HIT), 'crack_1', 0.9),
             (bt(V.BONK_HIT) + 0.02, 'clink_2', 0.9), (bt(V.BONK_HIT) + 0.15, 'chest_rattle_0', 0.35),
             (bt(V.BONK_HIT + 24), 'coin_0', 0.8), (bt(V.BONK_HIT + 12), 'die_1', 0.5)]
    cues += [(bt(66), 'ignite_0', 0.9), (bt(67), 'ignite_1', 0.7), (bt(V.BONK_ROAR - 4), 'roar_king_0', 1.0),
             (bt(V.BONK_ROAR), 'boom_1', 0.6)]
    if mode == 'film':
        # 6 the Rogue gulps, grins, jumps
        r0 = T('rogue_jump', 0)
        synth.append(('gulp', r0 + 0.6, 0.8))
        beds.append(('music/bc_abyss.ogg', 20.0, r0 - 0.2, 82 / F + 0.2, 0.30, 0.3, 0.2))   # low room tone under the Rogue
        cues += [(r0 + 1.35, 'voice_0', 0.8), (r0 + 1.45, 'voice_2', 0.8), (r0 + 2.05, 'dash_1', 0.8), (r0 + 2.45, 'flutter_1', 0.5)]
    # 7 logo slam on the boss music onset
    cues += [(slam - 0.1, 'slam_0', 1.0), (slam - 0.1, 'boom_1', 0.9), (slam - 0.05, 'burn_word_0', 0.7), (slam + 0.45, 'shimmer_0', 0.45)]
    mlen = dur - (slam - 0.15) + 0.05
    beds.append(('music/bc_boss.ogg', MUSIC_SLAM - 0.15, slam - 0.15 - 0.0, mlen, 0.5, 0.05, 0.5))
    return cues, beds, synth, dur

SYN = {
    # a rattly snore: brown noise, low-passed, swelling on the inhale
    'snore': 'anoisesrc=color=brown:d=1.3:a=0.6,lowpass=f=420,highpass=f=70,tremolo=f=26:d=0.75,'
             "volume='sin(PI*t/1.3)*sin(PI*t/1.3)':eval=frame",
    # gulp: a short downward blip
    'gulp': "aevalsrc='0.6*sin(2*PI*(420*t-1100*t*t))*exp(-18*t)':d=0.16",
}

def main():
    out = sys.argv[1]; mode = sys.argv[2] if len(sys.argv) > 2 else 'film'
    cues, beds, synth, dur = build(mode)
    # a silent base track first, so the mix always starts at 0 and runs the full length
    ins, parts, labels, k = ['-f', 'lavfi', '-i', f'anullsrc=r=44100:cl=stereo:d={dur:.3f}'], ['[0:a]anull[z0]'], ['[z0]'], 1
    for f, ss, t, ln, vol, fi, fo in beds:
        ins += ['-i', f'{G}/audio/{f}']
        ms = int(max(t, 0) * 1000)
        parts.append(f'[{k}:a]aresample=44100,aformat=channel_layouts=stereo,atrim={ss:.3f}:{ss + ln:.3f},asetpts=PTS-STARTPTS,'
                     f'afade=t=in:st=0:d={fi},afade=t=out:st={max(ln - fo, 0):.3f}:d={fo},volume={vol},adelay={ms}|{ms}[b{k}]')
        labels.append(f'[b{k}]'); k += 1
    for name, t, vol in synth:
        ins += ['-f', 'lavfi', '-i', SYN[name]]
        ms = int(max(t, 0) * 1000)
        parts.append(f'[{k}:a]aresample=44100,aformat=channel_layouts=stereo,volume={vol},adelay={ms}|{ms}[y{k}]')
        labels.append(f'[y{k}]'); k += 1
    for t, name, vol in cues:
        f = f'{G}/audio/sfx/{name}.ogg'
        if not os.path.exists(f):
            print('missing', name); continue
        ins += ['-i', f]; ms = int(max(t, 0) * 1000)
        parts.append(f'[{k}:a]aresample=44100,aformat=channel_layouts=stereo,volume={vol},adelay={ms}|{ms}[s{k}]')
        labels.append(f'[s{k}]'); k += 1
    parts.append(''.join(labels) + f'amix=inputs={len(labels)}:normalize=0,apad,atrim=0:{dur:.3f},'
                 f'afade=t=out:st={dur - 0.5:.3f}:d=0.5,loudnorm=I=-15:TP=-1.5[out]')
    subprocess.run(['ffmpeg', '-v', 'error', '-y'] + ins + ['-filter_complex', ';'.join(parts), '-map', '[out]', '-ar', '44100', out], check=True)
    print(mode, 'dur', round(dur, 2), 'cues', len(cues))

if __name__ == '__main__':
    main()
