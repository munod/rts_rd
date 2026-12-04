# Task Plan — RTS estilo Command & Conquer: Red Alert

## Goal
Criar um GDD completo (PT-BR) sobre Red Alert e desenvolver um vertical slice
jogável de RTS 1v1 vs IA em Godot 4.7, estilo Red Alert, com pixel art top-down.

## Decisões fixadas com o usuário (sessão 6 — 2026-12-03)
- **Nome definitivo do jogo: "Protocolo 96"** (antes "Red Alert RTS")
- **Objetivo:** publicar (Steam/itch.io)
- **Multiplayer:** Fase 2 (lockstep; fora deste ciclo)
- **Ciclo atual:** `docs/plano-ciclo-protocolo96.md` — M10 identidade →
  M8 áudio/VFX → M11 QoL → M12 energia tática → M13 sobrevivência →
  M14 personalidade · paralelo: M9 tuning + onboarding 60 s
- **Pipeline de áudio local (pesquisado):** Kokoro (vozes PT-BR, Apache) +
  Stable Audio Open (ambiências, RTX 3060) + síntese procedural (gdfxr/Gator);
  **AudioLDM descartado** (CC-BY-NC barra publicação)
- **Changelog:** `CHANGELOG.md` (Keep a Changelog + SemVer)

## Decisions (fixadas com o usuário)
- Engine: **Godot 4.7.2 stable (mono)** — binário no PATH: `godot`
  (`~/.local/bin/godot`); o snap `snap run godot-4` é alternativa válida
  (mesma versão) — verificado na sessão 4
- Escopo MVP: **vertical slice 1v1 vs IA**
- Arte: **pixel art top-down** (gerada via SpriteCook)
- GDD: **Português, Markdown**, em `docs/`
- Projeto Godot em `game/`
- **Dados de balanceamento** centralizados em `game/scripts/data/content.gd`
  (Resource em código, tabela única de tuning) em vez de `.tres`.

## Phases

### M0 — GDD (docs/) ✅
- [x] 01-visao-geral.md … 09-roadmap.md (9 documentos)
Status: **complete**

### M1 — Base do projeto Godot ✅
- [x] `game/project.godot` + estrutura de pastas
- [x] Câmera com rolagem por borda + zoom + limites
- [x] Mapa 128×96 com terreno procedural, obstáculos, estradas, minério/gems
- [x] Seleção por banda e clique (inclui filtro de visão)
Status: **complete**

### M2 — Pathfinding & controle ✅
- [x] A* (AStarGrid2D) com obstáculos e custo por célula
- [x] Separação entre unidades (buckets espaciais)
- [x] Formação em espiral, attack-move (A), parar (S), rally point
Status: **complete**

### M3 — Economia ✅
- [x] Células de minério (regenera) + gems (não regeneram, 2× valor)
- [x] Coletor → refinaria → créditos (FSM completo)
- [x] Silos/armazenamento com queima de excedente
- [x] Energia com déficit proporcional (velocidade + desligamento de defesas)
Status: **complete**

### M4 — Construção ✅
- [x] Sidebar estilo C&C com fila única + fila por produtor
- [x] Build radius + ghost branco/vermelho com motivos de recusa
- [x] Produção de unidades + rally point + cancelamento (clique dir.)
Status: **complete**

### M5 — Combate ✅
- [x] Matriz de dano por tipo de armadura (none/light/heavy/building)
- [x] Armas à distância, projétil simples, dano em área (flame/tesla)
- [x] Prédios destrutíveis, repair (0,5 cr/HP), sell (50%)
- [x] Captura por engenheiro (mecânica de dano/pré-condição)
Status: **complete**

### M6 — UI completa ✅
- [x] Power bar, minimapa clicável (requer Radar), painel de seleção com HP
- [x] Custos/tempos nos botões, estados indisponível/sem saldo/em fila
- [x] Hotkeys (A, S, R, X, H, Esc), mensagens com severidade, tela de fim
Status: **complete**

### M7 — IA & fim de jogo ✅
- [x] Build order em fases, expansão, produção com reserva dinâmica
- [x] Ondas de ataque (≥6 unidades), defesa de base/coletores, recall
- [x] Condição de vitória (sem QG e sem produção) + tela de fim
Status: **complete**

