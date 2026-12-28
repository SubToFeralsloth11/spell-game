# Models for the three new worlds: bosses, companions, summons, townsfolk and props.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit

_name = kit._name
TAU = math.pi * 2


def V3(p):
    return np.array(p, float)


def unit(v):
    return v / (np.linalg.norm(v) + 1e-12)


def raw(g, verts, faces, col, e=0.0):
    """Closed mesh with consistent winding; flipped here if it came out inside-out."""
    v, f = np.array(verts, float), np.array(faces, int)
    t = v[f]
    if np.einsum('ij,ij->i', t[:, 0], np.cross(t[:, 1], t[:, 2])).sum() < 0:
        f = f[:, ::-1]
    p = mesh(_name(g), v, f, mat=col)
    cur.append((p, g, col, e))
    return p


def rod(g, a, b, r1, r2, col, e=0.0, seg=6):
    """Tapered limb from a to b; r2=0 makes a spike."""
    a, b = V3(a), V3(b)
    d = unit(b - a)
    u = unit(np.cross(d, (0, 0, 1) if abs(d[2]) < .9 else (1, 0, 0)))
    w = np.cross(d, u)
    ring = [u * math.cos(i * TAU / seg) + w * math.sin(i * TAU / seg) for i in range(seg)]
    n = seg
    v = [a + q * r1 for q in ring]
    f = []
    if r2 > 0:
        v += [b + q * r2 for q in ring] + [a, b]
        for i in range(n):
            j = (i + 1) % n
            f += [(i, j, n + j), (i, n + j, n + i), (2 * n, j, i), (2 * n + 1, n + i, n + j)]
    else:
        v += [b, a]
        for i in range(n):
            j = (i + 1) % n
            f += [(i, j, n), (n + 1, j, i)]
    return raw(g, v, f, col, e)


def chain(g, pts, radii, col, e=0.0, seg=6):
    for i in range(len(pts) - 1):
        rod(g, pts[i], pts[i + 1], radii[i], radii[i + 1], col, e, seg)


def plate(g, pts, t, col, e=0.0):
    """Thin slab from a flat, star-shaped outline."""
    p = [V3(q) for q in pts]
    n = len(p)
    c = sum(p) / n
    nor = unit(sum(np.cross(p[i] - c, p[(i + 1) % n] - c) for i in range(n))) * t / 2
    v = [q + nor for q in p] + [q - nor for q in p] + [c + nor, c - nor]
    f = []
    for i in range(n):
        j = (i + 1) % n
        f += [(2 * n, i, j), (2 * n + 1, n + j, n + i), (i, n + i, n + j), (i, n + j, j)]
    return raw(g, v, f, col, e)


def feather(g, a, b, w, col, e=0.0, up=(0, 1, 0), t=None):
    """Eight-triangle leaf shape from a to b, w wide, flat side facing up."""
    a, b, up = V3(a), V3(b), V3(up)
    d = b - a
    side = unit(np.cross(up, d)) * w / 2
    nor = unit(np.cross(d, side)) * (t or w * .22) / 2
    m = a + d * .45
    v = [a, b, m + side, m + nor, m - side, m - nor]
    f = []
    for i in range(4):
        x, y = 2 + i, 2 + (i + 1) % 4
        f += [(0, y, x), (1, x, y)]
    return raw(g, v, f, col, e)


def pol(a, r, y=0.0, z=0.0):
    return (math.cos(a) * r, y, math.sin(a) * r + z)


def bird_wing(g, s, root, span, cols, chord, e=(0, 0, 0), up=.5, n=7):
    """Layered feathered wing spread along X from the root. cols = coverts, mid, primaries."""
    rx, ry, rz = root

    def at(t, back=0.0, lift=0.0):
        return (s * (rx + span * t), ry + up * math.sin(t * 2.4) + lift, rz + .28 * span * (.35 * math.sin(t * 3.0) - .22 * t * t) - back)

    chain(g, [at(0), at(.3, lift=.03), at(.62, lift=.02)], [chord * .13, chord * .09, chord * .05], cols[0], e[0], 5)
    for i in range(n):
        t = i / (n - 1)
        sweep_out = span * (.04 + .24 * t * t)
        a = at(t * .66, 0, -.02)
        length = chord * (1.0 + .25 * math.sin(t * 2.6))
        b = (a[0] + s * sweep_out, a[1] - .08 * t, a[2] - length)
        feather(g, a, b, span * .17, cols[2], e[2])
        feather(g, at(t * .68, 0, .06), (a[0] + s * sweep_out * .55, a[1] + .02, a[2] - length * .66), span * .16, cols[1], e[1])
        feather(g, at(t * .7, -.04, .13), (a[0] + s * sweep_out * .25, a[1] + .1, a[2] - length * .34), span * .15, cols[0], e[0])
    for k in range(4):
        a = at(.62 + k * .02, .03 * k, 0)
        b = at(1.0 - .09 * k, chord * (.1 + .3 * k), -.02 * k)
        feather(g, a, b, span * .09, cols[2], e[2])
        feather(g, a, tuple(np.array(a) * .45 + np.array(b) * .55 + (0, .07, 0)), span * .09, cols[1], e[1])


# ---------------------------------------------------------------- bosses
def roc_queen():
    gold, white, dk, gl = '#e8a92e', '#fbf3e0', '#a86a1c', '#8ff2ff'
    S('body', (1.7, 1.7, 2.3), (0, 2.4, 0), gold, seg=12)
    S('body', (1.35, 1.3, 1.2), (0, 2.3, .65), white, seg=10)
    for y, z, w, col in ((2.55, 1.12, .9, white), (2.2, 1.2, .7, gold), (1.85, 1.02, .5, white)):
        for k in range(-2, 3):
            x = k * w * .27
            feather('body', (x, y + .12, z - abs(k) * .09), (x * 1.15, y - .38, z + .08 - abs(k) * .12), .34, col, up=(0, .2, 1))
    Q('body', .17, .55, (0, 2.62, 1.22), gl, 1)
    for k in range(-1, 2):
        feather('body', (k * .3, 3.1, .2), (k * .55, 3.3, -1.2), .55, white)
    for s in (-1, 1):
        rod('body', (s * .48, 1.8, .1), (s * .56, .85, .25), .3, .15, dk, seg=7)
        rod('body', (s * .56, .85, .25), (s * .56, .22, .3), .14, .12, '#ffd166', seg=6)
        for k in (-1, 0, 1):
            chain('body', [(s * .56, .24, .3), (s * .56 + k * .24, .2, .72), (s * .56 + k * .3, 0.02, .9)], [.11, .08, 0], '#ffd166', seg=4)
        rod('body', (s * .56, .24, .3), (s * .56, .02, -.14), .09, 0, '#ffd166', seg=4)
    rod('head', (0, 2.85, .65), (0, 3.85, 1.15), .6, .42, white, seg=9)
    for y, r, drop, col, n in ((3.55, .42, .6, white, 9), (3.15, .52, .65, gold, 11)):
        cz = .65 + (y - 2.85) * .5
        for i in range(n):
            a = -math.pi / 2 + (i - (n - 1) / 2) * TAU / (n + 1)
            feather('head', pol(a, r * .8, y + .12, cz), pol(a, r + .24, y - drop + .12, cz - .1), .34, col, up=(math.cos(a), .4, math.sin(a)), t=.08)
    S('head', (.95, .92, 1.0), (0, 4.0, 1.25), white, seg=11)
    chain('head', [(0, 4.02, 1.65), (0, 3.96, 2.15), (0, 3.6, 2.38)], [.27, .17, 0], '#ffb020', seg=7)
    rod('head', (0, 3.83, 1.6), (0, 3.68, 2.1), .17, .03, '#d98812', seg=5)
    for s in (-1, 1):
        S('head', .22, (s * .34, 4.12, 1.6), gl, 1, seg=8)
        S('head', .1, (s * .37, 4.12, 1.7), '#12202c', seg=6)
        rod('head', (s * .14, 4.24, 1.73), (s * .55, 4.42, 1.35), .09, .02, dk, seg=4)
        for k in range(3):
            feather('head', (s * .36, 3.95 - k * .17, 1.0), (s * (.85 - k * .08), 4.2 - k * .3, .2), .3, gold, up=(s, .5, 0))
    T('head', .34, .08, (0, 4.45, 1.18), '#ffd166', .55, seg=12)
    for i in range(7):
        a = i * TAU / 7 + math.pi / 2
        x, z = math.cos(a) * .34, math.sin(a) * .34 + 1.18
        h = .55 if i == 0 else .38
        rod('head', (x, 4.45, z), (x * 1.3, 4.45 + h, z), .09, 0, '#ffd166', .55, 4)
    Q('head', .08, .25, (0, 4.55, 1.54), gl, 1)
    for s, g in ((-1, 'arm_l'), (1, 'arm_r')):
        bird_wing(g, s, (.65, 2.75, .25), 3.6, (gold, white, dk), 1.55, (0, 0, 0), .55, 8)
        feather(g, (s * 2.55, 3.33, -.1), (s * 4.25, 3.0, -1.5), .25, gl, .9)
    for k in range(-3, 4):
        b = (k * .5, 1.9 + abs(k) * .04, -3.0 + abs(k) * .22)
        feather('tail', (k * .12, 2.45, -.9), b, .55, gold if k % 2 else white)
        feather('tail', (k * .11, 2.55, -.9), (b[0] * .65, 2.3, -2.0), .4, dk if k % 2 else gold)
        S('tail', .17, (b[0] * .9, b[1] + .12, b[2] + .45), gl, .9, seg=6)
    done('roc_queen', {'head': (0, 3.0, .7), 'arm_l': (-.65, 2.75, .25), 'arm_r': (.65, 2.75, .25), 'tail': (0, 2.45, -.9)})


def thunderlord():
    ar, ar2, dk, sk, cl, gl = '#6b4bb5', '#8f6fd8', '#33264f', '#9fb4e0', '#f2f6ff', '#ffe34a'
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        rod(g, (s * .55, 2.15, 0), (s * .68, 1.1, .08), .42, .32, dk, seg=8)
        rod(g, (s * .68, 1.15, .08), (s * .72, .25, .05), .4, .48, ar, seg=8)
        B(g, (.85, .34, 1.15), (s * .74, .17, .18), ar2, bev=.1)
        Q(g, .18, .55, (s * .7, 1.18, .45), gl, .9)
    V('body', [(0, 1.8), (.72, 1.85), (.62, 2.4), (.8, 2.8), (1.15, 3.5), (1.2, 3.9), (.7, 4.25), (0, 4.3)], (0, 0, 0), ar, seg=10)
    T('body', .7, .16, (0, 2.35, 0), '#ffc24a', .25, seg=12)
    for k in (-1, 0, 1):
        B('body', (.45, .85 - abs(k) * .15, .14), (k * .48, 1.75, .66 - abs(k) * .08), ar2 if k else dk, rot=(-8, 0, k * 8), bev=.05)
    plate('body', [(.1, 3.95, 1.2), (-.42, 3.35, 1.25), (-.05, 3.38, 1.28), (-.22, 2.78, 1.0), (.4, 3.55, 1.22), (.04, 3.52, 1.26)], .14, gl, 1)
    for s in (-1, 1):
        S('body', (1.25, .85, 1.2), (s * 1.25, 4.05, 0), ar2, seg=9)
        T('body', .55, .09, (s * 1.25, 3.95, 0), '#ffc24a', .2, seg=10)
        for k, (x, z) in enumerate(((1.15, .1), (1.6, -.15), (1.4, .35))):
            rod('body', (s * x, 4.25, z), (s * (x + .25), 5.0 - .2 * k, z), .17, 0, gl, .85, 5)
    plate('cape', [(-1.1, 4.1, -.65), (1.1, 4.1, -.65), (1.55, .8, -1.45), (.8, 1.2, -1.3), (.35, .5, -1.5), (-.3, 1.15, -1.3), (-.85, .65, -1.45), (-1.55, 1.0, -1.45)], .12, dk)
    S('head', (.95, 1.0, .9), (0, 4.6, .2), sk, seg=10)
    B('head', (.9, .2, .28), (0, 4.82, .58), '#566a9e', bev=.06)
    eyes('head', .2, 4.66, .66, .18, gl, 1)
    for x, y, z, r in ((0, 4.2, .72, .68), (-.38, 4.36, .62, .5), (.38, 4.36, .62, .5), (-.27, 3.9, .86, .5), (.27, 3.9, .86, .5), (0, 3.55, .98, .42), (-.55, 4.6, .35, .42), (.55, 4.6, .35, .42)):
        S('head', r, (x, y, z), cl, .12, seg=8)
    S('head', (.55, .2, .26), (0, 4.42, .9), '#dfe7fa', seg=8)
    V('head', [(0, 4.82), (.56, 4.85), (.52, 5.2), (.3, 5.42), (0, 5.48)], (0, 0, .12), ar2, seg=10)
    T('head', .55, .07, (0, 4.95, .12), '#ffc24a', .3, seg=12)
    B('head', (.14, .45, .9), (0, 5.4, .05), '#ffc24a', .3, bev=.05)
    for s in (-1, 1):
        chain('head', [(s * .48, 5.1, .1), (s * 1.0, 5.25, .1), (s * 1.32, 5.62, .15), (s * 1.28, 6.0, .3)], [.2, .16, .1, 0], '#f3e6c8', seg=7)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        rod(g, (s * 1.3, 3.9, 0), (s * 1.75, 2.9, .15), .34, .3, sk, seg=8)
        rod(g, (s * 1.72, 2.95, .12), (s * 1.9, 2.05, .6), .36, .46, ar, seg=8)
        T(g, .4, .08, (s * 1.79, 2.55, .36), gl, .8, rot=(-25, 0, s * 10), seg=10)
        S(g, .65, (s * 1.92, 1.95, .7), sk, seg=8)
    rod('arm_r', (1.92, .9, .75), (1.92, 4.0, .75), .12, .12, '#5a3420', seg=7)
    B('arm_r', (1.05, .95, 1.6), (1.92, 4.3, .75), '#57627f', bev=.14)
    for z in (-.09, 1.59):
        B('arm_r', (.8, .72, .14), (1.92, 4.3, z), gl, 1, bev=.05)
    B('arm_r', (1.13, 1.03, .22), (1.92, 4.3, .75), '#ffc24a', .3, bev=.04)
    for a, b in (((2.3, 4.7, 1.2), (2.65, 5.3, 1.3)), ((1.5, 4.7, .3), (1.3, 5.35, .1)), ((2.4, 4.0, .2), (2.95, 3.7, 0))):
        m = (V3(a) + V3(b)) / 2 + (.2, .05, 0)
        chain('arm_r', [a, m, b], [.09, .06, 0], gl, 1, 4)
    done('thunderlord', {'head': (0, 4.2, .1), 'arm_l': (-1.3, 3.9, 0), 'arm_r': (1.3, 3.9, 0), 'leg_l': (-.55, 2.1, 0), 'leg_r': (.55, 2.1, 0), 'cape': (0, 4.1, -.65)})


