# Changelog

Todas as mudanças notáveis neste projeto são documentadas aqui.

O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/)
e o projeto adota [Semantic Versioning](https://semver.org/lang/pt-BR/).

## [Não lançado]

### Planejado

Ciclo "Protocolo 96" — ver [`docs/plano-ciclo-protocolo96.md`](docs/plano-ciclo-protocolo96.md):

- M10 Identidade Protocolo 96 (nome, intro de 1956, Ígneo)
- M8 Áudio + VFX (pipeline local: Kokoro, Stable Audio Open, síntese procedural)
- M11 QoL + juice de UI
- M12 Energia tática + blecaute
- M13 Modo Sobrevivência
- M14 Personalidade das unidades (veterania, barks, traços leves)

## [0.1.0] — 2026-12-03

Vertical slice jogável de RTS 1v1 vs IA em Godot 4.7, estilo *Command &
Conquer: Red Alert*, com pixel art top-down. GDD completo em PT-BR.

### Adicionado

- **GDD completo** (`docs/`, 10 documentos): visão geral, facções, economia,
  unidades/estruturas, sistemas, interface, IA, arte/som, roadmap e debug
- **M1–M4 — mundo e base**: mapa 128×96 com terreno assado, minério/gems,
  câmera com rolagem por borda + zoom, seleção por banda/grupos de controle,
  pathfinding A* com obstáculos e custo de terreno, formação em espiral,
  construção com sidebar estilo C&C (fila única, build radius, ghost com
  motivo de recusa, rally point)
- **M3 — economia**: coletor → refinaria → créditos, silos com queima de
  excedente, energia elétrica com déficit proporcional (produção lenta,
  defesas/radar desligam)
- **M5–M6 — combate e UI**: matriz de armaduras (infantaria/leve/peso/
  paredes), dano em área, repair/sell, captura por engenheiro, power bar,
  minimapa clicável, painel de seleção com HP, hotkeys, mensagens e tela de
  fim
- **M7 — IA**: build order em fases, expansão, ondas com formação, defesa de
  base e coletores, condição de vitória
- **M8 — arte**: sprites pixel art (10 unidades, 16 construções, terreno e
  ícones) via SpriteCook, manifesto `spritecook-assets.json`, `SpriteBank`
  com cache
- **Menu principal** com seleção de 3 dificuldades (Fácil/Normal/Difícil) e
  `RTS_DIFFICULTY=` para testes
- **Métricas de partida**: `[METRICS]` no fim da simulação (renda/min, 1º
  veículo, duração) via `RTS_DEBUG=1`
- **Ferramentas de diagnóstico**: PathLog (`RTS_PATHLOG=1`), cenários de
  reprodução (`RTS_REPRO`, `RTS_REPRO_COMBAT`), suíte de smoke (33
  verificações), análise de órbita (`tools/*.py`) e agente `video_analyst`
  (análise de vídeo de gameplay frame a frame)

### Corrigido

- **Orbitamento esporádico** de unidades (waypoint ocupado + desvio local
  excessivo) — episódios −66%, medido por A/B: `README.md` → "Orbitamento"
- **Attack-move atravessando o inimigo** (ramo morto `has_method` +
  retomada de ordem) — frames em `ATTACK` de 0,4% → 33,2%
- **Alcance das armas** ignorado (unidades colavam no alvo) — mediana de
  distância em ATK de 51 → 83 px
- Efeitos de tiro visíveis (`FxLayer` em z=12: muzzle flash, hit flash,
  traçante)
- Unidades travadas em "paredes invisíveis", construções encostadas,
  coletor travado no dock, IA atacando as próprias unidades e economia da IA
  bloqueada pela reserva do plano (renda +53%)

### Notas

- Stack: Godot 4.7.2 (mono), GDScript, sem dependências externas de build.
- Balanceamento centralizado em `game/scripts/data/content.gd`.
