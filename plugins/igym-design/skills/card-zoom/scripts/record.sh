#!/bin/zsh
# record.sh start <simulator name or UDID> <video.mp4> [display]
# record.sh stop <video.mp4>
# Records a simulator. On an iPhone Duo, display 1 is the outer screen and 3 the inner one.
# Video of the inner screen is rotated by a quarter turn while it is held in landscape.
set -eu
case ${1:-} in
start)
  xcrun simctl io $2 recordVideo --codec h264 --force ${4:+--display=$4} $3 > $3.log 2>&1 &
  echo $! > $3.pid
  for i in {1..30}; do grep -q "Recording started" $3.log && break; sleep 0.2; done
  cat $3.log ;;
stop)
  pid=$(cat $2.pid); kill -INT $pid
  for i in {1..50}; do kill -0 $pid 2>/dev/null || break; sleep 0.2; done
  cat $2.log; rm -f $2.pid $2.log ;;
*) echo "usage: record.sh start <simulator> <video.mp4> [display] | stop <video.mp4>"; exit 2 ;;
esac
