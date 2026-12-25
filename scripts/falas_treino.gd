class_name FalasTreino
## Texto aprovado da cena S1, "O treino" (roteiro da fase de São Sebastião).

const FALAS: Dictionary[String, Dictionary] = {
	"estatua": {"quem": "Raphael", "en": "He doesn’t look like the statue.", "pt": "Ele não é assim na estátua."},
	"nunca_o_viu": {"quem": "Angel", "quem_pt": "Anjo", "en": "The man who carved it never saw him.", "pt": "Quem fez a estátua nunca o viu."},
	"quem_falou": {"quem": "Raphael", "en": "Who said that?", "pt": "Quem falou isso?"},
	"olhe": {"quem": "Angel", "quem_pt": "Anjo", "en": "Watch. He can’t hear you.", "pt": "Olhe. Ele não pode ouvir você."},
	"dormiu_mal": {"quem": "Valens", "quem_pt": "Valente", "en": "Bad night, Commander? Or just getting old?", "pt": "O comandante dormiu mal ou só está ficando velho?"},
	"os_dois": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Both.", "pt": "Os dois."},
	"os_novos": {"quem": "Valens", "quem_pt": "Valente", "en": "The new ones are waiting. Half of them have never held a sword.", "pt": "Os novos estão esperando. Metade nunca segurou uma espada."},
	"ninguem_errado": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Then no one’s learned it wrong yet.", "pt": "Então ninguém aprendeu errado ainda."},
	"olhem_primeiro": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Watch first. Then do it with me.", "pt": "Olhem primeiro. Depois façam comigo."},
	"agora_comigo": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Now, with me.", "pt": "Agora comigo."},
	"quem_apanha": {"quem": "Valens", "quem_pt": "Valente", "en": "If you get this wrong, I’m the one who pays. Pay attention.", "pt": "Se vocês errarem, quem apanha sou eu. Prestem atenção."},
	"esperem": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Wait for his shield to drop. Now.", "pt": "Esperem ele baixar o escudo. Agora."},
	"no_peito": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Center of the shield, to the chest. He goes down, but he wakes up.", "pt": "Com o meio do escudo, no peito. Ele cai, mas acorda."},
	"vinte_anos": {"quem": "Valens", "quem_pt": "Valente", "en": "Twenty years ago he taught me that move. I still haven’t learned how not to take it.", "pt": "Vinte anos atrás, eu aprendi esse golpe com ele. Ainda não aprendi a não levar."},
	"e_se": {"quem": "Recruit", "quem_pt": "Recruta", "en": "What if he doesn’t go down, Commander?", "pt": "E se o inimigo não cair, comandante?"},
	"entao_espere": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "Then wait. A tired man drops his own sword.", "pt": "Então espere. Homem cansado larga a espada sozinho."},
	"mais_facil": {"quem": "Recruit", "quem_pt": "Recruta", "en": "Isn’t it easier to kill him?", "pt": "Não é mais fácil matar?"},
	"qualquer_um": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "It is. That’s why anyone can do it.", "pt": "É. Por isso qualquer um consegue."},
	"eu_me_rendo": {"quem": "Guard", "quem_pt": "Guarda", "en": "Enough, enough. I yield.", "pt": "Chega, chega. Eu me rendo."},
	"ele_cansa": {"quem": "Valens", "quem_pt": "Valente", "en": "See? He wears us down until we quit.", "pt": "Viram? Ele cansa a gente até a gente desistir."},
	"na_fila": {"quem": "Valens", "quem_pt": "Valente", "en": "You’re never in that line.", "pt": "Você nunca está na fila."},
	"servico": {"quem": "Sebastian", "quem_pt": "Sebastião", "en": "I have duty in the city.", "pt": "Tenho serviço na cidade."},
	"sempre_aparece": {"quem": "Valens", "quem_pt": "Valente", "en": "There’s always some duty.", "pt": "Sempre aparece um serviço."},
	"imperador": {"quem": "Valens", "quem_pt": "Valente", "en": "The emperor is coming to Rome. When he gets here, they’ll count who burned incense and who didn’t.", "pt": "O imperador está vindo a Roma. Quando ele chegar, vão contar quem queimou e quem não queimou."},
}

## O que o anjo diz quando o jogador é derrotado. Nunca repete a última.
const DERROTA: Array[Dictionary] = [
	{"quem": "Angel", "quem_pt": "Anjo", "en": "Focus. You’re only here to learn the story.", "pt": "Concentre-se. Você está aqui só para aprender a história."},
	{"quem": "Angel", "quem_pt": "Anjo", "en": "That’s not how it happened. Look again.", "pt": "Não foi assim que aconteceu. Olhe de novo."},
	{"quem": "Angel", "quem_pt": "Anjo", "en": "Easy. He needed time too.", "pt": "Calma. Ele também precisou de tempo."},
]

const EPOCA := {"en": "Rome, reign of Diocletian", "pt": "Roma, reinado de Diocleciano"}

## Balões curtos de quem está em volta.
const OH := {"en": "Oh!", "pt": "Oh!"}
const RISO := {"en": "Ha, ha!", "pt": "Ha, ha!"}
const OUVIU := {"en": "?", "pt": "?"}

## Explicações do jogo, no painel dos botões. Não são falas de ninguém.
const DICAS: Dictionary[String, Dictionary] = {
	"andar": {"en": "Walk with Valens", "pt": "Ande com Valente"},
	"corte": {"en": "Cut", "pt": "Corte"},
	"combo": {"en": "Three cuts in a row, without stopping", "pt": "Três cortes seguidos, sem parar"},
	"bloqueio": {"en": "Hold to block", "pt": "Segure para bloquear"},
	"parry": {"en": "Tap at the last instant to parry", "pt": "Toque no último instante para aparar"},
	"tonto": {"en": "The bar is full: he is dizzy", "pt": "A barra encheu: ele está tonto"},
	"esquiva": {"en": "Dodge as the arrow arrives", "pt": "Esquive quando a flecha chegar"},
	"espere": {"en": "Wait…", "pt": "Espere…"},
	"escudo": {"en": "Shield strike, now!", "pt": "Golpe de escudo, agora!"},
	"escudo_mostra": {"en": "Shield strike", "pt": "Golpe de escudo"},
	"luta": {"en": "Beat him: cut, defend, shield", "pt": "Vença: corte, defesa, escudo"},
	"leu": {"en": "He read your cut. Hold to break his guard", "pt": "Ele leu o seu corte. Segure para romper a guarda dele"},
	"carregado": {"en": "Hold, then release: heavy blow", "pt": "Segure e solte: golpe pesado"},
	"pernas": {"en": "Holding down: cut the legs", "pt": "Com “para baixo” apertado: corte nas pernas"},
	"da_guarda": {"en": "While blocking: strike from under the shield", "pt": "Com a defesa erguida: corte por baixo do escudo"},
	"da_esquiva": {"en": "Right after a dodge: counter", "pt": "Logo depois da esquiva: contra-ataque"},
	"tonto_agora": {"en": "Dizzy! Shield strike, now!", "pt": "Tonto! Golpe de escudo, agora!"},
	"cansar": {"en": "Only defend. Let him wear himself out", "pt": "Só se defenda. Deixe ele se cansar"},
	"ir_ao_portao": {"en": "Go to the gate", "pt": "Vá até o portão"},
	"furtivo": {"en": "Hold and walk: no noise", "pt": "Segure e ande: sem barulho"},
	"agarrar": {"en": "Behind him: grab", "pt": "Atrás dele: agarre"},
}
