#!/bin/bash
# film.sh shot seconds [sub]  -> $S/film/<shot>/f*.png (usable frames only, 30 fps)
S=/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad
shot=$1; secs=$2; sub=${3:-1}; fps=$((30*sub))
raw=$S/film/raw_$shot; out=$S/film/$shot; mkdir -p $raw $out; rm -f $raw/f*.png $out/f*.png
n=$(python3 -c "print(int($secs*$fps)+30*$sub)")
cd $S/game && XDG_DATA_HOME=$S/xf_$shot timeout 7000 xvfb-run -a -s "-screen 0 1200x2000x24" godot --rendering-driver opengl3 --write-movie $raw/f.png --fixed-fps $fps --quit-after $n -- cinema shot=$shot sub=$sub len=$secs > $raw/log.txt 2>&1
b=$(grep -o 'begin at frame [0-9]*' $raw/log.txt | grep -o '[0-9]*$')
[ -z "$b" ] && { echo "FAILED $shot"; exit 1; }
if [ $sub -gt 1 ]; then
  ffmpeg -v error -y -start_number $((b+1)) -i $raw/f%08d.png -vf "tmix=frames=$sub,select='not(mod(n+1\,$sub))'" -vsync 0 -start_number 0 $out/f%08d.png
else
  python3 - "$raw" "$out" "$b" <<'P'
import sys, glob, shutil
raw, out, b = sys.argv[1], sys.argv[2], int(sys.argv[3])
for i, f in enumerate(sorted(glob.glob(raw + '/f*.png'))[b + 1:]): shutil.move(f, out + '/f%08d.png' % i)
P
fi
rm -f $raw/f*.png
echo "done $shot $(ls $out | wc -l) frames"
