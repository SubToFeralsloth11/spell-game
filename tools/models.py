# Every 3D model in Sigilwild. Run: modelz build tools/models.py
# Each model is built from named primitives, baked to data/models.bin
# (grouped by limb so the game can animate them), then lined up for the sheet.
import json, math, os, struct
import numpy as np
from modelz import *

OUT = os.path.expanduser('~/Code/spell-game/data/models.bin')
quality(10)
ground_plane(False)

_n = 0
cur = []        # (part, group, hex, emissive)
pivots = {}
models = []
slot = 0


def _reg(p, g, col, e, rot):
    if rot:
        p.rotate(*rot)
    cur.append((p, g, col, e))
    return p


def _name(g):
    global _n
    _n += 1
    return f'{g}.{_n}'


def S(g, size, at, col, e=0.0, rot=None, seg=None):
    if not isinstance(size, tuple):
        size = (size, size, size)
    return _reg(sphere(_name(g), size=size, at=at, mat=col, segments=seg), g, col, e, rot)


def B(g, size, at, col, e=0.0, rot=None, bev=0.0):
    return _reg(box(_name(g), size, at=at, mat=col, bevel=bev, bevel_segments=1), g, col, e, rot)


def C(g, r, h, at, col, r2=None, e=0.0, rot=None, axis='y', seg=None):
    return _reg(cylinder(_name(g), r=r, h=h, r2=r2, at=at, mat=col, axis=axis, segments=seg), g, col, e, rot)


def K(g, r, h, at, col, e=0.0, rot=None, seg=None):
    return _reg(cone(_name(g), r=r, h=h, at=at, mat=col, segments=seg), g, col, e, rot)


def T(g, R, r, at, col, e=0.0, rot=None, axis='y', seg=None):
    return _reg(torus(_name(g), R=R, r=r, at=at, mat=col, axis=axis, segments=seg or 14, ring_segments=6), g, col, e, rot)


def V(g, prof, at, col, e=0.0, rot=None, seg=None):
    return _reg(revolve(_name(g), prof, mat=col, segments=seg).move(*at), g, col, e, rot)


def Q(g, r, h, at, col, e=0.0, rot=None):
    """Crystal: two cones base to base."""
    K(g, r, h * 0.7, (at[0], at[1] + h * 0.35, at[2]), col, e, None, 5)
    return K(g, r, h * 0.3, (at[0], at[1] - h * 0.15, at[2]), col, e, (180, 0, 0), 5)


def eyes(g, x, y, z, s, col='#fff3c4', e=0.9, pupil=None):
    for sx in (-1, 1):
        S(g, s, (sx * x, y, z), col, e, seg=8)
        if pupil:
            S(g, s * 0.5, (sx * x, y, z + s * 0.36), pupil, 0, seg=6)


def shade_normals(Vv, F, crease=48.0):
    tri = Vv[F]
    fn = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    ln = np.linalg.norm(fn, axis=1, keepdims=True)
    keep = ln[:, 0] > 1e-12
    F, fn, ln = F[keep], fn[keep], ln[keep]
    un = fn / ln
    key = {}
    vid = np.empty(len(Vv), int)
    for i, v in enumerate(np.round(Vv, 5)):
        vid[i] = key.setdefault(tuple(v), len(key))
    adj = {}
    for fi, f in enumerate(F):
        for c in f:
            adj.setdefault(vid[c], []).append(fi)
    c0 = math.cos(math.radians(crease))
    P, N = [], []
    for fi, f in enumerate(F):
        for c in f:
            a = adj[vid[c]]
            m = [j for j in a if un[j] @ un[fi] > c0]
            n = fn[m].sum(0)
            P.append(Vv[c])
            N.append(n / (np.linalg.norm(n) + 1e-12))
    return np.array(P, np.float32), np.array(N, np.float32)


