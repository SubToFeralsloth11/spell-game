# Shared kit for the model scripts. Each model is built from named primitives, grouped by limb so the
# game can animate them, then lined up for the sheet. save() writes the baked file.
import gzip, math, os, struct
import numpy as np
from modelz import *

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data')
quality(10)
TAU = math.pi * 2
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


def M(g, shapes, col, k=.1, e=0.0, tris=400):
    """Sculpted body: shapes melted together over k meters. (centre, radii) is an egg, (a, b, ra, rb) a limb."""
    lo, hi = [], []
    for s in shapes:
        if len(s) == 2:
            c, r = np.array(s[0], float), np.array(s[1], float)
            lo.append(c - r), hi.append(c + r)
        else:
            a, b, r = np.array(s[0], float), np.array(s[1], float), max(s[2], s[3])
            lo.append(np.minimum(a, b) - r), hi.append(np.maximum(a, b) + r)
    pad = k * .5 + .03
    lo, hi = np.min(lo, 0) - pad, np.max(hi, 0) + pad

    def f(x, y, z):
        d = None
        for s in shapes:
            q = sd_ellipsoid((x, y, z), s[0], s[1]) if len(s) == 2 else sd_capsule((x, y, z), s[0], s[1], s[2], s[3])
            d = q if d is None else smin(d, q, k)
        return d
    p = sdf(_name(g), f, (tuple(lo), tuple(hi)), voxel=float(max(hi - lo)) / 44, mat=col)
    decimate(p, tris=tris)
    cur.append((p, g, col, e))
    return p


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
    global slot
    piv = piv or {}
    groups = {}
    for p, g, col, e in cur:
        v, f = p.mesh
        pos, nor = shade_normals(np.asarray(v, float), np.asarray(f, int))
        rgba = np.tile(np.array(hexrgb(col) + [int(min(1, e) * 255)], np.uint8), (len(pos), 1))
        groups.setdefault(g, []).append((pos, nor, rgba))
    out = []
    ys = np.concatenate([a[0][:, 1] for lst in groups.values() for a in lst])
    base, tall = ys.min(), max(np.ptp(ys), .01)
    for g, lst in groups.items():
        pos = np.concatenate([a[0] for a in lst])
        nor = np.concatenate([a[1] for a in lst])
        rgba = np.concatenate([a[2] for a in lst])
        # Painted light: darker underneath and toward the feet, in steps so the bake still packs well.
        lit = np.round((.80 + .13 * np.clip(nor[:, 1] * .5 + .5, 0, 1) + .09 * (pos[:, 1] - base) / tall) * 24) / 24
        lit = np.where(rgba[:, 3] > 120, 1.0, lit)[:, None]
        rgba = np.concatenate([np.clip(rgba[:, :3] * lit, 0, 255).astype(np.uint8), rgba[:, 3:]], axis=1)
        pv = np.array(piv.get(g, (0, 0, 0)), np.float32)
        # Godot winds front faces clockwise.
        order = np.arange(len(pos)).reshape(-1, 3)[:, ::-1].reshape(-1)
        pos, nor, rgba = pos[order] - pv, nor[order], rgba[order]
        # Snapped to a grid finer than a pixel ever shows. It halves the download.
        pos, nor = (np.round(pos * 512) / 512).astype(np.float32), (np.round(nor * 32) / 32).astype(np.float32)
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
    cur.clear()


def save(name):
    """data/<name>.bin: raw size, then the gzipped models."""
    out = [struct.pack('<I', len(models))]
    ps = lambda s: out.append(struct.pack('<I', len(s.encode())) + s.encode())
    for n, gs in models:
        ps(n)
        out.append(struct.pack('<I', len(gs)))
        for g, pv, rec, idx in gs:
            ps(g)
            out.append(struct.pack('<fffII', *pv, len(rec), len(idx)))
            out.append(rec[:, 0:3].astype('<f4').tobytes())
            out.append(rec[:, 3:6].astype('<f4').tobytes())
            out.append((rec[:, 6].copy().view(np.uint8).reshape(-1, 4).astype('<f4') / 255).tobytes())
            out.append(idx.astype('<i4').tobytes())
    raw = b''.join(out)
    z = gzip.compress(raw, 9, mtime=0)
    with open(os.path.join(DATA, name + '.bin'), 'wb') as fh:
        fh.write(struct.pack('<I', len(raw)) + z)
    print('wrote', name, len(z) // 1024, 'KB', len(models), 'models')


L6 = {'head': (0, 1.05, 0), 'arm_l': (-.32, .95, 0), 'arm_r': (.32, .95, 0), 'leg_l': (-.14, .4, 0), 'leg_r': (.14, .4, 0)}
