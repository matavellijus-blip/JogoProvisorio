class_name FalasMercado
## Texto da cena S1B, "Um grão de incenso" (roteiro da fase de São Sebastião).

## As sete falas aprovadas do roteiro.
const FALAS: Dictionary[String, Dictionary] = {
	"um_grao": {"quem": "Baker", "quem_pt": "Padeira", "en": "One grain on the fire and the bread is yours, Commander. That’s the rule.", "pt": "Um grão no fogo e o pão é seu, comandante. É a regra."},
	"esquecer": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "And if I forget?", "pt": "E se eu esquecer?"},
	"eu_nao": {"quem": "Baker", "quem_pt": "Padeira", "en": "You can forget. I can’t.", "pt": "O senhor pode esquecer. Eu não posso."},
	"por_que": {"quem": "Woman", "quem_pt": "Mulher", "en": "Why did you do that?", "pt": "Por que o senhor fez isso?"},
	"sede": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "You were thirsty.", "pt": "A senhora estava com sede."},
	"fala_baixo": {"quem": "Veteran", "quem_pt": "Veterano", "en": "Still talking low, I hear. A man who talks low is either hiding something or half asleep.", "pt": "Você ainda fala baixo. Homem que fala baixo tem segredo ou tem sono."},
	"sono": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Half asleep, then.", "pt": "Sono, então."},
}

## O que a cidade pensa. O roteiro pede estas conversas, mas não traz o texto: estas são propostas,
## à espera da aprovação do Rafael.
const RUA: Dictionary[String, Dictionary] = {
	"verdureiro": {"quem": "Greengrocer", "quem_pt": "Verdureiro", "en": "The Tiber rose again and took half my garden. They say it’s the Christians.", "pt": "O Tibre subiu de novo e levou metade da minha horta. Dizem que é culpa dos cristãos."},
	"velha": {"quem": "Old woman", "quem_pt": "Velha", "en": "A grain for the god, a grain for the emperor. If everyone does it, the rain comes.", "pt": "Um grão pro deus, um grão pro imperador. Se todo mundo fizer, chove."},
	"lavadeira": {"quem": "Washerwoman", "quem_pt": "Lavadeira", "en": "I’ve never seen this emperor. Only his face on the coins.", "pt": "Nunca vi esse imperador. Só a cara dele na moeda."},
	"pedreiro": {"quem": "Mason", "quem_pt": "Pedreiro", "en": "They’re cleaning the whole palace. All for one visit.", "pt": "Estão limpando o palácio inteiro. Só pra uma visita."},
	"homem_da_fila": {"quem": "Man in line", "quem_pt": "Homem da fila", "en": "It’s only a grain. If a man won’t burn it, he’s hiding something.", "pt": "É só um grão. Quem não queima é porque esconde alguma coisa."},
	"oleiro": {"quem": "Potter", "quem_pt": "Oleiro", "en": "My neighbor wouldn’t burn it. A good man. They took him last night.", "pt": "Meu vizinho não queimou. Bom homem. Levaram ele ontem à noite."},
}

## Explicações do jogo, no painel e em cima das pessoas. Não são falas de ninguém.
const DICAS: Dictionary[String, Dictionary] = {
	"buscar": {"en": "Get bread for the two prisoners", "pt": "Consiga pão para os dois presos"},
	"sem_queimar": {"en": "Get the bread without burning incense", "pt": "Consiga o pão sem queimar o incenso"},
	"ajudar": {"en": "Look for someone who needs a hand", "pt": "Procure alguém que precise de ajuda"},
	"falta_o_pao": {"en": "You don’t have the bread yet", "pt": "Ainda falta o pão"},
	"levar": {"en": "Take the bread to the prisoners", "pt": "Leve o pão aos presos"},
	"jarro_vazio": {"en": "Fill the jar at the fountain", "pt": "Encha o jarro na fonte"},
	"jarro_cheio": {"en": "Take the water to the woman", "pt": "Leve a água para a mulher"},
	"sacos": {"en": "Carry the sacks to the storeroom", "pt": "Leve os sacos até o depósito"},
	"falar": {"en": "Talk", "pt": "Falar"},
	"subir": {"en": "Climb", "pt": "Subir"},
	"pegar_jarro": {"en": "Take the jar", "pt": "Pegar o jarro"},
	"dispensar": {"en": "Dismiss the guard", "pt": "Dispensar o vigia"},
	"encher": {"en": "Hold to fill the jar", "pt": "Segure para encher o jarro"},
	"entregar": {"en": "Give her the water", "pt": "Entregar a água"},
	"pegar_saco": {"en": "Carry a sack", "pt": "Carregar um saco"},
	"largar_saco": {"en": "Put it down", "pt": "Largar o saco"},
	"aceitar": {"en": "Accept the bread", "pt": "Aceitar o pão"},
}


static func todas() -> Dictionary[String, Dictionary]:
	var juntas := FALAS.duplicate()
	juntas.merge(RUA)
	return juntas
