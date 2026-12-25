class_name CenaFlechas
extends CenaDeLuta
## Cena S6 da fase de São Sebastião: "As flechas". Valente o amarra à estaca, e os arqueiros atiram dos dois lados.
## Primeiro o jogador trava o corpo na hora de cada flecha; na última leva, só resta não desmaiar.
## Do martírio das flechas, dos soldados e do campo fala a Paixão. Valente e as conversas são criação.

enum Parte { AMARRAR, LEVAS, ULTIMA, ESCURO }

## Quantas flechas, o tempo em que o círculo se fecha e a pausa antes da próxima.
const LEVAS: Array[Vector3] = [Vector3(4, 1.5, 0.9), Vector3(5, 1.15, 0.6), Vector3(4, 0.9, 0.4)]
## Quanto antes ou depois do instante certo ainda vale.
const FOLGA := 0.24
const ATRASO_DO_IMPACTO := 0.1
const DANO_TRAVADO := 2
const DANO_FUNDO := 7
const ARQUEIROS := 5
## A última leva: quanto dura, quanto ele perde por segundo no começo e no fim, e quanto cada toque segura.
const RESISTIR := 9.0
const PERDE := Vector2(14, 23)
const TOQUE := 5.0
const SEGURANDO := 24.0
const VIDA_NA_ULTIMA := 48.0
## Segundos que faltam para a flecha chegar; negativo quando não há flecha.
var falta := -1.0
var acertos := 0
var resistindo := false
var cravadas: Array[FlechaCravada] = []

var _arqueiros: Array[Cidadao] = []
var _circulo: CirculoDeTempo
var _forca := 0.0
var _desmaiou := false


func _quantas_partes() -> int:
	return Parte.size()


func _tomadas() -> Dictionary:
	return {
		"Campo": [Vector3(-13.5, 0.75, 9.5), Vector3(1.6, 2.7, -4.0), 52.0],
		"No": [Vector3(-2.1, 1.55, 0.75), Vector3(-0.22, 1.35, -0.2), 38.0],
		"Rosto": [Vector3(-1.0, 1.5, 1.35), Vector3(0.05, 1.45, -0.1), 34.0],
		"Afasta": [Vector3(-2.6, 1.7, 3.6), Vector3(1.4, 1.25, -1.0), 46.0],
		"Cordas": [Vector3(6.6, 1.5, 8.2), Vector3(8.8, 1.35, 3.6), 44.0],
		"Leva0": [Vector3(0.5, 1.9, 5.6), Vector3(0, 0.95, 0.4), 44.0],
		"Leva1": [Vector3(-0.9, 1.7, 4.6), Vector3(0, 1.0, 0.3), 42.0],
		"Leva2": [Vector3(0.7, 1.6, 3.7), Vector3(0, 1.1, 0.1), 42.0],
		"Resistir": [Vector3(0.1, 1.55, 2.5), Vector3(0, 1.32, 0), 40.0],
		"Sombra": [Vector3(0.4, 6.4, 7.2), Vector3(0.0, 0.0, 2.7), 46.0],
	}


# Preparação


func _exit_tree() -> void:
	super()
	Impacto.detalhado = false


func _montar_cena() -> void:
	Impacto.detalhado = true
	var boneco := santo.boneco
	boneco.vestir_manto(false)
	boneco.mostrar_cinto(false)
	boneco.amarrado = 1.0
	santo.reaparecer(Vector3(0, 0.02, 0))
	santo.direcao = 1.0
	boneco.rotation.y = -PI
	_folego.get_parent().visible = false
	_icones.visible = false
	_pessoa("Valente", Vector3(-0.5, 0, -0.5) if parte == Parte.AMARRAR else Vector3(4.4, 0, -6.0), -PI / 2 - 0.7 if parte == Parte.AMARRAR else PI)
	for i in ARQUEIROS * 2:
		var arqueiro := Elenco.soldado(24 + i)
		arqueiro.arco = true
		var lado := -1.0 if i < ARQUEIROS else 1.0
		arqueiro.position = Vector3(lado * (8.6 + 0.35 * (i % 2)), 0, 1.2 + 1.25 * (i % ARQUEIROS))
		add_child(arqueiro)
		arqueiro.rotation.y = atan2(arqueiro.position.x, arqueiro.position.z)
		_arqueiros.append(arqueiro)
	var oficial := Elenco.soldado(47)
	oficial.gorro = false
	oficial.elmo = true
	oficial.position = Vector3(6.2, 0, -1.6)
	add_child(oficial)
	oficial.rotation.y = PI / 2 + 0.5
	pessoas["Oficial"] = oficial
	_corda_na_estaca()
	_circulo = CirculoDeTempo.new()
	_circulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_circulo.alvo = boneco.posicao_do_peito
	$Tela.add_child(_circulo)
	$Tela.move_child(_circulo, 0)
	# Quem começa no meio já encontra as flechas das levas anteriores.
	if parte >= Parte.ULTIMA:
		for i in _flechas_antes_da(2 if parte == Parte.ULTIMA else 3):
			_cravar(i, _nova_flecha(), 0.35)


