import pathlib
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
with tempfile.TemporaryDirectory(dir=HERE) as t:
    d = pathlib.Path(t)
    one, two, ram, hd = [d/x for x in ['one', 'two', 'ram', 'hd']]
    one.write_text(format(44<<26, '032b')+'\n', encoding='ascii')
    two.write_text(format(35<<26, '032b')+'\n', encoding='ascii')
    cmd = [sys.executable, str(HERE/'criar_imagens.py'), '--id', '0', '--hd-start', '128', '--segment', '0', str(one), '--segment', '64', str(two), '--ram', str(ram), '--hd', str(hd)]
    p = subprocess.run(cmd, capture_output=True)
    assert p.returncode == 0, p.stderr
    r, h = ram.read_text().splitlines(), hd.read_text().splitlines()
    assert len(r) == 65 and int(r[0], 2) == 44<<26 and int(r[1], 2) == 34<<26 and int(r[64], 2) == 35<<26
    assert [int(x, 2) for x in h[:5]] == [1, 0, 128, 65, 0] and h[128:] == r
    assert subprocess.run(cmd, capture_output=True).returncode != 0
    ram.unlink(); hd.unlink()
    overlap = cmd.copy(); overlap[overlap.index('64')] = '0'
    assert subprocess.run(overlap, capture_output=True).returncode != 0 and not ram.exists() and not hd.exists()
    overflow = cmd.copy(); overflow[overflow.index('128')] = '8191'
    assert subprocess.run(overflow, capture_output=True).returncode != 0
    overlap_table = cmd.copy(); overlap_table[overlap_table.index('0')] = '12'; overlap_table[overlap_table.index('128')] = '64'
    assert subprocess.run(overlap_table, capture_output=True).returncode != 0
    print('PASSOU imagens RAM/HD, metadados, preenchimento, sobreposicao, limites e nao sobrescrita')
