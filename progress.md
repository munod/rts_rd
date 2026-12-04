# Progress Log

## Sessão 1 — 2026-11-30

### ✅ M0 — GDD
9 documentos em `docs/` (PT-BR): visão geral, facções, economia,
unidades/estruturas, sistemas, interface, IA, arte/som, roadmap.
Pesquisa-fonte consolidada em `findings.md`.

### ✅ M1–M7 — Vertical slice jogável (Godot 4.7.2)
Estrutura em `game/`:
```
game/
├── project.godot
├── scenes/main.tscn
└── scripts/
    ├── autoload/game_state.gd      créditos, energia, armazenamento, seleção
    ├── data/{unit_def,building_def,content}.gd   tabela de balanceamento
    ├── world/{grid,camera_rts,world,ore_layer,ghost_layer}.gd
    ├── units/unit.gd               FSM, combate, coleta, desenho
    ├── buildings/building.gd       construção, produção, defesa, sell/repair
    ├── systems/{build_system,input_controller}.gd
    ├── ai/ai_controller.gd         macro, produção, ondas, defesa
    ├── ui/hud.gd                   sidebar, power bar, minimapa, seleção, fim
    ├── tests/smoke_test.gd         teste automatizado headless
    └── main.gd                     montagem da cena + spawns iniciais
```

### 🔁 Correções registradas (16 bugs — ver task_plan.md "Errors Encountered")
Os mais relevantes: conversão silenciosa de `Array[String]` no balanceamento
(IA não produzia nada), déficit de energia invertido, filtro de ameaça da IA
invertido (fogo amigo), build radius pulando células ocupadas, coletor travado
no dock.

### 🧪 Verificação final
| Teste | Resultado |
|---|---|
| `godot --headless --path game --import` | 0 erros |
| `RTS_SMOKE=1 …` | **12/12 PASS**, 0 erros |
| `RTS_DEBUG=1 … --quit-after 45000` (300 s) | 0 erros, 0 fogo amigo, 5 baixas, IA expande e ataca |

Smoke cobre: transformada tela⇄mundo, marquee, ordem de movimento +
aproximação real ao destino, fila de construção, modo de posicionamento,
colocação de prédio, venda de prédio, condição de vitória, unidades vivas.

### ⏳ Pendente
- **M8 — Arte**: sprites pixel art via SpriteCook (hoje há placeholders
  procedurais), explosões/sons/trilha.
- **M9 — Balanceamento**: métricas de partida, tempo até 1º tanque, dificuldades.

## Sessão 2 — 2026-12-01 (correção de caminhos e leitura de logs)

- **PathLog** (`RTS_PATHLOG=1`) criado: eventos de ordem, caminho, colisão,
  separação, recaminhamento, virada de sprite e varredura `SUSPEITAS`.
  Achou 3 bugs reais: coletor indo ao canto do mapa (0,0), waypoint inicial
  travando `path_index` em 0, e detector de travamento cego.
- **Reprodução** (`RTS_REPRO=1`): cenário fixo + traço por frame em
  `/tmp/repro/trace.txt`, capado a 60 fps para reproduzir as condições do
  jogador (antes rodava a 112 fps e mascarava o bug).
- Correções: tolerância de chegada fixa (`ARRIVAL_PX`), espaçamento de
  formação por tamanho da unidade, formação nas ondas da IA, desvio local,
  direção do sprite com inércia (320 ms), separação sem empurrar contra o
  caminho, evacuação de unidades em construção, gap de 1 célula entre prédios.
- **Medição final do `RTS_REPRO` a 60 fps:** viradas 107 → 34, chegaram 5/10
  → 10/10, parados no final 10/10.
- **Sessão do jogador de 24 min:** 0 `GIVEUP`, 2 `STALL`, 0 `SUSPEITAS`,
  1432 `PATH_OK`.
- **Pendência registrada:** orbitamento esporádico em combate/deslocamento —
  ver `task_plan.md` → "Pendências em aberto".
- `README.md` criado com screenshot, controles, estrutura e ferramentas.

## Sessão 3 — 2026-12-01 (vídeo, diagnóstico e fechamento do orbitamento)

### 🤖 Agente de análise de vídeo
- **`.opencode/agents/video_analyst.md`** — subagente com modelo
  **`opencode-go/glm-5.3-flash`** (GLM-5.3-Flash). Recebe o caminho de um MP4,
  extrai frames com `ffmpeg` (`fps` configurável + `scale=iw*3:ih*3:flags=neighbor`,
  obrigatório para pixel art), amplia o trecho suspeito com `-ss/-t/fps=10/crop`
  e devolve relatório separando **observado × inferido**.
- Permissões: leitura/grep/glob/shell liberados, `edit` negado exceto `/tmp/**`,
  `subagent` negado. **Não edita código do projeto.**
- Validado em 3 etapas: leitura de screenshot (passou), pipeline completo
  (ffprobe + extração + leitura — precisou de `external_directory` em `/tmp/**`
  para funcionar) e análise real do vídeo de combate.

### 🎬 Repro de combate + vídeo
- **`game/scripts/tests/repro_combat.gd`** (`RTS_REPRO_COMBAT=1`): pelotão de
  10 × 6 inimigos, 3 fases de attack-move, reforço entre fases, câmera seguindo
  o centróide, névoa desligada e traço por frame com **`goal`/`dgoal`**.