def hexrgb(h):
    h = h.lstrip('#')
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def done(name, piv=None):
    """Bake the current parts into one model entry and park them for the sheet."""
    global cur, slot
    piv = piv or {}
    groups = {}
    for p, g, col, e in cur:
        v, f = p.mesh
        pos, nor = shade_normals(np.asarray(v, float), np.asarray(f, int))
        rgba = np.tile(np.array(hexrgb(col) + [int(min(1, e) * 255)], np.uint8), (len(pos), 1))
        groups.setdefault(g, []).append((pos, nor, rgba))
    out = []
    for g, lst in groups.items():
        pos = np.concatenate([a[0] for a in lst])
        nor = np.concatenate([a[1] for a in lst])
        rgba = np.concatenate([a[2] for a in lst])
        pv = np.array(piv.get(g, (0, 0, 0)), np.float32)
        # Godot winds front faces clockwise.
        order = np.arange(len(pos)).reshape(-1, 3)[:, ::-1].reshape(-1)
        pos, nor, rgba = pos[order] - pv, nor[order], rgba[order]
        rec = np.concatenate([pos, nor, rgba.view(np.uint8).reshape(-1, 4).copy().view(np.float32)], axis=1)
        uniq, idx = np.unique(rec.view(np.dtype((np.void, rec.shape[1] * 4))), return_inverse=True)
        rec = uniq.view(np.float32).reshape(-1, 7)
        out.append((g, pv, rec, idx.reshape(-1).astype(np.int32)))
    models.append((name, out))
    print(name, 'tris', sum(len(o[3]) // 3 for o in out), 'groups', [o[0] for o in out])
    gx, gz = (slot % 9) * 5.0, (slot // 9) * 6.0
    for p, *_ in cur:
        p.move(gx, 0, gz)
    slot += 1
    cur = []


L6 = {'head': (0, 1.05, 0), 'arm_l': (-.32, .95, 0), 'arm_r': (.32, .95, 0), 'leg_l': (-.14, .4, 0), 'leg_r': (.14, .4, 0)}

# ---------------------------------------------------------------- heroes
def wizard():
    robe, trim, skin = '#2b4c7e', '#ffb43a', '#f0b98d'
    V('body', [(0, .12), (.44, .12), (.47, .2), (.36, .55), (.27, .95), (.16, 1.08), (0, 1.08)], (0, 0, 0), robe, seg=12)
    T('body', .455, .035, (0, .17, 0), trim)
    T('body', .315, .04, (0, .68, 0), '#6b3f22')
    B('body', (.13, .11, .05), (0, .68, .32), trim, .3)
    V('body', [(0, 1.0), (.33, .84), (.35, .9), (.2, 1.12), (0, 1.12)], (0, 0, 0), '#d2472f', seg=12)
    B('cape', (.5, .8, .05), (0, .62, -.34), '#d2472f', rot=(10, 0, 0), bev=.02)
    S('head', (.46, .46, .44), (0, 1.3, 0), skin, seg=12)
    S('head', (.5, .34, .34), (0, 1.36, -.1), '#7a3b1d', seg=10)
    S('head', .07, (-.1, 1.3, .205), '#20242e', seg=6)
    S('head', .07, (.1, 1.3, .205), '#20242e', seg=6)
    S('head', .08, (0, 1.23, .23), '#e39f72', seg=6)
    V('head', [(0, 1.46), (.5, 1.42), (.52, 1.46), (.27, 1.52), (.22, 1.72), (.12, 1.95), (0, 1.98)], (0, 0, 0), robe, seg=12)
    K('head', .125, .34, (.06, 2.06, -.05), robe, rot=(-24, 0, -28), seg=10)
    T('head', .265, .035, (0, 1.545, 0), trim)
    Q('head', .06, .17, (0, 1.6, .26), '#8ff2ff', .9)
    for g, x in (('arm_l', -.36), ('arm_r', .36)):
        C(g, .13, .42, (x, .78, .02), robe, r2=.08, seg=9)
        T(g, .115, .025, (x, .59, .02), trim, seg=10)
        S(g, .15, (x, .54, .03), skin, seg=8)
    for g, x in (('leg_l', -.14), ('leg_r', .14)):
        C(g, .09, .22, (x, .22, 0), '#3b2a20', seg=8)
        S(g, (.19, .16, .3), (x, .08, .05), '#5a3420', seg=8)
    done('wizard', {**L6, 'cape': (0, 1.02, -.27)})


def staff(name, wood, fn, h=1.5):
    C('m', .034, h, (0, 0, 0), wood, seg=6)
    fn(h / 2)
    done('staff_' + name)


def staves():
    def oak(y):
        T('m', .1, .028, (0, y + .08, 0), '#7b4d2a', axis='z', seg=10)
        S('m', .1, (0, y + .08, 0), '#ffd166', 1, seg=7)
    def ember(y):
        for i in range(3):
            t = i * 2.094
            K('m', .05, .38, (math.cos(t) * .1, y + .1, math.sin(t) * .1), '#5a2a1c', rot=(math.sin(t) * 18, 0, -math.cos(t) * 18), seg=5)
        S('m', .2, (0, y + .16, 0), '#ff7a2f', 1, seg=8)
        K('m', .08, .28, (0, y + .34, 0), '#ffc24a', 1, seg=6)
    def rime(y):
        for i, (x, a, l) in enumerate(((0, 0, .55), (.1, -28, .38), (-.1, 28, .38))):
            K('m', .065, l, (x, y + l * .4, 0), '#9feaff', .8, rot=(0, 0, a), seg=5)
        T('m', .07, .025, (0, y - .02, 0), '#e9f6ff', seg=9)
    def storm(y):
        for s_ in (-1, 1):
            C('m', .025, .4, (s_ * .12, y + .16, 0), '#c9a13b', rot=(0, 0, -s_ * 14), seg=5)
        S('m', .15, (0, y + .22, 0), '#ffe95c', 1, seg=8)
        B('m', (.3, .05, .05), (0, y, 0), '#c9a13b')
    def heart(y):
        S('m', .3, (0, y + .1, 0), '#5fae3f', seg=8)
        for i in range(5):
            t = i * 1.257
            S('m', .09, (math.cos(t) * .14, y + .15, math.sin(t) * .14), '#ff8fb1', .5, seg=6)
    def thorn(y):
        T('m', .17, .035, (0, y + .16, 0), '#3a2450', axis='z', seg=12)
        for i in range(6):
            t = i * 1.047
            K('m', .035, .16, (math.cos(t) * .24, y + .16 + math.sin(t) * .24, 0), '#3a2450', rot=(0, 0, math.degrees(t) - 90), seg=4)
        S('m', .17, (0, y + .16, 0), '#b46bff', 1, seg=8)
    def baton(y):
        S('m', .12, (0, y + .03, 0), '#f3e6c8', .3, seg=8)
        T('m', .2, .016, (0, y + .12, 0), '#ffb43a', .9, rot=(70, 0, 0), seg=16)
        T('m', .28, .014, (0, y + .12, 0), '#ffb43a', .7, rot=(20, 0, 40), seg=16)
    def word(y):
        Q('m', .11, .5, (0, y + .22, 0), '#ff3f7f', 1)
        T('m', .22, .025, (0, y + .22, 0), '#ffd166', .9, axis='z', seg=14)
        for s_ in (-1, 1):
            K('m', .05, .42, (s_ * .24, y + .3, 0), '#ffd166', .5, rot=(0, 0, -s_ * 24), seg=5)
    for n_, w_, f_ in (('oak', '#7b4d2a', oak), ('emberwood', '#4a2a20', ember), ('rimeglass', '#a9c9dd', rime), ('stormfork', '#6b5a3a', storm),
                       ('heartwood', '#8a6a3c', heart), ('voidthorn', '#2a1d38', thorn), ('baton', '#2f2a33', baton), ('firstword', '#1a1730', word)):
        staff(n_, w_, f_)


def smith():
    V('body', [(0, 0), (.48, 0), (.5, .5), (.46, .95), (0, 1.12)], (0, 0, 0), '#4c4f59', seg=12)
    B('body', (.62, .7, .08), (0, .55, .42), '#8a5632', bev=.03)
    S('head', .48, (0, 1.32, 0), '#a9714c', seg=12)
    S('head', (.44, .34, .3), (0, 1.17, .12), '#c2502b', seg=9)
    T('head', .235, .04, (0, 1.45, 0), '#d2472f', seg=12)
    for s in (-1, 1):
        S('head', .06, (s * .1, 1.36, .22), '#20242e', seg=6)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        C(g, .14, .5, (s * .46, .8, .06), '#a9714c', r2=.11, seg=8)
        S(g, .2, (s * .46, .54, .08), '#5a3420', seg=7)
    C('arm_r', .035, .6, (.46, .56, .32), '#7b4d2a', axis='z', seg=6)
    B('arm_r', (.2, .22, .34), (.46, .56, .62), '#9aa0a8', bev=.03)
    done('smith', L6)


def anvil():
    B('m', (.8, .5, .6), (0, .25, 0), '#7b4d2a', bev=.05)
    B('m', (.35, .25, .35), (0, .6, 0), '#565c68')
    B('m', (.9, .24, .42), (0, .82, 0), '#6b7280', bev=.03)
    K('m', .16, .45, (.62, .84, 0), '#6b7280', rot=(0, 0, -90), seg=7)
    B('m', (.5, .05, .1), (-.05, .97, 0), '#ff8a3d', 1)


def keeper():  # hub keeper / quest giver
    V('body', [(0, 0), (.5, 0), (.44, .5), (.3, 1.0), (0, 1.1)], (0, 0, 0), '#6d5a8c', seg=12)
    T('body', .47, .04, (0, .08, 0), '#f3e6c8')
    S('head', .46, (0, 1.32, 0), '#d99f78', seg=12)
    K('head', .22, .5, (0, 1.05, .14), '#efe9dc', rot=(168, 0, 0), seg=8)
    S('head', (.52, .3, .5), (0, 1.48, -.04), '#efe9dc', seg=10)
    for s in (-1, 1):
        S('head', .06, (s * .1, 1.35, .21), '#20242e', seg=6)
    C('arm_l', .11, .5, (-.36, .78, .1), '#6d5a8c', r2=.08, rot=(-25, 0, 0), seg=8)
    C('arm_r', .11, .5, (.36, .78, .1), '#6d5a8c', r2=.08, rot=(-25, 0, 0), seg=8)
    B('arm_r', (.36, .06, .26), (.28, .62, .34), '#b2402c')
    B('arm_r', (.33, .05, .23), (.28, .655, .34), '#f3e6c8')
    done('keeper', L6)


def merchant():
    V('body', [(0, 0), (.42, 0), (.52, .4), (.4, .9), (0, 1.1)], (0, 0, 0), '#2f7d6d', seg=12)
    S('body', (1.0, 1.0, .7), (0, 1.0, -.55), '#b7793f', seg=10)
    B('body', (.7, .1, .1), (0, 1.55, -.5), '#7b4d2a')
    S('body', .22, (.42, 1.4, -.45), '#ffcf5a', .8, seg=8)
    S('head', .46, (0, 1.25, .05), '#c98b62', seg=12)
    V('head', [(0, 1.36), (.42, 1.34), (.44, 1.38), (.24, 1.44), (.2, 1.62), (0, 1.66)], (0, 0, .05), '#e2a63b', seg=10)
    S('head', .06, (-.1, 1.27, .27), '#20242e', seg=6)
    S('head', .06, (.1, 1.27, .27), '#20242e', seg=6)
    C('arm_l', .1, .46, (-.42, .75, .05), '#2f7d6d', r2=.08, seg=8)
    C('arm_r', .1, .46, (.42, .75, .05), '#2f7d6d', r2=.08, seg=8)
    done('merchant', L6)


# ---------------------------------------------------------------- monsters
def slime():
    V('body', [(0, 0), (.55, 0), (.62, .18), (.52, .55), (.28, .78), (0, .84)], (0, 0, 0), '#6fcf4b', .1, seg=14)
    S('body', (.5, .2, .5), (0, .8, 0), '#3f8f3a', seg=9)
    for a in range(5):
        t = a * 1.256
        K('body', .09, .26, (math.cos(t) * .2, .92, math.sin(t) * .2), '#2f7432', rot=(math.sin(t) * 40, 0, -math.cos(t) * 40), seg=5)
    S('body', .14, (.02, 1.0, 0), '#ff8fb1', seg=7)
    eyes('body', .2, .45, .5, .17, '#ffffff', .2, '#1b2a1c')
    S('body', (.22, .07, .1), (0, .28, .58), '#2f6b2c', seg=7)
    done('slime')


def boar():
    c, d = '#8a5a3b', '#5d3a28'
    S('body', (.95, .95, 1.5), (0, .8, -.05), c, seg=12)
    S('body', (.6, .5, 1.1), (0, 1.12, -.1), '#4f7d3a', seg=9)
    for i in range(5):
        K('body', .1, .42, ((-1) ** i * .1, 1.42, -.55 + i * .25), '#355c2b', rot=(-25, 0, 0), seg=5)
    S('head', (.7, .66, .7), (0, .85, .8), c, seg=10)
    C('head', .2, .3, (0, .72, 1.18), '#c98a6a', axis='z', seg=9)
    for s in (-1, 1):
        K('head', .07, .42, (s * .27, .82, 1.15), '#f5ead0', rot=(35, 0, -s * 25), seg=6)
        K('head', .12, .3, (s * .28, 1.2, .66), d, rot=(-15, 0, -s * 25), seg=5)
        S('head', .1, (s * .22, .98, 1.08), '#ffd34d', .9, seg=6)
    p = {'head': (0, .85, .45)}
    for g, x, z in (('leg_l', -.28, .4), ('leg_r', .28, .4), ('leg_bl', -.28, -.5), ('leg_br', .28, -.5)):
        C(g, .14, .5, (x, .25, z), d, r2=.17, seg=8)
        p[g] = (x, .5, z)
    done('boar', p)


def spore():
    V('body', [(0, 0), (.34, 0), (.26, .3), (.3, .75), (0, .8)], (0, 0, 0), '#f0dfc0', seg=10)
    eyes('body', .13, .5, .25, .13, '#ffffff', .2, '#3a1d3f')
    S('body', (.16, .07, .08), (0, .34, .28), '#7c3a56', seg=6)
    V('head', [(0, .72), (.72, .66), (.78, .78), (.62, 1.08), (.3, 1.3), (0, 1.36)], (0, 0, 0), '#d8436b', seg=14)
    for i in range(7):
        t = i * .9
        r = .3 + .22 * (i % 2)
        S('head', .17, (math.cos(t) * r, 1.3 - r * .42, math.sin(t) * r), '#ffe9ad', .5, seg=7)
    done('spore', {'head': (0, .75, 0)})


def wolf():
    c, d, w = '#8fb4cf', '#5b7f9f', '#e9f6ff'
    S('body', (.55, .62, 1.3), (0, .82, -.05), c, seg=11)
    S('body', (.66, .7, .6), (0, .92, .36), w, seg=10)
    for i in range(4):
        Q('body', .08, .4, (0, 1.2, .3 - i * .25), '#a8f0ff', .6, rot=None)
    S('head', (.46, .44, .5), (0, 1.12, .78), c, seg=10)
    V('head', [(0, 0), (.09, 0), (.16, .34), (0, .34)], (0, 1.04, 1.22), w, rot=(-90, 0, 0), seg=8)
    S('head', .09, (0, 1.08, 1.24), '#26323f', seg=6)
    for s in (-1, 1):
        K('head', .1, .3, (s * .15, 1.4, .7), d, seg=5)
        S('head', .085, (s * .13, 1.2, .99), '#7ff4ff', 1, seg=6)
    K('tail', .16, .75, (0, .95, -.95), w, rot=(-115, 0, 0), seg=8)
    p = {'head': (0, 1.0, .55), 'tail': (0, .92, -.6)}
    for g, x, z in (('leg_l', -.2, .36), ('leg_r', .2, .36), ('leg_bl', -.2, -.45), ('leg_br', .2, -.45)):
        C(g, .08, .62, (x, .31, z), d, r2=.12, seg=7)
        p[g] = (x, .6, z)
    done('wolf', p)


def golem(name, c, d, glow, moss):
    S('body', (1.35, 1.2, 1.0), (0, 1.35, 0), c, seg=8)
    S('body', (.9, .7, .8), (0, .8, 0), d, seg=7)
    Q('body', .16, .5, (0, 1.3, .47), glow, 1)
    S('body', (.9, .35, .8), (0, 1.88, -.1), moss, seg=8)
    B('head', (.5, .42, .5), (0, 2.02, .22), d, bev=.08)
    eyes('head', .12, 2.04, .47, .1, glow, 1)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        S(g, .55, (s * .86, 1.65, 0), d, seg=7)
        C(g, .2, .7, (s * .95, 1.2, .05), c, r2=.17, seg=7)
        S(g, (.6, .62, .6), (s * .98, .72, .1), c, seg=7)
        Q(g, .1, .35, (s * .98, 1.9, -.05), glow, .7)
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .3, .55, (s * .35, .28, 0), d, r2=.24, seg=7)
    done(name, {'head': (0, 1.85, .1), 'arm_l': (-.8, 1.7, 0), 'arm_r': (.8, 1.7, 0), 'leg_l': (-.35, .55, 0), 'leg_r': (.35, .55, 0)})


def shardling():
    Q('body', .34, 1.3, (0, 1.1, 0), '#9fe8ff', .45)
    S('body', .3, (0, 1.32, .2), '#ffffff', .6, seg=9)
    S('body', .16, (0, 1.32, .33), '#234a6d', seg=7)
    for i in range(5):
        t = i * 1.2566
        Q('ring', .11, .5, (math.cos(t) * .75, 1.2, math.sin(t) * .75), '#d5f7ff', .5)
    done('shardling', {'ring': (0, 1.2, 0)})


def toad():
    c, b = '#7f9a3c', '#d9d08a'
    S('body', (1.15, .85, 1.15), (0, .55, -.05), c, seg=12)
    S('body', (.9, .6, .9), (0, .42, .18), b, seg=10)
    for x, y, z in ((.3, .92, -.2), (-.25, .96, -.3), (.05, .98, -.05), (-.38, .8, .05), (.42, .75, .1)):
        S('body', .17, (x, y, z), '#b65b8e', .3, seg=6)
    S('head', (.95, .5, .6), (0, .78, .42), c, seg=11)
    B('head', (.7, .04, .1), (0, .7, .7), '#4b5a22')
    for s in (-1, 1):
        S('head', .3, (s * .28, 1.03, .42), c, seg=8)
        S('head', .2, (s * .28, 1.06, .52), '#ffb03a', .7, seg=8)
        S('head', (.05, .15, .06), (s * .28, 1.06, .62), '#1d1a10', seg=6)
    p = {'head': (0, .7, .2)}
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        S(g, (.35, .5, .7), (s * .58, .32, -.25), '#647c2c', seg=8)
        S(g, (.35, .12, .5), (s * .62, .06, .2), '#647c2c', seg=7)
        p[g] = (s * .5, .4, -.2)
    done('toad', p)


def wisp():
    S('body', .42, (0, 1.2, 0), '#d6ffd0', 1, seg=10)
    V('body', [(0, .55), (.16, .85), (.36, 1.15), (.3, 1.5), (0, 1.95)], (0, 0, 0), '#53d6a0', .55, seg=9)
    eyes('body', .12, 1.25, .33, .11, '#12382c', 0)
    for i in range(4):
        t = i * 1.57
        K('ring', .09, .4, (math.cos(t) * .55, 1.2, math.sin(t) * .55), '#8cf7c8', .7, rot=(180, 0, 0), seg=5)
    done('wisp', {'ring': (0, 1.2, 0)})


def hexer():
    V('body', [(0, .1), (.5, .1), (.4, .6), (.25, 1.05), (0, 1.15)], (0, 0, 0), '#4d3b5f', seg=10)
    for i in range(6):
        t = i * 1.047
        K('body', .1, .3, (math.cos(t) * .42, .08, math.sin(t) * .42), '#3a2b49', rot=(180, 0, 0), seg=5)
    T('body', .3, .06, (0, .95, 0), '#8e7a3a')
    S('head', (.44, .5, .46), (0, 1.38, .02), '#e8dfc6', seg=9)
    V('head', [(0, 0), (.05, 0), (.14, .42), (0, .42)], (0, 1.3, .6), '#cdbf94', rot=(-80, 0, 0), seg=7)
    eyes('head', .11, 1.45, .2, .12, '#c06bff', 1)
    for s in (-1, 1):
        for k in range(2):
            K('head', .05, .5, (s * (.2 + .12 * k), 1.75 - .08 * k, -.02), '#6b4a2f', rot=(0, 0, -s * (25 + 30 * k)), seg=5)
    C('arm_l', .1, .5, (-.35, .8, .05), '#4d3b5f', r2=.06, seg=7)
    C('arm_r', .1, .5, (.35, .8, .05), '#4d3b5f', r2=.06, seg=7)
    C('arm_r', .035, 1.7, (.42, .85, .2), '#6b4a2f', seg=5)
    S('arm_r', .24, (.42, 1.75, .2), '#c06bff', 1, seg=8)
    done('hexer', L6)


def scarab():
    c = '#2f6fa8'
    S('body', (.95, .62, 1.2), (0, .42, -.1), c, seg=11)
    B('body', (.03, .3, 1.0), (0, .62, -.12), '#173c5e')
    S('body', (.75, .25, .6), (0, .66, -.15), '#4fb3d9', .15, seg=9)
    S('head', (.6, .42, .45), (0, .38, .55), '#d9a13b', seg=9)
    for s in (-1, 1):
        K('head', .07, .5, (s * .17, .42, .9), '#f2d28a', rot=(75, 0, s * 14), seg=5)
        S('head', .1, (s * .17, .52, .7), '#ff6a3d', 1, seg=6)
    p = {'head': (0, .4, .35)}
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        for z in (-.45, -.05, .3):
            C(g, .045, .55, (s * .58, .2, z), '#173c5e', rot=(0, 0, s * 50), seg=5)
        p[g] = (s * .35, .35, 0)
    done('scarab', p)


def djinn():
    V('tail', [(0, 0), (.08, .1), (.2, .4), (.3, .75), (.34, .95), (0, 1.0)], (0, 0, 0), '#f0c777', .15, seg=9)
    S('body', (.85, .75, .55), (0, 1.35, 0), '#c5643b', seg=10)
    T('body', .33, .06, (0, 1.02, 0), '#ffd166', .3)
    S('head', .46, (0, 1.88, .03), '#c5643b', seg=10)
    V('head', [(0, 1.98), (.3, 1.96), (.32, 2.1), (.2, 2.28), (0, 2.34)], (0, 0, 0), '#f3ead2', seg=10)
    Q('head', .07, .2, (0, 2.14, .29), '#ff5d5d', 1)
    eyes('head', .1, 1.9, .23, .1, '#ffe27a', 1)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        S(g, .32, (s * .5, 1.55, 0), '#c5643b', seg=8)
        C(g, .11, .5, (s * .56, 1.22, .08), '#c5643b', seg=8)
        T(g, .12, .035, (s * .56, 1.04, .08), '#ffd166', .3, seg=9)
        S(g, .2, (s * .56, .94, .08), '#c5643b', seg=7)
    done('djinn', {'head': (0, 1.65, 0), 'arm_l': (-.5, 1.55, 0), 'arm_r': (.5, 1.55, 0), 'tail': (0, .95, 0)})


def archer():
    b = '#eadfc4'
    C('body', .07, .55, (0, .82, 0), b, seg=6)
    for y, r in ((.88, .2), (1.0, .22), (1.12, .21)):
        T('body', r, .035, (0, y, 0), b, seg=9)
    S('body', (.36, .2, .26), (0, .56, 0), b, seg=7)
    B('body', (.5, .5, .06), (0, .85, -.2), '#b9472f', bev=.02)
    S('head', (.42, .42, .42), (0, 1.42, .02), b, seg=9)
    B('head', (.24, .12, .2), (0, 1.24, .1), b)
    eyes('head', .09, 1.42, .2, .12, '#ff8a3d', 1)
    T('head', .22, .05, (0, 1.52, 0), '#b9472f', seg=10)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        C(g, .05, .55, (s * .3, .95, .1), b, seg=6, rot=(-40, 0, 0))
        S(g, .13, (s * .3, .75, .3), b, seg=6)
    p = sweep(_name('arm_l'), circle2d(.03, 5), [(-.3, .15, .3), (-.3, .45, .55), (-.3, .8, .62), (-.3, 1.15, .55), (-.3, 1.45, .3)], mat='#7b4d2a')
    cur.append((p, 'arm_l', '#7b4d2a', 0))
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .055, .5, (s * .12, .27, 0), b, seg=6)
        S(g, (.14, .1, .26), (s * .12, .05, .05), b, seg=6)
    done('archer', L6)


def shade():
    V('body', [(0, .15), (.42, .2), (.38, .6), (.3, 1.1), (.34, 1.35), (.2, 1.6), (0, 1.68)], (0, 0, 0), '#2a2140', .05, seg=9)
    for i in range(7):
        t = i * .9
        K('body', .12, .5, (math.cos(t) * .32, .1, math.sin(t) * .32), '#1b152c', rot=(180, 0, 0), seg=5)
    S('body', (.34, .4, .1), (0, 1.36, .27), '#0c0914', seg=8)
    eyes('body', .09, 1.4, .33, .1, '#ff4f87', 1)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        C(g, .06, .6, (s * .42, 1.05, .15), '#2a2140', r2=.1, rot=(-35, 0, 0), seg=6)
        for k in (-1, 0, 1):
            K(g, .035, .32, (s * .42 + k * .07, .74, .42), '#ff4f87', .6, rot=(150, 0, 0), seg=4)
    done('shade', {'arm_l': (-.38, 1.25, 0), 'arm_r': (.38, 1.25, 0)})


def bat():
    S('body', (.42, .42, .42), (0, 1.3, 0), '#5a3a6e', seg=9)
    eyes('body', .1, 1.34, .18, .12, '#ffe14d', 1)
    for s in (-1, 1):
        K('body', .09, .26, (s * .13, 1.56, 0), '#402750', seg=5)
        K('body', .03, .12, (s * .06, 1.17, .18), '#ffffff', rot=(180, 0, 0), seg=4)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        for k in range(3):
            B(g, (.32, .03, .5 - k * .12), (s * (.32 + k * .27), 1.35 + .05 * k, -.06 * k), '#7d4c96', rot=(0, 0, s * (12 - k * 10)))
    done('bat', {'arm_l': (-.17, 1.35, 0), 'arm_r': (.17, 1.35, 0)})


def treant():
    b, d, lf = '#5b4636', '#3d2f26', '#7a3f73'
    V('body', [(0, .5), (.42, .5), (.5, .9), (.38, 1.5), (.5, 2.0), (0, 2.1)], (0, 0, 0), b, seg=8)
    S('head', (1.7, 1.1, 1.5), (0, 2.6, -.1), lf, seg=9)
    S('head', (1.0, .8, .9), (.5, 2.95, .1), '#94508a', seg=8)
    S('head', (.9, .8, .9), (-.55, 2.9, 0), '#643061', seg=8)
    eyes('body', .17, 1.65, .4, .16, '#ffb347', 1)
    B('body', (.34, .1, .12), (0, 1.32, .38), '#1f1712')
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        C(g, .13, 1.0, (s * .7, 1.4, .1), b, r2=.17, rot=(0, 0, s * 25), seg=6)
        for k in (-1, 0, 1):
            K(g, .06, .45, (s * .92 + k * .1, .82, .12), d, rot=(180, 0, k * 18), seg=5)
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .26, .65, (s * .26, .32, 0), d, r2=.18, seg=7)
    done('treant', {'head': (0, 2.1, 0), 'arm_l': (-.45, 1.8, 0), 'arm_r': (.45, 1.8, 0), 'leg_l': (-.26, .6, 0), 'leg_r': (.26, .6, 0)})


