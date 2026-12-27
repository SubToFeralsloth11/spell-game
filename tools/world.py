# Bakes the island: heights, colours, regions, props and points of interest.
# Run: python3 tools/world.py   (writes data/world.bin and data/world.json)
import json, math, os
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
rng = np.random.default_rng(7117)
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


# ---- regions: 0 meadow, 1 mire (W), 2 frost (N), 3 desert (E), 4 gloom (S)
wx, wz = X + noise(.012, 1) * 60, Z + noise(.012, 2) * 60
r = np.hypot(X, Z)
wr = np.hypot(wx, wz)
ang = np.arctan2(wz, wx)
w = np.zeros((5,) + X.shape)
for i, a in ((3, 0.0), (4, math.pi / 2), (1, math.pi), (2, -math.pi / 2)):
    d = np.abs(np.angle(np.exp(1j * (ang - a))))
    w[i] = 1 - smooth(math.pi / 4 - .10, math.pi / 4 + .10, d)
outer = smooth(118, 142, wr)
w *= outer
w[0] = 1 - outer
w /= w.sum(0) + 1e-9
region = w.argmax(0).astype(np.uint8)

# ---- height
n1, n2, n3 = noise(.014, 3), noise(.045, 4, 3), noise(.008, 5, 2)
ridge = 1 - np.abs(noise(.016, 6, 4)) * 2.2
h = (w[0] * (2.6 + n1 * 5 + n2 * 1.2)
     + w[1] * (0.55 + n1 * 2.6 + n2 * 1.7)
     + w[2] * (7.0 + n1 * 9 + np.clip(ridge, 0, 1) * 6 + n2 * 1.5)
     + w[3] * (3.6 + np.sin((X * .8 + Z * .35) * .085 + n3 * 6) * 1.5 + n1 * 5)
     + w[4] * (3.4 + n1 * 6.5 + n2 * 2.0))
coast = 338 + noise(.02, 8) * 32
h = h * (1 - smooth(-22, 6, r - coast)) - 7 * smooth(-16, 12, r - coast)

# ---- points of interest
pois = []


def poi(kind, x, z, reg, rad, **kw):
    pois.append(dict(id=f'{kind}{len(pois)}', kind=kind, x=round(float(x), 1), z=round(float(z), 1), region=reg, rad=rad, **kw))


HUB = 20
poi('hub', 0, 0, 0, HUB)
poi('gate', 0, -17, 0, 5)
poi('board', -9, -8, 0, 2)
poi('keeper', 6, -8, 0, 2)
poi('smith', 8, 2.5, 0, 2)
poi('waystone', 0, 9, 0, 3, name='Lanternrest')
poi('shrine', 17, 9, 0, 5, spell='frost')
poi('shrine', -66, -52, 0, 6, spell='gale')
poi('shrine', 72, -48, 0, 6, spell='stone')
poi('waystone', 52, 62, 0, 3, name='Clover Rise')
poi('boss', -58, 74, 0, 17, boss='bramblemaw')

rows = {
    1: dict(dir=(-1, 0), names=('Sunken Stair', 'Reedmother Fen'), spells=('serpent', 'ward'), boss='mother_mire'),
    2: dict(dir=(0, -1), names=('Frosthollow', 'Wyrm\'s Crown'), spells=('storm', 'mend'), boss='rimewyrm'),
    3: dict(dir=(1, 0), names=('Bleached Gate', 'Sunfall Dunes'), spells=('meteor', 'time'), boss='colossus'),
    4: dict(dir=(0, 1), names=('Violet Eaves', 'The Last Lantern'), spells=('void', 'star'), boss='hollow_king'),
}
for reg, d in rows.items():
    fx, fz = d['dir']
    px, pz = -fz, fx      # sideways
    at = lambda f, s: (fx * f + px * s, fz * f + pz * s)
    poi('waystone', *at(172, 14), reg, 3, name=d['names'][0])
    poi('waystone', *at(248, -52), reg, 3, name=d['names'][1])
    poi('shrine', *at(196, 74), reg, 6, spell=d['spells'][0])
    poi('shrine', *at(262, -82), reg, 6, spell=d['spells'][1])
    poi('boss', *at(292, 8), reg, 20, boss=d['boss'])
ARENA = (-318.0, -318.0)
poi('arena', *ARENA, 5, 34)

fixed = list(pois)


