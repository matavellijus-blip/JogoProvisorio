class_name EstiloSanto
extends Resource
## Tudo que diferencia a luta de um santo da de outro. Um arquivo .tres por santo em estilos/santos.

@export var nome := "Padrão"
@export var cor := Color(0.3, 0.5, 0.85)
@export var vida := 100
@export var golpes: Array[GolpeSanto] = []
## Golpes de situação, todos no botão de atacar. Vazio: aquele santo não tem.
@export_group("Golpes de situação")
## Com "baixo" apertado.
@export var golpe_baixo: GolpeSanto
## Segurando o botão.
@export var golpe_carregado: GolpeSanto
## Com a guarda erguida.
@export var golpe_da_guarda: GolpeSanto
## Logo depois de uma esquiva.
@export var golpe_da_esquiva: GolpeSanto
@export_group("")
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
## Arma de madeira: som de treino e nenhum sangue.
@export var arma_de_treino := false

@export_group("Vencer sem matar")
## Golpe que derruba o inimigo tonto. Quem tem este golpe nunca executa ninguém.
@export var golpe_escudo: GolpeSanto
## No lugar do escudo, quando o inimigo tonto está colado nele.
@export var golpe_pomo: GolpeSanto
## Com esta parte da vida, o inimigo já fica tonto só pelo dano.
@export var vida_para_tontear := 0.35
## Com esta parte da vida, ele larga a arma e se rende.
@export var vida_para_render := 0.1
## Quanto cada bloqueio e cada parry enchem a tontura, que vai de 0 a 100.
@export var tontura_bloqueio := 14.0
@export var tontura_parry := 42.0
## Segundos que o inimigo passa tonto, à espera do golpe de escudo.
@export var tempo_tonto := 2.4
