#!/usr/bin/env python3
"""Gera os SFX do Protocolo 96 — síntese procedural determinística (stdlib).

Uso:
    python3 tools/gen_sfx.py            # gera tudo em game/assets/audio/sfx/
    python3 tools/gen_sfx.py rifle boom # gera só os informados

Cada som é função pura de seed → WAV 16-bit mono 44,1 kHz. Mesma seed =
mesmos bytes (mesma ideia dos sprites: gerar uma vez, versionar no git).
Filtro de rádio e volumes finais ficam no Godot (bus SFX/EVA).
"""
import math
import pathlib
import struct
import sys
import wave

SR = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / "game" / "assets" / "audio" / "sfx"

_seed = 0  # por som


def begin(seed: int):
    global _seed
    _seed = seed


def rnd() -> float:
    global _seed
    # LCG simples e determinístico (cross-platform)
    _seed = (_seed * 1664525 + 1013904223) & 0xFFFFFFFF
    return (_seed / 0xFFFFFFFF) * 2.0 - 1.0


# ---------------------------------------------------------------- primitivas
def silence(dur: float) -> list:
    return [0.0] * int(SR * dur)


def noise(dur: float) -> list:
    return [rnd() for _ in range(int(SR * dur))]


def brown(dur: float) -> list:
    out, y = [], 0.0
    for _ in range(int(SR * dur)):
        y = max(-1.0, min(1.0, y + rnd() * 0.08))
        out.append(y)
    return out


def sweep(dur: float, f0: float, f1: float, shape: float = 1.0) -> list:
    """Tonal com varredura exponencial de frequência (f1 ao fim)."""
    n = int(SR * dur)
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        k = t ** shape
        f = f0 * ((f1 / f0) ** k)
        phase += f / SR
        out.append(math.sin(2 * math.pi * phase))
    return out


def square(dur: float, freq: float, duty: float = 0.5) -> list:
    n = int(SR * dur)
    return [1.0 if (i * freq / SR) % 1.0 < duty else -1.0 for i in range(n)]


def expdec(x: list, tau: float) -> list:
    return [v * math.exp(-i / (SR * tau)) for i, v in enumerate(x)]


def lpf(x: list, fc) -> list:
    """Low-pass unipolar; fc pode ser float ou lista/func por amostra."""
    out, y = [], 0.0
    n = len(x)
    for i, v in enumerate(x):
        f = fc(i / n) if callable(fc) else (fc[i] if isinstance(fc, list) else fc)
        a = 1.0 - math.exp(-2 * math.pi * f / SR)
        y += a * (v - y)
        out.append(y)
    return out


def hpf(x: list, fc) -> list:
    return [x[i] - v for i, v in enumerate(lpf(x, fc))]


def gain(x: list, g: float) -> list:
    return [v * g for v in x]


def mul(x: list, env: list) -> list:
    return [v * e for v, e in zip(x, env)]


def cat(*parts: list) -> list:
    out: list = []
    for p in parts:
        out.extend(p)
    return out


def mix(*layers: list) -> list:
    n = max(len(v) for v in layers)
    out = [0.0] * n
    for lay in layers:
        for i, v in enumerate(lay):
            out[i] += v
    return out


def softclip(x: list, drive: float = 1.0) -> list:
    return [math.tanh(v * drive) for v in x]


def normalize(x: list, peak: float = 0.85) -> list:
    m = max(1e-9, max(abs(v) for v in x))
    return [v * (peak / m) for v in x]


def fadeout(x: list, ms: float = 8.0) -> list:
    k = min(len(x), int(SR * ms / 1000))
    for i in range(k):
        x[len(x) - k + i] *= 1.0 - i / k
    return x


# ---------------------------------------------------------------- receitas
def shot_rifle() -> list:
    begin(101)
    body = expdec(sweep(0.09, 320, 90, 0.5), 0.03)
    crack = expdec(hpf(noise(0.07), 2600.0), 0.014)
    tail = gain(lpf(noise(0.14), 1800.0), 0.5)
    s = mix(gain(body, 0.9), gain(crack, 1.1), expdec(tail, 0.03))
    return fadeout(normalize(softclip(s, 1.4), 0.8))


def shot_cannon() -> list:
    begin(202)
    boom = expdec(sweep(0.35, 160, 45, 0.7), 0.11)
    blast = expdec(lpf(noise(0.3), lambda t: 4000 - 3000 * t), 0.06)
    crack = expdec(hpf(noise(0.05), 3000.0), 0.008)
    s = mix(gain(boom, 1.2), gain(blast, 0.8), gain(crack, 0.7))
    return fadeout(normalize(softclip(s, 1.6), 0.9))


def shot_light() -> list:
    begin(203)
    boom = expdec(sweep(0.18, 240, 70, 0.6), 0.06)
    blast = expdec(lpf(noise(0.16), 3200.0), 0.035)
    s = mix(gain(boom, 1.0), gain(blast, 0.7))
    return fadeout(normalize(softclip(s, 1.4), 0.85))