def imp():
    c = '#ffc93c'
    S('body', (.6, .7, .5), (0, .65, 0), c, .25, seg=10)
    S('body', .8, (0, 1.05, -.42), '#a3603a', seg=9)
    S('head', .52, (0, 1.2, .1), c, .25, seg=10)
    eyes('head', .12, 1.24, .32, .14, '#ffffff', .4, '#20242e')
    for s in (-1, 1):
        K('head', .1, .42, (s * .34, 1.3, .05), '#e09a1f', rot=(0, 0, -s * 75), seg=5)
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .09, .35, (s * .14, .18, 0), '#e09a1f', seg=6)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        C(g, .07, .4, (s * .33, .8, .05), '#e09a1f', seg=6, rot=(-60, 0, 0))
    done('imp', L6)


# ---------------------------------------------------------------- bosses
def bramblemaw():
    c, d, g2 = '#3f6f35', '#28492a', '#d8436b'
    S('body', (2.6, 2.2, 3.4), (0, 1.9, -.4), c, seg=13)
    for i in range(14):
        t = i * 2.4
        z = -1.7 + i * .2
        K('body', .16, .9, (math.cos(t) * .9, 2.5 + .35 * abs(math.sin(t)), z), '#7b4d2a', rot=(-20, 0, -math.cos(t) * 45), seg=5)
    for x, z in ((.6, -.9), (-.7, -.3), (.2, -1.5)):
        S('body', .7, (x, 2.85, z), g2, .15, seg=8)
        S('body', .25, (x, 3.2, z), '#ffe27a', .6, seg=6)
    V('head', [(0, 0), (.7, .1), (1.05, .7), (.9, 1.3), (0, 1.5)], (0, 1.9, .9), g2, rot=(60, 0, 0), seg=10)
    S('head', (1.3, .8, 1.1), (0, 1.75, 1.85), '#5a1230', seg=10)
    for i in range(9):
        t = -1.3 + i * .325
        K('head', .1, .5, (math.sin(t) * .68, 2.2, 1.75 + math.cos(t) * .55), '#fff3d6', rot=(180, 0, 0), seg=5)
        K('jaw', .1, .42, (math.sin(t) * .62, 1.42, 1.65 + math.cos(t) * .6), '#fff3d6', seg=5)
    S('jaw', (1.5, .55, 1.6), (0, 1.15, 1.6), c, seg=10)
    eyes('head', .55, 2.75, 1.6, .28, '#ffe14d', 1)
    p = {'head': (0, 1.9, .9), 'jaw': (0, 1.3, .9)}
    for g, x, z in (('leg_l', -.95, .6), ('leg_r', .95, .6), ('leg_bl', -.95, -1.3), ('leg_br', .95, -1.3)):
        C(g, .34, 1.2, (x, .6, z), d, r2=.42, seg=8)
        p[g] = (x, 1.2, z)
    done('bramblemaw', p)


