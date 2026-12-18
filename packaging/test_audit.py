#!/usr/bin/env python3
"""Negative checks against a real official export executable."""
import argparse
from pathlib import Path
import struct
import zipfile
from audit import pe64


def test_pe(archive: Path):
    with zipfile.ZipFile(archive) as z:
        native = z.read("Wugang.exe")
    assert pe64(native) == ["x86_64"]
    off, = struct.unpack_from("<I", native, 0x3C)
    trials = [
        ("bad DOS", 0, b"NO"),
        ("PE offset past EOF", 0x3C, struct.pack("<I", len(native) + 1)),
        ("wrong architecture", off + 4, struct.pack("<H", 0x14C)),
        ("DLL masquerading as executable", off + 22, struct.pack("<H", 0x2022)),
        ("non-PE32+ optional header", off + 24, struct.pack("<H", 0x10B)),
        ("entry outside sections", off + 40, struct.pack("<I", 0xFFFFFFFF)),
        ("terminal subsystem", off + 92, struct.pack("<H", 3)),
        ("truncated file", len(native) // 2, b""),
    ]
    for name, at, replacement in trials:
        altered = native[:at] + replacement
        if replacement:
            altered += native[at + len(replacement):]
        try:
            pe64(altered)
        except ValueError:
            continue
        raise AssertionError(f"did not reject {name}")
    print("Real release PE32+ and eight negative cases passed.")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive", type=Path)
    test_pe(p.parse_args().archive)