### M8 — Arte & feedback 🟡 (sessão 6 — áudio completo, trilha pendente)
- [x] **Unidades (10)** — SpriteCook, folha 3×3 + soldado rocket
- [x] **Construções (16)** — SpriteCook, folha 4×4 com style reference
- [x] Normalização (`tools/normalize_sprites.py`): remove pixels órfãos por
      componente conexo, redimensiona com filtro point, centraliza em canvas
- [x] `SpriteBank` autoload com cache + raio de conteúdo (alpha bbox)
- [x] `Unit._draw` / `Building._draw` usam PNG com fallback procedural
- [x] Manifesto `spritecook-assets.json` (asset_id + sha12)
- [x] Terreno (tileset) e ícones da sidebar — commit `c462599`
      (`world.gd:_bake_terrain()` assa os tiles 16×16; `SpriteBank.icon_texture()`
      alimenta os 31 botões da sidebar)
- [x] **Áudio — pipeline 100% local** (sessão 6):
      `AudioManager` (autoload; pool de 12 vozes, buses `SFX`/`EVA` com
      band-pass+distorção = rádio retrô, limiter no Master);
      **20 SFX procedurais** (`tools/gen_sfx.py`, seed fixa, stdlib);
      **10 vozes EVA PT-BR** (`tools/gen_voice.py`, Kokoro-82M Apache-2.0);
      loop de ambiente (vento); manifesto **`audio-assets.json`**;
      AudioLDM **recusado** (CC-BY-NC bloqueia publicação)
- [x] Hooks de áudio: tiro por arma (rifle/canho/fogueto/tesla/chama/garras),
      explosão de unidade/prédio, construção, posicionamento, seleção, cliques,
      erro, energia baixa, EVA (base sob ataque, silos, unidade pronta,
      ataque inimigo, vitória/derrota)
- [x] VFX: fumaça abaixo de 50% HP (unidade e prédio), **decals persistentes**
      (cratera com destroços / queimadura, máx. 40), faíscas na morte
- [x] **Trilha** (`tools/gen_music.py`): loop procedural de 19,2 s em Am
      (sub-bass, drone, arp metálico, hi-hat), bus `Music`, loop nativo PCM16
Status: **complete**

### M9 — Balanceamento ✅ (sessão 4 — dificuldades/métricas; sessão 7 — tuning)
- [x] Métricas de partida: `[METRICS]` no fim (`RTS_DEBUG=1`) — renda/min por
      jogador, tempo até o 1º veículo, duração (GameState.print_metrics)
- [x] **3 dificuldades** (GDD 07 §7): renda ×0,8/1,0/1,15 · HP ×0,9/1,0/1,0 ·
      1º ataque 10/8/6 min · onda 4/6/9 · reação de defesa 6/3/1 s ·
      expansão nunca/2ª fase/agressiva · erros intencionais (atraso de ordem)
- [x] Seletor no **menu principal** (Fácil/Normal/Difícil) + `RTS_DIFFICULTY=`
      para testes headless (padrão Normal)
- [x] Bug de economia da IA: reserva do plano (2000) bloqueava o coletor (900)
      para sempre → `_spend_ok(forced_reserve=500)`; IA agora chega a 3
      coletores e renda/min 1255 → 1931 (+53%), 1º tanque ~288 s
- [x] **Onboarding 60 s** (`scripts/ui/hints.gd`): 5 dicas contextuais que
      avançam na ação do jogador, salvas em `user://onboarding.cfg`,
      `RTS_HINTS=1` força — commit `5855803`
