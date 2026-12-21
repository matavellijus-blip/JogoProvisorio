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
