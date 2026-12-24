class_name Narracoes
## O que o narrador conta em cada cena, no lugar dos avisos de objetivo: primeiro o que estava acontecendo e por que
## Sebastião se importava, depois o que ele decidiu fazer. Cada texto é uma lista de páginas, com "en" e "pt".
##
## A chave é o nome do arquivo da cena. "abertura" é contada no escuro, antes da primeira imagem; as outras usam o
## nome do aviso que substituem. Lista vazia: a abertura já contou, e o aviso só volta curto, para quem se perder.
##
## Da Paixão de São Sebastião (https://la.wikisource.org/wiki/Acta_S._Sebastiani): o posto, a fé escondida sob o manto
## de oficial, os gêmeos com trinta dias de prazo na casa de Nicóstrato, o incenso exigido para comprar e tirar água,
## a cura de Tranquilino e a de Cromácio, os ídolos quebrados, Fabiano no lugar de Cromácio e os cristãos escondidos
## por Cástulo no alto do palácio. São criação: o pão, o jarro, os sacos, a patrulha e o caminho até o esconderijo.
const TEXTOS: Dictionary[String, Dictionary] = {
	"treino": {
		"abertura": [
			{"en": "Sebastian was an officer of the emperor’s guard. He commanded one of its first cohorts, and the palace trusted him.",
				"pt": "Sebastião era oficial da guarda do imperador. Comandava uma das primeiras coortes, e o palácio confiava nele."},
			{"en": "No one there knew that he was a Christian. That morning, as on every other, he was going to teach the new recruits how to win without killing.",
				"pt": "Ninguém ali sabia que ele era cristão. Naquela manhã, como nas outras, ele ia ensinar os recrutas a vencer sem matar."},
		],
	},
	"mercado": {
		"abertura": [
			{"en": "In the city, two brothers, Mark and Marcellian, were being held because they were Christians. Their jailer gave them water. No one dared to bring them food.",
				"pt": "Na cidade, dois irmãos, Marcos e Marceliano, estavam presos por serem cristãos. O carcereiro lhes dava água. Comida, ninguém tinha coragem de levar."},
			{"en": "Sebastian heard about it. He knew that he could have been in their place. So he decided to feed them himself, and went to the market to look for bread.",
				"pt": "Sebastião ficou sabendo. Ele sabia que podia estar no lugar dos dois. Por isso decidiu alimentá-los ele mesmo, e foi ao mercado procurar pão."},
		],
		"buscar": [],
		"sem_queimar": [
			{"en": "To buy anything, people first had to burn incense to the gods. It was only a grain, but to Sebastian it meant denying God.",
				"pt": "Para comprar qualquer coisa, era preciso antes queimar incenso aos deuses. Era só um grão, mas para Sebastião aquilo queria dizer negar a Deus."},
			{"en": "He would not burn it, and he would not go back without the bread. In that street there were people who needed help, and he went to them.",
				"pt": "Ele não ia queimar, e também não ia voltar sem o pão. Naquela rua havia gente precisando de ajuda, e foi a essa gente que ele foi."},
		],
		"jarro_vazio": [
			{"en": "The woman had been sent away from the fountain because she would not burn the incense. The guard there would not listen to her, but he would obey an officer.",
				"pt": "A mulher tinha sido mandada embora da fonte porque não queimou o incenso. O vigia não ouvia uma mulher com sede, mas obedeceria a um oficial."},
		],
		"jarro_cheio": [
			{"en": "The jar was full. She was still waiting on the bench, not quite believing it.",
				"pt": "O jarro estava cheio. Ela continuava no banco, esperando, sem acreditar muito."},
		],
		"sacos": [
			{"en": "The baker could not sell without the incense. But bread given for work was not a sale. There were sacks to carry, and Sebastian carried them to the storeroom.",
				"pt": "A padeira não podia vender sem o incenso. Mas pão dado em troca de trabalho não era venda. Havia sacos para descarregar, e Sebastião os levou para o depósito."},
		],
		"levar": [
			{"en": "The bread fit inside the fold of his cloak. The brothers were being held at the end of that street, and they had not eaten yet.",
				"pt": "O pão coube na dobra do manto. Os irmãos estavam presos para lá do fim daquela rua, e ainda não tinham comido."},
		],
	},
	"sob_o_manto": {
		"abertura": [
			{"en": "Mark and Marcellian were twins, from a well-known family. They had been sentenced to death for refusing the incense, and the prefect gave their parents thirty days to change their minds.",
				"pt": "Marcos e Marceliano eram gêmeos, de família conhecida. Foram condenados à morte por recusar o incenso, e o prefeito deu aos pais trinta dias para fazê-los mudar de ideia."},
			{"en": "Until then, they were chained in the house of Nicostratus. Sebastian could go in because he was an officer. Under his cloak, that afternoon, he was carrying bread.",
				"pt": "Até lá, ficavam acorrentados na casa de Nicóstrato. Sebastião podia entrar porque era oficial. Debaixo do manto, naquela tarde, ele levava pão."},
		],
		"levar": [],
		"passo": [
			{"en": "If the guards suspected him, no one would visit the brothers again. So he walked like a man on inspection: he did not run, and he did not linger near them.",
				"pt": "Se os guardas desconfiassem, ninguém mais visitaria os irmãos. Por isso ele andava como quem faz inspeção: sem correr e sem ficar parado perto deles."},
		],
		"escolha": [
			{"en": "The brothers were about to give in. No one in that room knew who Sebastian was, and the door was open. He could leave without a word. If he stayed and spoke, he could never hide again.",
				"pt": "Os irmãos estavam a ponto de ceder. Ninguém naquele quarto sabia quem Sebastião era, e a porta estava aberta. Ele podia sair sem dizer nada. Se ficasse e falasse, nunca mais poderia se esconder."},
		],
	},
	"casa_do_prefeito": {
		"abertura": [
			{"en": "The twins did not give in. Their father, Tranquillinus, became a Christian too, and the legs that had failed him for eleven years began to walk again.",
				"pt": "Os gêmeos não cederam. O pai deles, Tranquilino, também se tornou cristão, e as pernas que falhavam havia onze anos voltaram a andar."},
			{"en": "When the thirty days ended, Chromatius, the prefect of Rome, called him to answer for his sons. Sebastian did not let him go alone.",
				"pt": "Quando os trinta dias acabaram, Cromácio, o prefeito de Roma, mandou chamá-lo para responder pelos filhos. Sebastião não deixou que ele fosse sozinho."},
		],
		"acompanhar": [
			{"en": "Chromatius suffered from the same illness, and he wanted to know how Tranquillinus had been healed. He asked them to walk with him through the gallery, where he kept the gods of his family.",
				"pt": "Cromácio sofria da mesma doença e queria saber como Tranquilino tinha sido curado. Pediu que andassem com ele pela galeria, onde guardava os deuses da família."},
		],
		"derrubar": [
			{"en": "Chromatius had pushed down his father’s god with his own hands. The others were still standing. Sebastian and his son Tiburtius went to bring them down, one by one.",
				"pt": "Cromácio derrubou com as próprias mãos o deus do pai dele. Os outros continuavam de pé. Sebastião e Tibúrcio, o filho, foram derrubá-los, um por um."},
		],
		"escudo": [
			{"en": "The noise had reached the street. Fabian, who wanted the prefect’s office, had sent a patrol to the gate. Among the broken gods there was a bronze shield.",
				"pt": "O barulho tinha chegado à rua. Fabiano, que queria o cargo de prefeito, mandou uma patrulha ao portão. No meio dos deuses quebrados havia um escudo de bronze."},
		],
		"ao_patio": [
			{"en": "If the patrol came in, everyone in that house would be arrested. Sebastian covered his face and went to the courtyard to meet them.",
				"pt": "Se a patrulha entrasse, todos naquela casa seriam presos. Sebastião cobriu o rosto e foi ao pátio esperar por ela."},
		],
		"vencer": [
			{"en": "They were soldiers like the ones he trained. He would wear them out and put them on the ground, but he would not kill any of them.",
				"pt": "Eram soldados como os que ele treinava. Ele ia cansá-los e pô-los no chão, mas não ia matar nenhum."},
		],
	},
	"esconderijo": {
		"abertura": [
			{"en": "Chromatius freed the prisoners and gave up his office. Fabian took his place, and the arrests began again. Those who had just been set free had nowhere to go.",
				"pt": "Cromácio soltou os presos e entregou o cargo. Fabiano ficou no lugar dele, e as prisões recomeçaram. Quem tinha acabado de ser solto não tinha para onde ir."},
			{"en": "That night, they met in the prefect’s empty house, among pedestals without statues, to ask Sebastian what to do.",
				"pt": "Naquela noite, eles se reuniram na casa vazia do prefeito, entre pedestais sem estátuas, para perguntar a Sebastião o que fazer."},
		],
		"ao_palacio": [
			{"en": "Castulus served in the palace, and he was a Christian. On the top floor, right above the emperor’s rooms, he had a place where no one ever went.",
				"pt": "Cástulo servia no palácio e era cristão. No andar mais alto, bem em cima dos quartos do imperador, ele tinha um lugar aonde ninguém ia."},
			{"en": "Sebastian had to take them all there before dawn. The guards were searching the streets with lanterns, so he went ahead and called the others when the way was clear.",
				"pt": "Sebastião precisava levar todos até lá antes do amanhecer. Os guardas revistavam as ruas com lanternas, e por isso ele ia na frente e chamava os outros quando o caminho estava livre."},
		],
		"arqueiros": [
			{"en": "From the rooftops, two archers watched the street. If they saw the group, none of them would reach the palace. Sebastian went up to get to them first, from behind.",
				"pt": "Do alto dos telhados, dois arqueiros vigiavam a rua. Se vissem o grupo, ninguém chegaria ao palácio. Sebastião subiu para chegar a eles primeiro, por trás."},
		],
		"fonte": [
			{"en": "Only the service courtyard was left, and three guards walked its rounds. The fountain ran all night, and near the water no one could hear footsteps.",
				"pt": "Só faltava o pátio de serviço, e três guardas faziam a ronda ali. A fonte corria a noite inteira, e perto da água ninguém ouvia passos."},
		],
		"vencer": [
			{"en": "On the stairs there was nowhere to hide. The families were right behind him, and the guards were in the way. He would open the way without killing anyone.",
				"pt": "Na escada não havia onde se esconder. As famílias vinham logo atrás, e os guardas estavam no caminho. Ele ia abrir passagem sem matar ninguém."},
		],
		"valente": [
			{"en": "At the top of the last stairs, an officer was standing guard alone. It was Valens, his friend of twenty years. Every blow he knew, he had learned from Sebastian.",
				"pt": "No alto da última escada, um oficial montava guarda sozinho. Era Valente, seu amigo havia vinte anos. Todos os golpes que ele sabia, tinha aprendido com Sebastião."},
		],
	},
	"lampadas": {
		"abertura": [
			{"en": "They lived under the palace roof for weeks. They prayed together and, at night, went out to help those who were still in prison. Each of them kept a small lamp burning.",
				"pt": "Eles viveram semanas sob o telhado do palácio. Rezavam juntos e, à noite, saíam para ajudar quem ainda estava preso. Cada um mantinha acesa uma lâmpada pequena."},
			{"en": "Fabian had them hunted all over the city. One by one, Sebastian’s friends went out and did not come back.",
				"pt": "Fabiano mandou caçá-los pela cidade inteira. Um por um, os amigos de Sebastião saíram e não voltaram."},
		],
		"andar": [],
		"seguir": [
			{"en": "Tiburtius had gone out to pray with others, and Torquatus said that the soldiers had taken him. The young man could have left the city with his father, but he chose to stay. Sebastian went at once.",
				"pt": "Tibúrcio tinha saído para rezar com outros, e Torquato disse que os soldados o levaram. O rapaz podia ter saído da cidade com o pai, mas quis ficar. Sebastião foi na mesma hora."},
		],
		"familias": [
			{"en": "Torquatus had been leading Christians to the soldiers. Sebastian could no longer reach Tiburtius, but three families had fallen into the same trap. His friend had asked him to get them out.",
				"pt": "Torquato vinha entregando cristãos aos soldados. Sebastião não podia mais alcançar Tibúrcio, mas três famílias tinham caído na mesma armadilha. O amigo pediu que ele as tirasse dali."},
			{"en": "The soldiers held the streets. The only way back to the hiding place was over the rooftops.",
				"pt": "Os soldados cercavam as ruas. O único caminho de volta para o esconderijo era pelos telhados."},
		],
		"descer": [
			{"en": "Castulus stayed to open the door slowly, and every minute he gained was for the others. Sebastian took his wife, Irene, and the children down the service stairs.",
				"pt": "Cástulo ficou para abrir a porta devagar, e cada minuto que ele ganhasse era para os outros. Sebastião desceu pela escada de serviço com Irene, a mulher dele, e as crianças."},
		],
	},
	"denuncia": {
		"abertura": [
			{"en": "Fabian, the prefect of Rome, had been hunting Christians for months. At last he learned who was protecting them: an officer of the emperor’s own guard.",
				"pt": "Fabiano, o prefeito de Roma, caçava cristãos havia meses. Enfim descobriu quem os protegia: um oficial da guarda do próprio imperador."},
			{"en": "Diocletian sent for Sebastian. All those years he had kept his faith hidden so that he could reach the prisoners. Now there was no one left to hide it for. He put on his full uniform and went.",
				"pt": "Diocleciano mandou chamar Sebastião. Todos aqueles anos ele tinha escondido a fé para poder chegar aos presos. Agora não havia mais por quem esconder. Ele vestiu o uniforme completo e foi."},
		],
		"trono": [],
		"entrega": [
			{"en": "The sword, the shield and the soldier’s belt: everything he wore had come from the emperor. Sebastian’s answer was to give it all back.",
				"pt": "A espada, o escudo e o cinto de soldado: tudo o que ele vestia tinha vindo do imperador. A resposta de Sebastião foi devolver."},
		],
	},
	"flechas": {
		"abertura": [
			{"en": "Diocletian handed Sebastian over to the archers he had commanded himself. They took him to an open field, outside the palace, with nothing around it to hide behind.",
				"pt": "Diocleciano entregou Sebastião aos arqueiros que ele mesmo tinha comandado. Levaram-no a um campo aberto, longe do palácio, sem nada em volta."},
			{"en": "To tie him to the stake, they chose his friend.",
				"pt": "Para amarrá-lo à estaca, escolheram o amigo dele."},
		],
		"firme": [
			{"en": "One word was still enough to save his life. Sebastian had already given his answer. Now he only had to hold on to it.",
				"pt": "Uma palavra ainda bastava para salvar a vida dele. Sebastião já tinha dado a resposta. Agora só faltava ficar firme nela."},
		],
	},
	"casa_de_irene": {
		"abertura": [
			{"en": "The archers left, sure that Sebastian was dead. That night, Irene, the widow of Castulus, went out to the field to bring back his body and bury it.",
				"pt": "Os arqueiros foram embora certos de que Sebastião estava morto. Naquela noite, Irene, a viúva de Cástulo, foi ao campo buscar o corpo para enterrar."},
		],
		"acordar": [
			{"en": "Irene hid him in her house, by the high stairs of the palace, and took out the arrows. His body no longer obeyed him. Every movement had to be remembered.",
				"pt": "Irene o escondeu na casa dela, junto à escada alta do palácio, e tirou as flechas. O corpo dele não obedecia mais. Cada movimento precisava ser lembrado."},
		],
		"sair": [
			{"en": "Sebastian was free. He could leave by the Appian Way, and no one would ever look for him. But there were still Christians in prison, and the emperor had never heard, face to face, what they were accused of.",
				"pt": "Sebastião estava livre. Podia ir embora pela Via Ápia, e ninguém jamais o procuraria. Mas ainda havia cristãos presos, e ninguém tinha dito ao imperador, frente a frente, que eles eram inocentes."},
		],
	},
	"degraus": {
		"abertura": [
			{"en": "His friends begged Sebastian to leave Rome. He prayed, and then went the other way: to the steps of the temple of Heliogabalus, where the emperors were going to pass.",
				"pt": "Os amigos pediam que Sebastião saísse de Roma. Ele rezou, e foi para o outro lado: os degraus do templo de Heliogábalo, por onde os imperadores iam passar."},
		],
		"subir": [
			{"en": "His wounds had barely closed, and he carried no weapon, only his friend’s cane. He had not come to defeat the soldiers. He wanted to reach the emperor and speak for those who had no voice.",
				"pt": "As feridas mal tinham fechado, e ele não levava arma, só a bengala do amigo. Não tinha vindo vencer os soldados. Queria chegar até o imperador e falar por quem não tinha voz."},
		],
	},
	"o_fim": {
		"andar": [
			{"en": "Diocletian ordered that Sebastian be taken to the palace hippodrome, a long garden closed in by porticoes, and beaten until he died.",
				"pt": "Diocleciano mandou levar Sebastião ao hipódromo do palácio, um jardim comprido cercado de pórticos, e bater nele até a morte."},
			{"en": "He had already said what he had come to say. No one had to drag him there.",
				"pt": "Ele já tinha dito o que tinha ido dizer. Ninguém precisou arrastá-lo."},
		],
	},
	"lucina": {
		"abertura": [
			{"en": "They threw Sebastian’s body into the Cloaca Maxima, the great sewer of Rome, so that the Christians would never find it.",
				"pt": "Jogaram o corpo de Sebastião na Cloaca Máxima, o grande esgoto de Roma, para que os cristãos nunca o encontrassem."},
		],
		"busca": [
			{"en": "Lucina did not wait for morning. In the middle of the night she took her servants and went to the place the dream had shown her.",
				"pt": "Lucina não esperou amanhecer. No meio da noite, chamou os servos e foi até o lugar que o sonho tinha mostrado."},
		],
		"catacumba": [
			{"en": "She took him where he had asked to go: the catacombs of the Appian Way, close to the Apostles.",
				"pt": "Ela o levou para onde ele tinha pedido: as catacumbas da Via Ápia, junto dos Apóstolos."},
		],
	},
}


## As páginas de uma narração. Vazio se não houver.
static func paginas(cena: String, id: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	lista.assign(TEXTOS.get(cena, {}).get(id, []))
	return lista


static func existe(cena: String, id: String) -> bool:
	return TEXTOS.get(cena, {}).has(id)