def glass_empress():
    pk, tl, au, skin = '#ff7fc0', '#3fd0c4', '#ffc94a', '#ffe9f2'
    n = 10
    for tier, (y0, y1, r0, r1) in enumerate(((.4, 1.75, 1.75, 1.05), (1.5, 2.6, 1.2, .62), (2.4, 3.15, .72, .38))):
        for i in range(n):
            a = (i + .5 * (tier % 2)) * TAU / n
            col = (pk, tl, au)[(i + tier) % 3] if i % 5 else au
            top = pol(a, r1 * .8, y1)
            left, right = pol(a - .4, r0 * .93, y0 + .35), pol(a + .4, r0 * .93, y0 + .35)
            tip = pol(a, r0, y0 - .1 if i % 2 else y0 + .12)
            plate('body', [top, right, tip, left], .09, col, .25 if tier < 2 else .35)
    V('body', [(0, .7), (.9, .9), (.62, 1.9), (.36, 3.0), (0, 3.1)], (0, 0, 0), '#7a3f8f', .1, seg=10)
    Q('body', .3, .9, (0, .5, 0), tl, .9)
    V('body', [(0, 2.95), (.34, 3.0), (.3, 3.3), (.55, 3.95), (.38, 4.2), (0, 4.25)], (0, 0, 0), pk, .2, seg=8)
    T('body', .35, .07, (0, 3.08, 0), au, .4, seg=10)
    Q('body', .17, .55, (0, 3.7, .5), '#fff3a8', 1)
    for s in (-1, 1):
        for k in range(3):
            feather('body', (s * .42, 4.02, -.05), (s * (.95 + .25 * k), 4.75 - .45 * k, -.3), .38, (tl, au, pk)[k], .3, up=(0, 0, 1))
    rod('head', (0, 4.15, 0), (0, 4.45, 0), .14, .13, skin, seg=7)
    S('head', (.66, .76, .62), (0, 4.72, .04), skin, .1, seg=11)
    S('head', (.76, .66, .5), (0, 4.84, -.16), tl, .2, seg=9)
    eyes('head', .14, 4.74, .32, .13, '#38d8ff', 1)
    B('head', (.16, .06, .06), (0, 4.52, .33), '#d8407f')
    T('head', .34, .05, (0, 5.05, 0), au, .5, seg=12)
    for i in range(9):
        a = math.pi / 2 + i * TAU / 9
        h = .8 if i == 0 else (.62 if i in (1, 8) else .45)
        feather('head', pol(a, .32, 5.0), pol(a, .5, 5.05 + h), .24, (au, pk, tl)[i % 3], .8, up=(math.cos(a), 0, math.sin(a)), t=.1)
    Q('head', .09, .3, (0, 5.12, .4), '#fff3a8', 1)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        S(g, .34, (s * .62, 3.95, 0), au, .25, seg=8)
        rod(g, (s * .64, 3.92, 0), (s * 1.05, 3.25, .2), .14, .1, skin, seg=7)
        rod(g, (s * 1.05, 3.25, .2), (s * 1.3, 2.95, .72), .1, .25, tl, .25, seg=6)
        S(g, .2, (s * 1.34, 2.93, .8), skin, seg=7)
        Q(g, .13, .4, (s * 1.36, 3.28, .86), pk if s < 0 else au, 1)
    for i in range(6):
        a = i * TAU / 6 + math.pi / 6
        c = V3(pol(a, 2.2, 3.4))
        side = V3((-math.sin(a), 0, math.cos(a)))
        o = V3((math.cos(a), 0, math.sin(a)))

        def hexa(w, h, off):
            return [c + o * off + side * x * w + (0, y * h, 0) for x, y in ((0, 1), (1, .5), (1, -.5), (0, -1), (-1, -.5), (-1, .5))]
        plate('ring', hexa(.42, .75, 0), .09, au, .35)
        plate('ring', hexa(.3, .58, 0), .16, ('#bff4ff', '#ffd0ea')[i % 2], .75)
        Q('ring', .09, .3, tuple(c + (0, .95, 0)), (pk, tl)[i % 2], 1)
    done('glass_empress', {'head': (0, 4.3, 0), 'arm_l': (-.62, 3.95, 0), 'arm_r': (.62, 3.95, 0), 'ring': (0, 3.4, 0)})


def cinderjaw():
    rk, rk2, gl, hot = '#2b2427', '#4a3a3a', '#ff6a1f', '#ffc23a'
    S('body', (2.0, 1.7, 2.9), (0, 2.0, -.35), rk, seg=9)
    S('body', (2.3, 1.95, 1.55), (0, 2.15, .55), rk, seg=9)
    S('body', (1.6, .9, 2.6), (0, 1.55, -.2), gl, .9, seg=9)
    for i, (z, y, w) in enumerate(((1.0, 3.0, 1.35), (.3, 3.1, 1.55), (-.45, 2.85, 1.35), (-1.15, 2.6, 1.05))):
        B('body', (w * .46, .34, .66), (-w * .27, y, z), rk2, rot=(-6 - i * 4, 0, 22))
        B('body', (w * .46, .34, .66), (w * .27, y, z), rk2, rot=(-6 - i * 4, 0, -22))
        B('body', (.09, .2, .72), (0, y + .02, z), gl, 1)
        rod('body', (0, y + .05, z - .1), (0, y + .8 - i * .1, z - .55), .2, 0, hot if i % 2 else rk2, .8 if i % 2 else 0, 5)
    for s in (-1, 1):
        for k in range(3):
            chain('body', [(s * 1.04, 2.55, .8 - k * .65), (s * 1.16, 2.05, .6 - k * .65), (s * .96, 1.65, .75 - k * .65)], [.06, .07, .03], gl, 1, 4)
    for x, y, z, sc in ((0, 3.0, 2.15, 1.05), (-1.12, 2.55, 1.85, .82), (1.12, 2.55, 1.85, .82)):
        sx = np.sign(x)
        rod('head', (x * .35, 2.35, .85), (x, y - .1, z - .4), .5 * sc, .4 * sc, rk, seg=8)
        T('head', .42 * sc, .09, (x * .7, (y + 2.35) / 2 - .02, (z + .6) / 2), gl, 1, rot=(62, 0, -sx * 30), seg=7)
        S('head', (.95 * sc, .82 * sc, .95 * sc), (x, y, z), rk, seg=8)
        B('head', (.6 * sc, .36 * sc, .75 * sc), (x, y - .03, z + .65 * sc), rk2, bev=.11 * sc)
        S('head', .2 * sc, (x, y + .08 * sc, z + 1.04 * sc), '#171215', seg=6)
        B('head', (.46 * sc, .1, .6 * sc), (x, y - .24 * sc, z + .6 * sc), gl, 1)
        B('jaw', (.54 * sc, .2 * sc, .78 * sc), (x, y - .55 * sc, z + .55 * sc), rk2, rot=(14, 0, 0))
        B('jaw', (.34 * sc, .08, .5 * sc), (x, y - .43 * sc, z + .6 * sc), hot, 1, rot=(14, 0, 0))
        for s in (-1, 1):
            S('head', .2 * sc, (x + s * .26 * sc, y + .18 * sc, z + .4 * sc), hot, 1, seg=6)
            rod('head', (x + s * .3 * sc, y + .3 * sc, z - .05), (x + s * .55 * sc, y + .85 * sc, z - .6 * sc), .17 * sc, 0, rk2, seg=5)
            rod('head', (x + s * .22 * sc, y - .2 * sc, z + .93 * sc), (x + s * .22 * sc, y - .46 * sc, z + .95 * sc), .07 * sc, 0, '#fff0cc', seg=4)
            rod('jaw', (x + s * .2 * sc, y - .5 * sc, z + .88 * sc), (x + s * .2 * sc, y - .27 * sc, z + .9 * sc), .06 * sc, 0, '#fff0cc', seg=4)
        rod('head', (x, y + .42 * sc, z + .1), (x, y + .95 * sc, z - .35), .14 * sc, 0, hot, .9, 5)
    for g, x, z in (('leg_l', -.95, .8), ('leg_r', .95, .8), ('leg_bl', -.85, -1.25), ('leg_br', .85, -1.25)):
        s = np.sign(x)
        S(g, (.8, 1.0, .95), (x, 1.75, z), rk, seg=7)
        rod(g, (x, 1.7, z), (x + s * .15, .9, z - .2), .38, .25, rk, seg=7)
        rod(g, (x + s * .15, .92, z - .2), (x + s * .18, .25, z + .12), .26, .24, rk2, seg=7)
        T(g, .28, .06, (x + s * .15, .9, z - .18), gl, 1, seg=6)
        B(g, (.66, .3, .76), (x + s * .18, .15, z + .24), rk, bev=.1)
        for k in (-1, 0, 1):
            cx = x + s * .18 + k * .2
            rod(g, (cx, .14, z + .52), (cx + k * .05, .02, z + .85), .08, 0, hot, seg=4)
    tail = [(0, 2.2, -1.65), (0, 2.45, -2.3), (0, 2.95, -2.75), (0, 3.45, -2.8)]
    chain('tail', tail, [.4, .3, .22, .18], rk, seg=7)
    for p in tail[1:]:
        T('tail', .24, .05, p, gl, 1, rot=(45, 0, 0), seg=6)
    S('tail', .6, (0, 3.6, -2.8), rk2, seg=7)
    for d in ((0, 1, 0), (1, .1, 0), (-1, .1, 0), (0, .2, -1), (.7, .7, -.3), (-.7, .7, -.3)):
        d = unit(V3(d))
        rod('tail', V3((0, 3.6, -2.8)) + d * .2, V3((0, 3.6, -2.8)) + d * .65, .13, 0, hot, .9, 5)
    done('cinderjaw', {'head': (0, 2.35, .9), 'jaw': (0, 2.3, 2.0), 'leg_l': (-.95, 1.9, .8), 'leg_r': (.95, 1.9, .8),
                       'leg_bl': (-.85, 1.9, -1.25), 'leg_br': (.85, 1.9, -1.25), 'tail': (0, 2.2, -1.65)})


def engine_nine():
    ir, ir2, red, br, gl = '#343842', '#555b69', '#a8382c', '#d9a23c', '#ff8a24'
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        S(g, .75, (s * .75, 2.2, 0), ir2, seg=7)
        rod(g, (s * .75, 2.2, 0), (s * .9, 1.25, .1), .34, .3, ir, seg=8)
        C(g, .16, .9, (s * .9, 1.25, .1), br, axis='x', seg=8)
        rod(g, (s * .9, 1.25, .1), (s * .95, .35, 0), .4, .55, red, seg=8)
        B(g, (1.15, .42, 1.45), (s * .98, .21, .15), ir, bev=.09)
        B(g, (.9, .14, .25), (s * .98, .2, .93), br, .2)
    B('body', (1.6, .7, 1.2), (0, 2.35, 0), ir, bev=.12)
    C('body', 1.25, 2.3, (0, 3.6, -.05), ir, axis='z', seg=14)
    for z in (-.75, .25, .95):
        T('body', 1.26, .09, (0, 3.6, z), br, .2, axis='z', seg=12)
    C('body', 1.05, .2, (0, 3.6, 1.18), ir2, axis='z', seg=14)
    C('body', .72, .12, (0, 3.6, 1.29), gl, e=1, axis='z', seg=14)
    for k in (-2, -1, 0, 1, 2):
        B('body', (.09, 1.45 - abs(k) * .22, .12), (k * .27, 3.6, 1.38), ir)
    T('body', .76, .12, (0, 3.6, 1.32), red, axis='z', seg=12)
    for k in range(-3, 4):
        rod('body', (k * .27, 2.65, 1.05), (k * .42, 2.0, 1.55 - abs(k) * .08), .08, .07, red, seg=4)
    B('body', (2.5, .2, .24), (0, 2.6, 1.08), red, bev=.05)
    B('body', (2.2, 1.5, .75), (0, 3.95, -1.25), red, bev=.12)
    B('body', (2.4, .2, .95), (0, 4.78, -1.25), ir2, bev=.06)
    for s in (-1, 1):
        B('body', (.1, .55, .4), (s * 1.12, 4.15, -1.25), gl, .9)
        V('body', [(0, 0), (.3, 0), (.24, .9), (.42, 1.45), (.42, 1.62), (0, 1.62)], (s * .78, 4.45, -.9), ir, seg=10)
        T('body', .34, .07, (s * .78, 5.9, -.9), br, .3, seg=7)
        C('body', .27, .06, (s * .78, 6.08, -.9), gl, e=1, seg=8)
        S('body', .55, (s * .7, 4.45, .0), br, .15, seg=6)
    S('head', (.9, .75, .85), (0, 5.05, .5), ir2, seg=10)
    B('head', (1.0, .2, .4), (0, 5.3, .8), br, .2, bev=.05)
    B('head', (.7, .2, .15), (0, 5.08, .9), '#1c1d22')
    eyes('head', .18, 5.08, .95, .17, '#fff07a', 1)
    B('head', (.6, .28, .3), (0, 4.78, .84), red, bev=.06)
    for k in (-1, 0, 1):
        B('head', (.07, .24, .06), (k * .16, 4.78, 1.0), ir)
    C('head', .26, .28, (0, 5.55, .55), br, e=.7, seg=10)
    S('head', (.5, .25, .5), (0, 5.7, .55), '#fff3b0', 1, seg=8)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        S(g, 1.05, (s * 1.7, 4.15, 0), red, seg=8)
        T(g, .54, .08, (s * 1.7, 4.15, 0), br, .2, axis='x', seg=8)
        rod(g, (s * 1.85, 4.0, 0), (s * 2.25, 3.0, .1), .24, .24, br, .1, seg=8)
        rod(g, (s * 2.08, 3.4, .06), (s * 2.3, 2.85, .12), .36, .36, ir2, seg=9)
        rod(g, (s * 2.3, 2.95, .1), (s * 2.35, 1.65, .55), .55, .62, ir, seg=10)
        for t in (.3, .75):
            p = V3((s * 2.3, 2.95, .1)) * (1 - t) + V3((s * 2.35, 1.65, .55)) * t
            T(g, .58, .08, tuple(p), gl, .9, rot=(-19, 0, 0), seg=8)
        B(g, (.95, .8, .95), (s * 2.36, 1.3, .7), red, bev=.16)
        for k in (-1, 0, 1):
            B(g, (.24, .3, .35), (s * 2.36 + k * .3, 1.2, 1.25), ir2)
    done('engine_nine', {'head': (0, 4.75, .4), 'arm_l': (-1.7, 4.15, 0), 'arm_r': (1.7, 4.15, 0), 'leg_l': (-.75, 2.2, 0), 'leg_r': (.75, 2.2, 0)})