func _flechas_antes_da(leva: int) -> int:
	var total := 0
	for i in leva:
		total += int(LEVAS[i].x)
	return total


func _corda_na_estaca() -> void:
	for y: float in [0.86, 0.89, 0.92, 0.96, 0.99]:
		var volta := MeshInstance3D.new()
		var anel := TorusMesh.new()
		anel.inner_radius = 0.14
		anel.outer_radius = 0.164
		anel.rings = 28
		anel.ring_segments = 8
		anel.material = CorpoModelado.material("corda")
		volta.mesh = anel
		volta.position = Vector3(0, y, -0.16)
		volta.rotation = Vector3(0.05 * sin(y * 90.0), 0, 0.06 * cos(y * 70.0))
		add_child(volta)


func _tinta(cor: Color) -> StandardMaterial3D:
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = cor
	tinta.roughness = 0.9
	return tinta


func _texto_da_fala(id: String) -> Dictionary:
	return FalasFlechas.FALAS[id]


func _dica(id: String) -> Dictionary:
	return FalasFlechas.DICAS[id]


func _tocar_partes() -> void:
	var inicio := parte
	_ambiente("casa_vento", -20.0)
	if inicio <= Parte.AMARRAR:
		await _amarrar()
	else:
		_clarear(0.6)
	if inicio <= Parte.LEVAS:
		await _levas()
	if inicio <= Parte.ULTIMA:
		await _ultima()
	await _no_escuro()


# O último nó


func _amarrar() -> void:
	_comecar_parte(Parte.AMARRAR, "amarrar")
	_cortar_para("Campo")
	var valente := pessoas["Valente"]
	var boneco := santo.boneco
	valente.segurando = 1.0
	valente.inclinacao = -14.0
	valente.mudar_humor(0.7, 0.1)
	_clarear(2.6)
	await _esperar(3.0)
	await _ver("No", 4.2)
	await _falar(valente, "diga_que_queimou", 0.7)
	boneco.olhar(Vector3(-1.2, 1.5, 0.5))
	await _falar(boneco, "voce_ia_ver", 0.8)
	_som("quartel_fivela", -14.0)
	valente.posar_para({"inclinacao": -22.0}, 0.3)
	await _esperar(0.8)
	valente.posar_para({"inclinacao": -8.0}, 0.6)
	await _ver("Rosto", 2.0)
	await _falar(valente, "naquela_escada", 0.6)
	await _falar(boneco, "ja_sabia", 1.2)
	boneco.olhar(null)
	valente.posar_para({"segurando": 0.0, "inclinacao": 0.0}, 0.6)
	_mandar(valente, [Vector3(-0.9, 0, -1.3), Vector3(1.8, 0, -3.4), Vector3(4.4, 0, -6.0)], 1.15, Vector3(4.6, 0, -12.0))
	await _ver("Afasta", 2.6)
	await _esperar(1.6)
	for i in ARQUEIROS:
		_esticar(_arqueiros[ARQUEIROS + i], 2.6)
	_som("quartel_arco", -9.0)
	await _ver("Cordas", 2.6)
	await _esperar(1.0)
	for arqueiro in _arqueiros:
		arqueiro.posar_para({"puxando": 0.0}, 0.8)
	marcou.emit("cordas")


func _esticar(arqueiro: Cidadao, duracao: float) -> void:
	arqueiro.create_tween().set_trans(Tween.TRANS_SINE).tween_property(arqueiro, "puxando", 1.0, duracao)


# Tempo certo


func _levas() -> void:
	_comecar_parte(Parte.LEVAS, "levas")
	await _ver("Leva0", 2.6)
	if _tem_narracao("firme"):
		await _narrar("firme")
	_barras.visible = true
	_barras.modulate.a = 0.0
	create_tween().tween_property(_barras, "modulate:a", 1.0, 1.0)
	painel.mostrar("", "interagir", _dica("tempo_certo"))
	await _esperar(1.4)
	await _uma_leva(0)
	painel.esconder()
	await _ver("Leva1", 2.2)
	await _uma_leva(1)
	_olhar_a_sombra()
	await _esperar(5.0)


