# The wizard, in every outfit, and the later staves. Run: modelz build tools/models_hero.py
# Elbows, knees, hat tip and cape hem are groups of their own; rig.gd hangs them from the limb above.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit
_name = kit._name

J = {'body': (0, .62, 0), 'skirt': (0, .66, 0), 'head': (0, 1.13, 0), 'hat': (0, 1.80, -.02), 'arm_l': (-.27, 1.0, 0), 'arm_r': (.27, 1.0, 0),
     'fore_l': (-.36, .76, .02), 'fore_r': (.36, .76, .02), 'leg_l': (-.13, .56, 0), 'leg_r': (.13, .56, 0), 'shin_l': (-.13, .32, 0), 'shin_r': (.13, .32, 0),
     'cape': (0, 1.05, -.2), 'cape2': (0, .68, -.34), 'ring': (0, 1.62, 0)}


def wizard(name, robe, dark, trim, cape, skin='#f0b98d', hair='#7a3b1d', boot='#5a3420', glow='#8ff2ff', hat='point', extra=None, eye='#20242e', eye_glow=0):
    # torso, belt and mantle
    V('body', [(0, .58), (.25, .58), (.27, .66), (.25, .84), (.27, 1.0), (.17, 1.12), (0, 1.13)], (0, 0, 0), robe, seg=14)
    B('body', (.10, .46, .05), (0, .86, .245), trim, .05, rot=(-3, 0, 0), bev=.015)
    T('body', .275, .042, (0, .66, 0), '#6b3f22', seg=16)
    B('body', (.15, .13, .06), (0, .66, .29), trim, .35, bev=.02)
    B('body', (.13, .16, .10), (-.25, .60, .13), '#8a5632', rot=(0, -35, 0), bev=.03)
    C('body', .045, .13, (.24, .60, .16), glow, e=.8, seg=7)
    C('body', .025, .05, (.24, .69, .16), '#8a5632', seg=6)
    B('body', (.20, .25, .08), (.27, .56, -.10), '#7d2f3a', rot=(0, 70, 0), bev=.02)
    V('body', [(0, 1.02), (.35, .90), (.37, .95), (.24, 1.13), (0, 1.15)], (0, 0, 0), cape, seg=14)
    T('body', .355, .022, (0, .93, 0), trim, seg=16)
    Q('body', .055, .15, (0, 1.0, .31), glow, 1)
    # skirt of the robe, split so the legs show
    V('skirt', [(0, .66), (.25, .66), (.33, .46), (.41, .27), (.37, .25), (.24, .50), (0, .60)], (0, 0, 0), robe, seg=14)
    T('skirt', .395, .028, (0, .265, 0), trim, seg=18)
    B('skirt', (.17, .36, .03), (0, .455, .34), dark, rot=(-20, 0, 0), bev=.01)
    for s in (-1, 1):
        B('skirt', (.05, .36, .03), (s * .21, .455, .28), trim, .05, rot=(-20, s * 32, 0))
    # head
    S('head', (.48, .46, .45), (0, 1.36, .01), skin, seg=14)
    S('head', (.52, .38, .38), (0, 1.43, -.10), hair, seg=11)
    for s in (-1, 1):
        S('head', (.11, .20, .13), (s * .225, 1.36, .05), hair, seg=7)
        S('head', (.085, .11, .05), (s * .10, 1.37, .215), '#ffffff', .1, seg=8)
        S('head', (.06, .085, .05), (s * .10, 1.365, .235), eye, eye_glow, seg=7)
        S('head', .02, (s * .10 + .015, 1.39, .262), '#ffffff', .8, seg=5)
        B('head', (.11, .025, .03), (s * .10, 1.455, .225), hair, rot=(0, 0, -s * 10))
        S('head', (.07, .10, .06), (s * .245, 1.33, .0), skin, seg=6)
    S('head', .085, (0, 1.31, .245), '#e39f72' if skin == '#f0b98d' else skin, seg=7)
    B('head', (.10, .02, .02), (0, 1.245, .215), '#a85a45')
    # hat
    if hat == 'point':
        V('head', [(0, 1.52), (.57, 1.47), (.59, 1.51), (.29, 1.57), (.25, 1.80), (0, 1.82)], (0, 0, -.01), robe, seg=16)
        T('head', .285, .04, (0, 1.60, -.01), trim, .1, seg=16)
        Q('head', .065, .19, (0, 1.62, .28), glow, 1)
        V('hat', [(0, 1.76), (.25, 1.78), (.17, 1.98), (.12, 2.10), (0, 2.12)], (0, 0, -.01), robe, seg=12)
        K('hat', .125, .36, (.0, 2.18, -.12), robe, rot=(-52, 0, 0), seg=10)
        S('hat', .10, (0, 2.29, -.27), trim, .7, seg=7)
        B('hat', (.13, .12, .02), (.10, 1.90, .175), dark, rot=(-18, 26, 12))
    elif hat == 'wide':
        V('head', [(0, 1.53), (.70, 1.43), (.72, 1.47), (.32, 1.58), (.24, 1.78), (0, 1.84)], (0, 0, 0), robe, seg=16)
        T('head', .30, .045, (0, 1.61, 0), '#8a5632', seg=16)
        for i in range(3):
            K('hat', .06, .55, (.20 + i * .03, 1.92 + i * .03, -.14 - i * .07), (trim, '#ffffff', trim)[i], .1, rot=(-28 - i * 12, 0, -24), seg=5)
        for i in range(5):
            t = .5 + i * .5
            S('head', .11, (math.cos(t) * .31, 1.63, math.sin(t) * .31), ('#ff8fb1', '#ffe27a', '#ffffff')[i % 3], .3, seg=6)
    elif hat == 'fur':
        V('head', [(0, 1.50), (.33, 1.50), (.35, 1.64), (.25, 1.80), (0, 1.84)], (0, 0, 0), robe, seg=14)
        T('head', .32, .09, (0, 1.54, 0), '#ffffff', seg=14)
        for i, (x, a, h) in enumerate(((0, 0, .5), (.14, -24, .36), (-.14, 24, .36))):
            Q('hat', .07, h, (x, 1.86, .0), glow, .8).rotate(0, 0, a)
    elif hat == 'sun':
        V('head', [(0, 1.50), (.27, 1.50), (.29, 1.66), (.17, 1.98), (0, 2.02)], (0, 0, 0), robe, seg=14)
        T('head', .285, .045, (0, 1.55, 0), trim, .3, seg=16)
        T('hat', .40, .035, (0, 1.78, -.22), trim, 1, axis='z', seg=20)
        for i in range(10):
            t = i * .628
            K('hat', .05, .24, (math.cos(t) * .53, 1.78 + math.sin(t) * .53, -.22), trim, .9, rot=(0, 0, math.degrees(t) - 90), seg=4)
        S('head', .13, (0, 1.72, .22), glow, 1, seg=8)
    elif hat == 'hood':
        V('head', [(0, 1.15), (.30, 1.16), (.35, 1.36), (.30, 1.60), (.15, 1.78), (0, 1.84)], (0, 0, -.09), robe, seg=14)
        K('hat', .17, .52, (0, 1.88, -.24), robe, rot=(-50, 0, 0), seg=9)
        T('head', .27, .035, (0, 1.40, .10), trim, .2, axis='z', seg=18)
        T('hat', .17, .035, (0, 1.96, .02), glow, 1, axis='z', seg=14)
        S('hat', .22, (.07, 2.0, .02), robe, seg=8)
    elif hat == 'wing':
        T('head', .27, .035, (0, 1.53, 0), trim, .6, seg=18)
        Q('head', .06, .2, (0, 1.58, .27), glow, 1)
        S('head', (.50, .32, .46), (0, 1.55, -.05), hair, seg=11)
        K('hat', .13, .62, (0, 1.50, -.38), hair, rot=(-118, 0, 0), seg=8)
        for s in (-1, 1):
            for k in range(3):
                B('head', (.05, .34 - k * .07, .13), (s * (.29 + k * .045), 1.68 - k * .05, -.05 - k * .07), '#ffffff', .15, rot=(-24 - k * 14, 0, -s * (16 + k * 12)), bev=.02)
    elif hat == 'horn':
        V('head', [(0, 1.46), (.29, 1.47), (.30, 1.60), (.20, 1.74), (0, 1.78)], (0, 0, -.02), dark, seg=12)
        T('head', .29, .045, (0, 1.50, -.01), trim, .4, seg=16)
        for s in (-1, 1):
            K('head', .09, .40, (s * .30, 1.72, -.04), '#2a2026', rot=(-10, 0, -s * 34), seg=7)
            K('head', .06, .32, (s * .43, 1.98, -.09), glow, .8, rot=(-14, 0, -s * 10), seg=6)
        for i in range(5):
            K('hat', .09, .42 - abs(i - 2) * .07, ((i - 2) * .085, 1.94 - abs(i - 2) * .04, -.08), ('#ff6a2a', '#ffc24a')[i % 2], 1, rot=(-12, 0, -(i - 2) * 9), seg=5)
    elif hat == 'star':
        V('head', [(0, 1.52), (.66, 1.50), (.68, 1.54), (.30, 1.58), (.26, 1.80), (0, 1.82)], (0, 0, 0), robe, seg=18)
        T('head', .665, .025, (0, 1.52, 0), trim, .6, seg=22)
        V('hat', [(0, 1.76), (.26, 1.78), (.14, 2.14), (.07, 2.36), (0, 2.42)], (0, 0, 0), robe, seg=12)
        Q('hat', .08, .24, (0, 2.48, 0), glow, 1)
        for i in range(9):
            t, y = i * 2.4, 1.62 + i * .06
            S('hat' if y > 1.8 else 'head', .045, (math.cos(t) * (.28 - i * .016), y, math.sin(t) * (.28 - i * .016)), '#ffffff', 1, seg=5)
        for i in range(4):
            t = i * 1.5708
            S('ring', .09 + .03 * (i % 2), (math.cos(t) * .84, 1.66, math.sin(t) * .84), (glow, trim)[i % 2], 1, seg=7)
    # arms: a slim upper sleeve, then a wide cuff
    for sd, s in (('l', -1), ('r', 1)):
        S('arm_' + sd, (.21, .20, .21), (s * .285, .99, 0), robe, seg=9)
        C('arm_' + sd, .078, .28, (s * .325, .875, .01), robe, r2=.09, rot=(0, 0, s * 15), seg=9)
        C('fore_' + sd, .15, .22, (s * .375, .655, .025), robe, r2=.085, rot=(0, 0, s * 5), seg=10)
        T('fore_' + sd, .14, .028, (s * .384, .55, .025), trim, .1, seg=12)
        S('fore_' + sd, (.14, .15, .15), (s * .388, .495, .03), skin, seg=8)
        S('fore_' + sd, .055, (s * .335, .50, .08), skin, seg=5)
    for sd, s in (('l', -1), ('r', 1)):
        C('leg_' + sd, .085, .27, (s * .13, .44, 0), dark, r2=.10, seg=8)
        C('shin_' + sd, .095, .20, (s * .13, .23, 0), boot, r2=.085, seg=8)
        T('shin_' + sd, .10, .025, (s * .13, .315, 0), trim, seg=10)
        S('shin_' + sd, (.19, .15, .33), (s * .13, .075, .055), boot, seg=9)
        B('shin_' + sd, (.17, .035, .32), (s * .13, .018, .05), '#2a1c16', bev=.01)
    # cape in two pieces, so it can ripple
    B('cape', (.50, .42, .045), (0, .87, -.27), cape, rot=(20, 0, 0), bev=.015)
    B('cape2', (.62, .46, .045), (0, .47, -.42), cape, rot=(20, 0, 0), bev=.015)
    B('cape2', (.64, .05, .055), (0, .265, -.495), trim, .1, rot=(20, 0, 0))
    if extra:
        extra()
    done('wizard_' + name, J)


