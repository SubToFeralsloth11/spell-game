# Bakes the three worlds beyond the gate: Skyreach, Cinderdeep and The Unwritten.
# Run: python3 tools/worlds.py   (writes data/world1..3.bin/.json and assets/map1..3.png)
import math, os, sys
from collections import deque
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from terrain import *


def dist_seg(a, b, wob=7.0):
    vx, vz = b[0] - a[0], b[1] - a[1]
    L = math.hypot(vx, vz)
    t = np.clip(((X - a[0]) * vx + (Z - a[1]) * vz) / (L * L), 0, 1)
    w = np.sin(t * L * .06) * wob * np.sin(t * math.pi)
    return np.hypot(X - (a[0] + vx * t - vz / L * w), Z - (a[1] + vz * t + vx / L * w))


def flood(h, start):
    """Everywhere a walker can reach from the landing."""
    ok = h > -.6
    seen = np.zeros_like(ok)
    q = deque([(cell(start[1]), cell(start[0]))])
    seen[q[0]] = True
    while q:
        j, i = q.popleft()
        for dj, di in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = j + dj, i + di
            if 0 <= a < N and 0 <= b < N and ok[a, b] and not seen[a, b]:
                seen[a, b] = True
                q.append((a, b))
    return seen


def bake(idx, seed, spec):
    rng = np.random.default_rng(seed)
    base_reg = 3 + idx * 3
    region, h, land = spec['shape'](rng)
    pois = []

    def poi(kind, x, z, reg, rad, **kw):
        pois.append(dict(id=f'w{idx}_{kind}{len(pois)}', kind=kind, x=round(float(x), 1), z=round(float(z), 1), region=base_reg + reg, rad=rad, **kw))

    lx, lz = land
    poi('hub', lx, lz, 0, 18)
    poi('skygate', lx, lz - 9, 0, 4)
    poi('waystone', lx + 7, lz + 3, 0, 3, name=spec['names'][0])
    for k, (reg, x, z) in enumerate(spec['stones']):
        poi('waystone', x, z, reg, 3, name=spec['names'][k + 1])
    for reg, x, z, sp in spec['shrines']:
        poi('shrine', x, z, reg, 6, spell=sp)
    for reg, x, z, b in spec['bosses']:
        poi('boss', x, z, reg, 21, boss=b)
    for reg, x, z in spec['beacons']:
        poi('beacon', x, z, reg, 9)
    fixed = list(pois)

    # paths first: they are also the bridges
    path = np.zeros_like(h)
    for a, b in spec['paths']:
        d = dist_seg(a, b, spec.get('wob', 7.0))
        path = np.maximum(path, 1 - smooth(1.4, 3.8, d))
        k = 1 - smooth(4.0, 9.0, d)
        h = np.where(h < 1.4, h * (1 - k) + 1.4 * k, h)

    def flatten(ps, h):
        for p in ps:
            d = np.hypot(X - p['x'], Z - p['z'])
            near = d < p['rad']
            base = max(1.2, float(np.maximum(h[near], 0).mean())) if near.any() else 2.0
            k = 1 - smooth(p['rad'] * .85, p['rad'] * 1.4 + 6, d)
            h = h * (1 - k) + base * k
        return h

    h = flatten(fixed, h)
    # hidden isles: out of reach on foot, so only mobility spells get you there
    dry = h > 0
    isles = []
    for reg, x, z in spec['isles']:
        d = np.where(dry, np.hypot(X - x, Z - z), 1e9)
        j, i = np.unravel_index(d.argmin(), d.shape)
        k = max(0.0, 1 - 37 / d[j, i])     # near enough to fly to
        isles.append((int(region[j, i]) - base_reg, x + (ax[i] - x) * k, z + (ax[j] - z) * k))
    for reg, x, z in isles:
        d = np.hypot(X - x, Z - z)
        rim = noise(.05, seed + 90, 2) * 3
        moat = d < 28
        h = np.where(moat & (path < .05), np.minimum(h, -7 + 10 * (1 - smooth(9, 14, d + rim))), h)
    reach = flood(h, land)
    for p in fixed:
        assert reach[cell(p['z']), cell(p['x'])], f"world {idx}: {p['id']} can't be reached on foot"
    for reg, x, z in isles:
        assert not reach[cell(z), cell(x)], f'world {idx}: isle {x},{z} is joined to the land'
        poi('chest', x, z, reg, 3, rich=True)

    def spot(reg, need):
        for _ in range(20000):
            x, z = rng.uniform(-345, 345, 2)
            i, j = cell(x), cell(z)
            if region[j, i] != base_reg + reg or not reach[j, i] or h[j, i] < .9 or path[j, i] > .1:
                continue
            if h[max(j - 2, 0):j + 3, max(i - 2, 0):i + 3].min() < .3:
                continue
            if all(math.hypot(x - p['x'], z - p['z']) > need + p['rad'] for p in pois):
                return x, z
        raise SystemExit(f'world {idx}: no room in region {reg}')

    late = len(pois)
    for reg in range(3):
        for kind, n, rad, need in (('runes', 2, 8, 15), ('camp', 4, 9, 15), ('nest', 1, 4, 10), ('chest', 6, 3, 9)):
            for _ in range(n):
                poi(kind, *spot(reg, need), reg, rad)
    h = flatten(pois[late:], h)
    reach = flood(h, land)
    for p in pois:
        if not p.get('rich'):
            assert reach[cell(p['z']), cell(p['x'])], p['id']
    path *= h > .3

    # ---- colours
    w = [np.clip(1 - np.abs(spec['soft'] - k), 0, 1) if 'soft' in spec else (region == base_reg + k).astype(float) for k in range(3)]
    for k in range(3):     # soften the seams between regions
        for _ in range(5):
            w[k] = (w[k] + np.roll(w[k], 1, 0) + np.roll(w[k], -1, 0) + np.roll(w[k], 1, 1) + np.roll(w[k], -1, 1)) / 5
    tot = sum(w) + 1e-9
    m1, m2 = noise(.05, seed + 11, 3) * .5 + .5, noise(.11, seed + 12, 2) * .5 + .5
    mixc = lambda key: sum((w[i] / tot)[..., None] * c(v) for i, v in enumerate(spec[key]))
    col = np.zeros(X.shape + (3,))
    for i, (a, b, d) in enumerate(spec['pal']):
        base = c(a) * (1 - m1[..., None]) + c(b) * m1[..., None]
        k = smooth(.55, .75, m2)[..., None] * .7
        col += (w[i] / tot)[..., None] * (base * (1 - k) + c(d) * k)
    gz, gx = np.gradient(h, CELL)
    slope = np.hypot(gx, gz)
    cliff = smooth(.75, 1.15, slope)[..., None]
    col = col * (1 - cliff) + mixc('rock') * cliff
    beach = (1 - smooth(.25, 1.0, h))[..., None]
    col = col * (1 - beach) + mixc('shore') * beach
    pk = (path * .85)[..., None]
    col = col * (1 - pk) + mixc('path') * pk
    if 'paint' in spec:
        col = spec['paint'](col, h, w)
    for p in pois:
        if p['kind'] in ('boss', 'hub', 'beacon'):
            d = np.hypot(X - p['x'], Z - p['z'])
            k = ((1 - smooth(p['rad'] - 2.5, p['rad'], d)) * .5)[..., None]
            col = col * (1 - k) + mixc('path') * k
    grass = sum((w[i] / tot) * g for i, g in enumerate(spec['grass'])) * (1 - path) * (1 - cliff[..., 0]) * smooth(.4, 1.0, h) * smooth(.2, .5, m2 + .15)
    for p in pois:
        if p['kind'] in ('boss', 'shrine', 'runes', 'waystone', 'hub', 'beacon'):
            grass *= smooth(p['rad'] * .7, p['rad'], np.hypot(X - p['x'], Z - p['z']))
    rgba = (np.clip(np.dstack([col, grass]), 0, 1) * 255).astype(np.uint8)

    # ---- props
    types = sorted({t for m in spec['mix'] for t, _ in m} | {'tent', 'lantern'} | set(spec['ring']))
    T = types.index
    props = []
    forest = noise(.03, seed + 21, 3) * .5 + .5
    step = 5.6
    for gx_ in np.arange(-346, 346, step):
        for gz_ in np.arange(-346, 346, step):
            x, z = gx_ + rng.uniform(0, step), gz_ + rng.uniform(0, step)
            i, j = cell(x), cell(z)
            reg = region[j, i] - base_reg
            if h[j, i] < .5 or slope[j, i] > 1.0 or path[j, i] > .02:
                continue
            if rng.random() > spec['dens'][reg] * smooth(.28, .72, forest[j, i]) * 1.15 + .10:
                continue
            if any((x - p['x']) ** 2 + (z - p['z']) ** 2 < (p['rad'] + 2.5) ** 2 for p in pois):
                continue
            names, ws = zip(*spec['mix'][reg])
            props.append((T(names[rng.choice(len(names), p=np.array(ws) / sum(ws))]), x, z, rng.uniform(0, 6.283), rng.uniform(.82, 1.28)))
    for p in pois:
        if p['kind'] == 'boss':
            for k in range(12):
                a = k * math.pi / 6 + .26
                props.append((T(spec['ring'][p['region'] - base_reg]), p['x'] + math.cos(a) * (p['rad'] + 1), p['z'] + math.sin(a) * (p['rad'] + 1), a, 1.2))
        if p['kind'] == 'camp':
            for k in range(3):
                a = k * 2.1 + rng.uniform(0, 1)
                props.append((T('tent'), p['x'] + math.cos(a) * 7, p['z'] + math.sin(a) * 7, math.atan2(-math.cos(a), -math.sin(a)), .8))
        if p['kind'] == 'hub':
            for k in range(5):
                a = k * 1.2566 + .6
                props.append((T('lantern'), p['x'] + math.cos(a) * 14, p['z'] + math.sin(a) * 14, a, 1))
    write(f'world{idx}', h, rgba, region, props, types, pois)
    minimap(f'assets/map{idx}.png', h, col, props, types, spec['trees'], spec['sea'])
    print(f'world {idx}: props {len(props)}, pois {len(pois)}, land {(h > 0).mean():.0%}, walkable {reach.mean():.0%}, maxslope {slope.max():.1f}')