- Gravado `game/recordings/combat.mp4` (28 s, 1280×720 @60) com
  `--write-movie … --fixed-fps 60` e convertido com `ffmpeg`.
- Ferramentas novas: `tools/detecta_orbita.py` (episódios de órbita: par em
  contato + giro ≥90° + **centro parado**), `tools/analisa_orbita.py`
  (oscilação A→B→A, "andou mas não progrediu", pares estáveis) e
  `tools/compara_orbita.py` (A/B entre lotes de traços).

### 🔍 Diagnóstico
O `video_analyst` (visão) e o traço (números) convergiram, sem divergência:
**classe B — órbita de verdade**, não sprite girando. 15 episódios em 28 s, o
pior com **−488° de giro em 3,48 s**, distância travada em 10–18 px (= o mínimo
da separação). **8 de 15** eram par `ATKMOVE` + `IDLE`. A coluna `susp` do jogo
não capturou nenhum — o detector existente é cego para isso.

Duas causas em `game/scripts/units/unit.gd`:

1. **Waypoint ocupado** — `ARRIVAL_PX = 6 px` < mínimo da separação
   (`radius+radius = 14 px`); com outra unidade em cima, `path_index` nunca
   avançava. → `_tolerancia_com_ocupante()`.
2. **Desvio local demais** — `_blocking_ahead()` girava ~70% perpendicular a
   cada toque, tira-larga de 30 px para fora do waypoint. → `DEFLECT_AFTER`.

**A/B (4 traços por condição):** episódios **13,2 → 4,5 (−66%)**, segundos em
órbita **6,96 → 2,40 (−65%)**, `path_index` congelado **48,8 → 38,8 (−20%)**.

### 🐛 Achado lateral (registrado, não corrigido)
`unit.gd:535` — `not attack_target.has_method("is_building")` é **sempre
false**: `Unit` e `Building` definem `is_building()`. Ramo morto → unidades em
attack-move **nunca entram em `ATTACK`**; o único caminho vivo é a retaliação
em `take_damage` (linha 664). Corrigir muda o ritmo de combate e cai no
balanceamento (M9), então ficou registrado no `task_plan.md`.

### 🧪 Verificação
| Teste | Resultado |
|---|---|
| `snap run godot-4 --headless --path game --import` | 0 erros |
| `RTS_SMOKE=1 …` | **25/25 PASS** |
| `RTS_DEBUG=1 … --quit-after 45000` (300 s) | 0 erros, 0 fogo amigo |

### ⚠️ Ambiente mudou
`~/.local/bin/godot` **não existe mais** e `godot` não está no `PATH`.
O binário é o snap: **`snap run godot-4`** (4.7.2 stable mono — mesma versão).
`README.md`, `task_plan.md` e este arquivo foram atualizados.

## Sessão 4 — 2026-12-03 (attack-move, menu e dificuldades)

### 🎯 Escopo do dia (aprovado com o usuário)
1. fechar o bug latente do attack-move (pré-requisito do balanceamento);
2. M9: métricas + 3 dificuldades;
3. menu principal com seleção de dificuldade;
4. atualizar documentação.

### 🐛 Fix do attack-move (`game/scripts/units/unit.gd`)
O "achado lateral" da sessão 3 virou correção. Causa: em `_combat_tick` o guard
`not attack_target.has_method("is_building")` é **sempre false** (`Unit` e
`Building` definem `is_building()`) — o ramo que parava a unidade nunca
executava. Unidades em attack-move atravessavam o inimigo atirando e viravam
`IDLE` em combate. Correção em duas partes:

1. `ATTACK_MOVE` com alvo em alcance → limpa `path` e entra em `ATTACK`
   (decisão do usuário: ordem simples `MOVE` continua andando atirando);
2. `_resume_atkmove` — alvo morreu/perdido → **retoma** o caminho até
   `move_target` em vez de esquecer a ordem; flag zerada em toda nova ordem e
   também na retaliação de `take_damage`.

**A/B (`RTS_REPRO_COMBAT`, 4 traços por condição):** frames em `ATTACK`
0,4% → **33,2%** · ATKMOVE→ATK 204 → **4650** · ATKMOVE→IDLE **−57%** ·
episódios de órbita 7,2 → 4,5 (**−37%**).

### 🍔 Menu principal (novo)
- `game/scenes/menu.tscn` + `game/scripts/ui/menu.gd` — virou a
  `run/main_scene`. Página 1: título + Jogar/Sair; página 2: Fácil/Normal/
  Difícil com descrição + Voltar. Visual: fundo `#14161B`, vermelho soviético
  no título, azul aliado nos botões.
- **Auto-start nos testes**: o menu inicia a partida sozinho em headless, com
  `--quit-after`/`--write-movie` ou com env `RTS_*` — todos os comandos
  documentados continuam válidos. Escape hatch: `godot --path game
  res://scenes/main.tscn`.
- Hooks de captura: `RTS_MENU_SHOT=/caminho.png` (Wayland sem screencopy não
  deixava capturar de fora) e `RTS_MENU_PAGE=diff`.
- Tela de fim ganhou **"Menu principal"**; `GameState.reset_match()` conserta
  o bug latente do restart (`game_finished` nunca zerava → IA morta após
  "Reiniciar").

