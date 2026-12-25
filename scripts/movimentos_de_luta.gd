@tool
class_name MovimentosDeLuta
## Os golpes desenhados com o corpo inteiro: onde está a mão, para onde aponta a lâmina, o escudo,
## o giro do tronco e onde cada pé pisa. O Combatente toca estes quadros; o dano e os tempos em segundos
## ficam no golpe (GolpeSanto, GolpeInimigo), que só diz o nome do movimento.
##
## Tempo de cada quadro ("t"): de 0 a 1 é o preparo, de 1 a 2 a lâmina corta, de 2 a 3 é a volta.
## Medidas em partes da altura da pessoa: [direita, cima, frente]. Ângulos em graus.
## O que um quadro não diz continua como no anterior.
##
## mao: a mão da espada, a partir do quadril, girando com o tronco.
## lamina: [para a direita, para cima, giro do fio]. 0,0 aponta para a frente; mais de 90 para cima passa por
##   trás da cabeça. Fio: 0 corta de cima para baixo, 90 corta de lado.
## escudo e face: lugar do escudo (como a mão) e para onde ele vira [direita, cima, tombo], sem girar com o tronco.
## tronco: [dobra para a frente, ombro da espada para a frente, tomba para a direita].
## corpo: [frente, abaixar], o quadril em relação ao lugar de pé.
## pe_e e pe_d: onde cada pé pisa [direita, cima, frente].

const CAMPOS: Dictionary[String, int] = {
	"mao": 0, "lamina": 3, "escudo": 6, "face": 9, "tronco": 12, "pe_e": 15, "pe_d": 18, "corpo": 21}
const TAMANHO := 23

const GUARDA := {
	"mao": [0.15, 0.13, 0.2], "lamina": [4, 30, 0], "escudo": [-0.1, 0.17, 0.2], "face": [-12, 0, 0],
	"tronco": [4, -12, 0], "pe_e": [-0.06, 0, 0.13], "pe_d": [0.08, 0, -0.12], "corpo": [0, 0.03]}