## A sombra no chão já parece a da escultura da catedral.
func _olhar_a_sombra() -> void:
	_camera.mover(tomada("Sombra"), 2.6)


func _uma_leva(qual: int) -> void:
	var leva := LEVAS[qual]
	marcou.emit("leva_%d" % qual)
	for i in int(leva.x):
		await _uma_flecha(leva.y)
		await _esperar(leva.z)


func _uma_flecha(fechar: float) -> void:
	var numero := cravadas.size()
	var arqueiro := _de_quem(numero)
	arqueiro.puxando = 0.0
	_esticar(arqueiro, fechar * 0.7)
	_som("quartel_arco", -7.0)
	var tempo := 0.0
	var apertou := false
	var travou := false
	var flecha: FlechaCravada = null
	while tempo < fechar + ATRASO_DO_IMPACTO:
		falta = fechar - tempo
		_circulo.mostrar(tempo / fechar)
		if not apertou and Input.is_action_just_pressed("interagir"):
			apertou = true
			travou = absf(falta) <= FOLGA
			_circulo.responder(travou)
			if travou:
				santo.boneco.posar_para({"inclinacao": 5.0}, 0.08)
		if flecha == null and tempo > fechar + ATRASO_DO_IMPACTO - 0.3:
			flecha = _disparar(arqueiro, numero, 0.3)
		await get_tree().process_frame
		tempo += get_process_delta_time()
	falta = -1.0
	_circulo.esconder()
	_cravar(numero, flecha, 0.42 if travou else 0.2)
	_sentir(travou, numero)


func _sentir(travou: bool, numero: int) -> void:
	if travou:
		acertos += 1
	var boneco := santo.boneco
	var lado := _lado_da(numero)
	santo.vida = maxi(santo.vida - (DANO_TRAVADO if travou else DANO_FUNDO), 12)
	_som("fase_flecha", -6.0 if travou else -1.0)
	boneco.levar_pancada(0.35 if travou else 1.1)
	Impacto.tremer(0.08 if travou else 0.28)
	Impacto.espirrar(boneco.posicao_do_peito(), Impacto.SANGUE, 5 if travou else 14, -lado)
	boneco.posar_para({"inclinacao": -4.0 if travou else -12.0, "desfalecido": 0.3 * (1.0 - float(santo.vida) / santo.estilo.vida)}, 0.35)
	boneco.mudar_humor(-0.5 if travou else -1.0, 0.1)
	if travou:
		_som("fase_sopro", -14.0)
	marcou.emit("travou" if travou else "entrou_fundo")


# As flechas


func _lado_da(numero: int) -> float:
	return -1.0 if numero % 2 == 0 else 1.0


func _de_quem(numero: int) -> Cidadao:
	return _arqueiros[(numero / 2 * 2) % ARQUEIROS + (0 if _lado_da(numero) < 0.0 else ARQUEIROS)]


func _nova_flecha() -> FlechaCravada:
	var flecha := FlechaCravada.new()
	add_child(flecha)
	return flecha


func _ferida(numero: int) -> Vector3:
	return FlechaCravada.ferida(santo.boneco, numero)


func _disparar(arqueiro: Cidadao, numero: int, duracao: float) -> FlechaCravada:
	arqueiro.puxando = 0.0
	var flecha := _nova_flecha()
	var de := arqueiro.position + Vector3(0, 1.36, 0)
	flecha.position = de
	flecha.look_at(_ferida(numero))
	flecha.voar(_ferida(numero) + flecha.basis.z * 0.4, duracao)
	return flecha


func _cravar(numero: int, flecha: FlechaCravada, fora: float) -> void:
	flecha.cravar(santo.boneco, numero, _de_quem(numero).position + Vector3(0, 1.36, 0), fora)
	cravadas.append(flecha)


func _tirar_flechas_depois_de(quantas: int) -> void:
	while cravadas.size() > quantas:
		cravadas.pop_back().queue_free()


# A última leva


## Quem falha volta daqui, e não do começo.
func _ultima() -> void:
	_comecar_parte(Parte.ULTIMA, "ultima")
	_barras.visible = true
	var antes := _flechas_antes_da(2)
	while true:
		santo.vida = maxi(santo.vida, int(VIDA_NA_ULTIMA) + 20)
		await _ver("Leva2", 1.8)
		await _uma_leva(2)
		if await _resistir():
			break
		await _cair_a_cabeca()
		_parar_ambiente("fase_respiracao")
		await _ouvir_o_anjo(FalasFlechas.DO_ANJO)
		_tirar_flechas_depois_de(antes)
		santo.boneco.desfalecido = 0.2
		santo.boneco.inclinacao = 0.0
		_cortina.color.a = 1.0
		_clarear(0.8)
		marcou.emit("recomeca_ultima")
	await _cair_a_cabeca()
	_barras.visible = false