- [x] **Tuning fino — 1º veículo (A/B com diagnóstico):**
      causa raiz = `_reserve()` virava o custo do próximo prédio do plano
      (refinaria = 2000) e travava toda produção militar (`spend=false` de
      t=141 a t=353 no `[DIAG-TANK]`) — mesmo sintoma do bug do coletor
      (sessão 4). Correção: escalão 6×inf → 1 blindado (razão 1:3) +
      `_spend_ok(tid, 500)` para tanques.

      | 1º veículo IA | Easy | Normal | Hard |
      |---|---:|---:|---:|
      | baseline | 482–509 s | **295 s** | 249 s |
      | correção | **397 s** | **248 s (−16%)** | **201 s** |

      Escada preservada: renda 1804 < 2577 < 2973; passivo dura
      638 > 518 > 395 s. Normal 4,1 min ≈ meta ~3–4 min do GDD 01 §6.
- [x] Validação jogável de cada dificuldade (sentir o ritmo) — **aprovada em
      playtest humano (2026-12-04)**: "tudo parece bom" — ritmo das 3
      dificuldades + opções/cursores/molduras confirmados pelo jogador
Status: **complete**

### M10 — Identidade Protocolo 96 ✅ (sessão 6 — 2026-12-03)
- [x] Nome: título "PROTOCOLO 96" no menu + `config/name` + README + GDD 01/02/03
- [x] **Intro de 1956** como tela de abertura do menu (lore, botão "Iniciar")
- [x] Ígneo: "Silo de Minério" → "Silo de Ígneo"; termo definido no GDD 03
- [x] Lore (§0) em `01-visao-geral.md`; Coalizão Ocidental × Pacto Oriental em `02-faccoes.md`
- [x] Aceite: capturas `docs/img/menu_intro.png` e `menu_diff.png`; smoke 33/33
Status: **complete**

## Ciclo "Protocolo 96" (roadmap detalhado)
Planejamento completo em [`docs/plano-ciclo-protocolo96.md`](docs/plano-ciclo-protocolo96.md)
— M10 ✅ → M8 áudio/VFX → M11 QoL/juice → M12 energia tática+blecaute →
M13 modo sobrevivência → M14 personalidade das unidades. Changelog em
[`CHANGELOG.md`](CHANGELOG.md).

### M11 — QoL + juice de UI ✅ (sessão 6)
- [x] Fila: barra de progresso no rodapé do botão ativo (`_queue_overlay`)
- [x] Tooltips: custo, energia %+d MW, pré-requisito; unidades com HP
- [x] Névoa com borda suave (`TEXTURE_FILTER_LINEAR` na máscara)
- [x] Sombra projetada em unidades e prédios
- [x] Screen shake (morte de unidade 1,5–2,5 px, prédio 6 px)
- [x] Créditos animados + pulso na barra de energia ao concluir usina
- [x] Fix: `RTS_SHOT` salvava mas não fechava o jogo (README prometia)
- [x] Aceite: `docs/img/gameplay_m11.png`, import 0 erros, smoke 33/33
Status: **complete**

### M12 — Energia tática + blecaute ✅ (sessão 6)
- [x] Rotas de energia (Eq/Defesas/Produção): limiar de defesas 0,50/0,75/0,25,
      déficit da produção ×1,00/×1,35/×0,65 (só jogador; IA equilibrada)
- [x] Sabotagem: blecaute 12 s na rede inimiga, $750, recarga 60 s —
      `Content.SABOTAGE`; EVA + som; botões com estado e tooltips
- [x] IA: não lança ondas sob blecaute; recompõe usina com `ratio < 1,2`
- [x] GDD 03 §6.4 documenta a mecânica
- [x] Smoke **36/36** (checks `rota_limiares`, `sabotagem_ativa`,
      `sabotagem_recarga`)
- Obs.: o plano original previa "cegar a névoa do inimigo"; como a IA não
      usa névoa, o blecaute virou **zerar a geração inimiga** (efeito real e
      observável) — mesma intenção tática, implementação melhor
Status: **complete**

### M13 — Modo Sobrevivência ✅ (sessão 6/7)
- [x] `SurvivalController` (`scripts/systems/survival.gd`): ondas crescentes
      da borda leste (1ª em 60 s, intervalo decrescente, roster evolui)
- [x] Upgrade 3-de-5 entre ondas (dano/velocidade/energia/créditos/reparo),
      painel com timeout de 20 s; headless auto-escolhe