def free_spot(reg, rad, lo, hi, need=26):
    for _ in range(6000):
        t, rr = rng.uniform(0, 2 * math.pi), rng.uniform(lo, hi)
        x, z = math.cos(t) * rr, math.sin(t) * rr
        i, j = int(round((x + HALF) / CELL)), int(round((z + HALF) / CELL))
        if region[j, i] != reg or h[j, i] < .7:
            continue
        if all(math.hypot(x - p['x'], z - p['z']) > need + p['rad'] for p in pois):
            return x, z
    raise SystemExit(f'no room in region {reg}')


for reg in range(5):
    lo, hi = (34, 112) if reg == 0 else (138, 318)
    for k in range(2 if reg == 0 else 3):
        poi('runes', *free_spot(reg, 8, lo, hi), reg, 8)
    for k in range(3 if reg == 0 else 4):
        poi('camp', *free_spot(reg, 9, lo, hi), reg, 9)
    for k in range(5 if reg == 0 else 8):
        poi('chest', *free_spot(reg, 3, lo, hi, 16), reg, 3)

# Flatten the ground under each point of interest.
ARENA_D = np.hypot(X - ARENA[0], Z - ARENA[1])
h = np.where(ARENA_D < 60, -7 + 10 * (1 - smooth(34, 46, ARENA_D)), h)
for p in pois:
    d = np.hypot(X - p['x'], Z - p['z'])
    near = d < p['rad']
    base = max(1.0, float(h[near].mean())) if near.any() else 2.0
    k = 1 - smooth(p['rad'] * .85, p['rad'] * 1.5 + 6, d)
    h = h * (1 - k) + base * k

# ---- paths: hub -> waystones -> bosses
path = np.zeros_like(h)


def seg(a, b, width=2.2):
    global path
    ax_, az, bx, bz = *a, *b
    vx, vz = bx - ax_, bz - az
    L = math.hypot(vx, vz)
    t = np.clip(((X - ax_) * vx + (Z - az) * vz) / (L * L), 0, 1)
    wob = np.sin(t * L * .06) * 7 * np.sin(t * math.pi)
    d = np.hypot(X - (ax_ + vx * t - vz / L * wob), Z - (az + vz * t + vx / L * wob))
    path = np.maximum(path, 1 - smooth(width * .6, width * 1.7, d))


P = lambda kind, reg, n=0: [(p['x'], p['z']) for p in pois if p['kind'] == kind and p['region'] == reg][n]
seg((0, 0), P('boss', 0)); seg((0, 0), (52, 62)); seg((0, 0), (17, 9)); seg((0, 0), (-66, -52)); seg((0, 0), (72, -48))
for reg in range(1, 5):
    a, b, c = P('waystone', reg, 0), P('waystone', reg, 1), P('boss', reg)
    seg((0, 0), a); seg(a, b); seg(b, c); seg(a, P('shrine', reg, 0)); seg(b, P('shrine', reg, 1))
path *= (h > .3)

