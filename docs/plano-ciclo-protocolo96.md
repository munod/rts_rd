# Plano — Ciclo "Protocolo 96"

> Decisões fixadas com o usuário (sessão 2026-12-03):
>
> - **Nome definitivo do jogo:** **Protocolo 96**
> - **Objetivo:** publicar (Steam/itch.io)
> - **Multiplayer:** Fase 2 (lockstep depois; sem netcode neste ciclo)
> - **Lore:** Protocolo 96 (1946–1952 Ígneo → 1956 Protocolo) — alinhar GDD e UI
> - **Próximo ciclo (6 entregas):** identidade · áudio/VFX · QoL/juice ·
>   energia tática + blecaute · modo sobrevivência · personalidade das unidades

## Ordem de execução

```
M10 Identidade Protocolo 96 → M8 Áudio/VFX → M11 QoL+juice
→ M12 Energia tática+blecaute → M13 Modo Sobrevivência → M14 Personalidade
(paralelo, não bloqueia: M9 tuning fino + onboarding 60 s)
```

Racional da ordem: M10 primeiro porque renomeia textos/UI que os outros
itens reutilizam; M8 antes de M14 porque a personalidade depende das vozes.

Critério de pronto de cada entrega (herdado do GDD 09 §4): import 0 erros,
smoke 33/33, `task_plan.md` e `progress.md` atualizados.

---

## M10 — Identidade Protocolo 96

- [ ] Título "Protocolo 96" no menu (`menu.gd`), `project.godot`
      (`config/name`) e cabeçalho do `README.md`
- [ ] **Intro de 1956** como tela de abertura do menu (texto da lore abaixo)
- [ ] **Ígneo**: renomear "Silo de Minério" → "Silo de Ígneo" (sidebar) e
      alinhar termo do GDD 03 (`docs/03-economia.md`)
- [ ] Alinhar vocabulário da lore em `docs/01-visao-geral.md` e
      `docs/02-faccoes.md`: Coalizão Ocidental × Pacto Oriental, Protocolo 96,
      Ígneo, Era da Eletro-Metalurgia
- [ ] Aceite: captura do menu com intro (`RTS_MENU_SHOT`), smoke 33/33

### Texto da intro (tela de título)

> 1956. Não existem bombas atômicas. O mundo não queima em fogo nuclear —
> ele ferve em alta voltagem.
> Nas fronteiras divididas da Europa, o Minério vale mais que ouro e a
> eletricidade é a única moeda da sobrevivência. Sem energia, seus radares
> cegam. Suas defesas morrem. Sua base cai.
> As ordens foram dadas. O Protocolo 96 está ativo. Colete o minério,
> proteja suas usinas e esmague o comando inimigo.

---

## M8 — Áudio + VFX (fecha a pendência nº 1 do task_plan)

### Pipeline de geração local (decidido na pesquisa)

| Camada | Ferramenta | Licença | Papel |
|---|---|---|---|
| Vozes EVA + barks | **Kokoro 82M** (`tools/gen_voice.py`, PT-BR, CPU) | Apache 2.0 ✅ | falas de comando/alerta |
| Ambiências e efeitos longos | **Stable Audio Open 1.0** (RTX 3060 12 GB, offline) | Stability Community (<US$1M) ✅ | motor diesel, zumbido de alta voltagem, vento |
| SFX de combate/UI | **Procedural no Godot** (gdfxr / Gator Audio Studio) | MIT ✅ | tiros, explosões, cliques, construção |
| ~~AudioLDM~~ | ~~text-to-sfx~~ | ❌ CC-BY-NC | descartado (bloqueia publicação) |

- Nada roda em runtime: gera uma vez, versiona WAV/.sfxr no git (mesmo modelo
  do `spritecook-assets.json` → manifesto `audio-assets.json`)
- Efeito de rádio da EVA = bus `EVA` com `AudioEffectFilter` +
  `AudioEffectDistortion` (nativo do Godot)

### Entregas

- [ ] `tools/gen_voice.py` — vozes PT-BR ("Energia baixa", "Base sob ataque",
      "Ígneo esgotado") + barks de unidade
- [ ] Buses de áudio: `SFX` (limites/volume) e `EVA` (rádio retrô)
- [ ] ~15–20 SFX procedurais: tiros por tipo de arma, explosão, clique de UI,
      construção, alerta, seleção
- [ ] 2–3 ambientes via Stable Audio Open (script em `tools/`)
- [ ] Manifesto `audio-assets.json` (prompt/seed/modelo p/ auditoria)
- [ ] VFX: explosões animadas no `FxLayer`, fumaça abaixo de 50% HP,
      destroços persistentes no terreno
- [ ] Identidade sonora por facção: diesel/secos (Aliados) × arcos/zumbido
      (Soviéticos)
- [ ] Aceite: som em cada evento de combate; smoke verde

---

## M11 — QoL + juice de UI

- [ ] Fila: preenchimento semitransparente no ícone + contador "x3"
- [ ] Tooltips: custo, **+MW gerado**, pré-requisito (Refinaria/Fábrica)
- [ ] Névoa de guerra com borda suave (shader/máscara, sem serrilhado)
- [ ] Sombra projetada nas unidades (sprite preto com offset)
- [ ] Screen shake proporcional ao tamanho da explosão
- [ ] Créditos com contador animado; pulso na barra de energia ao construir
      usina
- [ ] Aceite: fila e tooltip visíveis em captura; névoa sem serrilhado

---

## M12 — Energia tática + blecaute (diferencial de lore)

- [ ] Redirecionamento de energia entre setores na power bar existente
      (ex.: sobrecarregar defesas ↔ manter radar/produção)
- [ ] **Sabotagem**: blecaute temporário que cega a névoa de guerra do
      inimigo (liga `fog_of_war` + sistema de energia)
- [ ] IA reage/precavê-se do blecaute
- [ ] Balancear em `content.gd`
- [ ] Aceite: cenário de teste A/B; smoke verde; tuning registrado

---

## M13 — Modo Sobrevivência

- [ ] Hordas progressivas reaproveitando o sistema de ondas da IA
- [ ] **Upgrades aleatórios** entre ondas
- [ ] Entrada no menu principal (ao lado de "Jogar") + pontuação/onda máxima
- [ ] Aceite: partida completa headless do início ao fim; menu com 2 modos

---

## M14 — Personalidade das unidades

- [ ] **Veterania**: XP por sobrevivência → bônus leve + insígnia visual
- [ ] **Barks** curtos (selecionar/mover/atacar/dano) — usa a base do M8
- [ ] **2–3 traços leves por seed determinística** (agressivo/cauteloso/
      disciplinado) só como pesos em prioridade de alvo em modo autônomo
- [ ] Regra inegociável: **comando explícito sempre vence** a personalidade
- [ ] Aceite: determinístico entre execuções; HUD mostra o traço quando ativo

---

## Paralelo (não bloqueia o ciclo)

- **M9 tuning fino**: custos/tempo por dificuldade com `[METRICS]` +
  validação jogável das 3 dificuldades
- **Onboarding 60 s**: cenário "Treinamento Rápido" ou tooltips dinâmicos
  (Usina → Refinaria → Coletor → Quartel) antes de playtest externo

## Fora deste ciclo (Fase 2 — registro no task_plan §4)

Campanha · Co-op · Multiplayer lockstep + replays · editor de mapas /
Steam Workshop · formação com líder · naval/aéreo/superarmas.