- [x] Menu "Sobrevivência" ao lado de "Jogar" + `RTS_SURVIVAL=1`
      (+ `RTS_SURVTEST=1` = auto-teste do ciclo onda→limpa→upgrade)
- [x] HUD de status (onda/score/próxima); pontuação por baixada
- [x] Aceite: partida completa headless (derrota do jogador passivo aos 157 s),
      auto-teste `SVTEST RESULTADO wave=3 score=510 pow=100`,
      `docs/img/menu_main.png`, smoke 36/36
Status: **complete**

### M14 — Personalidade das unidades ✅ (sessão 7)
- [x] Traços por seed determinística (`Unit.trait_for(spawn_seq, pid)`):
      Cauteloso/Disciplinado/Agressivo como peso em `acquire_target`
      (só alvo autônomo — comando explícito sempre vence)
- [x] Veterania: nível a cada 120 s (máx. 3), +6% dano/nível, insígnia
      dourada + "Veterano ★N" no painel de seleção
- [x] Barks (4 vozes novas = 14 no total): seleção/move/ataque/sob fogo,
      cooldown global 1,2 s (`GameState.bark`)
- [x] HUD exibe o traço ao selecionar (nada escondido)
- [x] Smoke **39/39** (+3 checks: `traito_deterministico`,
      `veterania_bonus`, `bark_cooldown`); sim 300 s sem erros
Status: **complete**

## Fase 2 — roadmap (decidida com o usuário 2026-12-04)

Frente escolhida: **Campanha primeiro** (single-player vende RTS indie; usa a
lore; não depende de netcode nem de novos créditos SpriteCook).

### M15 — Sistema de campanha ✅ (sessão 8)
- [x] `scripts/data/missions.gd` — tabela de missões (dados puros: seed,
      créditos, inimigo, objetivos primários/secundários, briefing/
      debriefing) + progresso em `user://campaign.cfg`
- [x] `scripts/systems/mission.gd` — **MissionController**: avalia
      `destroy`/`protect`/`survive_waves` por frame, falha em objetivo
      primário, vence quando todos os primários cumprem; conecta
      `game_over` para cobrir QUALQUER caminho de fim (inclusive o
      `check_victory` padrão) — debriefing + progresso garantidos
- [x] **3 missões**: 1 "Veias dos Cárpatos" (posto estático, 1946) ·
      2 "Rede em Chamas" (5 ondas reutilizando o SurvivalController com
      `fixed_waves`, proteger refinaria) · 3 "Golpe na Linha 96" (IA hard +
      secundária de radar)
- [x] Menu: página **CAMPANHA** (lista com ✓/bloqueadas por progresso) →
      **briefing** (lore + objetivos) → partida; "Próxima missão ▸" na tela
      de fim; `RTS_MENU_PAGE=camp|brief` para capturas
- [x] HUD: **painel de OBJETIVOS** (▸ primário / ○ secundário / ✓ concluído,
      verde/branco/cinza) + debriefing multilinha na tela de fim
- [x] Infra: `world.map_seed` por missão, sem IA macro em "outpost"/"waves",
      créditos iniciais da missão, prefixo "MISSÃO" no status de ondas
- [x] Fix: `env or "1"` — o `or` do GDScript devolveu **bool** (int=1) e
      sempre caía na missão 1 → parsing explícito de env
- [x] Fix: smoke `sidebar_opaca`/`barra_opaca` esperavam `StyleBoxFlat` —
      agora aceitam a moldura `StyleBoxTexture` assada (opaca por construção)
- [x] Aceite: 3/3 missões com `[MISSION] vitória` headless
      (`RTS_CAMPAIGN=1 RTS_MISSION=N RTS_MISSION_TEST=1`), smoke **39/39**,
      capturas `camp_list_allied/campaign_brief/campaign_objectives.png`
- ⚠️ **Quirk de captura**: `RTS_MENU_SHOT`/`RTS_SHOT` em **fullscreen**
      (2560×1080) retornam um buffer errado no readback — capturar em
      janela (o estado do jogo estava sempre correto; era a leitura do
      framebuffer)

