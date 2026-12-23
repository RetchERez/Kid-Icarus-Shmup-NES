"""Fortress rooms (tools/maze.lua dumps): can a flying Pit get from every exit of a room to every other one?"""
import sys, glob
import numpy as np
def label(f):
    L = np.zeros(f.shape, int); n = 0; H, W = f.shape
    for y0, x0 in np.argwhere(f):
        if L[y0, x0]: continue
        n += 1; st = [(y0, x0)]; L[y0, x0] = n
        while st:
            y, x = st.pop()
            for a, b in ((y+1, x), (y-1, x), (y, x+1), (y, x-1)):
                if 0 <= a < H and 0 <= b < W and f[a, b] and not L[a, b]: L[a, b] = n; st.append((a, b))
    return L, n
G = {}; seen = set(); bad = 0; total = 0
for name, files in (('1-4', ['m1']), ('2-4', ['m2', 'm2b']), ('3-4', ['m3', 'm3b'])):
    for f in files:
        for l in open('work/run/%s.txt' % f):
            v = l.split(); room, typ, fl = (int(x, 16) for x in v[:3]); m = np.array([int(x, 16) for x in v[4:]], int)
            pages = [m[:240].reshape(15, 16), m[256:496].reshape(15, 16)]
            B = pages[0] if (pages[0] != 0).sum() > 40 else pages[1]
            S = B >= 0x50; S = np.where((B == 0x68) | (B == 0x69), True, S)
            HEAD = 16 if '-old' in sys.argv else 7                       # sideways head probe (fortresses); up is always 16
            def T(x, y): return int(B[min(14, max(0, y - 2) >> 4), (x & 255) >> 4])
            def S(x, y): t = T(x, y); return 0x50 <= t < 0x70            # sides and up
            def D(x, y): return T(x, y) >= 0x50                          # down
            seenp = {}; L = np.zeros((240, 256), int); n = 0
            def nxt(x, y):
                o = []
                if x < 246 and not S(x + 10, y) and not S(x + 7, y - HEAD): o.append((x + 1, y))
                if x > 6 and not S(x - 2, y) and not S(x + 1, y - HEAD): o.append((x - 1, y))
                if y < 200 and not D(x + 8, y + 8) and not D(x, y + 8): o.append((x, y + 1))
                if y > 17 and not S(x + 4, y - 16): o.append((x, y - 1))
                return o
            def flood(st):
                seen2 = set(st); st = list(st)
                while st:
                    for q in nxt(*st.pop()):
                        if q not in seen2: seen2.add(q); st.append(q)
                return seen2
            # places where the game takes Pit out of the room (the ladder ones are where he touches the ladder)
            ex = {}
            free = lambda x, y: all(T(x + a, y + b) < 0x50 for a, b in ((8, 7), (0, 7), (7, -7), (1, -7), (4, -15)))
            for y in range(15):
                if B[y, 0] == 0x2A: ex['left'] = [(q, y * 16 + 10) for q in (18,) if free(q, y * 16 + 10)]
                if B[y, 15] == 0x2A: ex['right'] = [(q, y * 16 + 10) for q in (228,) if free(q, y * 16 + 10)]
            for x in range(15):
                if B[0, x] == 0x2E or B[1, x] == 0x2E: ex['up'] = [(x * 16 + 12, y) for y in range(24, 64) if free(x * 16 + 12, y)][:1]
                for y in range(10, 15):
                    if B[y, x] == 0x68: ex['down'] = [(x * 16 + 12, y * 16 - 6)]
            want = {k for b, k in ((1, 'up'), (2, 'right'), (4, 'down'), (8, 'left')) if fl & b}; total += 1
            if not want and not ex: continue
            no = [k for k in want if not ex.get(k)]; miss = []
            for k in ex:
                f = flood(ex[k])
                miss += [k + '->' + j for j in ex if j != k and not any(abs(x - u) <= 2 and abs(y - v) <= 3 for u, v in ex[j] for x in range(u - 2, u + 3) for y in range(v - 3, v + 4) if (x, y) in f)]
            for k in ex:
                G[name, room, k] = [j for j in ex if k + '->' + j not in miss]
            if no or miss:
                bad += 1; print(name, 'room %02X type %02X' % (room, typ), 'no exit spot', no, 'cannot go', miss)
                if '-v' in sys.argv and typ not in seen: seen.add(typ); print('\n'.join(' '.join('%02X' % q for q in r) for r in B[:12]))
print(total, 'rooms,', bad, 'to look at')

# the whole maze: start -> boss room, and from every place Pit can get to there is still a way to the boss
STEP = {'left': (-1, 'right'), 'right': (1, 'left'), 'up': (-8, 'down'), 'down': (8, 'up')}
for name, boss in (('1-4', 0x37), ('2-4', 0x2E), ('3-4', 0x07)):
    def go(node):
        out = []
        for j in G.get((name,) + node, []):
            d, side = STEP[j]; r = node[0] + d
            if r == boss: out.append('BOSS')
            elif (name, r, side) in G: out.append((r, side))
            else: print('  ', name, 'room %02X exit %s leads nowhere' % (node[0], j))
        return out
    start = [(r, k) for n, r, k in G if n == name and r == 0x1B]; seen3 = set(start); st = list(start)
    while st:
        q = st.pop()
        if q == 'BOSS': continue
        for u in go(q):
            if u not in seen3: seen3.add(u); st.append(u)
    good = {'BOSS'}; ch = True
    while ch:
        ch = False
        for q in seen3:
            if q not in good and any(u in good for u in go(q)): good.add(q); ch = True
    rooms = {q[0] for q in seen3 if q != 'BOSS'}; al = {r for n, r, k in G if n == name}
    print(name, 'boss reached:', 'BOSS' in seen3, '| rooms reached %d of %d' % (len(rooms), len(al)), 'missing', ['%02X' % r for r in sorted(al - rooms)], '| dead ends:', [('%02X' % q[0], q[1]) for q in seen3 if q not in good])
    # a tour through every room (for tools/tour.lua): nearest room not seen yet, two halves
    from collections import deque
    def path(cur, want):
        dq = deque([(cur, [])]); se = {cur}
        while dq:
            q, p = dq.popleft()
            for j in G.get((name,) + q, []):
                d, side = STEP[j]; r = q[0] + d
                if r == boss: continue
                u = (r, side)
                if (name,) + u in G and u not in se:
                    if r in want: return u, p + [j]
                    se.add(u); dq.append((u, p + [j]))
        return None
    st0 = [k for n, r, k in G if n == name and r == 0x1B]
    order = sorted(al - {0x1B, boss}); parts = 2 if name == '1-4' else 4
    for part in range(parts):
        want = set(order[part::1][:0]) or {r for r in order if ((r & 7) // 4 + (2 if parts == 4 and r >= 0x20 else 0)) == part}; cur = (0x1B, st0[0] if 'left' not in st0 else 'left'); tour = []
        while want:
            z = path(cur, want)
            if not z: print(name, 'tour cannot reach', ['%02X' % r for r in want]); break
            cur, p = z; want.discard(cur[0]); tour += ['%s' % j for j in p]
        open('work/routes/tour_%s_%d.txt' % (name, part), 'w').write(' '.join(tour)); print(name, part, len(tour), 'moves')
