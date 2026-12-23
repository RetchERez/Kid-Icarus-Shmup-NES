"""A safe way through every stage (or from screen N on) -> work/routes/W-S_N.txt for tools/play.lua (ROUTE=...).
Layered search over the scroll in 4 px steps with Pit's real box and speed; prefers open space and x near 80."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); ROOT = os.path.join(HERE, '..')
import convert, stages
def route(B, scr):
    B = B[:, scr * 16:]; F = convert.pitfree(convert.hard(B)); ny, nx = F.shape; hi = 45; end = (B.shape[1] - 16) * 4
    start = convert.startpos(B)
    room = np.zeros(F.shape, np.float32)              # penalty near walls
    for d, c in ((1, 6), (2, 3), (3, 1)):
        for dy, dx in ((d, 0), (-d, 0), (0, d), (0, -d), (d, d), (-d, d)):
            room += c * ~np.roll(np.roll(F, dy, 0), dx, 1)
    # doors into rooms: keep away, the run is about the stage
    for y, x in np.argwhere((B >= 0x20) & (B < 0x30) & (B != convert.EXIT)):
        room[max(0, y * 4 - 4):y * 4 + 9, max(0, x * 4 - 5):x * 4 + 6] += 400
    px = np.abs(np.arange(hi + 1) - 20) * 0.15; INF = 1e9
    cost = np.full((ny, hi + 1), INF, np.float32); cost[start[1] // 4, start[0] // 4] = 0; back = []
    moves = [(dy, dx) for dy in range(-2, 3) for dx in range(-2, 3)]
    for cam in range(1, end + 1):
        best = np.full_like(cost, INF); arg = np.zeros(cost.shape, np.int8)
        for i, (dy, dx) in enumerate(moves):
            c = np.full_like(cost, INF)
            c[max(0, dy):ny + min(0, dy), max(0, dx):hi + 1 + min(0, dx)] = cost[max(0, -dy):ny + min(0, -dy), max(0, -dx):hi + 1 + min(0, -dx)] + (abs(dy) + abs(dx)) * 0.3
            m = c < best; best[m] = c[m]; arg[m] = i
        v = F[:, cam:cam + hi + 1]; best[~v] = INF; best[:, :5] = INF
        best = best + room[:, cam:cam + hi + 1] + px; best[best > INF / 2] = INF
        if best.min() >= INF: return None, cam * 4
        cost = best; back.append(arg)
    # last screen: walk on to the exit door
    view = F[:, end:end + 56]; W = B.shape[1]; goal = None
    from collections import deque
    y, x = np.unravel_index(int(np.argmin(cost)), cost.shape); path = [(int(x), int(y))]
    for arg in reversed(back):
        dy, dx = moves[arg[y, x]]; y, x = y - dy, x - dx; path.append((int(x), int(y)))
    path.reverse(); y, x = path[-1][1], path[-1][0]; prev = {(y, x): None}; q = deque([(y, x)])
    while q:
        c = q.popleft()
        if any(B[max(0, yy) // 16, min(W - 1, (end * 4 + c[1] * 4 + n) // 16)] == convert.EXIT for yy in (c[0] * 4, c[0] * 4 - 8) for n in (4, 14)): goal = c; break
        for dy, dx in ((0, 1), (1, 0), (-1, 0), (0, -1)):
            n = (c[0] + dy, c[1] + dx)
            if 0 <= n[0] < ny and 0 <= n[1] < view.shape[1] and view[n] and n not in prev: prev[n] = c; q.append(n)
    tail = []
    while goal: tail.append((goal[1], goal[0])); goal = prev[goal]
    return (start, path, tail[::-1]), end * 4
if __name__ == '__main__':
    os.makedirs(os.path.join(ROOT, 'work', 'routes'), exist_ok=True); step = int(sys.argv[1]) if len(sys.argv) > 1 else 4
    from concurrent.futures import ProcessPoolExecutor
    jobs = [(w, s, n) for w in (1, 2, 3) for s in range(3) for n in range(0, convert.build(w, s)[0].shape[1] // 16 - 1, step)]
    with ProcessPoolExecutor(8) as ex:
        for j, r in zip(jobs, ex.map(route, *zip(*[(convert.build(w, s)[0], n) for w, s, n in jobs]))):
            nm = '%d-%d_%d' % (j[0], j[1] + 1, j[2])
            if r[0] is None: print(nm, 'NO WAY at', r[1] // 256, r[1] % 256 // 16); continue
            st, path, tail = r[0]
            open(os.path.join(ROOT, 'work', 'routes', nm + '.txt'), 'w').write('%d %d %d %d\n' % (st[0], st[1], len(path), len(tail)) + '\n'.join('%d %d' % (x * 4, y * 4) for x, y in path + tail) + '\n')
            print(nm, 'ok' if tail else 'NO EXIT', end='; ')