### M16 — Campanha dupla: Aliados × Soviéticos (meta 14+14) ✅ (sessão 8)
> Referência: Red Alert tem 14 missões Aliados + 14 Soviéticos = 28.
> Estratégia decidida: **estrutura agora, conteúdo em lotes** (lote inicial:
> Aliados 1–6 e Soviéticos 1).
- [x] `missions.gd` reestruturado em **`campaigns()`** — duas campanhas com
      título/subtítulo/accent da facção, lista própria e **progresso
      independente** (`done_allied`/`done_soviet` no cfg; a chave legada
      `done` migra como progresso das Aliadas)
- [x] **Jogar de soviético funciona de ponta a ponta**: `setup_players`
      recebe a facção da campanha (roster da sidebar inverte: Tanque
      Pesado, Fuzileiro soviético) e a IA inverte o alvo
- [x] Menu: **ESCOLHA A CAMPANHA** (Coalizão Ocidental azul × Pacto
      Oriental vermelho, com subtítulo e contagem) → lista por facção
      (reconstruída, ✓/bloqueadas) → briefing → partida; "Voltar" da lista
      volta à escolha de facção
- [x] **Lote de conteúdo**: Aliados **a1–a6** (as 3 migram + "Operação
      Sombra" posto/destroy, "Noite de Voltagem" 7 ondas+QG, "Martelo e
      Bigorna" IA normal+refinaria) e Soviéticos **s1 "Ofensiva
      Congelada"** (perspectiva do Pacto)
- [x] Infra: `GameState.campaign`, `RTS_CAMPAIGN=allied|soviet` (1 = Aliados),
      `RTS_CAMP=soviet`/`RTS_MENU_PAGE=list|camp` para capturas
- [x] Aceite: **7/7 missões** com `[MISSION] vitória` headless
      (`allied → 0..5`, `soviet → 0`), smoke **39/39**, capturas
      `camp_factions/camp_list_allied/camp_list_soviet.png` (janela)
- [x] **Playtest humano aprovado (2026-12-04)**: "tudo parece funcionar
      bem" — rota Pacto Oriental jogada até a vitória em "Ofensiva
      Congelada" (`progresso soviet → 0` salvo), sem erros em runtime
- [x] **Lote 2 — conteúdo completo 14 + 14 (28 no total)**:
      Aliados **a7–a14** ("Batedores na Neblina" · "Escudo do Rio" ·
      "Presilha" · "Último Trem" · "Estrela Cadente" · "Tempestade de
      Voltagem" · "Bigorna Partida" · "Fim do Protocolo") e Soviéticos
      **s2–s14** ("Avanço nas Estepes" · "Neve Vermelha" · "Pressão do
      Leste" · "Cordilheira de Aço" · "Cães de Guerra" · "Noite Polar" ·
      "Martelo do Sul" · "Sob as Bobinas" · "Ofensiva Dupla" · "Última
      Expedição" · "Grande Caldeira" · "Vento do Oeste" · "Domínio do
      Pacto") — cada uma com briefing/debriefing próprios
- [x] **2 tipos de objetivo novos** no MissionController:
      `survive_time` (resistir N segundos — cercos) e `reach` (levar uma
      unidade a uma zona — raids/batedores)
- [x] Aceite: **28/28 missões** com `[MISSION] vitória` headless
      (`allied → 0..13`, `soviet → 0..13`), smoke **39/39**, captura
      `camp_factions.png` mostrando "14 missões" por facção
- [x] Playtest humano (lote 1): "tudo parece funcionar bem" — Pacto
      Oriental até a vitória em "Ofensiva Congelada"

## Verificação automatizada
| Teste | Comando | Status |
|---|---|---|
| Import/parse | `godot --headless --import --path game` | ✅ 0 erros |
| Smoke | `RTS_SMOKE=1 godot --headless --path game` | ✅ 39/39 |
| Simulação 300 s | `RTS_DEBUG=1 godot --headless --path game --quit-after 45000` | ✅ 0 erros, 0 fogo amigo, `[METRICS]` emitido |
| Simulação por dificuldade | `RTS_DIFFICULTY=easy\|normal\|hard …` | ✅ renda/HP/timing conforme GDD |
| Repro de combate | `RTS_REPRO_COMBAT=1 godot --headless --path game` | ✅ grava `game/recordings/trace_combat.txt` |
| Medição de órbita | `python3 tools/compara_orbita.py pre_*.txt -- post_*.txt` | ✅ −37% episódios (pós fix attack-move) |
| Menu (captura) | `RTS_MENU_SHOT=/tmp/x.png RTS_MENU_PAGE=diff godot --path game` | ✅ 2 páginas renderizam |
| Alcance em combate (A/B) | `python3 tools/compara_orbita.py pre_*.txt -- post_*.txt` + mediana da distância em `ATK` | ✅ 51 → 83 px; órbitas −57% |
| Efeitos visuais | vídeo `--write-movie` + extração de frames (ffmpeg) | ✅ flash, traçante e círculo visíveis |

Cobertura do smoke: transformada tela⇄mundo, marquee, ordem de movimento,
aproximação ao destino, fila de construção, modo de posicionamento, colocação
de prédio, venda de prédio, condição de vitória, unidades vivas, espaçamento
entre prédios, evacuação, anti-travamento, espalhamento, posição mantida,
facing estável, formação de veículos.

## Pendências em aberto (retomar no próximo ciclo)

### 1. ~~Orbitamento esporádico~~ ✅ FECHADO (sessão 3, 2026-12-01)
Diagnosticado com `RTS_REPRO_COMBAT=1` + vídeo de 28 s + traço por frame, e
fechado com duas correções em `game/scripts/units/unit.gd`:

- **Causa 1 — waypoint ocupado.** `ARRIVAL_PX = 6 px` era menor que o mínimo
  da separação (`radius+radius = 14 px`): enquanto outra unidade estava em cima
  do waypoint, `path_index` nunca avançava. → `_tolerancia_com_ocupante()`.
- **Causa 2 — desvio local demais.** `_blocking_ahead()` girava o movimento
  ~70% perpendicular a cada toque, gerando tira-larga de 30 px para fora do
  waypoint. → `DEFLECT_AFTER = 0,25 s` (só desvia quem já está sem progresso).

A/B com 4 traços por condição: episódios **13,2 → 4,5 (−66%)**, segundos em
órbita **6,96 → 2,40 (−65%)**, `path_index` congelado **48,8 → 38,8 (−20%)**.
Ver `README.md` → "Orbitamento esporádico".

**Achado lateral (não corrigido):** `unit.gd:535` tem um ramo morto —
`not attack_target.has_method("is_building")` é sempre `false` porque `Unit`
**e** `Building` definem `is_building()`. Unidades em attack-move **nunca entram
em `ATTACK`** pelo caminho normal; o único caminho vivo é a retaliação em
`take_damage` (linha 664). Efeito: atravessam o inimigo sem parar e viram
`IDLE` em pleno combate. Corrigir pode mexer no balanceamento (M9).

### ~~1b. Attack-move atravessando o inimigo~~ ✅ FECHADO (sessão 4, 2026-12-03)
O achado lateral acima foi corrigido na sessão 4 (junto com o M9, porque a
correção muda o ritmo do combate):

- ramo morto removido: `ATTACK_MOVE` em alcance → limpa `path` e entra em
  `ATTACK` (ordem simples `MOVE` continua andando atirando — decisão do jogador);
- `_resume_atkmove`: alvo morreu/perdido → **retoma** o caminho até
  `move_target` em vez de virar `IDLE`; flag zerada em toda nova ordem;
- retaliação em `take_damage` também marca a retomada se veio de `ATTACK_MOVE`.

A/B com 4 traços por condição (`RTS_REPRO_COMBAT`): frames em `ATTACK`
**0,4% → 33,2%**, transições ATKMOVE→ATK **204 → 4650**, ATKMOVE→IDLE
**−57%**, episódios de órbita **−37%**. Ver `README.md` → "Attack-move".

### 2. M8 — áudio e efeitos
Nenhum som existe ainda (sem `AudioStream` em todo o projeto). Explosões e
impactos são placeholders.

### 3. M9 — tuning fino (dificuldades e métricas ✅ na sessão 4)
- ✅ métricas de partida (`[METRICS]`: income/min, 1º veículo, duração)
- ✅ seletor Fácil/Normal/Difícil no menu + `RTS_DIFFICULTY=` (GDD 07 §7)
- ✅ economia da IA destravada (coletor travado na reserva do plano)
- [ ] tuning fino de custos/tempo por dificuldade com as métricas
- [ ] validação jogável (sentir o ritmo de cada dificuldade)

### 4. Fase 2 (fora do MVP)
naval, aéreo, campanha/FMV, superarmas, multiplayer, editor de mapas,
formação dinâmica ancorada em líder, veterania.

## Errors Encountered
| Error | Attempt | Resolution |
|-------|---------|------------|
| `:=` com valor sem tipo inferido (41×) | 1 | script Python converteu para `=` |
| `Building.S.ACTIVE` inexistente | 1 | enum usa `ATIVO` |
| `HBox` tipo inexistente | 1 | `HBoxContainer` |
| `pid` não declarado em `can_place` | 1 | parâmetro `pid: int = 0` |
| Déficit de energia invertido (produção 15% sempre) | 1 | `deficit = 1 - produced/consumed` |
| Minério regenerava até 600 (inicial 400) | 1 | cap 400 |
| `Resource.set()` não converte `Array`→`Array[String]` | 1 | `Array(v, TYPE_STRING, "", null)` |
| IA atacava as próprias unidades | 1 | filtro `owner_id == 1` invertido |
| `wave_timer` decrescia com delta de frame (1×/s) | 1 | `- TICK` |
| `c.def.is_defense` lido em UnitDef → runtime error | 1 | guarda `is_building()` |
| Coletor travado no dock (separação vs ponto) | 1 | tolerância `rect_px().grow()` |
| Tropa inicial nascia sobre a célula de dock | 1 | spawn em `origin.y + 6` |
| IA nunca expandia (gastava tudo em tropas) | 1 | `_reserve()` dinâmica |
| `can_place` pulava células ocupadas (não-andáveis) | 1 | checar só `occupier` no build radius |
| Mouse virtual não atualiza em headless | 1 | `mouse_override` no InputController |
| Smoke: passos avançavam antes da hora | 1 | steps com retry/timeout |
| Unidades travadas em "paredes invisíveis" (caminho vazio em MOVE = para sempre) | 1 | `_repath_or_stop` com 3 tentativas + IDLE, colisão pelo centro e `find_path` com candidatos alternativos |
| Prédios podiam encostar → corredor de largura zero | 1 | anel de 1 célula livre obrigatório; build radius 1 → **2** (com gap de 1 as regras se contradiziam) |
| Construção erguida em cima de unidade parada | 1 | `evacuate_units` desloca para o anel após o spawn |
| `_fits()` da IA divergia da validação do jogador | 1 | IA passou a chamar `world.can_place()` |
| Tela preta após pull: `ReproCombat` não declarado (cache desatualizado) | 1 | `godot --headless --import --path game` regenera `.godot/global_script_class_cache.cfg` |
| Ramo morto `not has_method("is_building")` → attack-move nunca parava | 1 | remover guard + `_resume_atkmove` para retomar a ordem |
| Reserva do plano (2000) bloqueava coletor (900) para sempre → IA com 1 coletor | 1 | `_spend_ok(forced_reserve=500)` para coletor |
| Plano "agressivo" do Difícil pedia 2ª refinaria ANTES da Fábrica → janela de economia sem coletor destravado → **hard mais fraco que normal** (renda 7488 < 10000) | 1 | Fábrica 1ª, refinaria 2ª no plano; validado: hard 2670/min, 1º tanque 249 s |
| Menu centralizava no canto (só `anchors_preset` no .tscn sem valores) | 1 | `anchor_right/bottom = 1.0` + `set_anchors_and_offsets_preset` |
| `:=` com `target.position - attacker.position` (parâmetros sem tipo → Variant) | 1 | `var dir: Vector2 = ...` com tipo explícito |
| Smoke travado ~11 min após refatorar efeitos | 1 | era o erro de parse acima: `main.gd` não compilava → jogo sem HUD/teste |
