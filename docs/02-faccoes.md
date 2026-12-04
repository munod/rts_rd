# 02 — Facções

> GDD — **Protocolo 96** · RTS estilo *Command & Conquer: Red Alert*
> Documento: 02-faccoes.md | Versão 0.2 | PT-BR

**Nomes na lore:** os Aliados são a **Coalizão Ocidental**; os Soviéticos são o
**Pacto Oriental**. "Aliados/Soviéticos" permanece como atalho interno de
código e de balanceamento.

## 1. Princípio de design: "o mesmo papel, valores diferentes"

Como no original, **nenhuma unidade é uma cópia da outra**. Cada facção cobre
os mesmos papéis táticos, mas com trade-offs opostos:

| Dimensão | Aliados | Soviéticos |
|---|---|---|
| Custo | menor | maior |
| Velocidade | maior | menor |
| Armadura | menor | maior |
| Alcance/utilidade | alto | dano bruto alto |
| Defesa | barata, autossuficiente em energia | poderosa, faminta por energia |
| Estilo | micro, flanqueamento, suporte | macro, investida, números |

**Regra de balanceamento:** se um lado ganha em uma coluna, deve perder em
outra. Nenhum lado pode ser dominante em todas as colunas.

---

## 2. Aliados — "Precisão e manobra"

> *"Use inteligência e táticas, ou perderá para a força bruta soviética."*
> — manual de campo Aliado (Red Alert Handbook)

### Identidade
- Cores: **azul** (unidade), **ciano** (seleção), bandeira listrada.
- Formas: veículos baixos e angulares, torretas finas, silhueta "limpa".
- Tática: escolher a luta, usar velocidade e custo-benefício; nunca disputar
  confronto frontal prolongado contra blindados pesados.

### Unit roster (MVP)

| Papel | Unidade | Custo | Veloc. | Armadura | Nota |
|---|---|---|---|---|---|
| Infantaria base | **Fuzileiro Aliado** | 100 | 4 | Nenhuma | rifle, barato, ótimo em número |
| Anti-tanque | **Rocket Soldier** | 300 | 3 | Nenhuma | míssil, também serve de AA |
| Suporte | **Médico** | 800 | 3 | Nenhuma | cura infantaria aliada sem custo |
| Engenheiro | **Engenheiro** | 500 | 4 | Nenhuma | captura prédio inimigo / repara |
| Veículo leve | **Tanque Leve** | 700 | 9 | Leve | rápido, flanqueia, fraco em frontal |
| Veículo principal | **Tanque Médio** | 800 | 8 | Pesado | versátil, o cavalo de batalha |

### Estruturas exclusivas
| Estrutura | Custo | Energia | Função |
|---|---|---|---|
| **Pillbox** | 400 | −15 | dano rápido vs infantaria, blindagem leve |
| **Turret** | 600 | −40 | canhão vs veículos, alcance médio |
| **Radar Dome** | 1000 | −40 | libera minimapa e unidades avançadas |

### Fortalezas
- Mais barato para produzir → mais unidades por minuto.
- Médico mantém infantaria viva → infantaria escala bem.
- Defesas consomem **pouca energia** → base resiliente a sabotagem.
- Tanque Leve permite interceptar coletores inimigos cedo.

### Fraquezas
- Tanque Médio perde 1v1 contra o Tanque Pesado Soviético.
- Sem defesa barata e poderosa vs blindados — exige micro.
- Perde a troca de atrito prolongada; precisa ganhar por eficiência.

---

## 3. Soviéticos — "Força bruta"

> *"A União Soviética vence por números, blindagem e terror."*
> — doutrina de campo soviética

### Identidade
- Cores: **vermelho** (unidade), **laranja** (seleção), estrela.
- Formas: cascos grossos, torretas largas, silhueta "pesada".
- Tática: acumular blindados e empurrar; quebrar a base com peso de fogo,
  aceitando perdas maiores.

### Unit roster (MVP)

| Papel | Unidade | Custo | Veloc. | Armadura | Nota |
|---|---|---|---|---|---|
| Infantaria base | **Fuzileiro Soviético** | 100 | 4 | Nenhuma | AK, dano um pouco maior |
| Anti-tanque | **Rocket Soldier** | 300 | 3 | Nenhuma | RPG, mesmo papel do Aliado |
| Caçador | **Cão de Ataque** | 200 | 6 | Nenhuma | 1 golpe mata infantaria; revela espiões |
| Engenheiro | **Engenheiro** | 500 | 4 | Nenhuma | captura / repara |
| Veículo principal | **Tanque Pesado** | 950 | 6 | Pesado | o tanque mais forte do MVP |

### Estruturas exclusivas
| Estrutura | Custo | Energia | Função |
|---|---|---|---|
| **Torre de Chamas** | 600 | −20 | dano em área vs infantaria, alcance curto |
| **Tesla Coil** | 1200 | −75 | alto dano vs tudo, exige energia estável |
| **Kennel** | 200 | −10 | treina cães de ataque (fila própria) |

### Fortalezas
- Tanque Pesado vence 1v1 contra qualquer blindado Aliado.
- Tesla Coil é a defesa mais poderosa do jogo → segura avanço frontal.
- Cão de Ataque anula infantaria barata e revela espiões.

### Fraquezas
- Caro: menos unidades por minuto; cada perda doe.
- Lento → difícil de resgatar um coletor pego em campo aberto.
- Defesas **famintas por energia**: perder a usina desliga a Tesla Coil.

---

## 4. Matrix de contra-ataques (design de balanceamento)

| Atacante | Vence contra | Perde contra |
|---|---|---|
| Fuzileiro (ambos) | coletor desprotegido, defesa destruída | Pillbox, Torre de Chamas, veículo |
| Rocket Soldier | Tanque Pesado, Tanque Médio, defesa estática | Fuzileiro, cão de ataque |
| Médico | (suporte — não ataca) | qualquer atacante |
| Cão de Ataque | toda infantaria (1 golpe) | qualquer veículo, Pillbox |
| Tanque Leve | Rocket Soldier, coletor, Pillbox | Tanque Médio, Tanque Pesado, Turret |
| Tanque Médio | Tanque Leve, Pillbox, infantaria | Tanque Pesado, Tesla Coil |
| Tanque Pesado | Tanque Médio, Tanque Leve, Turret | Tesla Coil (longo alcance), múltiplos Rockets |
| Pillbox | infantaria | veículos |
| Turret | veículos | infantaria em número, rockets |
| Tesla Coil | tudo em terra (alcance longo) | exige energia; prioridade de alvo |

**Regra de "três respostas"**: cada unidade precisa de exatamente 2–3
contra-respostas viáveis, e a defesa mais forte (Tesla) deve ter contra-resposta
clara (múltiplos Rocket Soldiers + atenção à energia).

---

## 5. Nomes e apresentação

| | Aliados | Soviéticos |
|---|---|---|
| Nome de exibição | **Forças Aliadas** | **Exército Soviético** |
| Cor primária | `#3D7BD6` azul | `#C63A32` vermelho |
| Cor de seleção | ciano `#5FE8FF` | laranja `#FFC24D` |
| Cor de minimapa | azul | vermelho |
| Trilha sonora | rock alternativo / synth | industrial, percussivo, "Hell March" |

---

## 6. Próximo documento
→ [`03-economia.md`](03-economia.md) — Minério, gems, coletor, armazenamento e energia.