### ⚖️ M9 — dificuldades, métricas e economia
- `GameState.DIFF_PARAMS` (GDD 07 §7): renda ×0,8/1,0/1,15 · HP ×0,9/1,0/1,0 ·
  1º ataque 10/8/6 min · onda 4/6/9 · reação de defesa 6/3/1 s · expansão
  nunca/2ª fase/agressiva (variantes de PLAN) · erros intencionais (atraso
  aleatório de 1..N s só em build/produção — defesa e ondas no tempo certo).
- `[METRICS]` no fim da partida (`RTS_DEBUG=1`): renda/min por jogador,
  tempo até o 1º veículo, duração.
- `RTS_DIFFICULTY=easy|normal|hard` para testes headless.
- **Bug de economia encontrado na validação**: a IA ficava com **1 coletor
  para sempre** — `_spend_ok` exigia `créditos − custo ≥ reserva do plano`
  (2000) e com cap 2000 o coletor (900) era bloqueado eternamente.
  Corrigido com reserva fixa de 500 para o coletor. Resultado (300 s,
  Normal): coletores 1 → **3**, renda/min IA 1255 → **1931 (+53%)**,
  1º tanque **287,6 s**.
- **Inversão hard/normal detectada na validação das 3 dificuldades**: o plano
  "agressivo" do Difícil pedia a 2ª refinaria (2000) **antes** da Fábrica de
  Guerra — a janela de economia aconteceu com o coletor ainda bloqueado
  (48 `REQ-FAIL`), e o hard terminou **mais fraco que o normal** (renda 7488
  vs 10000). Corrigido: Fábrica 1ª, refinaria 2ª. Validação final das 3
  dificuldades (300 s, 0 erros):

  | Dificuldade | Renda/min IA | 1º veículo |
  |---|---:|---:|
  | Fácil | 1004 | >310 s |
  | Normal | 1931 | ~299 s |
  | Difícil | **2670** | **249 s** |

### 🧪 Verificação
| Teste | Resultado |
|---|---|
| `godot --headless --import --path game` | 0 erros |
| `RTS_SMOKE=1 …` (através do menu) | **33/33 PASS** |
| `RTS_DEBUG=1 … --quit-after 45000` | 0 erros, `[METRICS]` emitido |
| `RTS_DIFFICULTY=easy/normal/hard` (3 sims) | renda/HP/timing conforme GDD |
| Captura do menu (`RTS_MENU_SHOT`) | 2 páginas renderizando corretamente |
| A/B órbita pós-fix | −37% episódios |

### ⏳ Pendente
- **M8**: explosões/efeitos, sons e trilha (nada de `AudioStream` ainda).
- **M9**: tuning fino com as métricas + validação jogável das dificuldades.

## Sessão 5 — 2026-12-03 (alcance das armas e efeitos de tiro)

> Relato do playtest: "Está faltando o alcance de cada tipo de unidade.
> Parece que todos chegam perto para atirar. Tbm acho que devemos colocar
> algum efeito que mostre a unidade atirando/atacando."

### 🔍 Diagnóstico
- **Alcance**: medido nos traços do `RTS_REPRO_COMBAT`, a distância em `ATK`
  tinha **mediana 51 px, mín. 5 px** — fuzileiro deveria parar a **78 px**
  (`4×16+7+7`). Duas causas em `unit.gd`: `_on_path_exhausted` recalculava o
  caminho até o centro do alvo **sempre** (o "para em alcance" durava 1 frame);
  e `_combat_tick` só limpava o caminho para `ATTACK_MOVE` (quem perseguia em
  `ATTACK`/`IDLE` ia até o corpo-a-corpo). A ordem simples `MOVE` ainda tinha
  2%/frame de chance de desviar para perseguir.
- **Efeitos**: traçante e impacto **já existiam**, mas eram desenhados no
  `_draw` do world (**z=0, debaixo dos sprites z=10**) — o impacto some sob o
  alvo. Não havia muzzle flash. O GDD 05 §4.2 prevê traçante + RPG com travel
  time (este último continua pendente).

### 🔧 Correções
- `unit.gd`: `_on_path_exhausted(ATTACK)` só recaminha se o alvo saiu de
  alcance (`_in_reach()`); `_combat_tick` limpa caminho em `ATTACK`/`IDLE` em
  alcance; `MOVE` não persegue; perseguição preserva `move_target`;
  `ATTACK_MOVE` sem alvo retoma o destino (senão virava `IDLE` no meio).
- **Círculo de alcance** na seleção (unidade e prédio de defesa): raio
  `attack_range×16 + raio`, alpha 0,35.
- **Nova `FxLayer`** (`scripts/world/fx_layer.gd`, **z=12** — acima das
  unidades, abaixo da névoa): muzzle flash (burst na boca do canão, 0,07 s),
  hit flash (clarão branco no alvo, 0,1 s), traçante com núcleo branco
  (3 px, 0,16 s), e o resto dos efeitos (boom/crater/impact) movidos para lá.

### 📊 Resultado (A/B, 4 traços por condição)
| Métrica | antes | depois |
|---|---:|---:|
| mediana da distância em `ATK` | 51 px | **83 px** (pico 64–80 = alcance) |
| mínima (colado) | 5 px | **18 px** |
| episódios de órbita | 4,5 | **2,2** (−51%) |
| segundos em órbita | 2,20 | **0,95** (−57%) |

