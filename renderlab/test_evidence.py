#!/usr/bin/env python3
"""The evidence gate must reject plausible-looking but mismatched results."""
from pathlib import Path
import json, tempfile, unittest
from fingerprint import fingerprint
from compare import checked


class EvidenceTests(unittest.TestCase):
    def test_fingerprint_tracks_runtime_content_but_not_results(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)
            (p/"project.godot").write_text("[application]")
            (p/"avatar.gd").write_text("extends Node")
            initial=fingerprint(p)
            (p/"artifacts").mkdir()
            (p/"artifacts/screen.png").write_bytes(b"raster")
            self.assertEqual(initial, fingerprint(p))
            (p/"avatar.gd").write_text("extends Node3D")
            self.assertNotEqual(initial, fingerprint(p))

    def test_rejects_silent_backend_fallback(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)
            (p/"measurement.json").write_text(json.dumps({"renderer":"gl_compatibility","look":False}))
            with self.assertRaisesRegex(ValueError,"wrong backend/profile"):
                checked(p,"forward_plus",True)

    def test_rejects_errorful_native_session(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)
            (p/"measurement.json").write_text(json.dumps({"renderer":"forward_plus","look":True}))
            (p/"native.log").write_text("SCRIPT ERROR: Main scene did not load\nWUGANG_RENDERLAB_OK forward_plus look=true")
            with self.assertRaisesRegex(ValueError,"unqualified log"):
                checked(p,"forward_plus",True)


if __name__ == "__main__": unittest.main()
