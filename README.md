# Protocolo 96 — RTS estilo Red Alert

**Protocolo 96** — RTS 2D top-down inspirado em **Command & Conquer: Red
Alert** (Westwood, 1996), feito em **Godot 4.7** com pixel art. Skirmish 1v1
contra uma IA **ou modo Sobrevivência** (ondas crescentes + upgrades entre
elas): economia de Ígneo, construção de base com fila única e energia
elétrica, combate com sistema de armaduras e duas facções assimétricas.

> **Lore:** 1956. Sem bombas atômicas — a Europa é dividida pelas veias de
> Ígneo, um mineral de altíssima densidade energética. A energia é a única
> moeda da sobrevivência e o **Protocolo 96** (96ª linha de defesa continental)
> ordena guerra total por incursões de blindados. Colete o Ígneo, proteja suas
> usinas e esmague o comando inimigo.

![Gameplay](docs/img/gameplay.png)
![Menu — intro do Protocolo 96](docs/img/menu_intro.png)

---

## Como rodar

Requisito: **Godot 4.7.x** (testado na 4.7.2 stable mono).

```bash
snap run godot-4 --path game     # nesta máquina (snap godot-4 4.7.2)
# ou, com o binário no PATH:
godot --path game
```

Abre o **menu** (intro do Protocolo 96 → *Iniciar* → *Jogar* → escolha da
dificuldade Fácil/Normal/Difícil → partida) ou **Sobrevivência**
(ondas crescentes + upgrade a cada onda limpa).

Para pular o menu (testes, depuração):

```bash
godot --path game res://scenes/main.tscn    # direto na partida, dificuldade Normal
```

É só isso — não há etapa de build nem dependências externas.

---

## Controles

| Ação | Como |
|---|---|
| Selecionar | clique ou **arraste a banda** |
| Mover | **botão direito** no terreno |
| Attack-move | **A** + clique |
| Parar | **S** |
| Grupos | **Ctrl+1..9** grava · **1..9** seleciona · **Shift+1..9** adiciona |
| Rolagem | borda da tela ou **setas** |
| Zoom | roda do mouse (ancorada no cursor) |
| Arrastar câmera | botão do meio |
| Reparar / Vender | botões da sidebar + clique no prédio |
| Centralizar no QG | **H** |
| Cancelar modo | **Esc** |

---

## Sistemas do MVP

| Sistema | Detalhe |
|---|---|
| **Mapa** | 128×96 células de 16px, terreno texturizado assado em resolução cheia (2048×1536) |
| **Pathfinding** | A* (`AStarGrid2D`) com obstáculos, custo de terreno e células alternativas quando o destino é inalcançável |
| **Economia** | minério (regenera) + gems (não regeneram, 2× o valor), coletor → refinaria → créditos, silos, excedente queimado |
| **Energia** | déficit proporcional: produção mais lenta, defesas/radar desligam, prédios tomam dano |
| **Construção** | fila única, build radius, **gap obrigatório de 1 célula** ao redor de todo prédio, ghost com motivo de recusa |
| **Combate** | matriz de armaduras (infantaria/leve/peso/paredes), dano em área, repair (0,5 cr/HP) e sell (50%) |
| **Formação** | slots em espiral com espaçamento por tamanho da unidade, compartilhada entre jogador e IA |
| **IA** | build order em fases, expansão, ondas com formação, defesa de base e de coletores, **3 dificuldades implementadas** (renda, HP, timing de ataque, reação, erros intencionais) |
| **Fog of war** | nunca visto = preto, visto sem unidade = memória, visível = transparente |
| **Interface** | sidebar estilo C&C, barra de energia, minimapa letterboxed e clicável, painel de seleção |

---

## Estrutura

```
docs/                  GDD (9 documentos) + screenshots + logs de diagnóstico
game/
├── project.godot
├── scenes/menu.tscn   menu (intro 1956 → jogar → dificuldade → partida)
├── scenes/main.tscn
├── assets/
│   └── sprites/       units/, buildings/, terrain/, icons/ (pixel art)
└── scripts/
    ├── autoload/      game_state, sprite_bank, path_log
    ├── data/          unit_def, building_def, content (tabela de balanceamento)
    ├── world/         grid, camera, world, ore_layer, ghost_layer
    ├── units/         unit (FSM + combate + coleta)
    ├── buildings/     building (construção, produção, defesa)
    ├── systems/       build_system, input_controller, survival (M13)
    ├── ai/            ai_controller (parâmetros de dificuldade)
    ├── ui/            menu, hud
    └── tests/         smoke_test, repro_spin, repro_combat
tools/                 normalização de sprites e de tiles + análise de órbita
.opencode/agents/      video_analyst (analisa vídeos de gameplay frame a frame)
```

