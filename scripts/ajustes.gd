class_name Ajustes
## As escolhas de quem joga, guardadas no computador dele. O menu ainda não existe: por enquanto, só o arquivo.
## A violência reduzida são duas opções separadas, desligadas de início (decisão de Rafael, 22/12/2026).

const ARQUIVO := "user://ajustes.cfg"

## Tira o sangue da fase inteira.
static var sem_sangue := false
## No martírio, a tela escurece antes do primeiro golpe e só volta depois; ficam os sons e as vozes.
static var martirio_escuro := false
## Troca apertar várias vezes por segurar o botão.
static var segurar_para_resistir := false


static func _static_init() -> void:
	var arquivo := ConfigFile.new()
	if arquivo.load(ARQUIVO) != OK:
		return
	sem_sangue = arquivo.get_value("violencia", "sem_sangue", false)
	martirio_escuro = arquivo.get_value("violencia", "martirio_escuro", false)
	segurar_para_resistir = arquivo.get_value("comandos", "segurar_para_resistir", false)


static func salvar() -> void:
	var arquivo := ConfigFile.new()
	arquivo.set_value("violencia", "sem_sangue", sem_sangue)
	arquivo.set_value("violencia", "martirio_escuro", martirio_escuro)
	arquivo.set_value("comandos", "segurar_para_resistir", segurar_para_resistir)
	arquivo.save(ARQUIVO)
