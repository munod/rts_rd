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

## Ambiente
- `snap run godot-4 --version` → 4.7.2.stable.mono.official
- Run do jogo: `snap run godot-4 --path game`
- Debug: `RTS_DEBUG=1 snap run godot-4 --headless --path game --quit-after 45000`
- Teste: `RTS_SMOKE=1 snap run godot-4 --headless --path game`
- Repro de combate: `RTS_REPRO_COMBAT=1 snap run godot-4 --headless --path game`

## Decisões registradas
- Economia: minério **1 cr/unidade**, gem **2 cr/unidade**, célula 400,
  coletor 500 de carga a 30/s, regen +2/s (cap 400).
- Créditos iniciais **1500**; armazenamento = refinaria (2000) + silos (1500);
  excedente é queimado.
- Facções: jogador = Aliados, IA = Soviéticos.