def vharax():
    ob, ob2, mem, gl, hot = '#1d1826', '#3b2f4f', '#4a2350', '#ff5a1f', '#ffc04a'
    S('body', (1.6, 1.5, 2.6), (0, 2.6, -.1), ob, seg=11)
    S('body', (1.35, 1.35, 1.25), (0, 2.55, .75), ob2, seg=10)
    S('body', (.9, .95, .55), (0, 2.45, 1.28), gl, 1, seg=10)
    for k in range(3):
        for s in (-1, 1):
            chain('body', [(0, 2.8 - k * .32, 1.56 - k * .04), (s * (.5 - k * .06), 2.95 - k * .36, 1.33)], [.08, .02], hot, 1, 4)
    for i in range(5):
        z = .7 - i * .45
        rod('body', (0, 3.2 - i * .02, z), (0, 4.0 - i * .1, z - .5), .2, 0, ob2, seg=4)
        B('body', (.08, .08, .28), (0, 3.34 - i * .03, z + .15), gl, 1)
    for s in (-1, 1):
        rod('body', (s * .6, 2.2, -.7), (s * .85, 1.4, -.4), .42, .2, ob, seg=7)
        rod('body', (s * .85, 1.4, -.4), (s * .85, .7, -.8), .2, .14, ob2, seg=6)
        rod('body', (s * .6, 2.1, .85), (s * .75, 1.35, 1.2), .24, .12, ob, seg=6)
        for k in (-1, 0, 1):
            rod('body', (s * .85, .72, -.8), (s * .85 + k * .2, .2, -.5), .09, 0, '#e9d9c4', seg=4)
            rod('body', (s * .75, 1.35, 1.2), (s * .75 + k * .14, 1.0, 1.55), .07, 0, '#e9d9c4', seg=4)
    neck = [(0, 2.9, 1.0), (0, 3.7, 1.55), (0, 4.3, 1.6), (0, 4.6, 2.05)]
    chain('head', neck, [.52, .36, .3, .28], ob, seg=8)
    for a, b in zip(neck, neck[1:]):
        m = (V3(a) + V3(b)) / 2
        S('head', (.3, .3, .2), tuple(m + (0, -.12, .28)), gl, 1, seg=6)
        rod('head', m + (0, .15, -.2), m + (0, .6, -.6), .13, 0, ob2, seg=4)
    S('head', (.9, .7, .95), (0, 4.65, 2.3), ob, seg=10)
    rod('head', (0, 4.72, 2.45), (0, 4.55, 3.55), .34, .14, ob2, seg=7)
    rod('head', (0, 4.35, 2.4), (0, 4.0, 3.3), .24, .08, ob, seg=6)
    rod('head', (0, 4.5, 2.5), (0, 4.28, 3.15), .16, .05, hot, 1, seg=5)
    for s in (-1, 1):
        S('head', .26, (s * .3, 4.85, 2.65), '#ffe04a', 1, seg=8)
        B('head', (.05, .18, .05), (s * .34, 4.85, 2.78), ob)
        rod('head', (s * .15, 5.02, 2.75), (s * .55, 5.12, 2.3), .12, .06, ob2, seg=5)
        chain('head', [(s * .32, 4.9, 2.1), (s * .7, 5.3, 1.45), (s * .8, 5.5, .75)], [.2, .12, 0], '#c9b6a0', seg=6)
        rod('head', (s * .4, 4.6, 2.1), (s * 1.05, 4.6, 1.4), .13, 0, '#c9b6a0', seg=5)
        for k in (0, 1, 2):
            rod('head', (s * (.2 - k * .03), 4.55 - k * .07, 2.8 + k * .25), (s * (.21 - k * .03), 4.3 - k * .07, 2.83 + k * .25), .05, 0, '#fff0d8', seg=4)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        def P(x, y, z):
            return (s * x, y, z)
        root, elbow, wrist = P(.6, 3.05, .45), P(2.1, 3.9, .75), P(3.3, 3.95, .55)
        chain(g, [root, elbow, wrist], [.28, .2, .14], ob2, seg=7)
        rod(g, elbow, P(2.15, 4.55, 1.05), .1, 0, '#c9b6a0', seg=4)
        rod(g, wrist, P(3.55, 4.35, 1.05), .12, 0, '#c9b6a0', seg=4)
        tips = [P(5.1, 3.5, -.1), P(4.2, 3.1, -1.7), P(2.9, 2.8, -2.25), P(1.5, 2.6, -2.1), P(.45, 2.55, -1.3)]
        for t in tips[:3]:
            m = (V3(wrist) + V3(t)) / 2 + (0, .18, 0)
            chain(g, [wrist, m, t], [.12, .08, 0], ob2, seg=5)
        chain(g, [elbow, tips[3]], [.09, 0], ob2, seg=5)
        for a, b in zip(tips[:3], tips[1:4]):
            notch = (V3(a) + V3(b)) / 2 * .68 + V3(wrist) * .32
            plate(g, [wrist, a, notch, b], .06, mem, .12)
        plate(g, [elbow, wrist, tips[3]], .055, mem, .12)
        plate(g, [root, elbow, tips[3], tips[4]], .05, mem, .12)
        for a, b in zip(tips[:3], tips[1:4]):
            notch = (V3(a) + V3(b)) / 2 * .68 + V3(wrist) * .32
            p, q = V3(wrist) * .8 + notch * .2, V3(wrist) * .12 + notch * .88
            rod(g, p + (0, .08, 0), q + (0, .08, 0), .07, 0, gl, 1, 4)
    tail = [(0, 2.55, -1.1), (0, 2.15, -2.05), (0, 1.8, -2.95), (0, 1.75, -3.8), (0, 2.1, -4.5), (0, 2.6, -4.95)]
    chain('tail', tail, [.55, .4, .29, .2, .13, .08], ob, seg=7)
    for a, b in zip(tail[:-1], tail[1:]):
        m = (V3(a) + V3(b)) / 2
        rod('tail', m + (0, .1, 0), m + (0, .65, -.3), .12, 0, ob2, seg=4)
        S('tail', .2, tuple(m + (0, .2, .2)), gl, 1, seg=6)
    for s in (-1, 1):
        feather('tail', (0, 2.6, -4.85), (s * .75, 2.7, -5.6), .45, gl, .9)
    feather('tail', (0, 2.6, -4.9), (0, 3.25, -5.65), .4, ob2, up=(1, 0, 0))
    done('vharax', {'head': (0, 2.9, 1.0), 'arm_l': (-.6, 3.05, .45), 'arm_r': (.6, 3.05, .45), 'tail': (0, 2.55, -1.1)})


def fold_head():
    red, red2, wh, wh2, gl = '#d8323c', '#a81f34', '#fbf6ee', '#d9d2cc', '#ffd23a'

    def tri(g, a, b, c, col, t=.07, e=0.0):
        plate(g, [a, b, c], t, col, e)

    def creased(g, verts, faces, col, col2, lift=.07):
        """A paper solid: every face is refolded into four facets in two shades around raised creases."""
        v = [V3(p) for p in verts]
        core = sum(v) / len(v)
        raw(g, v, faces, col)

        def mid(a, b):
            m = (v[a] + v[b]) / 2
            return m + unit(m - core) * lift
        for i, j, k in faces:
            ij, jk, ki = mid(i, j), mid(j, k), mid(k, i)
            for n, (p, q, r) in enumerate(((v[i], ij, ki), (ij, v[j], jk), (ki, jk, v[k]), (ij, jk, ki))):
                raw(g, [p, q, r, core * .3 + (p + q + r) * .7 / 3], [(0, 1, 2), (0, 3, 1), (1, 3, 2), (2, 3, 0)], col2 if n == 3 or (n == 0 and i % 2) else col)

    # faceted wedge skull and snout
    creased('head', [(-.95, 1.25, -.7), (.95, 1.25, -.7), (0, 2.15, -.55), (-.6, 1.05, .45), (.6, 1.05, .45), (0, 1.95, .35), (0, 1.2, -1.05)],
            [(0, 3, 5), (0, 5, 2), (2, 5, 4), (2, 4, 1), (3, 4, 5), (0, 2, 6), (2, 1, 6), (1, 4, 6), (4, 3, 6), (3, 0, 6)], red, red2)
    creased('head', [(-.6, 1.05, .4), (.6, 1.05, .4), (0, 1.9, .35), (0, 1.15, 1.75), (0, 1.5, 1.1)],
            [(0, 4, 2), (1, 2, 4), (0, 3, 4), (1, 4, 3), (0, 1, 3), (0, 2, 1)], wh, wh2)
    tri('head', (0, 1.99, .3), (-.25, 1.66, .95), (0, 1.58, 1.15), red)
    tri('head', (0, 1.99, .3), (.25, 1.66, .95), (0, 1.58, 1.15), red)
    for s in (-1, 1):
        plate('head', [(s * .2, 1.68, .72), (s * .58, 1.62, .25), (s * .34, 1.4, .72)], .14, gl, 1)
        S('head', (.07, .15, .07), (s * .43, 1.55, .58), '#2a1018', seg=6)
        tri('head', (s * .15, 2.0, .15), (s * .75, 1.75, .25), (s * .6, 2.0, -.3), wh2)
        # solid folded horns and brow ridges
        four = [(0, 1, 2), (0, 3, 1), (1, 3, 2), (2, 3, 0)]
        creased('head', [(s * .3, 1.9, -.3), (s * .8, 1.62, -.45), (s * .62, 1.95, -.7), (s * .95, 2.6, -1.35)], four, wh, wh2, .05)
        creased('head', [(s * .2, 1.85, .55), (s * .6, 1.7, .15), (s * .25, 2.02, .05), (s * .68, 2.02, -.2)], four, red, red2, .04)
        creased('jaw', [(s * .42, .85, -.45), (s * .42, .7, .25), (s * .5, .45, -.25), (s * 1.05, .62, -.75)], four, red, red2, .04)
        creased('jaw', [(s * .08, .55, .25), (s * .38, .55, -.1), (s * .1, .7, -.1), (s * .34, .05, -.35)], four, wh, wh2, .03)
        tri('head', (s * .7, 1.45, -.45), (s * .65, 1.0, -.2), (s * 1.6, 1.3, -1.15), wh)
        tri('head', (s * .72, 1.2, -.4), (s * .5, .8, -.15), (s * 1.4, .65, -1.0), red)
        rod('head', (s * .2, 1.25, 1.4), (s * 1.0, 1.75, 1.25), .035, 0, wh2, seg=4)
        rod('head', (s * .25, 1.1, 1.2), (s * .28, .78, 1.25), .08, 0, wh, seg=4)
    for i, z in enumerate((-.15, -.65)):
        tri('head', (0, 2.0, z + .25), (0, 2.1, z - .4), (0, 2.6 - i * .15, z - .55), wh if i else red2, .12)

    def fold(a, b, c, col, col2):
        """A creased paper flap: two facets meeting on a raised ridge from the base to the tip."""
        a, b, c = V3(a), V3(b), V3(c)
        m = (a + b) / 2 + unit(np.cross(b - a, c - a) * np.sign(np.cross(b - a, c - a)[1] or 1)) * .09
        tri('head', a, m, c, col, .04)
        tri('head', m, b, c, col2, .04)

    for s in (-1, 1):
        # pleated mane fanning back from the skull, then a collar around the neck
        for k in range(5):
            y, z = 1.95 - k * .26, -.55 - .04 * k
            fold((s * (.25 + .14 * k), y, z), (s * (.55 + .1 * k), y - .2, z), (s * (1.0 + .14 * k), y + .28 - .05 * k, -1.3),
                 wh if k % 2 else red, wh2 if k % 2 else red2)
        # brow, nostril and cheek creases
        fold((s * .1, 1.98, .3), (s * .66, 1.7, .25), (s * .8, 2.15, -.35), red2, red)
        fold((s * .05, 1.6, 1.15), (s * .26, 1.45, 1.1), (s * .42, 1.82, .85), red, red2)
        fold((s * .6, 1.3, .3), (s * .62, 1.0, .25), (s * 1.15, .95, -.35), wh, wh2)
        # gold barbels
        chain('head', [(s * .2, 1.25, 1.55), (s * .8, 1.45, 1.4), (s * 1.3, 1.15, .95), (s * 1.55, 1.45, .45)], [.07, .06, .045, 0], gl, .5, 4)
    creased('head', [(-.14, 1.5, 1.3), (.14, 1.5, 1.3), (0, 1.38, 1.6), (0, 2.0, 1.45)], [(0, 1, 2), (0, 3, 1), (1, 3, 2), (2, 3, 0)], gl, '#e0a81c', .03)
    # hexagonal paper collar where the body segments join on
    collar = [(math.cos(i * TAU / 6 + math.pi / 2) * .65, 1.35 + math.sin(i * TAU / 6 + math.pi / 2) * .6, -.75) for i in range(6)]
    creased('head', collar + [(0, 1.35, -1.38)], [(i, (i + 1) % 6, 6) for i in range(6)], wh, wh2)
    creased('jaw', [(-.55, .8, -.5), (.55, .8, -.5), (0, .95, -.3), (0, .72, 1.5), (0, .2, -.15)],
            [(0, 2, 3), (2, 1, 3), (0, 3, 4), (3, 1, 4), (0, 4, 2), (4, 1, 2)], red, red2, .05)
    tri('jaw', (-.4, .86, -.2), (.4, .86, -.2), (0, .82, 1.2), '#ffb0a0', .08, .5)
    for s in (-1, 1):
        rod('jaw', (s * .18, .72, 1.05), (s * .2, 1.05, 1.1), .08, 0, wh, seg=4)
        tri('jaw', (s * .45, .75, -.3), (s * .15, .45, .2), (s * .65, 0.0, -.55), wh)
    done('fold_head', {'jaw': (0, .85, -.4)})


def fold_seg():
    red, red2, wh, wh2 = '#d8323c', '#a81f34', '#fbf6ee', '#d9d2cc'
    n = 6
    rings = ((-.85, .42), (0, .72), (.85, .48))
    pts = []
    for z, r in rings:
        for i in range(n):
            a = i * TAU / n + math.pi / 2
            pts.append((math.cos(a) * r * 1.05, 1.0 + math.sin(a) * r, z))
    pts += [(0, 1.0, -.85), (0, 1.0, .85)]
    for j, col in enumerate((wh, red)):
        for i in range(n):
            k = (i + 1) % n
            a, b, c, d = j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i
            shade = col if i % 2 else (wh2 if col == wh else red2)
            plate('body', [pts[a], pts[b], pts[c]], .05, shade)
            plate('body', [pts[a], pts[c], pts[d]], .05, col)
    for i in range(n):
        k = (i + 1) % n
        plate('body', [pts[i], pts[k], pts[3 * n]], .04, wh2)
        plate('body', [pts[2 * n + i], pts[2 * n + k], pts[3 * n + 1]], .04, red2)
    plate('body', [(0, 1.7, .55), (0, 1.7, -.45), (0, 2.2, -.8)], .1, red2)
    plate('body', [(0, 1.65, .25), (0, 1.75, -.1), (0, 2.02, -.3)], .16, '#ffd23a', .8)
    for s in (-1, 1):
        plate('body', [(s * .65, 1.1, .5), (s * .65, 1.1, -.4), (s * 1.5, 1.45, -.85)], .06, wh)
        plate('body', [(s * .65, 1.05, .1), (s * .65, 1.05, -.45), (s * 1.3, .9, -.8)], .06, red)
        plate('body', [(s * .35, .45, .3), (s * .3, .45, -.4), (s * .6, 0, -.6)], .06, wh)
    done('fold_seg')


def book(g, c, yaw, w, cover, e=0.0, tilt=0.0, glow='#ffe9a0'):
    """Open book, pages facing up and outward."""
    c = V3(c)
    a = math.radians(yaw)
    o = V3((math.sin(a), 0, math.cos(a)))
    r = V3((math.cos(a), 0, -math.sin(a)))
    ct, st = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
    up = np.array((0, ct, 0)) + o * st
    fwd = o * ct - np.array((0, st, 0))
    for s in (-1, 1):
        def q(x, y, z):
            return c + r * x * s + up * y + fwd * z
        plate(g, [q(0, -.04, -w * .38), q(w * .55, w * .17, -w * .38), q(w * .55, w * .17, w * .38), q(0, -.04, w * .38)], .07, cover, e)
        plate(g, [q(.03, .04, -w * .33), q(w * .5, w * .22, -w * .33), q(w * .5, w * .22, w * .33), q(.03, .04, w * .33)], .07, glow, .55)


