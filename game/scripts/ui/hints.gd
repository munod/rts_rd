extends RefCounted
class_name OnboardingHints
## Onboarding em ~60 s na primeira partida (ciclo Protocolo 96 — M9).
##
## Cinco dicas contextuais no topo da tela, cada uma terminando quando o
## jogador FAZ a ação (ou após 10 s — fallback para não travar quem já sabe).
## A sequência é salva em `user://onboarding.cfg` e não repete; com
## `RTS_HINTS=1` o tutorial zera e força a execução (testes/capturas).
##
## A hud chama `tick(delta)` por frame e `event(...)` nos ganchos:
## "select" (seleção), "atkmove" (tecla A), "build" (botão da sidebar),
## "unit" (unidade pronta).

const MAX_SECONDS := 10.0
const STEPS := [
	{"id": "select", "done": "select",
		"text": "Arraste a banda para SELECIONAR suas tropas — botão direito move"},
	{"id": "attack", "done": "atkmove",
		"text": "Para ATACAR: tecla A + clique no destino (attack-move)"},
	{"id": "build", "done": "build",
		"text": "Sidebar à direita: construa Prédios perto do QG (Usina → Refinaria → Quartel)"},
	{"id": "produce", "done": "unit",
		"text": "Produza tropas nos prédios de produção — o progresso aparece no botão"},
	{"id": "objective", "done": "",
		"text": "OBJETIVO: destruir o Quartel-General inimigo — H centraliza no seu QG"},
]

var _step := -1      # -1 = off/encerrado
var _timer := 0.0
var _done := false
var _label: Label = null
var _enabled := false


func setup(label: Label) -> void:
	_label = label
	var forced := OS.get_environment("RTS_HINTS") == "1"
	if not forced and DisplayServer.get_name() == "headless":
		return   # testes headless não passam pelo tutorial
	if not forced:
		var cf := ConfigFile.new()
		if cf.load("user://onboarding.cfg") == OK \
				and bool(cf.get_value("onboarding", "done", false)):
			return   # já viu
	_enabled = true
	_advance()


func tick(delta: float) -> void:
	if not _enabled or _step < 0:
		return
	_timer -= delta
	if _timer <= 0.0:
		# timeout: quem já sabe o atalho não fica esperando o evento
		event("timeout")


## Chamado pela hud quando o jogador executa uma ação tutorial.
func event(kind: String) -> void:
	if not _enabled or _step < 0:
		return
	var want: String = STEPS[_step]["done"]
	if kind == want or kind == "timeout":
		_advance()


func _advance() -> void:
	_step += 1
	_timer = MAX_SECONDS
	if _step >= STEPS.size():
		_finish()
		return
	_label.text = "DICA %d/%d — %s" % [_step + 1, STEPS.size(), STEPS[_step]["text"]]
	_label.visible = true


func _finish() -> void:
	_step = -1
	_enabled = false
	if _label != null:
		_label.visible = false
	var cf := ConfigFile.new()
	cf.set_value("onboarding", "done", true)
	cf.save("user://onboarding.cfg")
	print("[HINTS] tutorial concluído e registrado")


## Evento externo (game over) — encerra sem gravar repetição indevida.
func abort() -> void:
	if _label != null:
		_label.visible = false
	_step = -1
