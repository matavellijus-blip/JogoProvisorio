class_name FalasLampadas
## Texto da cena S4, "As lâmpadas" (roteiro da fase de São Sebastião). As falas, na ordem.

const FALAS: Dictionary[String, Dictionary] = {
	"de_novo": {"quem": "Zoe", "quem_pt": "Zoé", "en": "Ask me again. The answer is the same.", "pt": "Podem me perguntar de novo. A resposta é a mesma."},
	"eu_entendi": {"quem": "Tranquillinus", "quem_pt": "Tranquilino", "en": "Tell my sons I understood.", "pt": "Avisem os meus filhos que eu entendi."},
	"a_porta": {"quem": "Nicostratus", "quem_pt": "Nicóstrato", "en": "I’m the one who closed the door. No one else.", "pt": "A porta fui eu que fechei. Mais ninguém."},
	"pegaram": {"quem": "Torquatus", "quem_pt": "Torquato", "en": "They took Tiburtius! He was praying. Come on, I know the way!", "pt": "Pegaram o Tibúrcio! Ele estava rezando. Vem, eu sei o caminho!"},
	"foi_ele": {"quem": "Tiburtius", "quem_pt": "Tibúrcio", "en": "Stay back! It was him!", "pt": "Não vem! Foi ele!"},
	"tambem_sou": {"quem": "Torquatus", "quem_pt": "Torquato", "en": "I’m a Christian too. Ask anyone.", "pt": "Eu também sou cristão. Pode perguntar."},
	"tira_eles": {"quem": "Tiburtius", "quem_pt": "Tibúrcio", "en": "Get them out of here. Go!", "pt": "Tira eles daqui. Anda!"},
	"nao_corri": {"quem": "Tiburtius", "quem_pt": "Tibúrcio", "en": "Tell my father I didn’t run.", "pt": "Avisem o meu pai que eu não corri."},
	"leva_todo_mundo": {"quem": "Castulus", "quem_pt": "Cástulo", "en": "Take everyone down the service stairs. I’ll get the door. Slowly. I’m an old man.", "pt": "Leva todo mundo pela escada de serviço. Eu abro a porta pra eles. Devagar. Eu sou velho."},
	"vem_junto": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Come with us.", "pt": "Vem junto."},
	"se_eu_abrir": {"quem": "Castulus", "quem_pt": "Cástulo", "en": "If they break it down, they run. If I open it, they stop to ask questions.", "pt": "Se arrombarem, eles correm. Se eu abrir, eles param pra perguntar."},
	"e_ele": {"quem": "Irene", "en": "What about him?", "pt": "E ele?"},
	"nao_tem_ninguem": {"quem": "Castulus", "quem_pt": "Cástulo", "en": "There’s no one up there. I told you. Just pigeons.", "pt": "Não tem ninguém lá em cima. Já disse. Só pombo."},
	"ainda_esta_ai": {"quem": "Marcus", "quem_pt": "Marcos", "en": "Still there, brother?", "pt": "Ainda está aí, irmão?"},
	"estou": {"quem": "Marcellian", "quem_pt": "Marceliano", "en": "I’m here.", "pt": "Estou."},
	"assobiando": {"quem": "Irene", "en": "He used to whistle on those stairs.", "pt": "Ele subia essa escada assobiando."},
	"o_que_e_isso": {"quem": "Irene", "en": "What is that?", "pt": "O que é isso?"},
	"o_dono": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "The master of the house is home.", "pt": "O dono da casa chegou."},
}

## Ditas de passagem, em balões.
const BALOES: Dictionary[String, Dictionary] = {
	"na_escada": {"en": "There, on the stairs!", "pt": "Ali, na escada!"},
	"quem_vem": {"en": "Who goes there?", "pt": "Quem vem lá?"},
	"um": {"en": "One...", "pt": "Uma..."},
	"duas": {"en": "Two...", "pt": "Duas..."},
	"tres": {"en": "Three.", "pt": "Três."},
}

## Explicações do jogo, no painel e em cima das coisas. Não são falas de ninguém.
const DICAS: Dictionary[String, Dictionary] = {
	"andar": {"en": "Walk down the corridor", "pt": "Ande pelo corredor"},
	"seguir": {"en": "Follow Torquatus", "pt": "Siga Torquato"},
	"alcancar": {"en": "Reach Tiburtius", "pt": "Alcance Tibúrcio"},
	"portao": {"en": "Lift the gate", "pt": "Erguer o portão"},
	"familias": {"en": "Lead the families back to the hiding place", "pt": "Leve as famílias até o esconderijo"},
	"chamar_familias": {"en": "Call the families", "pt": "Chamar as famílias"},
	"descer": {"en": "Bring everyone down to the street", "pt": "Desça com todos até a rua"},
	"vencer": {"en": "Hold them off. No one dies.", "pt": "Segure os guardas. Ninguém morre."},
	"subir": {"en": "Climb", "pt": "Subir"},
	"sentar": {"en": "Sit beside her", "pt": "Sentar ao lado dela"},
	"tonto": {"en": "He is dizzy: shield strike!", "pt": "Ele está tonto: golpe de escudo!"},
}
