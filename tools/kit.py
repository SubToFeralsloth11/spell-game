# Shared kit for the model scripts. Each model is built from named primitives, grouped by limb so the
# game can animate them, then lined up for the sheet. save() writes the baked file.
import gzip, math, os, struct
import numpy as np
from modelz import *

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data')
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
    global slot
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
