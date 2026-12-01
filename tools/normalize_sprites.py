#!/usr/bin/env python3
"""Normaliza sprites gerados em grade:
1) mantém só o maior componente conexo (remove pixels órfãos do corte)
2) redimensiona com filtro point (nearest, sem borrar)
3) centraliza em canvas transparente fixo
Requer ImageMagick (`convert`). Não usa PIL.
"""
import os
import re
import subprocess
import sys

CELL_RE = re.compile(r"^\s*(\d+):\s*(\d+)x(\d+)\+(\d+)\+(\d+)\s+\S+\s+(\d+)\s+")


def biggest_bbox(path):
    out = subprocess.run(
        ["convert", path, "-alpha", "extract", "-threshold", "50%",
         "-define", "connected-components:verbose=true",
         "-connected-components", "8", "null:"],
        capture_output=True, text=True)
    best = None
    best_area = -1
    for line in (out.stdout + out.stderr).splitlines():
        m = CELL_RE.match(line)
        if not m:
            continue
        cid, w, h, x, y, area = (int(m.group(i)) for i in range(1, 7))
        if cid == 0:          # fundo
            continue
        if area > best_area:
            best_area = area
            best = (w, h, x, y)
    if best is None:
        return None
    return best


def normalize(src, dst, percent, canvas):
    bbox = biggest_bbox(src)
    if bbox is None:
        raise SystemExit(f"sem componente em {src}")
    w, h, x, y = bbox
    work = "/tmp/_work.png"
    subprocess.run(
        ["convert", src, "-crop", f"{w}x{h}+{x}+{y}", "+repage",
         "-filter", "point", "-resize", f"{percent}%",
         "-background", "none", "-gravity", "center",
         "-extent", f"{canvas}x{canvas}", work],
        check=True)
    os.replace(work, dst)
    info = subprocess.run(
        ["convert", dst, "-trim", "-format", "%wx%h", "info:"],
        capture_output=True, text=True).stdout
    return f"{w}x{h} -> {info}"


def main():
    jobs = []  # (src, dst, percent, canvas)
    unit_dir = sys.argv[1]
    bld_dir = sys.argv[2]

    unit_names = ["rifle_allied", "medic", "light_tank", "medium_tank",
                  "engineer", "harvester", "rifle_soviet", "dog", "heavy_tank"]
    for i, n in enumerate(unit_names):
        jobs.append((f"/tmp/cells/raw_{i}.png", f"{unit_dir}/{n}.png", 50, 40))

    bld_names = ["conyard", "power", "apower", "refinery", "barracks",
                 "warfactory", "radar", "silo", "kennel", "pillbox",
                 "turret", "flametower", "tesla", "techcentre",
                 "sandbag", "wall"]
    for i, n in enumerate(bld_names):
        jobs.append((f"/tmp/bcells/raw_{i}.png", f"{bld_dir}/{n}.png", 66, 32))

    for src, dst, pct, canvas in jobs:
        if not os.path.exists(src):
            print(f"SKIP {src}")
            continue
        note = normalize(src, dst, pct, canvas)
        print(f"{os.path.basename(dst):20s} {note}")


if __name__ == "__main__":
    main()
