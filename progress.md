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

## Ambiente
- `godot --version` → 4.7.2.stable.mono
- Run do jogo: `godot --path game`
- Debug: `RTS_DEBUG=1 godot --headless --path game --quit-after 45000`
- Teste: `RTS_SMOKE=1 godot --headless --path game`

## Decisões registradas
- Economia: minério **1 cr/unidade**, gem **2 cr/unidade**, célula 400,
  coletor 500 de carga a 30/s, regen +2/s (cap 400).
- Créditos iniciais **1500**; armazenamento = refinaria (2000) + silos (1500);
  excedente é queimado.
- Facções: jogador = Aliados, IA = Soviéticos.
