class_name EstiloSanto
extends Resource
## Tudo que diferencia a luta de um santo da de outro. Um arquivo .tres por santo em estilos/santos.

@export var nome := "Padrão"
@export var cor := Color(0.3, 0.5, 0.85)
@export var vida := 100
@export var golpes: Array[GolpeSanto] = []
@export var alcance := Vector3(1.9, 1.6, 2.0)
## Comprimento da arma no protótipo, em relação à espada padrão.
@export var tamanho_arma := 1.0

@export_group("Movimento")
@export var velocidade := 5.2
@export var velocidade_recuando := 2.8
@export var duracao_esquiva := 0.32
@export var distancia_esquiva := 2.1

@export_group("Folego")
@export var folego := 100.0
@export var recuperacao_folego := 38.0
@export var custo_golpe := 20.0
@export var custo_esquiva := 24.0
@export var custo_bloqueio := 34.0

@export_group("Tecnica")
@export var janela_parry := 0.17
## Multiplica o dano pelas costas ou logo depois de o inimigo errar.
@export var dano_ponto_fraco := 1.0
## Esquivar no instante do golpe desequilibra o inimigo e devolve fôlego.
@export var esquiva_abre_guarda := false
## Aguenta golpes comuns sem interromper o próprio ataque (mas perde vida).
@export var firme_ao_atacar := false
## Vence sem matar: o inimigo larga a arma e se rende.
@export var poupa_inimigos := false
