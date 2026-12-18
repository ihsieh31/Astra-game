import csv
import io
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from presentmon_gate import analyze


def trace(intervals, *, drops=(), present_error=None, trim_display=False):
    f = io.StringIO()
    w = csv.writer(f)
    w.writerow(["Application", "ProcessID", "SwapChainAddress", "Dropped",
                "TimeInSeconds", "MsBetweenPresents", "MsBetweenDisplayChange"])
    time = pending = 0
    w.writerow(["wugang.exe", 42, "0xA", 0, 0, 0, 0])
    for i, ms in enumerate(intervals):
        time += ms
        pending += ms
        drop = i in drops
        display = 0 if drop else pending
        if trim_display and i > 500:
            display /= 2
        w.writerow(["wugang.exe", 42, "0xA", int(drop), f"{time / 1000:.6f}",
                    ms if i != present_error else 3, display])
        if not drop:
            pending = 0
        w.writerow(["overlay.exe", 12, "0xA", 0, 0, 0, 0])
    f.seek(0)
    return f


class PresentMonGateTests(unittest.TestCase):
    def test_stable_trace(self):
        result = analyze(trace([8] * 8000), 42, "0xa")
        self.assertTrue(result["numeric_gate_only"])
        self.assertAlmostEqual(result["app_present"]["mean_fps"], 125)
        self.assertAlmostEqual(result["display"]["p99_ms"], 8)

    def test_averages_do_not_hide_stutters(self):
        r = analyze(trace([7.8] * 7800 + [12] * 200), 42, "0xA")
        self.assertGreater(r["app_present"]["mean_fps"], 120)
        self.assertFalse(r["numeric_gate_only"])

    def test_drop_never_counts_as_display_update(self):
        r = analyze(trace([8] * 8000, drops=(3, 50)), 42, "0xA")
        self.assertEqual(r["dropped_presents"], 2)
        self.assertEqual(r["display"]["n"], r["app_present"]["n"] - 2)
        self.assertFalse(r["numeric_gate_only"])

    def test_one_spike_is_not_hidden_in_p99(self):
        r = analyze(trace([8] * 7999 + [55]), 42, "0xA")
        self.assertAlmostEqual(r["display"]["p99_ms"], 8)
        self.assertFalse(r["numeric_gate_only"])

    def test_short_trace_does_not_qualify(self):
        self.assertFalse(analyze(trace([7.9] * 1000), 42, "0xA")["numeric_gate_only"])

    def test_cli_separates_pass_below_target_and_invalid_evidence(self):
        cli = Path(__file__).with_name("presentmon_gate.py")
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / "present.csv"
            for raw, expected in [(trace([8] * 8000).getvalue(), 0),
                                  (trace([9] * 7100).getvalue(), 1),
                                  ("not,presentmon", 2)]:
                with self.subTest(code=expected):
                    path.write_text(raw, encoding="utf-8-sig")
                    p = subprocess.run(
                        [sys.executable, str(cli), str(path), "--pid", "42", "--swap-chain", "0xa"],
                        capture_output=True, text=True, check=False,
                    )
                    self.assertEqual(p.returncode, expected, p.stderr)
                    self.assertIn("numeric_gate_only" if expected != 2 else "TRACE_INVALID",
                                  p.stdout if expected != 2 else p.stderr)

    def test_forged_counter_stale_chain_and_partial_display_rejected(self):
        for f, chain in [(trace([8] * 8000, present_error=7), "0xA"),
                         (trace([8] * 9), "0xB"),
                         (trace([8] * 1000, trim_display=True), "0xA")]:
            with self.subTest(chain=chain), self.assertRaises(ValueError):
                analyze(f, 42, chain)


if __name__ == "__main__":
    unittest.main()
