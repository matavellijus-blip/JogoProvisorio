class_name GolpeInimigo
extends Resource
## Um ataque de inimigo. A cor avisa o jogador: amarelo dá para bloquear, vermelho não.

@export var aviso := 0.5
@export var duracao := 0.16
@export var alcance := 2.7
@export var avanco := 7.5
@export var dano := 50
@export var pesado := false
@export var descanso := 0.8
## Quanto maior, mais vezes este golpe é escolhido.
@export var frequencia := 1.0
## Golpes extras em sequência, cada um com aviso curto.
@export var repeticoes := 0
@export var intervalo := 0.22
@export var angulo_arma := 0.0
@export var dispara_virote := false
## O que ele atira é a própria lança.
@export var lanca := false
## Distâncias do santo em que este golpe pode ser escolhido.
@export var de := 0.0
@export var ate := 99.0
## Nome em MovimentosDeLuta, e o da repetição, se houver. Vazio: a arma só sobe e desce.
@export var movimento := ""
@export var movimento_da_repeticao := ""


func cor() -> Color:
	return Color(1.0, 0.08, 0.05) if pesado else Color(1.0, 0.8, 0.15)
