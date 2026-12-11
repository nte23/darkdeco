#!/usr/bin/env python3
"""cam.py -- the one camera every GARDENS concept painting uses (shared contract; do not change
the meaning of anything here: gk3d.py, gkflora.py and every concept script import it).

World (same as the game): x = east, y = up, z = south, metres. North is -z ("d" in the game's
plans is -z). The camera never pitches and never rolls: verticals stay vertical in every frame,
exactly like the game's shift lens. "Looking down" is a lens shift: move the horizon row v0.

    cam = Cam(pos=(x, y, z), yaw_deg=0.0, f=1000.0, u0=836.0, v0=470.0)
    yaw_deg: degrees to the RIGHT of north, seen from above (0 looks north = -z, 90 looks east = +x)
    f:       focal length in px (the game: 1000 px on a 1672 px wide frame, about 80 degrees wide)
    u0, v0:  principal point; v0 is the horizon row. Smaller v0 = horizon higher = more ground.

    u, v, d = cam.project((x, y, z))     # screen px and depth along the view axis (m); d <= 0: behind
    cam.px(m, d)                         # px spanned by m metres at depth d
    cam.unproject(u, v, d)               # world point at pixel (u, v) and depth d
    cam.faces(p, n)                      # True if a face through p with outward normal n is seen
    cam.clip_near(poly3d, near=0.5)      # clip a world polygon against d > near (list of points)
    cam.poly(poly3d)                     # clip + project -> ([(u, v), ...], d_min, d_max, d_mean) or None
"""
import math
import sys


def _low_priority():
    """Concept renders are long CPU jobs and the owner plays the game on this machine meanwhile:
    every process that imports the camera drops itself to idle priority (Windows only, harmless
    elsewhere). Nothing else depends on this."""
    if sys.platform != "win32":
        return
    try:
        import ctypes
        k32 = ctypes.windll.kernel32
        k32.GetCurrentProcess.restype = ctypes.c_void_p
        k32.SetPriorityClass.argtypes = [ctypes.c_void_p, ctypes.c_uint]
        k32.SetPriorityClass(k32.GetCurrentProcess(), 0x00000040)      # IDLE_PRIORITY_CLASS
    except Exception:
        pass


_low_priority()

W, H = 1672, 941


class Cam:
    def __init__(self, pos, yaw_deg=0.0, f=1000.0, u0=W / 2.0, v0=H / 2.0):
        self.pos = (float(pos[0]), float(pos[1]), float(pos[2]))
        self.yaw = float(yaw_deg)
        self.f = float(f)
        self.u0 = float(u0)
        self.v0 = float(v0)
        a = math.radians(self.yaw)
        self.fwd = (math.sin(a), 0.0, -math.cos(a))     # view axis (horizontal, always)
        self.right = (math.cos(a), 0.0, math.sin(a))    # screen +u

    # -- basic ------------------------------------------------------------------------------
    def depth(self, p):
        return (p[0] - self.pos[0]) * self.fwd[0] + (p[2] - self.pos[2]) * self.fwd[2]

    def project(self, p):
        rx = p[0] - self.pos[0]
        ry = p[1] - self.pos[1]
        rz = p[2] - self.pos[2]
        d = rx * self.fwd[0] + rz * self.fwd[2]
        xc = rx * self.right[0] + rz * self.right[2]
        if d <= 1e-6:
            return (float("nan"), float("nan"), d)
        return (self.u0 + self.f * xc / d, self.v0 - self.f * ry / d, d)

    def px(self, m, d):
        return m * self.f / d

    def unproject(self, u, v, d):
        xc = (u - self.u0) * d / self.f
        y = self.pos[1] - (v - self.v0) * d / self.f
        return (self.pos[0] + xc * self.right[0] + d * self.fwd[0], y,
                self.pos[2] + xc * self.right[2] + d * self.fwd[2])

    def faces(self, p, n):
        """True if the face through point p with outward normal n is turned to the camera."""
        vx, vy, vz = self.pos[0] - p[0], self.pos[1] - p[1], self.pos[2] - p[2]
        return vx * n[0] + vy * n[1] + vz * n[2] > 1e-9

    # -- polygons ---------------------------------------------------------------------------
    def clip_near(self, poly, near=0.5):
        """Sutherland-Hodgman against the plane depth = near. Returns a list of world points."""
        out = []
        n = len(poly)
        for i in range(n):
            a, b = poly[i], poly[(i + 1) % n]
            da, db = self.depth(a) - near, self.depth(b) - near
            if da >= 0:
                out.append(a)
            if (da >= 0) != (db >= 0):
                t = da / (da - db)
                out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t))
        return out

    def poly(self, poly3d, near=0.5):
        """Clip and project a world polygon. -> (pts2d, d_min, d_max, d_mean) or None if nothing is left."""
        c = self.clip_near(poly3d, near)
        if len(c) < 3:
            return None
        pr = [self.project(p) for p in c]
        ds = [q[2] for q in pr]
        return ([(q[0], q[1]) for q in pr], min(ds), max(ds), sum(ds) / len(ds))


if __name__ == "__main__":
    # self-test against the game camera (layerkit: camera (0, 5.2, 0) looking -Z, f 1000, pp (530, 440))
    cam = Cam((0.0, 5.2, 0.0), 0.0, 1000.0, 530.0, 440.0)
    u, v, d = cam.project((10.0, 0.0, -35.0))
    assert abs(u - (530 + 1000 * 10 / 35)) < 1e-6 and abs(v - (440 + 1000 * 5.2 / 35)) < 1e-6 and abs(d - 35) < 1e-9
    p = cam.unproject(u, v, d)
    assert max(abs(p[0] - 10), abs(p[1]), abs(p[2] + 35)) < 1e-6
    east = Cam((0, 0, 0), 90.0)
    assert abs(east.project((50.0, 0.0, 0.0))[0] - east.u0) < 1e-6 and east.project((50.0, 0.0, 10.0))[0] > east.u0
    assert cam.faces((0, 0, -10), (0, 0, 1)) and not cam.faces((0, 0, -10), (0, 0, -1))
    print("cam.py ok")
