"""Kid Icarus Shmup build: base ROM (first release) -> build/KidIcarusShmup.nes (+ .ips).

Layout: the 128K ROM grows to 256K. Banks 0-6 stay where they are, bank 7 keeps a copy of the old fixed bank,
banks 8-14 are new free space, bank 15 is the fixed bank ($C000-$FFFF; MMC1 always maps the last bank there).
Patches are listed in PATCHES: (bank, cpu address, bytes or 'src/file.s'). Assembly is ca65 + ld65, one flat
segment placed at the given address.
"""
import os, sys, subprocess, zlib, hashlib, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.join(HERE, 'rom', 'Kid Icarus (USA, Europe).nes')
BASE_SHA = '931786d6920dea7f9e183d907d3c4cff123197fcd14ae4066f1e817df32fd02f'
CC65 = os.environ.get('CC65', '')              # folder with ca65 / ld65; empty = found on the PATH
OUT = os.path.join(HERE, 'build', 'KidIcarusShmup.nes')
FIXED = 15

def cpu_off(bank, addr):
    if addr >= 0xC000:
        assert bank == FIXED, (bank, hex(addr))
        return FIXED * 0x4000 + addr - 0xC000
    return bank * 0x4000 + addr - 0x8000

def assemble(path, addr, defines=()):
    d = tempfile.mkdtemp()
    cfg = os.path.join(d, 'flat.cfg')
    open(cfg, 'w').write('MEMORY { M: start = $%04X, size = $10000, file = %%O, fill = no; }\nSEGMENTS { CODE: load = M, type = rw; }\n' % addr)
    obj, out = os.path.join(d, 'a.o'), os.path.join(d, 'a.bin')
    args = [os.path.join(CC65, 'ca65'), '-I', os.path.join(HERE, 'src'), '-o', obj, path]
    for k, v in defines: args += ['-D', f'{k}={v}']
    subprocess.run(args, check=True)
    subprocess.run([os.path.join(CC65, 'ld65'), '-C', cfg, '-o', out, obj], check=True)
    return open(out, 'rb').read()

def ips(a, b):
    out = bytearray(b'PATCH'); i = 0
    while i < len(b):
        if i < len(a) and a[i] == b[i]: i += 1; continue
        j = i
        while j < len(b) and (j >= len(a) or a[j] != b[j]) and j - i < 0xFFFF: j += 1
        if i == 0x454F46: i -= 1
        out += i.to_bytes(3, 'big') + (j - i).to_bytes(2, 'big') + b[i:j]; i = j
    return bytes(out + b'EOF')

def main():
    raw = open(BASE, 'rb').read()
    assert hashlib.sha256(raw).hexdigest() == BASE_SHA, 'base ROM must be Kid Icarus (USA, Europe), first release'
    hdr, prg = bytearray(raw[:16]), raw[16:]
    new = bytearray(prg[:7 * 0x4000]) + prg[7 * 0x4000:] + bytes([0xFF]) * (7 * 0x4000) + prg[7 * 0x4000:]
    hdr[4] = 16
    import patches
    for p in patches.PATCHES:
        bank, addr, what, note = p[:4]
        data = assemble(os.path.join(HERE, what), addr) if isinstance(what, str) else bytes(what)
        if len(p) > 4:
            assert addr + len(data) <= p[4], 'too big: %s ends at $%04X, limit $%04X' % (note, addr + len(data), p[4])
        o = cpu_off(bank, addr)
        new[o:o + len(data)] = data
    rom = bytes(hdr) + bytes(new)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, 'wb').write(rom)
    # IPS against the base ROM grown the same way is not useful for users; ship the patch against the real base
    open(OUT[:-4] + '.ips', 'wb').write(ips(raw, rom))
    print('built', OUT, len(rom), 'CRC32 %08X' % zlib.crc32(rom[16:]))

if __name__ == '__main__':
    sys.path.insert(0, HERE); main()
