# Findings — Pesquisa Red Alert (fontes online)

Fontes: Wikipedia (C&C Red Alert), Manual oficial (DOS/Win95), RA Archive
(ra.afraid.org — RULES.INI, unidades, estruturas, tech levels), StrategyWiki,
GameSpot/PC Gamer/Giant Bomb, AIandGames (IA e pathfinding), OpenRA wiki
(guia de fundamentals), Wayward Strategy (build radius), Iron Curtain design docs.

## 1. Conceito e pilares
- Lançado em 1996 pela Westwood Studios. Préquela de C&C (1995), WW2 evitada:
  Einstein apaga Hitler da linha do tempo → URSS de Stalin invade a Europa.
- RTS de ritmo alto, foco em **tank rush** e economia de minério.
- **Simetria assimétrica**: os dois lados não são cópias. Allies = mais baratos,
  rápidos, ágeis, táticos. Soviets = mais fortes, mais caros, brutais.
  ("karmic balance" — GameSpot)
- Refinamentos sobre o C&C original: combate terrestre/marítimo/aéreo completo,
  economia de alta renda, ritmo acelerado.

## 2. Economia (confirmado em manual + RA Archive)
- Recursos: **Ore** (comum, regenera o campo) e **Gems** (raros, valem muito
  mais, **não** regeneram).
- Loop: harvester (Ore Truck) coleta → retorna à **Ore Refinery** → vira créditos.
- Refinaria vem **com um Ore Truck embutido** ao ser construída.
- Armazenamento: Refinaria guarda 2000; **Ore Silo** adiciona 1500 cada.
  Excedente sem silo = perda de renda.
- Custos-chave: Power Plant 300, Refinery 2000, Barracks 300, War Factory 2000,
  Ore Silo 150, Advanced Power 500, Tech Center 1500, Radar Dome 1000.
- Build times (StrategyWiki): Power Plant 0:08, Barracks 0:08, Refinery 0:49,
  War Factory 0:49, Silo 0:04, Pillbox 0:10, Turret 0:15.

## 3. Energia (power)
- Toda construção consome energia; só usinas produzem.
- Déficit = construção **muito mais lenta**, radar desligado, defesas (Tesla
  Coils, turrets) desligadas, prédios levam dano com o tempo.
- Barra de energia na sidebar: verde = ok, laranja/vermelho = déficit.
- Usinas são o alvo nº1 de ataque — destruir energia desorganiza a base.

## 4. Construção
- **Build radius**: só place em célula a ≤1 quadrado de prédio próprio
  (não pode construir sobre paredes/prédios inimigos).
- Grid branco = lugar válido; bloqueado por unidades/terreno/prédios.
- **Fila única (single-threading)**: apenas um prédio por vez. Torna cada
  placement significativo; perder o ConYard atrasa o build order inteiro.
  (Wayward Strategy)
- Prédios de defesa têm fila própria (offset), compensando a fila única.
- **Prédios duplicados aceleram produção**: mais Barracks/WF = produção mais
  rápida (máx 7 barracks, 4 war factories no OpenRA).
- MCV deployada = Construction Yard; mover/deslocar MCV pausa construção.
- **Sell** = 50% de reembolso; **Repair** custa créditos por HP.
- Prédios possuem **exit points** e **rally point**; conseqüência tática.

## 5. Interface / controles (manual oficial)
- Mouse esquerdo: confirmar ordem / selecionar. Direito: cancelar/pausar.
- Rolar câmera pela **borda da tela**; setas também.
- Band-box para seleção múltipla; grupos com teclas numéricas (Ctrl+1..9).
- Sidebar sempre aberta (Win95): coluna de construção + coluna de unidades,
  barra de energia à esquerda, indicador de créditos, botão de repair/sell,
  botão de mapa/radar (só com Radar Dome).
- Cursores de alvo mudam conforme o alvo (ataque/movimento).
- 'S' = parar unidade.

