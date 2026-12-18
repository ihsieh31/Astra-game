#!/usr/bin/env bash
# Private test display only: capture and operate the actual extracted binary.
set -euo pipefail
if (( $# != 2 )) || [[ ! ${DISPLAY:-} =~ ^127\.0\.0\.1:[0-9]+$ || ! -r ${XAUTHORITY:-/nonexistent} ]]; then
    echo "usage: within an authorized private loopback X11 display, capture_linux.sh RELEASE_DIR NEW_CAPTURE_DIR" >&2
    exit 2
fi
archive="$(realpath "$1/Wugang-Linux-x86_64.zip")"
mkdir -- "$2"
out="$(realpath "$2")"
touch "$out/.gdignore"
temp="$(mktemp -d)"
pid=""
cleanup() {
    if [[ -n "$pid" ]]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi
    rm -rf -- "$temp"
}
trap cleanup EXIT
export XDG_DATA_HOME="$temp/user"
mkdir "$XDG_DATA_HOME" "$temp/game" "$temp/frames"
unzip -q "$archive" Wugang.x86_64 Wugang.pck -d "$temp/game"
(
    cd "$temp/game"
    exec ./Wugang.x86_64 --audio-driver Dummy --display-driver x11 --rendering-method gl_compatibility \
        --resolution 720x405 --fixed-fps 24 --quit-after 60 --write-movie "$temp/frames/film.png"
) >"$out/native.log" 2>&1 &
pid=$!
key() {
    python3 - "$1" <<'PY'
import ctypes as c
import re
import subprocess
import sys
import time
x = c.CDLL("libX11.so.6")
t = c.CDLL("libXtst.so.6")
x.XOpenDisplay.restype = c.c_void_p
x.XSetInputFocus.argtypes = (c.c_void_p, c.c_ulong, c.c_int, c.c_ulong)
x.XStringToKeysym.argtypes = (c.c_char_p,)
x.XStringToKeysym.restype = c.c_ulong
x.XKeysymToKeycode.argtypes = (c.c_void_p, c.c_ulong)
x.XKeysymToKeycode.restype = c.c_uint
x.XSync.argtypes = (c.c_void_p, c.c_int)
t.XTestFakeKeyEvent.argtypes = (c.c_void_p, c.c_uint, c.c_int, c.c_ulong)
d = x.XOpenDisplay(None)
assert d, "could not access the private display"
tree = subprocess.check_output(["xwininfo", "-root", "-tree"]).decode()
windows = re.findall(r'^\s*(0x[0-9a-f]+) "MovieWriter:[^"\n]*霧港[^"\n]*":', tree, re.M)
assert len(windows) == 1, "expected only one game capture window"
x.XSetInputFocus(d, int(windows[0], 16), 2, 0)
code = x.XKeysymToKeycode(d, x.XStringToKeysym(sys.argv[1].encode()))
assert code and t.XTestFakeKeyEvent(d, code, 1, 0)
x.XSync(d, 0)
time.sleep(0.25)
assert t.XTestFakeKeyEvent(d, code, 0, 0)
x.XSync(d, 0)
PY
}
count() { find "$temp/frames" -maxdepth 1 -name 'film*.png' -size +2000c | wc -l; }
capture() {
    local target="$1" name="$2"
    for _ in $(seq 1 550); do
        if (( $(count) >= target )); then
            find "$temp/frames" -maxdepth 1 -name 'film*.png' -size +2000c | sort | tail -2 | head -1 |
                xargs -r -I '{}' cp -- '{}' "$out/$name.png"
            test -s "$out/$name.png"
            return
        fi
        kill -0 "$pid" 2>/dev/null || return 3
        sleep .35
    done
    echo "No complete $name frame before deadline" >&2
    return 4
}
capture 5 title
key Return
capture "$(($(count)+8))" harbor
key Escape
capture "$(($(count)+8))" paused
# Bound the wait even if closing the capture stalls after all three readbacks.
for _ in $(seq 1 180); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 1
done
if kill -0 "$pid" 2>/dev/null; then echo "Release did not quit after 60 movie frames" >&2; exit 5; fi
wait "$pid"; pid=""
if grep -Ei '(script |shader )?error:' "$out/native.log"; then exit 6; fi
echo "Three frames saved for visual review: title, Enter into harbor, Escape to pause."