def leaves():
    for i in range(7):
        t = i * .9
        K('body', .09, .22, (math.cos(t) * .33, .95, math.sin(t) * .30), ('#5fae3f', '#8fd05a')[i % 2], rot=(math.sin(t) * 105, 0, -math.cos(t) * 105), seg=4)


def fur():
    T('body', .28, .10, (0, 1.05, 0), '#ffffff', seg=14)
    for s in (-1, 1):
        T('fore_l' if s < 0 else 'fore_r', .13, .05, (s * .384, .55, .025), '#ffffff', seg=10)


def sunny():
    for s in (-1, 1):
        S('arm_l' if s < 0 else 'arm_r', (.30, .14, .30), (s * .31, 1.06, 0), '#ffd166', .3, seg=9)
    B('skirt', (.12, .40, .025), (0, .44, .365), '#ffd166', .35, rot=(-20, 0, 0))


def moony():
    for i in range(6):
        t = i * 1.047
        K('skirt', .09, .22, (math.cos(t) * .38, .20, math.sin(t) * .38), '#1d1630', rot=(180, 0, 0), seg=5)


def feathers():
    for s in (-1, 1):
        for k in range(4):
            B('arm_l' if s < 0 else 'arm_r', (.05, .30 - k * .04, .12), (s * (.38 + k * .035), 1.04 - k * .055, -.07 - k * .03), ('#ffffff', '#ffe6a0')[k % 2], .1, rot=(-30, 0, -s * (58 + k * 12)), bev=.015)