## Os dois lados atiram juntos e sem ritmo. Cada toque o segura acordado; parar de tocar é desmaiar.
func _resistir() -> bool:
	_camera.mover(tomada("Resistir"), RESISTIR + 1.0)
	_ambiente("fase_respiracao", -4.0)
	var segurar := Ajustes.segurar_para_resistir
	painel.mostrar("", "interagir", _dica("resistir_segurando" if segurar else "resistir"))
	_forca = maxf(santo.vida, VIDA_NA_ULTIMA)
	_desmaiou = false
	resistindo = true
	marcou.emit("resistir")
	for arqueiro in _arqueiros:
		_esticar(arqueiro, 0.5)
	var tempo := 0.0
	var proxima := 0.7
	while tempo < RESISTIR:
		var delta := get_process_delta_time()
		tempo += delta
		# A primeira leva junta ainda está no ar: ele tem um instante para entender o botão.
		if tempo > 1.2:
			_forca -= lerpf(PERDE.x, PERDE.y, tempo / RESISTIR) * delta
		if segurar and Input.is_action_pressed("interagir"):
			_forca += SEGURANDO * delta
		elif not segurar and Input.is_action_just_pressed("interagir"):
			_forca += TOQUE
			santo.boneco.levar_pancada(-0.12)
		_forca = minf(_forca, santo.estilo.vida)
		santo.vida = maxi(ceili(_forca), 0)
		santo.boneco.desfalecido = lerpf(0.75, 0.15, clampf(_forca / 70.0, 0.0, 1.0))
		if _forca <= 0.0:
			_desmaiou = true
			break
		if tempo > proxima and tempo < RESISTIR - 0.7 and cravadas.size() < FlechaCravada.FERIDAS.size():
			proxima = tempo + randf_range(0.35, 1.25)
			_flecha_solta()
		await get_tree().process_frame
	resistindo = false
	painel.esconder()
	marcou.emit("desmaiou" if _desmaiou else "resistiu")
	return not _desmaiou


func _flecha_solta() -> void:
	var numero := cravadas.size()
	var arqueiro := _de_quem(numero)
	_som("quartel_arco", -12.0)
	var flecha := _disparar(arqueiro, numero, 0.28)
	# Reserva o lugar, para duas flechas no ar não entrarem no mesmo ponto.
	cravadas.append(flecha)
	await _esperar(0.28)
	if not is_instance_valid(flecha) or flecha.is_queued_for_deletion():
		return
	cravadas.erase(flecha)
	_cravar(numero, flecha, 0.24)
	_som("fase_flecha", -3.0)
	santo.boneco.levar_pancada(0.8)
	Impacto.tremer(0.2)
	Impacto.espirrar(santo.boneco.posicao_do_peito(), Impacto.SANGUE, 9, -_lado_da(numero))
	_esticar(arqueiro, 0.4)


func _cair_a_cabeca() -> void:
	for arqueiro in _arqueiros:
		arqueiro.posar_para({"puxando": 0.0}, 0.9)
	pessoas["Oficial"].estender_braco(0.9, 0.4)
	_circulo.esconder()
	santo.boneco.posar_para({"desfalecido": 1.0, "inclinacao": -16.0}, 1.4)
	if _desmaiou:
		await _escurecer(1.8)
		return
	_ambiente("fase_respiracao", -14.0, 1.5)
	await _esperar(1.6)
	await _ver("Sombra", 4.0)
	marcou.emit("sombra")
	await _esperar(2.4)
	await _escurecer(3.0)


# No escuro


## A tela preta dura mais do que é confortável. Um fio de respiração continua, quase fora do alcance do ouvido.
func _no_escuro() -> void:
	_comecar_parte(Parte.ESCURO, "escuro")
	_cortina.color.a = 1.0
	_barras.visible = false
	_ambiente("casa_vento", -60.0, 2.0)
	_ambiente("fase_respiracao", -31.0, 1.0)
	await _esperar(7.0)
	await _falar(null, "acabou", 4.0)
	await _falar(null, "nao_foi_assim", 1.6)
	await _falar(null, "entao_espere", 0.0)
	await _esperar(5.0)
