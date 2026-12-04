extends RefCounted
class_name Missions
## Campanhas — Protocolo 96 (Fase 2, M15/M16).
##
## Estrutura estilo Red Alert: DUAS campanhas (Coalizão Ocidental e Pacto
## Oriental) com listas próprias e progresso independente — meta
## **14 + 14 = 28 missões**. Cada missão é dado puro (seed, recursos,
## inimigo, objetivos, textos); o MissionController avalia os objetivos:
##   destroy / protect / survive_waves / survive_time / reach

const SAVE_PATH := "user://campaign.cfg"


static func campaigns() -> Array:
	return [
		# =====================================================================
		# COALIZÃO OCIDENTAL — 14 missões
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
					"id": "a1", "title": "Veias dos Cárpatos",
					"seed": 1001, "credits": 2000,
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
					"id": "a2", "title": "Rede em Chamas",
					"seed": 1002, "credits": 1500,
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
					"id": "a3", "title": "Golpe na Linha 96",
					"seed": 1003, "credits": 2500,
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
defesa do Pacto na região.

O comando é duro: dificuldade máxima. Derrube o QG — e, se conseguir, apague
o Radar junto.""",
					"debrief_victory": """A Linha 96 foi rompida. Os telemetros estão
mudos e o Protocolo 96 perdeu o seu olho no leste.""",
					"debrief_defeat": """O golpe falhou e o comando inimigo mantém a
linha. O Protocolo 96 continua ativo — por enquanto.""",
				},
				# ---------------------------------------------------------- 4
				{
					"id": "a4", "title": "Operação Sombra",
					"seed": 1004, "credits": 2200,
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
lugar. A inteligência diz que não há guarnição de blindados.

Entre, desmonte o posto por completo e saia antes que o sol nasça.""",
					"debrief_victory": """Posto neutralizado antes do amanhecer. O
convoio nem chegou — e o silo vazio não vai abastecer ninguém.""",
					"debrief_defeat": """A guarnição acordou antes de você. O posto
segue no ar e a operação vira apenas mais um relatório perdido.""",
				},
				# ---------------------------------------------------------- 5
				{
					"id": "a5", "title": "Noite de Voltagem",
					"seed": 1005, "credits": 1500,
					"enemy": {"kind": "waves", "count": 7},
					"objectives": [
						{"kind": "survive_waves", "count": 7,
						"text": "Sobreviva a 7 ondas (a maior investida até agora)",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "O QG não pode cair", "primary": true},
					],
					"briefing": """03:17. Todas as luzes do setor piscaram ao mesmo tempo —
é assim que o Pacto anuncia o ataque. Sete ondas vêm do leste, e o QG é o
alvo óbvio: sem ele, não há mais ordens para dar.

A usina aguenta. Você aguenta. Segure até o sol nascer.""",
					"debrief_victory": """A madrugada passou. Sete ondas, um QG de pé e
um inimigo que já não sabe mais por onde começar.""",
					"debrief_defeat": """O QG caiu no escuro e o setor inteiro apagou.
A madrugada chegou — para eles.""",
				},
				# ---------------------------------------------------------- 6
				{
					"id": "a6", "title": "Martelo e Bigorna",
					"seed": 1006, "credits": 2500,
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

Proteja a refinaria: é ela que paga a lâmina.""",
					"debrief_victory": """Bigorna firme, martelo certeiro. A produção
inimiga parou — e a nossa refinaria nem sentiu o tremor.""",
					"debrief_defeat": """A bigorna quebrou antes do martelo chegar. Sem
refinaria, sem lâmina — e sem próxima tentativa nesta frente.""",
				},
				# ---------------------------------------------------------- 7
				{
					"id": "a7", "title": "Batedores na Neblina",
					"seed": 1007, "credits": 2000,
					"enemy": {"kind": "outpost"},
					"objectives": [
						{"kind": "reach", "who": 0, "x": 55, "y": 45,
						"radius": 4,
						"text": "Leve uma unidade até o posto de observação marcado",
						"primary": true},
						{"kind": "destroy", "who": 1, "building": "radar",
						"text": "Secundária: cegue o Radar do Pacto",
						"primary": false},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "Seu QG segue operacional", "primary": false},
					],
					"briefing": """A neblina cobre o vale e ninguém sabe o que tem do
outro lado. Seus batedores precisam chegar ao ponto de observação marcado
no centro do mapa e confirmar os movimentos do Pacto.

De caminho, aproveite para cegar o radar deles — menos olhos, mais neblina.""",
					"debrief_victory": """Posição confirmada. Agora sabemos por onde os
Pesados vão passar — e a neblina trabalha para nós.""",
					"debrief_defeat": """Os batedores não chegaram. Seguimos às cegas
no vale — e o Pacto, não.""",
				},
				# ---------------------------------------------------------- 8
				{
					"id": "a8", "title": "Escudo do Rio",
					"seed": 1008, "credits": 1500,
					"enemy": {"kind": "waves", "count": 6},
					"objectives": [
						{"kind": "survive_time", "time": 360,
						"text": "Resista 6 minutos até a travessia dos reforços",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "refinery",
						"text": "A refinaria é a âncora da defesa",
						"primary": true},
					],
					"briefing": """O rio é a última linha natural antes da planície.
Enquanto os reforços montam a ponte, sua base é o escudo — e a refinaria
paga a energia de todas as torres.

Seis minutos. É o tempo que a engenharia disse ser possível.""",
					"debrief_victory": """A ponte está de pé, os reforços atravessaram e o
rio continua nosso. Escudo cumprido.""",
					"debrief_defeat": """Sem refinaria, sem torres, sem rio. A travessia
virou massacre — dos nossos.""",
				},
				# ---------------------------------------------------------- 9
				{
					"id": "a9", "title": "Presilha",
					"seed": 1009, "credits": 2500,
					"enemy": {"kind": "ai", "difficulty": "normal"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Martelo: derrube o Quartel-General",
						"primary": true},
						{"kind": "destroy", "who": 1, "building": "barracks",
						"text": "Bigorna: neutralize o Quartel de infantaria",
						"primary": true},
					],
					"briefing": """A presilha fecha pelos dois lados: enquanto um
grupo ameaça o QG inimigo, o outro desmonta o Quartel que reforça a linha.

Dois primários, nenhum perdão: as duas estruturas caem, ou a presilha não
serviu de nada.""",
					"debrief_victory": """QG e Quartel no chão. A linha inimiga foi
partida ao meio — e ninguém atravessa uma presilha fechada.""",
					"debrief_defeat": """A presilha abriu antes da hora. Eles
reagruparam — e nós recuamos.""",
				},
				# ---------------------------------------------------------- 10
				{
					"id": "a10", "title": "Último Trem",
					"seed": 1010, "credits": 1500,
					"enemy": {"kind": "waves", "count": 8},
					"objectives": [
						{"kind": "survive_waves", "count": 8,
						"text": "Proteja o carregamento: sobreviva a 8 ondas",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "refinery",
						"text": "A refinaria carrega o último carregamento",
						"primary": true},
					],
					"briefing": """O último trem de Ígneo do setor parte ao amanhecer, e
a refinaria é a estação. O Pacto quer o carregamento — ou o caos de vê-lo
explodir.

Oito ondas até a partida do trem. A refinaria não pode cair.""",
					"debrief_victory": """O trem partiu carregado. Oito ondas depois, o
Pacto ainda espera na estação vazia.""",
					"debrief_defeat": """A estação explodiu com o carregamento dentro.
Sem trem, sem Ígneo — e um inimigo mais rico que nós.""",
				},
				# ---------------------------------------------------------- 11
				{
					"id": "a11", "title": "Estrela Cadente",
					"seed": 1011, "credits": 2200,
					"enemy": {"kind": "ai", "difficulty": "easy"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Destrua o Quartel-General do acampamento",
						"primary": true},
						{"kind": "reach", "who": 0, "x": 105, "y": 22,
						"radius": 5,
						"text": "Secundária: marque a zona de extração no nordeste",
						"primary": false},
					],
					"briefing": """Um acampamento isolado do Pacto opera uma mina
clandestina no nordeste. Derrube o QG deles e marque a zona de extração
para a equipe de geólogos entrar depois.

A guarnição é verde — mas não subestime a raiva de um inimigo perdendo
minério.""",
					"debrief_victory": """QG destruído e zona marcada. Os geólogos
entram amanhã — e a mina já é nossa no papel.""",
					"debrief_defeat": """O acampamento resistiu e a zona continua
vermelha. A equipe fica na base esperando outra janela.""",
				},
				# ---------------------------------------------------------- 12
				{
					"id": "a12", "title": "Tempestade de Voltagem",
					"seed": 1012, "credits": 1800,
					"enemy": {"kind": "waves", "count": 10},
					"objectives": [
						{"kind": "survive_waves", "count": 10,
						"text": "Sobreviva às 10 ondas da tempestade",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "O QG não cai", "primary": true},
						{"kind": "protect", "who": 0, "building": "refinery",
						"text": "A refinaria não cai", "primary": false},
					],
					"briefing": """A tempestade elétrica do Pacto chega em dez ondas —
cada descarga é um blindado a mais na sua porta.

Duas estruturas não podem cair: o QG, para dar ordens; a refinaria, para
alimentá-las. Aguente a tempestade inteira.""",
					"debrief_victory": """Dez ondas e a tempestade passou. Nossas
estruturas estão de pé — e as deles, tremendo.""",
					"debrief_defeat": """A tempestade levou o que importava. Sem QG ou
sem refinaria, o setor inteiro escureceu.""",
				},
				# ---------------------------------------------------------- 13
				{
					"id": "a13", "title": "Bigorna Partida",
					"seed": 1013, "credits": 2600,
					"enemy": {"kind": "ai", "difficulty": "hard"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Destrua o Quartel-General inimigo",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "refinery",
						"text": "Sua refinaria precisa resistir",
						"primary": true},
						{"kind": "destroy", "who": 1, "building": "warfactory",
						"text": "Secundária: parta a Fábrica de Guerra ao meio",
						"primary": false},
					],
					"briefing": """Dificuldade máxima de novo: o inimigo produz rápido e
bate forte. Desta vez a bigorna está partida — você tem que ser o martelo
e a bigorna ao mesmo tempo.

Refinaria viva, QG deles morto, Fábrica partida. Missão simples, execução
nada simples.""",
					"debrief_victory": """A bigorna partida virou arma na sua mão. A
Fábrica caiu com o QG — e a nossa refinaria contou tudo.""",
					"debrief_defeat": """Sem bigorna e sem martelo, só sobrou o som do
inimigo produzindo. Recue antes que piora.""",
				},
				# ---------------------------------------------------------- 14
				{
					"id": "a14", "title": "Fim do Protocolo",
					"seed": 1014, "credits": 3000,
					"enemy": {"kind": "ai", "difficulty": "hard"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Derrube o Quartel-General da praça forte",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "Seu QG atravessa a batalha final",
						"primary": false},
						{"kind": "destroy", "who": 1, "building": "radar",
						"text": "Secundária: apague o Radar",
						"primary": false},
						{"kind": "destroy", "who": 1, "building": "tesla",
						"text": "Secundária: destrua a Torre Tesla",
						"primary": false},
					],
					"briefing": """A praça forte do Pacto na região — radar, Tesla e QG
tudo num único complexo. É aqui que o Protocolo 96 morre ou resiste.

Derrube o QG. Se conseguir, apague o Radar e a Tesla junto: sem olhos e sem
raios, o Pacto perde o leste de uma vez.""",
					"debrief_victory": """O QG caiu, o Radar apagou, a Tesla silenciou.
O Protocolo 96 terminou exatamente onde começou: em uma linha de defesa
que não existe mais.""",
					"debrief_defeat": """A praça forte resistiu. O Protocolo segue
ativo — e a próxima batalha será mais cara que esta.""",
				},
			],
		},
		# =====================================================================
		# PACTO ORIENTAL — 14 missões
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
					"id": "s1", "title": "Ofensiva Congelada",
					"seed": 2001, "credits": 2000,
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

Não esconde. Avance com os Tanques Pesados e dê fim ao Quartel-General
deles.""",
					"debrief_victory": """O posto da Coalizão virou ruína congelada. A
veia é nossa — e as bobinas já cantam de novo.""",
					"debrief_defeat": """O gelo engoliu a ofensiva. Na próxima, mais
peso, menos pressa.""",
				},
				# ---------------------------------------------------------- 2
				{
					"id": "s2", "title": "Avanço nas Estepes",
					"seed": 2002, "credits": 2000,
					"enemy": {"kind": "outpost"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Destrua o QG avançado da Coalizão",
						"primary": true},
						{"kind": "destroy", "who": 1, "building": "barracks",
						"text": "Secundária: destrua o Quartel",
						"primary": false},
						{"kind": "protect", "who": 0, "building": "refinery",
						"text": "Sua refinaria alimenta a ofensiva",
						"primary": false},
					],
					"briefing": """As estepes são planas e largas — terreno feito para
blindados pesados. A Coalizão montou um posto rápido no meio do caminho,
achando que resistiria ao peso do Pacto.

Estavam errados. Avance.""",
					"debrief_victory": """A estepe é nossa até o horizonte. O posto
virou marco de passagem das colunas do Pacto.""",
					"debrief_defeat": """A coluna travou na estepe. Eles aguentaram —
e agora sabem que viemos.""",
				},
				# ---------------------------------------------------------- 3
				{
					"id": "s3", "title": "Neve Vermelha",
					"seed": 2003, "credits": 1500,
					"enemy": {"kind": "waves", "count": 6},
					"objectives": [
						{"kind": "survive_waves", "count": 6,
						"text": "Sobreviva às 6 ondas de contra-ataque",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "O QG não pode ser tomado",
						"primary": true},
					],
					"briefing": """Tomamos a posição, mas a Coalizão não aceita a
perda: seis ondas de contra-ataque vêm para reverter o quadro, e o QG é
o troféu que eles querem.

A neve vai ficar vermelha. Segure a posição.""",
					"debrief_victory": """O contra-ataque dissipou na neve. A posição
nossa ficou — e a deles, marcada no mapa.""",
					"debrief_defeat": """O QG caiu e a posição foi revertida. A neve
derreteu com ela.""",
				},
				# ---------------------------------------------------------- 4
				{
					"id": "s4", "title": "Pressão do Leste",
					"seed": 2004, "credits": 2200,
					"enemy": {"kind": "ai", "difficulty": "easy"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Destrua o QG da coluna ocidental",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "refinery",
						"text": "A refinaria sustenta a pressão",
						"primary": false},
					],
					"briefing": """A coluna ocidental avançou demais e seu QG ficou
exposto. Pressão do leste, diz o comando: derrube o quartel-general e
corte o avanço pela raiz.

A economia deles é frágil — a nossa, com refinaria protegida, não.""",
					"debrief_victory": """A coluna perdeu a cabeça. Sem QG, o avanço
virou retirada — do jeito que os pesados gostam.""",
					"debrief_defeat": """A coluna seguiu de pé. A pressão do leste
precisará de mais blindados — e mais pressa.""",
				},
				# ---------------------------------------------------------- 5
				{
					"id": "s5", "title": "Cordilheira de Aço",
					"seed": 2005, "credits": 1500,
					"enemy": {"kind": "waves", "count": 99},
					"objectives": [
						{"kind": "survive_time", "time": 420,
						"text": "Resista 7 minutos ao cerco na cordilheira",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "O QG fica na cordilheira — e fica de pé",
						"primary": true},
					],
					"briefing": """A cordilheira é nossa, mas o caminho é único e a
Coalizão cercou por todos os lados. Sete minutos de cerco: aguentar sem
perder o QG até a coluna de abastecimento atravessar.

Aço aguenta aço. Mostre que o nosso, sim.""",
					"debrief_victory": """Sete minutos de cerco e a cordilheira
continua de aço. O abastecimento passou — e eles, cansados.""",
					"debrief_defeat": """Sem QG na cordilheira, o cerco venceu. O
caminho único agora é deles.""",
				},
				# ---------------------------------------------------------- 6
				{
					"id": "s6", "title": "Cães de Guerra",
					"seed": 2006, "credits": 2400,
					"enemy": {"kind": "ai", "difficulty": "normal"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Destrua o QG inimigo",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "Seu QG não pode morrer de fome (defendam-no)",
						"primary": true},
					],
					"briefing": """Os cães de ataque do Pacto abrem caminho para os
Pesados — mas o inimigo também sabe apontar para o nosso QG. Destrutura
deles, proteja a sua.

Dois QGs na mesa. Só um fica.""",
					"debrief_victory": """O QG deles virou casca queimada. Os cães
voltaram para casa — com o couro do inimigo no focinho.""",
					"debrief_defeat": """Nosso QG caiu primeiro. Os cães voltaram sem
presas — e o comando não gosta disso.""",
				},
				# ---------------------------------------------------------- 7
				{
					"id": "s7", "title": "Noite Polar",
					"seed": 2007, "credits": 1500,
					"enemy": {"kind": "waves", "count": 8},
					"objectives": [
						{"kind": "survive_waves", "count": 8,
						"text": "Sobreviva às 8 ondas da noite polar",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "refinery",
						"text": "A refinaria é o único calor que temos",
						"primary": true},
					],
					"briefing": """A noite polar dura 14 horas e a Coalizão escolheu
justamente ela para atacar: oito ondas no escuro, com o frio congelando
os motores.

A refinaria é o único calor da base. Não deixem apagar.""",
					"debrief_victory": """A noite polar passou com a refinaria viva e
oito ondas a menos no mapa. O sol nasceu para nós.""",
					"debrief_defeat": """Sem refinaria, os motores congelaram no
escuro. A noite polar foi deles.""",
				},
				# ---------------------------------------------------------- 8
				{
					"id": "s8", "title": "Martelo do Sul",
					"seed": 2008, "credits": 2500,
					"enemy": {"kind": "ai", "difficulty": "normal"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "O martelo desce: derrube o QG",
						"primary": true},
						{"kind": "destroy", "who": 1, "building": "barracks",
						"text": "Secundária: destrua o Quartel",
						"primary": false},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "Seu QG permanece de pé",
						"primary": false},
					],
					"briefing": """O martelo do sul desce em peso: Tanques Pesados pela
esquerda, infantaria pela direita, QG inimigo no meio.

Se o Quartel cair junto, eles não reforçam. Se o nosso cair, ninguém
desce o martelo.""",
					"debrief_victory": """O martelo desceu. QG e Quartel deles no chão,
o nosso, intacto.""",
					"debrief_defeat": """O martelo quebrou no meio do golpe. Recoloque
os blindados — e volte mais pesado.""",
				},
				# ---------------------------------------------------------- 9
				{
					"id": "s9", "title": "Sob as Bobinas",
					"seed": 2009, "credits": 2000,
					"enemy": {"kind": "outpost"},
					"objectives": [
						{"kind": "reach", "who": 0, "x": 105, "y": 20,
						"radius": 5,
						"text": "Chegue às instalações de Tesla marcadas",
						"primary": true},
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Secundária: destrua o QG do posto",
						"primary": false},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "Seu QG segue operando as bobinas",
						"primary": false},
					],
					"briefing": """Os laboratórios do Pacto testam bobinas novas no
nordeste, e sua equipe precisa chegar às instalações marcadas para
coletar os dados.

Se der tempo, leve o QG do posto junto. Dados e silêncio, os dois.""",
					"debrief_victory": """Os dados das bobinas estão na nossa mão — e o
posto que os guardava, sem QG pra guardar nada.""",
					"debrief_defeat": """A equipe não chegou às bobinas. Os dados
ficaram com eles — por enquanto.""",
				},
				# ---------------------------------------------------------- 10
				{
					"id": "s10", "title": "Ofensiva Dupla",
					"seed": 2010, "credits": 2600,
					"enemy": {"kind": "ai", "difficulty": "hard"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Destrua o QG da ofensiva inimiga",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "refinery",
						"text": "A refinaria paga as duas frentes",
						"primary": true},
					],
					"briefing": """Eles atacam por duas frentes ao mesmo tempo — e a
nossa economia é uma só. Difícil, mas direto: derrube o QG deles antes
que as duas frentes se cruzem na sua base.

Refinaria viva é meio caminho andado.""",
					"debrief_victory": """A ofensiva dupla virou frente única — a nossa.
O QG caiu antes dos dois martelos se encontrarem.""",
					"debrief_defeat": """As duas frentes se cruzaram na nossa base.
A refinaria caiu com ela.""",
				},
				# ---------------------------------------------------------- 11
				{
					"id": "s11", "title": "Última Expedição",
					"seed": 2011, "credits": 1800,
					"enemy": {"kind": "waves", "count": 10},
					"objectives": [
						{"kind": "survive_waves", "count": 10,
						"text": "Sobreviva às 10 ondas da expedição inimiga",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "O QG lidera a expedição — e sobrevive",
						"primary": true},
					],
					"briefing": """A última expedição da Coalizão joga tudo que tem:
dez ondas em fila, sem reserva. Depois desta, eles param por um tempo.

Aguarde o cansaço deles. Dez ondas, um QG, nenhum passo atrás.""",
					"debrief_victory": """A expedição acabou antes de chegar. Dez ondas
depois, o inimigo recolheu os mapas — e nós, os campos.""",
					"debrief_defeat": """Sem QG, não há expedição que liderar — só
rendição que o inimigo aceita com gosto.""",
				},
				# ---------------------------------------------------------- 12
				{
					"id": "s12", "title": "Grande Caldeira",
					"seed": 2012, "credits": 2800,
					"enemy": {"kind": "ai", "difficulty": "hard"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Destrua o QG da caldeira",
						"primary": true},
						{"kind": "destroy", "who": 1, "building": "warfactory",
						"text": "Destrua a Fábrica de Guerra",
						"primary": true},
					],
					"briefing": """A caldeira industrial do inimigo produz blindados
dia e noite. Dois alvos, dois primários: o QG que comanda e a Fábrica que
produz.

Quebre os dois e a caldeira esfria de vez.""",
					"debrief_victory": """QG e Fábrica destruídos. A caldeira esfriou —
e com ela, a produção da Coalizão nesta região.""",
					"debrief_defeat": """A caldeira segue fervendo. Eles produzem — e
nós recuamos.""",
				},
				# ---------------------------------------------------------- 13
				{
					"id": "s13", "title": "Vento do Oeste",
					"seed": 2013, "credits": 2800,
					"enemy": {"kind": "ai", "difficulty": "hard"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Destrua o QG da praça do oeste",
						"primary": true},
						{"kind": "destroy", "who": 1, "building": "radar",
						"text": "Secundária: apague o Radar",
						"primary": false},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "Seu QG resiste ao vento",
						"primary": false},
					],
					"briefing": """O vento do oeste traz a aviação de reconhecimento e
as ordens da Coalizão. Sem radar, elas não chegam; sem QG, ninguém as dá.

Derrube os dois — e deixe o vento soprando para o nosso lado.""",
					"debrief_victory": """Radar apagado, QG destruído. O vento do oeste
agora sopra silêncio sobre a praça.""",
					"debrief_defeat": """A praça resistiu e o radar continua nos
lendo. O vento está contando nossos movimentos.""",
				},
				# ---------------------------------------------------------- 14
				{
					"id": "s14", "title": "Domínio do Pacto",
					"seed": 2014, "credits": 3000,
					"enemy": {"kind": "ai", "difficulty": "hard"},
					"objectives": [
						{"kind": "destroy", "who": 1, "building": "conyard",
						"text": "Derrube o QG da última praça da Coalizão",
						"primary": true},
						{"kind": "protect", "who": 0, "building": "conyard",
						"text": "Seu QG atravessa a batalha final",
						"primary": false},
						{"kind": "destroy", "who": 1, "building": "radar",
						"text": "Secundária: apague o Radar",
						"primary": false},
						{"kind": "destroy", "who": 1, "building": "tesla",
						"text": "Secundária: destrua a Torre Tesla",
						"primary": false},
					],
					"briefing": """A última praça da Coalizão na região — a que ainda
acredita no Protocolo 96. Radar, Tesla e QG: tudo num complexo que eles
juram ser inexpugnável.

Mostre que o Pacto Oriental escreve o final deste protocolo.""",
					"debrief_victory": """A última praça caiu. Sem QG, sem radar, sem
Tesla — o leste inteiro fala a língua do Pacto.""",
					"debrief_defeat": """A praça resistiu e o protocolo continua.
A história ainda não acabou aqui.""",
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
