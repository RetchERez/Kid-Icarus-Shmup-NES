"""Enemy rosters per world -> src/kinds_w1..3.inc (tables of the enemy engine, index = the game's own enemy number).
Frames, colours and sizes are the original's (recorded with tools/kind.lua); spawn style = how it enters."""
import os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
def q(a, b, c, d, at, m=0):  # 16 x 16 facing left
    return [(-8, a, at, -4), (-8, b, at ^ m, 4), (0, c, at, -4), (0, d, at ^ m, 4)]
H = 0x40
NONE = []
SHARED = {
 'shm0': [(-8, 0x8B, 2, 0), (0, 0x8D, 2, 0)], 'shm1': [(-8, 0x8A, 2, 0), (0, 0x8C, 2, 0)],
 'rea0': [(-16, 0x70, 2, -4), (-16, 0x71, 2, 4), (-8, 0x72, 2, -4), (-8, 0x73, 2, 4), (0, 0x74, 2, -4), (0, 0x75, 2, 4)],
 'rea1': [(-16, 0xB0, 2, -4), (-16, 0xB1, 2, 4), (-8, 0xB2, 2, -4), (-8, 0xB3, 2, 4), (0, 0xB4, 2, -4), (0, 0xB5, 2, 4)],
 'rpt0': [(0, 0x78, 2, -4), (0, 0x79, 2, 4)], 'rpt1': [(0, 0x7A, 2, -4), (0, 0x7B, 2, 4)],
 'hrt': [(0, 0x27, 1, 0)], 'harp': [(-8, 0x3D, 0, -4), (-8, 0x3D, H, 3), (0, 0x4D, 0, -4), (0, 0x4D, H, 3)],
 'chal': [(-8, 0x48, 1, 0), (0, 0x58, 1, 0)]}
def K(do, fr, hp=1, hw=6, hh=6, cy=0, score=1, heart=1, dmg=6, pick=0, n=0, gap=20, style=0, spd=16, wait=60):
    return dict(do=do, fr=fr, hp=hp, hw=hw, hh=hh, cy=cy, score=score, heart=heart, dmg=dmg, pick=pick, n=n, gap=gap, style=style, spd=spd, wait=wait)
RIGHT, RAND, DROP, FLOOR, RISE, ROCK = range(6)
S = SHARED
COMMON = {
 1: K('DoReapette', (S['rpt0'], S['rpt1']), 1, 6, 4, 4, 2, 1, 11),
 2: K('DoShemum', (S['shm0'], S['shm1']), 1, 3, 7, 0, 1, 1, 6, n=2, gap=40, style=DROP, spd=8, wait=40),
 11: K('DoItem', (S['harp'], S['harp']), 1, 6, 8, pick=1, heart=0, dmg=0), 12: K('DoItem', (S['chal'], S['chal']), 1, 4, 8, pick=1, heart=0, dmg=0),
 13: K('DoReaper', (S['rea0'], S['rea1']), 8, 7, 11, -4, 10, 10, 11),
 15: K('DoHeart', (S['hrt'], S['hrt']), 1, 4, 4, 4, 0, 0, 0, pick=1)}