def plates():
    for s in (-1, 1):
        g = 'arm_l' if s < 0 else 'arm_r'
        S(g, (.34, .22, .34), (s * .32, 1.06, 0), '#3a2a2e', seg=8)
        K(g, .07, .26, (s * .40, 1.22, 0), '#ff6a2a', 1, rot=(0, 0, -s * 24), seg=5)
    for i in range(3):
        B('body', (.34 - i * .05, .06, .06), (0, .98 - i * .09, .25), '#3a2a2e', bev=.02)


def cosmos():
    for i in range(12):
        t = i * 2.4
        r, y = (.34, .42) if i % 2 else (.37, .34)
        S('skirt', .04, (math.cos(t) * r, y, math.sin(t) * r), '#ffffff', 1, seg=5)
    for i in range(6):
        S('cape2', .05, (-.22 + .09 * i, .36 + .05 * (i * 3 % 5), -.475 + .018 * (i * 3 % 5)), '#ffe27a', 1, seg=5)


wizard('apprentice', '#2f5a9c', '#22365e', '#ffb43a', '#d2472f')
wizard('greenward', '#4a8f3f', '#2f5a34', '#e8c46a', '#7a5a34', hair='#c96a2a', hat='wide', glow='#c8ff8a', extra=leaves)
wizard('frostweave', '#8fcdea', '#4f7fae', '#e9f6ff', '#3f6fa8', hair='#e9f0f5', hat='fur', glow='#9ff4ff', boot='#5f7f9f', extra=fur)
wizard('sunpriest', '#f4ead2', '#c98f45', '#ffc23a', '#e2632f', hair='#3a241c', skin='#a86b48', hat='sun', glow='#ffe27a', boot='#a8693a', extra=sunny)
wizard('nightshade', '#3d2a5c', '#231a38', '#b46bff', '#5a1f4a', hair='#1d1626', skin='#cdb6d6', hat='hood', glow='#e08bff', boot='#2a2036', extra=moony, eye='#d07bff', eye_glow=.9)
wizard('skydancer', '#f7f0da', '#8fb8d8', '#f0c04a', '#9fd8f0', hair='#f0d27a', hat='wing', glow='#8ff2ff', boot='#c9a25a', extra=feathers)
wizard('emberlord', '#5c1f24', '#2a1a1e', '#ff8a3a', '#8f1f1a', hair='#1c1416', skin='#d9956c', hat='horn', glow='#ffc24a', boot='#2f2226', extra=plates, eye='#ff7a2a', eye_glow=.9)
wizard('starwright', '#232a5e', '#151a3c', '#ffd166', '#3a2f7a', hair='#dfe6ff', skin='#e8bfa0', hat='star', glow='#a8c8ff', boot='#2a2f56', extra=cosmos)


