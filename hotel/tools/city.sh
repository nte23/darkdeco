#!/bin/bash
# Render HOTEL VESPER in the open world (the frames that count), one frame at a time, through
# tools/shot.py (hidden desktop). The other five street buildings are switched off.
# usage: bash hotel/tools/city.sh PREFIX name=x,y,z,yaw,pitch ...   (pitch positive = down)
# frames + logs: screenshots/hotel_work/city/PREFIX_name.png / .log; prints errors + build line.
W=$(cd "$(dirname "$0")/../.." && pwd)
pre=$1; shift
OFF="--extra=--opera=0 --extra=--exchange=0 --extra=--auction=0 --extra=--club=0 --extra=--apartments=0"
mkdir -p $W/screenshots/hotel_work/city
for a in "$@"; do
  n=${a%%=*}; p=${a#*=}
  for i in $(seq 1 15); do c=$(tasklist | grep -ci godot); [ "$c" -le 8 ] && break; sleep 20; done
  (cd $W && python tools/shot.py screenshots/hotel_work/city/${pre}_$n.png --scene openworld --extra=--pose=$p --extra=--ow-labels=0 $OFF --verbose > screenshots/hotel_work/city/${pre}_$n.log 2>&1)
  echo "$n err=$(grep -c ERROR $W/screenshots/hotel_work/city/${pre}_$n.log) $(grep '\[buildings\] hotel' $W/screenshots/hotel_work/city/${pre}_$n.log)"
done
