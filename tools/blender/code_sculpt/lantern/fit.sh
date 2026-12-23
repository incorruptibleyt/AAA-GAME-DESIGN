#!/bin/bash
# fit.sh NAME.. : 2048 sheets -> the 1536/768/384 the game gets
cd "$(dirname "$0")/out"; for n in "$@"; do python3 - $n <<'P'
import sys,os; from PIL import Image; n=sys.argv[1]
for k,s,q in (('diffuse',1536,90),('normal',768,90),('glow',384,86)):
    im=Image.open(f'{n}_{k}.png').convert('RGB').resize((s,s),Image.LANCZOS); im.save(f'{n}_{k}.webp',quality=q,method=6); print(n,k,os.path.getsize(f'{n}_{k}.webp'))
P
done