# ---- colours
def c(hx):
    return np.array([int(hx[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


pal = [('6fae45', '8cc152', '558f3a'), ('6d7f45', '7f8a4e', '4c6641'), ('e6f1f7', 'f7fcff', 'b9d3e2'), ('e8bd78', 'f2cf8f', 'd19a58'), ('5a4a70', '6c5a80', '44375c')]
m1, m2 = noise(.05, 11, 3) * .5 + .5, noise(.11, 12, 2) * .5 + .5
col = np.zeros(X.shape + (3,))
for i, (a, b, d) in enumerate(pal):
    base = c(a) * (1 - m1[..., None]) + c(b) * m1[..., None]
    k = smooth(.55, .75, m2)[..., None] * .7
    col += w[i][..., None] * (base * (1 - k) + c(d) * k)
gz, gx = np.gradient(h, CELL)
slope = np.hypot(gx, gz)
cliff = smooth(.75, 1.15, slope)[..., None]
rockc = sum(w[i][..., None] * c(v) for i, v in enumerate(('8c8a78', '6b6a55', '8fa9bb', 'c07c4c', '4a4060')))
col = col * (1 - cliff) + rockc * cliff
beach = (1 - smooth(.25, 1.0, h))[..., None]
sand = sum(w[i][..., None] * c(v) for i, v in enumerate(('dcc68c', '5d5a38', 'cfe0ea', 'e8c98a', '4a3f58')))
col = col * (1 - beach) + sand * beach
pathc = sum(w[i][..., None] * c(v) for i, v in enumerate(('c9a86c', '97845a', 'c3cfd8', 'c98f55', '8a7896')))
pk = (path * .85)[..., None]
col = col * (1 - pk) + pathc * pk
hubd = np.hypot(X, Z)
hk = ((1 - smooth(9, 13, hubd)) * .75)[..., None]
col = col * (1 - hk) + c('b9ab93') * hk
ar = (1 - smooth(34, 40, ARENA_D))[..., None]
col = col * (1 - ar) + c('4b4569') * ar
for p in pois:
    if p['kind'] == 'boss':
        d = np.hypot(X - p['x'], Z - p['z'])
        k = ((1 - smooth(p['rad'] - 2, p['rad'], d)) * .45)[..., None]
        col = col * (1 - k) + rockc * k
grass = (w[0] * 1.0 + w[1] * .7 + w[2] * .05 + w[3] * .10 + w[4] * .5) * (1 - path) * (1 - cliff[..., 0]) * smooth(.4, 1.0, h) * smooth(10, 14, hubd) * smooth(.2, .5, m2 + .15)
grass *= 1 - (ARENA_D < 60)
for p in pois:
    if p['kind'] in ('boss', 'shrine', 'runes', 'waystone'):
        grass *= smooth(p['rad'] * .7, p['rad'], np.hypot(X - p['x'], Z - p['z']))
rgba = (np.clip(np.dstack([col, grass]), 0, 1) * 255).astype(np.uint8)

# ---- props
TYPES = ['oak', 'birch', 'pine', 'willow', 'gloomtree', 'cactus', 'palm', 'rock', 'redrock', 'snowrock', 'icecrystal', 'gloomcrystal', 'shroom', 'bush', 'flower',
         'reeds', 'bones', 'pillar', 'house', 'house2', 'lantern', 'tent']
mix = {
    0: (('oak', 5), ('birch', 2.2), ('rock', 1.4), ('bush', 3), ('flower', 6), ('pillar', .25)),
    1: (('willow', 5), ('reeds', 6), ('rock', 1), ('shroom', 1.6), ('bush', 1.5), ('pillar', .4)),
    2: (('pine', 8), ('snowrock', 2.4), ('icecrystal', 1.3), ('pillar', .2)),
    3: (('cactus', 3), ('palm', 1.8), ('redrock', 3.4), ('bones', .7), ('pillar', .6)),
    4: (('gloomtree', 7), ('shroom', 2), ('gloomcrystal', 1.2), ('rock', 1), ('bush', .8)),
}
dens = {0: .72, 1: .8, 2: .85, 3: .5, 4: .95}
props = []
forest = noise(.03, 21, 3) * .5 + .5
step = 5.2
for gx_ in np.arange(-344, 344, step):
    for gz_ in np.arange(-344, 344, step):
        x, z = gx_ + rng.uniform(0, step), gz_ + rng.uniform(0, step)
        i, j = int(round((x + HALF) / CELL)), int(round((z + HALF) / CELL))
        reg = region[j, i]
        hh = h[j, i]
        if hh < .15 or slope[j, i] > 1.0 or path[j, i] > .02 or ARENA_D[j, i] < 60:
            continue
        if rng.random() > dens[reg] * smooth(.28, .72, forest[j, i]) * 1.15 + .10:
            continue
        if any((x - p['x']) ** 2 + (z - p['z']) ** 2 < (p['rad'] + 2.5) ** 2 for p in pois):
            continue
        names, ws = zip(*mix[reg])
        ws = np.array(ws) / sum(ws)
        t = names[rng.choice(len(names), p=ws)]
        if hh < .8 and t not in ('reeds', 'willow', 'rock', 'palm'):
            continue
        props.append((TYPES.index(t), x, z, rng.uniform(0, 6.283), rng.uniform(.82, 1.28)))
T = TYPES.index
for t, x, z, a, s in (('house', -13, 3, 1.2, 1), ('house2', 13, -3, -1.0, 1), ('house', -11, -15.5, .5, .95), ('house2', 11.5, -15.5, -.5, .95), ('house2', -10, 13.5, 2.5, .95),
                      ('lantern', -4, 5, 0, 1), ('lantern', 4.5, 5, 3.1, 1), ('lantern', -5, -11, 0, 1), ('lantern', 5, -12, 3.1, 1), ('lantern', 13, 11, 0, 1)):
    props.append((T(t), x, z, a, s))
for p in fixed:
    if p['kind'] == 'boss':
        nm = ('pillar', 'pillar', 'icecrystal', 'redrock', 'gloomcrystal')[p['region']]
        for k in range(12):
            a = k * math.pi / 6 + .26
            props.append((T(nm), p['x'] + math.cos(a) * (p['rad'] + 1), p['z'] + math.sin(a) * (p['rad'] + 1), a, 1.25))
    if p['kind'] == 'arena':
        for k in range(16):
            a = k * math.pi / 8
            props.append((T('gloomcrystal' if k % 2 else 'pillar'), p['x'] + math.cos(a) * 33, p['z'] + math.sin(a) * 33, a, 1.4))
for p in pois:
    if p['kind'] == 'camp':
        for k in range(3):
            a = k * 2.1 + rng.uniform(0, 1)
            props.append((T('tent'), p['x'] + math.cos(a) * 7, p['z'] + math.sin(a) * 7, math.atan2(-math.cos(a), -math.sin(a)), .8))

os.makedirs(os.path.join(ROOT, 'data'), exist_ok=True)
with open(os.path.join(ROOT, 'data', 'world.bin'), 'wb') as f:
    f.write(h.astype('<f4').tobytes())
    f.write(rgba.tobytes())
    f.write(region.tobytes())
    f.write(np.array(props, '<f4').tobytes())
json.dump(dict(n=N, cell=CELL, half=HALF, types=TYPES, props=len(props), pois=pois), open(os.path.join(ROOT, 'data', 'world.json'), 'w'))

# Minimap picture, shaded.
light = np.clip(.8 + (gx * -.35 + gz * -.35), .45, 1.2)[..., None]
mp = col * light
sea = (h < 0)[..., None]
mp = np.where(sea, c('2f6f8f') * (1 + np.clip(h, -6, 0)[..., None] * .06), mp)
trees = np.zeros(h.shape, bool)
for t, x, z, a, s in props:
    if TYPES[int(t)] in ('oak', 'birch', 'pine', 'willow', 'gloomtree'):
        trees[int(round((z + HALF) / CELL)), int(round((x + HALF) / CELL))] = True
mp = np.where(trees[..., None], mp * .72, mp)
raw = np.dstack([np.clip(mp, 0, 1), np.ones(h.shape)])
raw = (raw * 255).astype(np.uint8)
import zlib, struct as st
def chunk(t, d): return st.pack('>I', len(d)) + t + d + st.pack('>I', zlib.crc32(t + d))
png = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', st.pack('>IIBBBBB', N, N, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(b''.join(b'\0' + raw[y].tobytes() for y in range(N)), 9)) + chunk(b'IEND', b'')
open(os.path.join(ROOT, 'assets', 'map.png'), 'wb').write(png)
D = 256
yy, xx = np.meshgrid(np.arange(D), np.arange(D), indexing='ij')
def tile(cells, seed, octaves=3):
    r_ = np.random.default_rng(seed); out = np.zeros((D, D)); amp = 1.0
    for o in range(octaves):
        k = cells * 2 ** o; g = r_.uniform(0, 1, (k, k)); u, v = xx * k / D, yy * k / D
        iu, iv = u.astype(int), v.astype(int); fu, fv = u - iu, v - iv
        fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)
        out += amp * ((g[iv % k, iu % k] * (1 - fu) + g[iv % k, (iu + 1) % k] * fu) * (1 - fv) + (g[(iv + 1) % k, iu % k] * (1 - fu) + g[(iv + 1) % k, (iu + 1) % k] * fu) * fv); amp *= .5
    return (out - out.min()) / (out.max() - out.min())
det = (np.dstack([tile(5, 1), tile(24, 2, 2), tile(9, 3)]) * 255).astype(np.uint8)
open(os.path.join(ROOT, 'assets', 'detail.png'), 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', st.pack('>IIBBBBB', D, D, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(b''.join(b'\0' + det[y].tobytes() for y in range(D)), 9)) + chunk(b'IEND', b''))
print('props', len(props), 'pois', len(pois), 'regions', [int((region == i).sum()) for i in range(5)], 'h', h.min(), h.max(), 'maxslope', slope.max())
