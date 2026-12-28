# The enemies of Skyreach, Cinderdeep and The Unwritten. Run: modelz build tools/models_foes.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit
_name = kit._name
TAU = math.tau


def H(g, pts, col, e=0.0):
    """Faceted solid: the convex hull of a few points."""
    p = hull(_name(g), *pts, mat=col)
    kit.cur.append((p, g, col, e))
    return p


def P(g, prof, t, at, col, e=0.0, rot=None, plane='xz'):
    """Flat cut-out of thickness t; profile is in model space, shifted by `at`."""
    p = extrude(_name(g), prof, depth=t, plane=plane, mat=col)
    axis = {'xz': 1, 'xy': 2, 'zy': 0}[plane]
    off = list(at)
    off[axis] -= t / 2
    p.move(*off)
    return kit._reg(p, g, col, e, rot)


def W(g, path, r, col, e=0.0, end=1.0, n=5):
    """Tube along a path, radius r tapering to r * end."""
    p = sweep(_name(g), circle2d(r, n), path, scale=(1.0, end), mat=col)
    return kit._reg(p, g, col, e, None)


def S(g, size, at, col, e=0.0, rot=None, seg=None):
    """kit.S, with fewer sides on small balls to stay inside the triangle budgets."""
    big = max(size) if isinstance(size, tuple) else size
    cap = 6 if big < .2 else 7 if big < .4 else 9 if big < .75 else 12
    return kit.S(g, size, at, col, e, rot, min(seg or cap, cap))


def T(g, R, r, at, col, e=0.0, rot=None, axis='y', seg=10):
    """kit.T with a four-sided tube: thin trims do not need more."""
    p = torus(_name(g), R=R, r=r, at=at, mat=col, axis=axis, segments=seg, ring_segments=4)
    return kit._reg(p, g, col, e, rot)


def ribbon(g, path, width, col, e=0.0, end=.2, t=.035):
    """A flat strip along a path, wide in x so it shows from above."""
    n = len(path) - 1
    for i in range(n):
        ends = []
        for j in (i, i + 1):
            x, y, z = path[j]
            w = width * (1 - (1 - end) * j / n) / 2
            ends += [(x + dx, y + dy, z) for dx in (-w, w) for dy in (-t / 2, t / 2)]
        H(g, ends, col, e)


def legs4(col, foot, x, zf, zb, hip, r, foot_size):
    piv = {}
    for g, sx, z in (('leg_l', -1, zf), ('leg_r', 1, zf), ('leg_bl', -1, zb), ('leg_br', 1, zb)):
        C(g, r * .7, hip - .08, (sx * x, hip / 2 + .04, z), col, r2=r, seg=6)
        B(g, foot_size, (sx * x, foot_size[1] / 2, z + .04), foot)
        piv[g] = (sx * x, hip, z)
    return piv


# ---------------------------------------------------------------- Skyreach
def zephyr():
    w, m, v = '#f4fbff', '#8fe8c8', '#b9a4f0'
    V('tail', [(0, .1), (.07, .18), (.2, .4), (.12, .46), (.33, .68), (.22, .74), (.42, .98), (0, 1.06)], (0, 0, 0), w, .1, seg=9)
    for k, (y, R, c) in enumerate(((.4, .27, m), (.66, .4, w), (.92, .48, m))):
        T('tail', R, .03, (0, y, 0), c, .35, rot=(8 - k * 7, 0, 7 - k * 6), seg=12)
    S('body', (.66, .7, .54), (0, 1.3, 0), w, .1, seg=10)
    S('body', .17, (0, 1.27, .27), m, 1, seg=7)
    T('body', .25, .09, (0, 1.62, 0), m, .2, seg=11)
    for s, c in ((-1, m), (1, v)):
        ribbon('body', [(s * .14, 1.62, -.15), (s * .42, 1.74, -.5), (s * .7, 1.5, -.82), (s * .66, 1.7, -1.1), (s * .92, 1.86, -1.28)], .34, c, .25)
    S('head', (.56, .5, .52), (0, 1.9, .03), w, .1, seg=11)
    eyes('head', .12, 1.9, .27, .12, '#3fffc0', 1, '#0f3d33')
    W('head', [(0, 2.08, .08), (.02, 2.3, -.06), (.06, 2.34, -.28), (.04, 2.2, -.38)], .12, m, .3, end=.1)
    for g, s, c in (('arm_l', -1, m), ('arm_r', 1, v)):
        W(g, [(s * .3, 1.45, 0), (s * .62, 1.34, .1), (s * .82, 1.1, .24), (s * .74, .98, .38)], .11, w, .1, end=.55, n=6)
        S(g, .2, (s * .73, .97, .4), c, .5, seg=7)
    done('zephyr', {'head': (0, 1.68, 0), 'arm_l': (-.3, 1.45, 0), 'arm_r': (.3, 1.45, 0), 'tail': (0, 1.05, 0)})


def ram():
    fl, fl2, sk, gd = '#f6f4ff', '#d9d2f2', '#5b4a72', '#ffc02e'
    S('body', (1.15, .95, 1.35), (0, 1.02, -.15), fl2, seg=10)
    for x, y, z, s in ((0, 1.36, .12, .78), (-.36, 1.22, -.4, .66), (.36, 1.22, -.4, .66), (0, 1.3, -.62, .66),
                       (-.46, 1.06, .2, .6), (.46, 1.06, .2, .6), (0, .98, -.82, .5)):
        S('body', s, (x, y, z), fl, seg=8)
    S('head', (.6, .58, .55), (0, 1.38, .62), sk, seg=9)
    H('head', [(-.2, 1.5, .75), (.2, 1.5, .75), (-.13, 1.08, 1.14), (.13, 1.08, 1.14), (-.17, 1.14, .7), (.17, 1.14, .7), (0, 1.36, 1.14)], sk)
    S('head', (.5, .3, .42), (0, 1.73, .6), fl, seg=8)
    for s in (-1, 1):
        S('head', .12, (s * .17, 1.43, .9), '#ffe66b', 1, seg=7)
        # spiral horn: out from the crown, back, down, forward and in again
        pts = []
        for i in range(13):
            a = i / 12 * 1.55 * TAU
            r = .34 * (1 - .5 * i / 12)
            pts.append((s * (.27 + .36 * math.sin(i / 12 * math.pi * .72)), 1.36 + r * math.cos(a), .52 - r * math.sin(a)))
        W('head', pts, .135, gd, .2, end=.22, n=6)
    piv = legs4(sk, gd, .34, .3, -.6, .68, .13, (.24, .16, .28))
    S('tail', .36, (0, 1.18, -1.05), fl, seg=7)
    done('ram', {'head': (0, 1.35, .42), 'tail': (0, 1.15, -.9), **piv})


def kite():
    r, g_, p, y = '#e8508f', '#5ec9b0', '#f5e9ff', '#ffc53d'
    S('body', (.55, .34, 1.2), (0, 1.4, 0), '#7a54b8', seg=10)
    H('body', [(0, 1.66, .05), (-.2, 1.46, .2), (.2, 1.46, .2), (0, 1.45, -.45), (0, 1.45, .62)], y, .15)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        root_f, root_b, tip, mid = (.16, .62), (.16, -.55), (1.6, -.12), (.82, .02)
        for tri, c, yy in (([root_f, (.86, .29), mid], r, 1.43), ([root_f, mid, root_b], p, 1.42),
                           ([(.86, .29), tip, mid], g_, 1.425), ([mid, tip, (.86, -.38), root_b], y, 1.415)):
            P(g, [(s * x, z) for x, z in tri], .06, (0, yy, 0), c, .1)
        for path in ([(.16, .62), (1.6, -.12), (.16, -.55)], [(.16, .02), (1.56, -.12)], [(.86, .29), (.86, -.38)]):
            W(g, [(s * x, 1.46, z) for x, z in path], .028, '#4b2e78', n=4)
        W(g, [(s * 1.56, 1.42, -.12), (s * 1.68, 1.18, -.2), (s * 1.62, 1.02, -.34)], .045, r, .3, end=.3, n=4)
    S('head', (.5, .34, .44), (0, 1.45, .66), '#7a54b8', seg=9)
    S('head', (.36, .28, .24), (0, 1.52, .83), '#fff6c9', .9, seg=10)
    S('head', (.1, .2, .1), (0, 1.54, .95), '#2a1140', seg=7)
    for s in (-1, 1):
        K('head', .07, .34, (s * .19, 1.55, .92), y, rot=(70, 0, -s * 18), seg=5)
    path = [(0, 1.4, -.5), (.18, 1.46, -.9), (-.16, 1.56, -1.3), (.14, 1.7, -1.65), (0, 1.86, -1.95)]
    W('tail', path, .05, '#4b2e78', end=.4, n=4)
    for i, c in enumerate((y, r, g_, y)):
        x, yy, z = path[i + 1]
        for s in (-1, 1):
            H('tail', [(x, yy + .03, z), (x, yy - .03, z), (x + s * .27, yy, z + .13), (x + s * .27, yy, z - .13)], c, .4)
    for s in (-1, 1):
        Q('arm_l' if s < 0 else 'arm_r', .065, .2, (s * 1.58, 1.46, -.12), '#8ff2ff', .9)
    Q('tail', .07, .24, (0, 1.86, -1.98), '#8ff2ff', .9)
    done('kite', {'arm_l': (-.16, 1.43, 0), 'arm_r': (.16, 1.43, 0), 'head': (0, 1.42, .5), 'tail': (0, 1.4, -.5)})