### 🧪 Verificação
| Teste | Resultado |
|---|---|
| import + parse | 0 erros (1 erro corrigido: `:=` com Variant em `perform_attack`) |
| `RTS_SMOKE=1` | **33/33 PASS** |
| sim 300 s (`RTS_DEBUG`) | 0 erros; IA 2124/min, 1º veículo 299 s |
| vídeo `--write-movie` + ffmpeg | frames conferidos: muzzle flash, traçante, hit flash e círculo de alcance **visíveis** |

### ⏳ Pendente
- **M8**: sons e trilha (sem `AudioStream`); explosões/efeitos maiores.
- **RPG com travel time** (GDD 05 §4.2) — hoje todos os tiros são hitscan.
- **M9**: tuning fino + validação jogável das dificuldades.

## Sessão 6 — 2026-12-03 (ciclo Protocolo 96: plano, changelog e identidade)

> Decisões do usuário: **nome definitivo "Protocolo 96"**; objetivo
> **publicar (Steam/itch)**; multiplayer fica na Fase 2; ciclo com 6 entregas
> (identidade, áudio/VFX, QoL/juice, energia tática+blecaute, sobrevivência,
> personalidade das unidades).

### 📋 Materiais criados
- **`docs/plano-ciclo-protocolo96.md`** — plano completo do ciclo (M10…M14,
  ordem, entregas e critérios de aceite)
- **`CHANGELOG.md`** — Keep a Changelog + SemVer; 0.1.0 documenta o vertical
  slice (M0–M9 parcial)
- **Pesquisa de áudio (resultado):** Godot não gera SFX/TTS de qualidade
  embarcável (só `AudioStreamGenerator` lento em GDScript e TTS de sistema,
  que não passa pelo mixer). Decisão — pipeline local híbrido:
  - **Kokoro 82M** (PT-BR, CPU, Apache 2.0) → vozes EVA/barks
  - **Stable Audio Open** (RTX 3060 12 GB, Community License) → ambiências
  - **Síntese procedural** (gdfxr/Gator, MIT) → SFX de combate/UI
  - ~~AudioLDM~~ descartado: checkpoints CC-BY-NC barram publicação

### ✅ M10 — Identidade Protocolo 96
- Título "PROTOCOLO 96" no menu, `project.godot` (`config/name`) e README
  (com bloco de lore)
- **Intro de 1956** como tela de abertura do menu (`_page_intro`, botão
  "Iniciar Protocolo 96"); testes/headless pulam direto como antes
- "Silo de Minério" → **"Silo de Ígneo"** (`content.gd`)
- GDD: §0 lore em `01` (v0.2), nomes Coalizão Ocidental × Pacto Oriental em
  `02`, Ígneo definido em `03`

### 🧪 Verificação
| Teste | Resultado |
|---|---|
| import | 0 erros |
| `RTS_SMOKE=1` | **33/33 PASS** |
| `RTS_MENU_SHOT` (intro) | `docs/img/menu_intro.png` ✅ |
| `RTS_MENU_SHOT` + `RTS_MENU_PAGE=diff` | `docs/img/menu_diff.png` ✅ |

### ✅ M8 — Áudio + VFX (mesma sessão)

**Pipeline de áudio 100% local, decidido na pesquisa:**

| Camada | Ferramenta | Licença | Resultado |
|---|---|---|---|
| SFX de combate/UI | `tools/gen_sfx.py` (síntese procedural, seed fixa) | código próprio | **20 WAVs** 44,1 kHz |
| Vozes da EVA | `tools/gen_voice.py` + **Kokoro-82M** (CPU, `pf_dora` pt-br) | **Apache-2.0** | **9 falas** 24 kHz |
| Ambiente | loop de vento (procedural, sem emenda) | código próprio | 4 s em loop |
| ~~AudioLDM~~ | ~~text-to-sfx~~ | ❌ CC-BY-NC | **recusado** (bloqueia publicação) |

- **`AudioManager`** (autoload): pool de 12 `AudioStreamPlayer` (anti-empilhamento
  de 50 ms por id), fila de fala EVA (uma por vez), buses `SFX` e `EVA` criados
  em runtime — `EVA` = band-pass 1,5 kHz + distorção = **rádio retrô** — e
  **limiter no Master** (N tiros simultâneos não clipam; medido: 2 amostras em
  120 mil antes do limiter).
- **Hooks:** tiro por arma em `world.perform_attack`; explosão (unidade →
  `explode_small`, prédio → `explode_big`); construção/prédio place; seleção;
  cliques da sidebar; erro de build; **energia baixa** (borda de estado em
  `_refresh`); EVA: base sob ataque, ataque inimigo, silos, unidade pronta,
  construção, perda, vitória/derrota.
- **VFX novos:** fumaça abaixo de 50% HP (unidade e prédio, `FxLayer`), **decals
  persistentes** no chão (cratera com destroços / queimadura; máx. 40, FIFO),
  faíscas na morte de unidade.
- **Manifesto `audio-assets.json`** — sha12 + duração de cada WAV, modelo,
  licença e comando de regeneração (auditoria igual à dos sprites).

### 🧪 Verificação (M8)
| Teste | Resultado |
|---|---|
| import | 0 erros |
| `RTS_SMOKE=1` | **33/33 PASS**, `[AUDIO] 20 sfx, 9 vozes` |
| filme de combate 15 s (`--write-movie` + `RTS_REPRO_COMBAT`) | trilha de áudio PCM no AVI; `volumedetect`: mean −17,8 dB, máx 0 dB (2/120000 amostras clipadas → limiter adicionado) |