def staff(name, wood, fn, h=1.55):
    C('m', .036, h, (0, 0, 0), wood, seg=7)
    for y in (-.25, .1):
        T('m', .042, .014, (0, y, 0), '#ffd166', .2, seg=8)
    K('m', .05, .14, (0, -h / 2 - .02, 0), '#c9a13b', rot=(180, 0, 0), seg=6)
    fn(h / 2)
    done('staff_' + name)


def windreed(y):
    for i in range(3):
        T('m', .10 + i * .06, .018, (0, y + .10 + i * .10, 0), ('#e8fff4', '#b8ffe0', '#7ff0c0')[i], .7, rot=(16 * (i - 1), 0, 14), seg=16)
    S('m', .12, (0, y + .22, 0), '#ffffff', 1, seg=8)
    for s in (-1, 1):
        B('m', (.03, .40, .10), (s * .14, y + .05, 0), '#ffffff', .2, rot=(0, 0, -s * 28), bev=.01)


def thundermaul(y):
    B('m', (.50, .28, .28), (0, y + .14, 0), '#6a5a9c', bev=.05)
    for s in (-1, 1):
        B('m', (.07, .34, .34), (s * .25, y + .14, 0), '#c9b4ff', .1, bev=.03)
    for z in (-.15, .15):
        B('m', (.07, .16, .02), (.03, y + .19, z), '#ffe95c', 1, rot=(0, 0, 24))
        B('m', (.07, .16, .02), (-.03, y + .08, z), '#ffe95c', 1, rot=(0, 0, 24))


