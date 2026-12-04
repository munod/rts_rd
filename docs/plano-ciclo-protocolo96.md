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

- [x] `tools/gen_voice.py` — vozes PT-BR ("Energia baixa", "Base sob ataque",
      "Silos necessários"… "Sabotagem executada" — 10 falas, voz `pf_dora`
- [x] Buses de áudio: `SFX` (pool de 12, anti-spam 50 ms) e `EVA`
      (band-pass 1,5 kHz + distorção = rádio retrô) + limiter no Master
- [x] 20 SFX procedurais (`tools/gen_sfx.py`, seed fixa): tiros por arma,
      explosões, cliques, construção, alerta de energia, venda/reparo
- [x] Ambiente: loop de vento sem emenda (procedural; os outros 2 loops —
      zumbido elétrico e diesel — estão gerados e disponíveis em
      `game/assets/audio/sfx/`)
- [x] Manifesto `audio-assets.json` (sha12/duração/modelo/licença)
- [x] VFX: fumaça abaixo de 50% HP, decals persistentes (cratera/queimadura,
      máx. 40), faíscas na morte
- [x] Identidade sonora por facção: canhão/diesel (Aliados) × tesla/arco
      (Soviéticos) via som por tipo de arma
- [x] Aceite: som em cada evento de combate (filme 15 s com trilha de áudio,
      `volumedetect` mean −17,8 dB); smoke 33/33

### Pendente do M8

- [x] **Trilha (música)** — `tools/gen_music.py`, loop de 19,2 s em Am
      (sub-bass, drone com LFO, arp metálico, hi-hat), bus `Music`,
      `set_music("theme_loop")` na partida — commit `36c9a51`
- [ ] (opcional) ambiências geradas por **Stable Audio Open** na RTX 3060 —
      o loop procedural cobre o caso de uso atual

---

## M11 — QoL + juice de UI ✅

- [x] Fila: barra de progresso no rodapé do botão (ativo) + contador "×N"
      já existente nas unidades
- [x] Tooltips: custo, **energia %+d MW** gerada/consumida e pré-requisito
      (mensagem de `building_unlocked`); unidades com HP
- [x] Névoa de guerra com borda suave (`texture_filter = LINEAR` na máscara)
- [x] Sombra projetada nas unidades (elipse 1,4×0,75 deslocada) e nos prédios
- [x] Screen shake proporcional: morte de unidade 1,5–2,5 px, prédio 6 px
      (`camera.shake()`, decai em ~0,1 s via `offset`)
- [x] Créditos com contador animado; pulso branco na barra de energia ao
      concluir uma usina (`power_bar.pulse`)
- [x] **Bônus:** `RTS_SHOT` agora fecha o jogo depois de salvar (o README
      prometia e o código não fazia)
- [x] Aceite: captura `docs/img/gameplay_m11.png` (névoa suave visível),
      import 0 erros, smoke 33/33

---

## M12 — Energia tática + blecaute ✅

- [x] **Rotas de energia** (Equilibrado/Defesas/Produção) na power bar:
      limiar de defesas 0,50/0,75/0,25 e déficit da produção ×1,00/×1,35/×0,65
- [x] **Sabotagem**: blecaute de 12 s na rede inimiga ($750, recarga 60 s) —
      geração inimiga zerada (déficit 100%), defesas desligam, produção a 15%
- [x] **IA reage**: sob blecaute não lança ondas; o plano já recompõe usina
      quando `ratio < 1,2` (reação econômica existente)
- [x] EVA "Sabotagem executada" + som `power_down`; botões com estado
      (Recarga Ns / Ativa! Ns) e tooltips explicando as rotas
- [x] Constantes balanceáveis em `Content.SABOTAGE`; GDD 03 §6.4
- [x] Aceite: smoke **36/36** (novos checks `rota_limiares`,
      `sabotagem_ativa` com déficit 1,00, `sabotagem_recarga`)

---

## M13 — Modo Sobrevivência ✅

- [x] **`SurvivalController`** (`scripts/systems/survival.gd`): 1ª onda aos
      60 s, intervalo que encolhe (45 s − 1,5×onda, mín. 25 s; Fácil +15 s /
      Difícil −10 s), tamanho `3 + 2×onda` (máx. 26), roster por faixa de
      onda (fuzileiro/rocket → leve → médio → pesado), spawn na borda
      leste, ataque em formação à base do jogador
- [x] **Upgrades entre ondas**: onda limpa → painel com **3 de 5** opções
      (Munição perfurante +15% dano · Motores reforçados +12% velocidade ·
      Rede reforçada +100 MW · Bônus de guerra +$700 · Reparo de campo);
      timeout de 20 s escolhe a 1ª; **headless escolhe automático**
- [x] **Menu**: botão "Sobrevivência" ao lado de "Jogar"
      (`RTS_MENU_PAGE=main` captura a página); `RTS_SURVIVAL=1` para testes
- [x] Sem IA macro no modo (a base inimiga permanece como alvo);
      HUD "SOBREVIVÊNCIA · onda N · score N · próxima em Ns"
- [x] Pontuação por baixada (custo/10) em `GameState.surv_score`
- [x] Aceite: partida completa headless (ondas 1–3 → derrota do jogador
      passivo aos 157 s = caminho "fim" exercitado) + auto-teste
      `RTS_SURVTEST=1` (onda limpa → upgrade `credits`/`power` → score 510 →
      quit) + captura `docs/img/menu_main.png` + smoke 36/36

---

## M14 — Personalidade das unidades ✅

- [x] **Traços determinísticos** (seed `spawn_seq`+pid, `Unit.trait_for`):
      Cauteloso (×0,78 na prioridade de alvo autônomo) · Disciplinado (neutro)
      · Agressivo (×1,3 em ameaças que podem revidar) — **só no alvo
      autônomo** (`acquire_target`); ordem explícita não passa por lá
- [x] **Veterania**: 1 nível a cada 120 s vivos (máx. 3), +6% de dano por
      nível (hook em `perform_attack`), insígnia dourada acima da barra de HP
      e "Veterano ★N" no painel de seleção
- [x] **Barks** (Kokoro, via bus EVA): "Às ordens." (seleção), "Movendo."
      (move), "Alvo à vista!" (ataque/attack-move), "Estamos sob fogo!"
      (dano) — cooldown global de 1,2 s em `GameState.bark()`
- [x] HUD mostra **Traço: …** sempre que uma unidade é selecionada
      (nada escondido do jogador)
- [x] Aceite: smoke **39/39** com `traito_deterministico` (função pura
      recalculada = mesmo traço), `veterania_bonus` (vet 2 → ×1,12) e
      `bark_cooldown` (2ª fala não empilha)

---

## Paralelo (não bloqueia o ciclo)

- **M9 tuning fino** ✅ — fechado com A/B + `[DIAG-TANK]`: 1º veículo
  Normal 295 → **248 s**, Easy 397 s, Hard 201 s; escada verificada
  (renda 1804/2577/2973, pressão 638/518/395 s). Resta só a
  **validação jogável** (playtest humano — sentir o ritmo de cada nível)
- **Onboarding 60 s** ✅ — `OnboardingHints` (`scripts/ui/hints.gd`):
  5 dicas contextuais no topo que avançam **na ação do jogador** (10 s de
  fallback), salvas em `user://onboarding.cfg`, força com `RTS_HINTS=1`;
  commit `5855803`, captura `docs/img/onboarding.png`

## Fora deste ciclo (Fase 2 — registro no task_plan §4)

Campanha · Co-op · Multiplayer lockstep + replays · editor de mapas /
Steam Workshop · formação com líder · naval/aéreo/superarmas.