def archivist():
    robe, robe2, trim, face, gl = '#25356b', '#18244c', '#d9b25a', '#e6f0ff', '#8fd8ff'
    V('body', [(0, .7), (1.35, .55), (1.05, 1.5), (.7, 2.6), (.62, 3.2), (1.0, 3.9), (.8, 4.3), (0, 4.4)], (0, 0, 0), robe, seg=12)
    T('body', 1.3, .08, (0, .68, 0), trim, .3, seg=16)
    T('body', .68, .1, (0, 2.75, 0), trim, .2, seg=14)
    cols = ('#a83c4a', '#3f8a6a', '#8a4fa8', '#c98a2c', '#3a6fa8')
    for row, (y, r, h, n) in enumerate(((1.0, 1.25, .62, 16), (1.75, 1.03, .55, 14), (2.4, .83, .42, 12))):
        for i in range(n):
            a = (i + .5 * row) * TAU / n
            yaw = -math.degrees(a) + 90
            col = cols[(i * 2 + row) % 5]
            B('body', (r * TAU / n * .72, h * (1 - .18 * (i % 3 == 0)), .2), pol(a, r, y), col, rot=(0, yaw, 0))
            if i % 2 == 0:
                B('body', (r * TAU / n * .74, .07, .22), pol(a, r, y + h * .2), trim, .5, rot=(0, yaw, 0))
    for k in range(3):
        K('body', .5 - k * .1, 1.0, (0, .76 - k * .12, -.2 + k * .22), robe2, rot=(180, 0, 0), seg=6)
    for s in (-1, 1):
        plate('body', [(s * .15, 4.2, .72), (s * .42, 4.1, .72), (s * .3, 2.9, .74), (s * .1, 2.95, .74)], .12, trim, .3)
        V('body', [(0, 0), (.55, .05), (.35, .4), (0, .55)], (s * 1.0, 3.9, 0), robe2, seg=8)
        Q('body', .14, .45, (s * 1.05, 4.6, 0), gl, 1)
    plate('body', [(-1.1, 4.1, -.55), (-.85, 5.5, -.7), (0, 4.9, -.65), (.85, 5.5, -.7), (1.1, 4.1, -.55), (0, 3.4, -.75)], .14, robe2)
    # clock-moon face, tipped up toward the camera
    C('head', .82, .34, (0, 4.95, .12), face, e=.5, rot=(-14, 0, 0), axis='z', seg=18)
    T('head', .84, .12, (0, 4.95, .14), trim, .25, rot=(-14, 0, 0), axis='z', seg=18)
    for i in range(12):
        a = i * TAU / 12
        B('head', (.07, .17 if i % 3 == 0 else .1, .06), (math.sin(a) * .65, 4.95 + math.cos(a) * .63, .34 + math.cos(a) * .15), robe2, rot=(0, 0, -math.degrees(a)))
    for s in (-1, 1):
        S('head', (.24, .15, .1), (s * .27, 5.08, .38), gl, 1, seg=8)
        S('head', .08, (s * .27, 5.08, .44), robe2, seg=6)
    rod('head', (0, 4.93, .35), (.06, 4.45, .25), .05, .01, '#20264a', seg=4)
    rod('head', (0, 4.93, .36), (.4, 4.85, .34), .06, .02, '#20264a', seg=4)
    S('head', .16, (0, 4.93, .36), trim, .4, seg=6)
    plate('head', [(0, 5.95, .05), (-.35, 5.62, .0), (-.1, 5.75, .0), (.1, 5.75, 0), (.35, 5.62, 0)], .16, gl, .9)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        for k, (y, ex, ey, hx, hy) in enumerate(((4.05, 1.85, 4.3, 2.2, 5.0), (3.65, 2.1, 3.15, 2.55, 3.45), (3.2, 1.6, 2.35, 1.6, 1.95))):
            z = -.15 + .2 * k
            rod(g, (s * .75, y, z), (s * ex, ey, z), .2, .15, robe2, seg=7)
            rod(g, (s * ex, ey, z), (s * hx, hy, z + .4), .13, .26, robe, seg=7)
            T(g, .22, .05, (s * hx, hy, z + .4), trim, .3, rot=(30, 0, 0), seg=9)
            S(g, .22, (s * hx, hy + .08, z + .5), face, .35, seg=7)
            S(g, .17, (s * hx, hy + .34, z + .55), ('#ffe9a0', gl, '#c9a0ff')[k], 1, seg=7)
    for i in range(6):
        a = i * TAU / 6
        p = pol(a, 2.75, 2.6 + .7 * (i % 2))
        book('ring', p, -math.degrees(a) + 90, .85, cols[i % 5], .15, 25)
    done('archivist', {'head': (0, 4.4, 0), 'arm_l': (-.75, 3.8, 0), 'arm_r': (.75, 3.8, 0), 'ring': (0, 3.0, 0)})


def author():
    ink, ink2, star, page, red, gl = '#14112a', '#2a2358', '#bcd4ff', '#f7f1e3', '#ff2b4a', '#8a6cff'
    # crossed legs, robe and torso
    for s in (-1, 1):
        chain('body', [(s * .45, 2.0, -.1), (s * 1.95, 1.65, .55), (-s * .55, 1.3 + .18 * s, 1.3)], [.55, .42, .22], ink2, seg=8)
        S('body', (.5, .34, .7), (-s * .65, 1.3 + .18 * s, 1.36), ink, seg=8)
    V('body', [(0, .9), (.95, 1.45), (1.05, 2.0), (.62, 2.8), (.7, 3.4), (1.2, 4.1), (.85, 4.55), (0, 4.65)], (0, 0, 0), ink, seg=12)
    for i in range(9):
        a = i * TAU / 9 + .2
        chain('body', [pol(a, .75, 1.4), pol(a, .95, .85, -.1), pol(a + .5, .6, .25 + .35 * (i % 3), -.1)], [.26, .15, 0], ink, seg=5)
    T('body', .66, .09, (0, 2.85, 0), star, .8, seg=16)
    S('body', (.55, .7, .3), (0, 3.7, .82), gl, 1, seg=9)
    for x, y, z, r in ((-.5, 3.3, .66, .13), (.45, 3.15, .62, .1), (.7, 4.05, .83, .14), (-.75, 4.1, .8, .11), (.25, 2.3, .9, .12),
                       (-.55, 2.0, .88, .15), (.7, 1.75, .8, .1), (-.2, 4.45, .72, .09), (1.6, 1.95, .85, .16), (-1.6, 2.0, .8, .12),
                       (-.85, 3.9, -.65, .14), (.6, 3.0, -.62, .12)):
        Q('body', r * .6, r * 2.2, (x, y, z), star, 1)
    for s in (-1, 1):
        for k in range(3):
            rod('body', (s * .85, 4.25, -.1), (s * (1.5 + k * .28), 5.15 - k * .5, -.35), .25, 0, ink2 if k != 1 else gl, .7 if k == 1 else 0, 5)
    # blank page face with one red eye
    V('head', [(0, 4.5), (.3, 4.55), (.35, 4.9), (0, 4.95)], (0, 0, 0), ink, seg=8)
    S('head', (1.15, 1.3, .7), (0, 5.3, -.12), ink, seg=11)
    plate('head', [(-.55, 5.95, .25), (0, 6.0, .34), (.55, 5.95, .25), (.6, 5.3, .38), (.5, 4.7, .42), (.15, 4.78, .46), (-.52, 4.7, .34), (-.6, 5.35, .38)], .16, page, .35)
    plate('head', [(.5, 4.7, .5), (.18, 4.77, .54), (.47, 5.02, .56)], .05, '#cfc5ae', .2)
    for k in range(3):
        B('head', (.6 - k * .1, .025, .03), (-.05, 5.0 - k * .08, .5), '#b8c0d8', .2)
    S('head', (.46, .3, .2), (0, 5.45, .46), red, 1, seg=10)
    S('head', (.09, .24, .08), (0, 5.45, .57), '#22040c', seg=6)
    T('head', .58, .08, (0, 5.95, -.05), gl, .7, seg=14)
    for i in range(7):
        a = math.pi / 2 + (i - 3) * .62
        h = .0 if i == 3 else abs(i - 3) * .07
        base, tip = V3(pol(a, .56, 5.95, -.05)), V3(pol(a, .92, 6.4 - h, -.05))
        mid = base * .4 + tip * .6
        rod('head', base, mid, .05, .04, '#e8e0cc', seg=4)
        feather('head', base * .7 + tip * .3, tip + (0, .05, 0), .24, page, .45, up=(math.cos(a), .4, math.sin(a)), t=.07)
        rod('head', base + (0, -.1, 0), base + (0, .2, 0), .09, 0, '#ffd166', .7, 4)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        chain(g, [(s * 1.05, 4.15, 0), (s * 1.85, 3.3, .2), (s * 1.9, 3.25, 1.05)], [.34, .24, .36], ink2, seg=8)
        T(g, .34, .06, (s * 1.9, 3.25, 1.05), star, .8, axis='z', seg=10)
        S(g, .34, (s * 1.9, 3.25, 1.2), page, .3, seg=8)
        for k in range(4):
            x = s * 1.9 + (k - 1.5) * .11
            chain(g, [(x, 3.3, 1.28), (x + (k - 1.5) * .07, 3.55, 1.55), (x + (k - 1.5) * .09, 3.5, 1.78)], [.06, .045, 0], page, .3, 4)
    Q('arm_l', .22, .7, (-1.9, 3.95, 1.45), gl, 1)
    feather('arm_r', (1.85, 2.85, 1.5), (2.3, 4.7, 1.1), .42, page, .45, up=(0, 0, 1), t=.06)
    rod('arm_r', (1.8, 2.6, 1.55), (2.25, 4.45, 1.18), .06, .03, '#ffd166', .6, 5)
    for i in range(14):
        a = i * TAU / 14
        c = V3(pol(a, 2.75, 3.2 + .22 * math.sin(a * 3)))
        side = V3((-math.sin(a), 0, math.cos(a)))
        col, e = (page, .5) if i % 2 else (gl, .9)
        for k, (p, q) in enumerate((((-.22, .3), (.22, .3)), ((0, .3), (0, -.3)), ((-.2, -.3), (.18, -.05)))):
            if (i + k) % 4 != 3:
                rod('ring', c + side * p[0] * 1.3 + (0, p[1] * 1.4, 0), c + side * q[0] * 1.3 + (0, q[1] * 1.4, 0), .11, .05, col, e, 4)
    T('ring2', 2.35, .06, (0, 3.2, 0), gl, .8, rot=(34, 0, 18), seg=28)
    cz, sz = math.cos(math.radians(18)), math.sin(math.radians(18))
    cx, sx = math.cos(math.radians(34)), math.sin(math.radians(34))
    tilt = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    for i in range(8):
        p = tilt @ V3(pol(i * TAU / 8, 2.35)) + (0, 3.2, 0)
        Q('ring2', .13, .55, tuple(p), star if i % 2 else red, 1)
    done('author', {'head': (0, 4.6, 0), 'arm_l': (-1.05, 4.15, 0), 'arm_r': (1.05, 4.15, 0), 'ring': (0, 3.2, 0), 'ring2': (0, 3.2, 0)})


# ---------------------------------------------------------------- companions
def big_eyes(g, x, y, z, s, col, pupil='#15121c'):
    for sx in (-1, 1):
        S(g, s, (sx * x, y, z), col, .85, seg=8)
        S(g, s * .66, (sx * x, y, z + s * .28), pupil, seg=6)
        S(g, s * .24, (sx * x + s * .14, y + s * .17, z + s * .57), '#ffffff', 1, seg=4)


def quad_pivots(x, y, zf, zb, head, tail):
    return {'head': head, 'tail': tail, 'leg_l': (-x, y, zf), 'leg_r': (x, y, zf), 'leg_bl': (-x, y, zb), 'leg_br': (x, y, zb)}


def fam_fox():
    fur, cr, dk, fl, hot = '#f2702a', '#fff0d6', '#5a2a22', '#ffb02a', '#ffe36a'
    S('body', (.3, .28, .38), (0, .27, -.07), fur, seg=9)
    S('body', (.2, .2, .2), (0, .25, .08), cr, seg=7)
    S('head', (.38, .32, .3), (0, .49, .12), fur, seg=11)
    S('head', (.2, .13, .16), (0, .43, .24), cr, seg=8)
    S('head', .055, (0, .455, .325), dk, seg=6)
    big_eyes('head', .095, .52, .235, .095, '#ffd23a')
    for s in (-1, 1):
        rod('head', (s * .11, .59, .09), (s * .2, .8, .04), .085, 0, fur, seg=5)
        rod('head', (s * .12, .62, .12), (s * .185, .755, .085), .045, 0, dk, seg=4)
        rod('head', (s * .14, .46, .16), (s * .27, .43, .09), .055, 0, cr, seg=4)
    Q('head', .035, .11, (0, .66, .2), hot, 1)
    for g, x, z in (('leg_l', -.1, .06), ('leg_r', .1, .06), ('leg_bl', -.11, -.19), ('leg_br', .11, -.19)):
        rod(g, (x, .25, z), (x, .05, z + .01), .058, .045, fur, seg=6)
        S(g, (.11, .09, .14), (x, .045, z + .03), dk, seg=6)
    chain('tail', [(0, .28, -.23), (0, .35, -.38), (0, .52, -.46)], [.06, .13, .11], fl, .7, 8)
    S('tail', .22, (0, .52, -.46), fl, .8, seg=8)
    rod('tail', (0, .55, -.46), (0, .8, -.36), .1, 0, hot, 1, 6)
    for s in (-1, 1):
        rod('tail', (s * .06, .52, -.47), (s * .15, .7, -.5), .055, 0, fl, .9, 5)
    done('fam_fox', quad_pivots(.11, .25, .06, -.19, (0, .38, .06), (0, .28, -.23)))


def fam_owl():
    wh, gr, dk, or_ = '#f7fbff', '#b9cbe0', '#3c4a63', '#ffb02a'
    S('body', (.48, .5, .44), (0, .5, 0), wh, seg=11)
    S('body', (.34, .34, .16), (0, .41, .17), gr, seg=9)
    for x, y, z in ((-.06, .43, .25), (.07, .4, .247), (0, .33, .235), (-.11, .34, .22), (.12, .5, .22), (-.13, .49, .22)):
        S('body', (.04, .025, .02), (x, y, z), dk, seg=4)
    for s in (-1, 1):
        rod('body', (s * .09, .29, .06), (s * .1, .23, .15), .045, .012, or_, seg=4)
    S('head', (.46, .34, .4), (0, .72, .03), wh, seg=11)
    for s in (-1, 1):
        S('head', (.19, .19, .07), (s * .1, .72, .2), gr, seg=9)
        rod('head', (s * .15, .83, .02), (s * .23, .97, -.02), .07, 0, wh, seg=5)
    big_eyes('head', .1, .73, .215, .13, '#ffd23a')
    rod('head', (0, .685, .235), (0, .615, .28), .04, 0, or_, seg=5)
    Q('head', .035, .1, (0, .86, .17), '#8ff2ff', 1)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        for k in range(4):
            feather(g, (s * .2, .56 - .008 * k, .05 - .05 * k), (s * (.62 - .07 * k), .57, -.02 - .1 * k), .15, wh if k % 2 == 0 else gr)
        feather(g, (s * .2, .585, .06), (s * .46, .6, -.01), .17, wh)
        S(g, .05, (s * .5, .6, -.03), '#8ff2ff', .9, seg=5)
    for k in (-1, 0, 1):
        feather('tail', (k * .05, .38, -.16), (k * .14, .28, -.38), .12, gr if k else wh)
    done('fam_owl', {'head': (0, .65, 0), 'arm_l': (-.2, .56, 0), 'arm_r': (.2, .56, 0), 'tail': (0, .38, -.16)})


def fam_jelly():
    c, c2, gl = '#63c8ff', '#b58cff', '#d8fbff'
    V('body', [(0, .46), (.2, .42), (.33, .44), (.34, .56), (.27, .72), (.14, .83), (0, .85)], (0, 0, 0), c, .55, seg=10)
    for i in range(6):
        a = i * TAU / 6 + .5
        S('body', .12, pol(a, .3, .45), c2, .7, seg=4)
    S('head', (.3, .22, .3), (0, .8, 0), c2, .5, seg=7)
    Q('head', .05, .17, (0, .9, 0), gl, 1)
    big_eyes('head', .11, .6, .285, .155, gl, '#1c2350')
    for s in (-1, 1):
        S('head', (.07, .04, .03), (s * .19, .53, .265), '#ff8fc8', .6, seg=5)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        for x, z, l, col in ((.14, .1, .34, gl), (.26, -.04, .26, c2), (.08, -.14, .38, c)):
            chain(g, [(s * x, .47, z), (s * (x + .07), .47 - l * .5, z), (s * (x + .01), .47 - l, z + .03)], [.04, .028, .01], col, .7, 5)
            S(g, .065, (s * (x + .01), .47 - l, z + .03), col, 1, seg=4)
    done('fam_jelly', {'head': (0, .7, 0), 'arm_l': (-.14, .47, 0), 'arm_r': (.14, .47, 0)})


