class_name RoteiroDeVozes
## Tudo o que é dito em voz alta no jogo, com uma chave para cada fala: "cena/fala". A chave é também o caminho do
## arquivo de áudio, dentro de audio/vozes/. Quem criar uma cena nova com falas acrescenta aqui o texto dela.

const COMUM := "comum"
## Zoé é muda nesta conversa, e o "?" da sentinela não é palavra.
const SEM_VOZ: Array[String] = ["sob_o_manto/sem_voz"]


static func todas() -> Dictionary[String, Dictionary]:
	var falas: Dictionary[String, Dictionary] = {}
	_juntar(falas, "casa", FalasCasa.FALAS)
	_juntar(falas, "padre", FalasPadre.FALAS)
	_juntar(falas, "treino", FalasTreino.FALAS)
	falas["treino/oh"] = FalasTreino.OH
	falas["treino/riso"] = FalasTreino.RISO
	_juntar(falas, "mercado", FalasMercado.todas())
	_juntar(falas, "sob_o_manto", FalasSobOManto.FALAS)
	_juntar(falas, "sob_o_manto", FalasSobOManto.CONVERSAS)
	_juntar(falas, "casa_do_prefeito", FalasCasaDoPrefeito.FALAS)
	_juntar(falas, "esconderijo", FalasEsconderijo.FALAS)
	_juntar(falas, "esconderijo", FalasEsconderijo.BALOES)
	_juntar(falas, "lampadas", FalasLampadas.FALAS)
	for id: String in ["um", "duas", "tres"]:
		falas["lampadas/" + id] = FalasLampadas.BALOES[id]
	_juntar(falas, "denuncia", FalasDenuncia.FALAS)
	_numerar(falas, "denuncia/murmurio", CenaDenuncia.MURMURIO)
	_juntar(falas, "flechas", FalasFlechas.FALAS)
	falas["flechas/derrota"] = FalasFlechas.DO_ANJO
	_juntar(falas, "casa_de_irene", FalasCasaDeIrene.FALAS)
	_juntar(falas, "degraus", FalasDegraus.FALAS)
	falas["degraus/derrota"] = FalasDegraus.DO_ANJO
	_juntar(falas, "o_fim", FalasOFim.FALAS)
	_juntar(falas, "lucina", FalasLucina.FALAS)
	_numerar(falas, "comum/derrota", CenaDeFase.DO_ANJO)
	falas["comum/quem_vem"] = CenaDeLuta.AO_VER
	_numerar(falas, "comum/tonto", CenaDeLuta.TONTO)
	_numerar(falas, "comum/rendido", CenaDeLuta.RENDIDO)
	falas["comum/no_chao"] = CenaDeLuta.NO_CHAO
	for cena in Narracoes.TEXTOS:
		for id: String in Narracoes.TEXTOS[cena]:
			_numerar(falas, "%s/narrador_%s" % [cena, id], Narracoes.paginas(cena, id))
	for chave in SEM_VOZ:
		falas.erase(chave)
	return falas


static func _juntar(falas: Dictionary[String, Dictionary], cena: String, textos: Dictionary) -> void:
	for id: String in textos:
		falas["%s/%s" % [cena, id]] = textos[id]


static func _numerar(falas: Dictionary[String, Dictionary], nome: String, textos: Array[Dictionary]) -> void:
	for i in textos.size():
		falas["%s_%d" % [nome, i + 1]] = textos[i]
