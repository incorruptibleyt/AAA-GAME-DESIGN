#!/bin/bash
cd /home/user/s/arena; n=$(echo $1 | cut -d' ' -f2); timeout 300 /home/user/s/venv/bin/python bake.py $1 > log/$n.log 2>&1; grep -h "^BAKED\|Error" log/$n.log | head -2 >> done.log
