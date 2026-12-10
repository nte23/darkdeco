#!/usr/bin/env python3
"""THE FILM of the getaway (getaway/DESIGN.md section 6): ONE fixed-step live run that saves
every frame of the sequence, then ffmpeg makes a film of them that plays everywhere.

usage:
  python getaway/tools/movie.py [--from 0] [--to END] [--fps 25] [--city flight]
        [--q all-hit|all-miss] [--name preview] [--hold 1.0] [--tap 0.333] [--free 4]
        [--no-veil] [--extra=--gw-...] [--timeout S]
  python getaway/tools/movie.py --encode-only --name preview [--fps 25] [--hold 1.0]
        (no render: the film again from the frames of the last run of that name)

What it does:
- the clock steps exactly 1/fps per saved frame (--gw-live=1/fps --gw-film=DIR: the director
  saves the frame of every tick and holds the clock while it saves), however long a frame takes;
- the gates hold as in play and open by themselves after their second (--gw-auto): the frames of
  the wait are in the film (c.idle runs, the picture breathes);
- the prompt lines are in the film; each tap is answered as a player would, --tap s (a third of a
  second) into its window, so the line goes when the key comes. Keys and times come from
  getaway/timeline.gd (QTES), never hard-coded. --q all-miss presses no tap (the rough variants;
  --gw-auto=miss: a tap left alone is a miss);
- END defaults to T_HANDOVER + --free s (4): free flight with W held from 0.25 s after the
  hand-over;
- from t 0 the opening's veil and title fade as in real play (--no-veil: without), and the first
  frame stands --hold s (1.0) before the film moves (the title over the opening picture);
- --city: flight (default; the generated city, the casino tower, MERIDIAN), tower, lite, full, or
  none (the hall only; the default when the film ends before the glass, T_GLASS).
Frames: JPG (quality 92) in screenshots/getaway_work/movie/NAME/f_NNNNN.jpg with index.txt (frame,
t, s, idle, phase, shot). The film: C:/code/darkdeco/screenshots/getaway/NAME_NN.mp4 (H.264,
yuv420p, the frame padded to an even height); NN counts up per name. Prints its path.

COST: the whole film holds ONE render slot of the machine's queue for its whole run. Measured on
the hall (t 0-20 at 25 fps, 552 frames): 116 s, 0.21 s per frame. The whole sequence (0 to
T_HANDOVER + 4 with the gates' 2 s: about 1450 frames) with --city flight: about 5-7 minutes once it
has a slot (the city build, then about 0.2-0.25 s per frame). Give the shell call a timeout of
1800000 ms or more; if it is cut off, the render goes on: look with tasklist and wait for it.
"""
import argparse
import glob
import os
import re
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gwrender  # noqa: E402
from realplay import timeline  # noqa: E402

FFBIN = "C:/Users/slein/AppData/Local/Microsoft/WinGet/Packages/Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe/ffmpeg-8.0.1-full_build/bin"
FFMPEG = os.path.join(FFBIN, "ffmpeg.exe") if os.path.exists(os.path.join(FFBIN, "ffmpeg.exe")) else (shutil.which("ffmpeg") or "ffmpeg")
FFPROBE = os.path.join(FFBIN, "ffprobe.exe") if os.path.exists(os.path.join(FFBIN, "ffprobe.exe")) else (shutil.which("ffprobe") or "ffprobe")
_norm = gwrender.ROOT.replace("\\", "/")
MAIN = _norm.split("/.claude/worktrees/")[0] if "/.claude/worktrees/" in _norm else _norm
WATCH = os.path.join(MAIN, "screenshots", "getaway")
CARD_BG = "0x0b1014"   # director.CARD_BG: the pad row and nothing else

FILM_RE = re.compile(r"^FILM (\d+) t ([-\d.]+) s ([-\d.]+) idle ([-\d.]+) phase (\S+) shot (\S*) err (\d+)", re.M)


