# 09 — Roadmap de Desenvolvimento

> GDD — RTS estilo *Command & Conquer: Red Alert*
> Documento: 09-roadmap.md | Versão 0.1 | PT-BR

---

## 1. Stack

| Item | Escolha |
|---|---|
| Engine | **Godot 4.7.2 stable (mono)** |
| Linguagem | GDScript |
| Projeto | `game/project.godot` |
| Arte | Pixel art gerada via SpriteCook |
| Dados de balanceamento | `Resource` (.tres) em `game/data/` |
| Controle de versão | Git (repo não inicializado até agora) |

## 2. Estrutura do projeto

```
RTS_teste/
├── docs/                      # GDD (este documento)
├── game/
│   ├── project.godot
│   ├── scenes/
│   │   ├── main.tscn          # cena raiz (carrega mapa + UI)
│   │   ├── world.tscn         # terreno, grid, recursos
│   │   ├── unit.tscn          # unidade genérica (export UnitDef)
│   │   ├── building.tscn      # prédio genérico (export BuildingDef)
│   │   ├── projectile.tscn    # projéteis
│   │   └── ui/
│   │       ├── hud.tscn       # sidebar + painel inferior
│   │       ├── minimap.tscn
│   │       └── selection_panel.tscn
│   ├── scripts/
│   │   ├── autoload/
│   │   │   ├── game_state.gd  # jogador, saldo, facções
│   │   │   ├── economy.gd     # créditos, energia, armazenamento
│   │   │   ├── build_system.gd# fila única + produção
│   │   │   ├── unit_manager.gd
│   │   │   ├── input_controller.gd
│   │   │   └── audio_manager.gd
│   │   ├── world/
│   │   │   ├── grid.gd        # grid lógico + A*
│   │   │   ├── camera_rts.gd
│   │   │   ├── resource_field.gd
│   │   │   └── fog_of_war.gd
│   │   ├── units/
│   │   │   ├── unit.gd        # FSM: idle/move/attack/harvest
│   │   │   ├── harvester.gd
│   │   │   └── combat.gd
│   │   ├── buildings/
│   │   │   ├── building.gd
│   │   │   ├── production_building.gd
│   │   │   └── defense_building.gd
│   │   ├── ai/
│   │   │   ├── ai_controller.gd
│   │   │   ├── macro_planner.gd
│   │   │   └── task_manager.gd
│   │   └── ui/
│   │       ├── sidebar.gd
│   │       ├── power_bar.gd
│   │       └── selection_panel.gd
│   ├── data/
│   │   ├── units/  (*.tres — UnitDef)
│   │   ├── buildings/ (*.tres — BuildingDef)
│   │   └── factions/ (*.tres — FactionDef)
│   └── assets/
│       ├── sprites/ units/ buildings/ terrain/ ui/ fx/
│       ├── audio/ music/ sfx/
│       └── fonts/
```

## 3. Milestones

| # | Milestone | Critério de aceite (testável) |
|---|---|---|
| **M1** | Base do projeto | Godot abre sem erro; câmera rola por borda + zoom; mapa renderiza; clique seleciona e banda seleciona unidades |
| **M2** | Pathfinding | 20 unidades atravessam o mapa desviando de obstáculos e umas das outras; ordens de grupo formam espiral; `A`+ataca-move, `S` para |
| **M3** | Economia | Coletor coleta → deposita → créditos sobem; gems valem 2×; silos armazenam; barra de energia reage a déficit |
| **M4** | Construção | Sidebar com fila única; ghost branco/vermelho respeitando build radius; prédio erguido; unidades produzem com rally point |
| **M5** | Combate | Matriz de armadura aplicada; prédios destrutíveis; Pillbox mata infantaria e vence veículos lentamente; repair e sell funcionam |
| **M6** | UI completa | Power bar, minimapa (requer Radar Dome), painel de seleção com HP, hotkeys, mensagens de erro |
| **M7** | IA & fim | IA executa build order, expande, ataca em ondas; tela de vitória/derrota ao perder toda produção |
| **M8** | Arte & feedback | Sprites pixel art nos lugares; explosões, sons, feedback de seleção |
| **M9** | Balanceamento | 1v1 de 12–25 min; timing attack 8:00; métricas dentro do alvo do §6 de `01-visao-geral.md` |

### Dependências
```
M1 → M2 → M3 → M4 → M5 → M6 → M7 → M8 → M9
              └──────────────┴── (M5 e M6 podem avançar em paralelo)
```
**Arte (M8)** é a única fase que pode começar antes — geração de sprites é
independente do código e pode ser feita em paralelo a partir do M3.

---

## 4. Definições de pronto (DoD) por milestone

1. `godot --headless --check-only` passa sem erros.
2. Cena carrega em execução sem erros no console.
3. O comportamento é **demonstrável em 30 segundos**.
4. `task_plan.md` e `progress.md` atualizados.
5. Nenhum hack que precise ser removido depois (ex.: `if true:` de emergência).

---

## 5. Riscos conhecidos

| Risco | Mitigação |
|---|---|
| Pathfinding lento com muitas unidades | recalcular a cada 0.5 s; limitar unidades simultâneas |
| Balanceamento quebrado a cada mudança | stats em `.tres`, métricas de partida em log |
| Geração de arte inconsistente | guia de estilo fixo + referências entre gerações |
| Escopo estourar (naval/aéreo/campanha) | lista "Fora do MVP" é fechada; nada entra sem nova decisão |
| Fog of war complexo | MVP usa escopo reduzido (§5 de `05-sistemas.md`) |

---

## 6. Índice do GDD

1. [`01-visao-geral.md`](01-visao-geral.md) — Pitch, pilares, escopo, métricas
2. [`02-faccoes.md`](02-faccoes.md) — Aliados × Soviéticos
3. [`03-economia.md`](03-economia.md) — Minério, gems, coletor, energia
4. [`04-unidades-estruturas.md`](04-unidades-estruturas.md) — Tabela de stats
5. [`05-sistemas.md`](05-sistemas.md) — Grid, pathfinding, construção, combate
6. [`06-interface.md`](06-interface.md) — HUD, sidebar, controles
7. [`07-ia.md`](07-ia.md) — IA inimiga
8. [`08-arte-som.md`](08-arte-som.md) — Pixel art e áudio
9. [`09-roadmap.md`](09-roadmap.md) — Este documento