# ---------------------------------------------------------------- Skyreach: islands in a sea of cloud
def sky(rng):
    n1, n2 = noise(.014, 303), noise(.045, 304, 3)
    edge = noise(.018, 308) * 26 + noise(.05, 309, 2) * 8
    isles = [(0, 6, 210, 130, 4.0), (1, -188, -54, 146, 9.0), (2, 170, -114, 156, 5.5)]
    d = [np.hypot(X - x, (Z - z) * 1.08) - r + edge for _, x, z, r, _ in isles]
    region = (np.argmin(d, 0) + 6).astype(np.uint8)
    h = np.full_like(X, -7.0)
    for (k, x, z, r, base), dd in zip(isles, d):
        lift = base + n1 * (4 if k != 1 else 8) + n2 * 1.4 + (np.clip(1 - np.abs(noise(.02, 306, 3)) * 2.4, 0, 1) * 6 if k == 1 else 0)
        k_ = 1 - smooth(-9, 5, dd)
        h = np.maximum(h, -7 * (1 - k_) + np.maximum(lift, 1.3) * k_)
    return region, h, (6, 285)


bake(1, 4101, dict(
    shape=sky, names=('Cloudlanding', 'Highwind Rest', 'Thunder Step', 'Petal Court'),
    stones=[(0, -40, 175), (1, -150, 20), (2, 110, -40)],
    shrines=[(0, 62, 240, 'flight'), (0, -62, 232, 'blades'), (1, -232, 15, 'prism'), (2, 232, -70, 'mirror')],
    bosses=[(0, 45, 165, 'roc_queen'), (1, -215, -105, 'thunderlord'), (2, 185, -180, 'glass_empress')],
    beacons=[(0, 82, 190), (0, -70, 190), (1, -100, -70), (1, -265, -45), (2, 90, -130), (2, 245, -125)],
    paths=[((6, 285), (-40, 175)), ((-40, 175), (45, 165)), ((45, 165), (82, 190)), ((-40, 175), (-70, 190)), ((6, 285), (62, 240)), ((6, 285), (-62, 232)), ((-40, 175), (-150, 20)),
           ((-150, 20), (-215, -105)), ((-150, 20), (-100, -70)), ((-150, 20), (-232, 15)), ((-232, 15), (-265, -45)), ((-100, -70), (90, -130)), ((45, 165), (110, -40)), ((110, -40), (185, -180)),
           ((110, -40), (90, -130)), ((110, -40), (232, -70)), ((232, -70), (245, -125))],
    isles=[(0, 185, 285), (0, -190, 285), (1, -310, 120), (1, -330, -200), (1, -30, -240), (2, 330, 20), (2, 320, -270), (0, 170, 100)],
    pal=[('a9c95a', 'd8d86a', '8fb54c'), ('6f6a93', '837da6', '57527a'), ('9fd4b8', 'c4e6c0', '7fbfae')],
    rock=('cbbf9a', '4e4870', 'c79bb8'), shore=('efe4bd', '8c86ad', 'f3cfdf'), path=('f0e2b8', 'a9a3c9', 'f7e3ec'),
    grass=(1.0, .35, .85), dens=(.55, .6, .8), trees=('skytree', 'blossom'), sea='b9d3ea',
    mix=[(('skytree', 5), ('cloudrock', 2.5), ('flower', 6), ('bush', 2), ('skypillar', .6)), (('stormrod', 2.6), ('cloudrock', 1.5), ('gloomcrystal', 1.2), ('skypillar', .8), ('rock', 2)),
         (('blossom', 6), ('glassflower', 3.4), ('flower', 5), ('skypillar', .4), ('cloudrock', 1))],
    ring=('skypillar', 'stormrod', 'glassflower')))


