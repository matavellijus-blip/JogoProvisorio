class_name FalasFlechas
## Texto da cena S6, "As flechas" (roteiro da fase de São Sebastião). As falas, na ordem.

const FALAS: Dictionary[String, Dictionary] = {
	"diga_que_queimou": {"quem": "Valens", "quem_pt": "Valente", "en": "Say you burned it. That’s all. No one has to see.", "pt": "Diga que queimou. Só isso. Ninguém precisa ver."},
	"voce_ia_ver": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "You would.", "pt": "Você ia ver."},
	"naquela_escada": {"quem": "Valens", "quem_pt": "Valente", "en": "I should have pulled off that cloth, on the stairs.", "pt": "Naquela escada eu devia ter tirado o pano."},
	"ja_sabia": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "You already knew who it was.", "pt": "Você já sabia quem era."},
	"acabou": {"quem": "Raphael", "en": "Is it over?", "pt": "Acabou?"},
	"nao_foi_assim": {"quem": "Raphael", "en": "He said that’s not how it happened.", "pt": "Ele falou que não foi assim."},
	"entao_espere": {"quem": "Angel", "quem_pt": "Anjo", "en": "Then wait.", "pt": "Então espere."},
}

## Explicações do jogo, no painel e em cima das coisas. Não são falas de ninguém.
const DICAS: Dictionary[String, Dictionary] = {
	"tempo_certo": {"en": "Brace when the circle closes", "pt": "Trave o corpo quando o círculo fechar"},
	"resistir": {"en": "Faster! Don’t let him pass out", "pt": "Mais rápido! Não deixe ele desmaiar"},
	"resistir_segurando": {"en": "Hold! Don’t let him pass out", "pt": "Segure! Não deixe ele desmaiar"},
}

## O anjo, só nesta cena.
const DO_ANJO := {"quem": "Angel", "quem_pt": "Anjo", "en": "He didn’t die here. Again.", "pt": "Ele não morreu aqui. De novo."}