def mother_mire():
    c, b = '#4f7a55', '#cfd79a'
    S('body', (3.6, 2.5, 3.4), (0, 1.5, -.2), c, seg=14)
    S('body', (2.9, 1.9, 2.8), (0, 1.2, .4), b, seg=12)
    for i in range(12):
        t = i * 2.4
        S('body', .35 + .1 * (i % 3), (math.cos(t) * 1.15, 2.35 - .3 * abs(math.cos(t)), -.5 + math.sin(t) * .95), '#c25fa5', .4, seg=7)
    S('head', (2.7, 1.3, 1.7), (0, 2.2, 1.1), c, seg=12)
    B('head', (2.0, .08, .2), (0, 2.0, 1.88), '#2d4a33')
    for s in (-1, 1):
        S('head', .85, (s * .8, 2.95, 1.05), c, seg=9)
        S('head', .58, (s * .8, 3.02, 1.35), '#ffb03a', .8, seg=9)
        S('head', (.12, .45, .15), (s * .8, 3.02, 1.62), '#1d1a10', seg=6)
    T('head', .55, .1, (0, 3.0, .7), '#ffd166', .4)
    for i in range(7):
        t = i * .8976
        K('head', .13, .55, (math.cos(t) * .55, 3.3, .7 + math.sin(t) * .55), '#ffd166', .4, seg=5)
    p = {'head': (0, 2.0, .6)}
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        S(g, (1.1, 1.4, 2.0), (s * 1.75, .8, -.6), '#3c6044', seg=9)
        S(g, (1.0, .35, 1.4), (s * 1.9, .17, .6), '#3c6044', seg=8)
        p[g] = (s * 1.6, 1.1, -.5)
    done('mother_mire', p)


