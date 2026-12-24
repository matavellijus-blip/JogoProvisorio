class_name FalasDegraus
## Texto da cena S8, "Os degraus" (roteiro da fase de São Sebastião). As falas, na ordem.

const FALAS: Dictionary[String, Dictionary] = {
	"que_luz": {"quem": "Raphael", "en": "What is that light?", "pt": "Que luz é essa?"},
	"voce_esta": {"quem": "Angel", "quem_pt": "Anjo", "en": "They can’t see it. You can.", "pt": "Eles não estão vendo. Você está."},
	"nao_pode_ser": {"quem": "Guard", "quem_pt": "Guarda", "en": "It can’t be.", "pt": "Não pode ser."},
	"eu_atirei": {"quem": "Another guard", "quem_pt": "Outro guarda", "en": "I was there. I shot him.", "pt": "Eu estava lá. Eu atirei."},
	"fique": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "STAY!", "pt": "FIQUE!"},
	"nao_consigo": {"quem": "Soldier", "quem_pt": "Soldado", "en": "I can’t get up. Why can’t I get up?", "pt": "Eu não consigo levantar. Por que eu não consigo levantar?"},
	"fiquem": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "STAY DOWN!", "pt": "FIQUEM!"},
	"voce_e_sebastiao": {"quem": "Diocletian", "quem_pt": "Diocleciano", "en": "Are you Sebastian? The one I ordered shot to death?", "pt": "Você é Sebastião? O que eu mandei matar a flechadas?"},
	"me_levantou": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "My Lord raised me up for this. To speak to you in front of everyone.", "pt": "Meu Senhor me levantou pra isto. Pra eu falar com o senhor diante de todos."},
	"rezamos_por_roma": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "The temple priests lie about us. They say we’re enemies of Rome. We pray for Rome. We pray for you.", "pt": "Os sacerdotes do templo mentem sobre nós. Dizem que somos inimigos de Roma. Nós rezamos por Roma. Rezamos pelo senhor."},
	"por_que_voltou": {"quem": "Diocletian", "quem_pt": "Diocleciano", "en": "You were free. Why come back?", "pt": "Você estava livre. Por que voltou?"},
	"fiquei_calado": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Because I stood silent at your door for many years. You deserved to hear this from me sooner.", "pt": "Porque eu fiquei calado na sua porta por muitos anos. O senhor merecia ter ouvido isso de mim antes."},
	"hipodromo": {"quem": "Diocletian", "quem_pt": "Diocleciano", "en": "Take him to the hippodrome. And this time, leave no body for anyone to come for.", "pt": "Levem para o hipódromo. E desta vez não deixem um corpo que alguém possa buscar."},
	"podem_levantar": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "You may rise.", "pt": "Podem levantar."},
}

## Explicações do jogo, no painel e em cima das coisas. Não são falas de ninguém.
const DICAS: Dictionary[String, Dictionary] = {
	"subir": {"en": "Climb to the emperor", "pt": "Suba até o imperador"},
	"rasteira": {"en": "When his front foot lands: sweep", "pt": "Quando o pé da frente dele pisar: rasteira"},
	"comandar": {"en": "Command him to stay", "pt": "Mande que ele fique"},
	"armadura": {"en": "He is slower. Wait for the foot.", "pt": "Este é mais lento. Espere o pé."},
	"todos": {"en": "Command", "pt": "Comandar"},
}

## O anjo, só nesta cena.
const DO_ANJO := {"quem": "Angel", "quem_pt": "Anjo", "en": "He made it to the top. Again.", "pt": "Ele chegou até o alto. De novo."}
