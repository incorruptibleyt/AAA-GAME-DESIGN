"""Reads Godot's stores of ready-made graphics programs (user://shader_cache) and compares two.

python3 shader_cache.py DIR_A DIR_B : how many shaders and programs each has, and what only one has.
A program is (variant, lights): variant 0 colour, 1 colour drawn many at once, 2 depth, 3 depth many
at once; the lights are bits of the Compatibility renderer's "specialization" (bit 1 no directional
light, 2 no omni light, 3 no spotlight, 21 first pass, 22 a light's own pass).
"""
import sys,os,struct
def load(root):
    d={}
    for dp,_,fs in os.walk(root):
        if 'shader_cache' not in dp: continue
        for f in fs:
            b=open(os.path.join(dp,f),'rb').read()
            if b[:4]!=b'GLSC': print('hdr',b[:8]); continue
            o=8; n=struct.unpack_from('<I',b,o)[0]; o+=4
            for v in range(n):
                c=struct.unpack_from('<I',b,o)[0]; o+=4
                for _ in range(c):
                    k,sz=struct.unpack_from('<QI',b,o); o+=12
                    if sz==0: continue
                    o+=4+sz
                    d.setdefault((dp.split('/')[-2],f[:10]),set()).add((v,k))
    return d
if __name__=='__main__':
    a,b=load(sys.argv[1]),load(sys.argv[2])
    na=sum(map(len,a.values())); nb=sum(map(len,b.values()))
    print('A shaders',len(a),'programs',na,'| B shaders',len(b),'programs',nb)
    miss=[(s,x) for s in a for x in a[s] if x not in b.get(s,())]; add=[(s,x) for s in b for x in b[s] if x not in a.get(s,())]
    print('only A',len(miss),'only B',len(add), 'shaders only A',len(set(a)-set(b)),'only B',len(set(b)-set(a)))
    from collections import Counter
    print('missing (variant,spec):',Counter(x for _,x in miss).most_common(20)); print('added:',Counter(x for _,x in add).most_common(20))