const MOVIMENTOS: Dictionary[String, Array] = {
	# Do ombro direito ao joelho esquerdo, com o passo da perna de trás: mira o braço da arma.
	"traves": [
		{"t": 0.0},
		{"t": 0.7, "mao": [0.25, 0.4, -0.08], "lamina": [150, 48, 30], "escudo": [-0.06, 0.22, 0.27], "face": [0, 0, 0], "tronco": [-7, -46, 5], "pe_e": [-0.06, 0, 0.15], "pe_d": [0.1, 0, -0.17], "corpo": [-0.04, 0.05]},
		{"t": 1.0, "mao": [0.25, 0.42, -0.1], "lamina": [160, 42, 30], "tronco": [-8, -50, 6], "pe_d": [0.09, 0.03, -0.08], "corpo": [0, 0.05]},
		{"t": 1.5, "mao": [0.12, 0.28, 0.29], "lamina": [16, 8, 45], "escudo": [-0.24, 0.14, 0.03], "face": [-96, 0, 0], "tronco": [16, 26, -4], "pe_d": [0.07, 0, 0.22], "pe_e": [-0.07, 0, -0.08], "corpo": [0.07, 0.07]},
		{"t": 2.0, "mao": [-0.13, 0.08, 0.22], "lamina": [-75, -32, 50], "tronco": [25, 52, -9], "corpo": [0.09, 0.1]},
		{"t": 2.35, "mao": [-0.16, 0.08, 0.17], "lamina": [-98, -36, 50], "tronco": [24, 56, -9]},
		{"t": 3.0, "mao": [0.05, 0.13, 0.24], "lamina": [-10, 20, 10], "escudo": [-0.14, 0.16, 0.16], "face": [-25, 0, 0], "tronco": [7, 14, 0], "corpo": [0.02, 0.05]}],
	# Do cinto para o alto, com as costas da mão: sai de onde o primeiro corte parou.
	"reves": [
		{"t": 0.0, "mao": [-0.13, 0.1, 0.2], "lamina": [-85, -32, 50], "tronco": [22, 48, -8], "pe_d": [0.07, 0, 0.18], "pe_e": [-0.07, 0, -0.12], "corpo": [0.03, 0.08]},
		{"t": 0.7, "mao": [-0.17, 0.13, 0.12], "lamina": [-135, -18, 105], "escudo": [-0.24, 0.27, 0.06], "face": [-122, 10, 0], "tronco": [22, 62, -8], "corpo": [0.01, 0.13]},
		{"t": 1.0, "mao": [-0.17, 0.14, 0.12], "lamina": [-140, -16, 105], "tronco": [21, 64, -8], "pe_e": [-0.07, 0.03, -0.02], "corpo": [0.03, 0.13]},
		{"t": 1.5, "mao": [0.1, 0.27, 0.3], "lamina": [-4, 10, 115], "escudo": [-0.24, 0.16, -0.02], "face": [-98, 0, 0], "tronco": [5, 8, 2], "pe_e": [-0.08, 0, 0.23], "pe_d": [0.08, 0, -0.06], "corpo": [0.07, 0.05]},
		{"t": 2.0, "mao": [0.31, 0.4, 0.08], "lamina": [88, 40, 125], "tronco": [-9, -46, 8], "corpo": [0.08, 0.03]},
		{"t": 2.35, "mao": [0.31, 0.41, 0.03], "lamina": [112, 46, 125], "tronco": [-10, -52, 9]},
		{"t": 3.0, "mao": [0.18, 0.18, 0.18], "lamina": [15, 34, 20], "escudo": [-0.12, 0.17, 0.18], "face": [-15, 0, 0], "tronco": [3, -14, 0], "corpo": [0, 0.04]}],
	# Escudo por cima da cabeça, o corpo desce e a lâmina passa rente ao chão, atrás do joelho.
	"varrer": [
		{"t": 0.0, "corpo": [0, 0.05]},
		{"t": 0.65, "mao": [0.28, 0.16, -0.1], "lamina": [135, 4, 85], "escudo": [-0.04, 0.4, 0.2], "face": [0, 48, 0], "tronco": [22, -46, 0], "pe_e": [-0.09, 0, 0.24], "pe_d": [0.1, 0, -0.18], "corpo": [0, 0.15]},
		{"t": 1.0, "mao": [0.28, 0.1, -0.12], "lamina": [148, -4, 88], "escudo": [-0.04, 0.42, 0.22], "face": [0, 55, 0], "tronco": [28, -52, 0], "corpo": [0.03, 0.19]},
		{"t": 1.5, "mao": [0.16, 0.0, 0.28], "lamina": [18, -14, 90], "tronco": [38, 12, 0], "pe_e": [-0.1, 0, 0.3], "corpo": [0.1, 0.21]},
		{"t": 2.0, "mao": [-0.12, 0.02, 0.24], "lamina": [-78, -8, 90], "escudo": [-0.12, 0.38, 0.16], "face": [-20, 50, 0], "tronco": [38, 50, 0], "corpo": [0.11, 0.21]},
		{"t": 2.4, "mao": [-0.16, 0.06, 0.18], "lamina": [-105, -2, 90], "tronco": [35, 56, 0], "corpo": [0.09, 0.2]},
		{"t": 3.0, "mao": [0.04, 0.12, 0.22], "lamina": [-12, 18, 20], "escudo": [-0.12, 0.2, 0.18], "face": [-15, 5, 0], "tronco": [12, 12, 0], "pe_e": [-0.07, 0, 0.18], "corpo": [0.02, 0.07]}],
	# Segurando o botão: ele aponta o escudo, puxa a espada para trás da cabeça e desaba com o corpo todo.
	"carregado": [
		{"t": 0.0},
		{"t": 0.45, "mao": [0.2, 0.46, -0.08], "lamina": [6, 128, 0], "escudo": [-0.05, 0.25, 0.3], "face": [0, 0, 0], "tronco": [-10, -44, 4], "pe_e": [-0.07, 0, 0.17], "pe_d": [0.1, 0, -0.2], "corpo": [-0.07, 0.08]},
		{"t": 1.0, "mao": [0.19, 0.47, -0.13], "lamina": [8, 158, 0], "escudo": [-0.04, 0.27, 0.33], "tronco": [-15, -54, 6], "corpo": [-0.1, 0.13]},
		{"t": 1.25, "mao": [0.16, 0.54, 0.04], "lamina": [4, 122, 0], "escudo": [-0.18, 0.2, 0.14], "face": [-30, 0, 0], "tronco": [-4, -20, 2], "pe_d": [0.08, 0.09, 0.08], "pe_e": [-0.07, 0, 0.0], "corpo": [0.03, 0.0]},
		{"t": 1.6, "mao": [0.08, 0.36, 0.3], "lamina": [0, 28, 4], "escudo": [-0.25, 0.14, -0.02], "face": [-103, 0, 0], "tronco": [22, 18, 0], "pe_d": [0.07, 0, 0.32], "pe_e": [-0.08, 0, -0.17], "corpo": [0.11, 0.1]},
		{"t": 2.0, "mao": [-0.02, 0.06, 0.3], "lamina": [-10, -46, 8], "tronco": [46, 32, 0], "corpo": [0.13, 0.2]},
		{"t": 2.45, "mao": [-0.03, 0.04, 0.29], "lamina": [-12, -50, 8], "tronco": [48, 33, 0], "corpo": [0.12, 0.21]},
		{"t": 3.0, "mao": [0.1, 0.13, 0.22], "lamina": [0, 20, 0], "escudo": [-0.13, 0.17, 0.17], "face": [-20, 0, 0], "tronco": [10, 4, 0], "pe_d": [0.08, 0, 0.16], "pe_e": [-0.07, 0, -0.14], "corpo": [0.02, 0.06]}],
	# De dentro da guarda: a borda do escudo sobe na arma do outro e a espada entra por baixo, na coxa.
	"por_baixo": [
		{"t": 0.0, "escudo": [-0.05, 0.2, 0.25], "face": [0, 0, 0], "corpo": [0, 0.06]},
		{"t": 0.28, "mao": [0.2, 0.08, 0.02], "lamina": [40, 10, 60], "escudo": [-0.06, 0.12, 0.2], "face": [0, -18, 0], "tronco": [18, 8, 0], "pe_e": [-0.07, 0.02, 0.16], "corpo": [0, 0.13]},
		{"t": 0.58, "mao": [0.27, 0.12, -0.06], "lamina": [95, 6, 80], "escudo": [-0.02, 0.38, 0.33], "face": [0, 34, 0], "tronco": [2, -46, 0], "pe_e": [-0.08, 0, 0.27], "corpo": [0.08, 0.05]},
		{"t": 1.0, "mao": [0.28, 0.08, -0.1], "lamina": [135, -6, 85], "escudo": [-0.05, 0.4, 0.26], "tronco": [16, -52, 0], "corpo": [0.08, 0.11]},
		{"t": 1.5, "mao": [0.15, 0.06, 0.29], "lamina": [14, -6, 88], "escudo": [-0.1, 0.36, 0.2], "face": [-15, 30, 0], "tronco": [26, 12, 0], "corpo": [0.11, 0.14]},
		{"t": 2.0, "mao": [-0.12, 0.1, 0.23], "lamina": [-74, 4, 88], "escudo": [-0.18, 0.28, 0.1], "face": [-95, 15, 0], "tronco": [24, 50, 0], "corpo": [0.11, 0.13]},
		{"t": 2.35, "mao": [-0.16, 0.12, 0.17], "lamina": [-98, 8, 88], "tronco": [22, 54, 0]},
		{"t": 3.0, "mao": [0.05, 0.13, 0.22], "lamina": [-8, 22, 10], "escudo": [-0.1, 0.18, 0.2], "face": [-12, 0, 0], "tronco": [8, 8, 0], "pe_e": [-0.07, 0, 0.18], "corpo": [0.02, 0.05]}],
	# Saindo da esquiva: arranca de baixo, passo longo, e a lâmina sobe cruzando o corpo.
	"passagem": [
		{"t": 0.0, "corpo": [0, 0.12]},
		{"t": 0.7, "mao": [0.27, 0.04, -0.1], "lamina": [160, -34, -40], "escudo": [-0.1, 0.2, 0.22], "face": [-10, 0, 0], "tronco": [30, -44, 0], "pe_e": [-0.07, 0, 0.2], "pe_d": [0.09, 0, -0.2], "corpo": [0.03, 0.17]},
		{"t": 1.0, "mao": [0.27, 0.02, -0.1], "lamina": [165, -38, -40], "tronco": [32, -46, 0], "pe_d": [0.08, 0.04, -0.06], "corpo": [0.07, 0.17]},
		{"t": 1.5, "mao": [0.13, 0.19, 0.3], "lamina": [14, -2, -45], "escudo": [-0.24, 0.14, 0.0], "face": [-100, 0, 0], "tronco": [18, 20, -4], "pe_d": [0.07, 0, 0.3], "pe_e": [-0.08, 0, -0.18], "corpo": [0.12, 0.1]},
		{"t": 2.0, "mao": [-0.1, 0.42, 0.22], "lamina": [-66, 44, -50], "tronco": [2, 50, -6], "corpo": [0.12, 0.05]},
		{"t": 2.4, "mao": [-0.13, 0.44, 0.16], "lamina": [-92, 52, -50], "tronco": [-2, 54, -7]},
		{"t": 3.0, "mao": [0.08, 0.2, 0.22], "lamina": [-8, 36, 0], "escudo": [-0.13, 0.17, 0.17], "face": [-20, 0, 0], "tronco": [4, 8, 0], "pe_d": [0.08, 0, 0.14], "pe_e": [-0.07, 0, -0.14], "corpo": [0.02, 0.05]}],
	# O escudo puxa a guarda para baixo e o pomo desce na testa. Só contra quem está tonto.
	"pomo": [
		{"t": 0.0},
		{"t": 0.45, "mao": [0.2, 0.3, 0.02], "lamina": [14, 100, 0], "escudo": [-0.06, 0.28, 0.3], "face": [0, 0, 0], "tronco": [-4, -34, 0], "corpo": [-0.03, 0.05]},
		{"t": 1.0, "mao": [0.18, 0.5, -0.06], "lamina": [18, 138, 0], "escudo": [-0.08, 0.1, 0.26], "face": [0, -30, 0], "tronco": [-12, -50, 6], "pe_d": [0.09, 0.03, -0.06], "corpo": [-0.02, 0.03]},
		{"t": 1.5, "mao": [0.06, 0.5, 0.27], "lamina": [16, 152, 0], "escudo": [-0.2, 0.08, 0.08], "face": [-86, 0, 0], "tronco": [14, 26, -4], "pe_d": [0.07, 0, 0.22], "pe_e": [-0.08, 0, -0.1], "corpo": [0.08, 0.04]},
		{"t": 2.0, "mao": [-0.02, 0.36, 0.3], "lamina": [10, 128, 0], "tronco": [30, 44, -6], "corpo": [0.1, 0.09]},
		{"t": 2.4, "mao": [-0.03, 0.34, 0.28], "lamina": [6, 122, 0], "tronco": [30, 46, -6]},
		{"t": 3.0, "mao": [0.1, 0.16, 0.22], "lamina": [2, 40, 0], "escudo": [-0.12, 0.17, 0.18], "face": [-15, 0, 0], "tronco": [6, 0, 0], "corpo": [0.02, 0.05]}],
	# O quadril puxa o escudo para trás e o passo o joga inteiro no peito.
	"escudada": [
		{"t": 0.0},
		{"t": 0.7, "mao": [0.22, 0.1, 0.02], "lamina": [24, 46, 0], "escudo": [-0.22, 0.2, 0.03], "face": [-28, -8, 0], "tronco": [14, 48, 0], "pe_e": [-0.07, 0, -0.02], "pe_d": [0.08, 0, -0.14], "corpo": [-0.05, 0.1]},
		{"t": 1.0, "mao": [0.23, 0.1, -0.02], "lamina": [28, 50, 0], "escudo": [-0.23, 0.19, 0.0], "tronco": [15, 54, 0], "pe_e": [-0.07, 0.05, 0.1], "corpo": [0.0, 0.1]},
		{"t": 1.45, "mao": [0.26, 0.12, -0.12], "lamina": [60, 40, 0], "escudo": [-0.06, 0.27, 0.34], "face": [0, 6, 0], "tronco": [20, -40, 0], "pe_e": [-0.06, 0, 0.32], "pe_d": [0.08, 0, -0.18], "corpo": [0.13, 0.08]},
		{"t": 2.0, "escudo": [-0.04, 0.29, 0.36], "face": [0, 14, 0], "tronco": [22, -48, 0], "corpo": [0.15, 0.09]},
		{"t": 2.4, "escudo": [-0.05, 0.28, 0.34], "tronco": [20, -46, 0]},
		{"t": 3.0, "mao": [0.16, 0.13, 0.16], "lamina": [10, 32, 0], "escudo": [-0.1, 0.18, 0.2], "face": [0, 0, 0], "tronco": [6, -14, 0], "pe_e": [-0.06, 0, 0.18], "corpo": [0.03, 0.05]}],
	# Golpes dos outros.
	"machadada": [
		{"t": 0.0},
		{"t": 0.55, "mao": [0.22, 0.46, -0.04], "lamina": [30, 120, 10], "escudo": [-0.14, 0.18, 0.16], "face": [-30, 0, 0], "tronco": [-9, -34, 5], "corpo": [-0.05, 0.03]},
		{"t": 1.0, "mao": [0.22, 0.48, -0.1], "lamina": [34, 148, 10], "tronco": [-14, -42, 7], "corpo": [-0.07, 0.05]},
		{"t": 1.5, "mao": [0.1, 0.32, 0.29], "lamina": [4, 20, 10], "escudo": [-0.24, 0.12, 0.0], "face": [-98, 0, 0], "tronco": [16, 18, 0], "pe_d": [0.07, 0, 0.2], "pe_e": [-0.07, 0, -0.1], "corpo": [0.07, 0.06]},
		{"t": 2.0, "mao": [-0.05, 0.08, 0.27], "lamina": [-24, -40, 14], "tronco": [32, 36, 0], "corpo": [0.09, 0.1]},
		{"t": 3.0, "mao": [0.06, 0.1, 0.22], "lamina": [-6, -10, 0], "escudo": [-0.18, 0.14, 0.1], "face": [-57, 0, 0], "tronco": [16, 12, 0], "corpo": [0.03, 0.07]}],
	# Lança leve: o braço vai todo para trás, o corpo gira, e a lança sai por cima do ombro.
	"arremesso": [
		{"t": 0.0, "mao": [0.18, 0.2, 0.1], "lamina": [0, 35, 0], "escudo": [-0.14, 0.2, 0.14]},
		{"t": 0.7, "mao": [0.24, 0.42, -0.2], "lamina": [-6, 14, 0], "escudo": [-0.08, 0.36, 0.28], "tronco": [-12, -56, 4], "pe_e": [-0.07, 0, 0.2], "pe_d": [0.1, 0, -0.18], "corpo": [-0.06, 0.06]},
		{"t": 1.0, "mao": [0.24, 0.43, -0.24], "lamina": [-8, 12, 0], "tronco": [-16, -62, 5], "corpo": [-0.08, 0.08]},
		{"t": 1.5, "mao": [0.18, 0.48, 0.18], "lamina": [0, 6, 0], "escudo": [-0.2, 0.2, 0.06], "tronco": [10, 4, 0], "pe_d": [0.09, 0.03, -0.08], "corpo": [0.06, 0.05]},
		{"t": 2.0, "mao": [0.02, 0.3, 0.3], "lamina": [-6, -20, 0], "escudo": [-0.22, 0.14, -0.04], "tronco": [28, 38, -4], "pe_d": [0.08, 0, 0.16], "pe_e": [-0.08, 0, 0.0], "corpo": [0.1, 0.1]},
		{"t": 3.0, "mao": [0.12, 0.14, 0.18], "lamina": [0, 20, 0], "escudo": [-0.14, 0.17, 0.14], "tronco": [8, 6, 0], "pe_e": [-0.06, 0, 0.08], "corpo": [0.02, 0.05]}],
	# Estocada curta com a lança, de baixo do braço, com o passo da frente.
	"estocada": [
		{"t": 0.0, "mao": [0.16, 0.14, 0.12], "lamina": [0, 10, 0], "escudo": [-0.08, 0.16, 0.24]},
		{"t": 1.0, "mao": [0.2, 0.15, -0.14], "lamina": [-4, 6, 0], "escudo": [-0.06, 0.2, 0.22], "tronco": [6, -48, 0], "pe_e": [-0.07, 0, 0.12], "pe_d": [0.1, 0, -0.18], "corpo": [-0.05, 0.1]},
		{"t": 1.5, "mao": [0.12, 0.22, 0.26], "lamina": [0, 2, 0], "tronco": [18, 10, 0], "pe_e": [-0.07, 0, 0.3], "corpo": [0.08, 0.11]},
		{"t": 2.0, "mao": [0.05, 0.25, 0.32], "lamina": [0, 0, 0], "escudo": [-0.2, 0.16, 0.02], "tronco": [24, 26, 0], "pe_e": [-0.07, 0, 0.34], "corpo": [0.12, 0.13]},
		{"t": 3.0, "mao": [0.15, 0.14, 0.14], "lamina": [0, 14, 0], "escudo": [-0.1, 0.16, 0.2], "tronco": [6, -8, 0], "pe_e": [-0.06, 0, 0.14], "corpo": [0, 0.05]}],
	# Bastão com as duas mãos (duas_maos), em quem não se defende: no alto das costas de quem está de pé ou de joelhos.
	"paulada_alta": [
		{"t": 0.0, "mao": [0.1, 0.16, 0.2], "lamina": [-20, 40, 0], "pe_e": [-0.08, 0, 0.12], "pe_d": [0.1, 0, -0.12]},
		{"t": 0.6, "mao": [0.2, 0.42, -0.02], "lamina": [60, 105, 20], "tronco": [-10, -44, 6], "pe_e": [-0.08, 0, 0.14], "corpo": [-0.05, 0.05]},
		{"t": 1.0, "mao": [0.21, 0.45, -0.08], "lamina": [85, 120, 20], "tronco": [-15, -58, 9], "pe_e": [-0.08, 0.03, 0.16], "corpo": [-0.08, 0.07]},
		{"t": 1.5, "mao": [0.14, 0.4, 0.24], "lamina": [30, 45, 30], "tronco": [6, -6, 0], "pe_e": [-0.08, 0, 0.26], "pe_d": [0.1, 0, -0.16], "corpo": [0.06, 0.05]},
		{"t": 2.0, "mao": [0.0, 0.34, 0.3], "lamina": [-14, 0, 40], "tronco": [24, 34, -6], "corpo": [0.12, 0.09]},
		{"t": 2.3, "mao": [-0.01, 0.33, 0.29], "lamina": [-16, -3, 40], "tronco": [25, 35, -6]},
		{"t": 3.0, "mao": [0.1, 0.16, 0.2], "lamina": [-10, 30, 0], "tronco": [8, 0, 0], "pe_e": [-0.08, 0, 0.14], "corpo": [0.02, 0.04]}],
	# De cima para baixo, com o corpo todo, nas costas de quem está de quatro.
	"paulada_baixa": [
		{"t": 0.0, "mao": [0.1, 0.16, 0.2], "lamina": [-10, 40, 0], "pe_e": [-0.1, 0, 0.1], "pe_d": [0.12, 0, -0.1]},
		{"t": 0.6, "mao": [0.1, 0.52, 0.04], "lamina": [6, 125, 0], "tronco": [-10, -20, 2], "corpo": [-0.04, 0.02]},
		{"t": 1.0, "mao": [0.08, 0.56, -0.06], "lamina": [4, 155, 0], "tronco": [-18, -24, 3], "pe_e": [-0.1, 0, 0.12], "corpo": [-0.07, 0.03]},
		{"t": 1.5, "mao": [0.05, 0.44, 0.28], "lamina": [0, 50, 0], "tronco": [18, 4, 0], "pe_e": [-0.1, 0, 0.2], "corpo": [0.04, 0.06]},
		{"t": 2.0, "mao": [0.0, 0.14, 0.3], "lamina": [-4, -12, 0], "tronco": [44, 14, 0], "corpo": [0.08, 0.16]},
		{"t": 2.35, "mao": [0.0, 0.13, 0.29], "lamina": [-4, -14, 0], "tronco": [45, 14, 0]},
		{"t": 3.0, "mao": [0.1, 0.16, 0.2], "lamina": [-10, 24, 0], "tronco": [12, 0, 0], "pe_e": [-0.1, 0, 0.12], "corpo": [0.0, 0.05]}],
	# O mesmo, até o chão.
	"paulada_no_chao": [
		{"t": 0.0, "mao": [0.1, 0.16, 0.2], "lamina": [-10, 40, 0], "pe_e": [-0.12, 0, 0.1], "pe_d": [0.13, 0, -0.08]},
		{"t": 0.6, "mao": [0.1, 0.52, 0.04], "lamina": [6, 125, 0], "tronco": [-8, -18, 2], "corpo": [-0.03, 0.03]},
		{"t": 1.0, "mao": [0.08, 0.56, -0.05], "lamina": [4, 155, 0], "tronco": [-16, -22, 3], "corpo": [-0.05, 0.03]},
		{"t": 1.5, "mao": [0.04, 0.4, 0.29], "lamina": [0, 38, 0], "tronco": [28, 6, 0], "pe_e": [-0.12, 0, 0.18], "corpo": [0.04, 0.1]},
		{"t": 2.0, "mao": [0.0, 0.1, 0.29], "lamina": [-4, -22, 0], "tronco": [58, 14, 0], "corpo": [0.06, 0.24]},
		{"t": 2.35, "mao": [0.0, 0.1, 0.28], "lamina": [-4, -23, 0], "tronco": [58, 14, 0]},
		{"t": 3.0, "mao": [0.1, 0.16, 0.2], "lamina": [-10, 20, 0], "tronco": [16, 0, 0], "pe_e": [-0.12, 0, 0.12], "corpo": [0.0, 0.07]}],
	# De lado, nas costelas.
	"paulada_de_lado": [
		{"t": 0.0, "mao": [0.1, 0.16, 0.2], "lamina": [10, 30, 30], "pe_e": [-0.1, 0, 0.12], "pe_d": [0.12, 0, -0.1]},
		{"t": 1.0, "mao": [0.24, 0.22, -0.06], "lamina": [125, 14, 85], "tronco": [10, -62, 0], "corpo": [-0.03, 0.12]},
		{"t": 1.5, "mao": [0.16, 0.14, 0.26], "lamina": [40, -6, 90], "tronco": [24, -4, 0], "pe_e": [-0.1, 0, 0.22], "corpo": [0.05, 0.16]},
		{"t": 2.0, "mao": [0.02, 0.1, 0.29], "lamina": [2, -12, 90], "tronco": [32, 28, 0], "corpo": [0.08, 0.18]},
		{"t": 2.3, "mao": [0.0, 0.1, 0.28], "lamina": [-4, -12, 90], "tronco": [32, 31, 0]},
		{"t": 3.0, "mao": [0.1, 0.16, 0.2], "lamina": [-10, 26, 0], "tronco": [10, 0, 0], "pe_e": [-0.1, 0, 0.12], "corpo": [0.0, 0.05]}],
	# Pontapé: a perna de trás recolhe e estica na altura das costelas de quem está no chão.
	"pontape": [
		{"t": 0.0, "mao": [0.16, 0.14, 0.16], "lamina": [20, 50, 0], "escudo": [-0.18, 0.16, 0.12], "pe_e": [-0.05, 0, 0.04], "pe_d": [0.08, 0, -0.14]},
		{"t": 1.0, "mao": [0.2, 0.2, 0.08], "lamina": [40, 70, 0], "escudo": [-0.24, 0.22, 0.1], "tronco": [-6, 16, -5], "pe_d": [0.07, 0.12, -0.26], "corpo": [0.02, 0.06]},
		{"t": 1.5, "tronco": [-10, -6, -5], "pe_d": [0.03, 0.09, 0.14], "corpo": [0.05, 0.05]},
		{"t": 2.0, "mao": [0.22, 0.16, 0.0], "escudo": [-0.2, 0.2, 0.2], "tronco": [-14, -24, -4], "pe_d": [0.0, 0.12, 0.36], "corpo": [0.08, 0.06]},
		{"t": 2.25, "pe_d": [0.0, 0.12, 0.36]},
		{"t": 3.0, "mao": [0.14, 0.15, 0.18], "lamina": [5, 34, 0], "escudo": [-0.14, 0.16, 0.16], "tronco": [6, 0, 0], "pe_d": [0.09, 0, -0.08], "corpo": [0, 0.04]}],
	# Reações: "t" vai de 0 a 3 no tempo em que ele fica atordoado.
	"braco_aberto": [
		{"t": 0.0},
		{"t": 0.35, "mao": [0.3, 0.3, 0.02], "lamina": [95, 20, 60], "escudo": [-0.24, 0.2, 0.02], "face": [-38, 0, 0], "tronco": [-16, -42, 10], "corpo": [-0.08, 0.05], "pe_d": [0.1, 0, -0.2]},
		{"t": 1.3, "mao": [0.29, 0.2, 0.04], "lamina": [80, -20, 60], "tronco": [-4, -30, 8], "corpo": [-0.06, 0.07]},
		{"t": 3.0, "mao": [0.18, 0.12, 0.16], "lamina": [20, 0, 0], "escudo": [-0.16, 0.16, 0.14], "face": [-30, 0, 0], "tronco": [8, -10, 0], "corpo": [-0.01, 0.05]}],
	"perna_cede": [
		{"t": 0.0},
		{"t": 0.4, "mao": [0.28, 0.24, 0.1], "lamina": [60, 0, 0], "escudo": [-0.2, 0.12, 0.12], "face": [-40, 0, 0], "tronco": [30, 16, -12], "pe_e": [-0.08, 0, 0.16], "pe_d": [0.1, 0.02, -0.26], "corpo": [-0.02, 0.17]},
		{"t": 1.5, "mao": [0.24, 0.02, 0.2], "lamina": [30, -40, 0], "tronco": [36, 10, -8], "pe_d": [0.1, 0.03, -0.3], "corpo": [-0.02, 0.23]},
		{"t": 3.0, "mao": [0.16, 0.1, 0.18], "lamina": [10, 0, 0], "escudo": [-0.13, 0.16, 0.17], "face": [-20, 0, 0], "tronco": [14, -4, 0], "pe_d": [0.08, 0, -0.14], "corpo": [0, 0.07]}],
	"guarda_rompida": [
		{"t": 0.0, "escudo": [-0.05, 0.2, 0.24], "face": [0, 0, 0]},
		{"t": 0.4, "mao": [0.3, 0.2, -0.06], "lamina": [120, -10, 0], "escudo": [-0.3, 0.06, 0.02], "face": [-119, 0, -40], "tronco": [-26, 24, -10], "pe_e": [-0.09, 0.02, 0.06], "pe_d": [0.1, 0, -0.26], "corpo": [-0.12, 0.08]},
		{"t": 1.4, "mao": [0.28, 0.08, 0.02], "lamina": [80, -40, 0], "escudo": [-0.27, 0.02, 0.06], "face": [-106, 0, -25], "tronco": [18, 26, -6], "corpo": [-0.08, 0.14]},
		{"t": 3.0, "mao": [0.18, 0.1, 0.16], "lamina": [20, 0, 0], "escudo": [-0.16, 0.15, 0.14], "face": [-30, 0, 0], "tronco": [10, 4, 0], "pe_e": [-0.06, 0, 0.12], "pe_d": [0.08, 0, -0.14], "corpo": [-0.01, 0.06]}],
}