### ✅ M11 — QoL + juice de UI (mesma sessão)
- **Fila:** barra de progresso no rodapé do botão ativo (`_queue_overlay`,
  ColorRect 4 px à direita→esquerda); contador "×N" já existia nas unidades
- **Tooltips:** custo, **energia %+d MW** gerada/consumida e mensagem de
  pré-requisito nas construções; HP nas unidades
- **Névoa suave:** `texture_filter = LINEAR` na máscara de visão — borda com
  gradiente em vez de células quadradas (visível em `docs/img/gameplay_m11.png`)
- **Sombras projetadas:** elipse 1,4×0,75 deslocada nas unidades; retângulo
  deslocado nos prédios
- **Screen shake:** `camera.shake()` — unidade 1,5–2,5 px, prédio 6 px,
  decai ~0,1 s pelo `offset` da Camera2D (não mexe na posição lógica)
- **Economia viva:** créditos rolam até o saldo real; pulso branco + borda
  na barra de energia ao concluir uma usina
- **Fix:** `RTS_SHOT` salvava o PNG mas nunca chamava `quit()` (README
  prometia "e fecha")

### 🧪 Verificação (M11)
| Teste | Resultado |
|---|---|
| import | 0 erros (3 parse errors do M11 corrigidos: `Rect2+Vector2`, `:=` com Variant ×2) |
| `RTS_SMOKE=1` | **33/33 PASS** |
| `RTS_SHOT` | `docs/img/gameplay_m11.png` — névoa suave, sombras e HUD com tooltips; processo encerra sozinho |

### ✅ M12 — Energia tática + blecaute (mesma sessão)
- **Rotas de energia** (`Content.POWER_ROUTES`, botão "E: …" na barra de
  modo): Equilibrado/Defesas/Produção ajustam o **limiar das defesas**
  (0,50/0,75/0,25) e o **déficit da produção** (×1,00/×1,35/×0,65). Só o
  jogador; a IA fica equilibrada.
- **Sabotagem** (`Content.SABOTAGE`): $750 → **blecaute de 12 s** na rede
  inimiga (geração zerada → déficit 100%, defesas mortas, produção a 15%),
  recarga 60 s; botão mostra "Recarga Ns"/"Ativa! Ns"; EVA
  "Sabotagem executada" + som `power_down`.
- **IA reage:** sob blecaute `_attack_waves` retorna sem lançar onda; o
  plano econômico já recompõe usina quando `power_of(1)["ratio"] < 1,2`.
- **Decisão:** o plano previa "cegar a névoa do inimigo" — como a IA não usa
  névoa, o blecaute **zerou a geração** (efeito observável). Mesma intenção.
- **GDD:** `03-economia.md` §6.4.

### 🧪 Verificação (M12)
| Teste | Resultado |
|---|---|
| parse (`--check-only`) | 0 erros (1 corrigido: `:=` com Variant no botão Sabotar) |
| `RTS_SMOKE=1` | **36/36 PASS** — `rota_limiares`, `sabotagem_ativa` (déficit 1,00, saldo −$750), `sabotagem_recarga` |
| Bug encontrado pelo teste | gate de sabotagem zerava `consumed` junto → déficit virava 0 (ratio 1,0 pior ainda); corrigido para zerar só a geração |

### ✅ M13 — Modo Sobrevivência (sessões 6–7)
- **`SurvivalController`** (`scripts/systems/survival.gd`): 1ª onda aos 60 s;
  intervalo `max(25, 45 − 1,5×onda)` s ajustado pela dificuldade; tamanho
  `3 + 2×onda` (máx. 26); roster evolui por faixa (fuzileiro/rocket →
  leve → médio → pesado); spawn na **borda leste**; ataque em formação à
  primeira construção do jogador.
- **Upgrade entre ondas** (3 de 5): Munição perfurante (+15% dano),
  Motores reforçados (+12% vel.), Rede reforçada (+100 MW), Bônus de guerra
  (+$700), Reparo de campo. Painel com timeout de 20 s; **headless escolhe
  automático** (testes). Efeitos via `GameState.surv_*` com hooks em
  `perform_attack` (dano), `_move_tick` (velocidade) e `power_of` (energia).
- **Integração**: botão "Sobrevivência" no menu (ao lado de "Jogar"),
  `RTS_SURVIVAL=1` força o modo, HUD "SOBREVIVÊNCIA · onda/score/próxima",
  sem IA macro no modo, pontuação por baixada (custo/10).
- **Capturas**: `docs/img/menu_main.png` (2 modos; novo atalho
  `RTS_MENU_PAGE=main`).

### 🧪 Verificação (M13)
| Teste | Resultado |
|---|---|
| import + `--check-only` | 0 erros (1 corrigido: `:=` com Variant em `mine`) |
| `RTS_SMOKE=1` (skirmish) | **36/36 PASS** |
| partida completa `RTS_SURVIVAL=1` (60k frames) | ondas 1–3 nasceram, combate na base, **derrota do jogador passivo aos 157 s** (caminho "fim" exercitado), 0 erros |
| auto-teste `RTS_SURVIVAL=1 RTS_SURVTEST=1` | `[SVTEST] RESULTADO wave=3 score=510 dmg=1.00 spd=1.00 pow=100` — ciclo onda→limpa→upgrade→próxima funcionou (upgrades `credits` e `power` sorteados e aplicados) |

## Sessão 7 — 2026-12-04 (M14 e fechamento do ciclo)

