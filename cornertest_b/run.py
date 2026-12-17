#!/usr/bin/env python3
"""Open the current solid junction model. Tab: overview; Q/E/right drag: orbit.

WASD/arrows walk, Shift runs, wheel changes camera distance, R restores automatic
corner following. No scene transition is involved when turning the corner.
"""
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent / "tools"))
from capture import PROJECT, find_godot

if __name__ == "__main__":
    # Both the installed and rebuilt Art Deco Game.app pass --scene=lantern.
    # Keep the standalone junction launcher available without that argument.
    args = sys.argv[1:]
    if "--scene=lantern" in args:
        args = ["--desktop", *args]
    elif not any(arg.startswith("--scene=") for arg in args):
        args = ["--scene=cornertest_b", *args]
    raise SystemExit(subprocess.call([
        find_godot(), "--path", str(PROJECT), "--", *args
    ], cwd=PROJECT))
