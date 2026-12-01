#!/usr/bin/env python3
"""macOS: run the existing minimized Godot capture harness for this exterior only."""
from pathlib import Path
import subprocess
import sys

PROJECT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(PROJECT / "cornertest_b/tools"))
from capture import find_godot


def main() -> int:
    out = PROJECT / "screenshots/casino_exterior/review"
    out.mkdir(parents=True, exist_ok=True)
    command = [find_godot(), "--path", str(PROJECT), "--audio-driver", "Dummy",
               "--rendering-driver", "metal", "--rendering-method", "forward_plus",
               "--resolution", "1672x941", "--minimized", "--script",
               "res://casino_exterior/tools/review.gd", "--log-file", str(out / "engine.log"),
               "--", "--scene=casino_exterior", f"--shot={out / '_unused.png'}",
               "--shot-frames=1000000", f"--review-out={out}"]
    with (out / "run.log").open("w") as stream:
        result = subprocess.run(command, cwd=PROJECT, stdout=stream, stderr=subprocess.STDOUT, timeout=60)
    log = (out / "run.log").read_text()
    print("\n".join(line for line in log.splitlines() if any(marker in line for marker in
          ("ERROR", "Parse Error", "[casino_review]", "[casino_exterior]"))))
    return int(result.returncode != 0 or any(marker in log for marker in ("SCRIPT ERROR", "Parse Error", "ERROR:")))


if __name__ == "__main__":
    raise SystemExit(main())
