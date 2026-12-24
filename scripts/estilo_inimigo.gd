class_name EstiloInimigo
extends Resource
## Tudo que diferencia um tipo de inimigo de outro. Um arquivo .tres por tipo em estilos/inimigos.

@export var nome := "Soldado"
@export var cor := Color(0.42, 0.24, 0.24)
@export var escala := 1.0
@export var chefe := false
@export var tem_escudo := false
@export var vida := 100
@export var golpes: Array[GolpeInimigo] = []

@export_group("Movimento")
@export var velocidade_patrulha := 1.3
@export var velocidade_perseguicao := 3.4
@export var distancia_visao := 8.0
@export var distancia_ataque := 2.7
@export var distancia_minima := 1.7
@export var espera_minima := 0.25
@export var espera_maxima := 0.8
## Demora para se virar quando o santo passa para as costas dele.
@export var tempo_virar := 0.25

@export_group("Defesa")
@export var chance_bloqueio := 0.75
@export var chance_emendar := 0.35
## Depois de levar este tanto de cortes seguidos, defende os próximos até o santo variar. Zero = nunca aprende.
@export var cortes_ate_ler := 0
## Tempo do aviso no revide de quem leu o corte, em relação ao aviso normal.
@export var ritmo_do_revide_lido := 0.55
## Chance de saltar para trás ao ver um golpe lento, e revidar em seguida.
@export var chance_recuar := 0.0
## Parte do dano que a armadura absorve de frente (0 a 1).
@export var armadura := 0.0
## Se maior que zero, só cai atordoado depois de acumular este tanto de impacto.
@export var postura := 0.0
## Quanto pesa na tontura dele cada golpe que o santo bloqueia ou apara. Menor que 1: precisa ser cansado aos poucos.
@export var peso_da_defesa := 1.0
@export var tempo_aberto := 1.7
## Dano da execução. Zero mata na hora.
@export var dano_execucao := 0