MON = q(0xD0, 0xD1, 0xD2, 0xD3, 3)
W = {
 1: {**COMMON,
  3: K('DoNettler', ([(0, 0xEB, 3, -4), (0, 0xEC, 3, 4)],) * 2, 2, 7, 4, 4, 1, 1, 6),
  5: K('DoKeron', (q(0xC0, 0xC1, 0xC2, 0xC3, 3), q(0xC4, 0xC5, 0xC6, 0xC7, 3)), 2, 7, 7, 0, 3, 5, 6, n=2, gap=70, style=FLOOR, spd=20, wait=60),
  8: K('DoMonoeye', (MON, MON), 2, 7, 7, 0, 3, 5, 6, n=3, gap=14, style=RIGHT, spd=20, wait=60),
  10: K('DoWave', (q(0xD4, 0xD4, 0xD5, 0xD5, 3, H), q(0xD6, 0xD6, 0xD7, 0xD7, 3, H)), 1, 7, 7, 0, 3, 5, 6, n=4, gap=16, style=RIGHT, spd=18, wait=70)},
 2: {**COMMON,
  3: K('DoRise', ([(0, 0xEC, 3, -4), (0, 0xEC, 3 | H, 4)], [(-8, 0xEE, 3, -4), (-8, 0xEE, 3 | H, 4), (0, 0xEF, 3, -4), (0, 0xEF, 3 | H, 4)]), 3, 7, 7, 0, 3, 5, 7, n=2, gap=70, style=RISE, wait=60),
  4: K('DoRock', (q(0xCC, 0xCD, 0xCE, 0xCF, 0),) * 2, 2, 7, 7, 0, 1, 1, 8, n=3, gap=45, style=ROCK, wait=40),
  5: K('DoSwoop', (q(0xD0, 0xD1, 0xD4, 0xD5, 3), q(0xD2, 0xD3, 0xD6, 0xD7, 3)), 1, 7, 7, 0, 3, 5, 7, n=3, gap=40, style=RAND, spd=14, wait=60),
  7: K('DoKeron', (q(0xD8, 0xD9, 0xDC, 0xDD, 0), q(0xDA, 0xDB, 0xDE, 0xDF, 0)), 2, 7, 7, 0, 3, 5, 7, n=2, gap=60, style=FLOOR, spd=24, wait=60),
  8: K('DoWave', (q(0xF0, 0xF1, 0xF2, 0xF3, 3),) * 2, 1, 7, 7, 0, 3, 5, 7, n=4, gap=14, style=RIGHT, spd=20, wait=70),
  9: K('DoGiant', ([(-16, 0xE2, 2, -4), (-16, 0xE3, 2, 4), (-8, 0xE4, 2, -4), (-8, 0xE5, 2, 4), (0, 0xE6, 2, -4), (0, 0xE7, 2, 4)],
                   [(-16, 0xE2, 2, -4), (-16, 0xE3, 2, 4), (-8, 0xE8, 2, -4), (-8, 0xE9, 2, 4), (0, 0xEA, 2, -4), (0, 0xEB, 2, 4)]), 6, 7, 11, -4, 10, 10, 11, n=1, style=FLOOR, spd=8, wait=100),
  10: K('DoFloat', ([(-8, 0xCA, 2, -4), (-8, 0xCB, 2, 4), (0, 0xCB, 0xC2, -4), (0, 0xCB, 0x82, 4)],) * 2, 3, 7, 7, 0, 3, 5, 7, n=2, gap=70, style=RAND, spd=10, wait=60),
  14: K('DoBullet', ([(0, 0xF5, 2, 0)],) * 2, 1, 2, 2, 4, 0, 0, 6)},
 3: {**COMMON,
  3: K('DoRise', ([(0, 0xCA, 3, -4), (0, 0xCA, 3 | H, 4)], [(-8, 0xCC, 3, -4), (-8, 0xCC, 3 | H, 4), (0, 0xCD, 3, -4), (0, 0xCD, 3 | H, 4)]), 3, 7, 7, 0, 3, 5, 8, n=2, gap=70, style=RISE, wait=60),
  4: K('DoReapette', ([(0, 0xC8, 2, 0)], [(0, 0xC9, 2, 0)]), 1, 3, 3, 4, 1, 1, 6),
  7: K('DoKeron', (q(0xD8, 0xD9, 0xDC, 0xDD, 2), q(0xDA, 0xDB, 0xDE, 0xDF, 2)), 2, 7, 7, 0, 3, 5, 8, n=2, gap=60, style=FLOOR, spd=24, wait=60),
  8: K('DoWave', (q(0xEA, 0xEA, 0xEC, 0xEC, 2, H), q(0xEB, 0xEB, 0xED, 0xED, 2, H)), 1, 7, 7, 0, 3, 5, 8, n=4, gap=14, style=RIGHT, spd=20, wait=70),
  10: K('DoShemum', (q(0xE0, 0xE1, 0xE2, 0xE3, 3), q(0xE4, 0xE5, 0xE6, 0xE7, 3)), 2, 7, 7, 0, 3, 5, 8, n=3, gap=40, style=DROP, spd=12, wait=60),
  11: K('DoSpawner', (q(0xC0, 0xC1, 0xC4, 0xC5, 3), q(0xC2, 0xC3, 0xC6, 0xC7, 3)), 5, 7, 7, 0, 10, 10, 8, n=1, style=RIGHT, spd=20, wait=120),
  12: K('DoSwoop', ([(-8, 0xD0, 2, -8), (-8, 0xD1, 2, 0), (-8, 0xD2, 2, 8), (0, 0xD3, 2, -8), (0, 0xD4, 2, 0)],
                    [(-8, 0xD5, 2, -8), (-8, 0xD6, 2, 0), (-8, 0xD7, 2, 8), (0, 0xD3, 2, -8), (0, 0xD4, 2, 0)]), 3, 9, 7, 0, 5, 10, 11, n=2, gap=70, style=RAND, spd=18, wait=60),
  14: K('DoBullet', ([(0, 0xA9, 1, 0)],) * 2, 1, 2, 2, 4, 0, 0, 7)}}
W[3][9] = W[3].pop(11); W[3][11] = COMMON[11]     # the engine keeps 11 for the harp: the sky's kind 11 is 9 here
REMAP = {3: {11: 9}}                               # used by tools/stages.py for the group tables
def write():
    for w, T in W.items():
        k = [T.get(i) or K('DoNone', (NONE, NONE), heart=0) for i in range(16)]
        L = ['; generated by tools/kinds.py']
        by = lambda name, f: L.append('%s: .byte %s' % (name, ', '.join('$%02X' % (f(x) & 255) for x in k)))
        L.append('KindLo: .byte ' + ', '.join('<' + x['do'] for x in k)); L.append('KindHi: .byte ' + ', '.join('>' + x['do'] for x in k))
        for n, f in (('KindPick', 'pick'), ('KindHP', 'hp'), ('KindHW', 'hw'), ('KindHH', 'hh'), ('KindCY', 'cy'), ('KindScore', 'score'), ('KindHeart', 'heart'),
                     ('KindN', 'n'), ('KindGap', 'gap'), ('KindStyle', 'style'), ('KindSpd', 'spd'), ('KindWait', 'wait')): by(n, lambda x, f=f: x[f])
        L.append('FrameLo: .byte ' + ', '.join('<Fr%d_%d' % (i, j) for i in range(16) for j in (0, 1)))
        L.append('FrameHi: .byte ' + ', '.join('>Fr%d_%d' % (i, j) for i in range(16) for j in (0, 1)))
        for i, x in enumerate(k):
            for j in (0, 1):
                f = x['fr'][j]; L.append('Fr%d_%d: .byte %d' % (i, j, len(f)) + ''.join(',' + ','.join('$%02X' % (v & 255) for v in s) for s in f))
        L.append('.macro DamageTable\n        .byte ' + ', '.join(str(x['dmg']) for x in k) + '\n.endmacro')
        open(os.path.join(ROOT, 'src', 'kinds_w%d.inc' % w), 'w').write('\n'.join(L) + '\n')
if __name__ == '__main__': write()
