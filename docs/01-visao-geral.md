# 01 — Visão Geral & Pilares de Design

> GDD — **Protocolo 96** · RTS estilo *Command & Conquer: Red Alert*
> Documento: 01-visao-geral.md | Versão 0.2 | PT-BR

## 0. Lore — Protocolo 96

No fim da Segunda Guerra Mundial, uma descoberta geológica nas montanhas dos
Cárpatos e na Europa Oriental mudou tudo: o **Ígneo**, um mineral cristalino de
alta densidade energética. Sem a corrida nuclear, o mundo entrou na **Era da
Eletro-Metalurgia** — e a Europa foi dividida ao meio não por ideologia, mas
pelas veias de minério.

- **Coalizão Ocidental (Aliados):** precisão, mobilidade e engenharia modular —
  bases eficientes, unidades rápidas, flanqueamento e corte de linhas.
- **Pacto Oriental (Soviéticos):** força bruta e as pesquisas confiscadas de
  Nikola Tesla — máquinas pesadas e lentas, movidas a descargas de altíssima
  voltagem.

Em 1956, após sabotagens em usinas na fronteira alemã, ambos os lados assinaram
em segredo o **Protocolo 96** (referência à 96ª linha de defesa continental):
guerra total resolvida por incursões rápidas de blindados e infantaria — nunca
por bombas atômicas, que destruiriam os preciosos campos de Ígneo.

> *"1956. Não existem bombas atômicas. O mundo não queima em fogo nuclear —
> ele ferve em alta voltagem. Colete o Ígneo, proteja suas usinas e esmague o
> comando inimigo."*

## 1. Pitch

**"Energia, minério e a pressão do relógio."**
Um RTS 2D top-down de ritmo alto em que dois jogadores — Aliados e Soviéticos —
disputam o controle de campos de minério numa Europa alternativa. A base é
construída célula a célula ao redor do Quartel-General, a economia depende de
caminhões coletores expostos no mapa, e cada usina destruída desliga defesas e
engarra a produção. Vitória pela destruição total da base inimiga.

## 2. Referência

| Item | Valor |
|---|---|
| Jogo de referência | *Command & Conquer: Red Alert* (Westwood, 1996) |
| Gênero | Real-time strategy (RTS) 2D top-down |
| Perspectiva | Vista superior, grid de células, câmera livre |
| Modo do MVP | Skirmish 1v1 vs IA |
| Plataforma alvo | Desktop (Windows/Linux/macOS) via Godot 4.7 |
| Público | Fãs de RTS clássico, jogadores que querem partidas de 15–25 min |
| Idioma | Interface e GDD em PT-BR |

## 3. O que copiamos fielmente do Red Alert

A pesquisa (ver `findings.md`) mostrou que a identidade do Red Alert não está
nos gráficos, mas em **seis pilares**. Todos entram no MVP:

### Pilar 1 — Economia de campo disputado
O dinheiro não vem do céu: vem de **células de minério** no mapa, colhidas por
**caminhões coletores** que precisam voltar à refinaria. Minério regenera o
campo; gems (raras) valem muito mais e **não** regeneram. Isso força o jogador
a sair da base e a disputar terreno — "controle de mapa" é a mecânica central.

### Pilar 2 — Energia como alavanca de vulnerabilidade
Toda construção consome energia. Sem energia suficiente:
- produção **muito mais lenta**;
- radar e defesas **desligam**;
- prédios começam a **tomar dano**.
Consequência: usinas são o alvo nº1 e um ataque bem-sucedido a energia derruba
a capacidade de resposta do oponente inteiro.

### Pilar 3 — Fila única de construção + build radius
Apenas **um prédio por vez**, e só se coloca **a ≤1 célula de um prédio próprio**.
Isso torna cada decisão de placement significativa, impede "proxy" e faz a
posição da base virar parte da estratégia (defesas na frente, economia atrás).

### Pilar 4 — Simetria assimétrica (não balanceamento espelho)
Aliados e Soviéticos cumprem os **mesmos papéis** mas com **valores diferentes**:

| Papel | Aliados | Soviéticos |
|---|---|---|
| Infantaria barata | Fuzileiro (rápido, preciso) | Fuzileiro (AK, mais dano) |
| Anti-tanque infantaria | Rocket Soldier | Rocket Soldier (RPG) |
| Caçador de infantaria | Medic (cura) | Cão de ataque (1 golpe) |
| Engenheiro | Captura/Repara | Captura/Repara |
| Tanque principal | Tanque Médio (barato, versátil) | Tanque Pesado (lento, bruto) |
| Tanque de apoio | Tanque Leve (rápido, flanqueio) | — (Soviéticos investem em pesados) |
| Defesa anti-infantaria | Pillbox (barata) | Torre de Chamas (dano em área) |
| Defesa anti-veículo | Turret | Tesla Coil (cara, muita energia) |

Regra de design: **nada é espelhado**. Cada unidade tem um análogo com
trade-off claro (custo vs poder, velocidade vs armadura).

### Pilar 5 — Ritmo alto e "tank rush"
Minério de alta renda + produção acelerada por prédios duplicados favorecem
agressão cedo. O jogo deve punir passividade: quem não expande, fica sem renda.

### Pilar 6 — Controles C&C (familiaridade)
Seleção por banda, grupos com teclas numéricas, ordem com clique esquerdo,
cancelamento com clique direito, rolagem por borda da tela, 'S' para parar.
Qualquer jogador de C&C se sente em casa em 10 segundos.

## 4. Pilares de produção (como vamos construir)

1. **Dados, não código**: stats de unidades/prédios vivem em `Resource` (.tres)
   editáveis no inspector — balanceamento sem tocar em script.
2. **Grid primeiro**: todo o mundo usa um grid de células (16×16 px) para
   pathfinding, placement e line-of-sight. Evita bugs de float.
3. **Legível antes de bonito**: silhuetas distintas por facção; azul = Aliados,
   vermelho = Soviéticos, sempre.
4. **Feedback em tudo**: cada ação tem resposta visual/sonora (seleção, dano,
   construção pronta, sem energia, falta de créditos).
5. **IA desde o dia 1**: toda feature nova é testada contra a IA, não em
   "modo vazio".

## 5. Escopo do MVP

### Dentro do MVP
- Skirmish 1v1 em 1 mapa (2 jogadores, 2 campos de minério + gems por lado).
- 2 facções jogáveis: **8 unidades** e **7 estruturas**.
- Economia completa: minério, gems, coletor, refinaria, silos, créditos.
- Energia com déficit (lentidão + desligamento de defesas/radar).
- Construção: fila única, build radius, ghost de placement, sell/repair.
- Combate com sistema de armaduras e contra-ataques.
- IA com build order, expansão e reação a ataques.
- Interface estilo C&C: sidebar, barra de energia, minimapa, painel de seleção.
- Condições de vitória/derrota.

### Fora do MVP (lista de conteúdo futuro — "Fase 2")
- Guerra naval (Destroyer, Cruiser, Submarino, Naval Yard).
- Unidades aéreas (Apache, Yak, MiG, helipad/airfield).
- Campanha single-player com briefing e cutscenes.
- Superarmas: Cronosfera e Vela de Ferro (Chronosphere / Iron Curtain).
- Fog of war completo (com visão de área) — *parcial no MVP*.
- Multiplayer, editor de mapas, unit veterancy, modding.

## 6. Métricas de sucesso do MVP

| Métrica | Alvo |
|---|---|
| Partida 1v1 vs IA | 12–25 min |
| Tempo até o 1º tanque | ~3–4 min |
| Income mínimo sustentado | ~2 coletoras ativas por jogador |
| Derrota por falta de energia | deve ser possível e legível |
| Jogador novo vence IA fácil | em ≤ 3 tentativas |

## 7. Próximo documento
→ [`02-faccoes.md`](02-faccoes.md) — Identidade e unit roster das facções.