def fam_crow():
    bk, wh, bl, au = '#232a3d', '#f4f7ff', '#2f7fd0', '#ffcc3a'
    S('body', (.3, .3, .42), (0, .44, -.02), bk, seg=10)
    S('body', (.25, .22, .22), (0, .4, .1), wh, seg=8)
    for s in (-1, 1):
        rod('body', (s * .07, .32, 0), (s * .08, .2, .06), .022, .018, '#6a6f80', seg=4)
        S('body', (.08, .04, .11), (s * .08, .2, .08), '#6a6f80', seg=5)
    S('head', (.31, .29, .28), (0, .63, .13), bk, seg=11)
    big_eyes('head', .075, .66, .245, .09, wh)
    rod('head', (0, .59, .24), (0, .55, .42), .06, .012, '#9aa0b0', seg=5)
    C('head', .065, .028, (0, .525, .42), au, e=.7, rot=(10, 0, 0), axis='z', seg=10)
    S('head', .025, (.025, .548, .44), '#ffffff', 1, seg=4)
    for k in (-1, 0, 1):
        feather('head', (k * .03, .73, .1), (k * .09, .86, -.04), .07, bl, .5)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        feather(g, (s * .12, .49, .05), (s * .58, .52, -.08), .2, bl, .25)
        feather(g, (s * .12, .475, -.03), (s * .52, .49, -.2), .18, bk)
        feather(g, (s * .12, .505, .05), (s * .38, .53, -.02), .16, wh)
        feather(g, (s * .12, .465, -.1), (s * .38, .47, -.27), .14, bk)
    for k in (-1, 0, 1):
        feather('tail', (k * .03, .45, -.18), (k * .1, .54, -.58 + abs(k) * .09), .12, bl if k == 0 else bk, .25 if k == 0 else 0)
    done('fam_crow', {'head': (0, .55, .08), 'arm_l': (-.12, .49, 0), 'arm_r': (.12, .49, 0), 'tail': (0, .45, -.18)})


def fam_turtle():
    sh, sh2, sk, gl = '#5d7a45', '#8a6a3c', '#a8cf7a', '#7ff4c8'
    V('body', [(0, .17), (.3, .17), (.31, .25), (.26, .38), (.16, .46), (0, .49)], (0, 0, -.05), sh, seg=12)
    T('body', .29, .04, (0, .21, -.05), sh2, seg=9)
    for i in range(6):
        a = i * TAU / 6
        S('body', (.14, .09, .14), pol(a, .22, .35, -.05), sh2, seg=4)
    T('body', .1, .018, (0, .5, -.05), gl, 1, seg=6)
    for d in (0, 60, 120):
        B('body', (.17, .025, .028), (0, .495, -.05), gl, 1, rot=(0, d, 0))
    Q('body', .045, .15, (0, .55, -.05), gl, 1)
    S('head', (.27, .25, .27), (0, .41, .3), sk, seg=8)
    rod('head', (0, .25, .15), (0, .37, .28), .09, .08, sk, seg=5)
    big_eyes('head', .072, .47, .4, .095, '#fff3c4')
    B('head', (.09, .016, .02), (0, .375, .432), '#4f6b35')
    S('head', (.09, .06, .09), (.02, .545, .28), '#6fb04a', seg=4)
    S('head', .045, (.05, .58, .29), '#ff8fb1', .4, seg=5)
    for g, x, z in (('leg_l', -.23, .12), ('leg_r', .23, .12), ('leg_bl', -.23, -.23), ('leg_br', .23, -.23)):
        rod(g, (x * .8, .22, z), (x, .06, z), .085, .08, sk, seg=5)
        S(g, (.19, .09, .2), (x, .045, z + .02), sk, seg=5)
    rod('tail', (0, .21, -.33), (0, .14, -.47), .055, 0, sk, seg=5)
    done('fam_turtle', quad_pivots(.2, .22, .12, -.23, (0, .28, .18), (0, .21, -.33)))


def fam_spark():
    y, o, w = '#ffdf3a', '#ff9a2a', '#fff9d0'
    S('body', (.3, .3, .26), (0, .45, 0), y, .85, seg=11)
    for i in range(6):
        a = i * TAU / 6 + math.pi / 6
        rod('body', (math.cos(a) * .1, .45 + math.sin(a) * .1, -.04), (math.cos(a) * .22, .45 + math.sin(a) * .22, -.05), .065, 0, o, .8, 5)
    S('head', (.32, .29, .28), (0, .58, .02), w, .75, seg=11)
    big_eyes('head', .08, .59, .145, .105, '#7ff4ff', '#1c2350')
    for s in (-1, 1):
        S('head', (.055, .03, .02), (s * .12, .52, .13), '#ff7a6a', .6, seg=5)
    chain('head', [(0, .68, 0), (.03, .77, 0), (-.02, .8, 0)], [.06, .035, .02], y, .9, 5)
    Q('head', .06, .16, (0, .82, 0), o, 1)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        chain(g, [(s * .13, .45, .03), (s * .24, .39, .09), (s * .28, .45, .14)], [.045, .03, .04], y, .85, 5)
        S(g, .085, (s * .28, .46, .14), w, .9, seg=6)
    for i in range(6):
        a = i * TAU / 6
        Q('ring', .042, .15, pol(a, .39, .42 + .1 * (i % 2)), y if i % 2 else '#7ff4ff', 1)
        S('ring', .03, pol(a + .5, .39, .45), w, 1, seg=4)
    done('fam_spark', {'head': (0, .52, 0), 'arm_l': (-.13, .45, 0), 'arm_r': (.13, .45, 0), 'ring': (0, .45, 0)})


def fam_moth():
    fur, wg, wg2, gl = '#efe6ff', '#8f86d8', '#c9c0ff', '#fff2a0'
    S('body', (.24, .23, .28), (0, .46, -.02), fur, seg=7)
    chain('body', [(0, .45, -.12), (0, .4, -.28), (0, .34, -.38)], [.1, .085, .015], wg2, 0, 6)
    T('body', .085, .022, (0, .405, -.26), wg, axis='z', seg=6)
    S('head', (.3, .27, .25), (0, .6, .12), fur, seg=8)
    for s in (-1, 1):
        S('head', (.13, .11, .06), (s * .075, .6, .23), '#2a2450', seg=7)
        S('head', .03, (s * .055, .625, .262), '#ffffff', 1, seg=4)
        S('head', (.14, .05, .07), (s * .075, .655, .235), wg, seg=5)
        chain('head', [(s * .06, .72, .13), (s * .15, .86, .14), (s * .25, .9, .11)], [.014, .012, .008], wg, 0, 4)
        for t in ((.11, .8), (.16, .87), (.22, .895)):
            feather('head', (s * t[0], t[1], .135), (s * (t[0] + .07), t[1] - .04, .12), .045, gl, .7, up=(0, 0, 1))
    for i in range(5):
        a = i * TAU / 5
        S('head', .09, (math.cos(a) * .1, .5, .07 + math.sin(a) * .06), '#ffffff', seg=4)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        def P(x, z, dy=0.0):
            return (s * x, .5 + dy + x * .12, z)
        plate(g, [P(.07, .05), P(.3, .24), P(.53, .2), P(.54, .02), P(.3, -.07), P(.07, -.04)], .028, wg, .15)
        plate(g, [P(.07, -.05, -.015), P(.3, -.08, -.015), P(.41, -.24, -.015), P(.3, -.36, -.015), P(.13, -.27, -.015)], .024, wg2, .25)
        T(g, .065, .016, P(.36, .08, .025), gl, .9, seg=6)
        S(g, (.07, .03, .07), P(.36, .08, .02), '#2a2450', seg=4)
        S(g, (.07, .03, .07), P(.28, -.23, .005), gl, .9, seg=4)
    done('fam_moth', {'head': (0, .54, .06), 'arm_l': (-.08, .5, 0), 'arm_r': (.08, .5, 0)})


def fam_dragon():
    sc, bl, wg, au = '#4fc2a0', '#ffe2a0', '#ff8a5a', '#ffd23a'
    S('body', (.36, .38, .38), (0, .45, -.02), sc, seg=10)
    S('body', (.26, .28, .14), (0, .42, .14), bl, .15, seg=8)
    for s in (-1, 1):
        S('body', (.15, .14, .2), (s * .14, .3, .06), sc, seg=7)
        S('body', (.1, .07, .11), (s * .15, .25, .15), bl, seg=5)
        rod('body', (s * .1, .46, .14), (s * .06, .42, .24), .045, .035, sc, seg=5)
    S('head', (.4, .34, .34), (0, .72, .1), sc, seg=11)
    S('head', (.24, .15, .18), (0, .65, .26), sc, seg=8)
    for s in (-1, 1):
        S('head', .03, (s * .055, .68, .345), '#1d5a48', seg=4)
        rod('head', (s * .11, .84, .06), (s * .19, .99, -.07), .06, 0, bl, seg=5)
        feather('head', (s * .16, .74, .02), (s * .34, .8, -.08), .13, wg, up=(0, 0, 1))
    big_eyes('head', .105, .755, .235, .12, au)
    rod('head', (.05, .605, .32), (.05, .565, .33), .022, 0, '#ffffff', seg=4)
    for g, y, z in (('head', .89, .06), ('body', .66, -.17), ('body', .55, -.21)):
        rod(g, (0, y - .03, z), (0, y + .08, z - .07), .05, 0, au, .7, 4)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        root, el = (s * .14, .56, -.05), (s * .36, .72, -.03)
        chain(g, [root, el, (s * .55, .66, -.1)], [.035, .028, .006], sc, 0, 5)
        plate(g, [el, (s * .55, .66, -.1), (s * .43, .58, -.17), (s * .4, .52, -.26), (s * .28, .55, -.19), (s * .14, .54, -.14), root], .024, wg, .2)
    chain('tail', [(0, .38, -.17), (0, .28, -.34), (0, .34, -.48), (0, .46, -.54)], [.11, .07, .045, .025], sc, 0, 7)
    feather('tail', (0, .44, -.53), (0, .63, -.57), .17, au, .9, up=(0, 0, 1), t=.07)
    done('fam_dragon', {'head': (0, .6, .04), 'arm_l': (-.14, .56, -.05), 'arm_r': (.14, .56, -.05), 'tail': (0, .38, -.17)})


# ---------------------------------------------------------------- summons
def guardian():
    st, st2, st3, gl, moss = '#e8bd78', '#c9965a', '#f6d79c', '#ffd23a', '#6fbf3f'
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        B(g, (.58, .75, .62), (s * .45, .72, 0), st2, rot=(0, 0, s * 6), bev=.1)
        B(g, (.72, .4, .9), (s * .52, .2, .08), st, bev=.11)
    B('body', (1.0, .5, .7), (0, 1.27, 0), st2, bev=.12)
    B('body', (1.75, 1.15, 1.05), (0, 2.02, 0), st, rot=(6, 0, 0), bev=.2)
    B('body', (1.25, .25, .2), (0, 1.55, .47), st3, bev=.06)
    T('body', .3, .06, (0, 2.08, .58), gl, 1, rot=(6, 0, 0), axis='z', seg=14)
    Q('body', .15, .42, (0, 2.06, .6), gl, 1)
    for s in (-1, 1):
        B('body', (.3, .07, .08), (s * .52, 2.08, .56), gl, 1)
        B('body', (.07, .3, .08), (s * .68, 1.95, .55), gl, 1)
        B('body', (.95, .42, .95), (s * 1.0, 2.66, -.02), st3, rot=(0, 0, -s * 9), bev=.13)
        S('body', (.82, .3, .6), (s * 1.04, 2.88, -.22), moss, seg=9)
        # glowing rune set into the front half of each shoulder slab, seen from above
        T('body', .17, .045, (s * 1.02, 2.9, .28), gl, 1, rot=(8, 0, -s * 9), seg=10)
        S('body', .13, (s * 1.02, 2.9, .28), gl, 1, seg=6)
    for x, y, z, c in ((-1.25, 3.04, -.1, '#ffffff'), (-.9, 3.05, -.28, '#ff8fb1'), (1.1, 3.05, -.22, '#ffe27a'), (1.32, 3.0, .02, '#ff8fb1'), (.85, 3.03, -.02, '#ffffff')):
        S('body', (.2, .09, .2), (x, y, z), c, .2, seg=7)
        S('body', .08, (x, y + .06, z), '#ffb43a', .4, seg=5)
    S('body', (.9, .28, .55), (0, 2.62, -.33), moss, seg=8)
    B('head', (.7, .6, .65), (0, 2.95, .28), st, bev=.15)
    B('head', (.82, .18, .28), (0, 3.17, .53), st3, bev=.05)
    B('head', (.56, .19, .1), (0, 2.98, .6), '#5a3f28')
    eyes('head', .14, 2.98, .64, .17, '#fff07a', 1)
    B('head', (.45, .14, .2), (0, 2.73, .55), st2, bev=.04)
    Q('head', .09, .28, (0, 3.29, .3), gl, 1)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        rod(g, (s * 1.08, 2.5, 0), (s * 1.34, 1.75, .08), .24, .2, st2, seg=7)
        B(g, (.62, .72, .65), (s * 1.42, 1.45, .16), st, rot=(-10, 0, s * 8), bev=.13)
        B(g, (.92, .8, .98), (s * 1.48, .82, .3), st3, bev=.2)
        T(g, .2, .05, (s * 1.48, .86, .81), gl, 1, axis='z', seg=10)
        S(g, .15, (s * 1.48, .86, .8), gl, 1, seg=6)
        B(g, (.09, .07, .6), (s * 1.48, 1.23, .3), gl, 1)
        B(g, (.07, .42, .07), (s * 1.95, .84, .3), gl, 1)
        for k in (-1, 0, 1):
            B(g, (.25, .28, .26), (s * 1.48 + k * .28, .55, .76), st2, bev=.07)
    done('guardian', {'head': (0, 2.65, .15), 'arm_l': (-1.08, 2.5, 0), 'arm_r': (1.08, 2.5, 0), 'leg_l': (-.45, 1.15, 0), 'leg_r': (.45, 1.15, 0)})


def phoenix():
    r, o, y, w = '#e83a1c', '#ff8a1f', '#ffd23a', '#fff6c0'
    S('body', (.75, .8, 1.15), (0, 1.6, 0), o, .75, seg=11)
    S('body', (.55, .6, .55), (0, 1.55, .35), y, .9, seg=9)
    for k in (-1, 0, 1):
        feather('body', (k * .17, 1.75, .55), (k * .25, 1.22, .55 - abs(k) * .12), .24, w, 1, up=(0, 0, 1))
    for s in (-1, 1):
        rod('body', (s * .2, 1.3, 0), (s * .24, .9, -.15), .1, .05, y, .5, 5)
        for k in (-1, 0, 1):
            rod('body', (s * .24, .92, -.15), (s * .24 + k * .1, .72, .06), .035, 0, w, .8, 4)
    rod('head', (0, 1.85, .4), (0, 2.35, .78), .24, .17, o, .75, 8)
    S('head', (.45, .44, .5), (0, 2.45, .86), o, .8, seg=10)
    rod('head', (0, 2.45, 1.05), (0, 2.32, 1.42), .13, 0, y, .7, 6)
    for s in (-1, 1):
        S('head', .13, (s * .17, 2.52, 1.02), w, 1, seg=8)
        S('head', .065, (s * .19, 2.52, 1.08), '#3a0a08', seg=5)
    for dx, h, c in ((0, .6, y), (-.14, .45, r), (.14, .45, r)):
        chain('head', [(dx * .4, 2.62, .82), (dx, 2.62 + h * .7, .6), (dx * 1.5, 2.62 + h * .75, .2)], [.08, .07, 0], c, .95, 5)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        bird_wing(g, s, (.28, 1.82, .1), 2.35, (y, o, r), .95, (1, .85, .65), .42, 7)
        for k in range(3):
            a = (s * (1.3 + k * .42), 2.15 - .08 * k, -.55 - k * .08)
            feather(g, a, (a[0] + s * .25, a[1] + .12, a[2] - .9), .18, y, 1)
    for dx, l, c, e in ((0, 1.0, y, 1), (-.45, .82, o, .9), (.45, .82, o, .9), (-.85, .6, r, .7), (.85, .6, r, .7)):
        pts = [(dx * .2, 1.6, -.45), (dx * .7, 1.35, -1.35 * l - .2), (dx * 1.05, 1.0, -2.3 * l - .2), (dx * .85, 1.05, -3.1 * l - .2)]
        chain('tail', pts, [.13, .1, .06, .02], c, e, 5)
        feather('tail', pts[2], (dx * 1.25, 1.2, -3.55 * l - .25), .42 * (1 if not dx else .75), c, e)
        S('tail', .17, pts[2], w, 1, seg=6)
    done('phoenix', {'head': (0, 1.9, .45), 'arm_l': (-.28, 1.82, .1), 'arm_r': (.28, 1.82, .1), 'tail': (0, 1.6, -.45)})


