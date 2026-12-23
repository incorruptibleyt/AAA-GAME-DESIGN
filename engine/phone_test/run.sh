#!/bin/bash
# run.sh TAG SECONDS: installs TAG.apk on the pretend phone, lets the robot play, and notes
# the memory every 10 seconds, pictures, and what the game and Android wrote. Stops early when
# the game is gone, and says why.
set -u
tag=$1; secs=$2; out=phone_out; mkdir -p "$out"
pkg=com.Bone_Chain_Dungeon_Roguelite.myapp.test
adb uninstall "$pkg" > /dev/null 2>&1
adb install -r "$tag.apk" || exit 1
adb logcat -G 16M; adb logcat -c
act=$(adb shell cmd package resolve-activity --brief "$pkg" | tail -n1 | tr -d '\r')
echo "$tag: starting $act"
adb shell am start -W -n "$act"
t0=$(date +%s); n=0
while :; do
  sleep 10
  t=$(( $(date +%s) - t0 )); [ $t -ge "$secs" ] && break
  pid=$(adb shell pidof "$pkg" | tr -d '\r')
  if [ -z "$pid" ]; then echo "$tag t=$t the game is gone" | tee -a "$out/memory.txt"; break; fi
  rss=$(adb shell "cat /proc/$pid/status" | tr -d '\r' | grep -E "VmRSS|RssAnon" | tr -s '\t ' ' ' | tr '\n' ' ')
  mem=$(adb shell dumpsys meminfo "$pkg" | tr -d '\r' | grep -E "TOTAL PSS|Native Heap:|Graphics:" | tr -s ' ' | tr '\n' ';' | cut -c1-200)
  echo "$tag t=$t $rss | $mem" | tee -a "$out/memory.txt"
  n=$((n+1)); [ $((n % 4)) = 1 ] && adb exec-out screencap -p > "$out/${tag}_$(printf %03d $t).png"
done
adb shell dumpsys activity exit-info "$pkg" > "$out/$tag.exits.txt"; grep -E "reason=|description=|rss=" "$out/$tag.exits.txt" | head -n 8
# Then the game is closed the hard way and opened again: does it hear why from Android?
adb shell am force-stop "$pkg"; sleep 2
adb shell am start -W -n "$act" > /dev/null; sleep 60
adb logcat -b all -d > "$out/$tag.logcat.txt"
grep -h "Android says" "$out/$tag.logcat.txt" | tail -n 2 | tee -a "$out/memory.txt"
grep -iE "godot|FATAL|crash|signal|lowmemory|am_kill|am_crash|has died|DEBUG  *:" "$out/$tag.logcat.txt" | grep -vE "GodotFragment|onResume" | cut -c1-260 > "$out/$tag.game.txt"
adb shell am force-stop "$pkg"
exit 0