### ✅ M14 — Personalidade das unidades
- **Traços determinísticos** (`Unit.trait_for(spawn_seq, pid)` — função pura,
  mesma seed → mesmo traço): **Cauteloso** ×0,78 · **Disciplinado** neutro ·
  **Agressivo** ×1,3 na prioridade de alvo — aplicados **só** em
  `world.acquire_target` (alvo autônomo); ordem explícita de ataque não
  passa por lá, então **comando do jogador sempre vence**.
- **Veterania**: 1 nível a cada 120 s vivos (máx. 3) → +6% dano/nível
  (hook em `perform_attack`), insígnia dourada acima da barra de HP,
  "Veterano ★N" no painel de seleção e aviso "Veterano ★N — <unidade>".
- **Barks** (4 vozes novas com Kokoro → 14 no total): "Às ordens."
  (seleção de unidade única), "Movendo.", "Alvo à vista!" (move/attack-move
  e ataque), "Estamos sob fogo!" (dano) — todos via bus EVA com
  **cooldown global de 1,2 s** (`GameState.bark`) para formação não virar
  rajada de falas.
- **Transparência**: HUD mostra "Traço: Cauteloso/Disciplinado/Agressivo"
  ao selecionar — nada de traço escondido.

### 🧪 Verificação (M14)
| Teste | Resultado |
|---|---|
| import + `--check-only` | 0 erros |
| `RTS_SMOKE=1` | **39/39 PASS** — `traito_deterministico` (seq=0 → Cauteloso, função pura recalculada), `veterania_bonus` (vet 2 → ×1,12), `bark_cooldown` (fogo 8 s, 2º chamado bloqueado) |
| sim 300 s (`RTS_DEBUG`) | 0 erros |
| manifesto | `audio-assets.json`: 20 SFX + 14 vozes |

### 🔧 Ajuste pós-playtest: "Estamos sob fogo!" repetia
Relato ao jogar Sobrevivência. Diagnóstico: cooldown global de 1,2 s +
gatilho em **cada dano recebido** = fala a cada 1,2 s sob fogo sustenho.
Correção **A + C** (decidida com o usuário):
- **A** — cooldown **por fala** (`GameState.BARK_COOLDOWNS`): fogo 8 s,
  sim/move 1,5 s, ataque 2 s; decaimento por `_process` em `_bark_last`.
- **C** — prioridade de canal em `AudioManager.play_eva`: id `bark_*` nunca
  enfileira e é suprimido por **5 s** após qualquer alerta (`_last_alert`);
  alerta **interrompe** bark em andamento (`_eva_current`), fila de alerta
  de no máximo 1.

### ✅ Menu de opções + identidade visual (sessão 7 — pós-playtest)
Relato: "falta um menu de opções (volumes, efeitos) e um botão no jogo;
estilizar cursor, menus e HUD — mais identidade".

- **Options** (autoload, `CanvasLayer 50`): volumes **Geral/Efeitos/
  Vozes(EVA)/Música** (buses reais), **tremor de câmera** (lido em
  `camera.shake`) e **tela cheia**; persiste em `user://settings.cfg` e
  aplica no boot. Abre do menu e da partida (pausa a árvore — overlay roda
  em `PROCESS_MODE_ALWAYS`).
  - Corrigidos no caminho: `Panel` **não dimensiona filhos** (min 0×0 →
    `PanelContainer`); `move_child` bloqueado durante `_ready` (→ CanvasLayer
    com `layer`, sem move); HUD re-aplicava `_flat(PANEL_BG)` por cima da
    moldura; overlay era Control e ficaria **debaixo** da HUD (CanvasLayer
    10) e do input (20) em partida.
- **SpriteCook — 54/60 créditos** (manifesto `spritecook-assets.json` com
  13 entradas; refs de estilo custam +8 por imagem):
  - **4 cursores 32×32** (seta/mira/movimento/proibido) — tira pixel-engine
    de 6 créditos fatiada e aplicada nas **formas nativas** (seta sempre,
    mira em modo de ataque/posicionamento, proibido onde o prédio não
    encaixa);
  - **moldura 9-slice 34×34** aço+vermelho via `UiStyle.frame()`
    (`StyleBoxTexture`, margens 12 px: cantos nativos, meio estica) em
    botões do menu, painel de opções, **sidebar e barra inferior**;
  - **emblema escudo+raio 238×238** no título do menu.
- **Fix colateral**: `Sabotar $750` estava **clippado** nos 292 px da
  sidebar → barra de modo em **2 linhas** (Reparar/Vender/Parar ·
  E:Eq/Sabotar/Opções).
- **Playtest final aprovado pelo usuário** ("tudo certo"): cursores,
  molduras, opções com pause e emblema validados em máquina real.

### 🧪 Verificação (opções + identidade)
| Teste | Resultado |
|---|---|
| import + `--check-only` | 0 erros (`CURSOR_NO` → `CURSOR_FORBIDDEN`) |
| `RTS_SMOKE=1` | **39/39 PASS** |
| capturas | `menu_framed.png`, `options_framed.png`, `hud_framed.png` (md5 difere do antes) |

### 🎛️ M9 — tuning fino (sessão 7, continuação)

**Problema:** 1º veículo da IA na Normal em **295 s** (meta GDD 01 §6:
~3–4 min).

**Diagnóstico** (`[DIAG-TANK]`, a cada 30 s com créditos/reserva/plano):

