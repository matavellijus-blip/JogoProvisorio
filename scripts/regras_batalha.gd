class_name RegrasBatalha
extends Resource
## Números da batalha de Joana. Abra estilos/batalhas/*.tres no Godot e mude no Inspetor.
## A vida de cada soldado vai de 0 a 1, e os danos usam a mesma medida.

@export_group("Linha de batalha")
## Distância do centro até o marco de vitória ou de derrota, em metros.
@export var meio_campo := 24.0
@export var velocidade_linha := 0.4
## Quanto cada companhia é puxada de volta para perto das outras.
@export var coesao := 0.02
## Quanto o golpe inglês cresce por minuto.
@export var pressao_por_minuto := 0.02

## Quem está perdendo terreno luta com mais força (e quem ganha, com menos). 0 desliga.
@export var resistencia := 0.15

@export_group("Tropas")
@export var franceses_por_companhia := 7
@export var ingleses_por_companhia := 8
@export var dano_frances := 0.12
@export var dano_ingles := 0.15
@export var intervalo_golpe := 1.5
## Segundos para chegar cada homem novo.
@export var reforco_frances := 2.2
@export var reforco_ingles := 2.0
@export var corrida := 5.0

@export_group("Investida inglesa")
@export var intervalo_investida := 7.0
@export var aviso_investida := 1.8
@export var duracao_investida := 6.0
@export var bonus_investida := 2.6
@export var duracao_cansaco := 5.0
## Quanto os ingleses cansados sofrem a mais.
@export var fraqueza_cansaco := 1.2

## Investida que encontra a defesa pronta: dura menos e cansa mais.
@export var duracao_repelida := 2.5
@export var cansaco_repelida := 8.0
## Ferida de cada inglês que investe contra a defesa pronta.
@export var choque_repelida := 0.35

@export_group("Estandarte")
## Alcance das bênçãos para cada lado de Joana, em metros.
@export var alcance := 5.0
## Tempo parada com o estandarte erguido antes de a bênção sair.
@export var tempo_erguer := 0.45
## Depois de cada bênção, as outras também esperam este tempo: é preciso escolher.
@export var recarga_comum := 3.0
## Parte da recarga que sobra quando a bênção atende ao sinal de uma companhia.
@export var recarga_certeira := 0.5
@export var cura := 0.6
@export var recarga_vida := 16.0
@export var duracao_defesa := 7.0
## Parte do dano que ainda passa com a defesa.
@export var protecao := 0.65
## O mesmo, contra uma investida.
@export var protecao_investida := 0.15
@export var recarga_defesa := 14.0
@export var duracao_dano := 6.0
@export var bonus_dano := 1.25
## Dano com o estandarte contra ingleses cansados, no lugar dos dois bônus separados.
@export var bonus_dano_certeiro := 3.2
@export var recarga_dano := 14.0
## Efeito de só estar perto, sem usar bênção nenhuma.
@export var bonus_presenca := 1.08

@export_group("Cavalaria francesa")
@export var recarga_cavalaria := 40.0
@export var dano_cavalaria := 0.95

@export_group("Joana")
@export var vida := 100.0
@export var galope := 9.0
@export var arranque := 15.0
@export var freada := 20.0
@export var duracao_esquiva := 0.5
@export var recarga_esquiva := 1.1
## Vida que ela recupera junto com a tropa.
@export var cura_propria := 10.0

@export_group("Perigos")
@export var intervalo_flechas := 11.0
@export var aviso_flechas := 1.3
@export var metade_flechas := 3.0
@export var dano_flechas := 12.0
@export var dano_flecha_tropa := 0.12
@export var intervalo_cavaleiro := 26.0
@export var aviso_cavaleiro := 1.6
@export var velocidade_cavaleiro := 16.0
@export var dano_cavaleiro := 24.0
@export var intervalo_lancada := 8.0
@export var aviso_lancada := 0.75
@export var alcance_lancada := 1.9
@export var dano_lancada := 8.0
