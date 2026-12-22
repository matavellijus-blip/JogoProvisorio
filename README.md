# They All Live in the End

Projeto de jogo para PC, feito na engine Godot 4.8, com destino à Steam.

## Estrutura
- `cenas/`: fases, menus e personagens
- `scripts/`: código do jogo (GDScript)
- `arte/`: imagens e animações
- `audio/`: músicas e efeitos sonoros (`provisorio/` tem sons gerados por código, só para teste)
- `testes/`: robô que confere as regras de movimento e combate e joga a fase de teste inteira sozinho

## Jogar
Abra o projeto no Godot e aperte F5. Controle de Xbox também funciona.

| Ação | Teclado e mouse | Controle |
|---|---|---|
| Andar, escadas | WASD ou setas | Analógico esquerdo |
| Pular | Espaço | A |
| Golpear | J ou clique esquerdo | X ou RB |
| Defender e parry | L ou clique direito | LB |
| Esquivar | K ou Shift | B |
| Recomeçar | R | Back |

## Rodar o teste
`godot --headless --fixed-fps 120 res://testes/robo.tscn`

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
