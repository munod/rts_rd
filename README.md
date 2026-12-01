# Red Alert RTS — vertical slice

RTS 2D top-down inspirado em **Command & Conquer: Red Alert** (Westwood, 1996),
feito em **Godot 4.7** com pixel art. Skirmish 1v1 contra uma IA: economia de
minério, construção de base com fila única e energia elétrica, combate com
sistema de armaduras e duas facções assimétricas.

![Gameplay](docs/img/gameplay.png)

---

## Como rodar

Requisito: **Godot 4.7.x** (testado na 4.7.2 stable).

```bash
godot --path game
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
| **IA** | build order em fases, expansão, ondas com formação, defesa de base e de coletores, 3 dificuldades planejadas |
| **Fog of war** | nunca visto = preto, visto sem unidade = memória, visível = transparente |
| **Interface** | sidebar estilo C&C, barra de energia, minimapa letterboxed e clicável, painel de seleção |

---

## Estrutura

```
docs/                  GDD (9 documentos) + screenshots + logs de diagnóstico
game/
├── project.godot
├── scenes/main.tscn
├── assets/
│   └── sprites/       units/, buildings/, terrain/, icons/ (pixel art)
└── scripts/
    ├── autoload/      game_state, sprite_bank, path_log
    ├── data/          unit_def, building_def, content (tabela de balanceamento)
    ├── world/         grid, camera, world, ore_layer, ghost_layer
    ├── units/         unit (FSM + combate + coleta)
    ├── buildings/     building (construção, produção, defesa)
    ├── systems/       build_system, input_controller
    ├── ai/            ai_controller
    ├── ui/            hud
    └── tests/         smoke_test, repro_spin
tools/                 normalização de sprites e de tiles
```

O balanceamento todo está em **`game/scripts/data/content.gd`** — editar ali
muda o jogo sem tocar em lógica.

---

## Ferramentas de diagnóstico

| Comando | O que faz |
|---|---|
| `RTS_PATHLOG=1 godot --path game` | grava `game/logs/pathlog-*.txt` com ordens, caminhos, colisões, viradas e unidades suspeitas |
| `RTS_REPRO=1 godot --path game` | reproduz um cenário fixo e grava o traço por frame em `/tmp/repro/trace.txt` |
| `RTS_REPRO_SHOTS=1` | com o acima, também salva os frames em PNG |
| `RTS_DEBUG=1 … --quit-after N` | telemetria no console (créditos, energia, unidades presas) |
| `RTS_SHOT=/caminho.png` | captura um frame e fecha |
| `RTS_SMOKE=1 …` | roda a suíte de testes (25 verificações) e fecha |

Guia de leitura do log: [`docs/10-debug.md`](docs/10-debug.md).

---

## Roadmap

| | Estado |
|---|---|
| M0 GDD | ✅ |
| M1–M7 vertical slice | ✅ |
| M8 arte (sprites) | ✅ unidades, construções, terreno, ícones |
| M8 **áudio e efeitos** | ⏳ nada de som ainda |
| M9 balanceamento + 3 dificuldades | ⏳ |
| Fase 2 (naval, aéreo, campanha, superarmas, multiplayer, formação dinâmica com líder) | ⏳ |

### Pendência registrada — orbitamento esporádico

> Acontece **algumas vezes durante o combate e ao caminhar** (relato do jogador).
> O cenário do `RTS_REPRO` usa campo aberto sem inimigo e **não reproduz**.
> Log de 24 min com `RTS_PATHLOG=1` mostrou métricas limpas (0 `GIVEUP`,
> 2 `STALL`, 0 `SUSPEITAS`), então o próximo passo é uma **variante de
> repro com combate** e traço por frame. Hipóteses: coluna brigando pelo
> mesmo waypoint, empurrão × caminho durante perseguição, e `_blocking_ahead`
> girando demais em multidão.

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
