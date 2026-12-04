# 03 — Economia & Energia

> GDD — **Protocolo 96** · RTS estilo *Command & Conquer: Red Alert*
> Documento: 03-economia.md | Versão 0.2 | PT-BR

**Nome na lore:** o minério do jogo é o **Ígneo** — o cristal de altíssima
densidade energética descoberto nos Cárpatos. "Minério" aparece nos docs como
termo genérico de campo; a UI e a narrativa usam **Ígneo**.

## 1. Visão geral do loop econômico

```
   ┌─────────────┐  coleta   ┌──────────┐  depósito   ┌────────────┐
   │ Célula de   │ ────────► │ Coletor  │ ──────────► │ Refinaria  │
   │ minério/gem │           │ (trator) │             │ (converte) │
   └─────────────┘           └──────────┘             └─────┬──────┘
          ▲                                                 │ créditos
          │            o campo regenera o minério           ▼
   ┌──────┴───────┐                              ┌────────────────────┐
   │  Gem (rara,  │                              │ Saldo do jogador   │
   │  não regenera│                              │ + Silos (armazenam)│
   └──────────────┘                              └────────────────────┘
```

**Pilar 1 do GDD**: o dinheiro exige presença no mapa. Nada de renda passiva
por prédio — só minério.

## 2. Recursos

### 2.1 Ígneo / Minério (Ore)
- Ocorre em **campos** (clusters de células) perto dos spawn points.
- Cada célula tem `amount` (inicial 600) e **regenera** `+2/s` até o máximo
  enquanto houver coletor atuando na região (para não favorecer AFK).
- Célula de minério **bloqueia passagem**? **Não** — unidades podem andar
  sobre ela (fiel ao original), mas o coletor é o único que coleta.
- Valor ao depositar: **25 créditos por unidade de minério**.

### 2.2 Gems
- Células **especiais**, mais brilhantes, colocadas no centro do mapa e em
  expansões perigosas.
- Valor: **50 créditos** por unidade (2× o minério).
- **Não regeneram** — disputa finita de alto valor.

### 2.3 Proporção por mapa (padrão 1v1)
| Local | Células | Tipo |
|---|---|---|
| Base do jogador A | 9 | minério |
| Base do jogador B | 9 | minério |
| Expansão norte | 6 | minério |
| Expansão sul | 6 | minério |
| Centro (zona disputada) | 4 | gems |
| **Total** | **34 células** | renda estimada ~1250/min/coletor eficiente |

## 3. Coletor (Ore Truck / Harvester)

| Atributo | Valor |
|---|---|
| Custo | 900 |
| Armazenamento | 500 de minério (100 de gems) |
| Velocidade | 6 células/s (lento, mas constante) |
| Blindagem | Pesada (tanque) — tanque absorve dano em fuga |
| Produzido por | **Refinaria** (1º grátis ao construir) ou Fábrica de Guerra |

### Máquina de estados
```
IDLE ──► BUSCANDO_CÉLULA ──► COLHENDO ──► (cheio ou célula vazia)
  ▲                                        │
  │                                        ▼
  └──── DEPOSITANDO ◄──── VOLTANDO ◄──── RETORNO
        (dock na refinaria)      (sem célula? → IDLE, avisa player)
```

Regras:
1. Escolhe a célula com maior `amount` **mais próxima** da refinaria.
2. Colhe `25/s` (minério) ou `50/s` (gems) por tick.
3. Sem refinaria → fica ocioso e mostra aviso **"Construa uma refinaria"**.
4. Sem células com `amount > 0` → espera, mostra "Campo esgotado".
5. Ao ser destruído, **perde o conteúdo** (castigo real → escoltar coletores).
6. Ordem de move do jogador sobre o coletor **sobrepõe** a IA de coleta
   temporariamente (micro de fuga).

**Nota de design:** o ataque a coletores é o ataque inicial mais eficiente —
é assim que se ganha vantagem econômica cedo. A IA deve fazê-lo, e o jogador
deve aprender a proteger.

## 4. Refinaria (Ore Refinery)

| Atributo | Valor |
|---|---|
| Custo | 2000 |
| Construção | 25 s |
| Energia | −30 |
| Armazenamento interno | 2000 de minério |
| Préréquisito | Power Plant |
| Bônus | vem **com 1 coletor** já acoplado |
| Carga | up to 2 coletores simultâneos (dock de 2 vagas) |

