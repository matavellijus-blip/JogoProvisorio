class_name FalasSobOManto
## Texto da cena S2, "Sob o manto" (roteiro da fase de São Sebastião). As falas da história, na ordem.

const FALAS: Dictionary[String, Dictionary] = {
	"de_novo": {"quem": "Guard", "quem_pt": "Guarda", "en": "Commander! Here again?", "pt": "Comandante! De novo por aqui?"},
	"presos": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Important prisoners.", "pt": "Presos importantes."},
	"carreguei": {"quem": "Marcia", "quem_pt": "Márcia", "en": "I carried you both together. Now I bury you both together?", "pt": "Eu carreguei vocês dois juntos. Agora vou enterrar os dois juntos?"},
	"um_grao": {"quem": "Tranquillinus", "quem_pt": "Tranquilino", "en": "It’s a grain of incense, my sons. One grain. Then you come home.", "pt": "É um grão de incenso, meus filhos. Um grão. Depois vocês voltam pra casa."},
	"nao_e_o_grao": {"quem": "Marcus", "quem_pt": "Marcos", "en": "Father, it’s not about the grain.", "pt": "Pai, não é o grão."},
	"me_explica": {"quem": "Tranquillinus", "quem_pt": "Tranquilino", "en": "Then explain it to me! A father should die first. I came to say goodbye to sons who aren’t even sick.", "pt": "Então me explica! Um pai devia morrer primeiro. Eu vim me despedir de filhos que estão com saúde."},
	"nao_consigo": {"quem": "Marcellian", "quem_pt": "Marceliano", "en": "Marcus... I can’t look at them.", "pt": "Marcos... eu não consigo olhar pra eles."},
	"esperem": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Wait.", "pt": "Esperem."},
	"ninguem_quer": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "No one here wants to die. Neither do they. Look at them.", "pt": "Ninguém aqui quer morrer. Eles também não. Olhem pra eles."},
	"por_que_nao": {"quem": "Tranquillinus", "quem_pt": "Tranquilino", "en": "Then why won’t they stop this?", "pt": "Então por que não param com isso?"},
	"perto_de_deus": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Because they’ve found God. Next to him, this life is a small thing. They love you. But they won’t trade him for a few more years.", "pt": "Porque eles encontraram Deus. Perto dele, esta vida é muito pouco. Eles amam o senhor. Mas não trocam Deus por mais alguns anos."},
	"soldado": {"quem": "Marcia", "quem_pt": "Márcia", "en": "You’re a soldier. What do you know about it?", "pt": "Você é soldado. O que sabe disso?"},
	"esconder": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "I know what hiding is.", "pt": "Sei o que é esconder."},
	"eu_fico": {"quem": "Tranquillinus", "quem_pt": "Tranquilino", "en": "I don’t understand. But I’m staying.", "pt": "Eu não entendo. Mas eu fico."},
}

## Conversas opcionais no pátio, com quem o jogador parar para falar. Zoé é muda: responde com gestos.
const CONVERSAS: Dictionary[String, Dictionary] = {
	"comeram": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Zoe. Have they eaten today?", "pt": "Zoé. Eles comeram hoje?"},
	"sem_voz": {"quem": "Zoe", "quem_pt": "Zoé", "en": "...", "pt": "..."},
	"deixa_comigo": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Leave it to me.", "pt": "Deixa comigo."},
	"como_estao": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "How are they, Nicostratus?", "pt": "Como eles estão, Nicóstrato?"},
	"agradecem": {"quem": "Nicostratus", "quem_pt": "Nicóstrato", "en": "Quiet. They thank me for the water. No prisoner ever thanked me before.", "pt": "Quietos. Me agradecem pela água. Nenhum preso tinha me agradecido antes."},
}

## Explicações do jogo, no painel e em cima das pessoas. Não são falas de ninguém.
const DICAS: Dictionary[String, Dictionary] = {
	"levar": {"en": "Take the bread to the prisoners", "pt": "Leve o pão aos presos"},
	"passo": {"en": "Walk like an officer: don’t run, don’t linger near the guards", "pt": "Ande como um oficial: sem correr e sem ficar parado perto dos guardas"},
	"falar": {"en": "Talk", "pt": "Falar"},
	"abrir": {"en": "Have the door opened", "pt": "Mandar abrir a porta"},
	"partir": {"en": "Break the bread", "pt": "Partir o pão"},
	"sinal": {"en": "Make the sign", "pt": "Fazer o sinal"},
	"escolha": {"en": "No one knows who you are. The door is open.", "pt": "Ninguém sabe quem você é. A porta está aberta."},
	"sinal_a_vista": {"en": "Hold: make the sign, in front of everyone", "pt": "Segure: faça o sinal, na frente de todos"},
}