def stormknight():
    st, dk, gd, bolt = '#6a5a9e', '#3b315e', '#e8b93c', '#ffe94a'
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .19, .7, (s * .28, .55, 0), dk, r2=.16, seg=7)
        B(g, (.38, .28, .52), (s * .29, .14, .06), st, bev=.06)
        S(g, (.3, .26, .24), (s * .28, .6, .13), gd, seg=7)
    H('body', [(sx * x, y, sz * z) for sx in (-1, 1) for sz in (-1, 1) for x, y, z in ((.34, .85, .25), (.62, 1.68, .4), (.4, 1.94, .28))], st)
    T('body', .38, .08, (0, .92, 0), gd, seg=11)
    B('body', (.4, .42, .14), (0, .72, .26), dk, rot=(-6, 0, 0))
    Q('body', .11, .34, (0, 1.5, .42), bolt, 1)
    B('head', (.5, .44, .48), (0, 2.14, .06), dk, bev=.1)
    B('head', (.4, .09, .06), (0, 2.16, .31), bolt, 1)
    B('head', (.09, .2, .06), (0, 2.06, .31), bolt, 1)
    H('head', [(-.06, 2.34, .3), (.06, 2.34, .3), (-.06, 2.34, -.26), (.06, 2.34, -.26), (0, 2.62, -.18), (0, 2.5, .14)], gd)
    for s in (-1, 1):
        H('head', [(s * .24, 2.3, .12), (s * .24, 2.12, .08), (s * .24, 2.22, -.14), (s * .46, 2.52, -.14)], gd)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        S(g, (.58, .46, .6), (s * .76, 1.8, 0), st, seg=9)
        K(g, .13, .34, (s * .9, 2.08, 0), gd, rot=(0, 0, -s * 35), seg=5)
        C(g, .14, .6, (s * .84, 1.42, .08), dk, r2=.16, rot=(-18, 0, 0), seg=7)
        S(g, .32, (s * .86, 1.1, .2), st, seg=8)
    # tower shield held in front
    sh = [(-.46, 1.82), (-.26, 2.02), (.26, 2.02), (.46, 1.82), (.46, .48), (0, .22), (-.46, .48)]
    cx = -.66
    P('arm_l', sh, .12, (cx, 0, .56), gd, plane='xy')
    P('arm_l', [(x * .8, 1.14 + (y - 1.14) * .88) for x, y in sh], .06, (cx, 0, .63), st, plane='xy')
    P('arm_l', [(.1, 1.75), (-.2, 1.1), (.0, 1.14), (-.1, .55), (.22, 1.3), (.02, 1.26), (.2, 1.75)], .05, (cx, 0, .675), bolt, .9, plane='xy')
    # lightning mace
    W('arm_r', [(.86, 1.1, .06), (.9, 1.1, .7)], .055, dk, n=6)
    S('arm_r', .34, (.91, 1.1, .82), gd, seg=8)
    S('arm_r', .25, (.91, 1.1, .97), bolt, 1, seg=8)
    for i in range(6):
        t = i / 6 * TAU
        K('arm_r', .07, .32, (.91 + math.cos(t) * .24, 1.1 + math.sin(t) * .24, .84), bolt, .8, rot=(0, 0, math.degrees(t) - 90), seg=4)
    done('stormknight', {'head': (0, 1.92, 0), 'arm_l': (-.66, 1.8, 0), 'arm_r': (.66, 1.8, 0), 'leg_l': (-.28, .88, 0), 'leg_r': (.28, .88, 0)})


def eel():
    c, b, fin, gl = '#2e4a86', '#8fb8e8', '#7b5fd0', '#ffe83d'
    # segmented body from neck back to the tail joint, then the tail
    seg = [(0.0, .66, .62, .62), (.3, .42, .6, .2), (.42, .0, .56, -.28), (.16, -.4, .5, -.74)]
    for i, (x, z, d, _) in enumerate([(0, .72, .66, 0), (.22, .32, .64, 0), (.24, -.14, .58, 0), (.02, -.56, .5, 0)]):
        S('body', (d, d * .92, .66), (x, d * .48, z), c, seg=9)
        S('body', (d * .8, d * .45, .56), (x, d * .24, z + .02), b, seg=7)
        T('body', d * .46, .045, (x, d * .48, z - .24), gl, 1, axis='z', seg=9)
        P('body', [(z - .28, d * .82), (z + .2, d * .86), (z - .08, d * .92 + .42 - i * .03), (z - .36, d * .92 + .3)], .06, (x, 0, 0), fin, .2, plane='zy')
    path = [(-.02, .26, -.78), (-.24, .22, -1.12), (-.22, .18, -1.46), (.04, .16, -1.72), (.3, .2, -1.9)]
    W('tail', path, .23, c, end=.2, n=6)
    P('tail', [(-.95, .34), (-1.3, .7), (-1.62, .5), (-1.55, .26)], .05, (-.22, 0, 0), fin, .2, plane='zy')
    P('tail', [(.12, -1.74), (.62, -1.86), (.42, -2.02), (.56, -2.22), (.1, -1.98)], .06, (0, .18, 0), gl, .9)
    for s in (-1, 1):
        P('body', [(s * .24, .82), (s * .82, .46), (s * .62, .34), (s * .26, .46)], .05, (0, .2, 0), fin, .3)
    # raised head
    W('head', [(0, .4, .82), (0, .72, 1.05), (0, 1.0, 1.14)], .27, c, end=.85, n=6)
    S('head', (.66, .5, .76), (0, 1.14, 1.32), c, seg=10)
    P('head', [(.9, 1.3), (1.5, 1.34), (1.02, 1.72), (.72, 1.6)], .06, (0, 0, 0), gl, .7, plane='zy')
    for s in (-1, 1):
        S('head', .17, (s * .22, 1.27, 1.56), gl, 1, seg=8)
        S('head', .07, (s * .23, 1.29, 1.64), '#141c33', seg=6)
        W('head', [(s * .26, 1.1, 1.5), (s * .56, 1.34, 1.42), (s * .7, 1.56, 1.12)], .035, gl, 1, end=.4, n=4)
        K('head', .04, .16, (s * .17, .94, 1.6), '#ffffff', rot=(180, 0, 0), seg=4)
    S('jaw', (.52, .18, .6), (0, .86, 1.38), b, seg=9)
    for s in (-1, 1):
        K('jaw', .035, .13, (s * .12, .97, 1.6), '#ffffff', seg=4)
    done('eel', {'head': (0, .5, .85), 'jaw': (0, .95, 1.12), 'tail': (-.02, .26, -.78)})


def coil():
    st, st2, cu, gl = '#8d89a6', '#5d587a', '#d9813f', '#8ff3ff'
    V('body', [(0, 0), (.72, 0), (.7, .2), (.52, .24), (.46, .52), (0, .52)], (0, 0, 0), st, seg=8)
    for i in range(4):
        t = i / 4 * TAU + TAU / 8
        x, z = math.cos(t) * .58, math.sin(t) * .58
        B('body', (.22, .34, .22), (x, .28, z), st2, bev=.04)
        Q('body', .07, .26, (x, .56, z), gl, .9)
    C('body', .14, 1.35, (0, 1.18, 0), st2, seg=8)
    for i, R in enumerate((.42, .37, .32, .27)):
        T('body', R, .075, (0, .68 + i * .3, 0), cu, seg=11)
    C('body', .25, .1, (0, 1.84, 0), '#e8c25a', seg=8)
    S('body', .12, (0, .34, .5), gl, 1, seg=7)
    for s in (-1, 1):
        S('body', .1, (s * .15, .4, .48), gl, 1, seg=7)
    S('head', .62, (0, 2.24, 0), gl, 1, seg=10)
    T('head', .42, .035, (0, 2.24, 0), '#e8c25a', .2, rot=(20, 0, 18), seg=14)
    for i in range(3):
        t = i / 3 * TAU + .5
        c, s = math.cos(t), math.sin(t)
        W('head', [(c * .26, 2.3, s * .26), (c * .5, 2.5, s * .5), (c * .46, 2.34, s * .46), (c * .68, 2.54, s * .68)], .035, '#ffffff', 1, end=.3, n=4)
    done('coil', {'head': (0, 1.9, 0)})


def glassmoth():
    lead, pink, teal, pale = '#3d2a52', '#ff77b7', '#3fd6c6', '#ffe0a8'
    S('body', (.34, .34, .6), (0, 1.3, .05), lead, seg=8)
    for i, (d, c) in enumerate(((.3, teal), (.25, lead), (.19, pink))):
        S('body', (d, d, .3), (0, 1.24 - i * .04, -.34 - i * .2), c, .2, seg=8)
    S('head', .34, (0, 1.38, .46), lead, seg=8)
    for s in (-1, 1):
        S('head', .18, (s * .13, 1.43, .58), '#c8fff6', 1, seg=8)
        W('head', [(s * .08, 1.5, .52), (s * .24, 1.82, .72), (s * .46, 1.95, .7)], .022, lead, n=4)
        S('head', .1, (s * .47, 1.95, .7), pink, .9, seg=6)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        fore = [(.12, .3), (.55, .86), (1.25, 1.0), (1.55, .72), (1.32, .2), (.7, .02), (.12, .02)]
        hind = [(.12, .0), (.68, -.04), (1.06, -.38), (.98, -.82), (.6, -.96), (.28, -.62), (.12, -.2)]
        for poly, y in ((fore, 1.34), (hind, 1.31)):
            W(g, [(s * x, y, z) for x, z in poly + poly[:1]], .032, lead, n=4)
        # stained-glass panes, fanned from the root
        for poly, y, cols in ((fore, 1.34, (teal, pink, teal, pink, pale)), (hind, 1.31, (pink, teal, pink, teal, pale))):
            root = poly[0]
            for k in range(1, len(poly) - 1):
                tri = [root, poly[k], poly[k + 1]]
                P(g, [(s * x, z) for x, z in tri], .04, (0, y, 0), cols[k - 1], .35)
                W(g, [(s * root[0], y + .02, root[1]), (s * poly[k][0], y + .02, poly[k][1])], .018, lead, n=3)
        S(g, (.3, .07, .3), (s * 1.08, 1.37, .64), pale, .8, seg=8)
        S(g, (.2, .07, .2), (s * .72, 1.34, -.58), '#c8fff6', .8, seg=7)
    done('glassmoth', {'arm_l': (-.12, 1.33, 0), 'arm_r': (.12, 1.33, 0), 'head': (0, 1.35, .3)})


