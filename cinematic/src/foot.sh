#!/bin/bash
# foot.sh name frames args...
n=$1; fr=$2; shift 2
cd /tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/game && XDG_DATA_HOME=/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/xf_$n timeout 5000 xvfb-run -a -s "-screen 0 1200x2000x24" godot --rendering-driver opengl3 --write-movie /tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/foot/$n.avi --fixed-fps 30 --quit-after $fr -- autoplay trailer "$@" > /tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/foot/$n.log 2>&1
echo done $n
