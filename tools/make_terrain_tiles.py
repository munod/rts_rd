#!/usr/bin/env python3
"""Prepara os tiles de terreno 16×16 a partir das folhas geradas pelo SpriteCook.

- recorta a borda que o modelo desenha ao redor de cada tile
- reduz para 16×16 com filtro point (nearest, preserva pixel art)
- gera variantes de cor (brilho/matiz) para quebrar a repetição
- mede o "seam" (diferença média entre borda oposta) e avisa se > limite

Requer ImageMagick (`convert`). Não usa PIL.
"""
import subprocess
import sys

CELL = 16
SHEET_MARGIN = 6     # folha 2x2: 100px por tile
ROCK_MARGIN = 6      # rock é 1 tile avulso de 100px
SEAM_LIMIT = 0.12

# brilho, saturação, matiz (percentual; 100 = sem alteração)
VARIANTS = [
    (100, 100, 100),
    (107, 95, 100),
    (93, 105, 100),
    (103, 88, 97),
]

SOURCES = [
    # (nome, arquivo de origem, corte, aplica variantes?)
    ("grass", "/tmp/tiles/raw_0.png", SHEET_MARGIN, True),
    ("dirt", "/tmp/tiles/raw_1.png", SHEET_MARGIN, True),
    ("road", "/tmp/tiles/raw_2.png", SHEET_MARGIN, False),
    ("rock", "/tmp/tiles/rock_src.png", ROCK_MARGIN, True),
]


def run(args, **kw):
    return subprocess.run(args, check=True, capture_output=True, text=True, **kw)


def seam_value(path):
    """Soma das diferenças entre bordas opostas (colunas + linhas)."""
    total = 0.0
    for a, b in (("1x16+0+0", "1x16+15+0"), ("16x1+0+0", "16x1+0+15")):
        run(["convert", path, "-crop", a, "+repage", "/tmp/_a.png"])
        run(["convert", path, "-crop", b, "+repage", "/tmp/_b.png"])
        out = run(["convert", "/tmp/_a.png", "/tmp/_b.png", "-compose", "difference",
                   "-composite", "-format", "%[fx:mean]", "info:"]).stdout
        total += float(out)
    return total


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else "game/assets/sprites/terrain"
    run(["mkdir", "-p", outdir])
    worst = 0.0
    for name, src, margin, variants in SOURCES:
        size = 100 - 2 * margin
        base = f"/tmp/tiles/{name}_16.png"
        if margin > 0:
            run(["convert", src, "-crop", f"{size}x{size}+{margin}+{margin}",
                 "+repage", "-filter", "point", "-resize", f"{CELL}x{CELL}", base])
        else:
            run(["convert", src, "-filter", "point", "-resize", f"{CELL}x{CELL}", base])
        s = seam_value(base)
        worst = max(worst, s)
        flag = "OK " if s <= SEAM_LIMIT else "RUIM"
        print(f"{flag} {name:6s} seam={s:.3f}")
        combos = VARIANTS if variants else [VARIANTS[0]]
        for i, (b, sat, hue) in enumerate(combos):
            dst = f"{outdir}/{name}_{i}.png"
            run(["convert", base, "-modulate", f"{b},{sat},{hue}", dst])
    print(f"pior seam={worst:.3f} (limite {SEAM_LIMIT})")
    return 0 if worst <= SEAM_LIMIT else 1


if __name__ == "__main__":
    sys.exit(main())
