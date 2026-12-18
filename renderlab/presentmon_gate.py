#!/usr/bin/env python3
"""Audit app-submit and displayed cadence from an unfiltered PresentMon v1 trace."""
import argparse
import csv
import json
import math
import statistics
import sys

BUDGET = 1000 / 120
REQUIRED = {
    "application", "processid", "swapchainaddress", "dropped", "timeinseconds",
    "msbetweenpresents", "msbetweendisplaychange",
}


def number(value, label, *, zero=False):
    try:
        num = float(value)
    except (ValueError, TypeError):
        raise ValueError(f"{label}: expected a number") from None
    if not math.isfinite(num) or num < 0 or (not zero and num == 0):
        raise ValueError(f"{label}: not a finite {'nonnegative' if zero else 'positive'} number")
    return num


def summary(intervals):
    ordered = sorted(intervals)
    n = len(ordered)
    def quantile(p):
        return ordered[math.ceil(n * p) - 1]
    return dict(
        n=n, mean_fps=1000 / statistics.mean(ordered),
        p50_ms=quantile(.5), p95_ms=quantile(.95), p99_ms=quantile(.99),
        one_percent_low_fps=1000 / statistics.mean(ordered[-math.ceil(.01 * n):]),
        max_ms=ordered[-1], over_2x_budget=sum(ms > 2 * BUDGET for ms in ordered),
    )


def analyze(fp, pid, chain):
    reader = csv.reader(fp)
    columns = [key.strip().casefold() for key in next(reader, [])]
    if not REQUIRED.issubset(columns) or len(set(columns)) != len(columns):
        raise ValueError("expected PresentMon v1 metrics, including unfiltered drop/display tracking")
    submitted, displayed = [], []
    seen_app = set()
    first = last = None
    skipped_by_display = 0
    display_events = 0
    for line, cells in enumerate(reader, 2):
        if len(cells) != len(columns):
            raise ValueError(f"line {line}: invalid CSV width")
        row = dict(zip(columns, (cell.strip() for cell in cells)))
        if row["processid"] != str(pid) or row["swapchainaddress"].casefold() != chain.casefold():
            continue
        seen_app.add(row["application"].casefold())
        tag = f"line {line}"
        when = number(row["timeinseconds"], tag, zero=True)
        if first is None:
            first = when
        if last is not None:
            reported = number(row["msbetweenpresents"], tag)
            delta = (when - last) * 1000
            if delta <= 0 or abs(delta - reported) > max(.10, .03 * delta):
                raise ValueError(f"{tag}: app interval is inconsistent with capture timestamps")
            submitted.append(delta)
        last = when
        dropped = row["dropped"]
        if dropped not in {"0", "1"}:
            raise ValueError(f"{tag}: unknown Dropped flag")
        if dropped == "1":
            skipped_by_display += 1
            value = row["msbetweendisplaychange"].casefold()
            if value not in {"", "na"} and number(value, tag, zero=True) != 0:
                raise ValueError(f"{tag}: dropped frame reports display interval")
            continue
        display_events += 1
        value = row["msbetweendisplaychange"].casefold()
        if display_events == 1:
            if value not in {"", "na"}:
                number(value, tag, zero=True)
        else:
            displayed.append(number(value, tag))
    if len(seen_app) != 1 or first is None or len(submitted) < 2 or len(displayed) < 2:
        raise ValueError("missing foreground display trace, or process identity changed")
    duration = last - first
    # Distinct clocks can lag at the ends. Reject a display stream that covers
    # only a short, conveniently fast subset of the selected application run.
    if abs(sum(displayed) / 1000 - duration) > max(.5, .02 * duration):
        raise ValueError("display intervals do not cover the app trace")
    app = summary(submitted)
    panel = summary(displayed)
    def timing_ok(series):
        return series["mean_fps"] >= 120 and series["p99_ms"] <= BUDGET
    result = {
        "duration_seconds": duration, "pid": pid, "swap_chain": chain,
        "dropped_presents": skipped_by_display, "app_present": app, "display": panel,
        "numeric_gate_only": duration >= 60 and timing_ok(app) and timing_ok(panel)
            and skipped_by_display == 0 and app["over_2x_budget"] == panel["over_2x_budget"] == 0,
        "not_verified_by_csv": ["render resolution", "hardware", "graphics configuration",
                                "frame generation", "gameplay coverage"],
    }
    return result


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("csv")
    ap.add_argument("--pid", type=int, required=True)
    ap.add_argument("--swap-chain", required=True)
    opt = ap.parse_args(argv)
    try:
        with open(opt.csv, encoding="utf-8-sig", newline="") as fp:
            result = analyze(fp, opt.pid, opt.swap_chain)
    except (OSError, ValueError, csv.Error) as exc:
        print(f"TRACE_INVALID: {exc}", file=sys.stderr)
        return 2
    print(json.dumps(result, indent=2, allow_nan=False))
    return 0 if result["numeric_gate_only"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
