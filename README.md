# They All Live in the End

Projeto de jogo para PC, feito na engine Godot 4.8, com destino à Steam.

## Estrutura
- `cenas/`: fases, menus e personagens
- `scripts/`: código do jogo (GDScript)
- `estilos/`: como cada santo e cada tipo de inimigo luta (abra o arquivo no Godot e mude os números no Inspetor)
- `arte/`: imagens e animações
- `arte/CREDITOS.md`: de onde veio cada textura e cada móvel, e a licença
- `ferramentas/`: programas que criam arte (o Godot ignora esta pasta)
- `audio/`: músicas e efeitos sonoros (`provisorio/` tem sons gerados por código, só para teste)
- `testes/`: robô que confere as regras de movimento e combate e joga a fase de teste inteira sozinho

## Jogar
Abra o projeto no Godot e aperte F5 para a arena dos estilos. Para a fase de movimento, abra `cenas/fase_teste.tscn` e aperte F6. Controle de Xbox também funciona.

| Ação | Teclado e mouse | Controle |
|---|---|---|
| Andar, escadas | WASD ou setas | Analógico esquerdo |
| Pular | Espaço | A |
| Golpear | J ou clique esquerdo | X ou RB |
| Defender e parry | L ou clique direito | LB |
| Esquivar | K ou Shift | B |
| Golpe de escudo, agarrar por trás (São Sebastião) | I ou F | RT |
| Andar sem barulho (São Sebastião) | segurar S ou seta para baixo | analógico para baixo |
| Trocar de santo (na arena) | Tab | Y |
| Recomeçar | R | Back |

## Rodar o teste
`godot --headless --fixed-fps 120 res://testes/robo.tscn`

`godot --headless --fixed-fps 120 res://testes/robo_estilos.tscn` põe cada santo contra cada tipo de inimigo, bem e mal jogado, para conferir o equilíbrio.

