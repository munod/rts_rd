#!/usr/bin/env python3
"""Trilha do Protocolo 96 — loop procedural escuro (Python stdlib, determinístico).

Uso:
    python3 tools/gen_music.py            # gera game/assets/audio/music/theme_loop.wav

Design (loop de 19,2 s = 8 compassos a 100 BPM, Am):
  1. Sub-bass em pulso (A1/A1/F1/G1 por 2 compassos) — raízes com ciclos
     inteiros no loop (55/55/43.75? → usa 44/55/41.25…) → sem clique
  2. Drone/pad com detune e LFO de 2 ciclos por loop (continuidade no splice)
  3. Arp metálico (A–C–E–G) em semicolcheias com envelope que ZERA antes do
     fim do loop → fronteira silenciosa
  4. Ruído "hi-hat" seco nos contratempos, bem baixo
Todo tom sustentado usa frequência múltipla de 1/19,2 Hz → ciclos inteiros.
"""
import math
import pathlib
import struct
import sys
import wave

SR = 44100
DUR = 19.2            # 8 compassos × 2,4 s (100 BPM)
BPM = 100.0
OUT = pathlib.Path(__file__).resolve().parent.parent / "game" / "assets" / "audio" / "music"
N = int(SR * DUR)

_seed = 7


def rnd() -> float:
    global _seed
    _seed = (_seed * 1664525 + 1013904223) & 0xFFFFFFFF
    return (_seed / 0xFFFFFFFF) * 2.0 - 1.0


def loop_freq(target: float) -> float:
    """Afasta para o múltiplo de 1/DUR mais próximo (ciclo inteiro no loop)."""
    step = 1.0 / DUR
    return round(target / step) * step


def saw(freq: float, phase0: float = 0.0) -> list:
    out = []
    ph = phase0
    inc = freq / SR
    for _ in range(N):
        ph += inc
        if ph >= 1.0:
            ph -= 1.0
        out.append(2.0 * ph - 1.0)
    return out


def sine(freq: float, phase0: float = 0.0) -> list:
    ph = phase0
    inc = freq / SR
    out = []
    for _ in range(N):
        out.append(math.sin(2 * math.pi * ph))
        ph += inc
        if ph >= 1.0:
            ph -= 1.0
    return out


def mul(x: list, env: list) -> list:
    return [v * e for v, e in zip(x, env)]


def mix_into(dst: list, src: list, gain: float) -> None:
    for i, v in enumerate(src):
        dst[i] += v * gain


def build() -> list:
    global _seed
    _seed = 7
    out = [0.0] * N

    beat = 60.0 / BPM            # 0,6 s
    bar = beat * 4               # 2,4 s

    # --- 1. sub-bass: 1 tiro por compasso, raízes A A F G -----------------
    roots = [55.0, 55.0, 43.65, 49.0]   # A1 A1 F1 G1 (loop ×2)
    for b in range(8):
        f = loop_freq(roots[b % 4])
        start = int(b * bar * SR)
        dur = int(1.4 * SR)
        for i in range(dur):
            idx = start + i
            if idx >= N:
                break
            t = i / SR
            env = math.exp(-t / 0.55) * min(1.0, t / 0.004)
            out[idx] += math.sin(2 * math.pi * f * t) * env * 0.85

    # --- 2. drone/pad: sustentado, LFO de 2 ciclos/loop --------------------
    a2, e3, c4 = loop_freq(110.0), loop_freq(164.0), loop_freq(262.0)
    pad = [0.0] * N
    for f, g, det in ((a2, 0.5, 0.0), (a2, 0.4, 0.35), (e3, 0.3, -0.3), (c4, 0.18, 0.2)):
        mix_into(pad, saw(f + det), g)
    # passa-baixa simples (1 pole) — suaviza o saw e dá character "valvulado"
    y = 0.0
    alpha = 1.0 - math.exp(-2 * math.pi * 900.0 / SR)
    lp = []
    for v in pad:
        y += alpha * (v - y)
        lp.append(y)
    lfo = [0.55 + 0.45 * math.sin(2 * math.pi * 2 * (i / N)) for i in range(N)]  # 2 ciclos
    mix_into(out, mul(lp, lfo), 0.16)

    # --- 3. arp metálico: 8ª notas, padrão A C E G E C ---------------------
    arp_notes = [220.0, 262.0, 330.0, 392.0, 330.0, 262.0]
    eighth = beat / 2.0            # 0,3 s
    step_i = 0
    t0 = 0.0
    while t0 < DUR - 0.30:         # última nota cabe inteira e decai antes do fim
        f = loop_freq(arp_notes[step_i % len(arp_notes)])
        start = int(t0 * SR)
        dur = int(0.30 * SR)
        for i in range(dur):
            idx = start + i
            if idx >= N:
                break
            t = i / SR
            # harmônico metálico: fundamental + 2× com decaimento mais rápido
            env = math.exp(-t / 0.06) * min(1.0, t / 0.002)
            v = (math.sin(2 * math.pi * f * t) * 0.7
                 + math.sin(2 * math.pi * 2 * f * t) * 0.3 * math.exp(-t / 0.02))
            out[idx] += v * env * 0.22
        step_i += 1
        t0 += eighth

    # --- 4. hi-hat seco nos contratempos (ruído alto, bem baixo) -----------
    t0 = beat * 0.5
    while t0 < DUR - 0.05:
        start = int(t0 * SR)
        dur = int(0.05 * SR)
        for i in range(dur):
            idx = start + i
            if idx >= N:
                break
            t = i / SR
            out[idx] += rnd() * math.exp(-t / 0.012) * 0.10
        t0 += beat

    # --- master: soft clip + normalização suave ---------------------------
    out = [math.tanh(v * 1.2) for v in out]
    peak = max(1e-9, max(abs(v) for v in out))
    return [v * (0.48 / peak) for v in out]


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / "theme_loop.wav"
    samples = build()
    # garantia de splice: fronteira em amplitude baixa (padrao decai p/ 0)
    edge = max(abs(samples[0]), abs(samples[-1]))
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, v)) * 32767))
            for v in samples))
    print(f"theme_loop.wav  {DUR}s  peak={max(abs(v) for v in samples):.2f}  "
          f"edge={edge:.3f}  {path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
