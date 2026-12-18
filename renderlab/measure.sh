#!/usr/bin/env bash
# Run this inside an authorized display session (never start an X server here).
# Set WUGANG_IMPORT_FIRST=1 only on a disposable or writable project source.
set -euo pipefail
if (( $# != 2 )); then echo "usage: $0 gl|forward|harbor /absolute/output-dir" >&2; exit 2; fi
tier="$1"; output="$2"
[[ "$output" == /* ]] || { echo "Absolute output directory required."; exit 2; }
root="${WUGANG_PROJECT:-$(cd -- "$(dirname -- "$0")/.." && pwd)}"
case "$tier" in
  gl) renderer=gl_compatibility; driver=opengl3; flags=();;
  forward) renderer=forward_plus; driver=vulkan; flags=();;
  harbor) renderer=forward_plus; driver=vulkan; flags=(--harbor-look);;
  *) echo "Unknown tier" >&2; exit 2;;
esac
: "${GODOT:=godot}" "${WUGANG_RESOLUTION:=640x360}" "${WUGANG_LAB_TIMEOUT:=240}"
root="$(cd -- "$root" && pwd -P)"
labtools="$(cd -- "$(dirname -- "$0")" && pwd -P)"
mkdir -p "$output"
output="$(cd -- "$output" && pwd -P)"
for old in native.log source.sha256 measurement.json import.log arcade.png landing.png; do
  [[ ! -e "$output/$old" ]] || { echo "Use a fresh run directory; found $output/$old." >&2; exit 2; }
done
# Keep the editor/importer from picking up screenshots as game assets.
case "$output/" in
  "$root/artifacts/"*) touch "$output/.gdignore";;
  "$root/"*) echo "In-project output must be under artifacts/." >&2; exit 2;;
esac
export WUGANG_EXPECT_RENDERER="$renderer" WUGANG_LAB_OUT="$output"
# The caller should supply a disposable XDG_DATA_HOME (never mutate a real
# player's save). Readbacks and PNG writes are outside measured frame intervals.
if [[ -z "${XDG_DATA_HOME:-}" ]]; then echo "Pass an isolated XDG_DATA_HOME." >&2; exit 2; fi
if [[ "${WUGANG_IMPORT_FIRST:-0}" == 1 ]]; then
  timeout "$WUGANG_LAB_TIMEOUT" "$GODOT" --headless --path "$root" --editor --import > "$output/import.log" 2>&1
  if grep -E 'SCRIPT ERROR|SHADER ERROR|(^|[[:space:]])ERROR:' "$output/import.log"; then exit 1; fi
fi
before="$(python3 "$labtools/fingerprint.py" "$root")"
rc=0
timeout "$WUGANG_LAB_TIMEOUT" "$GODOT" --path "$root" --audio-driver Dummy \
  --rendering-driver "$driver" --rendering-method "$renderer" --disable-vsync \
  --resolution "$WUGANG_RESOLUTION" --script res://renderlab/run.gd -- --wugang-smoke "${flags[@]}" > "$output/native.log" 2>&1 || rc=$?
cat "$output/native.log"
if (( rc != 0 )); then exit "$rc"; fi
if grep -E 'SCRIPT ERROR|SHADER ERROR|(^|[[:space:]])ERROR:|WUGANG_RENDERLAB_FAIL' "$output/native.log"; then exit 1; fi
grep -Fq "WUGANG_RENDERLAB_OK $renderer " "$output/native.log"
test -s "$output/arcade.png" && test -s "$output/landing.png" && test -s "$output/measurement.json"
after="$(python3 "$labtools/fingerprint.py" "$root")"
[[ "$before" == "$after" ]] || { echo "Runtime source changed during measurement." >&2; exit 1; }
printf '%s\n' "$after" > "$output/source.sha256"