## 5. Armazenamento & silos

- **Capacidade total** = soma de `storage` das refinarias (2000 cada) +
  silos (1500 cada).
- Se o saldo **exceder** a capacidade, a renda excedente é **queimada**
  (fiel ao original: "excess unspent credits require storage in silos").
  → cria incentivo de construir silos antes de grandes gastos.
- **Ore Silo**: custo 150, energia −10, 1500 de capacidade, HP 300.
  Frágil: destruir silos **subtrai** o saldo do jogador (castigo real).
- Aviso na UI: "Armazenamento insuficiente" (ícone de silo piscando).

## 6. Energia (Power)

### 6.1 Balanço
```
potência_total = Σ(power_produced)  −  Σ(power_consumed)
```
| Construção | Energia |
|---|---|
| Power Plant | **+100** |
| Advanced Power Plant | **+200** |
| Refinery | −30 |
| War Factory | −30 |
| Barracks | −20 |
| Radar Dome | −40 |
| Tech Center (Fase 2) | −100 |
| Pillbox | −15 |
| Turret | −40 |
| Torre de Chamas | −20 |
| Tesla Coil | −75 |
| Silo | −10 |

### 6.2 Efeitos do déficit (proporcional ao quanto faltam)

| Déficit | Efeito |
|---|---|
| ≥ 0 | tudo normal; barra **verde** |
| 1–24% abaixo | produção −25% tempo; barra **laranja** |
| 25–49% abaixo | produção −60%; radar **desligado**; defesas **desligadas**; prédios −1 HP/s |
| ≥ 50% abaixo | produção −85%; tudo desligado; prédios −3 HP/s; barra **vermelha** |

**Design intencional:** a defesa mais cara (Tesla Coil, −75) fica inerte
exatamente quando o jogador é pressionado a destruir usinas. Um ataque bem
sucedido a energia **abre a base**.

### 6.3 Comunicação obrigatória na UI
- Barra de energia vertical na sidebar (verde → laranja → vermelho).
- Aviso sonoro "Low power" ao entrar em déficit.
- Prédios desligados ficam **sem animação e escurecidos**.
- Minimapa mostra defesas desligadas em amarelo.

### 6.4 Rotas de prioridade e sabotagem (M12)

**Rotas de energia** — quando falta energia, o jogador escolhe o que cai
primeiro (botão **E: Eq / E: Defesas / E: Prod** na barra de modo; afeta só
o jogador, a IA segue equilibrada):

| Rota | Defesas/radar ficam atés | Déficit aplicado à produção |
|---|---|---|
| Equilibrado | déficit < 50% (6.2) | ×1,00 |
| **Defesas** | déficit < **75%** | ×**1,35** (economia sofre) |
| **Produção** | déficit < **25%** | ×**0,65** (defesa cedo) |

**Sabotagem de rede** (botão **Sabotar**, sidebar): por **$750**, aplica
**blecaute de 12 s** na rede inimiga — geração inimiga = 0 (déficit 100%):
defesas inimigas desligam, produção cai a 15% e a IA **se recolhe** (não
lança ondas enquanto durar). Recarga de **60 s**. Constantes em
`Content.SABOTAGE` (`content.gd`). A voz da EVA confirma ("Sabotagem
executada").

## 7. Custos de manutenção
- **Nenhum custo por unidade** (fiel a C&C — sem "upkeep").
- Reparo custa **0,5 crédito por HP** reparado (ativo, consome tempo).
- Vender prédio devolve **50%** do custo base.

## 8. Build order de referência (usado como teste de balanceamento)

**Padrão Aliado (double refinery):**
```
Power Plant → Barracks → Refinery → War Factory → Power Plant
→ Refinery (2ª, na expansão) → Pillbox → 2ª Barracks
```
**Padrão Soviético:**
```
Power Plant → Barracks → Refinery → War Factory → Kennel
→ Power Plant → Refinery → Torre de Chamas → 2ª Barracks
```
Meta de validação (M9): essas sequências devem permitir o **1º Tanque
Pesado em ~3:30–4:00** de partida.

## 9. Próximo documento
→ [`04-unidades-estruturas.md`](04-unidades-estruturas.md) — Tabela completa de stats.