# ---------------------------------------------------------------- Cinderdeep: a black land cut by lava rivers
def cinder(rng):
    n1, n2 = noise(.014, 403), noise(.045, 404, 3)
    r = np.hypot(X, Z * 1.12)
    coast = 335 + noise(.02, 408) * 30
    warp = X + noise(.012, 401) * 55
    region = (np.where(warp < -95, 0, np.where(warp < 105, 1, 2)) + 9).astype(np.uint8)
    h = np.where(region == 9, 2.8 + n1 * 5 + n2 * 1.4, np.where(region == 10, 4.2 + np.round(n1 * 5) * 1.3 + n2 * .7, 6.5 + n1 * 9 + n2 * 2))
    for _ in range(6):
        h = (h + np.roll(h, 1, 0) + np.roll(h, -1, 0) + np.roll(h, 1, 1) + np.roll(h, -1, 1)) / 5
    river = np.abs(noise(.0085, 412, 2))
    h = h * smooth(.012, .06, river) - 3.5 * (1 - smooth(.01, .05, river))
    h = h * (1 - smooth(-22, 6, r - coast)) - 7 * smooth(-16, 12, r - coast)
    return region, h, (-285, 10)


def cracks(col, h, w):
    k = (1 - smooth(.0, .035, np.abs(noise(.035, 431, 3)))) * smooth(.8, 1.6, h)
    k = (k * .75)[..., None]
    return col * (1 - k) + c('e2561c') * k


