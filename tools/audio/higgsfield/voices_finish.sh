# proc.sh NAME: trims silence, evens loudness, bosses get a darker, roomier voice
# (Jan 1 2027: the fade was "afade=t=out:st=0", which faded the line out 10 ms after it started, so every file was a click and then silence. The end fade now runs on the reversed clip.)
n=$1; f=raw/$n.mp3
trim="silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse"
case $n in
 taunt_*) fx="$trim,asetrate=44100*0.88,aresample=44100,atempo=1.08,highpass=f=90,aecho=0.8:0.5:45|90:0.25|0.15,loudnorm=I=-16:TP=-2" ;;
 vo_*) fx="$trim,highpass=f=80,aecho=0.8:0.4:60:0.2,loudnorm=I=-16:TP=-2" ;;
 *) fx="$trim,highpass=f=90,loudnorm=I=-17:TP=-2" ;;
esac
ffmpeg -v error -y -i $f -af "$fx,areverse,afade=t=in:d=0.01,areverse,apad=pad_dur=0.05" -ar 44100 -ac 1 -c:a libvorbis -q:a 4 out/$n.ogg
