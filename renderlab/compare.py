#!/usr/bin/env python3
"""Given three same-size qualified runs, generate a compact honest summary."""
import argparse, json, pathlib, math, sys, re, struct
from collections import Counter


def checked(path: pathlib.Path, mode: str, look: bool):
    m = json.loads((path / "measurement.json").read_text())
    if m.get("renderer") != mode or m.get("look") is not look:
        raise ValueError(f"wrong backend/profile in {path}")
    log = (path / "native.log").read_text()
    if (not f"WUGANG_RENDERLAB_OK {mode} " in log or any(s in log for s in (
        "SCRIPT ERROR","SHADER ERROR","ERROR:", "WUGANG_RENDERLAB_FAIL"
    ))):
        raise ValueError(f"unqualified log in {path}")
    source = (path / "source.sha256").read_text().strip()
    if not re.fullmatch(r"[0-9a-f]{64}", source):
        raise ValueError(f"missing runtime source identifier in {path}")
    if set(x["shot"] for x in m["shots"]) != {"arcade","landing"} or len(m["shots"]) != 2:
        raise ValueError(f"missing or duplicate shot in {path}")
    rows = []
    for s in m["shots"]:
        samples = sorted(float(v) for v in s["wall_ms"])
        if not all(math.isfinite(v) and v > 0 for v in samples) or len(samples) != s["n"] or len(samples) < 10:
            raise ValueError("invalid frame intervals")
        for q, key in ((0.5,"p50_ms"), (.95,"p95_ms")):
            if abs(samples[math.ceil(q*len(samples))-1]-s[key]) > 0.01:
                raise ValueError("quantile did not match the raw data")
        image = path / (s["shot"] + ".png")
        if not image.is_file() or image.stat().st_size < 1000: raise ValueError("missing evidence frame")
        with image.open("rb") as f:
            header = f.read(24)
        if header[:16] != b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR" or struct.unpack(">II",header[16:24]) != (s["width"],s["height"]):
            raise ValueError(f"invalid PNG header or unexpected frame extent in {path}")
        rows.append({"shot":s["shot"],"size":(s["width"],s["height"]),"n":s["n"],
            "p50_ms":s["p50_ms"], "p95_ms":s["p95_ms"],"last_draws":s["draw_calls_last_frame"]})
    return m, rows, source


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("directory",type=pathlib.Path,help="parent of gl/, forward/, harbor/")
    directory = p.parse_args().directory
    result = []
    identity = None
    for tag, method, look in (("gl","gl_compatibility",False),("forward","forward_plus",False),("harbor","forward_plus",True)):
        m, rows, source = checked(directory / tag,method,look)
        shot_dims = Counter([(r["shot"],r["size"],r["n"]) for r in rows])
        key = (m["godot"], m["adapter"], source, shot_dims)
        if identity is not None and key != identity:
            raise ValueError("source, engine, adapter, sampling, angle or resolution mismatch")
        identity=key
        result.append({"tier":tag,"renderer":method,"driver":m["driver"],"rows":rows})
    print(json.dumps({"godot":identity[0], "adapter":identity[1], "source_sha256":identity[2],
        "metric":"Application wall-clock post-draw intervals (ms), not GPU-only or presentation time",
        "results":result},indent=2))

if __name__ == "__main__":
    try: main()
    except (ValueError, KeyError, OSError, TypeError) as e:
        print(f"Unqualified comparison: {e}",file=sys.stderr)
        sys.exit(1)
