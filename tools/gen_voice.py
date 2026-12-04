#!/usr/bin/env python3
"""Gera as vozes da EVA do Protocolo 96 com Kokoro (PT-BR, 100% local).

Kokoro 82M — pesos Apache 2.0 (uso comercial liberado), roda em CPU.

Setup (uma vez):
    cd tools
    uv venv --python 3.12 .venv-kokoro
    .venv-kokoro/bin/pip install torch --index-url https://download.pytorch.org/whl/cpu
    .venv-kokoro/bin/pip install "kokoro>=0.9.4" soundfile

Geração (sempre a partir de tools/):
    .venv-kokoro/bin/python gen_voice.py [id ...]

Saída: game/assets/audio/voice/*.wav (24 kHz mono) — versionados no git,
igual aos sprites. O Godot importa como AudioStreamWAV; o filtro de rádio
é aplicado pela bus EVA em runtime (audio_manager.gd).
"""
import pathlib
import sys

OUT = pathlib.Path(__file__).resolve().parent.parent / "game" / "assets" / "audio" / "voice"

# id -> fala (PT-BR). Curtas: EVA não tem frase longa no jogo.
LINES = {
    "energia_baixa": "Energia baixa.",
    "base_ataque": "Base sob ataque!",
    "ataque_inimigo": "O inimigo está montando um ataque.",
    "perdida": "Perdemos uma unidade.",
    "silos": "Silos necessários.",
    "unidade_pronta": "Unidade pronta.",
    "construcao_pronta": "Construção concluída.",
    "vitoria": "Vitória! A base inimiga foi destruída.",
    "derrota": "Nossa base foi destruída.",
    "sabotagem": "Sabotagem executada. Rede inimiga fora do ar.",
    # barks das unidades (M14 — personalidade)
    "bark_sim": "Às ordens.",
    "bark_move": "Movendo.",
    "bark_ataque": "Alvo à vista!",
    "bark_fogo": "Estamos sob fogo!",
}

VOICE = "pf_dora"   # voz feminina pt-br; ver KPipeline(lang_code='p')
SPEED = 1.05        # levemente mais rápida = tom de comando


def main() -> int:
    import numpy as np
    import soundfile as sf
    from kokoro import KPipeline

    only = set(sys.argv[1:])
    lines = {k: v for k, v in LINES.items() if not only or k in only}
    if not lines:
        print("ids desconhecidos:", ", ".join(only))
        return 1

    OUT.mkdir(parents=True, exist_ok=True)
    pipe = KPipeline(lang_code="p")   # pt-br

    def to_np(x):
        if hasattr(x, "numpy"):
            x = x.numpy()
        return np.asarray(x, dtype=np.float32)

    for key, text in lines.items():
        chunks = [to_np(a) for _, _, a in pipe(text, voice=VOICE, speed=SPEED)]
        audio = np.concatenate(chunks) if len(chunks) > 1 else chunks[0]
        # corta silêncio das bordas (threshold simples de RMS)
        sr = 24000
        env = np.abs(audio)
        k = max(1, int(sr * 0.01))
        rms = np.convolve(env, np.ones(k) / k, mode="same")
        idx = np.where(rms > 0.01)[0]
        if len(idx) > 0:
            audio = audio[max(0, idx[0] - 1000): min(len(audio), idx[-1] + 2000)]
        dur = len(audio) / sr
        assert dur > 0.2, f"{key}: curto demais ({dur:.2f}s)"
        peak = float(np.max(np.abs(audio)))
        assert peak > 0.05, f"{key}: silencioso (peak={peak:.3f})"
        audio = np.clip(audio / max(peak, 1.0) * 0.9, -1.0, 1.0)
        sf.write(OUT / f"{key}.wav", (audio * 32767).astype(np.int16), sr)
        print(f"  {key:<20} {dur:5.2f}s  peak={peak:.2f}")
    print(f"{len(lines)} fala(s) em {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
