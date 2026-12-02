#!/usr/bin/env python3
"""Detector de ÓRBITA entre pares de unidades no traço por frame.

Critério (tudo junto, para não confundir com formação/caminhar junto):
  - distância entre as duas <= limiar de contato (min_d + folga)
  - as DUAS andam (deslocamento por frame > 0 em >= 60% dos frames)
  - o ângulo delas em torno do centro do par gira >= GIRA_MIN graus
    acumulados na janela  -> é órbita, não é avanço em paralelo
  - duração >= DUR_MIN segundos

Saída: uma linha por episódio, com início/fim, giro acumulado e distância.
"""
import sys
from collections import defaultdict
from math import hypot, atan2, degrees

PATH = sys.argv[1] if len(sys.argv) > 1 else "game/recordings/trace_combat.txt"
RAIO_MIN = 18.0     # 7+7 (infantaria) + 4 px de folga
DUR_MIN = 0.40      # segundos
GIRA_MIN = 90.0     # graus acumulados
CENTRO_MAX = 35.0   # px que o centro do par pode se deslocar (parado = órbita)
FRAMES = 60         # fps do traço

rows = []
with open(PATH) as f:
    f.readline()
    for line in f:
        p = line.rstrip("\n").split("\t")
        if len(p) < 7:
            continue
        rows.append({
            "frame": int(p[0]), "t": float(p[1]), "id": p[2], "state": p[3],
            "pos": tuple(int(v) for v in p[4].strip("()").split(",")),
            "path": p[5], "alvo": p[6],
        })

by_unit = defaultdict(list)
for r in rows:
    by_unit[r["id"]].append(r)
for v in by_unit.values():
    v.sort(key=lambda r: r["frame"])

frames = sorted({r["frame"] for r in rows})
fidx = {f: i for i, f in enumerate(frames)}
# posição por (frame, id)
pos = {(r["frame"], r["id"]): r for r in rows}

pairs = defaultdict(list)
ids = sorted(by_unit)
for i in range(len(ids)):
    for j in range(i + 1, len(ids)):
        a, b = by_unit[ids[i]], by_unit[ids[j]]
        pa = {r["frame"]: r for r in a}
        pb = {r["frame"]: r for r in b}
        common = sorted(set(pa) & set(pb))
        for f in common:
            d = hypot(pa[f]["pos"][0] - pb[f]["pos"][0],
                      pa[f]["pos"][1] - pb[f]["pos"][1])
            if d <= RAIO_MIN:
                pairs[(ids[i], ids[j])].append((f, pa[f], pb[f], d))

episodes = []
for key, seq in pairs.items():
    seq.sort(key=lambda x: x[0])
    run = []
    for item in seq:
        if run and item[0] - run[-1][0] > 3:  # quebra de continuidade
            if len(run) >= DUR_MIN * FRAMES:
                episodes.append((key, run))
            run = []
        run.append(item)
    if len(run) >= DUR_MIN * FRAMES:
        episodes.append((key, run))


def rotation(run):
    """Giro acumulado do vetor relativo em torno do centro do par."""
    total = 0.0
    prev = None
    for f, ra, rb, d in run:
        cx = (ra["pos"][0] + rb["pos"][0]) / 2.0
        cy = (ra["pos"][1] + rb["pos"][1]) / 2.0
        ang = atan2(ra["pos"][1] - cy, ra["pos"][0] - cx)
        if prev is not None:
            da = degrees(ang - prev)
            while da > 180:
                da -= 360
            while da < -180:
                da += 360
            total += da
        prev = ang
    return total


real = []
for key, run in episodes:
    rot = rotation(run)
    # ambas andando?
    moving = 0
    mid_prev = None
    mid_path = 0.0
    for i in range(1, len(run)):
        f0, ra0, rb0, _ = run[i - 1]
        f1, ra1, rb1, _ = run[i]
        da = hypot(ra1["pos"][0] - ra0["pos"][0], ra1["pos"][1] - ra0["pos"][1])
        db = hypot(rb1["pos"][0] - rb0["pos"][0], rb1["pos"][1] - rb0["pos"][1])
        if da > 0.3 or db > 0.3:
            moving += 1
        m = ((ra1["pos"][0] + rb1["pos"][0]) / 2.0,
             (ra1["pos"][1] + rb1["pos"][1]) / 2.0)
        if mid_prev is not None:
            mid_path += hypot(m[0] - mid_prev[0], m[1] - mid_prev[1])
        mid_prev = m
    frac = moving / max(1, len(run) - 1)
    dur = (run[-1][0] - run[0][0]) / FRAMES
    # Deslocamento LÍQUIDO do centro do par. Duas unidades avançando em
    # paralelo passam pelo giro (os passos da grade giram o vetor relativo)
    # mas o centro anda quilômetros — órbita de verdade tem centro PARADO.
    mid0 = ((run[0][1]["pos"][0] + run[0][2]["pos"][0]) / 2.0,
            (run[0][1]["pos"][1] + run[0][2]["pos"][1]) / 2.0)
    mid_net = hypot(mid_prev[0] - mid0[0], mid_prev[1] - mid0[1]) if mid_prev else 0.0
    if abs(rot) >= GIRA_MIN and frac >= 0.6 and mid_net <= CENTRO_MAX:
        real.append({
            "key": key, "t0": run[0][1]["t"], "t1": run[-1][1]["t"],
            "dur": dur, "rot": rot, "dmin": min(x[3] for x in run),
            "dmax": max(x[3] for x in run), "frames": len(run), "mov": frac,
            "mid_net": mid_net, "mid_path": mid_path,
            "s0": run[0][1]["state"], "s1": run[-1][1]["state"],
            "p0": run[0][1]["path"], "p1": run[-1][1]["path"],
        })

real.sort(key=lambda e: e["t0"])

print(f"traço: {len(rows)} linhas, {len(frames)} frames, {len(ids)} unidades")
print(f"pares em contato (<= {RAIO_MIN:.0f}px): {len(pairs)}")
print(f"episódios >= {DUR_MIN}s: {len(episodes)}")
print(f"EPISÓDIOS DE ÓRBITA (giro>={GIRA_MIN:.0f}°, ambas andando, "
      f"centro parado <= {CENTRO_MAX:.0f}px): {len(real)}\n")
for e in real:
    print(f"  t={e['t0']:6.2f}..{e['t1']:6.2f}s ({e['dur']:.2f}s) "
          f"{e['key'][0]}+{e['key'][1]}  giro={e['rot']:+7.1f}°  "
          f"dist={e['dmin']:.0f}..{e['dmax']:.0f}px  "
          f"centro moveu {e['mid_net']:.0f}px (percorreu {e['mid_path']:.0f}px)  "
          f"estado {e['s0']}->{e['s1']}  path {e['p0']}->{e['p1']}")
