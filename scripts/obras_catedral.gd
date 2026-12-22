class_name ObrasCatedral
extends RefCounted
## As obras da catedral: doze santos principais, seis secretos e três lugares vagos.
## Posições em metros: x para leste a partir da porta, z para sul a partir do meio da nave.
## "modelo" é a arte da obra, com a base no chão e a frente para o sul; sem ele, aparecem blocos cinzas.

const PRINCIPAIS: Array[Dictionary] = [
	{"id": "1", "nome": "São Sebastião", "jogo": "Combate básico e flechas", "obra": "Escultura", "lugar": Vector3(47, 0, -10.9), "modelo": "res://arte/modelos/cenario/sao_sebastiao/sao_sebastiao.gltf"},
	{"id": "2", "nome": "São Paulo", "jogo": "Perseguição invertida", "obra": "Pintura", "lugar": Vector3(53, 0, 10.9)},
	{"id": "3", "nome": "Santa Joana d'Arc", "jogo": "Batalha com o estandarte", "obra": "Estátua a cavalo", "lugar": Vector3(75, 0, -28)},
	{"id": "4", "nome": "São Jorge", "jogo": "Duelo com um gigante", "obra": "Escultura com o dragão", "lugar": Vector3(75, 0, 28)},
	{"id": "5", "nome": "Santo Agostinho", "jogo": "Escolhas e diálogos", "obra": "Pintura", "lugar": Vector3(121, 0, 0)},
	{"id": "6", "nome": "São Tomás Becket", "jogo": "Suspense e traição", "obra": "Relevo em pedra", "lugar": Vector3(117, 0, 10.9)},
	{"id": "7", "nome": "São Francisco", "jogo": "Sentido espiritual", "obra": "Estátua", "lugar": Vector3(48, 0, 25)},
	{"id": "8", "nome": "Santa Teresa d'Ávila", "jogo": "Quebra-cabeças", "obra": "Pintura", "lugar": Vector3(66.6, 0, 42)},
	{"id": "9", "nome": "São Pedro", "jogo": "Infiltração", "obra": "Estátua de bronze", "lugar": Vector3(105, -5, 0)},
	{"id": "10", "nome": "São Moisés, o Negro", "jogo": "Força bruta e renúncia", "obra": "Ícone em madeira", "lugar": Vector3(75, -5, -8)},
	{"id": "11", "nome": "Santa Josefina Bakhita", "jogo": "Fuga e sobrevivência", "obra": "Escultura", "lugar": Vector3(2.4, 38, -15.6)},
	{"id": "12", "nome": "São José Sánchez del Río", "jogo": "Guerrilha, como porta-estandarte", "obra": "Fotografia", "lugar": Vector3(7, 0, 24.6)},
]

const SECRETAS: Array[Dictionary] = [
	{"id": "A", "nome": "São João Nepomuceno", "jogo": "Interrogatório", "obra": "Grade do confessionário", "lugar": Vector3(23, 0, -10.6)},
	{"id": "B", "nome": "Santa Cecília", "jogo": "Ritmo", "obra": "Teclas do órgão", "lugar": Vector3(2.6, 11.4, 0)},
	{"id": "C", "nome": "São Carlo Acutis", "jogo": "Jogo dentro do jogo", "obra": "Notebook na administração", "lugar": Vector3(95, 0, 21)},
	{"id": "D", "nome": "São Lourenço", "jogo": "Corrida contra o tempo", "obra": "Moedas no fundo do poço", "lugar": Vector3(48, -5, 34.6)},
	{"id": "E", "nome": "São Martinho de Porres", "jogo": "Cuidar e curar", "obra": "Tigela dos animais, na horta", "lugar": Vector3(19, -0.9, 37)},
	{"id": "F", "nome": "Santo Inácio de Antioquia", "jogo": "Marcha acorrentada", "obra": "Lápide sem nome", "lugar": Vector3(41, -0.9, -33)},
]

const VAGAS: Array[Vector3] = [Vector3(59, 0, -10.9), Vector3(117, 0, -10.9), Vector3(48, 0, 49)]