O balanceamento todo está em **`game/scripts/data/content.gd`** — editar ali
muda o jogo sem tocar em lógica.

---

## Ferramentas de diagnóstico

| Comando | O que faz |
|---|---|
| `RTS_PATHLOG=1 …` | grava `game/logs/pathlog-*.txt` com ordens, caminhos, colisões, viradas e unidades suspeitas |
| `RTS_REPRO=1 …` | cenário fixo **sem inimigo**; traço por frame em `/tmp/repro/trace.txt` |
| `RTS_REPRO_SHOTS=1` | com o acima, também salva os frames em PNG |
| `RTS_REPRO_COMBAT=1 …` | cenário **com combate** em 3 fases (o que reproduz a órbita); traço com `goal`/`dgoal` em `game/recordings/trace_combat.txt` |
| `RTS_DEBUG=1 … --quit-after N` | telemetria no console (créditos, energia, unidades presas) + resumo `[METRICS]` ao fim (renda/min, 1º veículo, duração) |
| `RTS_DIFFICULTY=easy\|normal\|hard` | dificuldade da IA fora do menu (padrão `normal`) |
| `RTS_SHOT=/caminho.png` | captura um frame da partida e fecha |
| `RTS_MENU_SHOT=/caminho.png` | captura uma tela do menu e fecha (o menu não auto-inicia com esta env) |
| `RTS_MENU_PAGE=diff` | abre o menu direto na página de dificuldade (capturas) |
| `RTS_MENU_PAGE=main` | abre o menu sem a intro — 2 modos visíveis (capturas) |
| `RTS_SURVIVAL=1 …` | partida no **modo Sobrevivência** (ondas + upgrades) fora do menu |
| `RTS_SURVIVAL=1 RTS_SURVTEST=1 …` | auto-teste: limpa as ondas na hora, aplica upgrades e fecha com `[SVTEST] RESULTADO` |
| `RTS_SMOKE=1 …` | roda a suíte de testes (36 verificações) e fecha |
| `--write-movie <arq>.avi --fixed-fps 60` | grava vídeo determinístico (movie maker do Godot); converter com `ffmpeg -i a.avi -c:v libx264 a.mp4` |

Análise do traço (Python, sem dependências externas):

```bash
python3 tools/detecta_orbita.py  game/recordings/trace_combat.txt   # episódios de órbita
python3 tools/analisa_orbita.py  game/recordings/trace_combat.txt   # oscilação / pares
python3 tools/compara_orbita.py  pre_*.txt -- post_*.txt            # A/B antes × depois
```

O agente **`video_analyst`** (`.opencode/agents/video_analyst.md`, modelo
GLM-5.3-Flash) recebe um MP4 e devolve o que acontece nele: extrai frames com
`ffmpeg`, amplia 3× com `flags=neighbor` e separa *observado* de *inferido*.

Guia de leitura do log: [`docs/10-debug.md`](docs/10-debug.md).

---

## Roadmap

| | Estado |
|---|---|
| M0 GDD | ✅ |
| M1–M7 vertical slice | ✅ |
| M8 arte (sprites) | ✅ unidades, construções, terreno, ícones |
| M8 **áudio e efeitos** | ✅ 20 SFX procedurais + 10 vozes da EVA (Kokoro) + VFX — ver `audio-assets.json` |
| **Ciclo Protocolo 96** (plano: [`docs/plano-ciclo-protocolo96.md`](docs/plano-ciclo-protocolo96.md)) | ✅ M10 identidade · M11 QoL/juice · M12 energia tática+blecaute · M13 sobrevivência · ⏳ M14 personalidade |
| M9 balanceamento + 3 dificuldades | 🟡 dificuldades e métricas prontas; tuning fino pendente |
| Fase 2 (naval, aéreo, campanha, superarmas, multiplayer, formação dinâmica com líder) | ⏳ |

