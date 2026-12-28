# Shared terrain helpers for the world bakes.
import gzip, json, math, os, struct, zlib
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
N = 385           # texels per side
CELL = 2.0        # metres per texel
HALF = (N - 1) * CELL / 2   # 384 m
ax = np.arange(N) * CELL - HALF
X, Z = np.meshgrid(ax, ax)  # [z][x]


def noise(freq, seed, octaves=4, gain=.5):
    r = np.random.default_rng(seed)
    out = np.zeros_like(X)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        f = freq * 2 ** o
        g = r.uniform(-1, 1, (256, 256))
        u, v = (X + 5000) * f, (Z + 5000) * f
        iu, iv = np.floor(u).astype(int), np.floor(v).astype(int)
        fu, fv = u - iu, v - iv
        fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)
        a, b = g[iv % 256, iu % 256], g[iv % 256, (iu + 1) % 256]
        c, d = g[(iv + 1) % 256, iu % 256], g[(iv + 1) % 256, (iu + 1) % 256]
        out += amp * ((a * (1 - fu) + b * fu) * (1 - fv) + (c * (1 - fu) + d * fu) * fv)
        tot += amp
        amp *= gain
    return out / tot


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def c(hx):
    return np.array([int(hx[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def cell(v):
    return int(round((v + HALF) / CELL))


def _chunk(t, d):
    return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))


def png(path, px):
    """Writes an [h][w][3 or 4] byte array."""
    hh, ww, ch = px.shape
    with open(os.path.join(ROOT, path), 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + _chunk(b'IHDR', struct.pack('>IIBBBBB', ww, hh, 8, 6 if ch == 4 else 2, 0, 0, 0))
                + _chunk(b'IDAT', zlib.compress(b''.join(b'\0' + px[y].tobytes() for y in range(hh)), 9)) + _chunk(b'IEND', b''))


def write(name, h, rgba, region, props, types, pois):
    """data/<name>.bin (raw size, then gzip) and data/<name>.json."""
    raw = h.astype('<f4').tobytes() + rgba.tobytes() + region.astype(np.uint8).tobytes() + np.array(props, '<f4').tobytes()
    with open(os.path.join(ROOT, 'data', name + '.bin'), 'wb') as f:
        f.write(struct.pack('<I', len(raw)) + gzip.compress(raw, 9, mtime=0))
    with open(os.path.join(ROOT, 'data', name + '.json'), 'w') as f:
        json.dump(dict(n=N, cell=CELL, half=HALF, types=types, props=len(props), pois=pois), f)


def minimap(path, h, col, props, types, trees, sea):
    gz, gx = np.gradient(h, CELL)
    mp = col * np.clip(.8 + (gx * -.35 + gz * -.35), .45, 1.2)[..., None]
    mp = np.where((h < 0)[..., None], c(sea) * (1 + np.clip(h, -6, 0)[..., None] * .06), mp)
    mask = np.zeros(h.shape, bool)
    for t, x, z, a, s in props:
        if types[int(t)] in trees:
            mask[cell(z), cell(x)] = True
    mp = np.where(mask[..., None], mp * .72, mp)
    png(path, (np.dstack([np.clip(mp, 0, 1), np.ones(h.shape)]) * 255).astype(np.uint8))
