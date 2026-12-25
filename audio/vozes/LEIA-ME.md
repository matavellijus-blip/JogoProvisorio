# Vozes

- `lista.json`: as 316 falas do jogo, com código (`SEB-01`), personagem, texto a dizer, tom e tradução. As falas da Roma antiga estão em latim; `dizer` traz a grafia que uma voz italiana lê com a pronúncia da Igreja, com acento na sílaba forte.
- Para pôr áudios no jogo: junte os arquivos em uma pasta, com o código no nome (`SEB-01.mp3`, ou `SEB-01 a SEB-10.mp3` para várias falas seguidas), e rode `python ferramentas/receber_vozes.py PASTA`. Ele corta silêncios, iguala o volume, grava em `<cena>/<fala>.ogg` e diz o que falta.
- Não é preciso mexer em código. `scripts/vozes.gd` acha o áudio pela fala, e a legenda, a faixa, o narrador, a boca e os gestos seguem a duração dele. Fala sem áudio continua no tempo de leitura.
- Fala nova ou mudada: atualize `lista.json`. `godot --headless res://testes/robo_vozes.tscn` aponta o que está fora de dia e o que falta gravar.