## Por nome: [momentos, poses, velocidades].
static var _prontos: Dictionary[String, Array] = {}


## A pose em qualquer momento, de 0 a 3. A curva passa por todos os quadros sem trancos.
static func pose(nome: String, momento: float) -> PackedFloat32Array:
	if not _prontos.has(nome):
		_preparar(nome)
	var tempos: PackedFloat32Array = _prontos[nome][0]
	var poses: Array = _prontos[nome][1]
	var velocidades: Array = _prontos[nome][2]
	var i := 0
	while i < tempos.size() - 2 and momento > tempos[i + 1]:
		i += 1
	var trecho := tempos[i + 1] - tempos[i]
	var u := clampf((momento - tempos[i]) / trecho, 0.0, 1.0)
	var u2 := u * u
	var u3 := u2 * u
	var de := 2.0 * u3 - 3.0 * u2 + 1.0
	var sai := (u3 - 2.0 * u2 + u) * trecho
	var chega := (u3 - u2) * trecho
	var antes: PackedFloat32Array = poses[i]
	var depois: PackedFloat32Array = poses[i + 1]
	var v_antes: PackedFloat32Array = velocidades[i]
	var v_depois: PackedFloat32Array = velocidades[i + 1]
	var saida := PackedFloat32Array()
	saida.resize(TAMANHO)
	for k in TAMANHO:
		saida[k] = antes[k] * de + v_antes[k] * sai + depois[k] * (1.0 - de) + v_depois[k] * chega
	return saida