def prismrod(y):
    K('m', .19, .34, (0, y + .22, 0), '#ffd0f4', .6, seg=3)
    for i, col in enumerate(('#ff6a7a', '#ffe95c', '#7ff0a0', '#7fb6ff', '#d08bff')):
        B('m', (.028, .028, .34), (-.08 + i * .04, y + .20, -.18), col, 1, rot=(-12 + i * 6, 0, 0))
    T('m', .23, .02, (0, y + .22, 0), '#ffffff', .7, axis='z', seg=16)


def cinderbrand(y):
    S('m', (.30, .34, .30), (0, y + .10, 0), '#2a2022', seg=7)
    for i in range(4):
        t = i * 1.5708
        S('m', .10, (math.cos(t) * .12, y + .12, math.sin(t) * .12), '#ff7a2f', 1, seg=6)
        K('m', .07, .42, (math.cos(t) * .09, y + .40, math.sin(t) * .09), ('#ff6a2a', '#ffc24a')[i % 2], 1, rot=(math.sin(t) * 12, 0, -math.cos(t) * 12), seg=5)


def gearstaff(y):
    T('m', .20, .05, (0, y + .22, 0), '#d9a441', .1, axis='z', seg=16)
    for i in range(8):
        t = i * .7854
        B('m', (.09, .09, .08), (math.cos(t) * .27, y + .22 + math.sin(t) * .27, 0), '#d9a441', rot=(0, 0, math.degrees(t)))
    S('m', .20, (0, y + .22, 0), '#7ff4ff', 1, seg=9)
    B('m', (.02, .16, .20), (0, y + .28, 0), '#3a2c20')


def quillstaff(y):
    K('m', .06, .30, (0, y + .05, 0), '#ffd166', .5, seg=6)
    for i in range(7):
        w = .28 - abs(i - 3) * .045
        B('m', (w, .10, .02), (.02 + i * .018, y + .22 + i * .10, 0), ('#ffffff', '#eaf0ff')[i % 2], .3, rot=(0, 0, -16), bev=.008)
    C('m', .018, .85, (.07, y + .45, .0), '#ffd166', e=.4, rot=(0, 0, -10), seg=5)
    S('m', .11, (0, y - .05, 0), '#ff3f5f', 1, seg=8)


for n_, w_, f_ in (('windreed', '#cdbb8a', windreed), ('thundermaul', '#4a3f6b', thundermaul), ('prismrod', '#f0dff0', prismrod), ('cinderbrand', '#2f2324', cinderbrand),
                   ('gearstaff', '#8a5f2f', gearstaff), ('quillstaff', '#1d1a30', quillstaff)):
    staff(n_, w_, f_)
save('models_hero')
