#!/usr/bin/env bash
# Run a private, real-time PulseAudio null sink without touching system settings.
# Local loopback and a one-use random secret only; no system daemon or microphone.
set -euo pipefail
here="$(cd -- "$(dirname -- "$0")"/../.. && pwd)"
tmp="$(mktemp -d)"
server_pid=""
cleanup() {
  if [[ -n "$server_pid" ]]; then kill "$server_pid" 2>/dev/null || true; wait "$server_pid" 2>/dev/null || true; fi
  rm -rf -- "$tmp"
}
trap cleanup EXIT
export XDG_DATA_HOME="$tmp/data" XDG_CACHE_HOME="$tmp/cache" XDG_CONFIG_HOME="$tmp/config" XDG_RUNTIME_DIR="$tmp/run" PULSE_RUNTIME_PATH="$tmp/run/pulse" PULSE_COOKIE="$tmp/cookie"
mkdir -m 700 -p "$XDG_RUNTIME_DIR" "$PULSE_RUNTIME_PATH" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
port="$(python3 -c 'import socket; s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1]);s.close()')"
export PULSE_SERVER="tcp:127.0.0.1:$port"
head -c 256 /dev/urandom > "$PULSE_COOKIE"; chmod 600 "$PULSE_COOKIE"
head -c 256 /dev/urandom > "$tmp/wrong-cookie"; chmod 600 "$tmp/wrong-cookie"
cat > "$tmp/null.pa" <<PA
load-module module-null-sink sink_name=wugang_test rate=48000 channels=2
load-module module-native-protocol-tcp listen=127.0.0.1 port=$port auth-cookie=$PULSE_COOKIE auth-anonymous=0
set-default-sink wugang_test
PA
pulseaudio --daemonize=no --use-pid-file=no --disable-shm=yes --exit-idle-time=-1 -n --file="$tmp/null.pa" --log-target="file:$tmp/pulse.log" &
server_pid=$!
for _i in $(seq 1 25); do pactl info >"$tmp/info" 2>/dev/null && break; sleep 0.12; done
grep -q 'Default Sink: wugang_test' "$tmp/info" || { cat "$tmp/pulse.log"; exit 1; }
if PULSE_COOKIE="$tmp/wrong-cookie" pactl info >/dev/null 2>&1; then echo "Unexpected unauthenticated local test endpoint"; exit 1; fi
# Uses shipped actor/camera/boots and bus output; only the inspection bus is sampled.
LC_ALL=C timeout 35 "${GODOT:-godot}" --path "$here" --display-driver headless --audio-driver PulseAudio --max-fps 120 --script "${WUGANG_MIX_SCRIPT:-res://foley/tests/mix_capture.gd}" -- "${@---wugang-smoke}"