def mantis():
    m, d, v, gl = '#cfe6f2', '#6f86a8', '#b79cf0', '#ff5fc0'
    # rear abdomen, then the upright thorax
    H('body', [(0, 1.22, -.05), (-.38, .98, -.55), (.38, .98, -.55), (0, 1.28, -.62), (0, .72, -.55), (0, 1.0, -1.45)], m)
    H('body', [(0, 1.32, -.3), (-.3, 1.15, -.62), (.3, 1.15, -.62), (0, 1.08, -1.4)], v, .15)
    H('body', [(-.2, .85, -.1), (.2, .85, -.1), (-.2, .95, .24), (.2, .95, .24), (-.27, 1.75, .06), (.27, 1.75, .06), (0, 1.7, .36), (0, 1.8, -.14)], m)
    Q('body', .11, .36, (0, 1.4, .3), gl, 1)
    C('body', .1, .3, (0, 1.85, .14), d, seg=6)
    H('head', [(0, 1.92, .08), (-.42, 2.18, .24), (.42, 2.18, .24), (0, 2.26, .02), (0, 1.86, .5), (0, 2.16, .42)], m)
    for s in (-1, 1):
        S('head', (.24, .22, .22), (s * .32, 2.18, .3), gl, 1, seg=8)
        W('head', [(s * .1, 2.22, .24), (s * .24, 2.42, .14), (s * .46, 2.46, -.1)], .022, d, n=4)
        K('head', .045, .2, (s * .08, 1.84, .5), d, rot=(160, 0, s * 15), seg=4)
    piv = {}
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        W(g, [(s * .24, 1.6, .1), (s * .58, 1.42, .2), (s * .66, 1.86, .52)], .09, d, end=.85, n=5)
        S(g, .22, (s * .66, 1.86, .52), v, seg=6)
        # scythe: broad curved blade hooking forward and out from the raised wrist
        spine = [(.66, 1.86, .5), (.74, 2.08, .82), (.86, 1.92, 1.14), (.94, 1.56, 1.38), (.9, 1.04, 1.44)]
        edge = [(.64, 1.74, .52), (.66, 1.8, .8), (.7, 1.62, .98), (.78, 1.42, 1.16), (.9, 1.04, 1.44)]
        for i in range(4):
            H(g, [(s * (x + dx), y, z) for x, y, z in spine[i:i + 2] for dx in (-.07, .07)]
              + [(s * x, y, z) for x, y, z in edge[i:i + 2]], m)
        W(g, [(s * x, y, z) for x, y, z in edge], .032, gl, .9, end=.3, n=4)
        piv[g] = (s * .24, 1.6, .1)
    for g, s, z, kz, fz in (('leg_l', -1, .08, .42, .66), ('leg_r', 1, .08, .42, .66), ('leg_bl', -1, -.4, -.8, -1.0), ('leg_br', 1, -.4, -.8, -1.0)):
        W(g, [(s * .18, .95, z), (s * .72, 1.18, kz)], .075, d, end=.8, n=5)
        W(g, [(s * .72, 1.18, kz), (s * .96, .03, fz)], .065, m, end=.35, n=5)
        S(g, .15, (s * .72, 1.18, kz), v, seg=6)
        piv[g] = (s * .18, .95, z)
    done('mantis', {'head': (0, 1.9, .14), **piv})


def razorbloom():
    stem, leaf, pk, pk2, pale = '#4f9a58', '#6cbf62', '#ff6fa8', '#c93b7e', '#fff0d8'
    for i in range(5):
        t = i / 5 * TAU + .3
        c, s = math.cos(t), math.sin(t)
        W('body', [(c * .1, .5, s * .1), (c * .42, .36, s * .42), (c * .68, .04, s * .68)], .09, stem, end=.4)
    V('body', [(0, .34), (.24, .42), (.14, .66), (.11, 1.05), (0, 1.1)], (0, 0, 0), stem, seg=8)
    for s in (-1, 1):
        H('body', [(s * .08, .8, 0), (s * .5, 1.02, .22), (s * .5, 1.02, -.22), (s * .9, .92, 0), (s * .48, .9, 0)], leaf)
    # flower head tipped up toward the camera
    tilt = math.radians(38)
    up, fwd = np.array((0, math.cos(tilt), -math.sin(tilt))), np.array((0, math.sin(tilt), math.cos(tilt)))
    o = np.array((0, 1.34, .05))
    at = lambda u, v, n: tuple(o + np.array((u, 0, 0)) + up * v + fwd * n)
    for ring, (n_, r0, r1, col, depth, off) in enumerate(((7, .3, .8, pk2, -.08, 0), (7, .25, .66, pk, .04, .5))):
        for i in range(n_):
            a = (i + off) / n_ * TAU + TAU / 4
            pt = lambda r, da, d: at(math.cos(a + da) * r, math.sin(a + da) * r, d)
            H('head', [pt(r0 * .5, 0, depth - .06), pt(r0, -.5, depth), pt(r0, .5, depth), pt(r1, .2, depth + .12), pt(r0 + .1, 0, depth + .08)], col, .1)
    S('head', (.56, .52, .4), at(0, 0, .0), stem, seg=10)
    S('head', (.44, .42, .16), at(0, 0, .2), '#3a0d2c', seg=10)
    S('head', .14, at(0, 0, .26), '#ffe14d', 1, seg=8)
    for i in range(10):
        a = i / 10 * TAU
        base = lambda da, r: at(math.cos(a + da) * r, math.sin(a + da) * r, .22)
        H('head', [base(-.2, .25), base(.2, .25), base(0, .3), at(math.cos(a) * .13, math.sin(a) * .13, .38)], pale, .2)
    for s in (-1, 1):
        S('head', .15, at(s * .17, .3, .2), '#ffe14d', 1, seg=8)
        S('head', .065, at(s * .17, .3, .27), '#2a1020', seg=6)
    done('razorbloom', {'head': (0, 1.08, 0)})


# ---------------------------------------------------------------- Cinderdeep
def cinder():
    coal, coal2, lava, hot = '#2b2627', '#453c3c', '#ff6a1f', '#ffc53a'
    S('body', (.66, .62, .62), (0, .6, 0), coal, seg=10)
    T('body', .325, .03, (0, .6, 0), '#b98b3e', seg=12)
    for x, y, z, a in ((-.17, .72, .27, 35), (.19, .5, .27, -40), (.02, .42, .3, 80)):
        B('body', (.19, .035, .05), (x, y, z), lava, 1, rot=(0, 0, a))
    W('body', [(0, .8, -.24), (0, .98, -.4), (.08, 1.02, -.52)], .03, '#d9b98a', n=4)
    Q('body', .09, .22, (.09, 1.05, -.54), hot, 1)
    H('head', [(-.24, .86, .12), (.24, .86, .12), (-.2, .88, -.18), (.2, .88, -.18), (-.27, 1.1, .08), (.27, 1.1, .08), (0, 1.14, -.22), (0, .96, .28)], coal2)
    eyes('head', .11, 1.02, .2, .13, hot, 1)
    B('head', (.2, .04, .05), (0, .92, .24), lava, 1)
    for x, y, z, r, h, rz in ((0, 1.28, -.02, .17, .42, 0), (-.16, 1.2, -.03, .11, .3, 28), (.16, 1.2, -.03, .11, .3, -28)):
        K('head', r, h, (x, y, z), lava, .9, rot=(-14, 0, rz), seg=6)
    K('head', .08, .26, (0, 1.3, .06), hot, 1, seg=5)
    for s in (-1, 1):
        K('head', .07, .34, (s * .35, 1.04, -.02), coal, rot=(0, 0, -s * 72), seg=5)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        W(g, [(s * .29, .74, 0), (s * .48, .66, .06), (s * .52, .46, .18)], .06, coal2, n=5)
        S(g, .17, (s * .52, .44, .2), coal, seg=7)
        S(g, .07, (s * .52, .46, .29), lava, .9, seg=5)
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .08, .3, (s * .17, .22, 0), coal2, seg=6)
        S(g, (.22, .15, .32), (s * .18, .075, .06), coal, seg=7)
    done('cinder', {'head': (0, .87, 0), 'arm_l': (-.29, .74, 0), 'arm_r': (.29, .74, 0), 'leg_l': (-.17, .36, 0), 'leg_r': (.17, .36, 0)})


def ashhound():
    c, d, lava, hot = '#27222a', '#3a3138', '#ff5a1a', '#ffc53a'
    H('body', [(-.3, .8, .5), (.3, .8, .5), (-.27, 1.3, .38), (.27, 1.3, .38), (0, .78, .68), (-.16, .92, -.62), (.16, .92, -.62), (-.14, 1.14, -.62), (.14, 1.14, -.62), (0, 1.36, .1)], c)
    S('body', (.42, .44, .5), (0, 1.02, -.56), c, seg=8)
    for s in (-1, 1):
        for k, z in enumerate((.3, .02, -.26)):
            W('body', [(s * .12, 1.33 - k * .06, z + .1), (s * .3, 1.12 - k * .03, z), (s * .25, .92, z - .1)], .024, lava, 1, end=.4, n=3)
    for i, (y, z, h) in enumerate(((1.64, .5, .6), (1.54, .24, .56), (1.42, -.02, .46), (1.3, -.28, .34))):
        K('body', .15 - i * .018, h, (0, y - .05, z), lava if i % 2 == 0 else hot, .9, rot=(-48, 0, 0), seg=5)
        for s in (-1, 1):
            K('body', .09, h * .7, (s * .2, y - .22, z - .04), lava, .9, rot=(-55, 0, -s * 30), seg=4)
    W('head', [(0, 1.14, .42), (0, 1.36, .72)], .18, c, n=7)
    H('head', [(sx * x, y, z) for sx in (-1, 1) for x, y, z in ((.24, 1.36, .7), (.2, 1.62, .76), (.11, 1.34, 1.24), (.09, 1.47, 1.24))], c)
    H('head', [(-.16, 1.27, .74), (.16, 1.27, .74), (-.08, 1.22, 1.15), (.08, 1.22, 1.15), (0, 1.3, .7)], d)
    B('head', (.18, .03, .42), (0, 1.305, .97), lava, 1)
    S('head', .1, (0, 1.45, 1.25), d, seg=6)
    for s in (-1, 1):
        S('head', .11, (s * .16, 1.53, .97), hot, 1, seg=7)
        H('head', [(s * .07, 1.58, .76), (s * .24, 1.56, .74), (s * .16, 1.6, .64), (s * .27, 1.9, .56)], d)
        K('head', .03, .12, (s * .07, 1.27, 1.17), '#f5ead0', rot=(180, 0, 0), seg=4)
    piv = {}
    for g, s, z, back in (('leg_l', -1, .42, False), ('leg_r', 1, .42, False), ('leg_bl', -1, -.56, True), ('leg_br', 1, -.56, True)):
        x = s * .27
        path = [(x, .98, z), (x, .56, z - .2 if back else z + .02), (x, .06, z - .06 if back else z + .1)]
        W(g, path, .13, c, end=.45, n=6)
        B(g, (.18, .1, .28), (x, .05, path[2][2] + .06), d)
        S(g, .09, (x, .56, path[1][2] + .07), lava, 1, seg=5)
        piv[g] = (x, .96, z)
    path = [(0, 1.08, -.72), (0, 1.28, -1.04), (0, 1.52, -1.2)]
    W('tail', path, .08, c, end=.6)
    K('tail', .15, .48, (0, 1.69, -1.3), lava, .9, rot=(-32, 0, 0), seg=6)
    K('tail', .08, .32, (0, 1.66, -1.22), hot, 1, rot=(-20, 0, 0), seg=5)
    done('ashhound', {'head': (0, 1.18, .46), 'tail': (0, 1.08, -.7), **piv})