def thunderbird():
    nv, bl, y, w = '#1d2b66', '#3563c8', '#ffe02a', '#fff9c8'
    rod('body', (0, 1.6, -.1), (0, 1.62, .75), .42, .2, bl, .35, 6)
    rod('body', (0, 1.6, -.1), (0, 1.55, -.8), .42, .12, nv, .2, 6)
    plate('body', [(.05, 2.04, .45), (-.22, 2.05, -.05), (0, 2.06, 0), (-.08, 2.03, -.55), (.24, 2.04, .05), (.03, 2.05, .02)], .08, y, 1)
    Q('body', .17, .55, (0, 1.42, .48), y, 1)
    for s in (-1, 1):
        chain('body', [(s * .2, 1.3, 0), (s * .28, .95, -.1), (s * .25, .72, .1)], [.09, .06, .04], y, .7, 4)
        for k in (-1, 0, 1):
            rod('body', (s * .25, .74, .1), (s * .25 + k * .13, .52, .35), .045, 0, w, .9, 4)
    rod('head', (0, 1.7, .55), (0, 2.1, .95), .22, .2, nv, .25, 6)
    rod('head', (0, 2.1, .78), (0, 2.15, 1.25), .27, .2, bl, .4, 6)
    chain('head', [(0, 2.15, 1.22), (0, 2.08, 1.55), (0, 1.84, 1.66)], [.16, .09, 0], y, .8, 5)
    for s in (-1, 1):
        rod('head', (s * .16, 2.26, 1.17), (s * .24, 2.25, 1.28), .085, .055, w, 1, 6)
        rod('head', (s * .08, 2.37, 1.25), (s * .34, 2.48, .9), .06, .02, y, .9, 4)
        chain('head', [(s * .13, 2.34, .95), (s * .32, 2.68, .7), (s * .26, 2.66, .45), (s * .46, 3.0, .12)], [.08, .06, .055, 0], y, 1, 4)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        def P(x, yy, z):
            return (s * x, yy, z)
        lead = [P(.3, 1.72, .35), P(1.25, 2.05, .75), P(1.6, 2.0, .3), P(2.9, 2.2, .1)]
        chain(g, lead, [.14, .11, .1, .02], y, .85, 4)
        plate(g, [lead[0], lead[1], lead[2], P(1.45, 1.8, -.55), P(1.15, 1.78, -.3), P(.75, 1.65, -.95), P(.3, 1.6, -.4)], .07, bl, .45)
        plate(g, [lead[2], lead[3], P(2.3, 1.98, -.45), P(2.35, 2.0, -.15), P(1.85, 1.88, -.95), P(1.75, 1.87, -.4), P(1.45, 1.8, -.55)], .06, nv, .35)
        for pts in ((P(.55, 1.82, .25), P(1.05, 1.92, .2), P(.9, 1.83, -.15), P(1.2, 1.87, -.4)),
                    (P(1.6, 2.04, .15), P(2.05, 2.08, -.05), P(1.9, 2.02, -.25), P(2.15, 2.03, -.5))):
            chain(g, list(pts), [.06, .05, .04, 0], w, 1, 4)
        for a, b in ((P(.75, 1.65, -.9), P(.85, 1.6, -1.45)), (P(1.85, 1.88, -.9), P(2.05, 1.85, -1.4)), (P(2.85, 2.18, .05), P(3.0, 2.15, -.55))):
            rod(g, a, b, .08, 0, y, 1, 4)
    chain('tail', [(0, 1.56, -.7), (.22, 1.5, -1.25), (-.08, 1.45, -1.45), (.14, 1.35, -2.15)], [.13, .11, .1, 0], y, 1, 4)
    for s in (-1, 1):
        plate('tail', [(0, 1.56, -.6), (s * .75, 1.5, -1.6), (s * .32, 1.5, -1.35), (s * .3, 1.45, -1.95), (0, 1.5, -1.2)], .06, bl, .5)
    done('thunderbird', {'head': (0, 1.75, .6), 'arm_l': (-.3, 1.72, .15), 'arm_r': (.3, 1.72, .15), 'tail': (0, 1.56, -.7)})


def worldtree():
    bk, au, g1, g2, g3, gl = '#cfd2c4', '#e8c25a', '#6fd06a', '#b8e85a', '#3fae7a', '#fff2a0'
    V('m', [(0, 0), (.85, 0), (.52, .45), (.4, 1.4), (.34, 2.6), (.5, 3.2), (0, 3.4)], (0, 0, 0), bk, .15, seg=10)
    for i in range(7):
        a = i * TAU / 7 + .3
        chain('m', [pol(a, .35, .75), pol(a, 1.0, .25), pol(a + .2, 1.75, .02)], [.24, .15, .03], bk if i % 2 else au, .15, 6)
    for k in range(3):
        a0 = k * TAU / 3
        chain('m', [pol(a0 + i * .65, .47 - i * .025, .3 + i * .55) for i in range(6)], [.1, .09, .08, .07, .06, .05], au, .55, 5)
    for i in range(6):
        a = i * TAU / 6
        chain('m', [(0, 2.6, 0), pol(a, .9, 3.45), pol(a, 1.75, 3.9)], [.26, .15, .06], bk, .15, 6)
    S('m', (2.7, 1.9, 2.7), (0, 4.8, 0), g1, .45, seg=11)
    S('m', (1.6, 1.3, 1.6), (0, 5.35, 0), g2, .6, seg=10)
    for i in range(6):
        a = i * TAU / 6 + .25
        S('m', (1.7, 1.15, 1.7), pol(a, 1.55, 4.25 + .2 * (i % 2)), (g1, g3, g2)[i % 3], .4, seg=8)
    for i in range(16):
        a = i * 2.4
        rr = .5 + 1.65 * ((i % 5) / 5 + .2)
        Q('m', .08, .24, pol(a, min(rr, 1.9), min(6.0 - .5 * rr, 5.75)), gl, 1)
    for i in range(11):
        a = i * TAU / 11
        p = pol(a, 1.95 + .25 * (i % 2), 2.6 + .3 * (i % 3))
        rod('m', (p[0], 3.95, p[2]), p, .022, .022, au, .6, 4)
        S('m', (.2, .28, .2), p, gl, 1, seg=6)
        T('m', .1, .025, (p[0], p[1] + .14, p[2]), au, .5, seg=8)
    done('worldtree')


def spiritblade():
    tl, lt, dk, au = '#2fe0c8', '#d6fff8', '#166a78', '#ffd166'
    plate('m', [(0, 0, .65), (.13, 0, .42), (.095, 0, -.2), (.15, 0, -.3), (-.15, 0, -.3), (-.095, 0, -.2), (-.13, 0, .42)], .05, tl, .8)
    feather('m', (0, 0, -.3), (0, 0, .62), .07, lt, 1, t=.09)
    for s in (-1, 1):
        rod('m', (0, 0, -.33), (s * .3, 0, -.23), .055, .025, dk, .2, 6)
        rod('m', (s * .28, 0, -.24), (s * .36, 0, -.12), .035, 0, au, .7, 4)
        for z, o in ((.05, .2), (.33, .23), (-.12, .22)):
            feather('m', (s * o, 0, z - .08), (s * (o + .05), 0, z + .1), .05, tl, 1)
    S('m', (.15, .11, .12), (0, 0, -.33), au, .6, seg=8)
    rod('m', (0, 0, -.34), (0, 0, -.56), .04, .04, dk, .15, 6)
    Q('m', .06, .13, (0, 0, -.59), tl, 1)
    done('spiritblade')


def runemine():
    st, st2, gl = '#6f6a80', '#4a4560', '#b46bff'
    C('m', .7, .1, (0, .05, 0), st2, seg=14)
    C('m', .58, .14, (0, .1, 0), st, r2=.52, seg=14)
    T('m', .43, .035, (0, .175, 0), gl, 1, seg=14)
    tri = [(math.cos(i * TAU / 3 - math.pi / 2) * .4, .18, math.sin(i * TAU / 3 - math.pi / 2) * .4) for i in range(3)]
    for i in range(3):
        rod('m', tri[i], tri[(i + 1) % 3], .032, .032, gl, 1, 4)
    Q('m', .09, .2, (0, .23, 0), '#e2c4ff', 1)
    for i in range(6):
        a = i * TAU / 6
        B('m', (.14, .1, .14), pol(a, .62, .1), st, rot=(0, -math.degrees(a), 0))
        S('m', .07, pol(a, .62, .16), gl, 1, seg=4)
    done('runemine')


def vinehook():
    vine, vine2, th, gl = '#3f8a34', '#62b040', '#e8d8a0', '#c8ff5a'
    chain('m', [(0, 0, -.5), (.06, .03, -.3), (-.05, -.02, -.1), (0, 0, .08)], [.05, .065, .08, .11], vine, 0, 7)
    S('m', (.27, .27, .3), (0, 0, .1), vine2, seg=9)
    rod('m', (0, 0, .2), (0, 0, .5), .08, 0, gl, .8, 6)
    for i in range(4):
        a = i * TAU / 4 + math.pi / 4
        x, y = math.cos(a), math.sin(a)
        chain('m', [(x * .09, y * .09, .1), (x * .25, y * .19, .24), (x * .19, y * .15, .42)], [.065, .05, 0], vine, 0, 5)
        rod('m', (x * .25, y * .19, .24), (x * .34, y * .235, .12), .035, 0, th, seg=4)
        feather('m', (x * .08, y * .08, 0), (x * .28, y * .22, -.17), .12, vine2, up=(x, y, 0), t=.03)
    for x, y, z in ((.06, .03, -.3), (-.05, -.02, -.1)):
        for s in (-1, 1):
            rod('m', (x, y, z), (x + s * .13, y + .05, z - .08), .028, 0, th, seg=4)
    done('vinehook')


# ---------------------------------------------------------------- townsfolk
def person(robe, skin, trim, boot='#4a3226', sleeve=None):
    """Shared townsfolk base: legs, tunic, head, eyes and arms reaching slightly forward."""
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .095, .36, (s * .15, .27, 0), '#3b2f2a', seg=7)
        S(g, (.22, .17, .32), (s * .15, .085, .05), boot, seg=8)
    V('body', [(0, .34), (.4, .34), (.3, .62), (.24, .82), (.3, 1.04), (0, 1.14)], (0, 0, 0), robe, seg=11)
    T('body', .375, .03, (0, .39, 0), trim, seg=14)
    T('body', .26, .035, (0, .78, 0), '#6b3f22', seg=12)
    S('head', (.42, .44, .4), (0, 1.33, 0), skin, seg=12)
    eyes('head', .09, 1.34, .175, .085, '#ffffff', .25, '#20242e')
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        S(g, .2, (s * .31, .98, 0), sleeve or robe, seg=7)
        rod(g, (s * .32, .98, 0), (s * .45, .66, .14), .1, .075, sleeve or robe, seg=7)
        S(g, .13, (s * .46, .62, .17), skin, seg=7)


PERSON = {'head': (0, 1.1, 0), 'arm_l': (-.31, .98, 0), 'arm_r': (.31, .98, 0), 'leg_l': (-.15, .45, 0), 'leg_r': (.15, .45, 0)}


def brewer():
    frog, skin = '#5ebc3f', '#f0b98d'
    person('#8a3f8f', skin, '#ffd166', sleeve='#e8dcc8')
    B('body', (.32, .42, .05), (0, .58, .34), '#e8dcc8', rot=(-13, 0, 0), bev=.02)
    for x, z, c in ((-.3, .2, '#5ff0ff'), (-.17, .31, '#ff6fa8'), (.17, .31, '#b6ff4a'), (.3, .2, '#ffb43a'), (-.35, -.05, '#b07cff')):
        S('body', .14, (x, .68, z), c, .9, seg=8)
        C('body', .025, .1, (x, .77, z), '#d8f4ff', seg=6)
        S('body', .06, (x, .83, z), '#7b4d2a', seg=5)
    for s in (-1, 1):
        S('head', (.16, .3, .18), (s * .2, 1.23, -.04), '#d8622c', seg=7)
        S('head', .065, (s * .13, 1.25, .17), '#ff8a8a', seg=5)
        S('head', .24, (s * .17, 1.7, .08), frog, seg=9)
        S('head', .16, (s * .17, 1.73, .17), '#fff6a0', .7, seg=8)
        S('head', (.06, .09, .05), (s * .17, 1.73, .25), '#16240f', seg=5)
    V('head', [(0, 1.45), (.33, 1.45), (.31, 1.58), (.2, 1.7), (0, 1.74)], (0, 0, 0), frog, seg=12)
    B('head', (.3, .03, .04), (0, 1.53, .31), '#2f6b24')
    B('head', (.1, .03, .03), (0, 1.22, .2), '#a84a3a')
    rod('arm_r', (.47, .4, .2), (.47, 1.4, .2), .035, .035, '#9aa0a8', seg=6)
    V('arm_r', [(0, 0), (.1, .02), (.15, .1), (.16, .15), (.12, .15), (0, .06)], (.47, 1.34, .24), '#9aa0a8', seg=10)
    C('arm_r', .12, .03, (.47, 1.47, .24), '#7dff6a', e=.9, seg=10)
    S('arm_l', .2, (-.47, .66, .26), '#5ff0ff', .9, seg=8)
    C('arm_l', .035, .14, (-.47, .8, .26), '#d8f4ff', seg=6)
    done('brewer', PERSON)


def tamer():
    skin, leaf, leaf2, leaf3, horn = '#b9784c', '#4f9a3c', '#7cc84c', '#d99a2a', '#f3e2bd'
    person('#8a5a34', skin, leaf2)
    for row, (y, r, n) in enumerate(((1.04, .3, 9), (.84, .37, 10), (.62, .43, 11))):
        for i in range(n):
            a = math.pi * .92 + (i / (n - 1)) * math.pi * 1.16
            feather('body', pol(a, r * .85, y + .1, -.04), pol(a, r + .1, y - .28, -.04), .24, (leaf, leaf2, leaf, leaf3)[(i + row) % 4], up=(math.cos(a), .4, math.sin(a)), t=.05)
    for s in (-1, 1):
        S('body', (.24, .1, .28), (s * .3, 1.08, -.02), leaf2, seg=7)
    B('body', (.1, .1, .05), (0, .9, .28), '#7ff4c8', .9, rot=(0, 0, 45))
    S('head', (.46, .34, .42), (0, 1.45, -.06), '#3a2318', seg=10)
    for s in (-1, 1):
        S('head', (.14, .36, .16), (s * .2, 1.22, -.06), '#3a2318', seg=7)
    T('head', .2, .032, (0, 1.53, 0), '#c9a06a', seg=12)
    for s in (-1, 1):
        chain('head', [(s * .14, 1.54, .07), (s * .3, 1.7, .02), (s * .34, 1.9, 0)], [.045, .035, .008], horn, .15, 5)
        rod('head', (s * .27, 1.67, .03), (s * .46, 1.76, .08), .028, 0, horn, .15, 4)
        rod('head', (s * .31, 1.76, .01), (s * .21, 1.89, .09), .025, 0, horn, .15, 4)
    Q('head', .045, .13, (0, 1.57, .2), '#7ff4c8', 1)
    S('head', (.1, .04, .04), (0, 1.22, .185), '#7d3f2c', seg=5)
    # tiny owl on the left shoulder
    S('body', (.24, .26, .22), (-.43, 1.22, -.02), '#f7fbff', seg=9)
    S('body', (.23, .19, .2), (-.43, 1.37, 0), '#f7fbff', seg=9)
    for s in (-1, 1):
        S('body', .075, (-.43 + s * .05, 1.385, .09), '#ffd23a', .9, seg=7)
        S('body', .038, (-.43 + s * .05, 1.385, .125), '#15121c', seg=5)
        rod('body', (-.43 + s * .07, 1.43, 0), (-.43 + s * .11, 1.51, -.01), .035, 0, '#b9cbe0', seg=4)
        feather('body', (-.43 + s * .09, 1.28, 0), (-.43 + s * .14, 1.11, -.07), .1, '#b9cbe0', up=(s, 0, 0))
    rod('body', (-.43, 1.36, .1), (-.43, 1.31, .135), .025, 0, '#ffb02a', seg=4)
    rod('arm_r', (.49, .05, .2), (.49, 1.55, .2), .032, .032, '#6b4530', seg=6)
    T('arm_r', .1, .028, (.49, 1.66, .2), '#c9a06a', axis='z', seg=10)
    S('arm_r', .1, (.49, 1.66, .2), '#7ff4c8', 1, seg=7)
    done('tamer', PERSON)


