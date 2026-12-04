extends RefCounted
class_name Missions
## Tabela da campanha — Protocolo 96 (Fase 2, M15).
##
## Cada missão é dado puro: seed do mapa, recursos iniciais, tipo de inimigo,
## objetivos (primários/secundários) e textos de briefing/debriefing.
## O MissionController avalia os objetivos; o mundo/IAs são montados pelo
## main.gd a partir destes dados.

const SAVE_PATH := "user://campaign.cfg"


static func all() -> Array:
	return [
		# -----------------------------------------------------------------
		{
			"id": "m1",
			"title": "Veias dos Cárpatos",
			"seed": 1001,
			"credits": 2000,
			"enemy": {"kind": "outpost"},   # base estática, sem IA macro
			"objectives": [
				{"kind": "destroy", "who": 1, "building": "conyard",
				"text": "Destrua o Quartel-General do posto inimigo",
				"primary": true},
				{"kind": "protect", "who": 0, "building": "refinery",
				"text": "Proteja sua Refinaria", "primary": false},
			],
			"briefing": """1946. O mundo achava que a guerra tinha acabado quando
geólogos encontraram o Ígneo nas montanhas dos Cárpatos. O Pacto Oriental já
movimenta um posto avançado sobre a veia mais rica do continente — e sem ela,
nossa rede não passa do inverno.\n\nDestrua o Quartel-General do posto. Não
perca a refinaria: ela é o seu único elo com a capital.""",
			"debrief_victory": """A veia está aberta. O posto caiu e o Ígneo dos
Cárpatos é nosso — a Era da Eletro-Metalurgia começa por aqui.""",
			"debrief_defeat": """O posto resistiu e a nossa refinaria caiu com ela.
Recue e reagrupe: o Ígneo pode esperar, mas a rede não.""",
		},
		# -----------------------------------------------------------------
		{
			"id": "m2",
			"title": "Rede em Chamas",
			"seed": 1002,
			"credits": 1500,
			"enemy": {"kind": "waves", "count": 5},
			"objectives": [
				{"kind": "survive_waves", "count": 5,
				"text": "Sobreviva a 5 ondas até reforços chegarem",
				"primary": true},
				{"kind": "protect", "who": 0, "building": "refinery",
				"text": "A refinaria não pode cair (energia da base)",
				"primary": true},
			],
			"briefing": """1956. A linha de fronteira está em chamas. Enquanto os
reforços atravessam o rio, sua base é o último nó da rede ainda no ar — e a
refinaria alimenta o radar de toda a região.\n\nSegure a posição: cinco ondas
de blindados vêm do leste. Se a refinaria cair, a defesa cega e a base cai
com ela.""",
			"debrief_victory": """Reforços na posição. A rede continua no ar por
causa de você — e o inimigo já recalcula a próxima investida.""",
			"debrief_defeat": """Sem refinaria, sem radar. A rede apagou no setor
inteiro — e a última nóra de defesa foi a sua base.""",
		},
		# -----------------------------------------------------------------
		{
			"id": "m3",
			"title": "Golpe na Linha 96",
			"seed": 1003,
			"credits": 2500,
			"enemy": {"kind": "ai", "difficulty": "hard"},
			"objectives": [
				{"kind": "destroy", "who": 1, "building": "conyard",
				"text": "Derrube o Quartel-General inimigo",
				"primary": true},
				{"kind": "destroy", "who": 1, "building": "radar",
				"text": "Secundária: destrua o Radar Dome inimigo",
				"primary": false},
				{"kind": "protect", "who": 0, "building": "conyard",
				"text": "Seu QG não pode cair", "primary": false},
			],
			"briefing": """1956. Esta é a 96ª linha de defesa — o coração do
Protocolo. Atrás do QG inimigo ficam os telemetros que coordenam toda a
defesa do Pacto na região. Sem eles, a ofensiva do próximo inverno não
sai do papel.\n\nO comando é duro: dificuldade máxima, sem margem para erro.
Derrube o QG — e, se conseguir, apague o Radar junto.""",
			"debrief_victory": """A Linha 96 foi rompida. Os telemetros estão
mudos e o Protocolo 96 perdeu o seu olho no leste.""",
			"debrief_defeat": """O golpe falhou e o comando inimigo mantém a
linha. O Protocolo 96 continua ativo — por enquanto.""",
		},
	]


static func at(index: int) -> Dictionary:
	var ms := all()
	if index < 0 or index >= ms.size():
		return ms[0]
	return ms[index]


static func count() -> int:
	return all().size()


## Progresso salvo: maior missão concluída (−1 = nenhuma).
static func progress() -> int:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return -1
	return int(cf.get_value("campaign", "done", -1))


static func set_progress(done: int) -> void:
	var cf := ConfigFile.new()
	cf.load(SAVE_PATH)   # preserva o resto
	cf.set_value("campaign", "done", done)
	cf.save(SAVE_PATH)


static func is_unlocked(index: int) -> bool:
	return index <= progress() + 1
