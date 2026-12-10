#!/bin/sh
# usage: [WF_LANG=en|ru|ru_bad] capture.sh <outdir> <secs>   Runs the scenario in debug_on.lua on the private Xwayland :99
# (start it first: Xwayland :99 -geometry WxH -noreset) and saves SHOT screenshots to <outdir>.
DIR="$(cd "$(dirname "$0")" && pwd)"
case "${WF_LANG:-en}" in ru) CFG="$DIR/cfg_ru" ;; ru_bad) CFG="$DIR/cfg_ru_bad" ;; *) CFG="$DIR" ;; esac
rm -f "$CFG/player_storage.bin"
(DISPLAY=:99 SDL_VIDEODRIVER=x11 sh "$DIR/run.sh" "$(( $2 + 4 ))" >/dev/null 2>&1 &)
WF_LOG="$CFG/openmw.log" DISPLAY=:99 uv run --with python-xlib --with pillow python "$DIR/grab.py" "$1" "$2" 2>&1 | grep -E "saved|err|no window"