def salamander():
    c, d, b, lava, hot = '#35282b', '#231a1e', '#d9632a', '#ff7a1f', '#ffc93a'
    S('body', (1.05, .72, 1.3), (0, .6, -.1), c, seg=12)
    S('body', (.85, .4, 1.1), (0, .42, -.05), b, .15, seg=9)
    for x, z, s in ((0, .15, .28), (-.25, -.12, .22), (.24, -.3, .24), (-.06, -.46, .2), (.26, .12, .16), (-.3, .22, .15)):
        y = .6 + .36 * math.sqrt(max(0, 1 - (x / .525) ** 2 - ((z + .1) / .65) ** 2))
        S('body', (s, s * .45, s), (x, y, z), lava, 1, seg=7)
    H('head', [(sx * x, y, z) for sx in (-1, 1) for x, y, z in ((.34, .66, .42), (.26, .96, .5), (.46, .8, .78), (.3, .94, .86), (.22, .74, 1.24), (.14, .84, 1.22))], c)
    for s in (-1, 1):
        S('head', .25, (s * .27, .96, .76), d, seg=8)
        S('head', .18, (s * .29, 1.0, .84), hot, 1, seg=8)
        S('head', (.035, .11, .05), (s * .29, 1.0, .93), '#1d1210', seg=5)
        S('head', .07, (s * .09, .85, 1.22), lava, .9, seg=5)
        for k in (0, 1):
            K('head', .07, .34 - k * .08, (s * (.42 + k * .02), .9 - k * .14, .5 - k * .04), lava, .8, rot=(-25, 0, -s * (55 + k * 35)), seg=4)
    S('jaw', (.66, .2, .72), (0, .6, .86), d, seg=10)
    S('jaw', (.54, .4, .48), (0, .44, .74), hot, .95, seg=10)
    B('jaw', (.3, .03, .44), (0, .7, .96), lava, 1)
    piv = {}
    for g, s, z in (('leg_l', -1, .3), ('leg_r', 1, .3), ('leg_bl', -1, -.48), ('leg_br', 1, -.48)):
        W(g, [(s * .36, .52, z), (s * .72, .42, z + .05), (s * .78, .07, z + .12)], .15, c, end=.7, n=6)
        S(g, (.3, .12, .32), (s * .8, .06, z + .18), d, seg=7)
        for k in (-1, 0, 1):
            K(g, .04, .12, (s * .8 + k * .09, .05, z + .36), hot, .7, rot=(90, 0, 0), seg=4)
        piv[g] = (s * .38, .52, z)
    path = [(0, .6, -.64), (.02, .46, -1.0), (.2, .42, -1.3), (.34, .6, -1.52), (.3, .88, -1.6)]
    W('tail', path, .27, c, end=.3, n=6)
    Q('tail', .17, .56, (.29, 1.12, -1.6), lava, .9)
    K('tail', .1, .36, (.29, 1.2, -1.52), hot, 1, rot=(20, 0, 0), seg=5)
    for p in path[1:3]:
        S('tail', .14, (p[0], p[1] + .2, p[2]), lava, 1, seg=6)
    done('salamander', {'head': (0, .75, .45), 'jaw': (0, .66, .55), 'tail': (0, .58, -.66), **piv})


def automaton():
    br, br2, ir, lava, hot = '#c99a3f', '#8d6428', '#3a3236', '#ff6a1a', '#ffc53a'
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .16, .9, (s * .36, .7, 0), ir, seg=7)
        C(g, .24, .5, (s * .37, .5, 0), br, r2=.2, seg=8)
        B(g, (.5, .26, .66), (s * .38, .13, .06), br2)
        S(g, .3, (s * .36, .86, .06), br2, seg=7)
    C('body', .34, .3, (0, 1.22, 0), ir, seg=9)
    S('body', (1.35, 1.15, .95), (0, 1.86, 0), br, seg=11)
    T('body', .36, .09, (0, 1.82, .46), br2, axis='z', seg=10)
    C('body', .32, .1, (0, 1.82, .44), lava, e=1, axis='z', seg=12)
    S('body', (.3, .34, .1), (0, 1.78, .5), hot, 1, seg=8)
    for x in (-.14, 0, .14):
        B('body', (.045, .68, .05), (x, 1.82, .56), ir)
    for s in (-1, 1):
        C('body', .13, .75, (s * .3, 2.4, -.34), ir, seg=8)
        S('body', .16, (s * .3, 2.78, -.34), lava, 1, seg=6)
    V('head', [(0, 2.36), (.33, 2.36), (.34, 2.58), (.26, 2.74), (.12, 2.82), (0, 2.82)], (0, 0, .12), br, seg=10)
    B('head', (.46, .13, .1), (0, 2.56, .43), ir)
    eyes('head', .11, 2.56, .47, .12, hot, 1)
    B('head', (.3, .08, .12), (0, 2.42, .42), br2)
    C('head', .06, .2, (0, 2.9, .12), br2, seg=6)
    S('head', .14, (0, 3.0, .12), hot, 1, seg=6)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        S(g, .6, (s * .86, 2.18, 0), br2, seg=9)
        C(g, .14, .6, (s * .98, 1.76, .04), ir, seg=7)
        C(g, .25, .5, (s * 1.02, 1.34, .1), br, r2=.2, seg=8)
        C(g, .1, .24, (s * 1.02, 1.04, .12), '#e8e0d0', seg=7)
        B(g, (.54, .44, .56), (s * 1.04, .76, .16), br2)
        for k in (-1, 0, 1):
            B(g, (.13, .14, .12), (s * 1.04 + k * .16, .7, .48), br)
        S(g, .16, (s * 1.3, .8, .2), lava, 1, seg=6)
    done('automaton', {'head': (0, 2.36, .1), 'arm_l': (-.82, 2.18, 0), 'arm_r': (.82, 2.18, 0), 'leg_l': (-.36, 1.12, 0), 'leg_r': (.36, 1.12, 0)})


def sawling():
    br, br2, ir, st, lava = '#c99a3f', '#8d6428', '#2f2a2e', '#b9bcc6', '#ff6a1a'
    # chassis hugs both faces of the blade and carries it on an axle
    for s in (-1, 1):
        H('body', [(s * x, y, z) for x in (.14, .34) for y, z in ((.12, -.5), (.12, .5), (.4, -.38), (.4, .38), (.92, 0))], br)
        C('body', .17, .1, (s * .37, .8, 0), br2, axis='x', seg=9)
        S('body', .12, (s * .42, .8, 0), lava, 1, seg=6)
        for z in (-.38, .38):
            C('body', .14, .14, (s * .3, .14, z), ir, axis='x', seg=8)
        C('body', .06, .46, (s * .26, 1.0, -.45), ir, rot=(-28, 0, 0), seg=6)
        S('body', .12, (s * .26, 1.22, -.57), lava, 1, seg=6)
    # eye on a stalk in front of the blade
    for s in (-1, 1):
        W('body', [(s * .26, .34, .38), (s * .2, .38, .72), (s * .08, .42, .8)], .055, br2, n=5)
    S('body', .36, (0, .42, .82), br2, seg=10)
    S('body', .25, (0, .43, .94), '#ffd23a', 1, seg=9)
    S('body', (.07, .15, .07), (0, .44, 1.05), ir, seg=6)
    C('head', .56, .1, (0, .8, 0), st, axis='x', seg=18)
    n = 14
    for i in range(n):
        a = i / n * TAU
        pt = lambda r, da: (r * math.sin(a + da), .8 + r * math.cos(a + da))
        P('head', [pt(.52, -.25), pt(.7, .2), pt(.52, .22)], .08, (0, 0, 0), '#e6e9f0', plane='zy')
    for s in (-1, 1):
        T('head', .36, .025, (s * .06, .8, 0), lava, 1, axis='x', seg=18)
        for i in range(4):
            a = i / 4 * TAU + .4
            C('head', .075, .03, (s * .055, .8 + .46 * math.cos(a), .46 * math.sin(a)), ir, axis='x', seg=6)
    done('sawling', {'head': (0, .8, 0)})


def gunner():
    c, d, br, lava, hot = '#5b5560', '#2f2a32', '#c99a3f', '#ff6a1a', '#ffc53a'
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .09, .5, (s * .24, .72, -.03), d, seg=6)
        C(g, .12, .46, (s * .25, .32, .02), c, r2=.09, seg=7)
        S(g, .2, (s * .25, .55, .02), br, seg=6)
        B(g, (.3, .16, .46), (s * .26, .08, .07), d)
    B('body', (.4, .22, .3), (0, 1.0, 0), d)
    H('body', [(sx * x, y, sz * z) for sx in (-1, 1) for sz in (-1, 1) for x, y, z in ((.24, 1.06, .2), (.46, 1.6, .3), (.34, 1.78, .22))], c)
    B('body', (.3, .2, .08), (0, 1.45, .3), lava, 1)
    B('body', (.06, .26, .1), (0, 1.45, .31), d)
    B('body', (.54, .62, .32), (0, 1.52, -.42), br, bev=.06)
    for s in (-1, 1):
        C('body', .08, .32, (s * .17, 1.94, -.44), d, seg=6)
    V('head', [(0, 1.82), (.26, 1.82), (.3, 2.02), (.22, 2.2), (0, 2.26)], (0, 0, .03), br, seg=10)
    B('head', (.42, .11, .14), (0, 2.02, .27), d)
    S('head', .16, (0, 2.02, .34), hot, 1, seg=8)
    C('head', .02, .22, (.2, 2.3, -.05), d, seg=4)
    S('head', .08, (.2, 2.42, -.05), lava, 1, seg=5)
    S('arm_l', .36, (-.56, 1.64, 0), br, seg=8)
    W('arm_l', [(-.58, 1.62, 0), (-.68, 1.32, -.02), (-.66, 1.1, .2)], .09, d, n=6)
    B('arm_l', (.22, .2, .24), (-.66, 1.06, .24), c, bev=.04)
    for k in (-1, 1):
        K('arm_l', .045, .2, (-.66 + k * .07, 1.05, .42), br, rot=(90, 0, 0), seg=4)
    S('arm_r', .46, (.62, 1.64, 0), br, seg=9)
    W('arm_r', [(.66, 1.6, 0), (.72, 1.34, .06), (.72, 1.26, .22)], .12, d, n=6)
    C('arm_r', .24, .44, (.72, 1.26, .34), c, axis='z', seg=10)
    T('arm_r', .24, .04, (.72, 1.26, .54), br, axis='z', seg=10)
    for i in range(5):
        t = i / 5 * TAU
        x, y = .72 + math.cos(t) * .13, 1.26 + math.sin(t) * .13
        C('arm_r', .056, .66, (x, y, .88), '#9a9ca8', axis='z', seg=5)
        K('arm_r', .035, .03, (x, y, 1.22), hot, 1, rot=(90, 0, 0), seg=5)
    T('arm_r', .18, .04, (.72, 1.26, 1.04), br, axis='z', seg=10)
    C('arm_r', .17, .34, (.98, 1.3, .2), br, axis='z', seg=8)
    done('gunner', {'head': (0, 1.82, 0), 'arm_l': (-.54, 1.64, 0), 'arm_r': (.6, 1.64, 0), 'leg_l': (-.24, .96, 0), 'leg_r': (.24, .96, 0)})