def rimewyrm():
    c, w, i2 = '#5f9fd0', '#eafaff', '#9ff0ff'
    S('body', (1.5, 1.4, 1.7), (0, 1.0, 0), c, seg=11)
    S('body', (1.1, 1.0, 1.4), (0, .75, .1), w, seg=9)
    Q('body', .22, 1.2, (0, 1.75, -.1), i2, .7)
    for s in (-1, 1):
        Q('body', .16, .8, (s * .5, 1.55, -.1), i2, .6)
    done('wyrm_seg')
    S('head', (1.7, 1.3, 1.9), (0, 1.2, 0), c, seg=12)
    S('head', (1.2, .8, 1.3), (0, 1.05, 1.0), c, seg=10)
    S('jaw', (1.05, .4, 1.4), (0, .6, .9), w, seg=9)
    for i in range(7):
        t = -1.2 + i * .4
        K('head', .09, .4, (math.sin(t) * .5, .72, 1.0 + math.cos(t) * .55), '#ffffff', rot=(180, 0, 0), seg=5)
    eyes('head', .55, 1.5, .75, .28, '#fff27a', 1, '#1b2b45')
    for s in (-1, 1):
        for k in range(3):
            K('head', .16, 1.3 - k * .25, (s * (.4 + k * .22), 1.9 - k * .25, -.55), i2, .6, rot=(-55, 0, -s * (12 + 22 * k)), seg=5)
        S('head', .16, (s * .22, 1.32, 1.6), '#234a6d', seg=6)
    done('wyrm_head', {'jaw': (0, .8, .3)})


