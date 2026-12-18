#!/usr/bin/env bash
# Launch full game in a disposable data home. Never reads/writes a player's save.
set -euo pipefail
src="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/wugang-qa.XXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
export XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
export GODOT_SILENCE_ROOT_WARNING=1
mkdir -p "$tmp/game" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
(cd "$src" && tar --exclude=.git --exclude=.godot --exclude=artifacts --exclude=exports -cf - .) | tar -C "$tmp/game" -xf -
engine="${GODOT:-godot}"
# Some Godot script/runtime errors are logged without a nonzero engine exit code.
run_gate() {
  local name="$1"; shift
  local status=0
  local extra=()
  if [[ ${WUGANG_QA_VERBOSE:-0} = 1 ]]; then extra+=(--verbose); fi
  timeout "${WUGANG_QA_TIMEOUT:-180}" "$engine" "${extra[@]}" --headless --path "$tmp/game" "$@" >"$tmp/$name.log" 2>&1 || status=$?
  cat "$tmp/$name.log"
  if (( status != 0 )); then return "$status"; fi
  if grep -Eq 'SCRIPT ERROR|SHADER ERROR|(^|[[:space:]])ERROR:|QA FAIL' "$tmp/$name.log"; then return 1; fi
  case "$name" in
    yard) grep -Eq 'RETURN WALK PASS [|] [0-9]+ check points' "$tmp/$name.log" ;;
    district) grep -Eq 'DISTRICT TRAVERSAL PASS: .*3 east gate checks' "$tmp/$name.log" ;;
    opening_geometry) grep -Eq 'OPENING_GEOMETRY checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    occluder_default) grep -Fq 'WALL_CORES_DEFAULT count=0 enabled=false failures=[]' "$tmp/$name.log" ;;
    occluder_geometry) grep -Eq 'WALL_CORES count=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    cafe_geometry) grep -Fq 'CAFE_GEOMETRY []' "$tmp/$name.log" ;;
    hardware_geometry) grep -Fq 'HARDWARE_GEOMETRY_RESULT failures=[]' "$tmp/$name.log" ;;
    noodle_cart) grep -Eq 'NOODLE_CART_GEOMETRY .* failures=\[\]' "$tmp/$name.log" ;;
    press_mechanics) grep -Eq 'PRESS_MECHANISM_RESULT frames=101 .* failures=\[\]' "$tmp/$name.log" ;;
    press_entry) grep -Fq 'PRESS_ENTRY_RESULT events=[0] loaded_stage=1 failures=[]' "$tmp/$name.log" ;;
    tide_mechanics) grep -Eq 'TIDE_MECHANICS_RESULT samples=101 .* failures=\[\]' "$tmp/$name.log" ;;
    tide_entry) grep -Eq 'TIDE_ENTRY_RESULT events=\[0, 1\] reloaded_stage=2 .* failures=\[\]' "$tmp/$name.log" ;;
    wind_mechanics) grep -Eq 'WIND_MECHANICS_RESULT chimes=5 .* failures=\[\]' "$tmp/$name.log" ;;
    wind_entry) grep -Eq 'WIND_ENTRY_RESULT events=\[0, 1, 2\] reloaded_stage=3 .* failures=\[\]' "$tmp/$name.log" ;;
    signal_mechanics) grep -Eq 'SIGNAL_MECHANICS_RESULT samples=101 lights=1 .* failures=\[\]' "$tmp/$name.log" ;;
    signal_entry) grep -Eq 'SIGNAL_ENTRY_RESULT events=\[0, 1, 2, 3\] reloaded_stage=4 completes=1 .* failures=\[\]' "$tmp/$name.log" ;;
    signal_retail) grep -Eq 'SIGNAL_ENTRY_RESULT events=\[0, 1, 2, 3\] reloaded_stage=4 completes=1 .* retail_return_escape=true failures=\[\]' "$tmp/$name.log" ;;
    punch_performance) grep -Eq 'COURIER_PUNCH_SMOKE records=\[0\] contact_ticks=[0-9]+ .* failures=\[\]' "$tmp/$name.log" ;;
    storm_channel) grep -Eq 'STORM_CHANNEL cells=16 .*open_slots=352 ribs=352 forebays=64 .*colliders=125 failures=\[\]' "$tmp/$name.log" ;;
    storm_footfall) grep -Eq 'STORM_FOOT route_ticks=[0-9]+ stable=[0-9]+ .* failures=\[\]' "$tmp/$name.log" ;;
    scooter_geometry) grep -Eq 'SCOOTER_GEOMETRY checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    bank_structure) grep -Eq 'BANK_STRUCTURE checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    crossfall) grep -Eq 'WUGANG_CROSSFALL checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    eave_camera) grep -Eq 'EAVE_CAMERA_RESULT ticks=[0-9]+ crossings=0 hidden=0 failures=\[\]' "$tmp/$name.log" ;;
    gait) grep -Eq 'WUGANG_GAIT checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    workwear) grep -Eq 'WORKWEAR checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    raglan) grep -Eq 'RAGLAN_RESULT checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    panel_lod) grep -Eq 'WUGANG_PANEL_LOD checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    dispatch_*) grep -Eq 'DISPATCH_RESULT checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    pier_*) grep -Eq 'PIER_RESULT checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    garment) grep -Eq "GARMENT RESULT checks=[0-9]+ failures=\[\]" "$tmp/$name.log" ;;
    soundscape) grep -Eq "WUGANG_SOUNDSCAPE checks=[0-9]+ failures=\[\] driver=Dummy" "$tmp/$name.log" ;;
    shelter) grep -Eq "WUGANG_SHELTER [0-9]+ checks 0 failures" "$tmp/$name.log" ;;
    import) ;;
    transitions) grep -Eq 'WUGANG_TRANSITIONS checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    eye_orbits) grep -Eq 'WUGANG_EYE_ORBITS.*failures=\[\]' "$tmp/$name.log" ;;
    courier_blink) grep -Eq 'WUGANG_BLINK.*near_automatic=true.*skew=true.*failures=\[\]' "$tmp/$name.log" ;;
    sculpt) grep -Eq 'WUGANG_SCULPT .* failures=\[\]' "$tmp/$name.log" ;;
    crossing_*) grep -Eq 'CROSSING_RESULT checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    landmark) grep -Eq 'LANDMARK WALK [0-9]+ checks, [0-9]+/[0-9]+ grounded' "$tmp/$name.log" ;;
    market) grep -Eq 'MARKET_WALK checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    neighbors) grep -Eq 'NEIGHBORS_RESULT checks=[0-9]+ failures=\[\]' "$tmp/$name.log" ;;
    resident_weight) grep -Fq 'RESIDENT_WEIGHT_RESULT failures=[]' "$tmp/$name.log" ;;
    street_cloth) grep -Fq 'STREET_CLOTH_RESULT failures=[]' "$tmp/$name.log" ;;
    *) grep -Eq 'WUGANG_QA .*"passed":true' "$tmp/$name.log" ;;
  esac
}
run_gate import --editor --import
run_gate title_quit --fixed-fps 60 --script res://tests/harbor_walk.gd -- --check-title-quit
run_gate menu --fixed-fps 60 --script res://tests/harbor_walk.gd -- --check-menu
run_gate crossing_locked --fixed-fps 60 --script res://crossing/tests/roundtrip.gd -- --wugang-smoke --locked
run_gate dispatch_empty --fixed-fps 60 --script res://workpier/tests/night_mail.gd -- --wugang-smoke --dispatch-empty
run_gate route --fixed-fps 60 --script res://tests/harbor_walk.gd -- --wugang-smoke
run_gate crossing_roundtrip --fixed-fps 60 --script res://crossing/tests/roundtrip.gd -- --wugang-smoke
run_gate crossing_reload --fixed-fps 60 --script res://crossing/tests/roundtrip.gd -- --wugang-smoke --optic-reload
run_gate saved --fixed-fps 60 --script res://tests/harbor_walk.gd -- --wugang-smoke --check-saved
run_gate retail_saved --fixed-fps 60 --script res://tests/harbor_walk.gd -- --check-retail-saved
run_gate controller --fixed-fps 60 --script res://tests/controller.gd
run_gate preferences --fixed-fps 60 --script res://tests/preferences.gd
run_gate preferences_reload --fixed-fps 60 --script res://tests/preferences.gd -- --load-comfort
run_gate market --fixed-fps 60 --script res://market/tests/walk.gd -- --wugang-smoke
run_gate neighbors --fixed-fps 60 --script res://neighbors/tests/sidewalk_walk.gd -- --wugang-smoke
run_gate resident_weight --fixed-fps 60 --script res://neighbors/tests/resident_weight.gd -- --wugang-smoke
run_gate street_cloth --fixed-fps 60 --script res://neighbors/tests/street_cloth.gd -- --wugang-smoke
run_gate sculpt --fixed-fps 60 --script res://player/tests/sculpt.gd -- --wugang-smoke
run_gate eye_orbits --fixed-fps 60 --script res://player/tests/eye_orbits.gd -- --wugang-smoke
run_gate courier_blink --fixed-fps 60 --script res://player/tests/courier_blink.gd -- --wugang-smoke
XDG_DATA_HOME="$tmp/camera-fresh" run_gate eave_camera --fixed-fps 60 --script res://player/tests/eave_camera.gd
run_gate transitions --fixed-fps 60 --script res://player/tests/transitions.gd -- --wugang-smoke
run_gate crossfall --fixed-fps 60 --script res://player/tests/crossfall.gd -- --wugang-smoke
run_gate gait --fixed-fps 60 --script res://player/tests/gait_cycle.gd -- --wugang-smoke
run_gate workwear --fixed-fps 60 --script res://player/tests/workwear.gd -- --wugang-smoke
run_gate raglan --fixed-fps 60 --script res://player/tests/raglan.gd -- --wugang-smoke
run_gate landmark --fixed-fps 60 --script res://landmark/tests/roundtrip.gd -- --wugang-smoke
run_gate shelter --fixed-fps 60 --script res://weather/tests/shelter.gd -- --wugang-smoke
run_gate soundscape --fixed-fps 60 --script res://soundscape/tests/spatial.gd
run_gate district --fixed-fps 60 --script res://district/tests/traversal.gd
run_gate opening_geometry --fixed-fps 60 --script res://district/tests/opening_geometry.gd
run_gate occluder_default --fixed-fps 60 --script res://district/tests/occluder_geometry.gd -- --wugang-smoke
run_gate occluder_geometry --fixed-fps 60 --script res://district/tests/occluder_geometry.gd -- --wugang-smoke --wall-cores
run_gate cafe_geometry --fixed-fps 60 --script res://district/tests/cafe_geometry.gd -- --wugang-smoke
run_gate hardware_geometry --fixed-fps 60 --script res://district/tests/hardware_geometry.gd -- --wugang-smoke
run_gate noodle_cart --fixed-fps 60 --script res://district/tests/noodle_cart_geometry.gd
run_gate press_mechanics --fixed-fps 60 --script res://story/tests/press_mechanics.gd
# The real-entry reload check must start at stage zero and not touch the route test save.
mkdir -p "$tmp/press-data"
XDG_DATA_HOME="$tmp/press-data" run_gate press_entry --fixed-fps 60 --script res://story/tests/press_views.gd -- --wugang-smoke
mkdir -p "$tmp/punch-performance-data"
XDG_DATA_HOME="$tmp/punch-performance-data" run_gate punch_performance --fixed-fps 60 --script res://player/tests/punch_performance_smoke.gd -- --wugang-smoke
run_gate tide_mechanics --script res://story/tests/tide_mechanics.gd
mkdir -p "$tmp/tide-entry-data"
XDG_DATA_HOME="$tmp/tide-entry-data" run_gate tide_entry --fixed-fps 60 --script res://story/tests/tide_views.gd -- --wugang-smoke
run_gate wind_mechanics --script res://story/tests/wind_mechanics.gd
mkdir -p "$tmp/wind-entry-data"
XDG_DATA_HOME="$tmp/wind-entry-data" run_gate wind_entry --fixed-fps 60 --script res://story/tests/wind_views.gd -- --wugang-smoke
run_gate signal_mechanics --script res://story/tests/signal_mechanics.gd
mkdir -p "$tmp/signal-entry-data"
XDG_DATA_HOME="$tmp/signal-entry-data" run_gate signal_entry --fixed-fps 60 --script res://story/tests/signal_views.gd -- --wugang-smoke
mkdir -p "$tmp/signal-retail-data"
XDG_DATA_HOME="$tmp/signal-retail-data" run_gate signal_retail --fixed-fps 60 --script res://story/tests/signal_views.gd -- --signal-lod-retail
run_gate storm_channel --fixed-fps 60 --script res://district/tests/storm_channel_geometry.gd
run_gate storm_footfall --fixed-fps 60 --script res://district/tests/storm_channel_footfall.gd -- --wugang-smoke
run_gate scooter_geometry --fixed-fps 60 --script res://district/tests/scooter_geometry.gd
run_gate yard --fixed-fps 60 --script res://district/tests/return_walk.gd -- --wugang-smoke
run_gate bank_structure --fixed-fps 60 --script res://workpier/tests/bank_structure.gd -- --wugang-smoke
run_gate pier_route --fixed-fps 60 --script res://workpier/tests/roundtrip.gd -- --wugang-smoke
run_gate pier_reload --fixed-fps 60 --script res://workpier/tests/roundtrip.gd -- --wugang-smoke --workpier-reload
run_gate dispatch_carry --fixed-fps 60 --script res://workpier/tests/night_mail.gd -- --wugang-smoke --dispatch-carry
run_gate dispatch_file --fixed-fps 60 --script res://workpier/tests/night_mail.gd -- --wugang-smoke --dispatch-file
run_gate dispatch_reload --fixed-fps 60 --script res://workpier/tests/night_mail.gd -- --wugang-smoke --dispatch-reload
run_gate garment --fixed-fps 60 --script res://player/tests/garments.gd -- --wugang-smoke
run_gate panel_lod --fixed-fps 60 --script res://player/tests/panel_lod.gd -- --wugang-smoke