def magus():
    ob, ob2, lava, hot = '#2a2036', '#453358', '#ff6a1a', '#ffc53a'
    V('body', [(0, .75), (.24, .8), (.3, 1.2), (.22, 1.6), (.4, 1.95), (0, 2.08)], (0, 0, 0), ob, seg=8)
    for i in range(7):
        t = i / 7 * TAU + TAU / 4
        c, s = math.cos(t), math.sin(t)
        y = .3 if i % 2 else .45
        H('body', [(c * .14 - s * .16, 1.35, s * .14 + c * .16), (c * .14 + s * .16, 1.35, s * .14 - c * .16),
                   (c * .42, 1.05, s * .42), (c * .2, 1.0, s * .2), (c * .6, y, s * .6)], ob2 if i % 2 else ob)
    B('body', (.07, .6, .06), (0, 1.45, .29), lava, 1, rot=(-6, 0, 0))
    Q('body', .12, .34, (0, 1.82, .36), hot, 1)
    for s in (-1, 1):
        H('body', [(s * .2, 1.82, .14), (s * .2, 1.82, -.2), (s * .5, 1.9, 0), (s * .84, 2.34, -.08), (s * .42, 2.08, -.05)], ob2)
    S('head', (.38, .44, .38), (0, 2.22, .03), '#150f1c', seg=9)
    eyes('head', .1, 2.24, .2, .11, hot, 1)
    H('head', [(-.3, 2.3, .1), (.3, 2.3, .1), (-.2, 2.1, -.24), (.2, 2.1, -.24), (-.18, 2.42, .18), (.18, 2.42, .18), (0, 2.62, -.26), (0, 2.5, .08)], ob)
    for x, h, rz in ((0, .44, 0), (-.2, .34, 30), (.2, .34, -30)):
        K('head', .07, h, (x, 2.62 if x == 0 else 2.54, -.02), lava, .8, rot=(-8, 0, rz), seg=4)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        H(g, [(s * .34, 1.95, .08), (s * .34, 1.95, -.1), (s * .5, 1.82, 0), (s * .66, 1.42, .28), (s * .82, 1.6, .2), (s * .62, 1.5, .1)], ob2)
        for k in (-1, 0, 1):
            K(g, .03, .24, (s * .7 + k * .07, 1.36, .37), ob, rot=(140, 0, -k * 15), seg=4)
        S(g, .18, (s * .72, 1.58, .46), lava, 1, seg=7)
    for i in range(7):
        t = i / 7 * TAU + .2
        Q('ring', .11, .62 if i % 2 else .46, (math.cos(t) * 1.02, 1.45 + (.14 if i % 2 else -.1), math.sin(t) * 1.02), ob2, .1)
        Q('ring', .045, .2, (math.cos(t + .45) * 1.02, 1.4, math.sin(t + .45) * 1.02), lava, 1)
    done('magus', {'head': (0, 2.05, 0), 'arm_l': (-.36, 1.9, 0), 'arm_r': (.36, 1.9, 0), 'ring': (0, 1.45, 0)})


def revenant():
    ar, ar2, bone, ch, lava, cl = '#565662', '#393944', '#d8ceb8', '#8f8f9c', '#ff6a1a', '#6d2a22'
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .08, .62, (s * .22, .82, 0), bone, seg=6)
        C(g, .15, .56, (s * .23, .4, .02), ar, r2=.1, seg=7)
        S(g, .22, (s * .23, .66, .08), ar2, seg=6)
        B(g, (.28, .16, .44), (s * .24, .08, .07), ar2)
    B('body', (.46, .22, .3), (0, 1.14, 0), ar2)
    W('body', [(0, 1.15, -.08), (0, 1.75, -.1)], .08, bone, n=5)
    S('body', (.3, .38, .2), (0, 1.54, -.02), lava, 1, seg=8)
    for y, r in ((1.38, .26), (1.53, .31), (1.68, .32)):
        T('body', r, .038, (0, y, .02), bone, seg=7)
    H('body', [(sx * x, y, z) for sx in (-1, 1) for x, y, z in ((.46, 1.74, .22), (.5, 1.96, .16), (.46, 1.74, -.3), (.36, 2.02, -.22))], ar)
    H('body', [(.04, 1.78, .34), (.4, 1.78, .24), (.36, 1.4, .3), (.12, 1.3, .36), (.3, 1.7, .08)], ar)
    for s in (-.7, .7):
        W('body', [(-.46 * s, 1.96, .2), (.3 * s, 1.34, .38)], .035, ch, n=4)
    S('head', (.36, .4, .36), (0, 2.22, .06), bone, seg=8)
    B('head', (.22, .14, .14), (0, 2.03, .16), bone)
    V('head', [(0, 2.52), (.14, 2.48), (.25, 2.34), (.26, 2.24), (0, 2.24)], (0, 0, .02), ar, seg=8)
    B('head', (.07, .26, .06), (0, 2.22, .25), ar)
    eyes('head', .1, 2.22, .22, .11, '#ffb02e', 1)
    for s in (-1, 1):
        W('head', [(s * .22, 2.36, 0), (s * .44, 2.44, -.02), (s * .46, 2.66, .04)], .07, ar2, end=.15)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        S(g, (.5, .36, .48) if s > 0 else (.36, .28, .36), (s * .62, 1.9, 0), ar, seg=8)
        C(g, .07, .46, (s * .64, 1.62, .02), bone, seg=6)
        C(g, .13, .42, (s * .68, 1.26, .1), ar2, r2=.1, rot=(-22, 0, 0), seg=7)
        S(g, .2, (s * .69, 1.03, .2), ar, seg=7)
    K('arm_r', .09, .3, (.74, 2.14, 0), ar2, rot=(0, 0, -30), seg=5)
    K('arm_l', .05, .2, (-.64, 2.08, 0), ar2, rot=(0, 0, 30), seg=4)
    for i, y in enumerate((1.14, 1.26, 1.38)):
        T('arm_r', .15, .035, (.69, y, .08 + .02 * (2 - i)), ch, rot=(20 - 18 * i, 0, 10), seg=7)
    for i in range(5):
        T('arm_r', .08, .025, (.7 + .02 * i, .98 - i * .12, .3 + i * .05), ch, rot=(90, 0, 0) if i % 2 else (90, 90, 0), seg=5)
    W('arm_r', [(.8, .44, .52), (.82, .24, .58), (.82, .14, .76), (.82, .24, .94), (.82, .42, .94)], .065, '#c9c9d4', end=.15, n=4)
    S('arm_r', .13, (.8, .45, .52), lava, 1, seg=6)
    cape = [(-.5, 1.96), (.5, 1.96), (.68, .9), (.48, 1.1), (.36, .46), (.18, .9), (.02, .38), (-.18, .92), (-.36, .6), (-.46, 1.04), (-.66, .78)]
    P('cape', cape, .05, (0, 0, -.38), cl, plane='xy', rot=(9, 0, 0))
    done('revenant', {'head': (0, 1.98, 0), 'arm_l': (-.54, 1.9, 0), 'arm_r': (.56, 1.9, 0), 'leg_l': (-.22, 1.1, 0), 'leg_r': (.22, 1.1, 0), 'cape': (0, 1.94, -.3)})


def drake():
    c, d, mem, lava, hot = '#3b2730', '#241820', '#b8431f', '#ff6a1a', '#ffc53a'
    S('body', (.56, .56, .9), (0, 1.5, -.05), c, seg=10)
    S('body', (.42, .4, .7), (0, 1.39, .08), lava, .5, seg=8)
    for i in range(4):
        K('body', .08, .26, (0, 1.82 - abs(i - 1) * .03, .2 - i * .2), hot, .5, rot=(-35, 0, 0), seg=4)
    for s in (-1, 1):
        W('body', [(s * .2, 1.34, -.2), (s * .34, 1.12, -.16), (s * .34, .96, .02)], .09, c, end=.5)
        K('body', .05, .16, (s * .34, .94, .1), '#f5ead0', rot=(100, 0, 0), seg=4)
        W('body', [(s * .18, 1.4, .26), (s * .28, 1.18, .42)], .06, c, end=.7, n=4)
    W('head', [(0, 1.56, .3), (0, 1.8, .56), (0, 1.94, .68)], .16, c, end=.85, n=7)
    H('head', [(sx * x, y, z) for sx in (-1, 1) for x, y, z in ((.22, 1.92, .66), (.18, 2.18, .7), (.09, 1.9, 1.18), (.08, 2.02, 1.16))], c)
    H('head', [(-.13, 1.84, .7), (.13, 1.84, .7), (-.06, 1.78, 1.08), (.06, 1.78, 1.08), (0, 1.9, .66)], d)
    B('head', (.14, .025, .36), (0, 1.87, .93), lava, 1)
    for s in (-1, 1):
        S('head', .12, (s * .15, 2.1, .9), hot, 1, seg=7)
        S('head', .06, (s * .05, 2.01, 1.17), lava, 1, seg=5)
        W('head', [(s * .14, 2.14, .72), (s * .26, 2.34, .48), (s * .3, 2.4, .18)], .075, '#e8d6b0', end=.12)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        root, elbow, tip = (.2, .22), (.82, .48), (1.72, .16)
        pts = [root, elbow, tip, (1.3, -.14), (1.28, -.56), (.88, -.38), (.68, -.74), (.44, -.36), (.18, -.34)]
        P(g, [(s * x, z) for x, z in pts], .04, (0, 1.6, 0), mem, .15)
        W(g, [(s * x, 1.62, z) for x, z in (root, elbow, tip)], .075, c, end=.3, n=5)
        for end in ((1.28, -.56), (.68, -.74)):
            W(g, [(s * elbow[0], 1.62, elbow[1]), (s * end[0], 1.62, end[1])], .042, d, end=.3, n=4)
        K(g, .05, .2, (s * .83, 1.66, .59), '#e8d6b0', rot=(70, 0, 0), seg=4)
    path = [(0, 1.46, -.42), (0, 1.3, -.8), (.14, 1.28, -1.14), (.1, 1.46, -1.42)]
    W('tail', path, .17, c, end=.3, n=7)
    Q('tail', .13, .4, (.09, 1.62, -1.48), lava, .9)
    K('tail', .07, .24, (.09, 1.7, -1.42), hot, 1, rot=(25, 0, 0), seg=4)
    done('drake', {'arm_l': (-.22, 1.6, .05), 'arm_r': (.22, 1.6, .05), 'head': (0, 1.58, .32), 'tail': (0, 1.46, -.42)})