def scribe():
    skin, ink, page = '#e8c0a0', '#1c1630', '#f3e6c8'
    person('#3b3f66', skin, '#c9a04a')
    V('body', [(0, .3), (.33, .32), (.24, .7), (0, .75)], (0, 0, 0), '#2c3050', seg=10)
    B('body', (.14, .66, .05), (0, .72, .28), page, rot=(-4, 0, 0), bev=.015)
    for k in range(4):
        B('body', (.09, .018, .03), (0, .92 - k * .12, .318 + k * .006), ink)
    for x, y, z, r in ((-.16, .52, .34, .09), (.2, .62, .28, .06), (-.22, .95, .23, .05)):
        S('body', (r, r * 1.2, r * .5), (x, y, z), ink, seg=5)
    for x, z, c in ((-.3, .13, '#7a4bff'), (-.3, -.05, '#2fd8e8'), (.3, .12, '#ff4f8a')):
        C('body', .065, .12, (x, .7, z), ink, seg=8)
        C('body', .05, .04, (x, .78, z), c, e=.9, seg=8)
    S('head', (.44, .3, .42), (0, 1.47, -.05), '#4a4a58', seg=10)
    S('head', .2, (0, 1.62, -.16), '#4a4a58', seg=8)
    for s in (-1, 1):
        T('head', .072, .016, (s * .09, 1.34, .22), '#ffd166', .5, axis='z', seg=10)
    B('head', (.05, .015, .02), (0, 1.35, .22), '#ffd166', .5)
    rod('head', (0, 1.3, .2), (0, 1.24, .26), .035, .02, skin, seg=5)
    S('head', (.07, .05, .03), (.12, 1.22, .17), ink, seg=5)
    rod('head', (-.05, 1.6, -.2), (.25, 1.75, -.1), .012, .012, '#ffd166', .5, 4)
    rod('arm_r', (.46, .25, .34), (.52, 1.25, .16), .022, .022, '#e8d8a0', seg=5)
    feather('arm_r', (.49, .8, .24), (.66, 2.0, .0), .3, '#f7f1ff', .25, up=(0, 0, 1), t=.04)
    feather('arm_r', (.58, 1.45, .13), (.66, 2.0, .02), .16, '#8f6fe0', .6, up=(0, 0, 1), t=.06)
    S('arm_r', .07, (.455, .23, .34), '#7a4bff', 1, seg=6)
    book('arm_l', (-.42, .74, .32), 0, .36, '#8a3a3a', 0, -18)
    Q('arm_l', .055, .17, (-.42, 1.02, .34), '#b69cff', 1)
    done('scribe', PERSON)


def outfitter():
    skin, au, tape = '#d99a78', '#ffc24a', '#ffe04a'
    person('#1f8a8a', skin, au, boot='#2a2430', sleeve='#f4ede0')
    V('body', [(0, .72), (.262, .76), (.305, 1.02), (.12, 1.12), (0, 1.12)], (0, 0, 0), '#d8456a', seg=11)
    for y in (.82, .92, 1.02):
        S('body', .05, (0, y, .3), au, .5, seg=5)
    for s in (-1, 1):
        plate('body', [(s * .14, 1.14, .2), (s * .02, .98, .32), (s * .22, .99, .28)], .03, '#f4ede0')
        chain('body', [(s * .12, 1.12, .2), (s * .2, .96, .31), (s * .21, .72, .31), (s * .2, .5 + .08 * s, .38)], [.032] * 4, tape, .4, 4)
    chain('body', [(-.12, 1.12, .2), (-.19, 1.14, 0), (0, 1.16, -.17), (.19, 1.14, 0), (.12, 1.12, .2)], [.032] * 5, tape, .4, 4)
    for x in (-.3, .3):
        rod('body', (x, .45, -.37), (x, 1.72, -.42), .03, .03, '#8a5632', seg=5)
    for y, z, c, c2 in ((.8, -.4, '#e8503a', '#ffb0a0'), (1.03, -.42, '#7a4bd0', '#c9b0ff'), (1.26, -.43, '#ffc24a', '#fff0b0'), (1.5, -.44, '#3fb06a', '#b0f0c0')):
        C('body', .12, .82, (0, y, z), c, axis='x', seg=9)
        for s in (-1, 1):
            C('body', .09, .03, (s * .42, y, z), c2, e=.2, axis='x', seg=9)
    S('head', (.46, .3, .43), (0, 1.46, -.05), '#2b1d2e', seg=10)
    S('head', .2, (-.12, 1.52, .09), '#2b1d2e', seg=8)
    V('head', [(0, 0), (.34, .01), (.34, .05), (.18, .08), (.21, .22), (0, .27)], (.04, 1.52, -.03), '#d8456a', rot=(0, 0, -10), seg=12)
    feather('head', (.2, 1.66, 0), (.38, 2.0, -.16), .13, au, .5, up=(0, 0, 1))
    B('head', (.12, .03, .03), (0, 1.22, .2), '#b83a50')
    for s in (-1, 1):
        S('head', .055, (s * .215, 1.27, .02), au, .8, seg=5)
        rod('arm_r', (.47, .6, .22), (.47 + s * .11, 1.0, .28), .022, .008, '#dfe6f0', .15, 4)
        T('arm_r', .055, .018, (.47 - s * .07, .52, .21), au, .4, axis='z', seg=8)
    S('arm_l', (.17, .13, .17), (-.47, .66, .22), '#d8456a', seg=8)
    for x, z in ((-.5, .2), (-.45, .25), (-.44, .18)):
        rod('arm_l', (x, .68, z), (x + (x + .47) * .8, .84, z), .008, .008, '#dfe6f0', .3, 4)
        S('arm_l', .04, (x + (x + .47) * .8, .84, z), au, .8, seg=4)
    done('outfitter', PERSON)


# ---------------------------------------------------------------- scattered props
def blob(size, at, col, e=0.0, rot=None, seg=6):
    return S('m', size, at, col, e, rot, seg)


def m_rod(a, b, r1, r2, col, e=0.0, seg=5):
    return rod('m', a, b, r1, r2, col, e, seg)


def skytree():
    bk = '#9a6a44'
    chain('m', [(0, 0, 0), (-.1, 1.0, 0), (.2, 2.0, 0), (.75, 2.8, 0)], [.32, .2, .15, .1], bk, seg=5)
    m_rod((0, 1.6, 0), (-.8, 2.6, .1), .11, .05, bk, seg=4)
    # canopy swept toward +x by the wind
    blob((2.4, 1.15, 1.9), (.7, 3.45, 0), '#ffc23a', rot=(0, 0, 8), seg=8)
    blob((1.5, .9, 1.4), (-.6, 3.0, .15), '#e8962a')
    blob((1.4, .8, 1.2), (1.0, 4.1, -.1), '#ffe070', .25)
    for a, b, w in (((1.7, 3.55, .35), (2.9, 3.75, .45), .55), ((1.6, 3.2, -.4), (2.65, 3.25, -.55), .45), ((1.6, 4.2, -.1), (2.55, 4.5, -.15), .42)):
        feather('m', a, b, w, '#ffd24a', .15)
    done('skytree')


def blossom():
    bk = '#5a3a3a'
    chain('m', [(0, 0, 0), (.15, 1.0, 0), (-.05, 1.9, 0)], [.34, .2, .17], bk, seg=6)
    for x, y, z in ((-1.1, 2.75, .1), (1.05, 3.0, -.1), (0, 3.2, .3)):
        m_rod((-.02, 1.7, 0), (x * .8, y, z), .13, .06, bk, seg=4)
    blob((1.9, 1.25, 1.8), (-.95, 2.95, .1), '#ff9ec4')
    blob((1.8, 1.2, 1.7), (.95, 3.15, -.15), '#ff86b4')
    blob((1.9, 1.3, 1.8), (.0, 3.55, .15), '#ffbdd8', .15)
    for x, y, z in ((-1.2, 3.55, .3), (.6, 4.1, .2), (.4, 3.3, 1.0), (1.5, 3.55, .1)):
        Q('m', .11, .25, (x, y, z), '#fff0f8', .6)
    done('blossom')


def cloudrock():
    blob((1.25, 1.05, 1.1), (0, .67, 0), '#d9d4cc', rot=(10, 25, 8), seg=7)
    blob((.6, .55, .6), (.45, .5, -.25), '#b9b4bc', rot=(0, 40, 20), seg=5)
    for i in range(6):
        a = i * TAU / 6
        blob((.62, .32, .52), pol(a, .68, .2 + .07 * (i % 2)), '#f6fbff', .25, rot=(0, -math.degrees(a) + 90, 0), seg=5)
    feather('m', (-.5, .22, .5), (-1.35, .3, .55), .35, '#ffffff', .3)
    done('cloudrock')


def stormrod():
    st, cu = '#4a5070', '#c87a3a'
    C('m', .6, .35, (0, .17, 0), st, r2=.45, seg=6)
    for k in range(5):
        B('m', (.5 - k * .065, .65, .5 - k * .065), (0, .58 + k * .55, 0), st if k % 2 == 0 else '#646c92', rot=(0, k * 27, 0))
    for k, y in enumerate((1.2, 2.1, 2.75)):
        C('m', .38 - k * .045, .08, (0, y, 0), cu, seg=6)
    m_rod((0, 3.0, 0), (0, 3.5, 0), .06, .04, cu)
    Q('m', .17, .42, (0, 3.54, 0), '#ffe84a', 1)
    for s in (-1, 1):
        chain('m', [(0, 2.95, 0), (s * .45, 3.15, 0), (s * .38, 3.55, 0)], [.06, .045, 0], cu, seg=4)
    done('stormrod')


def glassflower():
    for x, z, h, r, c, a0 in ((0, 0, 1.25, .5, '#ff7fc0', 0), (.6, .3, .75, .36, '#3fd0c4', .5), (-.5, .4, .55, .3, '#ffc94a', .2)):
        m_rod((x * .5, 0, z * .5), (x, h, z), .05, .035, '#3f9a7a', seg=4)
        for i in range(5):
            a = i * TAU / 5 + a0
            tip = (x + math.cos(a) * r, h + r * .65, z + math.sin(a) * r)
            feather('m', (x, h, z), tip, r * .7, c, .45, up=(-math.cos(a) * .6, 1, -math.sin(a) * .6), t=.05)
        Q('m', r * .17, r * .5, (x, h + r * .22, z), '#fff6b0', 1)
    for i in range(3):
        feather('m', (0, .05, 0), pol(i * TAU / 3 + 1, .65, .28), .3, '#56c0a0', .1, t=.05)
    done('glassflower')


def skypillar():
    w, au = '#f4f0e6', '#ffc94a'
    B('m', (1.0, .28, 1.0), (0, .14, 0), w, bev=.06)
    C('m', .47, .12, (0, .34, 0), au, e=.2, seg=8)
    V('m', [(0, .28), (.37, .28), (.31, 2.2), (0, 2.2)], (0, 0, 0), w, seg=8)
    C('m', .39, .12, (0, 1.6, 0), au, e=.2, seg=8)
    for a, h in ((0, .8), (2.1, .45), (4.2, .6)):
        m_rod(pol(a, .14, 2.15), pol(a, .24, 2.2 + h), .19, 0, w, seg=4)
    B('m', (.55, .35, .5), (.85, .2, .35), w, rot=(0, 30, 12))
    Q('m', .09, .28, (0, 2.45, 0), '#8ff2ff', .9)
    done('skypillar')


def ashtree():
    bk, em = '#2e2628', '#ff6a1f'
    V('m', [(0, 0), (.48, 0), (.24, .5), (.2, 1.7), (.13, 2.6), (0, 2.7)], (0, 0, 0), bk, seg=7)
    for a, b, r, r2 in (((0, 1.6, 0), (1.0, 2.6, .1), .14, .09), ((1.0, 2.6, .1), (1.2, 3.5, 0), .09, .02), ((0, 2.0, 0), (-.9, 3.0, -.1), .12, .08),
                        ((-.9, 3.0, -.1), (-1.45, 3.25, .2), .08, .02), ((0, 2.5, 0), (.15, 3.99, 0), .12, .02), ((.1, 3.1, 0), (-.45, 3.7, .2), .06, .02),
                        ((1.0, 2.6, .1), (1.55, 2.9, .4), .06, .02)):
        m_rod(a, b, r, r2, bk, seg=4)
    for y, l, z in ((.55, .6, .26), (1.3, .45, .215)):
        m_rod((-.04, y, z), (.05, y + l, z - .035), .045, .01, em, 1, 4)
    for p in ((1.2, 3.5, 0), (-1.45, 3.25, .2), (.15, 3.95, 0), (-.45, 3.7, .2), (1.55, 2.9, .4)):
        Q('m', .075, .2, p, em, 1)
    done('ashtree')


def lavarock():
    c, gl = '#2a2226', '#ff6a1f'
    blob((1.15, 1.0, 1.05), (-.2, .46, 0), c, rot=(8, 15, 10))
    blob((.95, .75, .9), (.45, .32, .15), '#3a2e30', rot=(0, 40, -10), seg=5)
    blob((.7, .9, .65), (.05, .7, -.2), '#3a2e30', rot=(10, 0, 20), seg=5)
    for pts in (((-.55, .82, .28), (-.25, .9, .45), (-.05, .62, .53), (-.25, .3, .5)), ((-.05, .62, .53), (.3, .62, .42), (.55, .5, .52), (.8, .25, .5)),
                ((-.25, .9, .45), (-.15, 1.14, .02), (.1, 1.17, -.2))):
        chain('m', list(pts), [.05] * len(pts), gl, 1, 4)
    done('lavarock')


def obsidian():
    for x, z, h, r, a, b, c in ((0, 0, 2.4, .36, 0, 0, '#241c34'), (.5, .15, 1.55, .26, -24, 8, '#3a2c58'), (-.48, .2, 1.3, .24, 28, 10, '#2e2244'),
                                (.05, -.45, 1.7, .25, 6, -22, '#3a2c58'), (-.2, .5, .7, .18, 14, 30, '#241c34')):
        d = unit(V3((math.sin(math.radians(-a)), 1, math.sin(math.radians(b)))))
        base = V3((x, 0, z))
        shoulder = base + d * h * .72
        m_rod(base, shoulder, r * .8, r, c)
        m_rod(shoulder, base + d * h, r, 0, c)
    Q('m', .09, .35, (.05, 1.15, .42), '#c275ff', 1)
    m_rod((.05, .06, .65), (.3, .45, .62), .09, 0, '#c275ff', .8, 4)
    done('obsidian')


def arc_block(c, a, b, r0, r1, d, col):
    """One wedge of a ring in the XY plane."""
    v = [(c[0] + math.cos(t) * r, c[1] + math.sin(t) * r, c[2] + z) for z in (-d / 2, d / 2) for t, r in ((a, r0), (b, r0), (b, r1), (a, r1))]
    raw('m', v, [(0, 2, 1), (0, 3, 2), (4, 5, 6), (4, 6, 7), (0, 1, 5), (0, 5, 4), (1, 2, 6), (1, 6, 5), (2, 3, 7), (2, 7, 6), (3, 0, 4), (3, 4, 7)], col)


