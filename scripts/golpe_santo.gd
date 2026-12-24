class_name GolpeSanto
extends Resource
## Um golpe do combo de um santo. Tempos em segundos, ângulos da arma em graus.

@export var preparo := 0.2
@export var ativo := 0.09
@export var fim := 0.34
@export var dano := 40
@export var avanco := 3.5
@export var angulo_inicial := 125.0
@export var angulo_final := -55.0
## Golpe forte interrompe e empurra o inimigo.
@export var forte := false
## Atravessa bloqueio, escudo e armadura.
@export var quebra_guarda := false
## Golpe com o meio do escudo: derruba quem está tonto e só empurra quem não está.
@export var escudo := false

@export_group("Corpo inteiro")
## Nome em MovimentosDeLuta. Vazio: a espada só gira do ângulo inicial ao final.
@export var movimento := ""
## Em que parte do corte a lâmina chega ao alvo: 0 = logo no começo, 1 = no fim.
@export_range(0.0, 1.0) var contato := 0.0
## O que acontece com o corpo de quem leva: nome de uma reação em MovimentosDeLuta.
@export var reacao := ""
## Segundos que o inimigo passa sem reagir.
@export var atordoa := 0.5
## Vem de um jeito que o adversário não espera: quem já lia os cortes perde a leitura.
@export var surpreende := false
## Antes do corte, a borda do escudo bate na arma do outro.
@export var abre_com_escudo := false
## Fôlego gasto. Zero: o custo comum do estilo.
@export var custo := 0.0