## São Sebastião
- `cenas/treino.tscn`: cena S1, "O treino", com cenário e soldados modelados. Abra a cena no Godot e aperte F6. Segurar Enter pula para a lição seguinte, T troca o idioma e R recomeça.
- Depois da lição do escudo há uma luta de verdade contra um recruta que lê o corte repetido: depois de três cortes seguidos ele defende e revida, até o jogador variar. Para tirar a luta da aula, desligue `com_luta` no nó raiz da cena. Para tirar só a leitura, ponha zero em `cortes_ate_ler`, em `estilos/inimigos/veterano.tres`.
- `cenas/treino_livre.tscn`: a mesma luta, fora da aula, quantas vezes quiser (F6).
- Ele nunca mata. O dano, o bloqueio e o parry enchem a tontura do inimigo (barra amarela). Cheia, ela pisca em branco: é a hora do golpe de escudo. Quem perde a hora pode continuar, e com 10% da vida o inimigo se rende. Os números ficam em `estilos/santos/sebastiao.tres`, no grupo "Vencer sem matar".
- O texto fica em `scripts/falas_treino.gd`; o quartel, em `scripts/quartel.gd`; os trinta recrutas, em `scripts/turma_recrutas.gd` (cada número tem sempre o mesmo rosto).
- Aparência final: o quartel está em `cenas/quartel.tscn`, em peças soltas. Os soldados são os mesmos bonecos de antes, com o campo `modelo` preenchido: `scripts/corpo_modelado.gd` veste o boneco, sem mudar poses nem regras. Sem `modelo`, o boneco continua em blocos, como nas outras cenas.
- Para trocar o rosto ou o corpo de alguém, ponha outro `.glb` com os mesmos ossos em `arte/modelos/personagens/soldados/`. Para refazer os nossos: `python ferramentas/construir_soldados.py PASTA_DO_MPFB2` (a pasta é um clone de https://github.com/makehumancommunity/mpfb2).
- O São Sebastião do treino (`sebastiao_oficial.glb`) vem do modelo que o Rafael fez no Artlist. `python ferramentas/vestir_sebastiao.py PASTA_DO_MPFB2 sao_sebastiao.glb` o refaz: ossos, manto solto, costas da couraça e rosto que fala. Para voltar ao anterior, troque `sebastiao_oficial` por `sebastiao` em `scripts/cena_treino.gd`.
- Lascas, poeira e faíscas ficam em `scripts/particulas_de_luta.gd` e só aparecem onde a cena liga `Impacto.detalhado`.
- Peças para as próximas cenas: `cenas/combatente.tscn` (boneco com espada, escudo, manto ou arco), `cenas/sebastiao.tscn`, `cenas/guarda.tscn` e `cenas/painel_de_botao.tscn` (o botão da lição na tela).
- Teste: `godot --headless --fixed-fps 60 res://testes/robo_treino.tscn` confere as regras de vencer sem matar, mede a luta livre e joga a aula inteira, errando uma vez de propósito em cada lição.
- `cenas/mercado.tscn`: cena S1B, "Um grão de incenso", com cenário e povo modelados. Vem logo depois do treino e também abre sozinha com F6. O jogador anda livre pela rua e consegue o pão por um de três caminhos: a fonte, o depósito da padaria ou o velho soldado.
- Controles da cena do mercado: `E` (ou `X` no controle) fala, pega e entrega; `W` sobe a escada. O ponto dourado mostra, de longe, com o que dá para mexer.
- As sete falas aprovadas estão em `FALAS`, em `scripts/falas_mercado.gd`. As seis conversas opcionais da rua estão em `RUA`.
- A rua fica em `cenas/rua_do_mercado.tscn`, com cada peça solta para mover ou trocar no editor. Os modelos dela saem de `python ferramentas/construir_mercado.py` e o povo, de `python ferramentas/construir_povo.py PASTA_DO_MPFB2`. Os materiais gastos e as medidas ficam em `scripts/mercado.gd`, quem passa em `scripts/povo.gd` e a fila da água em `scripts/fila_da_fonte.gd`. `scripts/interacao.gd` serve para qualquer cena de exploração, e `scripts/cena_de_fase.gd` guarda o que as cenas de uma fase têm em comum.
- Teste: `godot --headless --fixed-fps 60 res://testes/robo_mercado.tscn` joga cada caminho sozinho, depois os três juntos com todas as conversas, e confere que ninguém sai sem o pão.
- `cenas/sob_o_manto.tscn`: cena S2, "Sob o manto", com casa, móveis e gente modelados. Vem logo depois do mercado e também abre sozinha com F6. Sebastião leva o pão aos gêmeos presos na casa de Nicóstrato, a família tenta fazê-los ceder, e o jogador escolhe entre a porta aberta e a luz. Não há luta nem derrota.
- Controles da cena: `D` e `A` andam em passo de oficial, `Shift` (ou `B` no controle) apressa e `E` (ou `X`) fala, parte o pão e faz o sinal na testa. No fim, o sinal pede para segurar o botão; quem solta deixa a mão parada no ar.
- Os guardas ficam em `scripts/vigilancia.gd`: quem corre ou fica parado perto deles vê crescer um "?" e é barrado, mas a cena continua. A casa modelada fica em `cenas/casa_romana.tscn`, com cada peça solta para mover ou trocar no editor; as medidas e a colisão estão em `scripts/casa_de_nicostrato.gd` (com `aparece` ligado, voltam os blocos cinzas). Os modelos saem de `python ferramentas/construir_casa_romana.py` e as pinturas das paredes, de `python ferramentas/pintar_casa_romana.py`. As falas ficam em `scripts/falas_sob_o_manto.gd`, e `scripts/porta.gd` e `scripts/corrente.gd` servem para outras cenas. `scripts/cena_de_exploracao.gd` é a base das cenas em que se anda e se conversa, como esta e a do mercado.
- Teste: `godot --headless --fixed-fps 60 res://testes/robo_sob_o_manto.tscn` joga a cena em passo de oficial, depois correndo e parando, e depois a partir de cada parte.
- `cenas/casa_do_prefeito.tscn`: cena S2B, "A casa do prefeito", com casa, estátuas, móveis e gente modelados. Vem logo depois de "Sob o manto" e também abre sozinha com F6. Sebastião acompanha Cromácio pela galeria dos deuses, derruba as estátuas com Tibúrcio e segura a patrulha no pátio, sem matar ninguém.

  A casa modelada fica em `cenas/casa_de_cromacio.tscn`, com cada peça solta para mover ou trocar no editor. Os modelos saem de `python ferramentas/construir_casa_do_prefeito.py`, as pinturas e os pisos, de `python ferramentas/pintar_casa_do_prefeito.py`, e as sete estátuas (inteiras e em pedaços), de `python ferramentas/esculpir_deuses.py PASTA_MPFB2`, cerca de 3 minutos cada uma.
- Controles da cena: `A` e `D` andam e, com a estátua nas mãos, empurram para um lado e para o outro; `E` (ou `X` no controle) fala, segura e larga a estátua, e pega o escudo. Na luta valem os botões do treino, e segurar `W` perto de um pedestal protege das lanças.
- `scripts/estatua.gd` balança como um peso: a leve cai com um empurrão, a pesada pede ritmo, e a marca vermelha no chão avisa que os pedaços fechariam a passagem. A casa está em `scripts/casa_de_cromacio.gd`, a bengala em `scripts/bengala.gd`, as falas em `scripts/falas_casa_do_prefeito.gd`, e os guardas em `estilos/inimigos/guarda.tres` e `lanceiro.tres`.
- Teste: `godot --headless --fixed-fps 60 res://testes/robo_casa_do_prefeito.tscn` joga a cena inteira, depois fecha passagens de propósito, se abriga das lanças e perde uma luta, e por fim começa de cada parte. Para rodar só um pedaço, escreva no fim `-- certo`, `-- errado` ou `-- partes`.
- As cenas S3 a S10 têm cenário, luz e gente modelados, com falas, regras e movimento completos. Cada uma vem logo depois da anterior e também abre sozinha com F6:

| Cena | Arquivo em `cenas/` | O que o jogador faz | Cenário em `scripts/` |
|---|---|---|---|
| S3 O esconderijo | `esconderijo.tscn` | leva os cristãos pela cidade à noite, sem ser visto, e segura três escadas; na última está Valente | `becos.gd`, `caminho_do_palacio.gd` |
| S4 As lâmpadas | `lampadas.tscn` | anda pelo corredor enquanto as lâmpadas se apagam; ergue o portão e salva as famílias | `sotao.gd`, `portao_de_ferro.gd` |
| S5 A denúncia | `denuncia.tscn` | vai até o trono, responde a Diocleciano e entrega a espada, o escudo e o cinto | `sala_do_trono.gd` |
| S6 As flechas | `flechas.tscn` | `E` trava o corpo na hora de cada flecha; no fim, apertar rápido para não desmaiar | `campo_das_flechas.gd` |
| S7 A casa de Irene | `casa_de_irene.tscn` | repete sequências de memória para voltar a mover o corpo; escolhe a carroça ou a escada | `casa_de_irene.gd` |
| S8 Os degraus | `degraus.tscn` | sobe de bengala: `J` dá a rasteira, `E` manda ficar; no alto, fala com o imperador | `palatino.gd` |
| S9 O fim | `o_fim.tscn` | anda entre as fileiras; `E` pode parar tudo, e ele escolhe não parar | `palatino.gd` |
| S10 Lucina | `lucina.tscn` | assiste ao sonho, ao resgate do corpo e às oito lâmpadas | `subterraneo.gd` |

- Os cenários de S3 a S10 herdam de `scripts/roma_em_blocos.gd`: o script diz as medidas e a colisão, e cada bloco ganha o material da sua cor ou um modelo de `arte/modelos/cenario/roma/`. As peças saem de `python ferramentas/construir_pecas_de_roma.py [nomes]`. Trocar um material por `""` tira do modelo as partes feitas dele. Panos pequenos ficam em `scripts/pano_dobrado.gd`, e o sangue pintado, em `scripts/mancha_de_sangue.gd` (some com `Ajustes.sem_sangue`).
- As falas de cada cena estão em `scripts/falas_NOME.gd`, e o que é narrado, em `scripts/narracoes.gd`. O começo de cada `scripts/cena_NOME.gd` diz o que vem da Paixão e o que é criação.
- Violência reduzida, ainda sem menu: o arquivo `ajustes.cfg`, na pasta de dados do jogo (no Godot: Projeto > Abrir Pasta de Dados do Usuário), aceita `[violencia]` com `sem_sangue=true` e `martirio_escuro=true`, e `[comandos]` com `segurar_para_resistir=true`. Tudo começa desligado. Ver `scripts/ajustes.gd`.
- Testes: `testes/robo_NOME.tscn` joga cada cena, e `testes/robo_da_fase.tscn` confere que as doze cenas se encadeiam, do treino ao resgate do corpo.

## Vozes
- Cada fala procura sozinha o seu áudio em `audio/vozes/<cena>/<fala>.ogg`. A lista do que gravar e o passo a passo estão em `audio/vozes/LEIA-ME.md`.
- Som: o canal `Vozes` leva as falas, e o canal `Jogo`, todo o resto, que abaixa enquanto alguém fala. Ver `scripts/vozes.gd`.
- Teste: `godot --headless res://testes/robo_vozes.tscn` (sem `--fixed-fps`).

## Cinemáticas
- `cenas/casa.tscn`: cenas 1 e 2 do roteiro, com a casa e o quintal já com texturas (personagens e ônibus ainda em blocos), da cozinha até o último banco do ônibus. Abra a cena no Godot e aperte F6. No fim, ela passa sozinha para a viagem.
- `cenas/viagem.tscn`: cena 3 do roteiro, a viagem de ônibus e a chegada à catedral, até Raphael descer por último. Também pode ser aberta sozinha com F6.
- `cenas/padre.tscn`: cenas 4 a 10 do roteiro, do jardim à acolhida no altar. O jogador anda no jardim e na nave, e no fim explora a catedral livremente. Começa no último quadro da viagem. Aqui, segurar Enter pula só para a parte seguinte (nave, bênção, exploração).
- A casa é montada com peças separadas dentro do nó `Casa`: dá para mover, trocar ou apagar cada móvel no editor. Paredes, armários, porta, louça e quintal vêm de `ferramentas/construir_casa.py`. Ao mudar paredes ou janela, rode com `--luz` para refazer a luz da cozinha.
- Teclas: T (legenda em português ou inglês), segurar Enter (pular), R (recomeçar). No controle: Y, Start (segurar) e o botão de recomeçar.
- Os enquadramentos são as câmeras dentro do nó `Tomadas`, e o texto fica em `scripts/falas_casa.gd` e `scripts/falas_padre.gd`.
- Teste: `godot --headless --fixed-fps 60 res://testes/robo_casa.tscn` confere as falas, o corte único e se Raphael e os pais nunca dividem o quadro.
- Teste: `godot --headless --fixed-fps 60 res://testes/robo_viagem.tscn` confere se não há corte, o celular, a sombra da torre, a ordem de descida e os 5 + 3 segundos de porta vazia.
- Teste: `godot --headless --fixed-fps 60 res://testes/robo_padre.tscn` joga a cena do padre inteira e confere falas, cortes, quem aparece no quadro, a mão no ombro, o passo do padre e o segundo de luz na testa.
- Peças comuns: `scripts/cinematica.gd` (cortina, sons, pular, próxima cena), `cenas/onibus.tscn` (o mesmo ônibus nas duas cenas), `scripts/cidade.gd` (as ruas), `scripts/camera_cinematica.gd` (câmera única para cenas que misturam cinemática e jogo) e `cenas/faixa_dialogo.tscn` (conversa com foto durante o jogo).

## Catedral
Abra `cenas/catedral.tscn` e aperte F6 para andar pela catedral em blocos cinzas, por fora e por dentro. Tudo está aberto, para avaliar tamanhos e caminhos.

| Ação | Teclado e mouse | Controle |
|---|---|---|
| Andar | WASD ou setas | Analógico esquerdo |
| Correr | Shift | B |
| Olhar | Mouse | Analógico direito |
| Mapa | M | Y |
| Ir direto a um lugar | 1 a 9 | |
| Recomeçar | R | Back |

As medidas ficam em `scripts/catedral.gd`, e os santos, em `scripts/obras_catedral.gd`. O teste `godot --headless --fixed-fps 60 res://testes/robo_catedral.tscn` percorre a catedral a pé e confere se as 18 obras são alcançáveis e se a luz da bênção chega ao banco de Raphael.