bake(2, 4202, dict(
    shape=cinder, names=('Sootlanding', 'Cinder Ford', 'Gearhall', 'The Glass Stair'),
    stones=[(0, -165, -60), (1, 0, 30), (2, 160, 40)],
    shrines=[(0, -205, 95, 'venom'), (1, -15, -110, 'mines'), (2, 205, -90, 'quake')],
    bosses=[(0, -150, 130, 'cinderjaw'), (1, 45, -190, 'engine_nine'), (2, 270, 30, 'vharax')],
    beacons=[(0, -235, -85), (0, -140, 45), (1, -40, 130), (1, 70, -80), (2, 175, 150), (2, 225, -160)],
    paths=[((-285, 10), (-165, -60)), ((-165, -60), (-235, -85)), ((-165, -60), (-140, 45)), ((-140, 45), (-150, 130)), ((-150, 130), (-205, 95)), ((-165, -60), (0, 30)), ((0, 30), (-40, 130)),
           ((0, 30), (70, -80)), ((70, -80), (45, -190)), ((70, -80), (-15, -110)), ((0, 30), (160, 40)), ((160, 40), (175, 150)), ((160, 40), (205, -90)), ((205, -90), (225, -160)), ((160, 40), (270, 30))],
    isles=[(0, -250, 210), (0, -260, -200), (1, 40, 275), (1, -90, -280), (2, 285, 165), (2, 150, -255), (2, 325, -60)],
    pal=[('4b4442', '5a5250', '3a3436'), ('5c4a3c', '6e5a46', '47392f'), ('2c2834', '3a3444', '201d28')],
    rock=('2e2a2c', '3a2c24', '17151d'), shore=('b8431c', 'c9561f', 'b03a26'), path=('8a7a70', 'a88a5c', '6a5f7d'),
    grass=(.12, .0, .0), dens=(.6, .55, .7), trees=('ashtree', 'chimney'), sea='d8531e', paint=cracks,
    mix=[(('ashtree', 5), ('lavarock', 3), ('bones', .5), ('ribs', .4)), (('gear', 2), ('chimney', 1.6), ('lavarock', 2), ('pillar', .8)), (('obsidian', 5), ('lavarock', 2), ('ribs', 1), ('ashtree', .8))],
    ring=('lavarock', 'chimney', 'obsidian')))


