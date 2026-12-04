extends RefCounted
class_name Missions
## Campanhas da campanha — Protocolo 96 (Fase 2, M16).
##
## Estrutura estilo Red Alert: DUAS campanhas (Coalizão Ocidental e Pacto
## Oriental) com listas próprias de missões e progresso independente.
## Cada missão é dado puro (seed, recursos, inimigo, objetivos, textos);
## o MissionController avalia e o main.gd monta o mundo.
##
## Meta de conteúdo: 14 + 14 missões (Red Alert). O lote inicial é
## Aliados 1–6 e Soviéticos 1 — novas missões entram como entradas novas.

const SAVE_PATH := "user://campaign.cfg"


static func campaigns() -> Array:
	return [
		# =====================================================================
		# COALIZÃO OCIDENTAL (Aliados) — 6 de 14 no lote inicial
		# =====================================================================
		{
			"id": "allied",
			"title": "Coalizão Ocidental",
			"faction": "allied",
			"accent": "#3D7BD6",
			"subtitle": "Precisão, mobilidade e engenharia modular",
			"missions": [
				# ---------------------------------------------------------- 1
				{
					"id": "a1",
					"title": "Veias dos Cárpatos",
					"seed": 1001,
					"credits": 2000,
					"enemy": {"kind": "outpost"},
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
nossa rede não passa do inverno.

Destrua o Quartel-General do posto. Não perca a refinaria: ela é o seu único
elo com a capital.""",
					"debrief_victory": """A veia está aberta. O posto caiu e o Ígneo dos
Cárpatos é nosso — a Era da Eletro-Metalurgia começa por aqui.""",
					"debrief_defeat": """O posto resistiu e a nossa refinaria caiu com ela.
Recue e reagrupe: o Ígneo pode esperar, mas a rede não.""",
				},
				# ---------------------------------------------------------- 2
				{
					"id": "a2",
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
refinaria alimenta o radar de toda a região.

Segure a posição: cinco ondas de blindados vêm do leste. Se a refinaria cair,
a defesa cega e a base cai com ela.""",
					"debrief_victory": """Reforços na posição. A rede continua no ar por
causa de você — e o inimigo já recalcula a próxima investida.""",
					"debrief_defeat": """Sem refinaria, sem radar. A rede apagou no setor
inteiro — e a última nóra de defesa foi a sua base.""",
				},
				# ---------------------------------------------------------- 3
				{
					"id": "a3",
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
sai do papel.

O comando é duro: dificuldade máxima, sem margem para erro. Derrube o QG — e,
se conseguir, apague o Radar junto.""",
					"debrief_victory": """A Linha 96 foi rompida. Os telemetros estão
mudos e o Protocolo 96 perdeu o seu olho no leste.""",
					"debrief_defeat": """O golpe falhou e o comando inimigo mantém a
linha. O Protocolo 96 continua ativo — por enquanto.""",
				},
				# ---------------------------------------------------------- 4
				{
					"id": "a4",
					"title": "Operação Sombra",
					"seed": 1004,
					"credits": 2200,
					"enemy": {"kind": "outpost"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Limpe o posto: derrube o QG",
						"primary": true},
						{"kind": "destroy", "who": 1, "building": "radar",
						"text": "Secundária: destrua o Radar Dome",
						"primary": false},
						{"kind": "destroy", "who": 1, "building": "silo",
						"text": "Secundária: destrua o Silo de minério",
						"primary": false},
					],
					"briefing": """Madrugada. Um convoio do Pacto abastece um posto de
retransmissão escondido entre as árvores — radar, silo e QG, tudo num só
lugar. A inteligência diz que não há guarnição de blindados, só vigilância.

Entre, desmonte o posto por completo e saia antes que o sol nasça. Limpar o
radar e o silo enfraquece a rede inimiga na região inteira.""",
					"debrief_victory": """Posto neutralizado antes do amanhecer. O
convoio nem chegou — e o silo vazio não vai abastecer ninguém.""",
					"debrief_defeat": """A guarnição acordou antes de você. O posto
segue no ar e a operação vira apenas mais um relatório perdido.""",
				},
				# ---------------------------------------------------------- 5
				{
					"id": "a5",
					"title": "Noite de Voltagem",
					"seed": 1005,
					"credits": 1500,
					"enemy": {"kind": "waves", "count": 7},
					"objectives": [
						{"kind": "survive_waves", "count": 7,
						"text": "Sobreviva a 7 ondas (a maior investida até agora)",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "O QG não pode cair", "primary": true},
					],
					"briefing": """03:17. Todas as luzes do setor piscaram ao mesmo tempo —
é assim que o Pacto anuncia o ataque. Sete ondas vêm do leste, sem intervalo
para respirar, e o QG é o alvo óbvio: sem ele, não há mais ordens para dar.

A usina aguenta. Você aguenta. Segure até o sol nascer.""",
					"debrief_victory": """A madrugada passou. Sete ondas, um QG de pé e
um inimigo que já não sabe mais por onde começar.""",
					"debrief_defeat": """O QG caiu no escuro e o setor inteiro apagou.
A madrugada chegou — para eles.""",
				},
				# ---------------------------------------------------------- 6
				{
					"id": "a6",
					"title": "Martelo e Bigorna",
					"seed": 1006,
					"credits": 2500,
					"enemy": {"kind": "ai", "difficulty": "normal"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Destrua o Quartel-General inimigo",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "refinery",
						"text": "Sua refinaria precisa sobreviver à investida",
						"primary": true},
						{"kind": "destroy", "who": 1, "building": "warfactory",
						"text": "Secundária: neutralize a Fábrica de Guerra",
						"primary": false},
					],
					"briefing": """Clássico de manobra: o martelo vem do sul, a bigorna
espera no norte. O inimigo tem economia montada e vai produzir blindados —
se você travar a produção dele, o martelo bate sozinho.

Proteja a refinaria: é ela que paga a lâmina. E, se der tempo, leve a Fábrica
de Guerra junto.""",
					"debrief_victory": """Bigorna firme, martelo certeiro. A produção
inimiga parou — e a nossa refinaria nem sentiu o tremor.""",
					"debrief_defeat": """A bigorna quebrou antes do martelo chegar. Sem
refinaria, sem lâmina — e sem próxima tentativa nesta frente.""",
				},
			],
		},
		# =====================================================================
		# PACTO ORIENTAL (Soviéticos) — 1 de 14 no lote inicial
		# =====================================================================
		{
			"id": "soviet",
			"title": "Pacto Oriental",
			"faction": "soviet",
			"accent": "#C63A32",
			"subtitle": "Força bruta, máquinas pesadas e as bobinas de Tesla",
			"missions": [
				# ---------------------------------------------------------- 1
				{
					"id": "s1",
					"title": "Ofensiva Congelada",
					"seed": 2001,
					"credits": 2000,
					"enemy": {"kind": "outpost"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Destrua o posto avançado da Coalizão",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "Seu QG atravessa o inverno — e você também",
						"primary": false},
						{"kind": "destroy", "who": 1, "building": "barracks",
						"text": "Secundária: neutralize o Quartel inimigo",
						"primary": false},
					],
					"briefing": """Inverno de 1947. A Coalizão ergueu um posto sobre a
veia que atravessa a nossa fronteira e acha que o gelo esconde as máquinas.

Não esconde. Avance com os Tanques Pesados, dê fim ao Quartel-General deles
e deixe claro quem opera esta terra. Se o nosso QG cair, o inverno vencera.""",
					"debrief_victory": """O posto da Coalizão virou ruína congelada. A
veia é nossa — e as bobinas já cantam de novo.""",
					"debrief_defeat": """O gelo engoliu a ofensiva. O posto segue de pé,
e o comando quer explicações — na próxima, mais peso, menos pressa.""",
				},
			],
		},
	]


static func campaign(id: String) -> Dictionary:
	for c in campaigns():
		if str(c["id"]) == id:
			return c
	return campaigns()[0]


static func missions(id: String) -> Array:
	return campaign(id)["missions"]


static func at(camp_id: String, index: int) -> Dictionary:
	var ms := missions(camp_id)
	if index < 0 or index >= ms.size():
		return ms[0]
	return ms[index]


static func count(camp_id: String) -> int:
	return missions(camp_id).size()


## Progresso salvo por campanha: maior missão concluída (−1 = nenhuma).
## Chave legada "done" (ciclo anterior) vale como progresso das Aliadas.
static func progress(camp_id: String) -> int:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return -1
	var key := "done_" + camp_id
	if cf.has_section_key("campaign", key):
		return int(cf.get_value("campaign", key))
	if camp_id == "allied" and cf.has_section_key("campaign", "done"):
		return int(cf.get_value("campaign", "done"))
	return -1


static func set_progress(camp_id: String, done: int) -> void:
	var cf := ConfigFile.new()
	cf.load(SAVE_PATH)   # preserva o resto
	cf.set_value("campaign", "done_" + camp_id, done)
	cf.save(SAVE_PATH)


static func is_unlocked(camp_id: String, index: int) -> bool:
	return index <= progress(camp_id) + 1
