#!/usr/bin/env python3
"""Procura assinaturas de ORBITAMENTO no traço por frame do RTS_REPRO_COMBAT.

Sinais procurados, por unidade e por par de unidades:
  1. OSCILACAO   pos(t) volta para perto de pos(t-2) com deslocamento no meio
                 (A -> B -> A): a unidade vai e vem no mesmo trecho.
  2. SEM_PROGRESO janela de N frames em que a unidade andou bastante mas o
                  deslocamento NETO ficou ~0 (andou em volta do próprio eixo).
  3. ORBITA_PAR  duas unidades vivas cuja distância fica estável e baixa
                 enquanto ambas se movem (giram uma em torno da outra).
"""
import sys
from collections import defaultdict
from math import hypot

PATH = sys.argv[1] if len(sys.argv) > 1 else "game/recordings/trace_combat.txt"

rows = []
with open(PATH) as f:
    header = f.readline()
    for line in f:
        p = line.rstrip("\n").split("\t")
        if len(p) < 7:
            continue
        rows.append({
            "frame": int(p[0]), "t": float(p[1]), "id": p[2],
            "state": p[3],
            "pos": tuple(int(v) for v in p[4].strip("()").split(",")),
            "path": p[5], "alvo": p[6], "susp": p[7] if len(p) > 7 else "",
        })

by_unit = defaultdict(list)
for r in rows:
    by_unit[r["id"]].append(r)

print(f"linhas={len(rows)} unidades={len(by_unit)} "
      f"frames={rows[-1]['frame'] if rows else 0} t_max={rows[-1]['t'] if rows else 0:.1f}s")

# --- 1+2: oscilação e falta de progresso por unidade -------------------------
osc_hits = []
noprogress = []
for uid, rs in by_unit.items():
    rs.sort(key=lambda r: r["frame"])
    for i in range(2, len(rs)):
        a, b, c = rs[i - 2]["pos"], rs[i - 1]["pos"], rs[i]["pos"]
        dab, dbc = hypot(b[0] - a[0], b[1] - a[1]), hypot(c[0] - b[0], c[1] - b[1])
        dca = hypot(c[0] - a[0], c[1] - a[1])
        # A -> B -> A: andou no meio e voltou praticamente ao ponto de partida
        if dab > 1.5 and dbc > 1.5 and dca < 1.0:
            osc_hits.append((rs[i]["t"], uid, rs[i]["state"], a, b, c))
    # janela de 60 frames (1 s)
    for i in range(60, len(rs)):
        w = rs[i - 60:i + 1]
        path_len = sum(hypot(w[k]["pos"][0] - w[k - 1]["pos"][0],
                             w[k]["pos"][1] - w[k - 1]["pos"][1])
                       for k in range(1, len(w)))
        net = hypot(w[-1]["pos"][0] - w[0]["pos"][0],
                    w[-1]["pos"][1] - w[0]["pos"][1])
        if path_len > 40 and net < 6:
            noprogress.append((w[-1]["t"], uid, w[-1]["state"],
                               round(path_len), round(net)))

print(f"\n[1] OSCILACAO A->B->A: {len(osc_hits)} ocorrências")
agg = defaultdict(int)
for t, uid, st, a, b, c in osc_hits:
    agg[st] += 1
print("    por estado:", dict(agg))
for hit in osc_hits[:12]:
    print(f"    t={hit[0]:6.2f}s {hit[1]} {hit[2]} {hit[3]} -> {hit[4]} -> {hit[5]}")

print(f"\n[2] ANDOU>40px MAS PROGRESSO NETO<6px (1 s): {len(noprogress)} janelas")
agg2 = defaultdict(int)
for t, uid, st, pl, net in noprogress:
    agg2[st] += 1
print("    por estado:", dict(agg2))
for hit in noprogress[:12]:
    print(f"    t={hit[0]:6.2f}s {hit[1]} {hit[2]} percorrido={hit[3]}px neto={hit[4]}px")

# --- 3: par girando ---------------------------------------------------------
pos_by_frame = defaultdict(list)
for r in rows:
    pos_by_frame[r["frame"]].append(r)

orbit_pairs = defaultdict(lambda: {"frames": 0, "moving": 0, "dmin": 9e9, "dmax": 0.0})
for fr, rs in pos_by_frame.items():
    live = [r for r in rs if r["state"] != "DEAD"]
    for i in range(len(live)):
        for j in range(i + 1, len(live)):
            a, b = live[i], live[j]
            d = hypot(a["pos"][0] - b["pos"][0], a["pos"][1] - b["pos"][1])
            if d > 40:
                continue
            key = tuple(sorted((a["id"], b["id"])))
            rec = orbit_pairs[key]
            rec["frames"] += 1
            rec["dmin"] = min(rec["dmin"], d)
            rec["dmax"] = max(rec["dmax"], d)

stable = [(k, v) for k, v in orbit_pairs.items() if v["frames"] >= 60 and (v["dmax"] - v["dmin"]) < 14]
stable.sort(key=lambda kv: -kv[1]["frames"])
print(f"\n[3] PARES A <40px POR >=60 FRAMES COM DISTÂNCIA ESTÁVEL (delta<14px): "
      f"{len(stable)}")
for k, v in stable[:10]:
    print(f"    {k[0]}+{k[1]} frames={v['frames']} dist {v['dmin']:.0f}..{v['dmax']:.0f}px")

# --- suspeitas reportadas pelo próprio jogo ---------------------------------
sus = defaultdict(int)
for r in rows:
    if r["susp"]:
        sus[r["susp"].split("=")[0]] += 1
print("\n[4] coluna 'susp' (detector do jogo):", dict(sus))