def gear():
    br, br2 = '#d9a23c', '#a87426'
    c = V3((0, .75, 0))

    def pt(a, r):
        return c + (math.cos(a) * r, math.sin(a) * r, 0)

    for i in range(16):
        a, b = i * math.pi / 8 - .2, (i + 1) * math.pi / 8 - .2
        if math.sin((a + b) / 2) + c[1] < -.1:
            continue
        arc_block(c, a, b, .66, .98, .3, br)
        if i % 2 == 0:
            m_rod(pt((a + b) / 2, .93), pt((a + b) / 2, 1.3), .2, .14, br2, seg=4)
    for a in (.35, 1.57, 2.8):
        m_rod(c, pt(a, .72), .12, .1, br2, seg=3)
    C('m', .27, .46, tuple(c), br, axis='z', seg=7)
    S('m', (.24, .24, .16), tuple(c + (0, 0, .24)), '#ff8a2a', .9, seg=5)
    blob((1.7, .28, .9), (0, .08, 0), '#5a4638', seg=5)
    done('gear')


def chimney():
    br, br2, mo = '#a8503a', '#8a3c2c', '#d8c0a8'
    B('m', (1.15, .3, 1.15), (0, .15, 0), '#5a5560')
    V('m', [(0, .3), (.52, .3), (.36, 3.9), (0, 3.9)], (0, 0, 0), br, seg=8)
    for y in (1.2, 2.2, 3.1):
        C('m', .55 - (y - .3) * .044, .07, (0, y, 0), mo, seg=8)
    V('m', [(0, 3.8), (.45, 3.85), (.5, 4.2), (.38, 4.35), (.3, 4.35), (.28, 4.0), (0, 4.0)], (0, 0, 0), br2, seg=7)
    C('m', .29, .08, (0, 4.2, 0), '#ff8a24', e=1, seg=7)
    blob((.42, .28, .42), (.03, 4.36, 0), '#ffc04a', 1, seg=4)
    B('m', (.3, .42, .12), (0, .62, .48), '#ff8a24', .9)
    done('chimney')


def ribs():
    c = '#2b2630'
    for z, k in ((-.9, .85), (0, 1.0), (.9, .9)):
        for s in (-1, 1):
            chain('m', [(s * 1.25 * k, 0, z), (s * 1.45 * k, 1.1 * k, z), (s * .95 * k, 2.05 * k, z + .06), (s * .12, 2.32 * k, z + .12)],
                  [.17, .14, .11, .02], c, seg=3)
    chain('m', [(0, 1.9, -1.35), (0, 2.28, -.6), (0, 2.34, .2), (0, 2.0, 1.3)], [.09, .15, .15, .07], '#46404e', seg=3)
    for z, y in ((-.85, 2.25), (-.1, 2.42), (.65, 2.34)):
        Q('m', .08, .22, (0, y, z), '#ff5a3a', 1)
    done('ribs')


def papertree():
    wh, bl, bl2 = '#f8f8f4', '#bfe0f4', '#8fc0e4'
    C('m', .24, 1.6, (0, .8, 0), '#cfc8bc', r2=.14, seg=4)
    for k, (y, r, h, c, c2) in enumerate(((1.1, 1.35, 1.2, bl2, bl), (2.0, 1.05, 1.15, bl, wh), (2.9, .75, 1.3, wh, bl))):
        apex = V3((0, y + h, 0))
        for i in range(6):
            a, b = i * TAU / 6 + k * .5, (i + 1) * TAU / 6 + k * .5
            p, q, mid = V3(pol(a, r, y)), V3(pol(b, r, y)), V3(pol((a + b) / 2, r * .58, y + .22))
            for u, v, col in ((p, mid, c), (mid, q, c2)):
                raw('m', [apex, u, v, V3((0, y + .25, 0))], [(0, 1, 2), (0, 3, 1), (1, 3, 2), (2, 3, 0)], col)
    Q('m', .09, .28, (0, 4.1, 0), '#9ff0ff', .9)
    done('papertree')


def inkspire():
    ink, ink2 = '#16122a', '#2a2250'
    V('m', [(0, 0), (.62, 0), (.36, .18), (.24, .7), (.14, 1.45), (0, 2.2)], (0, 0, 0), ink, seg=7)
    for x, z, h in ((.5, .25, .9), (-.45, -.2, 1.25)):
        m_rod((x, 0, z), (x * 1.15, h, z * 1.15), .2, 0, ink2)
    for x, y, z, r in ((.25, .95, .06, .22), (-.15, 1.55, .08, .16), (-.3, .3, .35, .25)):
        blob((r, r * 1.6, r), (x, y, z), ink, .1, seg=5)
    blob((.9, .06, .7), (.45, .03, .45), ink)
    for x, y, z in ((.1, 1.2, .18), (-.2, .65, .24), (.22, .45, .3), (0, 1.75, .1), (.55, .55, .34), (-.5, .8, -.05)):
        Q('m', .035, .11, (x, y, z), '#f0f4ff', 1)
    done('inkspire')


def quill():
    w, w2, gl = '#f4eede', '#8f7ad8', '#ffd166'
    tip = V3((1.0, 4.5, -.3))

    def at(t):
        return tip * t + (math.sin(t * math.pi) * -.25, 0, 0)

    chain('m', [at(0), at(.25), at(.6), at(.95)], [.09, .08, .05, .02], gl, .3, 5)
    side = unit(np.cross(tip, (0, 0, 1)))
    for s in (-1, 1):
        for i in range(7):
            t = .24 + i * .095
            end = at(min(t + .2, 1.0)) + side * s * .72 * math.sin((i + 1) / 8.6 * math.pi)
            feather('m', at(t), end, .34, w if i % 3 else w2, .15, up=(0, 0, 1), t=.05)
    feather('m', at(.82), at(1.0) + (.02, .03, 0), .32, w2, .3, up=(0, 0, 1), t=.06)
    blob((1.0, .08, .8), (0, .04, 0), '#1c1630', .1)
    done('quill')


def bookstack():
    y = 0
    for w, h, d, yaw, c, x in ((1.5, .42, 1.15, 8, '#8a3040', 0), (1.3, .36, 1.0, -18, '#2f6d63', .06), (1.4, .32, 1.05, 22, '#4a3f8a', -.08),
                               (1.05, .34, .85, -6, '#c07a28', .05)):
        r = math.radians(yaw)
        bx, bz = x - math.sin(r) * (d / 2 - .05), -math.cos(r) * (d / 2 - .05)
        B('m', (w, h * .2, d), (x, y + h * .1, 0), c, rot=(0, yaw, 0))
        B('m', (w - .09, h * .6, d - .1), (x, y + h * .5, 0), '#f3e6c8', rot=(0, yaw, 0))
        B('m', (w, h * .2, d), (x, y + h * .9, 0), c, rot=(0, yaw, 0))
        B('m', (.12, h + .02, .14), (bx, y + h / 2, bz), '#ffc94a', .4, rot=(0, yaw, 0))
        y += h
    book('m', (-.02, y + .06, 0), 10, .85, '#3a6fa8')
    Q('m', .08, .24, (-.02, y + .32, 0), '#ffe9a0', 1)
    done('bookstack')


def lampstar():
    ir, au = '#2e3252', '#c9a04a'
    C('m', .32, .2, (0, .1, 0), ir, r2=.24, seg=8)
    m_rod((0, .15, 0), (0, 2.7, 0), .09, .065, ir, seg=6)
    for y in (.6, 2.3):
        C('m', .13, .07, (0, y, 0), au, seg=6)
    T('m', .34, .035, (0, 3.02, 0), au, .2, axis='z', seg=8)
    star = [(math.sin(i * math.pi / 5) * (.4 if i % 2 == 0 else .17), 3.02 + math.cos(i * math.pi / 5) * (.4 if i % 2 == 0 else .17), 0) for i in range(10)]
    plate('m', star, .14, '#ffe9a0', 1)
    blob((.25, .25, .25), (0, 3.02, 0), '#fffbe0', 1, seg=4)
    done('lampstar')


def inkpot():
    ink, au = '#16102e', '#d9b25a'
    V('m', [(0, 0), (.66, 0), (.82, .2), (.82, .85), (.44, 1.18), (.44, 1.35), (.56, 1.5), (.4, 1.5), (0, 1.3)], (0, 0, 0), '#3a4a7a', seg=8)
    C('m', .39, .1, (0, 1.4, 0), ink, e=.1, seg=8)
    C('m', .52, .08, (0, 1.19, 0), au, e=.2, seg=8)
    B('m', (.55, .42, .06), (0, .52, .8), '#f3e6c8')
    Q('m', .08, .22, (0, .52, .85), '#8a6cff', 1)
    for a, y in ((1.2, 1.1), (2.6, .7)):
        chain('m', [pol(a, .5, 1.48), pol(a, .66, 1.12), pol(a, .84, y)], [.08, .06, .07], ink, .1, 4)
    blob((.8, .06, .6), (.7, .03, .55), ink, .1, seg=5)
    done('inkpot')


# ---------------------------------------------------------------- one-off props
def beacon():
    st, st2, br = '#9a96a8', '#76728a', '#c88a3a'
    C('m', .85, .35, (0, .17, 0), st2, seg=10)
    V('m', [(0, .3), (.68, .3), (.48, 2.75), (0, 2.75)], (0, 0, 0), st, seg=10)
    for y in (1.05, 1.85):
        T('m', .68 - (y - .3) * .082, .06, (0, y, 0), st2, seg=10)
    B('m', (.45, .8, .14), (0, .72, .62), '#3b2c3a', rot=(-5, 0, 0), bev=.03)
    B('m', (.2, .34, .12), (0, 2.25, .5), '#ffcf5a', .7, rot=(-5, 0, 0))
    C('m', .72, .22, (0, 2.84, 0), st2, seg=10)
    for i in range(8):
        a = i * TAU / 8
        B('m', (.18, .28, .18), pol(a, .62, 3.06), st, rot=(0, -math.degrees(a), 0))
    C('m', .16, .3, (0, 3.08, 0), br, seg=8)
    # unlit bowl spanning y 3.2..3.6, centred at 3.4
    V('m', [(0, 3.2), (.24, 3.2), (.55, 3.42), (.66, 3.6), (.56, 3.6), (.44, 3.46), (.2, 3.34), (0, 3.34)], (0, 0, 0), br, seg=12)
    for i in range(3):
        a = i * TAU / 3 + .3
        m_rod(pol(a, .3, 3.38), pol(a + math.pi, .3, 3.46), .065, .065, '#4a3226')
    done('beacon')


def nest():
    tw = ('#9a6a3c', '#b8874a', '#7b5230')
    V('m', [(0, 0), (.45, 0), (.6, .1), (.55, .2), (.3, .12), (0, .12)], (0, 0, 0), tw[2], seg=10)
    for k, (r, y, tilt) in enumerate(((.55, .1, 0), (.6, .2, 5), (.57, .29, -5))):
        T('m', r, .08, (0, y, 0), tw[k], rot=(tilt, k * 40, tilt * .6), seg=12)
    for i in range(10):
        a = i * TAU / 10
        m_rod(pol(a, .5, .18), pol(a + .7, .74, .27 + .1 * (i % 3)), .03, 0, tw[i % 3], seg=4)
    V('m', [(0, .14), (.22, .2), (.29, .4), (.22, .66), (.11, .8), (0, .84)], (0, 0, 0), '#f4ecd8', .25, seg=10)
    for a, y, r in ((1.2, .4, .285), (2.0, .6, .25), (.5, .55, .265), (3.6, .45, .28), (4.8, .62, .24), (1.6, .26, .25)):
        S('m', .085, pol(a, r, y), '#5fd8e8', .9, seg=5)
    for i, c in enumerate(('#ffc94a', '#fbf3e0')):
        feather('m', pol(i * 2.5 + .4, .5, .35), pol(i * 2.5 + 1.0, .7, .5), .14, c, .2)
    done('nest')


def cauldron():
    ir, ir2, gl, fl = '#33343f', '#55576a', '#6dff4a', '#ff8a24'
    for i in range(5):
        a = i * TAU / 5
        m_rod(pol(a, .66, .07), pol(a + .2, .12, .1), .07, .07, '#6b4530', seg=5)
        S('m', (.2, .14, .2), pol(a + .6, .62, .07), '#8b8a92', seg=4)
    for i in range(7):
        a = i * TAU / 7
        K('m', .11, .36 + .1 * (i % 2), pol(a, .34, .27), fl if i % 2 else '#ffd23a', 1, seg=5)
    V('m', [(0, .26), (.3, .28), (.52, .46), (.54, .68), (.42, .9), (.48, .98), (.48, 1.02), (.38, 1.02), (.36, .86), (0, .86)], (0, 0, 0), ir, seg=10)
    T('m', .46, .05, (0, 1.0, 0), ir2, seg=9)
    for s in (-1, 1):
        T('m', .12, .03, (s * .57, .76, 0), ir2, axis='z', seg=6)
    C('m', .39, .1, (0, .95, 0), gl, e=.9, seg=12)
    for x, y, z, r in ((.14, 1.02, .08, .18), (-.17, 1.01, -.06, .14), (.02, 1.0, -.2, .11), (-.05, 1.03, .2, .09), (.08, 1.16, -.05, .07), (-.1, 1.22, .06, .05)):
        S('m', r, (x, y, z), '#b8ff7a', 1, seg=4)
    chain('m', [(.3, .99, .3), (.42, 1.04, .43), (.46, .8, .48)], [.06, .05, .03], gl, .9, 4)
    rod('m', (-.1, .9, 0), (-.55, 1.1, -.2), .035, .035, '#8a5632', seg=5)
    done('cauldron')


def skygate():
    st, st2, au, gl = '#eae4f2', '#b9b0d0', '#ffc94a', '#7ff4ff'
    n = 14
    for i in range(n):
        a = i * TAU / n - math.pi / 2
        arc_block((0, 2.2, 0), a - math.pi / n + .012, a + math.pi / n - .012, 1.6, 2.02, .48, st if i % 2 else st2)
        if i % 2 and abs(math.sin(a)) < .99:
            Q('m', .06, .2, (math.cos(a) * 1.81, 2.2 + math.sin(a) * 1.81, .27), gl, 1)
    # gilded inner and outer rims
    for i in range(n):
        a, b = i * TAU / n, (i + 1) * TAU / n
        arc_block((0, 2.2, 0), a, b, 1.6, 1.68, .54, au)
        arc_block((0, 2.2, 0), a, b, 2.0, 2.09, .3, au)
    B('m', (.55, .42, .62), (0, 4.19, 0), au, .25)
    Q('m', .1, .28, (0, 4.19, .34), gl, 1)
    for s in (-1, 1):
        B('m', (.8, .5, .95), (s * 1.4, .25, 0), st2)
        B('m', (.55, .5, .7), (s * 1.62, .7, 0), st)
        for k in range(3):
            feather('m', (s * 1.95, 2.7 - k * .12, 0), (s * (2.85 - k * .18), 3.45 - k * .6, -.1), .38, au if k == 1 else st, .2, up=(0, 0, 1))
    B('m', (1.3, .16, 1.0), (0, .08, 0), st2)
    done('skygate')


def skygate_disc():
    C('m', 1.55, .06, (0, 2.2, 0), '#7fdcff', e=.85, axis='z', seg=28)
    for r, c in ((1.2, '#b8f0ff'), (.75, '#e4fbff')):
        T('m', r, .035, (0, 2.2, 0), c, 1, axis='z', seg=24)
    done('skygate_disc')


# ---------------------------------------------------------------- build
for f in (roc_queen, thunderlord, glass_empress, cinderjaw, engine_nine, vharax, fold_head, fold_seg, archivist, author,
          fam_fox, fam_owl, fam_jelly, fam_crow, fam_turtle, fam_spark, fam_moth, fam_dragon,
          guardian, phoenix, thunderbird, worldtree, spiritblade, runemine, vinehook,
          brewer, tamer, scribe, outfitter,
          skytree, blossom, cloudrock, stormrod, glassflower, skypillar, ashtree, lavarock, obsidian, gear, chimney, ribs,
          papertree, inkspire, quill, bookstack, lampstar, inkpot,
          beacon, nest, cauldron, skygate, skygate_disc):
    f()
save('models_more')
