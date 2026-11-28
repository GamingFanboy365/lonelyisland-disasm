#!/bin/sh
# Run one furb_cli "monkey" session with a streamed trace and reduce it to a CDL.
#   tools/cover.sh FURB_CLI ROM SEED FRAMES OUTPREFIX [--load-state FILE] [extra furb_cli args...]
set -e
FB=$1; ROM=$2; SEED=$3; FR=$4; OUT=$5; shift 5
HERE=$(dirname "$0"); ROOT=$HERE/..
[ -x "$ROOT/build/trace_cdl" ] || cc -O2 -o "$ROOT/build/trace_cdl" "$HERE/trace_cdl.c"
REGS=""
if [ "$1" = "--load-state" ]; then REGS="--regs $(python3 "$HERE/state_regs.py" "$2")"; fi
FIFO=$(mktemp -u).fifo; mkfifo "$FIFO"
"$ROOT/build/trace_cdl" "$OUT" $REGS < "$FIFO" &
"$FB" "$ROM" --frames "$FR" --no-save --quiet --trace "$FIFO" \
      --input "$(python3 "$HERE/monkey.py" "$SEED" "$FR")" "$@"
wait; rm -f "$FIFO"