# ---------------------------------------------------------------- The Unwritten: one long line, spiralling in to the last page
TURNS = 1.55


def arm(s):
    """Point on the spiral, s = 0 at the outer end and 1 at the centre."""
    a = math.pi * .5 + s ** .92 * TURNS * 2 * math.pi
    r = 295 * (1 - s) ** .80 + 4
    return math.cos(a) * r, math.sin(a) * r


def ink(rng):
    pts = np.array([arm(s) for s in np.linspace(0, 1, 420)])
    best, at = np.full_like(X, 1e9), np.zeros_like(X)
    for k, (px, pz) in enumerate(pts):
        d = np.hypot(X - px, Z - pz)
        m = d < best
        best[m], at[m] = d[m], k / 419
    n1, n2 = noise(.016, 503), noise(.05, 504, 3)
    width = 47 + noise(.02, 508) * 9 - 6 * smooth(.35, .6, at) + 12 * smooth(.88, 1, at)
    region = (np.where(at < .36, 0, np.where(at < .72, 1, 2)) + 12).astype(np.uint8)
    lift = np.where(region == 12, 2.6 + np.round(n1 * 4) * .9 + n2 * .6, np.where(region == 13, 4.2 + n1 * 6 + n2, 3.4 + n1 * 3))
    for _ in range(4):
        lift = (lift + np.roll(lift, 1, 0) + np.roll(lift, -1, 0) + np.roll(lift, 1, 1) + np.roll(lift, -1, 1)) / 5
    k = 1 - smooth(-7, 4, best - width)
    return region, -7 * (1 - k) + np.maximum(lift, 1.3) * k, arm(.015)


def lines(col, h, w):
    """Ruled lines on the paper fields, constellations further in."""
    k = ((np.abs(((Z + 400) % 12) - 6) < 1.0) * .35 * w[0])[..., None]
    col = col * (1 - k) + c('8fb0e0') * k
    k = ((noise(.23, 531, 1) > .82) * .8 * w[1])[..., None]
    return col * (1 - k) + c('dfe8ff') * k


SP = [arm(s) for s in np.linspace(.015, .985, 34)]
off = lambda s, o: (lambda p, q: (p[0] + (q[1] - p[1]) / math.hypot(q[0] - p[0], q[1] - p[1]) * o, p[1] - (q[0] - p[0]) / math.hypot(q[0] - p[0], q[1] - p[1]) * o))(arm(s), arm(s + .01))
bake(3, 4303, dict(
    shape=ink, names=('First Line', 'Margin Rest', 'Moonlit Stacks', 'The Last Paragraph'), wob=0.0,
    stones=[(0, *off(.17, 8)), (1, *off(.42, 8)), (2, *off(.76, 8))],
    shrines=[],
    bosses=[(0, *arm(.31), 'fold_wyrm'), (1, *arm(.66), 'archivist'), (2, *arm(.985), 'author')],
    beacons=[(0, *off(.11, 20)), (0, *off(.235, -20)), (1, *off(.49, 18)), (1, *off(.575, -18)), (2, *off(.80, 14)), (2, *off(.875, -12))],
    paths=list(zip(SP[:-1], SP[1:])),
    isles=[(0, 325, 325), (0, -325, 325), (1, -325, -325), (1, 325, -325)],
    pal=[('ece8da', 'f8f5ea', 'd9d6cc'), ('36406e', '444f82', '2a3259'), ('3a3448', '4a4360', '2b2738')],
    rock=('b9b6ae', '20284a', '4a3b2a'), shore=('55535c', '151a33', '6b5426'), path=('c9b98f', '8fa0d8', 'c9a24a'),
    grass=(.45, .35, .1), dens=(.6, .7, .6), trees=('papertree',), sea='1b1a26', paint=lines,
    mix=[(('papertree', 5), ('quill', 1), ('inkspire', 1.2), ('inkpot', .8), ('flower', 2)), (('bookstack', 3.4), ('lampstar', 2), ('icecrystal', 1.2), ('papertree', 1), ('pillar', .8)),
         (('inkspire', 5), ('quill', 1.6), ('inkpot', 1), ('lampstar', .8))],
    ring=('quill', 'lampstar', 'inkspire')))
