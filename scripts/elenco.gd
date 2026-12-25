class_name Elenco
extends RefCounted
## A cara e a roupa de cada pessoa da fase de São Sebastião, para ela ser a mesma em todas as cenas.
## "modelo" é o arquivo do corpo, em arte/modelos/personagens.

const LINHO := Color(0.85, 0.82, 0.76)
const TUNICA_DA_GUARDA := Color(0.84, 0.81, 0.74)
const MANTO_DA_GUARDA := Color(0.5, 0.39, 0.2)
const PURPURA := Color(0.36, 0.12, 0.26)

const CORPOS := "res://arte/modelos/personagens/%s.glb"

const PESSOAS: Dictionary[String, Dictionary] = {
	"Tranquilino": {"modelo": "povo/velho", "altura": 1.68, "cor_pele": Color(0.7, 0.55, 0.46), "cor_roupa": LINHO, "cor_cabelo": Color(0.82, 0.81, 0.79), "barba": true, "listras": true, "comprida": true, "manto": true, "cor_manto": Color(0.36, 0.2, 0.22)},
	"Marcos": {"modelo": "povo/homem_a", "altura": 1.74, "cor_roupa": Color(0.7, 0.66, 0.56), "cor_pele": Color(0.7, 0.54, 0.44), "cor_cabelo": Color(0.22, 0.15, 0.1), "barba": true, "listras": true},
	"Marceliano": {"modelo": "povo/homem_a", "altura": 1.74, "cor_roupa": Color(0.56, 0.6, 0.62), "cor_pele": Color(0.7, 0.54, 0.44), "cor_cabelo": Color(0.22, 0.15, 0.1), "barba": true, "listras": true},
	"Nicostrato": {"modelo": "povo/homem_c", "altura": 1.7, "cor_pele": Color(0.68, 0.52, 0.42), "cor_roupa": Color(0.8, 0.74, 0.6), "cor_cabelo": Color(0.4, 0.36, 0.32), "barba": true, "listras": true, "manto": true, "cor_manto": Color(0.4, 0.3, 0.34)},
	"Zoe": {"modelo": "povo/mulher_a", "altura": 1.6, "cor_pele": Color(0.72, 0.56, 0.45), "cor_roupa": Color(0.46, 0.52, 0.42), "cor_cabelo": Color(0.28, 0.18, 0.12), "comprida": true, "cabelo_longo": true, "veu": true, "cor_veu": Color(0.8, 0.72, 0.56)},
	"Tiburcio": {"modelo": "povo/homem_a", "altura": 1.77, "cor_pele": Color(0.7, 0.54, 0.44), "cor_roupa": Color(0.62, 0.55, 0.36), "cor_cabelo": Color(0.2, 0.14, 0.1), "listras": true},
	"Torquato": {"modelo": "povo/homem_c", "altura": 1.71, "cor_pele": Color(0.74, 0.6, 0.5), "cor_roupa": Color(0.5, 0.3, 0.26), "cor_cabelo": Color(0.42, 0.24, 0.14), "barba": true, "manto": true, "cor_manto": Color(0.3, 0.3, 0.24)},
	"Castulo": {"modelo": "povo/velho", "altura": 1.66, "cor_pele": Color(0.68, 0.53, 0.43), "cor_roupa": Color(0.66, 0.6, 0.46), "cor_cabelo": Color(0.74, 0.72, 0.68), "barba": true, "comprida": true},
	"Irene": {"modelo": "povo/mulher_b", "altura": 1.61, "cor_pele": Color(0.7, 0.55, 0.45), "cor_roupa": Color(0.36, 0.42, 0.52), "cor_cabelo": Color(0.46, 0.4, 0.36), "comprida": true, "cabelo_longo": true, "veu": true, "cor_veu": Color(0.86, 0.82, 0.74)},
	"Lucina": {"modelo": "povo/mulher_c", "altura": 1.63, "cor_pele": Color(0.73, 0.58, 0.48), "cor_roupa": Color(0.55, 0.36, 0.36), "cor_cabelo": Color(0.34, 0.24, 0.18), "comprida": true, "cabelo_longo": true, "veu": true, "cor_veu": Color(0.62, 0.5, 0.42)},
	"Fabiano": {"modelo": "povo/homem_b", "altura": 1.73, "cor_pele": Color(0.74, 0.58, 0.48), "cor_roupa": Color(0.88, 0.86, 0.8), "cor_cabelo": Color(0.3, 0.24, 0.2), "comprida": true, "listras": true, "manto": true, "cor_manto": Color(0.6, 0.56, 0.5)},
	"Diocleciano": {"louros": true, "poeira": 0.0, "modelo": "povo/diocleciano", "altura": 1.76, "cor_pele": Color(0.68, 0.52, 0.42), "cor_roupa": PURPURA, "cor_cabelo": Color(0.5, 0.48, 0.46), "barba": true, "comprida": true, "listras": true, "manto": true, "cor_manto": Color(0.72, 0.56, 0.2)},
	"Maximiano": {"louros": true, "poeira": 0.0, "modelo": "povo/maximiano", "altura": 1.8, "cor_pele": Color(0.66, 0.5, 0.4), "cor_roupa": PURPURA, "cor_cabelo": Color(0.34, 0.26, 0.2), "barba": true, "comprida": true, "manto": true, "cor_manto": Color(0.66, 0.5, 0.2)},
	"Valente": {"modelo": "soldados/valente", "altura": 1.8, "cor_pele": Color(0.66, 0.5, 0.39), "cor_roupa": Color(0.84, 0.8, 0.72), "cor_cabelo": Color(0.2, 0.14, 0.1), "barba": true, "manto": true, "cor_manto": Color(0.52, 0.4, 0.2), "soldado": true, "cor_escudo": Color(0.56, 0.2, 0.16)},
	"Homem": {"modelo": "povo/homem_b", "altura": 1.7, "cor_pele": Color(0.66, 0.5, 0.4), "cor_roupa": Color(0.5, 0.46, 0.38), "cor_cabelo": Color(0.32, 0.26, 0.22), "barba": true, "comprida": true},
	"Mercador": {"modelo": "povo/homem_c", "altura": 1.69, "cor_pele": Color(0.56, 0.4, 0.3), "cor_roupa": Color(0.7, 0.5, 0.26), "cor_cabelo": Color(0.14, 0.11, 0.1), "barba": true, "avental": true},
	"Sebastiao": {"modelo": "soldados/sebastiao_de_tunica", "altura": 1.76, "cor_pele": Color(0.68, 0.53, 0.43), "cor_roupa": Color(0.86, 0.84, 0.78), "cor_cabelo": Color(0.47, 0.46, 0.45), "barba": true, "cor_manto": Color(0.38, 0.46, 0.54)},
}