```
t=95   warfactory enfileirado (custa 2000, espera ~90 s)
t=141  plan=3[refinery] → resv=2000 → spend=false (tanque: 800+2000=2800!)
t=172..233  cred 800–1200 — produção militar TODA travada pela reserva
t=353  FILA do 1º tanque
```

**Causa raiz:** `_reserve()` devolve o **custo do próximo prédio do plano**
(refinaria = 2000) quando exército ≥ 8 — mesma raiz do bug do coletor da
sessão 4 (reserva roubando a fila de produção). Infantaria e tanques
exigiam 2100/2800 de crédito simultaneamente ao plano que também puxava
2000.

**Correção (2 partes):**
1. produção alterna **escalão 6× infantaria → 1 blindado** (razão 1:3) em
   vez de 14 infantaria antes de qualquer blindado;
2. tanques com **reserva forçada 500** (`_spend_ok(tid, 500)`) — portão
   cai de 2800 para 1300.

**A/B (worktree baseline `b259e65` × correção, Normal, n=2 por lado):**

| Métrica | baseline | correção |
|---|---:|---:|
| 1º veículo Normal | 295,3 / **295,5** s | **247,7 s** (−16%) |
| tentativa só-razão (sem reserva) | — | 408,4 / 367,4 s (pior! a razão sozinha não bastava) |
| renda IA/min Normal | 3033 | 2577 |
| Easy / Hard | 482–509 / 249 s | **397 / 201 s** |

Escada verificada: 1º veículo 397 > 248 > 201 s; renda 1804 < 2577 <
2973; pressão no passivo 638 > 518 > 395 s. Smoke **39/39**.

### 🏁 Fim do ciclo "Protocolo 96"
| Entrega | Estado |
|---|---|
| M10 Identidade | ✅ nome, intro de 1956, Ígneo, GDD |
| M8 Áudio + VFX | ✅ pipeline local (Kokoro + procedural), 20 SFX, 14 vozes, fumaça/decals, **trilha** |
| M11 QoL + juice | ✅ fila, tooltips, névoa suave, sombras, shake, créditos animados |
| M12 Energia tática | ✅ rotas + sabotagem (blecaute), IA reage |
| M13 Sobrevivência | ✅ ondas + upgrades 3-de-5, menu 2 modos |
| M14 Personalidade | ✅ traços, veterania, barks (+ ajuste A+C pós-playtest) |
| Onboarding 60 s | ✅ `OnboardingHints` (5 dicas por ação) |
| M9 tuning fino | ✅ 1º veículo Normal 295 → **248 s** (A/B + `[DIAG-TANK]`); Easy 397 s, Hard 201 s |
| Validação jogável | ✅ playtest humano aprovado ("tudo parece bom" / "tudo certo") |
| Opções (volumes/tremor/tela cheia) | ✅ overlay `Options` com pause em partida |
| Identidade visual (SpriteCook) | ✅ cursores, moldura 9-slice, emblema (54/60 créditos) |

## Sessão 8 — 2026-12-04 (Fase 2: campanha)

> Decisão do usuário: Fase 2 começa pela **Campanha** (single-player vende
> RTS indie; usa a lore; sem dependência de netcode/novos créditos).

### 🔨 O que foi construído (M15)
- **`Missions`** (`data/missions.gd`): missões como dados puros — seed do
  mapa, créditos, tipo de inimigo (`outpost` estático / `waves` / `ai`),
  objetivos primários/secundários e textos de briefing/debriefing em PT-BR;
  progresso em `user://campaign.cfg` (`is_unlocked` destrava em sequência).
- **`MissionController`** (`systems/mission.gd`): avalia por frame
  `destroy` (conta prédios vivos), `protect` (perdeu = derrota se primário)
  e `survive_waves` (liga no SurvivalController com `fixed_waves`); conecta
  `game_over` para cobrir **todos** os caminhos de fim (inclusive o
  `check_victory` padrão do world) — debriefing + progresso sempre.
- **3 missões**: 1 "Veias dos Cárpatos" (1946, posto sem IA) ·
  2 "Rede em Chamas" (5 ondas + proteger refinaria — reusa o M13) ·
  3 "Golpe na Linha 96" (IA hard + secundária de radar + proteger QG).
- **Menu**: "Campanha" → lista (✓/bloqueadas, contagem 0/3) → briefing
  (lore + objetivos em amarelo) → "Iniciar missão"; no fim da missão,
  "Próxima missão ▸" volta direto ao briefing da próxima.
- **HUD**: painel OBJETIVOS (▸/○/✓) no canto superior; sub da tela de fim
  vira o debriefing multilinha + botões de navegação.

### 🐛 Bugs encontrados no caminho
1. **`or` do GDScript devolve bool** — `int(env or "1")` virava `int(true)=1`
   e `RTS_MISSION=2` sempre rodava a missão 1 → parsing explícito
   (`int(mstr) if mstr != "" else 1`).
2. **Smoke quebrou com a moldura** — `sidebar_opaca`/`barra_opaca`
   exigiam `StyleBoxFlat`; agora aceitam `StyleBoxTexture` com textura
   (fundo assado = opaco por construção) → 39/39.
3. **Captura em fullscreen** (`RTS_MENU_SHOT`/`RTS_SHOT` com
   `fullscreen=true`, monitor 2560×1080): readback do framebuffer devolve
   um buffer errado — a página parecia ser a de Opções quando o estado
   debugado (e o jogo) estavam corretos. **Capturar em janela**; registrado
   como quirk da ferramenta, não bug do jogo. (Caçada longa: logs do
   Godot + estatística de pixels + A/B janela×fullscreen.)

