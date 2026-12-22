# They All Live in the End

Projeto de jogo para PC, feito na engine Godot 4.8, com destino à Steam.

## Estrutura
- `cenas/`: fases, menus e personagens
- `scripts/`: código do jogo (GDScript)
- `arte/`: imagens e animações
- `audio/`: músicas e efeitos sonoros
- `testes/`: robô que joga a fase de teste sozinho e confere pulo, esquiva, dano, queda e fim de fase

## Jogar
Abra o projeto no Godot e aperte F5. Controles: A/D ou setas (andar), Espaço (pular), J ou clique (atacar), K ou Shift (esquivar), R (recomeçar). Controle de Xbox também funciona.

## Rodar o teste
`godot --headless --fixed-fps 120 res://testes/robo.tscn`

## Cinemáticas
- `cenas/casa.tscn`: cenas 1 e 2 do roteiro em blocos cinzas, da cozinha até o último banco do ônibus. Abra a cena no Godot e aperte F6.
- Teclas: T (legenda em português ou inglês), segurar Enter (pular), R (recomeçar). No controle: Y, Start (segurar) e o botão de recomeçar.
- Os enquadramentos são as câmeras dentro do nó `Tomadas`, e o texto fica em `scripts/falas_casa.gd`.
- Teste: `godot --headless --fixed-fps 60 res://testes/robo_casa.tscn` confere as falas, o corte único e se Raphael e os pais nunca dividem o quadro.
