# 05 — Sistemas de Jogo

> GDD — RTS estilo *Command & Conquer: Red Alert*
> Documento: 05-sistemas.md | Versão 0.1 | PT-BR

---

## 1. Mundo & Grid

| Item | Especificação |
|---|---|
| Unidade de terreno | célula de **16×16 px** |
| Tamanho do mapa MVP | **128×96 células** (2048×1536 px) |
| Representação | `TileMapLayer` visual + `grid[]` lógico de custos/obstáculos |
| Obstáculos | clifas, árvores, prédios, pedras |
| Terreno livre | erva, terra, estrada (estrada sem custo extra) |
| Checagem | toda a lógica de pathfinding, placement e fog usa o grid |

### Camadas do grid
```
grid[y][x] = {
  walkable: bool,
  cost: float,            # 1.0 normal, 1.6 terra, 0.8 estrada
  building_id: int,       # -1 se vazio
  resource: enum,         # NONE | ORE | GEM
  resource_amount: int,
  owner: int              # -1, ou índice do jogador
}
```

---

## 2. Pathfinding & movimentação

### 2.1 Algoritmo
- **A\*** sobre o grid, heurística Manhattan, custo por célula.
- Re-tenta com **JPS** apenas se profiling mostrar gargalo (>100 unid. ativas).
- Cache: caminho recalculado **a cada 0.5 s** no máximo por unidade
  (evita O(n²) em travões).

### 2.2 Separação (steering) — revisada com pesquisa em RTS
Sem isso, unidades empilham na frente do caminho. Regras atuais:

```
for cada vizinha u em raio (raio_soma - dist):
    # (a) responsabilidade de quem desvia: unidade PARADA não se move para
    #     dar passagem — quem tem caminho é que desvia. Só cede se estiverem
    #     bem sobrepostas (dist < 0.5 * raio_soma), senão não se mexe.
    forca = normalize(v - u) * (raio_soma - dist) * 0.5 * strength

    # (b) empilhadas no MESMO ponto: direção própria por unidade (id),
    #     senão todas recebem o mesmo empurrão e nunca se separam

# (c) com caminho ativo, projeta a força na PERPENDICULAR da direção
#     desejada → desviam de lado em vez de brigar para trás (evita
#     oscilação/tug-of-war entre "ir para o alvo" e "não encostar")

# (d) se a direção ideal aponta para uma parede, gira em passos de 45°
#     (±135°, nunca 180°) até achar célula andável; se nenhuma funciona
#     → evento SEP_BLOCK no PathLog
```
Ordem de prioridade: **pathfinding > separação > colisão com obstáculo**
(a separação roda *depois* do caminho, para o caminho sempre vencer).

**Por que "unidade parada não cede passagem":** pesquisa em RTS mostra que
unidades em posição de defesa acabam sendo arrastadas por reforços que
atravessam. Verificado pelo teste `posicao_mantida` (desvio 0,0 px).

### 2.3 Formação ao mover
Ao dar ordem de move/attack-move a N unidades no ponto P:
1. **Ajusta P uma única vez** para uma célula andável — antes cada unidade
   reajustava sozinha e todas convergiam para a mesma célula (empilhamento).
2. Ordena unidades pela distância a P (evita cruzamento).
3. Gera **slots em espiral** a partir de P, **filtrando por célula andável e
   distinta**: cada unidade recebe a sua; slots que caem dentro de prédio são
   descartados. Sem slot, recebe P (fallback).
4. **Espaçamento proporcional ao maior raio do grupo** (`ceil(2·raio / 16)`
   células): 1 célula (16px) serve para infantaria — `min_d` 14 — mas **não**
   para veículos — `min_d` 22 — que ficariam sobrepostos e orbitando.
   Compartilhado entre o comando do jogador e as ondas da IA
   (`World.order_formation`).
5. **Tolerância de chegada fixa** de 6px (`ARRIVAL_PX`), independente do
   frame-rate: antes era `dist <= vel·16·delta`, que a 60 fps dava 1,07px —
   a unidade tinha que encostar a 1px do waypoint e a separação impedia,
   deixando `path_index` preso e a unidade orbitando.
