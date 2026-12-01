# 10 — Diagnóstico: PathLog (logs de caminho e posicionamento)

> GDD — RTS estilo *Command & Conquer: Red Alert*
> Documento: 10-debug.md | Versão 0.1 | PT-BR

## 1. Para que serve

Quando uma unidade "travar" na tela, só vemos ela parada. **PathLog** registra a
sequência completa que levou até ali — ordem dada, caminho calculado, colisão,
tentativa de recaminhamento e desistência — para diagnosticar sem adivinhar.

Foi ele que encontrou os dois últimos bugs reais:

| O que o log mostrou | Bug real |
|---|---|
| `RETURN ... tentativas_esgotadas=1 alvo=(0,0)` | o coletor recaminhava usando `move_target`, que **nunca é definido para ele** — mandava a unidade para o canto do mapa (0,0) |
| `sem_progresso=1.7s path=0/102` | o 1º waypoint era o **centro da própria célula** da unidade; a separação empurrava para trás e `path_index` ficava preso em 0 |

## 2. Como usar

```bash
# jogo completo com log
RTS_PATHLOG=1 godot --path game

# simulação headless com log + telemetria
RTS_PATHLOG=1 RTS_DEBUG=1 godot --headless --path game --quit-after 30000
```

O arquivo é criado em **`game/logs/pathlog-<data>_<hora>.txt`** (um novo por
execução) e as linhas também aparecem no console com prefixo `[PATH]`.

Para um teste dirigido, combine com o roteiro manual: reproduza o travamento,
feche o jogo e me mande o arquivo.

## 3. Vocabulário dos eventos

| Evento | Significado |
|---|---|
| `ORDER_MOVE` / `ORDER_ATKMOVE` / `ORDER_ATK` | unidade recebeu uma ordem (destino/alvo) |
| `PATH_OK` | caminho calculado (`len=` nº de células, `de=` célula inicial, `para=` destino) |
| `PATH_FAIL` | **nenhum** caminho para o destino pedido |
| `PATH_ALT` | destino inalcançável → usou uma célula candidata da vizinhança |
| `PATH_DEAD` | destino inalcançável e **nenhum** candidato funcionou |
| `PATH_RETRY` | recaminhou e continuou sem rota (conta para a desistência, 3×) |
| `STALL` | rota existe mas **não há progresso** (multidão/canto de parede); conta até 8 |
| `REPATH` | tentativa de recaminhar (`n/3` ou `n/8`) |
| `GOAL_BLOCK` | célula do waypoint ficou bloqueada (prédio novo no caminho) |
| `COLLIDE` | movimento bloqueado por célula não-andável; tentou deslizar e falhou |
| `SEP_BLOCK` | separação não achou nenhuma direção livre (unidade encurralada) |
| `GIVEUP` | desistiu da ordem → `IDLE` + aviso "Não consigo chegar ao destino" |
| `EVAC` / `EVAC_FAIL` | unidade deslocada (ou não) por construção erguida em cima |
| `SUSPEITAS(n)` | varredura a cada 5 s listando unidades em comportamento estranho |

`SUSPEITAS` é o ponto de partida do diagnóstico — ele resume em uma linha o que
está errado com cada unidade:

```
#241939 ATKMOVE sem_progresso=1.5s path=100/101   → quase no fim, mas travada
#767024 ATKMOVE sem_progresso=1.6s path=0/102     → não deu o 1º passo
#783916 ATKMOVE sem_progresso=1.6s path=0/1       → destino de 1 célula
#133071 coletor tentativas=2                      → coletor não consegue voltar
```

## 4. Como interpretar (fluxo de diagnóstico)

```
SUSPEITAS diz "tentativas_esgotadas"?
 ├─ sim → GIVEUP foi emitido: qual o alvo? é alcançável? tem parede no meio?
 └─ não → "sem_progresso"
      ├─ path=0/N  → não deu o 1º passo: separação/empurrão ou célula inicial
      ├─ path=k/N  → andou e parou: atasco de multidão (STALL) ou parede
      └─ olhar depois: COLLIDE? SEP_BLOCK? PATH_FAIL?
```

Throttle: eventos repetidos da mesma unidade são agrupados (0,4 s), então o
arquivo não explode — uma simulação de 60 s gera ~20–40 KB.

## 5. Comandos úteis

```bash
# eventos mais frequentes
grep -o '\[PATH\] *[0-9]*  [A-Z_]*' <log> | awk '{print $3}' | sort | uniq -c

# só suspeitas
grep SUSPEITAS <log>

# histórico de uma unidade específica
grep '#133071' <log>
```

## 6. Estado atual (após as correções)

Medido em simulação de 60 s com `RTS_PATHLOG=1`:

| Métrica | Antes | Depois |
|---|---|---|
| `GIVEUP` (unidade desistindo) | 10 | **0** |
| `SUSPEITAS` | 3 | 1–2 (transientes de multidão) |
| `PATH_RETRY` (sem rota) | 13 | 2 |
| Unidades presas na telemetria | — | **0 em 28/28 amostras** |

O que restou (`sem_progresso=1.5s path=13/114`) é **atroso normal de multidão**
— a unidade recaminha e continua; não é travamento permanente.
