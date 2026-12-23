#!/bin/bash
# run.sh TAG SECONDS: installs TAG.apk on the pretend phone, lets the robot play, and notes
# the memory every 10 seconds, pictures, and what the game wrote.
set -u
tag=$1; secs=$2; out=phone_out; mkdir -p "$out"
pkg=com.Bone_Chain_Dungeon_Roguelite.myapp.test
adb uninstall "$pkg" > /dev/null 2>&1
adb install -r "$tag.apk" || exit 1
adb logcat -c
act=$(adb shell cmd package resolve-activity --brief "$pkg" | tail -n1 | tr -d '\r')
echo "$tag: starting $act"
adb shell am start -W -n "$act"
t0=$(date +%s); n=0
while :; do
  sleep 10
  t=$(( $(date +%s) - t0 )); [ $t -ge "$secs" ] && break
  mem=$(adb shell dumpsys meminfo "$pkg" | tr -d '\r')
  line=$(echo "$mem" | grep -E "TOTAL PSS|TOTAL:|Native Heap|EGL mtrack|GL mtrack" | tr -s ' ' | tr '\n' ';' | cut -c1-260)
  rss=$(adb shell "cat /proc/\$(pidof $pkg)/status" 2>/dev/null | tr -d '\r' | grep -E "VmRSS|RssAnon" | tr -s '\t ' ' ' | tr '\n' ' ')
  echo "$tag t=$t $rss | $line" | tee -a "$out/memory.txt"
  n=$((n+1)); [ $((n % 4)) = 1 ] && adb exec-out screencap -p > "$out/${tag}_$(printf %03d $t).png"
done
adb logcat -d > "$out/$tag.logcat.txt"
grep -iE "godot|FATAL|crash|signal|lowmemory|am_kill|am_crash" "$out/$tag.logcat.txt" | grep -vE "GodotFragment|onResume" | cut -c1-260 | tail -n 150 > "$out/$tag.game.txt"
adb shell am force-stop "$pkg"
