"""Cria imagens experimentais readmemb; nunca sobrescreve arquivos existentes."""
import argparse
from pathlib import Path

def build(segments, program_id, hd_start):
    if not 0 <= program_id <= 12 or not 64 <= hd_start < 8192:
        raise ValueError('ID deve ser 0..12 e inicio no HD deve ser 64..8191')
    if program_id * 5 + 5 > hd_start:
        raise ValueError('entrada da tabela se sobrepoe ao bloco no HD')
    occupied = {}
    for origin, path in segments:
        lines = Path(path).read_text(encoding='ascii').splitlines()
        if not lines or any(len(x) != 32 or set(x) - {'0', '1'} for x in lines):
            raise ValueError(f'imagem invalida: {path}')
        if origin < 0 or origin + len(lines) > 1024:
            raise ValueError('segmento excede as 1024 palavras aceitas pelo boot')
        for index, word in enumerate(lines, origin):
            if index in occupied:
                raise ValueError(f'segmentos sobrepostos no endereco {index}')
            occupied[index] = word
    if not occupied:
        raise ValueError('informe pelo menos um segmento')
    nop = format(34 << 26, '032b')
    ram = [occupied.get(i, nop) for i in range(max(occupied) + 1)]
    if hd_start + len(ram) > 8192:
        raise ValueError('imagem nao cabe no HD')
    hd = ['0'*32] * (hd_start + len(ram))
    base = program_id * 5
    for i, value in enumerate([1, program_id, hd_start, len(ram), 0]):
        hd[base+i] = format(value, '032b')
    hd[hd_start:] = ram
    return ram, hd

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--id', type=int, required=True)
    p.add_argument('--hd-start', type=int, required=True)
    p.add_argument('--segment', nargs=2, action='append', metavar=('ORIGEM', 'ARQUIVO'), required=True)
    p.add_argument('--ram', type=Path, required=True)
    p.add_argument('--hd', type=Path, required=True)
    a = p.parse_args()
    try:
        if a.ram.resolve() == a.hd.resolve() or a.ram.exists() or a.hd.exists():
            raise ValueError('saidas devem ser distintas e ainda nao existir')
        ram, hd = build([(int(origin), path) for origin, path in a.segment], a.id, a.hd_start)
        with a.ram.open('x', encoding='ascii', newline='\n') as f:
            f.write('\n'.join(ram)+'\n')
        with a.hd.open('x', encoding='ascii', newline='\n') as f:
            f.write('\n'.join(hd)+'\n')
    except (ValueError, OSError) as e:
        p.error(str(e))

if __name__ == '__main__':
    main()
