# 04 — Unidades & Estruturas (tabela de stats)

> GDD — RTS estilo *Command & Conquer: Red Alert*
> Documento: 04-unidades-estruturas.md | Versão 0.1 | PT-BR
>
> Valores **definitivos do MVP**. Cada linha corresponde a um `UnitDef` /
> `BuildingDef` (Resource .tres) no projeto — editar aqui = editar o jogo.

---

## 1. Sistema de combate

### 1.1 Fórmula
```
dano_final = dano_base × multiplicador(armadura_alvo) × rand(0.9 , 1.1)
tempo_ataque = cooldown (em ticks de 1/10 s)
```
Não há crítico nem aleatoriedade pesada — apenas ±10% para dar vida.

### 1.2 Tipos de armadura
| Tipo | Quem usa |
|---|---|
| **Nenhuma** | toda infantaria |
| **Leve** | coletor? não — coletor é pesado. Veículos leves, prédios "wood" |
| **Pesado** | Tanque Médio, Tanque Pesado, coletor, prédios "heavy" |

### 1.3 Matriz de dano (multiplicadores)
| Arma ↓ / Alvo → | Nenhuma | Leve | Pesado | Estrutura |
|---|---|---|---|---|
| Rifle (fuzileiro) | 100% | 35% | 15% | 40% |
| Granada/RPG (rocket) | 75% | 100% | **150%** | 100% |
| Canhão de tanque | 60% | 100% | 100% | 125% |
| Canhão leve (Tanque Leve) | 60% | 100% | 75% | 100% |
| Chamas (Torre de Chamas) | **200%** | 50% | 25% | 60% |
| Elétrico (Tesla) | 150% | 150% | 100% | 150% |
| Pistolas da Tanya/Cão | **∞ (instant kill)** | 0% | 0% | 0% |

> O Cão de Ataque e o comandante usam *kill-vs-infantry*: ignoram a tabela e
> removem a unidade de infantaria em 1 golpe (não afetam veículos).

---

## 2. Unidades — Aliados

| Unidade | Custo | Build | Vel. | HP | Alcance | Dano | Cooldown | Visão | Préreq |
|---|---|---|---|---|---|---|---|---|---|
| Fuzileiro Aliado | 100 | 3 s | 4 | 50 | 4 | 8 (rifle) | 10 | 5 | Barracas |
| Rocket Soldier | 300 | 6 s | 3 | 50 | 6 | 30 (rpg) | 40 | 5 | Barracas |
| Médico | 800 | 8 s | 3 | 60 | 1 | — (cura 5/s) | 4 | 5 | Barracas |
| Engenheiro | 500 | 5 s | 4 | 75 | 1 | — (captura) | — | 5 | Barracas |
| Tanque Leve | 700 | 8 s | **9** | 300 | 5 | 25 (canhão leve) | 25 | 5 | Fábrica de Guerra |
| Tanque Médio | 800 | 10 s | 8 | 400 | 5 | 40 (canhão 90mm) | 35 | 5 | Fábrica de Guerra |

## 3. Unidades — Soviéticos

| Unidade | Custo | Build | Vel. | HP | Alcance | Dano | Cooldown | Visão | Préreq |
|---|---|---|---|---|---|---|---|---|---|
| Fuzileiro Soviético | 100 | 3 s | 4 | 50 | 4 | 10 (AK) | 11 | 5 | Barracas |
| Rocket Soldier | 300 | 6 s | 3 | 50 | 6 | 32 (rpg) | 42 | 5 | Barracas |
| Cão de Ataque | 200 | 4 s | **6** | 40 | 1 | *instant kill* | 15 | 5 | Kennel |
| Engenheiro | 500 | 5 s | 4 | 75 | 1 | — (captura) | — | 5 | Barracas |
| Tanque Pesado | 950 | 14 s | 6 | **600** | 5 | 55 (canhão 105mm) | 45 | 5 | Fábrica de Guerra |

> **Coletor** (compartilhado): custo 900, build 12 s, vel. 6, HP 500,
> blindagem Pesada, sem arma. Produzido pela Refinaria (1º grátis) e pela
> Fábrica de Guerra.

### Observações de balanceamento
- Tanque Pesado (600 HP / 55 dmg) mata o Tanque Médio (400/40) em **~3
  disparos vs 5** — vantagem frontal clara, mas custa 19% mais e é 25% mais
  lento. A resposta Aliada é *números + rockets + flanqueio*.