### Orbitamento esporádico — resolvido (verificado por A/B)

> **Relato:** "acontece algumas vezes durante o combate e no caminhar".
> O `RTS_REPRO` original usava campo aberto **sem inimigo** e nunca reproduzia.

**Como foi diagnosticado.** Criou-se a variante **`RTS_REPRO_COMBAT=1`**
(`game/scripts/tests/repro_combat.gd`): pelotão de 10 × grupo inimigo, 3 fases
de attack-move, reforços, câmera seguindo o centróide, névoa desligada e traço
**por frame** com `goal`/`dgoal`. Gravou-se um vídeo de 28 s com o movie maker
do Godot (`game/recordings/combat.mp4`) e ele foi analisado frame a frame pelo
agente `video_analyst` (GLM-5.3-Flash), em paralelo com o traço numérico.

**Duas causas, ambas em `game/scripts/units/unit.gd`:**

1. **Waypoint ocupado** — a tolerância de chegada é `ARRIVAL_PX = 6 px`, mas a
   separação mantém duas unidades a `radius+radius = 14 px`. Enquanto outra
   unidade estava sentada em cima do waypoint, `path_index` **nunca** avançava.
   Corrigido com `_tolerancia_com_ocupante()`: com ocupante, a tolerância vira
   `radius+radius+6 px` e o índice avança (sem `position = goal`, senão a
   unidade seria teleportada para cima do vizinho).
2. **Desvio local demais** — `_blocking_ahead()` girava o movimento ~70%
   perpendicular a cada toque na frente, fazendo a unidade fazer uma tira-larga
   de 30 px para fora do próprio waypoint. Corrigido com `DEFLECT_AFTER = 0,25 s`:
   só desvia quem **já está sem progresso** (`stuck_timer`).

**Resultado (A/B, 4 traços por condição, mesmo cenário):**

| Métrica | antes | depois | Δ |
|---|---:|---:|---:|
| episódios de órbita | 13,2 | 4,5 | **−66%** |
| segundos em órbita | 6,96 | 2,40 | **−65%** |
| `path_index` congelado | 48,8 | 38,8 | −20% |

Smoke `25/25` · simulação de 300 s sem erros e sem fogo amigo · import 0 erros.

### Attack-move atravessando o inimigo — resolvido (A/B)

> **Sintoma:** unidades em attack-move atiravam **andando** pelo inimigo e
> viravam `IDLE` em pleno combate; quase nenhuma entrava em estado `ATTACK`.

**Causa** (`game/scripts/units/unit.gd`, `_combat_tick`): o ramo que parava a
unidade em alcance tinha o guard

```gdscript
if dist <= reach and not attack_target.has_method("is_building"):
```

`Unit` **e** `Building` definem `is_building()`, então `not …has_method(…)` é
**sempre false** — o ramo nunca executava. O único caminho vivo para `ATTACK`
era a retaliação em `take_damage`.

**Correção (2 partes):**

1. em `ATTACK_MOVE` com alvo em alcance → limpar `path` e entrar em `ATTACK`
   (a ordem simples `MOVE` segue andando atirando — decisão mantida);
2. `_resume_atkmove`: quando o alvo morre/perdido, **retoma** o caminho até
   `move_target` em vez de virar `IDLE` e esquecer a ordem. A flag é zerada
   em toda nova ordem (`order_move/attack/attack_move/stop`).

**Resultado (A/B, 4 traços por condição, `RTS_REPRO_COMBAT`):**

| Métrica | antes | depois | Δ |
|---|---:|---:|---|
| frames em `ATTACK` | 0,4% | **33,2%** | — |
| transições ATKMOVE→ATK | 204 | **4650** | — |
| ATKMOVE→IDLE (desistindo no meio) | 4462 | 1912 | **−57%** |
| episódios de órbita | 7,2 | 4,5 | −37% |

Smoke `33/33` · simulação de 300 s sem erros.

### Alcance das armas e efeitos de tiro — resolvido (A/B + visual)

> **Relato:** "Está faltando o alcance de cada tipo de unidade. Parece que
> todos chegam perto para atirar" + pedido de efeito mostrando o tiro.