# ---------------------------------------------------------------- The Unwritten
PAPER, SHADE_, INK, MOON, RED = '#f7f3ea', '#cfd0dc', '#181622', '#8fc4ff', '#e8333f'


def crane():
    # folded paper: every facet a sharp wedge, alternating two paper tones so the creases read
    for s, c in ((-1, PAPER), (1, SHADE_)):
        H('body', [(0, 1.5, .5), (0, 1.5, -.45), (s * .28, 1.36, 0), (0, 1.02, 0), (0, 1.36, 0)], c)
    H('body', [(0, 1.45, .2), (-.14, 1.4, -.05), (.14, 1.4, -.05), (0, 2.0, -.22)], PAPER)
    H('head', [(-.09, 1.4, .34), (.09, 1.4, .34), (0, 1.26, .42), (0, 2.02, .9), (0, 1.94, 1.0)], PAPER)
    H('head', [(0, 2.08, .86), (-.11, 1.93, .92), (.11, 1.93, .92), (0, 1.92, .9), (0, 1.66, 1.42)], SHADE_)
    H('head', [(0, 2.1, .85), (-.075, 2.0, .9), (.075, 2.0, .9), (0, 1.94, 1.1), (0, 2.06, 1.05)], RED, .8)
    for s in (-1, 1):
        S('head', .085, (s * .08, 1.95, 1.04), INK, seg=6)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        a, b, m, t, back = (s * .1, 1.42, .42), (s * .1, 1.42, -.34), (s * .72, 1.56, .1), (s * 1.75, 1.66, -.3), (s * .55, 1.4, -.5)
        low = lambda p: (p[0], p[1] - .045, p[2])
        mix = lambda p, q, f, up=0.0: tuple(u + (v - u) * f + (up if k == 1 else 0) for k, (u, v) in enumerate(zip(p, q)))
        # pleats fanned from the shoulder, ridge and valley in turn
        rim = [a, mix(a, m, .5), m, mix(m, t, .5), t, mix(t, back, .35), mix(t, back, .7), back, b]
        for i in range(len(rim) - 1):
            p, q = mix(rim[i], rim[i], 0, .045 if i % 2 else 0), mix(rim[i + 1], rim[i + 1], 0, 0 if i % 2 else .045)
            H(g, [b if i < 7 else a, p, q, low(b if i < 7 else a), low(p), low(q)], PAPER if i % 2 else SHADE_)
        W(g, [a, m, t], .022, MOON, .7, n=4)
        W(g, [b, back, t], .016, MOON, .7, n=4)
        W(g, [b, m], .012, SHADE_, n=3)
        W(g, rim[1:], .013, MOON, .6, n=3)
        W(g, [b, mix(m, t, .5)], .011, SHADE_, n=3)
    H('tail', [(-.1, 1.44, -.3), (.1, 1.44, -.3), (0, 1.3, -.36), (0, 2.02, -1.25)], SHADE_)
    for s in (-1, 1):
        W('body', [(s * .07, 1.18, -.05), (s * .14, .98, -.4), (s * .16, .96, -.72)], .022, INK, end=.6, n=4)
    W('head', [(0, 1.42, .4), (0, 2.0, .93)], .016, MOON, .7, n=4)
    W('tail', [(0, 1.46, -.36), (0, 2.02, -1.25)], .016, MOON, .7, n=4)
    W('body', [(0, 1.5, .5), (0, 2.0, -.22), (0, 1.5, -.45)], .014, MOON, .7, n=4)
    for k, (x, y, z) in enumerate(((-.34, 1.14, -.55), (.3, 1.02, -.8), (-.1, 1.2, -1.05), (.42, 1.26, -.42))):
        H('body', [(x - .12, y, z), (x + .08, y + .07, z + .06), (x + .02, y - .03, z - .12), (x, y + .02, z)], RED if k == 1 else PAPER, .3)
    done('crane', {'arm_l': (-.1, 1.42, 0), 'arm_r': (.1, 1.42, 0), 'head': (0, 1.4, .36), 'tail': (0, 1.42, -.32)})


def scribble():
    ink2 = '#453d72'

    def loops(g, c, rx, ry, rz, turns, n, phase, r, col=INK):
        pts = []
        for i in range(n):
            a = i / (n - 1) * turns * TAU + phase
            b = i / (n - 1) * math.pi * 1.7 + phase
            k = .82 + .18 * math.sin(a * 2.3 + phase)
            pts.append((c[0] + rx * k * math.cos(a) * math.cos(b * .7), c[1] + ry * k * math.sin(a), c[2] + rz * k * math.cos(a) * math.sin(b * .7) + rz * .45 * math.sin(b)))
        W(g, spline(pts, n), r, col, n=3)

    S('body', (.6, .52, .85), (0, .95, -.12), INK, seg=8)
    loops('body', (0, .96, -.1), .52, .44, .6, 2.8, 21, 0, .048)
    loops('body', (0, .98, -.16), .46, .48, .55, 2.3, 18, 2.1, .033, ink2)
    S('head', (.46, .44, .42), (0, 1.26, .66), INK, seg=8)
    loops('head', (0, 1.27, .66), .38, .34, .3, 2.1, 16, 1.0, .038)
    S('head', .25, (-.14, 1.37, .9), '#ffffff', .8, seg=9)
    S('head', .16, (.19, 1.28, .93), '#ffffff', .8, seg=8)
    S('head', .075, (-.13, 1.37, 1.02), INK, seg=6)
    S('head', .06, (.18, 1.27, 1.01), INK, seg=6)
    W('head', [(-.26, 1.1, .94), (-.14, 1.02, 1.02), (-.04, 1.12, 1.04), (.08, 1.0, 1.04), (.18, 1.1, 1.0), (.27, 1.04, .94)], .022, '#ffffff', .6, n=3)
    for s in (-1, 1):
        W('head', spline([(s * .14, 1.4, .6), (s * .34, 1.66, .5), (s * .2, 1.72, .36), (s * .26, 1.56, .5), (s * .5, 1.7, .26)], 8), .05, INK, end=.25, n=3)
    piv = {}
    for g, s, z in (('leg_l', -1, .28), ('leg_r', 1, .28), ('leg_bl', -1, -.5), ('leg_br', 1, -.5)):
        x = s * .34
        pts = []
        for i in range(11):
            f = i / 10
            a = f * 2.5 * TAU
            pts.append((x + s * .08 * f + .09 * math.cos(a), .82 - .77 * f, z + .09 * math.sin(a)))
        W(g, pts, .055, INK, n=3)
        B(g, (.24, .1, .3), (x + s * .1, .05, z + .06), INK)
        piv[g] = (x, .82, z)
    W('tail', spline([(0, 1.05, -.6), (.05, 1.25, -.95), (-.14, 1.55, -.95), (0, 1.5, -.72), (.16, 1.4, -1.0), (.05, 1.6, -1.25), (-.2, 1.7, -1.3)], 16), .055, INK, end=.35, n=3)
    done('scribble', {'head': (0, 1.18, .42), 'tail': (0, 1.05, -.6), **piv})


def inkling():
    ink, gloss = '#211d33', '#6d78b8'
    V('body', [(0, 0), (.6, 0), (.62, .09), (.45, .2), (.42, .42), (.3, .6), (0, .66)], (0, 0, 0), ink, seg=13)
    for i, (r, s) in enumerate(((.66, .24), (.7, .14), (.62, .18), (.72, .2), (.64, .16))):
        t = i / 5 * TAU + .5
        S('body', (s, s * .45, s), (math.cos(t) * r, s * .22, math.sin(t) * r), ink, seg=7)
    S('head', (.76, .7, .72), (0, .76, 0), ink, seg=12)
    S('head', (.16, .1, .12), (-.2, 1.04, .2), gloss, .2, seg=7)
    for i in range(7):
        t = i / 7 * TAU + TAU / 4 + .45
        c, s = math.cos(t), math.sin(t)
        h = .3 if i % 2 else .22
        K('head', .09, h, (c * .23, 1.03 + h / 2, s * .23), ink, rot=(s * 20, 0, -c * 20), seg=5)
        S('head', .085, (c * (.23 + h * .18), 1.04 + h, s * (.23 + h * .18)), MOON if i % 2 else ink, .8 if i % 2 else 0, seg=6)
    for x, y, z, h in ((-.3, .72, .22, .24), (.34, .8, .1, .3), (.1, 1.02, -.34, .2), (-.3, .9, -.2, .18)):
        W('head', [(x, y, z), (x * 1.12, y - h, z * 1.12)], .045, ink, end=.8, n=5)
        S('head', .12, (x * 1.12, y - h, z * 1.12), ink, seg=6)
    for s, d in ((-1, .22), (1, .19)):
        S('head', (d, d * 1.25, d * .6), (s * .16, .86, .33), '#ffffff', 1, seg=10)
        S('head', d * .42, (s * .15, .85, .405), ink, seg=6)
    S('head', (.17, .07, .08), (0, .64, .335), RED, .5, seg=7)
    done('inkling', {'head': (0, .55, 0)})