- Rocket Soldier vs Tanque Pesado: 32 × 1.5 = **48 por disparo** → 13 golpes
  para matar. Em grupo de 3-4, vence qualquer tanque. Mas morre em 1-2
  disparos de rifle → precisa de proteção de infantaria.
- Médico cura 5 HP/s **sem custo** → infantaria Aliada em atrito vence a
  Soviética a longo prazo (o que compensa o Cão de Ataque ser melhor em emboscada).

---

## 4. Estruturas — base (ambas facções)

| Estrutura | Custo | Build | HP | Energia | Préreq | Função |
|---|---|---|---|---|---|---|
| **QG de Construção** | (MCV) | — | 1000 | 0 | — | produção de estruturas; 2º QG = build 2× mais rápido |
| **Usina de Energia** | 300 | 8 s | 400 | **+100** | QG | fonte de energia |
| **Usina Avançada** | 500 | 13 s | 700 | **+200** | Usina | energia dobrada, ocupa 1,5 célula |
| **Refinaria** | 2000 | 25 s | 900 | −30 | Usina | processa minério; vem com 1 coletor |
| **Barracas** | 300 | 8 s | 800 | −20 | Usina | treina infantaria |
| **Fábrica de Guerra** | 2000 | 25 s | 1000 | −30 | Refinaria | monta veículos |
| **Radar Dome** | 1000 | 18 s | 1000 | −40 | Refinaria | **libera o minimapa** e tech 2 |
| **Silo de Minério** | 150 | 4 s | 300 | −10 | Refinaria | +1500 armazenamento |
| **Kennel** (sov.) | 200 | 5 s | 400 | −10 | Barracas | treina cães; fila própria |

## 5. Estruturas — defesa

| Estrutura | Facção | Custo | Build | HP | Energia | Alcance | Dano | vs |
|---|---|---|---|---|---|---|---|---|
| **Pillbox** | Aliada | 400 | 10 s | 400 | −15 | 5 | 12 / 0.6 s | infantaria (×2) |
| **Turret** | Aliada | 600 | 15 s | 400 | −40 | 6 | 40 / 3.5 s | veículos (×1.5) |
| **Torre de Chamas** | Soviética | 600 | 15 s | 400 | −20 | 4 | 30 em área 1.5 | infantaria (×2) |
| **Tesla Coil** | Soviética | 1200 | 30 s | 400 | −75 | 7 | 90 / 5 s | tudo (área 1.0) |

> Todas as defesas precisam de **energia suficiente** (≥50% do total) para
> atirar — ver `03-economia.md` §6.2.

## 6. Prédios — propriedades globais

| Propriedade | Valor |
|---|---|
| Tamanho | 2×2 células (Usina Avançada: 3×2) |
| Build radius | âncora a ≤ **2** células de prédio próprio + **gap de 1 célula livre** ao redor (ver `05-sistemas.md` §3.2) |
| Exit points | 1 lado oposto ao acesso principal |
| Rally point | definível com botão direito no prédio selecionado |
| Sell | 50% do custo, animação de 2 s |
| Repair | 0,5 crédito/HP, ativo por prédio |
| HP degrade | prédio < 30% HP → fumaça; < 15% → chamas |

## 7. Árvore de tecnologia (MVP)

```
QG
 ├── Usina ──────────────┬── Barracas ──┬── Fuzileiro
 │                       │              ├── Rocket Soldier
 │                       │              ├── Médico (aliado)
 │                       │              └── [Kennel] ── Cão (sov.)
 │                       ├── Pillbox / Torre de Chamas
 │                       └── Refinaria ──┬── Silo
 │                                        ├── Fábrica de Guerra ──┬── Coletor
 │                                        │                      ├── Tanque Leve (aliado)
 │                                        │                      ├── Tanque Médio (aliado)
 │                                        │                      └── Tanque Pesado (sov.)
 │                                        ├── Radar Dome ── Turret / Tesla Coil
 │                                        └── Engenheiro (Barracas)
 └── Usina Avançada
```

**Regra:** toda unidade nova exige **ao menos** um prédio além do inicial —
nunca há "tech free" no início.

---

## 8. Próximo documento
→ [`05-sistemas.md`](05-sistemas.md) — Sistemas de construção, combate e pathfinding.
