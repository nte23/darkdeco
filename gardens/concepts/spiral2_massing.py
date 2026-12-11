#!/usr/bin/env python3
"""spiral2_massing.py -- bare massing (far level of detail) of THE SPIRAL with fine steps, one preset at a
time, from a camera given on the command line (or the model's hero camera), plus the three-up sheet.

    python gardens/concepts/spiral2_massing.py --preset broad                 hero camera, ss 1
    python gardens/concepts/spiral2_massing.py --preset mid --cam X,Y,D,YAW,V0[,F] --world --ss 2
    python gardens/concepts/spiral2_massing.py --sheet                        three-up sheet from the renders
    python gardens/concepts/spiral2_massing.py --preset mid --camera front    a named camera of MODEL["cameras"]
                                                                              (hero, front, place, place_alt)
    python gardens/concepts/spiral2_massing.py --sheet --camera front         three-up sheet of the front renders

--cam takes x, y, z (local, or with --world: world X, y, world d), yaw, v0 and an optional f.
Output: screenshots/gardens/_work/spiral2_massing_<preset>.png (or --out PATH).
"""
import os
import sys
import time

sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")

OUT = "C:/code/darkdeco/screenshots/gardens/_work"


def _arg(name, default=None):
    if name in sys.argv:
        i = sys.argv.index(name)
        if i + 1 < len(sys.argv):
            return sys.argv[i + 1]
    return default


def render(preset, cam_spec=None, world=True, ss=1, out=None, camera=None):
    os.environ["SPIRAL2_PRESET"] = preset
    from layerkit import Kit
    from cam import Cam
    from gk3d import Scene, backdrop
    import spiral2_model as M
    t0 = time.time()
    if cam_spec is None:
        c = M.MODEL["cameras"][camera or "hero"]
        pos, yaw, v0, f = c["pos"], c["yaw_deg"], c["v0"], c["f"]
    else:
        v = [float(t) for t in cam_spec.split(",")]
        pos, yaw, v0 = (v[0], v[1], v[2]), v[3], v[4]
        f = v[5] if len(v) > 5 else 1000.0
        if world:
            pos = (pos[0] - M.SITE_WORLD[0], pos[1], M.SITE_WORLD[1] - pos[2])
    cam = Cam(pos, yaw_deg=yaw, f=f, u0=836.0, v0=v0)
    kit = Kit("city", ss=ss)
    backdrop(kit, cam, seed=5, viaduct=False, train=False, lift=-20.0, scale=0.4, floor_fog=0.85)
    sc = Scene(kit, cam, haze=0.4, split_m=40.0, lit_y=60.0, black_y=-60.0)
    M.build_massing(sc, "far")
    st = sc.flush()
    if out:
        path = out
    elif camera and camera != "hero":
        path = os.path.join(OUT, "spiral2_%s_%s.png" % (camera, preset))
    else:
        path = os.path.join(OUT, "spiral2_massing_%s.png" % preset)
    kit.render(path)
    fp = M.MODEL["footprint"]
    print(path, st, getattr(sc, "stats_order", None), "%.1fs" % (time.time() - t0))
    print("camera local pos (%.1f, %.1f, %.1f) yaw %.1f f %.0f v0 %.0f; base %s, slope S %s" %
          (pos[0], pos[1], pos[2], yaw, f, v0, fp["base_m"], fp["slope_deg"]["S"]))
    return path


def sheet(camera=None):
    from PIL import Image, ImageDraw, ImageFont
    import json
    import subprocess
    rows = []
    for p in ("compact", "mid", "broad"):
        info = subprocess.run([sys.executable, "-c",
                               "import os,sys,json; os.environ['SPIRAL2_PRESET']='%s'; "
                               "sys.path.insert(0,'C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts'); "
                               "import spiral2_model as M; fp=M.MODEL['footprint']; "
                               "print(json.dumps({'base':fp['base_m'],'summit':fp['summit_m'],'slope':fp['slope_deg'],"
                               "'ledge':M.LEDGE,'street':M.D}))" % p], capture_output=True, text=True)
        rows.append((p, json.loads(info.stdout.strip().splitlines()[-1])))
    W, H = 1672, 941
    sw = 836
    sh = int(H * sw / W)
    bar = 92
    img = Image.new("RGB", (sw * 3 + 4 * 2, sh + bar + 40), (12, 16, 20))
    d = ImageDraw.Draw(img)
    try:
        f1 = ImageFont.truetype("arialbd.ttf", 22)
        f2 = ImageFont.truetype("arial.ttf", 16)
        f0 = ImageFont.truetype("arial.ttf", 17)
    except OSError:
        f1 = f2 = f0 = ImageFont.load_default()
    if camera and camera != "hero":
        d.text((10, 10), "THE SPIRAL with fine steps like B: bare massing in three widths, the frontal camera "
                         "(B's view: world x 50, d -108, eye 285, yaw 4.5, f 1000); halls stacked on one axis, "
                         "the train runs into hall A", fill=(220, 200, 160), font=f0)
    else:
        d.text((10, 10), "THE SPIRAL with fine steps like B: bare massing in three widths, same camera "
                         "(world x -325, d 34.5, eye 420, yaw 30, f 900)", fill=(220, 200, 160), font=f0)
    for i, (p, q) in enumerate(rows):
        src = "spiral2_%s_%s.png" % (camera, p) if camera and camera != "hero" else "spiral2_massing_%s.png" % p
        im = Image.open(os.path.join(OUT, src)).convert("RGB").resize((sw, sh), Image.LANCZOS)
        x = i * (sw + 4)
        img.paste(im, (x, 40))
        y = 40 + sh + 8
        d.text((x + 10, y), p.upper(), fill=(240, 190, 110), font=f1)
        d.text((x + 10, y + 30), "base %.0f x %.0f m, summit %.0f x %.0f m, street %.0f m" %
               (q["base"][0], q["base"][1], q["summit"][0], q["summit"][1], q["street"]), fill=(200, 210, 212), font=f2)
        d.text((x + 10, y + 52), "slope %.0f deg (city face), %.0f deg (back); ledges %.2f m (S, W, E), %.2f m (N)" %
               (q["slope"]["S"], q["slope"]["N"], q["ledge"]["S"], q["ledge"]["N"]), fill=(200, 210, 212), font=f2)
    path = os.path.join(OUT, "spiral2_%s_sheet.png" % camera if camera and camera != "hero" else "spiral2_massing_sheet.png")
    img.save(path)
    print(path)
    return path


if __name__ == "__main__":
    if "--sheet" in sys.argv:
        sheet(_arg("--camera"))
    else:
        render(_arg("--preset", "mid"), _arg("--cam"), world=("--world" in sys.argv) or _arg("--cam") is None,
               ss=int(_arg("--ss", "1")), out=_arg("--out"), camera=_arg("--camera"))
