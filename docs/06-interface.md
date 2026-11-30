# 06 — Interface & Controles

> GDD — RTS estilo *Command & Conquer: Red Alert*
> Documento: 06-interface.md | Versão 0.1 | PT-BR

---

## 1. Layout da tela

```
┌────────────────────────────────────────────┬──────────────────┐
│                                            │  💲 4.500        │  ← créditos
│                                            │ ┌──────────────┐ │
│                                            │ │ BARRA DE      │ │  ← power bar
│                                            │ │ ENERGIA       │ │    (verde/laranja/vermelho)
│              CAMPO DE BATALHA              │ └──────────────┘ │
│        (rolagem por borda da tela)         │ ┌──────────────┐ │
│                                            │ │ ▊ MINIMAPA   │ │  ← só com Radar Dome
│                                            │ └──────────────┘ │
│                                            │ ┌──┐ ┌──┐ ┌──┐  │
│                                            │ │pr│ │pr│ │pr│  │  ← fila de construção
│                                            │ └──┘ └──┘ └──┘  │     (coluna esq. = prédios)
│                                            │ ┌──┐ ┌──┐ ┌──┐  │
│                                            │ │un│ │un│ │un│  │  ← produção de unidades
│                                            │ └──┘ └──┘ └──┘  │     (coluna dir.)
│  ┌──────────────────────────────────────┐  │ ┌──────────────┐ │
│  │ 🔧 repair   💲 sell   ⏸ pause      │  │ │ 🔊 som       │ │
│  └──────────────────────────────────────┘  │ └──────────────┘ │
├────────────────────────────────────────────┴──────────────────┤
│ [SELEÇÃO]  retrato · nome · HP bar · alvo · especialidades    │  ← painel inferior
└───────────────────────────────────────────────────────────────┘
```

**Resolução base:** 1280×720, escalável (UI em âncoras, `canvas_items` stretch).

---

## 2. Componentes

### 2.1 Barra de créditos (topo da sidebar)
- Formato: `4.500` (ponto como milhar, PT-BR).
- Pisca **vermelho** ao tentar comprar sem saldo (com som de "erro").
- Amarelo piscante quando excede armazenamento (falta silo).

### 2.2 Barra de energia (vertical, à esquerda da sidebar)
- Verde ≥ 100%, laranja 75–99%, vermelha < 75%.
- Mostra `+320 / −180` numérico ao passar o mouse.
- Ao entrar em déficit: ícone ⚡ vermelho + aviso sonoro **"Low power"** (1×).

### 2.3 Minimapa (Radar Dome)
- 160×120 px; mostra terreno, prédios e unidades aliadas/inimigas **visíveis**.
- Retângulo branco = área da câmera. **Clicar/arrastar** move a câmera.
- Inimigos não visíveis não aparecem.

### 2.4 Sidebar de construção (2 colunas)
| Coluna | Conteúdo |
|---|---|
| Esquerda | **prédios** (Ícone 48×48) — ordem da árvore de tech |
| Direita | **unidades** — ordem por prédio produtor |

Comportamento por célula:
- **Disponível**: ícone cheio, custo embaixo.
- **Indisponível (préreq)**: escurecido + cadeado; tooltip mostra o que falta
  ("Requer: Refinaria").
- **Sem saldo**: ícone com overlay vermelho translúcido.
- **Em construção**: barra de progresso **sobre o ícone** + contagem regressiva.
- **Fila**: pequeno número `×2` no canto.

Clique = iniciar construção. **Clique direito = cancelar** (reembolso 100%
se ainda na fila, 100% se no ghost não posicionado).

### 2.5 Painel de seleção (inferior)
- **1 unidade**: retrato grande, nome, barra de HP, armadura, dano, alcance.
- **N unidades**: mini-retratos 32×32 com barra de HP; clique em um foca,
  duplo-clique **seleciona todas desse tipo na tela visível**.
- **Prédio**: retrato, nome, HP, botão **rally point** (se produtor),
  botão repair/sell contextual.

### 2.6 Botões de modo (canto inferior esquerdo)
`🔧 Reparar` · `💲 Vender` · `⏹ Parar` · `📍 Rally` — ativos ficam destacados.

---

## 3. Feedback obrigatório (legibilidade)

| Evento | Visual | Áudio |
|---|---|---|
| Selecionar unidade | brilho no anel de seleção + nome falado (opcional) | clique |
| Ordem aceita | anel verde no destino (0.4 s) | "ack" curto |
| Ordem negada (impossível) | cursor ❌ vermelho + causa textual | erro grave |
| Construção concluída | ícone pisca + prédio destacado | "construction complete" |
| Sem energia | barra vermelha + prédios escurecidos + "⚡" | "low power" |
| Sem saldo | ícone vermelho | "not enough funds" |
| Campo esgotado | aviso sobre o coletor | ping |
| Prédio sob ataque | ícone de alerta no minimapa (piscando) | alarme |
| Unidade selecionada ferida <30% | barra de HP vermelha pulsante | — |
| Vitória/Derrota | tela cheia + estatísticas | trilha |

**Regra:** nenhum evento crítico depende só de cor — sempre há ícone/texto/
som redundante (acessibilidade).

---

## 4. Cursores de alvo

| Estado | Cursor |
|---|---|
| Neutro | flecha branca padrão |
| Sobre unidade selecionável | mão de apontar |
| Sobre inimigo (com unidade armada) | **mira vermelha** |
| Sobre terreno com ordem pendente | seta verde de movimento |
| Modo construção (ghost ativo) | grade branca/vermelha sob o cursor |
| Modo repair | chave inglesa sobre prédio aliado |
| Modo sell | cifrão sobre prédio aliado |
| Borda da tela (rolagem) | seta branca sólida na direção |

---

## 5. Textos de localização (PT-BR)

| EN | PT-BR |
|---|---|
| Not enough funds | Créditos insuficientes |
| Low power | Energia insuficiente |
| Building captured | Prédio capturado |
| Construction complete | Construção concluída |
| Unit lost | Unidade perdida |
| Base under attack | Base sob ataque |
| No more storage | Armazenamento insuficiente |
| Out of ore | Campo esgotado |
| Cannot build here | Não é possível construir aqui |
| Requires: X | Requer: X |

---

## 6. Próximo documento
→ [`07-ia.md`](07-ia.md) — Comportamento da IA inimiga.
