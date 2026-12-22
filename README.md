# They All Live in the End

Projeto de jogo para PC, feito na engine Godot 4.8, com destino à Steam.

## Estrutura
- `cenas/`: fases, menus e personagens
- `scripts/`: código do jogo (GDScript)
- `estilos/`: como cada santo e cada tipo de inimigo luta (abra o arquivo no Godot e mude os números no Inspetor)
- `arte/`: imagens e animações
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
| Trocar de santo (na arena) | Tab | Y |
| Recomeçar | R | Back |

## Rodar o teste
`godot --headless --fixed-fps 120 res://testes/robo.tscn`

`godot --headless --fixed-fps 120 res://testes/robo_estilos.tscn` põe cada santo contra cada tipo de inimigo, bem e mal jogado, para conferir o equilíbrio.
