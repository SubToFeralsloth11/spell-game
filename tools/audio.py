# Synthesises every sound and music loop. Run: python3 tools/audio.py [names]  (needs ffmpeg for music)
import os, subprocess, sys, wave
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
SR = 32000
rng = np.random.default_rng(3)
wanted = lambda name: len(sys.argv) < 2 or name in sys.argv[1:]


def t(d): return np.arange(int(SR * d)) / SR
def env(x, a=.005, k=6.0):
    n = len(x); tt = np.arange(n) / SR
    return x * np.minimum(1, tt / a) * np.exp(-k * tt) * np.minimum(1, (n - np.arange(n)) / (SR * .01))
def sweep(f0, f1, d, kind='sin', curve=1.0):
    tt = t(d); f = f0 + (f1 - f0) * (tt / d) ** curve
    ph = 2 * np.pi * np.cumsum(f) / SR
    if kind == 'sin': return np.sin(ph)
    if kind == 'saw': return ((ph / np.pi) % 2 - 1)
    if kind == 'sq': return np.tanh(np.sin(ph) * 4)
    return 2 / np.pi * np.arcsin(np.sin(ph))
def lp(x, fc):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / (1 + (f / fc) ** 4), len(x))
def bp(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X * (1 / (1 + (f / hi) ** 4)) * (1 - 1 / (1 + (f / lo) ** 4)), len(x))
def nz(d): return rng.uniform(-1, 1, int(SR * d))
def bell(f, d, k=4.0): return env(sum(np.sin(2 * np.pi * f * m * t(d)) * a for m, a in ((1, 1), (2.01, .5), (3.02, .25), (4.9, .12))), .003, k)
def mix(*xs):
    n = max(len(x) + o for x, o in xs); out = np.zeros(n)
    for x, o in xs: out[o:o + len(x)] += x
    return out
def at(s): return int(SR * s)
def verb(x, d=.6, wet=.25):
    ir = nz(d) * np.exp(-6 * t(d) / d); n = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(lp(ir, 5000), n), n)
    out = np.zeros(n); out[:len(x)] = x
    return out + y / (np.abs(y).max() + 1e-9) * wet * np.abs(x).max()
