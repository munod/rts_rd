# 08 — Direção de Arte & Som

> GDD — RTS estilo *Command & Conquer: Red Alert*
> Documento: 08-arte-som.md | Versão 0.1 | PT-BR

---

## 1. Conceito visual

**"Pixel art top-down de guerra industrial"** — legível primeiro, atmosférico
depois. Herança do Red Alert: terreno terroso, prédios militares funcionais,
veículos reconhecíveis por silhueta.

| Eixo | Decisão |
|---|---|
| Perspectiva | top-down ortogonal, sem perspectiva isométrica |
| Resolução de pixel | **1 px de arte = 1 célula de 16 px** → sprites em múltiplos de 16 |
| Paleta | terra/verde apagados no terreno; cores vivas **só** nas unidades |
| Contraste | unidades precisam "saltar" do fundo: borda de 1 px em tom mais escuro |
| Estilo | pixel art, sem anti-aliasing, escala 1:1 (sem upscale suave) |

---

## 2. Paleta

### Terreno
| Cor | Hex | Uso |
|---|---|---|
| Grama escura | `#3E5C3A` | base |
| Grama clara | `#557A4A` | variação |
| Terra | `#8A6A45` | caminhos, área seca |
| Estrada | `#5A5348` | estradas (custo menor) |
| Rocha/clif | `#6B6B6B` | obstáculos |
| Água (Fase 2) | `#2E5A7A` | ocioso no MVP |

### Facções
| Facção | Primária | Secundária | Contorno |
|---|---|---|---|
| Aliados | `#3D7BD6` azul | `#B8C4D0` cinza prata | `#1B3A66` |
| Soviéticos | `#C63A32` vermelho | `#7A5C3A` marrom | `#6E1E1A` |

### Recursos
| Recurso | Hex |
|---|---|
| Minério (ore) | `#C9A227` dourado com brilho |
| Gems | `#9B4FE0` roxo, animação pulsante |

---

## 3. Pipeline de assets (SpriteCook)

### 3.1 Estilo de referência (guardar como preset)
> "Top-down pixel art, 16px grid, military RTS units, flat colors, 1px dark
> outline, no anti-aliasing, simple shading, orthographic top view, RTS
> game asset, neutral background, transparent background"

### 3.2 Inventário de assets do MVP

| Categoria | Qtd | Tamanho | Observação |
|---|---|---|---|
| Unidades Aliadas | 6 | 32×32 ou 48×48 | + animação de movimento (4 frames) |
| Unidades Soviéticas | 5 | idem | Cão e coletor incluídos |
| Prédios (base) | 7 | 64×64 (2×2 células) | Usina Avançada 96×64 |
| Defesas | 4 | 32×32 | Pillbox, Turret, Torre, Tesla |
| Terreno (tileset) | ~12 tiles | 16×16 | grama ×2, terra, estrada, clif (edges) |
| Células de recurso | 2 | 16×16 | ore, gem |
| Ícones de sidebar | ~15 | 24×24 | 1 por prédio/unidade |
| Retratos de seleção | 11 | 48×48 | no painel inferior |
| Efeitos | 4 | variável | explosão, tiro, fumaça, captura |
| UI | 10 | — | painel, botões, barras |

**Total estimado:** ~85 sprites (geração em lotes, revisão um a um).

### 3.3 Regras de consistência
1. **Nunca** gerar unidade isolada sem referência de estilo: usar
   `style_asset_ids` com 2–3 sprites já aprovados como guia.
2. Unidades: silhueta distinta a 100% — sem ler o nome, deve-se saber se é
   tanque leve, médio ou pesado.
3. Prédios sempre com **contorno de 1 px** e base levemente mais escura.
4. Fundo **transparente** (remoção de background quando necessário).
5. Animações: 4 frames de roda/deslocamento; ataque = 2 frames de recuo.

### 3.4 Animação
| O que | Frames | FPS |
|---|---|---|
| Movimento de veículo | 4 (rodas/esteira) | 8 |
| Marcha de infantaria | 4 | 6 |
| Tiro (recuo) | 2 | 10 |
| Explosão | 6 | 12 |
| Gems pulsando | 4 | 4 |
| Prédio em chamas (<30% HP) | 3 loop | 6 |

---

## 4. UI — estilo

- Painéis da sidebar: **metálico escuro** com cantos chanfrados, moldura
  em `#2B2B2B` e brilho `#5A5A5A` (referência: HUD cinza do RA).
- Ícones com **moldura individual**; hover = borda `#E8E8E8`.
- Barras de HP: verde `#4CAF50` → amarelo `#FFC107` → vermelho `#F44336`.
- Barras de progresso de construção: âmbar `#FFB300`.
- **Sem** gradientes suaves; tudo com bordas duras, consistente com pixel art.

---

## 5. Áudio

### 5.1 Trilhas (referência de tom, não cópia)
| Facção | Estilo |
|---|---|
| Aliados | rock alternativo/synth, médio-médio, "Hold the Line" |
| Soviético | industrial, percussiva pesada, marcha (referência "Hell March") |
| Menu | synth atmosférico lento |

Fonte: trilhas autorais/royalty-free ou geradas — **não** usar áudio do Red Alert.

### 5.2 Efeitos sonoros obrigatórios
| Evento | Som |
|---|---|
| Ordem aceita | click metálico curto |
| Ordem negada | buzz grave |
| Seleção de unidade | tom curto da facção |
| Construção concluída | "ping" + impacto metálico |
| Sem energia | alerta sintético duplo |
| Sem saldo | erro agudo |
| Tiro de rifle | estalo seco |
| Tiro de tanque | impacto grave + eco |
| Explosão de veículo | boom com low-end |
| Prédio caindo | colapso estrutural (1.5 s) |
| Alerta de ataque | sirene 2× |
| Vitória/derrota | fanfarra de 3 s |

Volume mix: música 0.5, efeitos 0.8, UI 0.6 (configuráveis).

---

## 6. Próximo documento
→ [`09-roadmap.md`](09-roadmap.md) — Plano de implementação.