def sun_colossus():
    c, d, gl = '#d99a3a', '#a7602c', '#ff7a2f'
    S('body', (2.6, 2.4, 1.8), (0, 3.0, 0), c, seg=11)
    S('body', (1.9, 1.3, 1.5), (0, 1.9, 0), d, seg=9)
    T('body', .75, .13, (0, 3.05, .85), '#ffe08a', .5, axis='z')
    S('body', (1.1, 1.1, .5), (0, 3.05, .8), gl, 1, seg=11)
    S('head', (1.0, 1.0, 1.0), (0, 4.5, .15), d, seg=9)
    B('head', (1.1, .22, .3), (0, 4.62, .58), '#ffe08a', .3, bev=.05)
    eyes('head', .24, 4.42, .6, .18, gl, 1)
    for i in range(9):
        t = -1.35 + i * .3375
        K('head', .12, 1.0, (math.sin(t) * .95, 4.6 + math.cos(t) * .95, -.1), '#ffe08a', .5, rot=(0, 0, -math.degrees(t)), seg=5)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        S(g, 1.2, (s * 1.65, 3.7, 0), d, seg=9)
        C(g, .42, 1.5, (s * 1.85, 2.7, .1), c, r2=.36, seg=8)
        T(g, .46, .1, (s * 1.85, 2.2, .1), '#ffe08a', .4, seg=11)
        S(g, (1.2, 1.25, 1.2), (s * 1.9, 1.6, .2), d, seg=8)
    for g, s in (('leg_l', -1), ('leg_r', 1)):
        C(g, .58, 1.4, (s * .7, .7, 0), c, r2=.45, seg=8)
    done('colossus', {'head': (0, 4.0, 0), 'arm_l': (-1.5, 3.8, 0), 'arm_r': (1.5, 3.8, 0), 'leg_l': (-.7, 1.4, 0), 'leg_r': (.7, 1.4, 0)})


def hollow_king():
    c, b, gl = '#33284d', '#d9cfe0', '#b46bff'
    V('body', [(0, .3), (1.1, .4), (.95, 1.3), (.65, 2.4), (.8, 2.9), (0, 3.2)], (0, 0, 0), c, seg=11)
    for i in range(9):
        t = i * .698
        K('body', .3, 1.1, (math.cos(t) * .85, .3, math.sin(t) * .85), '#241b38', rot=(180, 0, 0), seg=5)
    Q('body', .28, .9, (0, 2.2, .72), gl, 1)
    V('body', [(0, 2.7), (1.15, 2.75), (1.2, 2.95), (.5, 3.3), (0, 3.3)], (0, 0, 0), '#5b3f7d', seg=10)
    S('head', (.75, .8, 1.0), (0, 3.7, .2), b, seg=10)
    V('head', [(0, 0), (.16, .02), (.3, .7), (0, .7)], (0, 3.45, 1.15), b, rot=(-75, 0, 0), seg=8)
    eyes('head', .24, 3.8, .58, .2, gl, 1)
    for s in (-1, 1):
        for k, (x, y, ang, ln) in enumerate(((.35, 4.4, 30, 1.1), (.75, 5.0, 55, .9), (.55, 5.1, 8, .9), (1.05, 4.75, 85, .7))):
            C('head', .07, ln, (s * x, y, 0), '#a894b8', r2=.03, rot=(0, 0, -s * ang), seg=5)
    for g, s in (('arm_l', -1), ('arm_r', 1)):
        C(g, .2, 1.6, (s * 1.15, 2.2, .2), c, r2=.28, rot=(-20, 0, s * 12), seg=7)
        for k in (-1, 0, 1):
            K(g, .08, .8, (s * 1.28 + k * .16, 1.2, .5), gl, .8, rot=(165, 0, k * 12), seg=5)
    done('hollow_king', {'head': (0, 3.3, 0), 'arm_l': (-1.0, 2.9, 0), 'arm_r': (1.0, 2.9, 0)})


def unspoken():
    S('body', 2.4, (0, 3.2, 0), '#1a1730', .1, seg=14)
    S('body', (1.9, 1.9, 1.0), (0, 3.2, .85), '#f6f0ff', .5, seg=13)
    S('eye', .95, (0, 3.2, 1.25), '#ff3f7f', 1, seg=11)
    S('eye', (.3, .62, .3), (0, 3.2, 1.66), '#0a0614', seg=8)
    T('ring', 2.1, .1, (0, 3.2, 0), '#ffd166', .8, seg=22)
    T('ring2', 2.6, .08, (0, 3.2, 0), '#7ff4ff', .8, rot=(62, 0, 20), seg=24)
    for i in range(8):
        t = i * .7854
        Q('ring', .17, .8, (math.cos(t) * 2.1, 3.2, math.sin(t) * 2.1), '#b46bff', 1)
    for i in range(10):
        t = i * .628
        K('body', .22, 1.8, (math.cos(t) * .7, 1.5, math.sin(t) * .7), '#1a1730', rot=(180, 0, 0), seg=6)
    for i in range(12):
        t = i * .5236
        K('body', .14, .8, (math.cos(t) * 1.25, 3.2 + math.sin(t) * 1.25, -.2), '#3a2f63', rot=(0, 0, math.degrees(t) - 90), seg=5)
    done('unspoken', {'eye': (0, 3.2, 0), 'ring': (0, 3.2, 0), 'ring2': (0, 3.2, 0)})


# ---------------------------------------------------------------- props
def prop(name, fn):
    fn()
    done(name)


def oak():
    V('m', [(0, 0), (.42, 0), (.24, .5), (.2, 1.9), (0, 2.0)], (0, 0, 0), '#7a5236', seg=7)
    S('m', (2.7, 1.9, 2.6), (0, 3.0, 0), '#5fae3f', seg=8)
    S('m', (1.7, 1.4, 1.6), (.75, 3.7, .2), '#7cc84c', seg=7)
    S('m', (1.6, 1.3, 1.7), (-.7, 3.55, -.3), '#4c9638', seg=7)


def birch():
    C('m', .16, 2.8, (0, 1.4, 0), '#efe8da', r2=.1, seg=6)
    for y in (.7, 1.3, 1.9):
        B('m', (.2, .07, .26), (.02, y, 0), '#4a4038')
    S('m', (1.7, 2.3, 1.7), (0, 3.5, 0), '#f2b33d', seg=8)
    S('m', (1.1, 1.3, 1.1), (.45, 4.2, .1), '#ffcc57', seg=7)