def tome():
    leather, gold, red, dk = '#3a2a6e', '#d9b45a', RED, '#1f1740'
    B('body', (.16, .2, 1.02), (0, 1.1, 0), dk, bev=.04)
    for s in (-1, 1):
        B('body', (.62, .1, .9), (s * .33, 1.19, 0), PAPER, rot=(0, 0, s * 9))
        for k in range(4):
            B('body', (.44, .015, .045), (s * .34, 1.247 + .008, -.3 + k * .15 - .06), INK, rot=(0, 0, s * 9))
        for i in range(4):
            x = s * (.09 + i * .15)
            K('body', .085, .36, (x, 1.36, .43), '#ffffff', seg=4)
            K('body', .06, .22, (x + s * .07, 1.0, .5), '#ffffff', rot=(180, 0, 0), seg=4)
    S('head', .5, (0, 1.4, -.14), leather)
    S('head', .42, (0, 1.5, -.01), '#fff2b0', 1, seg=12)
    S('head', (.14, .27, .1), (0, 1.53, .19), INK)
    for s in (-1, 1):
        H('head', [(0, 1.66, .16), (0, 1.74, .08), (s * .32, 1.82, .02), (s * .3, 1.72, .08), (s * .16, 1.7, -.12)], red, .2)
    W('tail', [(0, 1.14, .4), (.02, 1.12, .72), (-.06, .96, .92), (.02, .78, 1.02)], .085, red, .35, end=.8, n=4)
    for s in (-1, 1):
        H('tail', [(.02, .82, 1.0), (.02, .76, 1.06), (s * .1, .6, 1.06), (s * .03, .62, 1.1)], red, .35)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        def pt(x, y, z):
            return (s * x, 1.08 + y + x * .2, z)
        H(g, [pt(x, y, z) for x in (.08, 1.2) for y in (-.04, .06) for z in (-.56, .56)], leather)
        H(g, [pt(x, y, z) for x in (.6, 1.14) for y in (.06, .12) for z in (-.48, .48)], PAPER)
        for z in (-.56, .56):
            H(g, [pt(x, y, zz) for x in (.98, 1.23) for y in (-.06, .15) for zz in (z - (.02 if z < 0 else .16), z + (.16 if z < 0 else .02))], gold)
        W(g, [pt(.12, .1, -.54), pt(1.18, .1, -.54)], .03, gold, n=4)
        W(g, [pt(.12, .1, .54), pt(1.18, .1, .54)], .03, gold, n=4)
        W(g, [pt(1.2, .1, -.54), pt(1.2, .1, .54)], .03, gold, n=4)
        H(g, [pt(x, .15, z) for x, z in ((.87, -.14), (.87, .14), (.74, 0), (1.0, 0))] + [pt(.87, .1, 0)], MOON, .9)
    done('tome', {'arm_l': (-.08, 1.11, 0), 'arm_r': (.08, 1.11, 0), 'head': (0, 1.25, -.1), 'tail': (0, 1.13, .42)})


def librarian():
    robe, robe2, face, gold, wd = '#2c3566', '#1d2244', '#e9dcc0', '#d9b45a', '#7b4d2a'
    V('body', [(0, .3), (.55, .34), (.46, .9), (.34, 1.45), (.42, 1.8), (.22, 2.02), (0, 2.05)], (0, 0, 0), robe, seg=11)
    T('body', .535, .04, (0, .37, 0), gold, seg=11)
    T('body', .355, .05, (0, 1.3, 0), wd, seg=11)
    B('body', (.18, 1.3, .06), (0, 1.0, .42), PAPER, rot=(-9, 0, 0))
    for k in range(5):
        B('body', (.11, .03, .03), (0, .62 + k * .18, .515 - k * .029), INK)
    def scroll(x, y, z, rz, rx=0, L=.62):
        a = math.radians(rz)
        C('body', .085, L, (x, y, z), PAPER, rot=(rx, 0, rz), seg=6)
        for k in (-1, 1):
            C('body', .105, .06, (x - k * math.sin(a) * L / 2, y + k * math.cos(a) * L / 2, z + k * math.sin(math.radians(rx)) * L / 2), wd, rot=(rx, 0, rz), seg=6)
    scroll(-.2, 1.75, -.42, 38, L=.8)
    scroll(.14, 1.9, -.46, -30, L=.8)
    scroll(.02, 1.5, -.48, 82, L=.9)
    scroll(.42, 1.0, -.2, 12, L=.5)
    scroll(-.4, 1.02, -.18, -16, L=.5)
    # hood around an owl face
    S('head', (.74, .72, .62), (0, 2.28, -.08), robe2, seg=11)
    H('head', [(-.22, 2.54, -.14), (.22, 2.54, -.14), (0, 2.4, -.42), (0, 2.78, -.34)], robe2)
    T('head', .3, .065, (0, 2.26, .17), robe, axis='z')
    S('head', (.52, .5, .3), (0, 2.25, .15), face, seg=11)
    for s in (-1, 1):
        S('head', .22, (s * .13, 2.31, .26), wd, seg=9)
        S('head', .17, (s * .13, 2.31, .31), '#ffd23a', 1, seg=9)
        S('head', .07, (s * .13, 2.31, .39), INK, seg=6)
        K('head', .075, .26, (s * .24, 2.56, .14), face, rot=(0, 0, -s * 35), seg=4)
    H('head', [(-.055, 2.25, .3), (.055, 2.25, .3), (0, 2.28, .36), (0, 2.1, .38)], '#d98a2b')
    # one finger to the beak
    W('arm_r', [(.36, 1.82, 0), (.66, 1.52, .28), (.3, 1.74, .54), (.08, 1.88, .52)], .1, robe, end=.6, n=6)
    S('arm_r', .17, (.07, 1.9, .52), face, seg=8)
    W('arm_r', [(.05, 1.92, .54), (.0, 2.2, .48)], .038, face, end=.8, n=5)
    W('arm_l', [(-.36, 1.82, 0), (-.68, 1.52, .14), (-.78, 1.48, .4)], .1, robe, end=.7, n=6)
    S('arm_l', .16, (-.79, 1.48, .42), face, seg=8)
    C('arm_l', .015, .2, (-.8, 1.34, .44), gold, seg=4)
    K('arm_l', .2, .16, (-.8, 1.28, .44), gold, seg=8)
    C('arm_l', .14, .32, (-.8, 1.05, .44), MOON, e=1, seg=8)
    for i in range(4):
        t = i / 4 * TAU + TAU / 8
        C('arm_l', .018, .34, (-.8 + math.cos(t) * .145, 1.05, .44 + math.sin(t) * .145), gold, seg=4)
    C('arm_l', .17, .07, (-.8, .86, .44), gold, seg=8)
    done('librarian', {'head': (0, 2.0, 0), 'arm_l': (-.36, 1.82, 0), 'arm_r': (.36, 1.82, 0)})


def sentinel():
    ma, ma2, gold, glow = '#e8e8ee', '#b7bacb', '#d9b45a', MOON
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .17, .95, (s * .28, .76, 0), ma2, r2=.22, seg=8)
        C(g, .25, .6, (s * .29, .52, .02), ma, r2=.18, seg=8)
        B(g, (.44, .24, .62), (s * .3, .12, .07), ma2)
        W(g, [(s * .25, .72, .21), (s * .34, .55, .24), (s * .27, .34, .24)], .016, glow, 1, n=3)
    V('body', [(0, .95), (.5, .95), (.34, 1.35), (0, 1.35)], (0, 0, 0), ma, seg=10)
    T('body', .35, .055, (0, 1.36, 0), gold, seg=11)
    H('body', [(sx * x, y, sz * z) for sx in (-1, 1) for sz in (-1, 1) for x, y, z in ((.3, 1.36, .2), (.6, 2.0, .36), (.42, 2.28, .24))], ma)
    stars = [(-.34, 2.02, .37), (-.08, 1.82, .34), (.12, 2.1, .355), (.3, 1.74, .31), (.04, 1.54, .27)]
    for p in stars:
        H('body', [(p[0] - .06, p[1], p[2]), (p[0] + .06, p[1], p[2]), (p[0], p[1] + .09, p[2]), (p[0], p[1] - .09, p[2]), (p[0], p[1], p[2] + .06)], glow, 1)
    W('body', stars, .014, glow, 1, n=3)
    S('head', (.44, .5, .44), (0, 2.52, .05), ma, seg=10)
    V('head', [(0, 2.84), (.18, 2.78), (.26, 2.62), (.27, 2.52), (0, 2.52)], (0, 0, .02), ma2, seg=10)
    B('head', (.32, .07, .08), (0, 2.5, .25), INK)
    eyes('head', .09, 2.5, .28, .08, glow, 1)
    pts = []
    for i in range(16):
        t = i / 16 * TAU
        r = (.74 if i % 4 == 0 else .62) if i % 2 == 0 else .42
        pts.append((r * math.sin(t), 2.52 + r * math.cos(t)))
    P('head', pts, .07, (0, 0, -.3), gold, .35, plane='xy')
    T('head', .4, .03, (0, 2.52, -.25), glow, 1, axis='z', seg=16)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        S(g, (.52, .4, .52), (s * .76, 2.14, 0), ma, seg=9)
        T(g, .22, .04, (s * .78, 2.04, 0), gold, rot=(0, 0, -s * 25), seg=9)
        C(g, .13, .6, (s * .82, 1.74, .02), ma2, seg=7)
        C(g, .16, .48, (s * .86, 1.38, .16), ma, r2=.14, rot=(-40, 0, 0), seg=7)
        S(g, .27, (s * .87, 1.24, .34), ma2, seg=7)
    W('arm_l', [(-.95, 2.3, .1), (-.9, 2.06, .28), (-.92, 1.82, .2)], .016, glow, 1, n=3)
    C('arm_r', .05, 2.7, (.9, 1.4, .4), gold, seg=6)
    H('arm_r', [(.9, 3.2, .4), (.9, 2.72, .52), (.9, 2.72, .28), (.72, 2.8, .4), (1.08, 2.8, .4)], ma)
    Q('arm_r', .09, .26, (.9, 2.66, .4), glow, 1)
    T('arm_r', .11, .03, (.9, 2.5, .4), gold, seg=8)
    done('sentinel', {'head': (0, 2.26, 0), 'arm_l': (-.66, 2.14, 0), 'arm_r': (.66, 2.14, 0), 'leg_l': (-.28, 1.15, 0), 'leg_r': (.28, 1.15, 0)})


