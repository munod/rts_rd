#!/usr/bin/env python3
"""Compara A/B o Bug B (órbita por waypoint compartilhado) entre dois lots de
traços: `python3 tools/compara_orbita.py /tmp/opencode/ab/pre_*.txt -- /tmp/opencode/ab/post_*.txt`

Métricas por traço:
  episodes      episódios de órbita (par em contato + giro + centro parado)
  orbit_s       segundos ÚNICOS em órbita (união dos intervalos — evita inflar
                com pares que se sobrepõem no mesmo instante)
  stuck_runs    trechos em que path_index fica congelado com dgoal > 6 px
                (a unidade NÃO consegue chegar ao waypoint) por >= 0,4 s
  stuck_s       segundos nesses trechos

O `stuck_runs` é o indicador direto do mecanismo: é ele que a correção
`_tolerancia_com_ocupante()` ataca.
"""
import sys
from collections import defaultdict
from math import hypot, atan2, degrees

RAIO_MIN, DUR_MIN, GIRA_MIN, CENTRO_MAX = 18.0, 0.40, 90.0, 35.0
FPS = 60
STUCK_MIN_FRAMES = 24   # 0,4 s


def load(path):
    rows = []
    with open(path) as f:
        f.readline()
        for line in f:
            p = line.rstrip("\n").split("\t")
            if len(p) < 7:
                continue
            r = {
                "frame": int(p[0]), "t": float(p[1]), "id": p[2], "state": p[3],
                "pos": tuple(int(v) for v in p[4].strip("()").split(",")),
                "pi": int(p[5].split("/")[0]), "plen": int(p[5].split("/")[1]),
                "path": p[5],
                "goal": None, "dgoal": -1.0,
            }
            if len(p) >= 10:
                r["goal"] = None if p[8] == "-" else tuple(
                    int(v) for v in p[8].strip("()").split(","))
                r["dgoal"] = float(p[9])
            rows.append(r)
    return rows


def union_seconds(intervals):
    if not intervals:
        return 0.0
    intervals = sorted(intervals)
    total, cur0, cur1 = 0.0, intervals[0][0], intervals[0][1]
    for a, b in intervals[1:]:
        if a > cur1:
            total += cur1 - cur0
            cur0, cur1 = a, b
        else:
            cur1 = max(cur1, b)
    return total + (cur1 - cur0)


def orbit_episodes(rows):
    by_unit = defaultdict(list)
    for r in rows:
        by_unit[r["id"]].append(r)
    for v in by_unit.values():
        v.sort(key=lambda r: r["frame"])
    idx = {uid: {r["frame"]: r for r in v} for uid, v in by_unit.items()}
    ids = sorted(by_unit)

    pairs = defaultdict(list)
    for i in range(len(ids)):
        for j in range(i + 1, len(ids)):
            a, b = ids[i], ids[j]
            for f in sorted(set(idx[a]) & set(idx[b])):
                ra, rb = idx[a][f], idx[b][f]
                d = hypot(ra["pos"][0] - rb["pos"][0], ra["pos"][1] - rb["pos"][1])
                if d <= RAIO_MIN:
                    pairs[(a, b)].append((f, ra, rb, d))

    eps = []
    for key, seq in pairs.items():
        seq.sort(key=lambda x: x[0])
        run = []
        for item in seq:
            if run and item[0] - run[-1][0] > 3:
                if len(run) >= DUR_MIN * FPS:
                    eps.append((key, run))
                run = []
            run.append(item)
        if len(run) >= DUR_MIN * FPS:
            eps.append((key, run))

    out = []
    for key, run in eps:
        total, prev = 0.0, None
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
        moving = sum(
            1 for i in range(1, len(run))
            if hypot(run[i][1]["pos"][0] - run[i - 1][1]["pos"][0],
                     run[i][1]["pos"][1] - run[i - 1][1]["pos"][1]) > 0.3
            or hypot(run[i][2]["pos"][0] - run[i - 1][2]["pos"][0],
                     run[i][2]["pos"][1] - run[i - 1][2]["pos"][1]) > 0.3)
        frac = moving / max(1, len(run) - 1)
        m0 = ((run[0][1]["pos"][0] + run[0][2]["pos"][0]) / 2.0,
              (run[0][1]["pos"][1] + run[0][2]["pos"][1]) / 2.0)
        m1 = ((run[-1][1]["pos"][0] + run[-1][2]["pos"][0]) / 2.0,
              (run[-1][1]["pos"][1] + run[-1][2]["pos"][1]) / 2.0)
        mid_net = hypot(m1[0] - m0[0], m1[1] - m0[1])
        if abs(total) >= GIRA_MIN and frac >= 0.6 and mid_net <= CENTRO_MAX:
            out.append((run[0][1]["t"], run[-1][1]["t"]))
    return out


def stuck_runs(rows):
    """path_index congelado com dgoal > ARRIVAL_PX por >= 0,4 s."""
    by_unit = defaultdict(list)
    for r in rows:
        if r["goal"] is None:
            continue
        by_unit[r["id"]].append(r)
    runs = []
    for uid, rs in by_unit.items():
        rs.sort(key=lambda r: r["frame"])
        cur = None
        for r in rs:
            ok = r["dgoal"] > 6.0
            if cur and ok and r["pi"] == cur["pi"] and r["frame"] - cur["lastf"] <= 3:
                cur["lastf"] = r["frame"]
                cur["n"] += 1
            else:
                if cur and cur["n"] >= STUCK_MIN_FRAMES:
                    runs.append(cur)
                cur = (dict(uid=uid, pi=r["pi"], n=1, lastf=r["frame"],
                            t0=r["t"]) if ok else None)
        if cur and cur["n"] >= STUCK_MIN_FRAMES:
            runs.append(cur)
    return runs


def stats(paths):
    res = []
    for p in paths:
        rows = load(p)
        eps = orbit_episodes(rows)
        st = stuck_runs(rows)
        res.append({
            "file": p.split("/")[-1],
            "episodes": len(eps),
            "orbit_s": union_seconds(eps),
            "stuck_runs": len(st),
            "stuck_s": sum(r["n"] for r in st) / FPS,
        })
    return res


def show(label, res):
    print(f"\n=== {label} ({len(res)} traços) ===")
    print(f"{'arquivo':<12} {'episódios':>9} {'órbita_s':>9} {'stuck_runs':>11} {'stuck_s':>8}")
    for r in res:
        print(f"{r['file']:<12} {r['episodes']:>9} {r['orbit_s']:>9.2f} "
              f"{r['stuck_runs']:>11} {r['stuck_s']:>8.2f}")
    n = len(res)
    print(f"{'MÉDIA':<12} {sum(r['episodes'] for r in res)/n:>9.1f} "
          f"{sum(r['orbit_s'] for r in res)/n:>9.2f} "
          f"{sum(r['stuck_runs'] for r in res)/n:>11.1f} "
          f"{sum(r['stuck_s'] for r in res)/n:>8.2f}")


if __name__ == "__main__":
    args = sys.argv[1:]
    if "--" not in args:
        sys.exit("uso: compara_orbita.py PRE_*.txt -- POST_*.txt")
    i = args.index("--")
    show("PRÉ-FIX (sem _tolerancia_com_ocupante)", stats(args[:i]))
    show("PÓS-FIX", stats(args[i + 1:]))
