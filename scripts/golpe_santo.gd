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