## 6. Unidades — tabela de referência (RULES.INI)
### Aliados
| Unidade | Custo | Armadura | Observação |
|---|---|---|---|
| Rifle Infantry | 100 | none | M-16, básico |
| Rocket Soldier | 300 | none | anti-tanque/anti-aéreo |
| Medic | 800 | none | cura infantaria |
| Spy | 500 | none | revela info, requer Radar |
| Engineer | 500 | none | captura/repara prédios |
| Tanya | 1200 | none | commando, C4 |
| Light Tank | 700 | medium | rápido, 75mm |
| Medium Tank | 800 | heavy | principal, 90mm |
| Destroyer / Cruiser | naval | | naval, forte |
| Apache (helipad) | — | | único anti-tanque aéreo |

### Soviéticos
| Unidade | Custo | Armadura | Observação |
|---|---|---|---|
| Rifle Infantry | 100 | none | AK-47 |
| Grenadier | 160 | none | granadas, morre em fogo |
| Attack Dog | 200 | none | mata infantaria em 1 hit, revela spies |
| Rocket Soldier (RPG) | 300 | none | anti-tanque |
| Engineer | 500 | none | captura/repara |
| Heavy Tank | 950 | heavy | principal |
| V2 Rocket | — | light | longo alcance, frágil |
| Yak / MiG (airfield) | 800/1200 | light | aéreo |
| Tesla Trooper | — | | inspira Tesla |

## 7. Estruturas — referência
| Estrutura | Custo | Energia | HP | Préreq |
|---|---|---|---|---|
| Construction Yard | 2500 | 0 | 1000 | MCV |
| Power Plant | 300 | +100 | 400 | ConYard |
| Advanced Power | 500 | +200 | 700 | Power Plant |
| Ore Refinery | 2000 | −30 | 900 | Power Plant |
| Ore Silo | 150 | −10 | 300 | Refinery |
| Barracks | 300 | −20 | 800 | Power Plant |
| Kennel (sov.) | 200 | −10 | — | Barracks |
| War Factory | 2000 | −30 | 1000 | Refinery |
| Radar Dome | 1000 | −40 | 1000 | Refinery |
| Tech Center | 1500 | −100 | 600 | WF + Radar |
| Pillbox (aliado) | 400 | −15 | 400 | Barracks |
| Turret (aliado) | 600 | −40 | 400 | Barracks |
| Flame Turret (sov.) | 600 | −20 | 400 | Barracks |
| Tesla Coil (sov.) | — | −75 | 400 | Radar |
| Gap Generator | 500 | −60 | 500 | Tech Center |
| Chronosphere | 2800 | −200 | 1000 | superarma Aliada |
| Missile Silo | 2500 | −100 | 400 | superarma Soviética |
| Iron Curtain | — | — | | superarma Soviética |
| Walls: Sandbag 25 / Concrete 100 | | | | |

## 8. Defesas (balanceamento de counter)
- Pillbox: forte vs infantaria, fraca vs veículos. Barata, pouca energia.
- Turret: forte vs veículos, médio alcance. Custa −40 energia.
- Tesla Coil: muito forte, caro, exige muita energia (vira alvo).
- AA Gun: só anti-aéreo.
- Allies têm medics + minelayers; Soviets têm cães + números.

## 9. IA / pathfinding (AIandGames)
- C++ original; arquitetura de "missions" por unidade (Move, Attack, QMOVE...).
- Pathfinding notoriamente imperfeito — unidades reconhecem obstáculos mas
  tropeçam; problema clássico de desempenho com frotas grandes.
- IA macro: mantém construindo enquanto o ConYard estiver vivo.
- Para o MVP: A* em grid + steering de separação resolve bem.

## 10. Sistema de missões de campanha
- ~15 missões por facção, split routes (mesmo objetivo, mapa diferente).
- Objetivos variados: escort, resgate, sabotagem, captura de base com engineer.
- Cutscenes FMV entre missões (fora do escopo do MVP).

## 11. Escopo do MVP (decisão técnica)
**Dentro**: 1 mapa 1v1, 2 facções jogáveis, 8 unidades, ~7 prédios,
minério+gems, energia, build radius, fila única, fog of war (fase 2),
IA com build order, vitória/derrota.
**Fora**: naval, aéreo, campanha/FMW, superarmas, multiplayer, editor de mapas.