def save(name, x, vol=.8):
    if not wanted(name): return
    x = x / (np.abs(x).max() + 1e-9) * vol
    with wave.open(f'{ROOT}/sfx/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())


A = 440.0
def n(s): return A * 2 ** (s / 12)
save('ember', mix((env(bp(nz(.4), 300, 3000), .01, 9), 0), (env(sweep(500, 120, .35, 'saw') * .4, .004, 9), 0)))
save('frost', verb(mix(*[(bell(n(24 + s), .3, 12) * .6, at(i * .028)) for i, s in enumerate((0, 7, 12, 3, 15))], (env(bp(nz(.3), 4000, 9000), .003, 14) * .6, 0))))
save('gale', env(bp(nz(1.0), 300, 1600) * (1 + .5 * np.sin(2 * np.pi * 7 * t(1.0))), .15, 3))
save('stone', mix((env(lp(nz(.6), 500), .002, 8) * 2, 0), (env(sweep(120, 40, .5), .002, 7), 0), (env(lp(nz(.3), 900), .002, 12), at(.09))))
save('storm', mix((env(bp(nz(.7), 800, 8000) * (rng.random(at(.7)) > .5), .001, 8), 0), (env(sweep(1800, 90, .25, 'saw') * .7, .001, 12), 0), (env(lp(nz(.7), 260), .02, 5) * 3, at(.04))))
save('mend', verb(mix(*[(bell(n(s), .9, 3.5), at(i * .09)) for i, s in enumerate((3, 7, 10, 15))]), 1.0, .3))
save('serpent', verb(env(sweep(300, 900, .5, 'tri') * (1 + .6 * np.sin(2 * np.pi * 14 * t(.5))), .05, 5)))
save('ward', verb(mix((bell(n(-5), .8, 4), 0), (bell(n(2), .8, 4), 0), (env(sweep(200, 420, .4), .1, 4), 0))))
save('meteor', mix((env(lp(nz(1.4), 380), .003, 3.4) * 3, 0), (env(sweep(110, 28, 1.2), .003, 3.2) * 1.3, 0), (env(bp(nz(.5), 500, 4000), .002, 9) * .8, 0)))
save('time', verb(mix((sweep(900, 180, .8, 'sin', .5) * np.linspace(1, 0, at(.8)), 0), *[(env(bp(nz(.04), 2500, 6000), .001, 60) * 2, at(i * .13)) for i in range(6)])))
save('void', verb(env(sweep(160, 36, 1.2, 'saw') * .5 + sweep(80, 30, 1.2), .2, 2.2), .9, .4))
save('star', verb(mix(*[(bell(n(12 + s), .7, 5), at(i * .055)) for i, s in enumerate((0, 4, 7, 11, 12, 16, 19))]), 1.0, .35))
save('boom', mix((env(lp(nz(.8), 600), .002, 5.5) * 2.4, 0), (env(sweep(150, 34, .7), .002, 5), 0)))
save('hit', mix((env(lp(nz(.14), 2400), .001, 30), 0), (env(sweep(260, 90, .14, 'tri'), .001, 24), 0)))
save('crit', mix((env(lp(nz(.2), 3800), .001, 20), 0), (bell(n(19), .3, 13) * .5, 0), (env(sweep(320, 70, .2, 'tri'), .001, 16), 0)))
save('kill', mix((env(sweep(420, 70, .28, 'tri'), .002, 10), 0), (env(bp(nz(.3), 600, 5000), .002, 13) * .7, 0)))
save('hurt', mix((env(sweep(240, 90, .3, 'saw') * .7, .002, 10), 0), (env(lp(nz(.2), 1500), .001, 16), 0)))
save('parry', verb(mix((bell(n(22), .6, 6), 0), (bell(n(29), .6, 7) * .7, 0), (env(bp(nz(.1), 3000, 9000), .001, 35), 0)), .7, .35))
save('ward_tap', env(sweep(700, 1100, .12, 'tri'), .004, 18), .45)
save('dash', env(bp(nz(.28), 500, 4000), .03, 12), .55)
save('fizzle', mix((env(bp(nz(.35), 200, 1200), .01, 9), 0), (env(sweep(300, 110, .3, 'tri') * .6, .01, 8), 0)), .5)
for i in range(6): save(f'res{i + 1}', verb(mix((bell(n((0, 3, 7, 10, 12, 15)[i] + 7), .6, 6), 0), (bell(n((0, 3, 7, 10, 12, 15)[i] + 14), .5, 7) * .5, at(.03)))), .6)
save('beat', env(sweep(1300, 1250, .07), .001, 45), .4)
save('coin', mix((bell(n(26), .2, 16), 0), (bell(n(31), .3, 13), at(.05))), .5)
save('pickup', mix((bell(n(12), .25, 12), 0), (bell(n(19), .3, 11), at(.06))), .55)
save('click', env(sweep(620, 420, .06, 'tri'), .001, 50), .5)
save('open', mix((env(sweep(200, 380, .14, 'tri'), .004, 16), 0), (env(bp(nz(.12), 800, 3000), .01, 24) * .4, 0)), .5)
save('chest', verb(mix(*[(bell(n(s), .8, 5), at(.1 + i * .08)) for i, s in enumerate((3, 7, 10, 15, 19))], (env(lp(nz(.2), 800), .003, 14), 0)), .9, .3))
save('level', verb(mix(*[(bell(n(s), 1.1, 3), at(i * .1)) for i, s in enumerate((-2, 3, 7, 10, 15, 22))]), 1.2, .35))
save('learn', verb(mix(*[(bell(n(s), 1.6, 2.2), at(i * .13)) for i, s in enumerate((-9, -2, 3, 7, 10, 15, 19, 22))]), 1.6, .4))
save('spawn', env(sweep(90, 260, .35, 'tri') + bp(nz(.35), 200, 900) * .5, .05, 7), .5)
save('roar', verb(env((sweep(110, 60, 1.3, 'saw') + sweep(116, 57, 1.3, 'saw') + lp(nz(1.3), 700) * 1.6) * (1 + .4 * np.sin(2 * np.pi * 23 * t(1.3))), .08, 2.4), 1.0, .3))
save('shoot', env(sweep(880, 300, .18, 'tri'), .003, 15), .45)
save('warn', mix((env(sweep(520, 520, .12, 'sq') * .5, .004, 14), 0), (env(sweep(660, 660, .16, 'sq') * .5, .004, 12), at(.11))), .4)
save('warp', verb(env(sweep(200, 1400, .7, 'sin', 2.0) + bp(nz(.7), 1000, 5000) * .4, .3, 1.5), .9, .4))
save('die', verb(env(sweep(300, 50, 1.4, 'saw', .5) * .6 + sweep(150, 40, 1.4), .02, 2), 1.2, .4))
save('step', env(lp(nz(.07), 700), .003, 45), .22)

# spells from beyond the gate
save('blink', verb(mix((env(sweep(1500, 260, .16, 'sin', .5), .002, 14), 0), (env(bp(nz(.2), 2500, 9000), .002, 20) * .6, 0), (bell(n(24), .4, 9) * .5, at(.09))), .6, .3), .7)
save('haste', verb(mix(*[(env(sweep(500 + 160 * i, 900 + 220 * i, .12, 'tri'), .004, 16), at(i * .055)) for i in range(5)], (env(bp(nz(.5), 1500, 7000), .05, 7) * .5, 0)), .6, .25), .7)
save('grapple', mix((env(bp(nz(.22), 700, 4500), .02, 12), 0), (env(sweep(900, 220, .18, 'tri') * .7, .002, 14), at(.05)), (env(lp(nz(.2), 900), .001, 20) * 1.6, at(.14))), .75)
save('leap', mix((env(sweep(140, 620, .38, 'sin', .6), .01, 5), 0), (env(bp(nz(.4), 400, 2600), .05, 7) * .7, 0)), .7)
save('recall', verb(mix((sweep(260, 1200, .5, 'sin', 2.0) * np.linspace(0, 1, at(.5)) ** 2, 0), (bell(n(19), .8, 5) * .8, at(.5)), (bell(n(12), .8, 5) * .5, at(.55))), .9, .35), .65)
save('flight', verb(mix((env(bp(nz(1.1), 300, 2600) * (1 + .8 * np.sin(2 * np.pi * 5 * t(1.1))), .06, 2.6), 0), (env(sweep(260, 880, .8, 'tri') * .6, .05, 3), 0)), .8, .3))
save('blades', verb(mix(*[(mix((bell(n(26 + 5 * i), .5, 9) * .6, 0), (env(bp(nz(.12), 3500, 9000), .001, 30), 0)), at(i * .09)) for i in range(3)]), .6, .3), .7)
save('prism', verb(env(sum(np.sin(2 * np.pi * n(k) * t(1.1)) * (1 + .3 * np.sin(2 * np.pi * (5 + j) * t(1.1))) for j, k in enumerate((7, 11, 14, 18, 23))), .12, 2.0), .9, .4), .6)
save('mirror', verb(mix(*[(bell(n(k), .9, 5) * (1 - i * .1), at(i * .07)) for i, k in enumerate((31, 26, 31, 38, 34))]), 1.0, .4), .6)
save('venom', mix((env(lp(nz(.5), 900) * (rng.random(at(.5)) > .35), .01, 6) * 1.6, 0), *[(env(sweep(180 + 90 * i, 420 + 110 * i, .09), .004, 22) * .7, at(.08 + i * .085)) for i in range(5)]), .7)
save('mines', mix(*[(mix((bell(n(5 + 3 * i), .25, 14) * .7, 0), (env(lp(nz(.1), 1200), .001, 34), 0)), at(i * .08)) for i in range(4)]), .7)
save('quake', mix((env(lp(nz(1.0), 260), .004, 3.6) * 3, 0), (env(sweep(90, 30, .9), .003, 3.6) * 1.4, 0), (env(lp(nz(.3), 1200), .002, 13), at(.05))))
save('thunderbird', verb(mix((env(sweep(700, 1700, .22, 'saw') * .5, .02, 7), 0), (env(sweep(1700, 900, .35, 'saw') * .5, .01, 6), at(.2)), (env(lp(nz(1.0), 300), .02, 3.4) * 3, at(.25)), (env(bp(nz(.4), 1500, 8000) * (rng.random(at(.4)) > .5), .001, 9), at(.25))), 1.0, .35))
save('worldtree', verb(mix(*[(bell(n(k), 1.6, 2.4) * .7, at(i * .11)) for i, k in enumerate((-17, -10, -5, 2, 7, 11, 14, 19))], (env(lp(nz(1.2), 420), .2, 2.4) * 1.4, 0)), 1.6, .45))
save('phoenix', verb(mix((env(sweep(420, 1500, .5, 'tri', .6), .03, 3), 0), (env(sweep(1500, 1050, .7, 'tri') * .8, .02, 3), at(.35)), (env(bp(nz(1.4), 250, 3000), .1, 2.2), 0)), 1.1, .35))
save('blacksun', verb(mix((env(sweep(70, 34, 2.0, 'saw') * .6 + sweep(105, 50, 2.0), .5, 1.2), 0), (env(sum(np.sin(2 * np.pi * n(k) * t(2.0)) for k in (-12, -11, -5)) * .3, .6, 1.2), 0)), 1.6, .5))

# ---------------------------------------------------------------- music
def tone(f, d, kind):
    tt = t(d)
    if kind == 'pad':
        x = sum(np.sin(2 * np.pi * f * m * tt + p) * a for m, a, p in ((1, 1, 0), (1.004, .8, 1), (2, .3, 2), (3.003, .12, .5), (.5, .35, 0)))
        a = np.minimum(1, tt / (d * .3)) * np.minimum(1, (d - tt) / (d * .35)); return x * a * .35
    if kind == 'harp': return env(np.sin(2 * np.pi * f * tt) + .45 * np.sin(4 * np.pi * f * tt) * np.exp(-5 * tt) + .2 * np.sin(6 * np.pi * f * tt) * np.exp(-9 * tt), .003, 3.2)
    if kind == 'flute':
        v = 1 + .006 * np.sin(2 * np.pi * 5 * tt) * np.minimum(1, tt * 3)
        ph = 2 * np.pi * np.cumsum(f * v) / SR
        return (np.sin(ph) + .22 * np.sin(2 * ph) + .06 * np.sin(3 * ph)) * np.minimum(1, tt / .07) * np.minimum(1, (d - tt) / .12) * .55
    if kind == 'bass': return env(np.sin(2 * np.pi * f * tt) + .4 * np.sin(4 * np.pi * f * tt), .01, 2.2)
    if kind == 'bell': return bell(f, d, 2.6) * .6
    if kind == 'str':
        x = lp(sum(((f * m * tt) % 1) * 2 - 1 for m in (1, 1.005, .996)), 2200) * .3
        return x * np.minimum(1, tt / .03) * np.exp(-2.5 * tt) * np.minimum(1, (d - tt) / .02)


def drum(kind):
    if kind == 'k': return env(sweep(130, 42, .3), .002, 11) * 1.2
    if kind == 't': return env(sweep(200, 95, .28, 'tri'), .002, 11) * .8
    if kind == 's': return env(bp(nz(.1), 3500, 9000), .003, 38) * .22
    return env(bp(nz(.18), 900, 5000), .002, 20) * .5


MODES = dict(maj=(0, 2, 4, 5, 7, 9, 11), dor=(0, 2, 3, 5, 7, 9, 10), min=(0, 2, 3, 5, 7, 8, 10), phr=(0, 1, 4, 5, 7, 8, 10), lyd=(0, 2, 4, 6, 7, 9, 11))


def song(name, root, mode, bpm, chords, lead, arp, drums, seed, bars=16, density=.5):
    if not wanted(name): return
    r = np.random.default_rng(seed); sc = MODES[mode]
    beat = 60 / bpm; L = bars * 4 * beat; buf = np.zeros(at(L) + SR * 6)
    deg = lambda d, o=0: root * 2 ** ((sc[d % 7] + 12 * (d // 7 + o)) / 12)
    def put(x, b, v): o = at(b * beat); buf[o:o + len(x)] += x * v
    motif = [(r.integers(0, 5), r.choice([1, 1, 1.5, .5, 2])) for _ in range(6)]
    for b in range(bars):
        c = chords[(b // 2) % len(chords)] if len(chords) <= 8 else chords[b % len(chords)]
        if b % 2 == 0:
            for k in (0, 2, 4, 6 if b % 4 == 0 else 7): put(tone(deg(c + k, 0), beat * 8.6, 'pad'), b * 4, .13)
        for q in ((0, 2.5) if arp != 'str' else (0, 1, 1.5, 2, 3, 3.5)): put(tone(deg(c, -1), beat * 1.4, 'bass'), b * 4 + q, .32)
        pat = (0, 2, 4, 7, 9, 7, 4, 2)
        for i in range(8):
            if arp == 'str' or r.random() < .8: put(tone(deg(c + pat[(i + (b % 3)) % 8], 0 if arp == 'str' else 1), beat * (1 if arp == 'str' else 2.2), arp), b * 4 + i * .5, .17)
        if b % 8 >= 2 and lead:
            p = 0.0
            for i, (d, l) in enumerate(motif):
                if p + l > 4: break
                if r.random() < density + .3:
                    dd = c + d + (2 if (b % 4 == 3 and i > 2) else 0) + 7
                    put(tone(deg(dd, 0), beat * l * 1.05, lead), b * 4 + p, .2)
                p += l
            if b % 4 == 3: motif = motif[2:] + [(r.integers(0, 6), r.choice([1, .5, 1.5])) for _ in range(2)]
        for i, ch in enumerate(drums):
            if ch != '.': put(drum(ch), b * 4 + i * 4 / len(drums), .38)
    x = buf / np.abs(buf).max()
    wet = verb(x, 2.4, .3)[:len(buf)]
    out = wet[:at(L)].copy(); tail = wet[at(L):]; out[:len(tail)] += tail   # tail wraps so the loop is seamless
    left = out + .12 * np.roll(out, at(.011)); right = out + .12 * np.roll(out, at(.017))
    st = np.stack([left, right], 1); st = st / np.abs(st).max() * .8
    p = f'/tmp/sw_{name}.wav'
    with wave.open(p, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((st * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', p, '-c:a', 'vorbis', '-strict', '-2', '-q:a', '3', f'{ROOT}/music/{name}.ogg'], check=True)
    os.remove(p)


song('title', n(-19), 'dor', 72, (0, 3, 5, 4), 'flute', 'harp', '', 5)
song('meadow', n(-17), 'lyd', 92, (0, 4, 5, 3), 'flute', 'harp', '..s...s.', 12, density=.6)
song('mire', n(-21), 'dor', 78, (0, 1, 0, 6), 'bell', 'harp', 't.....s.', 23)
song('frost', n(-18), 'min', 70, (0, 5, 2, 6), 'bell', 'harp', '', 31)
song('desert', n(-20), 'phr', 96, (0, 1, 0, 6), 'flute', 'harp', 'k..tk.t.', 44, density=.65)
song('gloom', n(-22), 'min', 66, (0, 5, 3, 1), 'flute', 'bell', 'k.......', 52)
song('battle', n(-19), 'min', 138, (0, 5, 3, 4), 'bell', 'str', 'k.s.t.skk.s.tts.', 63)
song('boss', n(-22), 'phr', 152, (0, 1, 5, 4), 'flute', 'str', 'k.skt.skk.kst.tt', 77)
song('sky', n(-15), 'lyd', 104, (0, 4, 1, 5), 'flute', 'harp', 's...s.s.', 88, density=.7)
song('storm', n(-20), 'min', 118, (0, 3, 5, 4), 'str', 'harp', 'k..kt.s.', 93, density=.55)
song('ember', n(-23), 'phr', 84, (0, 1, 3, 1), 'bell', 'harp', 'k..t..k.', 104)
song('forge', n(-19), 'dor', 124, (0, 0, 3, 4), 'bell', 'str', 'k.t.s.t.k.tts.t.', 111, density=.6)
song('paper', n(-14), 'maj', 80, (0, 5, 3, 4), 'harp', 'harp', '......s.', 127, density=.7)
song('archive', n(-18), 'dor', 62, (0, 2, 5, 3), 'bell', 'bell', '', 139, density=.65)
print('audio ok', sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(ROOT) for f in fs) // 1024, 'KB')