def shot_rocket() -> list:
    begin(303)
    ignite = expdec(hpf(noise(0.12), 1800.0), 0.03)
    whoosh = gain(lpf(noise(0.42), lambda t: 700 + 2400 * t), 0.9)
    env = [math.sin(math.pi * min(1.0, i / (SR * 0.42))) ** 0.7
           for i in range(int(SR * 0.42))]
    whoosh = [v * e for v, e in zip(whoosh, env)]
    thump = expdec(sweep(0.1, 130, 60), 0.04)
    s = mix(ignite, whoosh, gain(thump, 0.8))
    return fadeout(normalize(softclip(s, 1.3), 0.85))


def shot_tesla() -> list:
    begin(404)
    n = int(SR * 0.4)
    buzz = square(0.4, 92.0, 0.42)
    gate = []
    for i in range(n):
        t = i / n
        # arco: amplitude com flicker rápido + decaimento
        flick = 0.6 + 0.4 * (rnd() * 0.5 + 0.5)
        gate.append(flick * (1.0 - t) ** 1.2)
    crackle = [abs(rnd()) ** 3 * (rnd()) for _ in range(n)]
    crackle = hpf(crackle, 3000.0)
    s = mix(gain([v * g for v, g in zip(buzz, gate)], 0.7),
            gain([v * g for v, g in zip(crackle, gate)], 1.3),
            gain(expdec(sweep(0.15, 600, 150, 0.5), 0.05), 0.5))
    return fadeout(normalize(softclip(s, 1.5), 0.88))


def shot_flame() -> list:
    begin(505)
    n = int(SR * 0.36)
    roar = lpf(brown(0.36), lambda t: 500 + 900 * math.sin(math.pi * t))
    env = [min(1.0, i / (SR * 0.04)) * (1.0 - i / n) ** 1.1 for i in range(n)]
    hiss = gain(hpf(noise(0.36), 2200.0), 0.5)
    s = mix([v * e for v, e in zip(roar, env)],
            [v * e for v, e in zip(hiss, env)])
    return fadeout(normalize(softclip(s, 1.2), 0.8))


def shot_claws() -> list:
    begin(606)
    swipe = hpf(noise(0.12), lambda t: 5000 - 3500 * t)
    s = expdec(swipe, 0.025)
    snap = expdec(sweep(0.05, 500, 180, 0.5), 0.012)
    s = mix(s, gain(snap, 0.6))
    return fadeout(normalize(softclip(s, 1.3), 0.8))


def explode_small() -> list:
    begin(707)
    fire = expdec(lpf(noise(0.5), lambda t: 5000 - 4400 * t), 0.09)
    sub = expdec(sweep(0.4, 110, 38, 0.8), 0.13)
    debris = gain([abs(rnd()) ** 4 * rnd() * 3 for _ in range(int(SR * 0.5))], 1.0)
    debris = hpf(debris, 1200.0)
    tail = expdec(debris, 0.16)
    s = mix(gain(fire, 0.9), gain(sub, 1.1), gain(tail, 0.5))
    return fadeout(normalize(softclip(s, 1.7), 0.92))


def explode_big() -> list:
    begin(808)
    core = expdec(lpf(noise(1.1), lambda t: 6000 - 5600 * t), 0.22)
    sub = expdec(sweep(0.9, 90, 28, 0.8), 0.32)
    rumble = gain(expdec(lpf(brown(1.2), 350.0), 0.5), 1.6)
    crack = gain(expdec(hpf(noise(0.2), 2500.0), 0.05), 0.8)
    s = mix(gain(core, 0.9), gain(sub, 1.0), gain(rumble, 0.9),
            gain(crack, 0.7))
    return fadeout(normalize(softclip(s, 1.9), 0.95), 25.0)


def ui_click() -> list:
    begin(909)
    tick = expdec(hpf(noise(0.03), 3000.0), 0.004)
    tone = expdec(square(0.045, 1150.0, 0.5), 0.012)
    s = mix(gain(tick, 0.8), gain(tone, 0.7))
    return fadeout(normalize(s, 0.75))


def ui_select() -> list:
    begin(910)
    s = mix(gain(expdec(square(0.07, 880.0, 0.35), 0.02), 0.8),
            gain(expdec(square(0.05, 1320.0, 0.35), 0.014), 0.5))
    return fadeout(normalize(s, 0.75))


def ui_error() -> list:
    begin(911)
    n1, n2 = int(SR * 0.11), int(SR * 0.16)
    a = square(0.11, 392.0, 0.5)
    b = square(0.16, 311.0, 0.5)
    env1 = [1.0 - i / n1 for i in range(n1)]
    env2 = [min(1.0, i / (SR * 0.004)) * (1.0 - i / n2) for i in range(n2)]
    s = cat(mul(a, env1), [0.0] * int(SR * 0.02), mul(b, env2))
    return fadeout(normalize(softclip(s, 1.2), 0.7))


def build_done() -> list:
    begin(912)
    bell = expdec(sweep(0.4, 660, 655, 1.0), 0.12)
    bell2 = gain(expdec(sweep(0.5, 990, 980, 1.0), 0.16), 0.55)
    s = mix(gain(bell, 0.9), bell2)
    return fadeout(normalize(s, 0.8))