static func criar(nome: String) -> Cidadao:
	var quem: Cidadao = (load("res://cenas/cidadao.tscn") as PackedScene).instantiate()
	vestir(quem, nome)
	quem.name = nome
	return quem


## Só o que o corpo tem: um Combatente comum não usa véu nem túnica comprida.
static func vestir(quem: Combatente, nome: String) -> void:
	for parte: String in PESSOAS[nome]:
		if parte == "modelo":
			quem.modelo = load(CORPOS % PESSOAS[nome][parte])
		elif parte in quem:
			quem.set(parte, PESSOAS[nome][parte])


## Gente sem nome, sempre a mesma para o mesmo número.
static func desconhecido(numero: int, crianca := false) -> Cidadao:
	var quem: Cidadao = (load("res://cenas/cidadao.tscn") as PackedScene).instantiate()
	Cidadao.dar_aparencia(quem, numero)
	if crianca:
		quem.crianca = true
		quem.barba = false
		quem.altura = 1.02 + 0.09 * (numero % 3)
		quem.modelo = load(CORPOS % ("povo/menina" if quem.cabelo_longo else "povo/menino"))
	return quem


## Soldado de serviço, com a espada na bainha. O mesmo rosto da turma do quartel para o mesmo número.
static func soldado(numero: int) -> Cidadao:
	var quem: Cidadao = (load("res://cenas/cidadao.tscn") as PackedScene).instantiate()
	fardar(quem, numero)
	quem.soldado = true
	quem.bainha = true
	quem.arma = Combatente.Arma.NENHUMA
	quem.escudo = false
	return quem


static func fardar(quem: Combatente, numero: int) -> void:
	TurmaRecrutas.dar_rosto(quem, numero)
	TurmaRecrutas.dar_corpo(quem, numero)
	quem.cor_roupa = TUNICA_DA_GUARDA
	quem.manto = true
	quem.cor_manto = MANTO_DA_GUARDA
	quem.gorro = true
	quem.tamanho_escudo = 1.0
	quem.cor_escudo = Color(0.5, 0.2, 0.17)
