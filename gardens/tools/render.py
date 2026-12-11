#!/usr/bin/env python3
"""Queue one hidden Godot render of this worktree and keep to the machine-wide process limit.

usage (same arguments as tools/shot.py):
  python gardens/tools/render.py OUT.png --scene gardens --extra=--pose=0,300,-600,180,-10
  python gardens/tools/render.py OUT.png --scene openworld --extra=--pose=0,249.2,137,0 --timeout 400

Why this exists: several sessions render on this machine while the owner plays the game
fullscreen. The agreed limit is 8 Godot processes in total; one render is 2 processes (the console
wrapper and the real exe). This wrapper
  1. takes one of OWN_SLOTS slots, so the Gardens agents never run more than OWN_SLOTS renders at
     once between them (a slot is a folder made with an atomic mkdir; a slot whose heartbeat is
     older than STALE seconds is taken over),
  2. takes one of the machine-wide slots that other sessions may share (godot_slot.py beside the
     shared watch folders; see SHARED below),
  3. waits until the machine has at most LIMIT - 2 Godot processes; if it stays fuller than that
     for PATIENCE seconds (other sessions do not queue), it starts as soon as there are at most
     LIMIT processes and no other Gardens render is running, so that the Gardens add one render at
     most on top,
  4. runs tools/shot.py (hidden desktop, never a visible window) and passes its output and exit
     code through,
  5. frees the slots.
It never starts Godot any other way. If the machine stays full for WAIT_MAX seconds it gives up
with exit code 3: wait and try again later, do not go round it.
"""
import os
import shutil
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LOCKS = "C:/code/darkdeco/screenshots/gardens/_work/render_slots"
SHARED = "C:/code/darkdeco/screenshots/_tools/slots"   # machine-wide slots (godot_slot.py uses the same folder)
OWN_SLOTS = 2
SHARED_SLOTS = 4
LIMIT = 8
PATIENCE = 240.0
STALE = 480.0
WAIT_MAX = 1500.0


def godot_count():
    try:
        out = subprocess.run(["tasklist"], capture_output=True, text=True, timeout=30).stdout
    except Exception:
        return 99
    return sum(1 for line in out.splitlines() if "godot" in line.lower())


def beat(*slots):
    for s in slots:
        if s:
            try:
                os.utime(s, None)
            except OSError:
                pass


def take(folder, count, t_end, keep=()):
    """One of `count` slot folders under `folder`, made with an atomic mkdir. None when t_end passes."""
    os.makedirs(folder, exist_ok=True)
    while time.time() < t_end:
        for k in range(count):
            p = os.path.join(folder, "slot%d" % k)
            try:
                os.mkdir(p)
                return p
            except FileExistsError:
                try:
                    if time.time() - os.path.getmtime(p) > STALE:
                        shutil.rmtree(p, ignore_errors=True)
                except OSError:
                    pass
        beat(*keep)
        time.sleep(3.0)
    return None


def free(slot):
    if slot:
        shutil.rmtree(slot, ignore_errors=True)


def other_own_running(mine):
    for k in range(OWN_SLOTS):
        p = os.path.join(LOCKS, "slot%d" % k)
        if p != mine and os.path.exists(os.path.join(p, "running")):
            return True
    return False


def main():
    args = sys.argv[1:]
    if not args or args[0].startswith("-"):
        print(__doc__)
        sys.exit(2)
    if "--visible" in args:
        print("render.py: --visible is not allowed (the owner plays fullscreen).")
        sys.exit(2)
    t0 = time.time()
    t_end = t0 + WAIT_MAX
    own = shared = None
    code = 3
    try:
        own = take(LOCKS, OWN_SLOTS, t_end)
        if own is None:
            print("render.py: no free Gardens slot after %.0f s; try again later." % WAIT_MAX)
            sys.exit(3)
        shared = take(SHARED, SHARED_SLOTS, t_end, keep=(own,))
        if shared is None:
            print("render.py: no free machine slot after %.0f s; try again later." % WAIT_MAX)
            sys.exit(3)
        while True:
            n = godot_count()
            waited = time.time() - t0
            if n <= LIMIT - 2:
                break
            if waited > PATIENCE and n <= LIMIT and not other_own_running(own):
                break
            if time.time() > t_end:
                print("render.py: machine full (%d Godot processes) for %.0f s; try again later." % (n, WAIT_MAX))
                sys.exit(3)
            beat(own, shared)
            time.sleep(6.0)
        try:
            open(os.path.join(own, "running"), "w").close()
        except OSError:
            pass
        # DARKDECO_RENDER_SLOT=held tells a tools/hidden_run.py that queues by itself (the city-pass
        # session's change, on the same slot folders) that this render already holds a slot.
        p = subprocess.Popen([sys.executable, os.path.join(ROOT, "tools", "shot.py")] + args, cwd=ROOT,
                             env=dict(os.environ, DARKDECO_RENDER_SLOT="held"))
        while p.poll() is None:
            beat(own, shared)
            time.sleep(5.0)
        code = p.returncode
        print("render.py: waited %.0f s for a slot; %d Godot processes were running at start" % (waited, n))
    finally:
        free(own)
        free(shared)
    sys.exit(code)


if __name__ == "__main__":
    main()