def pine():
    C('m', .2, 1.0, (0, .5, 0), '#5d4433', seg=6)
    for y, r, h, c in ((1.5, 1.35, 1.7, '#2f6d63'), (2.5, 1.05, 1.5, '#37806f'), (3.4, .7, 1.4, '#459480')):
        K('m', r, h, (0, y, 0), c, seg=7)
    for y, r in ((1.95, .78), (2.95, .6), (3.8, .36)):
        K('m', r, .62, (0, y, 0), '#f4fcff', seg=7)


def willow():
    V('m', [(0, 0), (.5, 0), (.25, .5), (.3, 2.0), (0, 2.2)], (0, 0, 0), '#55513a', seg=7)
    S('m', (3.0, 1.6, 3.0), (0, 2.9, 0), '#6f8f3e', seg=8)
    for i in range(7):
        t = i * .8976
        K('m', .42, 1.7, (math.cos(t) * 1.25, 2.1, math.sin(t) * 1.25), '#5c7d38', rot=(180, 0, 0), seg=5)


def gloomtree():
    V('m', [(0, 0), (.5, 0), (.22, .6), (.16, 2.3), (0, 2.6)], (0, 0, 0), '#3b3048', seg=6)
    for s, a, y in ((1, 45, 2.4), (-1, 55, 2.0), (1, 20, 3.0)):
        C('m', .1, 1.4, (s * .45, y, 0), '#3b3048', r2=.03, rot=(0, 0, -s * a), seg=5)
    S('m', (1.8, 1.0, 1.7), (.7, 3.3, 0), '#7b3d86', seg=7)
    S('m', (1.6, .9, 1.5), (-.8, 2.8, .1), '#5f3376', seg=7)
    S('m', (1.3, .9, 1.2), (.1, 3.8, -.1), '#9a4f9c', seg=7)


def cactus():
    V('m', [(0, 0), (.32, 0), (.36, 1.2), (.3, 2.1), (0, 2.4)], (0, 0, 0), '#4e9a58', seg=8)
    for s, y in ((1, 1.1), (-1, .8)):
        C('m', .17, .6, (s * .52, y, 0), '#4e9a58', axis='x', seg=7)
        V('m', [(0, 0), (.19, 0), (.19, .7), (0, .95)], (s * .78, y - .1, 0), '#5cae66', seg=7)
    S('m', .3, (0, 2.42, 0), '#ff7fa8', seg=6)


def palm():
    p = sweep(_name('m'), circle2d(.16, 6), [(0, 0, 0), (.15, 1.2, 0), (.45, 2.3, 0), (.95, 3.3, 0)], mat='#a87b4c')
    cur.append((p, 'm', '#a87b4c', 0))
    for i in range(7):
        t = i * .8976
        B('m', (1.6, .05, .42), (.95 + math.cos(t) * .8, 3.2, math.sin(t) * .8), '#6fae45' if i % 2 else '#5a9a3c', rot=(0, -math.degrees(t), 0)).rotate(z=0)
    S('m', .3, (.95, 3.1, .15), '#7b4d2a', seg=6)


def rock(c, c2):
    def f():
        S('m', (1.7, 1.2, 1.4), (0, .42, 0), c, seg=6, rot=(10, 20, 8))
        S('m', (.9, .8, .9), (.8, .26, .35), c2, seg=5, rot=(0, 40, 15))
    return f


def crystal(c):
    def f():
        for x, z, h, r, a in ((0, 0, 2.0, .3, 0), (.45, .1, 1.2, .2, -22), (-.4, .15, 1.0, .19, 24), (.05, -.4, 1.1, .18, 0)):
            K('m', r, h, (x, h * .5, z), c, .5, rot=(0, 0, a), seg=5)
    return f


def shroom():
    V('m', [(0, 0), (.3, 0), (.2, 1.4), (0, 1.5)], (0, 0, 0), '#d8cbe0', seg=7)
    V('m', [(0, 1.3), (1.0, 1.2), (1.05, 1.4), (.6, 1.9), (0, 2.1)], (0, 0, 0), '#3fb7a5', .35, seg=10)
    V('m', [(0, 0), (.13, 0), (.1, .5), (0, .55)], (.75, 0, .4), '#d8cbe0', seg=6)
    V('m', [(0, .45), (.4, .42), (.25, .72), (0, .8)], (.75, 0, .4), '#58d9c0', .4, seg=8)


def bush():
    S('m', (1.3, .95, 1.2), (0, .42, 0), '#4f9a3c', seg=7)
    S('m', (.8, .7, .8), (.55, .34, .2), '#68b348', seg=6)
    for x, y, z in ((.2, .85, .3), (-.35, .65, .4), (.7, .6, .45), (0, .6, .6)):
        S('m', .15, (x, y, z), '#ff6f91', .2, seg=5)


def flower():
    for x, z, c in ((0, 0, '#ff8fb1'), (.35, .2, '#ffe27a'), (-.25, .3, '#ffffff')):
        C('m', .025, .42, (x, .21, z), '#4f9a3c', seg=4)
        S('m', (.24, .1, .24), (x, .44, z), c, .15, seg=6)
        S('m', .09, (x, .49, z), '#ffb43a', .3, seg=5)


def reeds():
    for i in range(6):
        t = i * 1.05
        x, z = math.cos(t) * .3, math.sin(t) * .25
        h = 1.1 + .3 * (i % 3)
        C('m', .03, h, (x, h / 2, z), '#8a9a4a', seg=4, rot=(0, 0, 6 * (i % 3 - 1)))
        if i % 2 == 0:
            C('m', .07, .32, (x, h, z), '#7b4d2a', seg=6)


def bones():
    for i in range(4):
        p = sweep(_name('m'), circle2d(.07, 5), [(-.7, 0, i * .5 - .8), (-.75, .8, i * .5 - .8), (-.3, 1.35, i * .5 - .8), (0, 1.4, i * .5 - .8)], mat='#eadfc4')
        cur.append((p, 'm', '#eadfc4', 0))
        q = sweep(_name('m'), circle2d(.07, 5), [(.7, 0, i * .5 - .8), (.75, .8, i * .5 - .8), (.3, 1.35, i * .5 - .8), (0, 1.4, i * .5 - .8)], mat='#eadfc4')
        cur.append((q, 'm', '#eadfc4', 0))
    C('m', .1, 2.2, (0, 1.4, 0), '#d9cdae', axis='z', seg=6)


def pillar():
    B('m', (1.0, .3, 1.0), (0, .15, 0), '#9aa0a8', bev=.05)
    C('m', .36, 2.3, (0, 1.45, 0), '#b3b8bd', r2=.31, seg=8)
    B('m', (.9, .25, .9), (.05, 2.65, 0), '#9aa0a8', rot=(4, 14, 5), bev=.05)
    S('m', (.8, .3, .7), (.1, 2.8, 0), '#5f8f45', seg=6)


def house(roof):
    def f():
        B('m', (4.0, 2.4, 3.4), (0, 1.2, 0), '#ead9b8')
        for x in (-1.95, 1.95):
            for z in (-1.65, 1.65):
                B('m', (.25, 2.5, .25), (x, 1.25, z), '#6b4530')
        B('m', (4.15, .22, 3.55), (0, 2.4, 0), '#6b4530')
        p = extrude(_name('m'), [(-2.6, 2.4), (2.6, 2.4), (0, 4.7)], depth=4.2, mat=roof).move(0, 0, -2.1)
        cur.append((p, 'm', roof, 0))
        B('m', (.95, 1.7, .12), (0, .85, 1.72), '#6b4530')
        S('m', .12, (.32, .85, 1.82), '#ffd166', .5, seg=5)
        for s in (-1, 1):
            B('m', (.75, .75, .12), (s * 1.3, 1.4, 1.72), '#ffcf5a', .85)
            B('m', (.95, .12, .3), (s * 1.3, .96, 1.8), '#6b4530')
        B('m', (.6, 1.4, .6), (1.3, 4.1, -.6), '#9b6a55')
    return f


