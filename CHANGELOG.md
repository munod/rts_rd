# Changelog

Todas as mudanças notáveis neste projeto são documentadas aqui.

O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/)
e o projeto adota [Semantic Versioning](https://semver.org/lang/pt-BR/).

## [Não lançado]

### Adicionado

- **Áudio completo (M8) — pipeline 100% local:**
  - `AudioManager` (autoload): pool de vozes, buses `SFX`/`EVA` com filtro de
    rádio retrô (band-pass + distorção), limiter no Master
  - **20 SFX procedurais** determinísticos (`tools/gen_sfx.py`, stdlib, seed
    fixa): tiros por arma, explosões, UI, construção, alerta de energia
  - **10 vozes da EVA em PT-BR** (`tools/gen_voice.py`, Kokoro-82M,
    Apache-2.0): energia baixa, base sob ataque, silos, unidade pronta,
    construção, ataque inimigo, perda, vitória/derrota, sabotagem
  - Loop de ambiente (vento) na partida
  - Manifesto `audio-assets.json` (sha12 + licenças + regeneração)
  - AudioLDM **recusado** por licença CC-BY-NC (bloqueia publicação)
- **VFX:** fumaça abaixo de 50% de HP, decals persistentes (cratera com
  destroços, queimadura) e faíscas na morte de unidades
- **QoL + juice de UI (M11):** barra de progresso na fila, tooltips com
  energia/requisito, névoa com borda suave, sombras projetadas, screen shake,
  créditos animados e pulso na barra de energia
- **Energia tática (M12):** rotas de prioridade (Equilibrado/Defesas/
  Produção) na power bar, **sabotagem de rede** com blecaute de 12 s na IA
  ($750, recarga 60 s), IA que se recolhe sob blecaute, GDD 03 §6.4 e
  voice-line da EVA "Sabotagem executada"
- **Personalidade das unidades (M14):** traços determinísticos
  (Cauteloso/Disciplinado/Agressivo) como peso em alvo autônomo, veterania
  com insígnia (+6% dano/nível) e 4 barks de unidade (seleção/move/ataque/
  sob fogo)
- **Menu de opções:** overlay com volumes **Geral/Efeitos/Vozes (EVA)/Música**,
  tremor de câmera e tela cheia — persiste em `user://settings.cfg`, aplica no
  boot; acessível do menu (**Opções**) e da partida (2ª linha da barra de
  modo, que também corrigiu o clipping do botão Sabotar)
- **Identidade visual (SpriteCook, 54 de 60 créditos):** 4 cursores
  (seta/mira/movimento/proibido) nas formas nativas do Godot, moldura
  9-slice aço+vermelho (`UiStyle.frame()`) em botões do menu, painel de
  opções, sidebar e barra inferior, e emblema escudo+raio no menu
- **Campanha (M15/M16, Fase 2):** sistema completo de missões no estilo
  Red Alert — **duas campanhas** (Coalizão Ocidental × Pacto Oriental) com
  progresso independente, escolha de facção no menu (jogar de soviético
  funciona), listas com desbloqueio em sequência, briefings com lore e
  debriefing no fim; **28 missões no total (14 + 14, meta do Red Alert)**
  com 5 tipos de objetivo (`destroy`/`protect`/`survive_waves`/
  `survive_time`/`reach`); `MissionController` avalia objetivos
  `destroy`/`protect`/`survive_waves` (primários e secundários) e o
  progresso é garantido por QUALQUER caminho de fim de partida;
  painel de OBJETIVOS na HUD e "Próxima missão" na tela de fim
- **Onboarding de 60 s (M9):** 5 dicas contextuais que avançam quando o
  jogador faz a ação (10 s de fallback), salvas em `user://onboarding.cfg`
- **Trilha (M8):** loop procedural escuro de 19,2 s em Am
  (`tools/gen_music.py`), bus `Music`, toca na partida

### Alterado

- **Barks menos repetitivos:** cooldown **por fala** (`bark_fogo` 8 s,
  demais 1,5–2 s) no lugar do cooldown global de 1,2 s, e **prioridade de
  canal**: alertas da EVA interrompem barks, barks nunca enfileiram e ficam
  calados 5 s após qualquer alerta
- **Modo Sobrevivência (M13):** ondas crescentes da borda leste, escolha de
  upgrade 3-de-5 entre ondas (dano/velocidade/energia/créditos/reparo),
  HUD de status, pontuação e botão no menu — testável de ponta a ponta com
  `RTS_SURVIVAL=1` + `RTS_SURVTEST=1`
- **Fix:** `RTS_SHOT` salvava a captura mas não fechava o jogo
- **Identidade Protocolo 96 (M10):** nome definitivo, intro de 1956 no menu,
  Ígneo na UI, lore no GDD (Coalizão Ocidental × Pacto Oriental)
- `CHANGELOG.md` e `docs/plano-ciclo-protocolo96.md`

### Planejado (restante do ciclo)

Ver [`docs/plano-ciclo-protocolo96.md`](docs/plano-ciclo-protocolo96.md):
trilha (música) · M9 tuning fino das dificuldades · onboarding 60 s.

## [0.1.0] — 2026-12-03

Vertical slice jogável de RTS 1v1 vs IA em Godot 4.7, estilo *Command &
Conquer: Red Alert*, com pixel art top-down. GDD completo em PT-BR.

### Adicionado

- **GDD completo** (`docs/`, 10 documentos): visão geral, facções, economia,
  unidades/estruturas, sistemas, interface, IA, arte/som, roadmap e debug
- **M1–M4 — mundo e base**: mapa 128×96 com terreno assado, minério/gems,
  câmera com rolagem por borda + zoom, seleção por banda/grupos de controle,
  pathfinding A* com obstáculos e custo de terreno, formação em espiral,
  construção com sidebar estilo C&C (fila única, build radius, ghost com
  motivo de recusa, rally point)
- **M3 — economia**: coletor → refinaria → créditos, silos com queima de
  excedente, energia elétrica com déficit proporcional (produção lenta,
  defesas/radar desligam)
- **M5–M6 — combate e UI**: matriz de armaduras (infantaria/leve/peso/
  paredes), dano em área, repair/sell, captura por engenheiro, power bar,
  minimapa clicável, painel de seleção com HP, hotkeys, mensagens e tela de
  fim
- **M7 — IA**: build order em fases, expansão, ondas com formação, defesa de
  base e coletores, condição de vitória
- **M8 — arte**: sprites pixel art (10 unidades, 16 construções, terreno e
  ícones) via SpriteCook, manifesto `spritecook-assets.json`, `SpriteBank`
  com cache
- **Menu principal** com seleção de 3 dificuldades (Fácil/Normal/Difícil) e
  `RTS_DIFFICULTY=` para testes
- **Métricas de partida**: `[METRICS]` no fim da simulação (renda/min, 1º
  veículo, duração) via `RTS_DEBUG=1`
- **Ferramentas de diagnóstico**: PathLog (`RTS_PATHLOG=1`), cenários de
  reprodução (`RTS_REPRO`, `RTS_REPRO_COMBAT`), suíte de smoke (33
  verificações), análise de órbita (`tools/*.py`) e agente `video_analyst`
  (análise de vídeo de gameplay frame a frame)

### Corrigido

- **Produção militar da IA travada pela reserva do plano (M9):** o 1º
  veículo na Normal saía em 295 s (meta ~3–4 min) porque `_reserve()`
  virava o custo da próxima construção do plano (2000 da refinaria) e
  exigia 2800 para enfileirar um tanque — com a reserva forçada de 500
  nos tanques + produção em razão 1:3, o 1º veículo caiu para
  **248 s (−16%)**; Easy 397 s, Hard 201 s; escada de dificuldades
  preservada (A/B com worktree, `[DIAG-TANK]`)

- **Orbitamento esporádico** de unidades (waypoint ocupado + desvio local
  excessivo) — episódios −66%, medido por A/B: `README.md` → "Orbitamento"
- **Attack-move atravessando o inimigo** (ramo morto `has_method` +
  retomada de ordem) — frames em `ATTACK` de 0,4% → 33,2%
- **Alcance das armas** ignorado (unidades colavam no alvo) — mediana de
  distância em ATK de 51 → 83 px
- Efeitos de tiro visíveis (`FxLayer` em z=12: muzzle flash, hit flash,
  traçante)
- Unidades travadas em "paredes invisíveis", construções encostadas,
  coletor travado no dock, IA atacando as próprias unidades e economia da IA
  bloqueada pela reserva do plano (renda +53%)

### Notas

- Stack: Godot 4.7.2 (mono), GDScript, sem dependências externas de build.
- Balanceamento centralizado em `game/scripts/data/content.gd`.