**Causa do alcance** (`game/scripts/units/unit.gd`): a distância medida em
`ATK` tinha **mediana de 51 px** (mín. 5 px = colado), mas o fuzileiro deveria
parar a **78 px**. Duas falhas:

1. `_on_path_exhausted` (estado `ATTACK`) **sempre** recalculava o caminho até
   o centro do alvo — o "para em alcance" durava 1 frame e a unidade voltava
   a andar até encostar;
2. `_combat_tick` em alcance só limpava o caminho para `ATTACK_MOVE` — quem
   perseguia em `ATTACK`/`IDLE` continuava até o corpo-a-corpo.

**Correções:** recalcula só se o alvo saiu de alcance (`_in_reach()`);
limpa o caminho em `ATTACK`/`IDLE` em alcance; ordem simples (`MOVE`) não
persegue mais (só atira de passagem — decisão mantida); a perseguição preserva
`move_target`; `ATTACK_MOVE` sem alvo retoma o destino em vez de virar `IDLE`.

**Indicador:** círculo de alcance desenhado na unidade/prédio selecionado
(raio `attack_range×16 + raio`, alpha 0,35).

**Efeitos:** nova `FxLayer` (z=12 — acima das unidades, abaixo da névoa; antes
os efeitos desenhavam em z=0, **debaixo dos sprites**): muzzle flash na boca
do canão a cada disparo, flash branco no alvo atingido, traçante com núcleo
branco (3 px, 0,16 s).

**Resultado (A/B, 4 traços por condição):**

| Métrica | antes | depois | Δ |
|---|---:|---:|---|
| mediana da distância em `ATK` | 51 px | **83 px** | pico em 64–80 px = alcance do fuzileiro |
| mínima (colado no alvo) | 5 px | **18 px** | nunca mais encosta |
| p10 | 21 px | 69 px | |
| episódios de órbita | 4,5 | **2,2** | **−51%** |
| segundos em órbita | 2,20 | **0,95** | **−57%** |

Smoke `33/33` · simulação de 300 s sem erros · conferência visual por frames
extraídos do vídeo de combate (flash, traçante e círculo de alcance visíveis).

---

## GDD

| Doc | Conteúdo |
|---|---|
| [01-visao-geral](docs/01-visao-geral.md) | pitch, 6 pilares do Red Alert, escopo, métricas |
| [02-faccoes](docs/02-faccoes.md) | Aliados × Soviéticos e matriz de contra-ataques |
| [03-economia](docs/03-economia.md) | minério, gems, coletor, silos, energia |
| [04-unidades-estruturas](docs/04-unidades-estruturas.md) | tabela de stats, custos, árvore de tech |
| [05-sistemas](docs/05-sistemas.md) | grid, pathfinding, construção, combate, formação |
| [06-interface](docs/06-interface.md) | layout da HUD, cursores, hotkeys, textos PT-BR |
| [07-ia](docs/07-ia.md) | macro, ondas, defesa, dificuldades, anti-frustração |
| [08-arte-som](docs/08-arte-som.md) | paleta, pipeline de assets, áudio |
| [09-roadmap](docs/09-roadmap.md) | milestones M1–M9 e critérios de aceite |
| [10-debug](docs/10-debug.md) | vocabulário e fluxo do PathLog |

---

## Pesquisa que embasa o design

- **Formação em RTS**: Christensen & Eiserloh (thesis), van der Heijden et al.
  — *Dynamic Formations in RTS Games* (CIG'08); *Implementing Coordinated
  Movement* (slots, prioridade de movimento, formação de dentro para fora)
- **Evitação local**: *Steering Behaviors for Game AI* — projeção perpendicular
  para não oscilar, nudge aleatório no overlap exato
- **Diagnóstico de pathfinding**: análise da IA de StarCraft II — atascamento em
  corredores, "give up" de unidades, defesa sendo arrastada por quem passa
- **Red Alert**: Wikipedia, manual oficial, RA Archive (RULES.INI), StrategyWiki,
  AIandGames, OpenRA wiki, PC Gamer/GameSpot/Giant Bomb

---

## Licença de assets

Sprites e tiles gerados com [SpriteCook](https://spritecook.ai) — ids e hashes
em [`spritecook-assets.json`](spritecook-assets.json).
