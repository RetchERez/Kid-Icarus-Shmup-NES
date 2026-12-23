"""Read levels/1-1.txt (12 hand-made sideways segments) -> work/flight_blocks.npy (blocks, palettes 15 x 192),
check that Pit can always get through, and render shots/level_1-1.png (+ a two-row grid)."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
ROOT = os.path.join(HERE, '..')

LEGEND = {'.': (0, 1), 'R': (0x58, 1), 'B': (0x59, 3), 'S': (0x5A, 2), 'P': (0x53, 0), 'y': (0x40, 1), 'h': (0x13, 2),
          'A': (0x0A, 2), 'M': (0x0D, 2), 'N': (0x0E, 2), 'Z': (0x0C, 2), 'X': (0x10, 2), 't': (0x08, 0), 's': (0x09, 0),
          'c': (0x04, 0), 'l': (0x03, 0), 'D': (0x1F, 1), 'g': (0x24, 1), 'e': (0x22, 1), 'r': (0x20, 1),
          '1': (0x51, 0), '2': (0x52, 0), 'd': (0x1F, 0), 'E': (0x29, 0)}
H, W = 15, 16
TOP = 3          # Pit's highest row (y >= 48)

def read(path=os.path.join(ROOT, 'levels', '1-1.txt')):
    segs = []; cur = None; names = []
    for line in open(path, encoding='utf-8'):
        line = line.rstrip('\n')
        if line.startswith('#') or not line.strip():
            continue
        if line.startswith('=='):
            cur = []; segs.append(cur); names.append(line[2:].strip()); continue
        assert len(line) == W, (len(segs), line)
        cur.append(line)
    for i, s in enumerate(segs): assert len(s) == H, (i + 1, len(s))
    FB = np.zeros((H, W * len(segs)), np.uint8); FP = np.ones((H, W * len(segs)), np.uint8)
    for i, s in enumerate(segs):
        for r, row in enumerate(s):
            for c, ch in enumerate(row):
                FB[r, i * W + c], FP[r, i * W + c] = LEGEND[ch]
    return FB, FP, names

def passable(FB):
    """Pit is about 2 x 2 blocks. Walk left to right over the columns: the set of rows where a 2-wide, 2-tall box
    fits must never become empty, keeping only rows reachable from the previous column."""
    solid = FB >= 0x40
    n = FB.shape[1]
    def fits(x):
        ok = set()
        for y in range(TOP, H - 1):
            if not solid[y:y + 2, x:x + 2].any(): ok.add(y)
        return ok
    reach = fits(0)
    problems = []
    for x in range(1, n - 1):
        f = fits(x)
        # move freely up and down inside a column's open runs
        grow = set(reach & f)
        changed = True
        while changed:
            changed = False
            for y in list(grow):
                for z in (y - 1, y + 1):
                    if z in f and z not in grow: grow.add(z); changed = True
        if not grow:
            problems.append(x); reach = f
        else:
            reach = grow
    return problems

def flight_check(FB):
    """Shmup rules (the flight stage's): every column keeps an open run of at least 5 rows inside rows 3-13 (Pit is
    about 1.5 blocks tall, so he can always dodge), and no solid wall taller than 3 blocks stands in rows 3-12 (the
    scroll would carry it through Pit)."""
    solid = FB >= 0x40
    bad = []
    for x in range(FB.shape[1] - 16):          # not the last segment: the scroll has stopped there
        col = solid[3:14, x]; best = run = 0
        for v in col:
            run = 0 if v else run + 1; best = max(best, run)
        wall = run2 = 0
        for v in solid[3:13, x]:
            run2 = run2 + 1 if v else 0; wall = max(wall, run2)
        if best < 5 or wall > 3: bad.append((x // 16 + 1, x % 16, best, wall))
    return bad

if __name__ == '__main__':
    from PIL import Image
    from w1map import render, w1_assets
    FB, FP, names = read()
    bad = passable(FB)
    print('segments', len(names), 'blocked columns:', bad if bad else 'none')
    fc = flight_check(FB)
    print('flight rule problems (segment, column, open rows, wall rows):', fc if fc else 'none')
    np.save(os.path.join(ROOT, 'work', 'flight_blocks.npy'), np.stack([FB, FP]))
    chr_, btab, pals = w1_assets()
    ims = [render(FB[:, s * 16:(s + 1) * 16], FP[:, s * 16:(s + 1) * 16], chr_, btab, pals, (0, 1, 2, 3))
           for s in range(len(names))]
    full = np.hstack(ims)
    for x in bad: full[:, x * 16:x * 16 + 16, 0] = 255
    Image.fromarray(full).save(os.path.join(ROOT, 'shots', 'level_1-1.png'))
    out = Image.new('RGB', (256 * 6 + 50, 250 * 2), (40, 40, 40))
    for s in range(len(names)):
        out.paste(Image.fromarray(full[:, s * 256:(s + 1) * 256]), ((s % 6) * 266, (s // 6) * 250))
    out.save(os.path.join(ROOT, 'shots', 'level_1-1_grid.png'))
