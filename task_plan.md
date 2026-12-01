# Task Plan — RTS estilo Command & Conquer: Red Alert

## Goal
Criar um GDD completo (PT-BR) sobre Red Alert e desenvolver um vertical slice
jogável de RTS 1v1 vs IA em Godot 4.7, estilo Red Alert, com pixel art top-down.

## Decisions (fixadas com o usuário)
- Engine: **Godot 4.7.2 stable (mono)** (`~/.local/bin/godot`)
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

### M8 — Arte & feedback 🟡
- [x] **Unidades (10)** — SpriteCook, folha 3×3 + soldado rocket
- [x] **Construções (16)** — SpriteCook, folha 4×4 com style reference
- [x] Normalização (`tools/normalize_sprites.py`): remove pixels órfãos por
      componente conexo, redimensiona com filtro point, centraliza em canvas
- [x] `SpriteBank` autoload com cache + raio de conteúdo (alpha bbox)
- [x] `Unit._draw` / `Building._draw` usam PNG com fallback procedural
- [x] Manifesto `spritecook-assets.json` (asset_id + sha12)
- [ ] Terreno (tileset) e ícones da sidebar
- [ ] Explosões/efeitos animados, sons e trilha
Status: **in_progress**

### M9 — Balanceamento ⏳
- [ ] Tuning de custos/tempo com métricas (income/min, tempo até 1º tanque)
- [ ] Ajustar IA para dificuldades Fácil/Normal/Difícil
Status: **pending**

## Verificação automatizada
| Teste | Comando | Status |
|---|---|---|
| Import/parse | `godot --headless --path game --import` | ✅ 0 erros |
| Smoke 12 checagens | `RTS_SMOKE=1 godot --headless --path game` | ✅ 12/12 |
| Simulação 300 s | `RTS_DEBUG=1 godot --headless --path game --quit-after 45000` | ✅ 0 erros, 0 fogo amigo |

Cobertura do smoke: transformada tela⇄mundo, marquee, ordem de movimento,
aproximação ao destino, fila de construção, modo de posicionamento, colocação
de prédio, venda de prédio, condição de vitória, unidades vivas.

## Pendências em aberto (retomar no próximo ciclo)

### 1. Orbitamento esporádico durante COMBATE e deslocamento 🔴
- **Relato do jogador:** "acontece algumas vezes durante o combate e no caminhar".
- **Não reproduzido ainda**: o `RTS_REPRO` usa campo aberto **sem inimigo** e o
  problema não aparece nele.
- **Evidência a favor de que não é permanente:** log de 24 min com
  `RTS_PATHLOG=1` → 0 `GIVEUP`, 2 `STALL`, 0 `SUSPEITAS`, 1432 `PATH_OK`.
- **Próximo passo:** variante do `RTS_REPRO` **com combate** (inimigo em alcance
  das unidades, gerando estados `ATK`/`ATKMOVE`) + traço por frame.
- **Hipóteses a testar nessa variante:**
  1. coluna de unidades brigando pelo mesmo waypoint durante avanço;
  2. empurrão da separação × caminho durante perseguição (`_combat_tick`
     re-patha o tempo todo);
  3. `_blocking_ahead` girando o movimento demais em multidão;
  4. `_update_facing` chamado pelo ramo "em alcance" de unidades `IDLE`
     (225 `FACE` em estado IDLE no log) — vale conferir se não está girando
     unidade parada que não deveria.

### 2. M8 — áudio e efeitos
Nenhum som existe ainda (sem `AudioStream` em todo o projeto). Explosões e
impactos são placeholders.

### 3. M9 — balanceamento + 3 dificuldades
- métricas de partida (income/min, tempo até 1º tanque, duração)
- seletor Fácil/Normal/Difícil (parâmetros já mapeados no GDD 07 §7)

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