6. `path_index` avançou → a unidade vai a `IDLE` → **não há caminho puxando
   contra a separação** → as posições convergem e param.
7. **Vale para attack-move também** — antes só o move usava formação e o
   ataque móvel mandava todas as unidades para o MESMO ponto (principal fonte
   do empilhamento relatado pelo jogador).

Slots estáticos no destino (sem leader ancorado). Formação dinâmica ancorada
num líder, com recolocação de vizinhos quando alguém morre, é item de Fase 2 —
referências: Christensen & Eiserloh, van der Heijden et al. (CIG'08).

### 2.4 Tipos de ordem
| Ordem | Gatilho | Comportamento |
|---|---|---|
| **Move** | botão dir. no terreno | vai ao ponto, para ao chegar |
| **Attack-move** | botão dir. sobre ponto **com** tecla A prévia / ou `A`+clique | vai ao ponto, **para e ataca** qualquer inimigo no caminho |
| **Attack** | botão esq. sobre inimigo | persegue até derrubar |
| **Stop** | `S` | cancela tudo, fica parada |
| **Guard** | padrão | idle mas ataca inimigo em raio de visão |
| **Harvest** | automático/coletor | loop da §3 de `03-economia.md` |
| **Recall** | botão dir. no prédio próprio | volta para dentro (só coletor/engenheiro) |
| **Deploy** | `D` | só MCV (Fase 2) |

### 2.5 Agrupamento de controle
- `Ctrl+1..9` atribui grupo; `1..9` seleciona; `Shift+1..9` adiciona.
- Seleção por banda (arrastar) e clique; `Shift`+clique adiciona/remove.
- Limite de seleção simultânea: **30 unidades** (feedback de "limite atingido").

---

## 3. Sistema de construção

### 3.1 Fila única (single-threaded)
```
Estado global por jogador:
  queue:  [ BuildingDef | UnitDef ]   # uma coisa por vez
  progress: float (0..1)
  paused_by_power: bool
```
- **Só um prédio por vez**; a sidebar mostra a barra de progresso do prédio atual.
- Unidades usam **fila própria do prédio produtor** (Barracas tem uma fila,
  Fábrica de Guerra outra) — fiel ao original: prédios de defesa também.
- Prédios duplicados **aceleram**: `tempo_efetivo = tempo_base / min(qtd_produtoras, 4)`.

### 3.2 Build radius + espaçamento (revisão pós-teste de jogo)
Duas regras novas, porque a anterior permitia prédios **encostados** e criava
corredores de largura zero onde as unidades travavam:

1. **Âncora (build radius):** precisa existir um prédio próprio a **até
   2 células** do footprint. (Antes era 1; com a regra do gap de 1 célula as
   duas se contradiziam e nada era colocável — âncora no 2º anel = gap de 1.)
2. **Espaçamento:** o **anel de 1 célula ao redor do footprint deve ser
   andável** — livre de outro prédio **e** de rocha. Isso garante que **sempre
   dá para contornar qualquer prédio**. Fora do mapa é permitido (borda).

- Placeholder mostra **branco** = válido, **vermelho** = inválido, com o motivo:
  "Fora do mapa" / "Bloqueado por construção" / "Bloqueado por recurso" /
  "Bloqueado por terreno" / "Fora do alcance de construção" /
  "Sem espaço ao redor" / "Bloqueado por unidade".
- **Não** se constrói sobre prédios inimigos, recursos ou paredes.
- Se houver uma **unidade parada no footprint**, ela é deslocada para a célula
  livre mais próxima do anel (em vez de recusar a construção).

### 3.3 Ciclo de vida do prédio
```
PRONTO_NA_SIDEBAR  (clicou → entra na fila)
  → CONSTRUINDO      (barra de progresso, cancelável = reembolso 100%)
  → AGUARDANDO_LOCAL (colocado na fila, player posiciona o ghost)
  → ERIGINDO         (animação de 1.5 s no local, vulnerável a dano)
  → ATIVO            (liga energia/produção)
  → (DESTRUÍDO | VENDIDO)
```

### 3.4 Reparo e venda
- **Repair (R na sidebar)**: modo; clicar em prédio próprio custa 0,5 cr/HP,
  a ~30 HP/s por prédio. Não pode exceder o saldo.
- **Sell ($ na sidebar)**: modo; clicar em prédio próprio vende por 50% em 2 s.
  Unidades dentro do raio são **deslocadas** (não perdidas).
- Vender a Barracas/Fábrica **derruba a fila de produção** (perde progresso).

---

## 4. Sistema de combate

### 4.1 Alvo e aquisição
- **Auto-adquirir alvo** (guard mode): inimigo dentro da **visão + 1 célula**.
- Prioridade: `ameaça = dano_potencial / distância` → escolhe o mais perigoso
  perto (não o mais próximo cegamente).
- Torretas giram; infantaria vira-se no lugar.

### 4.2 Fila de tiros
- Cada arma: `cooldown` em ticks. Sem fila de projetil: **hitscan** com
  efeito visual de traçante (só o RPG é projétil com travel time).
- Dano aplicado no impacto: `base × multiplicador(tipo_armadura) × rand(0.9,1.1)`.

### 4.3 Zona de dano (área)
- Torre de Chamas e Tesla Coil causam dano em **raio 1.0–1.5 célula**:
  `dano × (1 − dist/raio)` no alvo primário, `40%` nos demais.
- **Não há dano amigo** em área (decisão: menos frustração no MVP).

### 4.4 Captura com Engenheiro
- Engenheiro entra num prédio inimigo/aliado com HP ≤ 30% → **captura** em 2 s.
- Prédio capturado troca de dono, mantém 30% HP e **vira da facção do
  engenheiro** (produz unidades da facção dele).
- Prédio com HP > 30%: engenheiro o **repara** em vez de capturar.
- Cães de Ataque **matam engenheiros** instantaneamente (counter clássico).

### 4.5 Veterança (Fase 2 — fora do MVP)
- Abate acumulado → níveis `Veterano/Élite` (+10%/+20% dano, −10% cooldown).

---

## 5. Fog of War (escopo do MVP)

**Escopo reduzido**, evoluindo por fases:

| Fase | Comportamento |
|---|---|
| **MVP** | Mapa **sempre visível**, mas inimigos só aparecem quando na **visão** da sua unidade/prédio (sem espiar a base inimiga sem scouts) |
| Fase 2 | Fog real: células não vistas = preto; vistas mas sem unidade = "lembrança" (desatualizado); Gap Generator |

Implementação: `vision_grid[]` atualizado a cada 0.5 s, acumulando visão de
todas as unidades do jogador (raio de `sight` células, LOS simples por
diferença de altura).

---

## 6. Câmera & entrada

| Controle | Ação |
|---|---|
| Borda da tela | rolagem (velocidade proporcional ao zoom) |
| Roda do mouse | zoom 50%–150%, centrado no cursor |
| Botão esq. | selecionar / confirmar ordem |
| Botão dir. | ordenar movimento / cancelar modo |
| `Shift`+clique | adicionar à seleção |
| `Ctrl`+`1..9` | atribuir grupo |
| `A`+clique dir. | attack-move |
| `S` | parar |
| `H` | centrar no QG |
| `Del` | vender (modo sell) |
| `Esc` | cancelar modo atual |
| `F1..F4` (Fase 2) | grupos de construção rápidos |

---

## 7. Condições de vitória

| Regra | Detalhe |
|---|---|
| **Derrota** | perder **todos** os QG **e** toda produção (Barracas + Fábrica) → sem capacidade de reconstrução |
| **Vitória** | condições acima para o oponente |
| Timeout (Fase 2) | 30 min → quem tiver mais valor de exército vence |
| Detecção | checagem a cada 5 s; exibe tela de fim com estatísticas |

---

## 8. Próximo documento
→ [`06-interface.md`](06-interface.md) — Layout da tela e HUD estilo C&C.
