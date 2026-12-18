#!/usr/bin/env python3
"""Identify the game inputs a local run used, even in an unpacked checkout."""
import hashlib
import os
from pathlib import Path
import sys

# Authored/runtime asset formats, including their import settings and UIDs.
EXT = set(".gd .gdshader .gdshaderinc .glsl .gdextension .godot .uid .import .tscn .scn .tres .res .glb .gltf .bin .mesh .material .obj .png .svg .jpg .jpeg .webp .dds .ktx .exr .hdr .otf .ttf .wav .ogg .mp3 .json .cfg .csv .translation".split())
IGNORE = {".git", ".godot", "__pycache__", "artifacts", "exports"}


def fingerprint(root):
    root = Path(root).resolve()
    if not (root / "project.godot").is_file():
        raise ValueError(f"No project.godot at {root}")
    records = []
    for directory, dirs, files in os.walk(root):
        dirs[:] = [p for p in dirs if p not in IGNORE]
        if ".gdignore" in files:
            dirs[:] = []
            continue
        for name in files:
            path = Path(directory, name)
            if path.suffix.lower() in EXT:
                if not path.resolve().is_relative_to(root):
                    raise ValueError(f"Runtime asset points outside the project: {path}")
                records.append((path.relative_to(root).as_posix(), path))
    result = hashlib.sha256()
    for name, path in sorted(records):
        h = hashlib.sha256()
        with path.open("rb") as f:
            for block in iter(lambda: f.read(1024 * 1024), b""):
                h.update(block)
        result.update(name.encode("utf-8") + b"\x00" + h.digest())
    return result.hexdigest()


if __name__ == "__main__":
    print(fingerprint(sys.argv[1]))