def lantern():
    C('m', .07, 2.3, (0, 1.15, 0), '#5a4331', seg=6)
    B('m', (.7, .08, .08), (.28, 2.25, 0), '#5a4331')
    B('m', (.28, .36, .28), (.55, 1.95, 0), '#ffcf5a', 1, bev=.03)
    K('m', .24, .2, (.55, 2.2, 0), '#5a4331', seg=4)


def shrine():
    C('m', 2.2, .3, (0, .15, 0), '#8b93a6', seg=12)
    C('m', 1.75, .3, (0, .4, 0), '#a5adbd', seg=12)
    B('m', (1.5, 2.9, .45), (0, 1.9, -.7), '#6d7690', bev=.12)
    B('m', (1.1, 2.3, .12), (0, 1.95, -.44), '#2c3350', bev=.04)
    for s in (-1, 1):
        B('m', (.4, 1.5, .4), (s * 1.35, 1.2, .3), '#8b93a6', bev=.06)
        Q('m', .17, .5, (s * 1.35, 2.15, .3), '#8ff2ff', 1)


def waystone():
    C('m', 1.3, .25, (0, .12, 0), '#7f8a94', seg=8)
    K('m', .55, 2.6, (0, 1.5, 0), '#9aa7b3', seg=5)
    T('m', .75, .07, (0, 1.9, 0), '#ffd166', .9, seg=14)
    Q('m', .16, .5, (0, 3.0, 0), '#ffd166', 1)


def chest():
    B('body', (1.2, .6, .8), (0, .35, 0), '#8a5632', bev=.04)
    for x in (-.45, .45):
        B('body', (.12, .64, .84), (x, .35, 0), '#ffc24a', .15)
    C('lid', .4, 1.2, (0, .66, 0), '#a0673b', axis='x', seg=10)
    for x in (-.45, .45):
        C('lid', .43, .12, (x, .66, 0), '#ffc24a', axis='x', seg=10, e=.15)
    B('lid', (.24, .28, .12), (0, .62, .42), '#ffe27a', .5, bev=.03)
    done('chest', {'lid': (0, .66, -.38)})


def runestone():
    B('m', (.95, 2.0, .5), (0, 1.0, 0), '#78818f', bev=.12)
    B('m', (.7, 1.3, .08), (0, 1.15, .24), '#2c3350', bev=.02)
    C('m', .8, .18, (0, .09, 0), '#5f6875', seg=8)


def gate():
    for s in (-1, 1):
        B('m', (.8, .5, .9), (s * 2.0, .25, 0), '#5c5a78', bev=.08)
        C('m', .34, 3.8, (s * 2.0, 2.2, 0), '#7a78a0', r2=.28, seg=8)
        Q('m', .22, .7, (s * 2.0, 4.6, 0), '#b46bff', 1)
    B('m', (4.8, .45, .7), (0, 4.0, 0), '#5c5a78', bev=.08)
    C('m', 3.0, .2, (0, .1, 0), '#6b6990', seg=14)
    done('gate')
    C('m', 1.65, .08, (0, 2.05, 0), '#c08bff', 1, axis='z', seg=18)


def board():
    for s in (-1, 1):
        C('m', .09, 2.2, (s * .85, 1.1, 0), '#6b4530', seg=6)
    B('m', (1.9, 1.2, .12), (0, 1.4, 0), '#a87b4c', bev=.03)
    for x, y, c in ((-.5, 1.6, '#f3e6c8'), (.1, 1.45, '#ffe9ad'), (.6, 1.65, '#f3e6c8'), (-.3, 1.1, '#ffd9b0'), (.45, 1.1, '#f3e6c8')):
        B('m', (.4, .42, .03), (x, y, .08), c)
    p = extrude(_name('m'), [(-1.15, 2.05), (1.15, 2.05), (0, 2.55)], depth=.5, mat='#b9472f').move(0, 0, -.25)
    cur.append((p, 'm', '#b9472f', 0))


def spike():
    K('m', .4, 1.7, (0, .85, 0), '#a98d6b', seg=5)
    K('m', .24, 1.0, (.35, .5, .1), '#8f7557', rot=(0, 0, -16), seg=5)


def meteor():
    S('m', 1.4, (0, 0, 0), '#ff7a2f', .8, seg=7)
    S('m', (1.1, 1.0, 1.2), (.15, .2, .2), '#6b3a2a', seg=6)


def broom():
    C('m', .04, 1.9, (0, 0, .2), '#8a5632', axis='z', seg=6)
    K('m', .22, .75, (0, 0, -.95), '#e2b04a', rot=(90, 0, 0), seg=8)
    T('m', .09, .03, (0, 0, -.62), '#d2472f', axis='z', seg=9)


def tent():
    K('m', 2.0, 2.7, (0, 1.35, 0), '#a8493a', seg=6)
    B('m', (.9, 1.5, .1), (0, .72, 1.28), '#2a1d1c', rot=(-32, 0, 0))
    for i in range(3):
        K('m', .07, .7, (0, 2.8, 0), '#5a4331', rot=(20, i * 120, 0), seg=4)


staves()
for f in (wizard, keeper, smith, merchant, slime, boar, spore, wolf):
    f()
golem('golem', '#a9cbe0', '#7ba0bd', '#7ff4ff', '#f4fcff')
for f in (shardling, toad, wisp, hexer, scarab, djinn, archer, shade, bat, treant, imp,
          bramblemaw, mother_mire, rimewyrm, sun_colossus, hollow_king, unspoken, chest):
    f()
for n, f in (('oak', oak), ('birch', birch), ('pine', pine), ('willow', willow), ('gloomtree', gloomtree), ('cactus', cactus),
             ('palm', palm), ('rock', rock('#98a08f', '#838c7d')), ('redrock', rock('#cf8550', '#b46f43')), ('snowrock', rock('#dbe9f2', '#a9c0d1')),
             ('icecrystal', crystal('#9feaff')), ('gloomcrystal', crystal('#c275ff')), ('shroom', shroom), ('bush', bush), ('flower', flower),
             ('reeds', reeds), ('bones', bones), ('pillar', pillar), ('house', house('#c9543a')), ('house2', house('#3f7a8c')), ('lantern', lantern),
             ('shrine', shrine), ('waystone', waystone), ('runestone', runestone), ('gate_portal', gate), ('board', board), ('spike', spike),
             ('meteor', meteor), ('anvil', anvil), ('broom', broom), ('tent', tent)):
    prop(n, f)

with open(OUT, 'wb') as fh:
    fh.write(struct.pack('<I', len(models)))
    def ps(s):
        b = s.encode()
        fh.write(struct.pack('<I', len(b)) + b)
    for name, gs in models:
        ps(name)
        fh.write(struct.pack('<I', len(gs)))
        for g, pv, rec, idx in gs:
            ps(g)
            fh.write(struct.pack('<fffII', *pv, len(rec), len(idx)))
            fh.write(rec[:, 0:3].astype('<f4').tobytes())
            fh.write(rec[:, 3:6].astype('<f4').tobytes())
            fh.write((rec[:, 6].copy().view(np.uint8).reshape(-1, 4).astype('<f4') / 255).tobytes())
            fh.write(idx.astype('<i4').tobytes())
print('wrote', OUT, os.path.getsize(OUT), 'bytes', len(models), 'models')