def keys_for(qtes, t_from, t_to, tap, miss, th, free_w):
    out = []
    if not miss:
        for qid, (kind, key, t0, t1) in sorted(qtes.items(), key=lambda kv: kv[1][2]):
            if kind != "tap":
                continue
            at = t0 + tap
            if t_from - 1e-6 <= at < min(t1, t_to):
                out.append("%s@%.4f-%.4f" % (key, at, at + 0.1))
    if free_w and t_to > th + 0.25:
        out.append("W@%.4f-%.4f" % (max(th + 0.25, t_from), t_to + 1.0))
    return out


def next_name(name):
    os.makedirs(WATCH, exist_ok=True)
    n = 0
    for p in glob.glob(os.path.join(WATCH, name + "_*.mp4")):
        m = re.match(re.escape(name) + r"_(\d+)\.mp4$", os.path.basename(p))
        if m:
            n = max(n, int(m.group(1)))
    return os.path.normpath(os.path.join(WATCH, "%s_%02d.mp4" % (name, n + 1)))


def probe(path):
    try:
        out = subprocess.run([FFPROBE, "-v", "error", "-count_frames", "-select_streams", "v:0",
                              "-show_entries", "stream=nb_read_frames,width,height,pix_fmt,codec_name:format=duration",
                              "-of", "default=nw=1", path], capture_output=True, text=True, errors="replace").stdout
    except Exception as e:
        return {"error": str(e)}
    d = {}
    for l in out.splitlines():
        if "=" in l:
            k, v = l.split("=", 1)
            d[k] = v
    return d


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--from", dest="t_from", type=float, default=0.0)
    ap.add_argument("--to", type=float, default=None)
    ap.add_argument("--fps", type=float, default=25.0)
    ap.add_argument("--city", default=None, help="flight (default) | tower | lite | full | none (the hall only)")
    ap.add_argument("--q", default="all-hit", choices=["all-hit", "all-miss"])
    ap.add_argument("--name", default="preview")
    ap.add_argument("--hold", type=float, default=1.0, help="seconds the first frame stands (only from t 0)")
    ap.add_argument("--tap", type=float, default=1.0 / 3.0, help="seconds into a tap's window that its key comes")
    ap.add_argument("--free", type=float, default=4.0, help="seconds of free flight after the hand-over (the default END)")
    ap.add_argument("--no-veil", action="store_true")
    ap.add_argument("--quality", type=float, default=0.92)
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--timeout", type=float, default=0, help="seconds (default from the film's length)")
    ap.add_argument("--encode-only", action="store_true", help="no render: encode the frames already in the folder")
    a = ap.parse_args()

    qtes, t_glass, th = timeline()
    t_to = a.to if a.to is not None else th + a.free
    step = 1.0 / a.fps
    city = a.city or ("none" if t_to < t_glass - 0.01 else "flight")
    frames_dir = os.path.join(gwrender.work_dir("movie"), a.name)
    veil = a.t_from < 1e-6 and not a.no_veil
    if a.encode_only:
        encode(a, frames_dir, veil)
        return
    os.makedirs(frames_dir, exist_ok=True)
    for p in glob.glob(os.path.join(frames_dir, "f_*.jpg")):
        os.remove(p)
    gates = [qid for qid, e in qtes.items() if e[0] == "gate" and a.t_from - 1e-6 <= e[2] < t_to]
    n_expect = int(round((t_to - a.t_from) / step)) + 1 + int(round(len(gates) * 1.0 / step))
    keys = keys_for(qtes, a.t_from, t_to, a.tap, a.q == "all-miss", th, True)

    extra = ["--gw-live=%.6f" % step, "--gw-from=%.4f" % a.t_from,
             "--gw-film=" + frames_dir.replace("\\", "/"), "--gw-film-end=%.4f" % t_to,
             "--gw-film-q=%.2f" % a.quality, "--gw-auto=miss" if a.q == "all-miss" else "--gw-auto"]
    if city == "none":
        extra.append("--gw-set=hall")
    else:
        extra.append("--gw-city=" + city)
    if keys:
        extra.append("--gw-keys=" + ",".join(keys))
    if veil:
        extra.append("--gw-film-veil")
    extra += a.extra
    timeout = a.timeout or (240 + n_expect * 0.6 + (0 if city == "none" else 120))
    print("[movie] t %.3f -> %.3f at %g fps: about %d frames (gates %s), city %s, q %s, keys %s" % (
        a.t_from, t_to, a.fps, n_expect, gates or "-", city, a.q, ",".join(keys) or "-"))
    print("[movie] one render slot for the whole run; timeout %.0f s" % timeout)
    last_png = os.path.join(frames_dir, "last.png")
    r = gwrender.render(last_png, a.t_from, extra, timeout, frames=8)
    for e in gwrender.getaway_errors(r["log"]):
        print("getaway error: " + e)
    rows = [m.groups() for m in FILM_RE.finditer(r["log"])]
    jpgs = sorted(glob.glob(os.path.join(frames_dir, "f_*.jpg")))
    with open(os.path.join(frames_dir, "index.txt"), "w", encoding="utf-8") as f:
        f.write("frame t s idle phase shot\n")
        for g in rows:
            f.write("%s %s %s %s %s %s\n" % g[:6])
    bad = [g for g in rows if g[6] != "0"]
    print("[movie] render %.0f s: %d frames saved (%d in the log, %d save errors), %.3f s per frame" % (
        r["seconds"], len(jpgs), len(rows), len(bad), r["seconds"] / max(1, len(jpgs))))
    if rows:
        print("[movie] first frame t %s, last t %s (idle %s, phase %s)" % (rows[0][1], rows[-1][1], rows[-1][3], rows[-1][4]))
    if not jpgs:
        print("[movie] NO FRAMES: see %s" % os.path.splitext(last_png)[0] + ".log")
        sys.exit(1)
    encode(a, frames_dir, veil)


def encode(a, frames_dir, veil):
    if not glob.glob(os.path.join(frames_dir, "f_*.jpg")):
        print("[movie] no frames in %s" % frames_dir)
        sys.exit(1)
    out = next_name(a.name)
    # an even height for yuv420p (941 -> 942, one row of the card's black), JPG's full range to
    # the video range, the JPG's own BT.601 matrix, tagged (measured: a decoded frame within about 1
    # level of its JPG; the BT.709 conversion came out 3 levels darker)
    vf = "pad=iw:ih+mod(ih\\,2):0:0:color=%s,scale=in_range=full:out_range=limited,format=yuv420p" % CARD_BG
    if veil and a.hold > 0:
        vf += ",tpad=start_mode=clone:start_duration=%.3f" % a.hold
    cmd = [FFMPEG, "-y", "-v", "error", "-framerate", "%g" % a.fps, "-i", os.path.join(frames_dir, "f_%05d.jpg"),
           "-vf", vf, "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p",
           "-colorspace", "smpte170m", "-color_primaries", "smpte170m", "-color_trc", "smpte170m", "-color_range", "tv",
           "-r", "%g" % a.fps, "-movflags", "+faststart", out]
    p = subprocess.run(cmd, capture_output=True, text=True, errors="replace")
    if p.returncode != 0 or not os.path.exists(out):
        print("[movie] ffmpeg failed (%d): %s" % (p.returncode, (p.stderr or "")[-800:]))
        sys.exit(1)
    pr = probe(out)
    print("[movie] film: %s frames, %s s, %sx%s %s %s" % (pr.get("nb_read_frames", "?"), pr.get("duration", "?"),
          pr.get("width", "?"), pr.get("height", "?"), pr.get("codec_name", "?"), pr.get("pix_fmt", "?")))
    print(out)


if __name__ == "__main__":
    main()