def place_build() -> list:
    begin(913)
    thud = expdec(sweep(0.22, 140, 55, 0.7), 0.06)
    clank = gain(hpf(noise(0.08), 1800.0), 0.6)
    s = mix(gain(thud, 1.1), expdec(clank, 0.02))
    return fadeout(normalize(softclip(s, 1.4), 0.85))


def power_down() -> list:
    """Descida 700→210 Hz com tremolo — alerta de energia baixa."""
    begin(914)
    s = sweep(0.45, 700.0, 210.0, 1.0)
    n = len(s)
    s = mul(s, [(0.6 + 0.4 * math.sin(2 * math.pi * 14 * i / SR))
                * (1.0 - i / n) for i in range(n)])
    return fadeout(normalize(softclip(s, 1.1), 0.75))


def repair_tick() -> list:
    begin(915)
    out = []
    for k in range(5):
        tick = expdec(hpf(noise(0.035), 2400.0), 0.006)
        out.extend([0.0] * int(SR * 0.03) + [v * (1.0 - 0.12 * k) for v in tick])
    return fadeout(normalize(mix(out, gain(expdec(square(0.35, 180.0, 0.25), 0.12), 0.25))), 0.7)


def sell_coin() -> list:
    begin(916)
    a = expdec(sweep(0.12, 988, 988), 0.05)
    b = expdec(sweep(0.25, 1319, 1319), 0.09)
    s = mix(gain(a, 0.8) + [0.0] * int(SR * 0.09),
            [0.0] * int(SR * 0.09) + gain(b, 0.7))
    return fadeout(normalize(s, 0.75))


# ------------------------------------------------- ambientes (loops p/ M8)
def amb_electric() -> list:
    """Zumbido de alta voltagem — loop (múltiplo inteiro de 1 ciclo de 50 Hz)."""
    begin(950)
    dur = 4.0
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        v = (math.sin(2 * math.pi * 50 * t) * 0.5
             + math.sin(2 * math.pi * 100 * t) * 0.25
             + math.sin(2 * math.pi * 150 * t) * 0.12
             + math.sin(2 * math.pi * 300 * t) * 0.05)
        v *= 0.7 + 0.3 * math.sin(2 * math.pi * 0.5 * t)
        out.append(v)
    crack = hpf(noise(dur), 4000.0)
    out = mix(out, gain([abs(rnd()) ** 6 * rnd() * 4 for _ in range(n)], 0.4))
    return normalize(gain(out, 1.0), 0.5)


def amb_wind() -> list:
    begin(951)
    dur = 4.0
    n = int(SR * dur)
    w = lpf(brown(dur), lambda t: 300 + 250 * math.sin(2 * math.pi * (1.0 / dur) * t * 3))
    return normalize(gain(w, 2.5), 0.45)


def amb_diesel() -> list:
    begin(952)
    dur = 4.0
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        # batida de motor 4 tempos ~ 8 Hz com harmônicos
        v = math.sin(2 * math.pi * 47 * t) * 0.6
        v += math.sin(2 * math.pi * 94 * t) * 0.25
        v += math.sin(2 * math.pi * 141 * t) * 0.12
        beat = 0.6 + 0.4 * abs(math.sin(2 * math.pi * 4 * t))
        v *= beat
        out.append(v)
    out = mix(out, gain(lpf(noise(dur), 400.0), 0.5))
    return normalize(gain(out, 1.1), 0.5)


SOUNDS = {
    "shot_rifle": shot_rifle,
    "shot_cannon": shot_cannon,
    "shot_light": shot_light,
    "shot_rocket": shot_rocket,
    "shot_tesla": shot_tesla,
    "shot_flame": shot_flame,
    "shot_claws": shot_claws,
    "explode_small": explode_small,
    "explode_big": explode_big,
    "ui_click": ui_click,
    "ui_select": ui_select,
    "ui_error": ui_error,
    "build_done": build_done,
    "place_build": place_build,
    "power_down": power_down,
    "repair_tick": repair_tick,
    "sell_coin": sell_coin,
    "amb_electric": amb_electric,
    "amb_wind": amb_wind,
    "amb_diesel": amb_diesel,
}


def write_wav(name: str, samples: list) -> pathlib.Path:
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, v)) * 32767))
            for v in samples)
        w.writeframes(frames)
    return path


def main() -> int:
    names = sys.argv[1:] or list(SOUNDS)
    bad = [n for n in names if n not in SOUNDS]
    if bad:
        print("desconhecidos:", ", ".join(bad))
        print("disponíveis:", ", ".join(SOUNDS))
        return 1
    for n in names:
        samples = SOUNDS[n]()
        peak = max(abs(v) for v in samples)
        dur = len(samples) / SR
        assert peak > 0.1, f"{n}: silencioso (peak={peak:.3f})"
        assert peak <= 1.0, f"{n}: clipping (peak={peak:.3f})"
        p = write_wav(n, samples)
        print(f"  {n:<16} {dur:5.2f}s  peak={peak:.2f}  {p.name}")
    print(f"{len(names)} som(ns) gerado(s) em {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