static func _preparar(nome: String) -> void:
	var tempos := PackedFloat32Array()
	var poses: Array[PackedFloat32Array] = []
	var atual := PackedFloat32Array()
	atual.resize(TAMANHO)
	_anotar(atual, GUARDA)
	for quadro: Dictionary in MOVIMENTOS[nome]:
		_anotar(atual, quadro)
		tempos.append(quadro["t"])
		poses.append(atual.duplicate())
	var velocidades: Array[PackedFloat32Array] = []
	for i in poses.size():
		var v := PackedFloat32Array()
		v.resize(TAMANHO)
		if i > 0 and i < poses.size() - 1:
			for k in TAMANHO:
				v[k] = _velocidade(
					(poses[i][k] - poses[i - 1][k]) / (tempos[i] - tempos[i - 1]),
					(poses[i + 1][k] - poses[i][k]) / (tempos[i + 1] - tempos[i]))
		velocidades.append(v)
	_prontos[nome] = [tempos, poses, velocidades]


## Média harmônica: onde o movimento muda de sentido ele para, e nunca passa do quadro desenhado.
static func _velocidade(antes: float, depois: float) -> float:
	if antes * depois <= 0.0:
		return 0.0
	return 2.0 * antes * depois / (antes + depois)


static func _anotar(pose_atual: PackedFloat32Array, quadro: Dictionary) -> void:
	for campo: String in quadro:
		if campo == "t":
			continue
		var valores: Array = quadro[campo]
		for i in valores.size():
			pose_atual[CAMPOS[campo] + i] = valores[i]