def quillhand():
    gl, gl2, cuff, feather = PAPER, SHADE_, INK, '#eef0fa'
    # cuff and palm, fingers wrapping forward around the quill
    V('body', [(0, .7), (.3, .72), (.26, 1.0), (.3, 1.04), (0, 1.06)], (-.12, 0, -.32), cuff, seg=10)
    T('body', .29, .045, (-.12, .76, -.32), MOON, .8, seg=12)
    S('body', .14, (-.12, .9, -.03), RED, 1, seg=8)
    H('body', [(x, y, z) for x, y, z in ((-.34, 1.0, -.45), (.1, 1.0, -.45), (-.34, 1.0, -.14), (.1, 1.0, -.14),
                                          (-.55, 1.6, -.42), (.18, 1.7, -.4), (-.55, 1.6, -.1), (.18, 1.7, -.08))], gl)
    for i, y in enumerate((1.2, 1.44, 1.68)):
        r = .13 - .008 * i
        W('body', [(-.42, y, -.22), (-.3, y, .2), (.06, y - .02, .38), (.36, y - .08, .24)], r, gl, end=.72, n=6)
        S('body', r * 1.45, (.36, y - .08, .24), gl2, seg=7)
        S('body', r * 1.8, (-.4, y, -.24), gl, seg=7)
    W('body', [(.02, 1.2, -.34), (.4, 1.4, -.28), (.46, 1.72, -.04), (.28, 1.84, .2)], .15, gl2, end=.7, n=6)
    S('body', .2, (.28, 1.84, .2), gl2, seg=7)
    for x in (-.34, -.18, -.02):
        W('body', [(x, 1.12, -.46), (x - .06, 1.62, -.43)], .018, INK, n=3)
    # the quill, in front of the palm between fingers and thumb
    shaft = [(.1, .42, .28), (.1, 1.0, .1), (.14, 1.6, .06), (.2, 2.15, -.06), (.26, 2.56, -.3)]
    W('arm_r', shaft, .055, '#d9b45a', end=.45, n=6)
    H('arm_r', [(.1, .2, .34), (.03, .5, .27), (.17, .5, .27), (.1, .5, .34), (.1, .5, .19)], INK)
    S('arm_r', .11, (.1, .2, .35), RED, 1, seg=7)
    vane_l = [(.16, 1.86), (-.3, 2.2), (-.16, 2.24), (-.34, 2.56), (-.14, 2.54), (.26, 2.82), (.24, 2.5)]
    vane_r = [(.2, 1.82), (.62, 2.18), (.48, 2.22), (.72, 2.56), (.52, 2.55), (.26, 2.82), (.22, 2.3)]
    for poly, c in ((vane_l, feather), (vane_r, gl2)):
        P('arm_r', poly, .05, (0, 0, -.16), c, .15, rot=(-32, 0, 0), plane='xy')
    for s in (-1, 1):
        W('arm_r', [(.22, 2.1, .0), (.22 + s * .3, 2.32, -.1)], .022, MOON, .9, n=3)
    done('quillhand', {'arm_r': (.12, 1.45, .1)})


def doppel():
    ink, ink2, trim, red = '#17141f', '#2a2536', '#e9e6f4', '#ff2b3f'
    V('body', [(0, .12), (.44, .12), (.47, .2), (.36, .55), (.27, .95), (.16, 1.08), (0, 1.08)], (0, 0, 0), ink, seg=10)
    T('body', .465, .028, (0, .15, 0), trim, .4, seg=8)
    T('body', .315, .032, (0, .68, 0), trim, .4, seg=8)
    Q('body', .06, .17, (0, .69, .33), red, 1)
    V('body', [(0, 1.0), (.33, .84), (.35, .9), (.2, 1.12), (0, 1.12)], (0, 0, 0), ink2, seg=10)
    T('body', .34, .016, (0, .87, 0), trim, .4, seg=8)
    cape = [(-.3, 1.08), (.3, 1.08), (.5, .24), (.3, .36), (.16, .14), (0, .34), (-.18, .12), (-.3, .36), (-.5, .22)]
    P('cape', cape, .045, (0, 0, -.42), ink2, plane='xy', rot=(9, 0, 0))
    S('head', (.46, .46, .44), (0, 1.3, 0), ink, seg=11)
    S('head', (.5, .34, .34), (0, 1.36, -.1), ink2, seg=9)
    for s in (-1, 1):
        S('head', (.11, .08, .07), (s * .1, 1.32, .21), red, 1, seg=8)
    V('head', [(0, 1.46), (.5, 1.42), (.52, 1.46), (.27, 1.52), (.22, 1.72), (.12, 1.95), (0, 1.98)], (0, 0, 0), ink, seg=10)
    K('head', .125, .34, (.06, 2.06, -.05), ink, rot=(-24, 0, -28), seg=10)
    T('head', .51, .022, (0, 1.445, 0), trim, .4, seg=8)
    T('head', .265, .03, (0, 1.545, 0), trim, .4, seg=8)
    Q('head', .06, .17, (0, 1.6, .26), red, 1)
    for g, x in (('arm_l', -.36), ('arm_r', .36)):
        C(g, .13, .42, (x, .78, .02), ink, r2=.08, seg=9)
        T(g, .115, .022, (x, .59, .02), trim, .4, seg=10)
        S(g, .15, (x, .54, .03), ink2, seg=6)
    C('arm_r', .034, 1.55, (.45, .9, .14), ink2, seg=6)
    T('arm_r', .13, .025, (.45, 1.82, .14), trim, .4, axis='z', seg=8)
    S('arm_r', .17, (.45, 1.82, .14), red, 1, seg=7)
    for g, x in (('leg_l', -.14), ('leg_r', .14)):
        C(g, .09, .22, (x, .22, 0), ink2, seg=8)
        S(g, (.19, .16, .3), (x, .08, .05), ink, seg=6)
    done('doppel', {**L6, 'cape': (0, 1.02, -.3)})


def blank():
    w, w2, w3 = PAPER, SHADE_, '#b9b8c6'
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        H(g, [(s * x, y, z) for x, y, z in ((.14, 1.2, -.18), (.5, 1.2, -.18), (.14, 1.2, .2), (.5, 1.2, .2), (.2, 0, -.24), (.68, 0, -.24), (.2, 0, .34), (.68, 0, .34))], w2)
        H(g, [(s * .24, .9, .2), (s * .56, .84, .2), (s * .44, .34, .36), (s * .4, .7, .18)], w)
    H('body', [(-.4, 1.15, -.24), (.4, 1.15, -.24), (-.4, 1.15, .24), (.4, 1.15, .24), (-.86, 2.45, -.34), (.86, 2.45, -.34),
               (-.78, 2.4, .3), (.78, 2.4, .3), (-.4, 2.68, -.2), (.4, 2.68, -.2)], w)
    # torn hole: ragged pale lip with blackness inside
    def ragged(r0, r1, n, ph):
        return [((r0 if i % 2 else r1) * math.cos(i / n * TAU + ph), 1.92 + (r0 if i % 2 else r1) * 1.05 * math.sin(i / n * TAU + ph)) for i in range(n)]
    P('body', ragged(.37, .52, 16, .2), .08, (-.08, 0, .29), w3, plane='xy')
    P('body', ragged(.29, .4, 14, .5), .08, (-.08, 0, .32), INK, plane='xy')
    Q('body', .045, .14, (-.14, 1.92, .37), MOON, .8)
    # paper curling back from the tear
    for k, a in enumerate((.4, 1.5, 2.7, 3.9, 5.3)):
        c, sn = math.cos(a), math.sin(a)
        base = lambda da, r: (-.08 + r * math.cos(a + da), 1.92 + r * 1.05 * math.sin(a + da), .34)
        H('body', [base(-.3, .42), base(.3, .42), base(0, .5), (-.08 + c * .66, 1.92 + sn * .64, .52), (-.08 + c * .56, 1.92 + sn * .55, .4)], w if k % 2 else w2)
    for path in ([(-.84, 2.44, .31), (-.36, 1.18, .25)], [(.84, 2.44, .31), (.36, 1.18, .25)], [(-.78, 2.42, .31), (0, 2.66, .12), (.78, 2.42, .31)],
                 [(-.86, 2.47, -.34), (0, 2.7, -.2), (.86, 2.47, -.34)], [(0, 2.66, -.22), (0, 1.16, -.28)], [(-.84, 2.46, -.35), (0, 1.9, -.33), (.84, 2.46, -.35)]):
        W('body', path, .018, w3, n=4)
    for s in (-1, 1):
        for k in range(3):
            x, z = .34 + k * .2, -.24 - k * .03
            H('body', [(s * (x - .14), 2.5, z), (s * (x + .14), 2.5, z), (s * x, 2.5, z + .2), (s * (x + .08), 2.98 - k * .1, z - .2)], w2 if k % 2 else w)
    for a in (45, -45):
        B('body', (.42, .09, .06), (.46, 1.42, .29), RED, .9, rot=(0, 0, a))
    # folded-slab head, faceless apart from the creases
    H('head', [(-.3, 2.66, -.2), (.3, 2.66, -.2), (-.24, 2.62, .28), (.24, 2.62, .28), (-.36, 3.0, -.18), (.36, 3.0, -.18), (0, 3.12, .1), (0, 2.74, .44)], w)
    W('head', [(0, 3.11, .11), (0, 2.75, .445)], .018, w3, n=3)
    for s in (-1, 1):
        H('head', [(s * .08, 2.9, .34), (s * .24, 2.93, .26), (s * .15, 2.84, .36), (s * .14, 2.9, .24)], INK)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        H(g, [(s * x, y, z) for x, y, z in ((.72, 2.6, -.34), (1.34, 2.44, -.26), (.74, 2.62, .28), (1.34, 2.44, .24), (.92, 2.0, -.2), (1.28, 2.04, .18))], w2)
        H(g, [(s * x, y, z) for x, y, z in ((.94, 2.14, -.16), (1.24, 2.14, -.16), (1.08, 2.14, .18), (1.06, 1.3, -.1), (1.34, 1.34, -.04), (1.22, 1.32, .24))], w)
        H(g, [(s * x, y, z) for x, y, z in ((1.02, 1.42, -.22), (1.46, 1.46, -.12), (1.1, 1.44, .34), (1.42, 1.46, .32), (1.1, .72, -.08), (1.52, .66, .1), (1.2, .78, .36))], w2)
        for path in ([(.74, 2.63, .29), (1.34, 2.45, .25)], [(1.08, 2.15, .2), (1.22, 1.32, .26)], [(1.1, 1.45, .35), (1.2, .78, .37), (1.52, .66, .12)]):
            W(g, [(s * x, y, z) for x, y, z in path], .016, w3, n=4)
        for path in ([(.24, 1.2, .21), (.45, .03, .35)], [(.5, 1.2, .21), (.45, .03, .35)]):
            W('leg_l' if s < 0 else 'leg_r', [(s * x, y, z) for x, y, z in path], .016, w3, n=4)
        for k in range(3):
            x = 1.16 + k * .14
            H(g, [(s * (x - .07), .8, .1), (s * (x + .07), .8, .1), (s * x, .82, .28), (s * (x + .02), .38 + .07 * abs(k - 1), .26)], w)
    done('blank', {'head': (0, 2.66, 0), 'arm_l': (-.92, 2.42, 0), 'arm_r': (.92, 2.42, 0), 'leg_l': (-.32, 1.18, 0), 'leg_r': (.32, 1.18, 0)})


for f in (zephyr, ram, kite, stormknight, eel, coil, glassmoth, mantis, razorbloom,
          cinder, ashhound, salamander, automaton, sawling, gunner, magus, revenant, drake,
          crane, scribble, inkling, tome, librarian, sentinel, quillhand, doppel, blank):
    f()
save('models_foes')