### 🧪 Verificação (M15)
| Teste | Resultado |
|---|---|
| import + `--check-only` | 0 erros (`Missions.get` renomeado p/ `at` — colidia com `Object.get`) |
| `RTS_SMOKE=1` | **39/39 PASS** |
| `RTS_CAMPAIGN=1 RTS_MISSION={1,2,3} RTS_MISSION_TEST=1` | **3/3** `[MISSION] vitória` com progresso 0→1→2 |
| capturas (janela) | `campaign_brief.png`, `campaign_objectives.png` |

### ✅ M16 — Campanha dupla (Aliados × Soviéticos) — continuação da sessão 8
> Meta: Red Alert tem **14 + 14 = 28**. Estrutura agora, conteúdo em lotes.

- **`Missions.campaigns()`**: duas campanhas (Coalizão Ocidental azul ·
  Pacto Oriental vermelho) com listas próprias e progresso independente
  (`done_allied`/`done_soviet`; chave legada `done` migra para as Aliadas).
- **Jogar de soviético**: `setup_players` recebe a facção da campanha —
  sidebar inverte (Tanque Pesado/Fuzileiro soviético) e a IA inverte o
  matchup. `RTS_CAMPAIGN=soviet` testa de ponta a ponta.
- **Menu em 3 níveis**: Escolha a Campanha (facções coloridas com subtítulo
  e contagem) → lista por facção (✓/bloqueadas, "Voltar" volta à facção) →
  briefing → partida.
- **Lote 1 de conteúdo**: Aliados a1–a6 (as 3 migradas + "Operação Sombra",
  "Noite de Voltagem" 7 ondas, "Martelo e Bigorna") + Soviéticos s1
  "Ofensiva Congelada" (abertura do Pacto).
- **Gotcha do harness**: loop `for spec; set -- $spec` no **zsh não faz
  word splitting** — o primeiro teste rodou tudo na missão 1 (parecia bug
  do jogo; era o shell). Corrigido com `spec%%:*`/`spec##*:`.

### 🧪 Verificação (M16)
| Teste | Resultado |
|---|---|
| `RTS_CAMPAIGN=1 RTS_MISSION={1..6}` + `RTS_CAMPAIGN=soviet RTS_MISSION=1` | **7/7** `[MISSION] vitória` — `allied → 0..5`, `soviet → 0` |
| `RTS_SMOKE=1` | **39/39 PASS** |
| capturas (janela) | `camp_factions.png`, `camp_list_allied.png`, `camp_list_soviet.png` |
| playtest humano | **aprovado** ("tudo parece funcionar bem") — Pacto Oriental jogado até a vitória em "Ofensiva Congelada", `progresso soviet → 0`, 0 erros em runtime |

### ✅ M16 lote 2 — campanha completa 14 + 14 (28 missões)
- **Conteúdo**: Aliados a7–a14 e Soviéticos s2–s14 (21 missões novas, todas
  com briefing/debriefing próprios) — meta do Red Alert batida: **28**.
- **Objetivos novos**: `survive_time` (cerco de N segundos) e `reach`
  (raid — levar uma unidade até a zona marcada) somam-se a
  `destroy`/`protect`/`survive_waves`.
- **Validação**: loop headless das **28/28** — `allied → 0..13`,
  `soviet → 0..13`, zero `SCRIPT ERROR`; smoke **39/39**; captura
  `camp_factions.png` com "14 missões" por facção.
- Correções no caminho: typo `"soviat"` na facção (mataria o roster
  soviético inteiro), caractere chinês (雷达) no briefing da a14 e
  `:=` com Variant em `world.grid.center`.

## Ambiente
- `godot --version` → 4.7.2.stable.mono oficial (**nesta máquina o binário do
  PATH `~/.local/bin/godot` não existe mais** — usar o snap:
  `snap run godot-4 ...`, mesma versão; os comandos deste doc valem com
  `snap run godot-4` no lugar de `godot`)
- Run do jogo: `godot --path game` (abre o **menu principal**)
- Direto na partida (sem menu): `godot --path game res://scenes/main.tscn`
- Debug: `RTS_DEBUG=1 godot --headless --path game --quit-after 45000`
- Teste: `RTS_SMOKE=1 godot --headless --path game`
- Repro de combate: `RTS_REPRO_COMBAT=1 godot --headless --path game`
- Dificuldade fora do menu: `RTS_DIFFICULTY=easy|normal|hard` (padrão normal)
- Captura do menu: `RTS_MENU_SHOT=/tmp/x.png [RTS_MENU_PAGE=diff] godot --path game`

## Decisões registradas
- Economia: minério **1 cr/unidade**, gem **2 cr/unidade**, célula 400,
  coletor 500 de carga a 30/s, regen +2/s (cap 400).
- Créditos iniciais **1500**; armazenamento = refinaria (2000) + silos (1500);
  excedente é queimado.
- Facções: jogador = Aliados, IA = Soviéticos.
- **Ordem simples (botão direito) NÃO para para atacar** — só o attack-move
  (A) para em inimigo em alcance e retoma o destino depois (decisão sessão 4).
- Menu principal é a scene raiz; testes headless auto-iniciam a partida
  (headless / `--quit-after` / envs `RTS_*`).
