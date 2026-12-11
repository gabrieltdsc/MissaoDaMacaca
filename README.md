# Missão da Macaca

Protótipo jogável em Godot 4 do jogo da disciplina de Desenvolvimento de Jogos, montado a partir do GDD.

## Como abrir

1. Instale o Godot 4.4 ou mais novo (versão padrão, GDScript).
2. No Project Manager, clique em **Importar** e escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** para jogar.

## Controles

| Comando | Ação |
| --- | --- |
| W A S D | Mover o MegaChad |
| Mouse | Mirar (o tiro é automático) |
| E | Especial da arma (com a barra de PODER cheia) |
| Clique | Escolher cartas, armas e comprar na loja |
| Clique / Espaço / Enter | Avançar as falas das cutscenes (Esc pula) |
| Esc | Pausar |

## O que já funciona

- **4 fases:**
  1. Terra: os Chinelões Raivosos vêm cada vez mais rápido até a vida chegar a 0. Aí o MegaChad desmaia, é abduzido, rola a **cutscene da abdução** e o jogo vai para a fase 2.
  2. Galáxia distante (Capivaras Astronautas): 45 abates para avançar. Depois da loja, rola a **cutscene do desafio da Macaca**.
  3. Perto de um sol (Abacaxis Flamejantes): 60 abates para avançar.
  4. Perto de um buraco negro: luta contra a Macaca (com Bules do Vazio de ajudantes). Quando ela cai, o comandante Tuk Tuk Sahur aparece numa cutscene, reconhece a aura do MegaChad e manda os alienígenas recuarem.
- **História:** macacos alienígenas de outra galáxia querem invadir a Terra. Eles abduzem o MegaChad para servir de alvo e treinar a inteligência artificial deles a caçar humanos.
- **Game Over (da fase 2 em diante):** toca o som de morte, o comandante Tuk Tuk Sahur avisa que o treinamento da IA terminou e libera a invasão. Depois vem a cutscene na Terra com alienígenas correndo atrás dos humanos e raios laser caindo do céu, explodindo carros e lixeiras. Depois a tela fica vermelha com GAME OVER, escurece até sobrar só o texto e aparece o botão para voltar à tela inicial.
- **Loja no menu:** a loja de buffs permanentes também abre pela tela inicial.
- **Cutscenes:** cena 2.5D dentro da nave (piso em perspectiva, personagens ampliados em pixel art), com texto aparecendo letra por letra e fade para o preto antes da fase seguinte. As falas ficam no topo de `scripts/main.gd`.
- **A Macaca:** gorila fortão de vestido rosa, com antenas e terceiro olho alienígenas. Tem 6000 de vida e 4 ataques:
  - **Anel:** rajadas de tiros em círculo.
  - **Espiral:** metralha tiros girando.
  - **Soco Brutal:** mostra uma seta vermelha, avança e arremessa o jogador longe (25 de dano).
  - **Pisão:** pula e solta uma onda de choque que empurra (15 de dano).
  - Com menos da metade da vida fica **furiosa**: ataca mais rápido, solta mais tiros e chama ajudantes.
- **Armas** (menu Armas na tela inicial; todas têm o mesmo dano base):
  - **Pistola:** tiro reto. Especial: tiro gigante em linha reta que mata todos os inimigos.
  - **Bola de Fogo:** explode ao acertar, fere quem estiver perto e pode empurrar. Especial: explosão enorme no cursor (80% da vida).
  - **Taser:** alcance curto, choque em até 3 inimigos perto, que ficam lentos por 0,25 s. Especial: pulso que atordoa todos em volta por 2,5 s.
  - **Havaiana:** chinelo vermelho girando, teleguiado com curva limitada (se o inimigo desviar muito, erra). Especial: CHINELADA, que arremessa todos longe (90% da vida).
  - Na Macaca, todo especial tira sempre 10% da vida máxima dela.
- **Barra de PODER:** cada abate enche 4%. Cheia, aperte **E** para soltar o especial da arma.
- **Vida:** começa em 100, e cada toque de inimigo ou tiro da Macaca tira 10. Nas fases 2 a 4, chegar a 0 encerra a partida.
- **Buffs cumulativos:** mais balas, cadência, dano, velocidade, ricochete, raio, **fragmentos** (o tiro se parte ao acertar) e **raio em corrente** (choque que pula entre inimigos).
  - **Temporários:** caem dos inimigos e duram 10 segundos.
  - **Cartas no estilo ARAM:** no início das fases 3 e 4, você escolhe 2 cartas entre 3 opções. Além dos buffs, existem 9 cartas especiais: Vampirismo, Casca Grossa, Golpe Crítico, Bala Gigante, Ímã, Última Chance, Espinhos, Tiro em Cadeia (o tiro pula para +1 inimigo por carta) e Ganância.
  - **Loja:** abre entre as fases e depois do fim da partida. Ela vende dois tipos de buff:
    - **De partida:** baratos (10, 20, 30...) e valem até o fim da partida atual.
    - **Permanentes:** caros (150, 300, 450...) e valem em todas as partidas seguintes.
- **Moedas:** caem dos inimigos e ficam salvas entre partidas. Quando morre, a Macaca solta 400 moedas.
- **Visual estilo HD-2D (imitação em 2D):** sprites em pixel art num mundo renderizado em alta resolução (movimento suave), luzes dinâmicas (herói, Macaca, bolas de fogo, explosões, sol e buraco negro), bloom, desfoque de profundidade em cima e embaixo da tela (tilt-shift), fundo do espaço com parallax, sombras de nuvem passando na Terra, partículas de ambiente em cada fase, sombras no chão, estilhaços, tremor de tela e a fonte pixelada Tiny5. O pós-processamento está em `shaders/hd2d.gdshader` e os ajustes de cada fase em `PHASE_LOOK`, no topo de `scripts/main.gd`.
- **Música e cenários:** cada fase tem a sua música. Os créditos estão em `assets/CREDITOS.md`.

## O que é provisório

- Ainda não tem efeitos sonoros.
- Os números de balanceamento estão no topo de `scripts/main.gd`, `scripts/player.gd` e `scripts/boss.gd`.

## Sprites

Os sprites são desenhados como texto em `assets/sprites/gerar_sprites.py` (cada letra é uma cor). Para mudar um personagem, edite o desenho e rode `python gerar_sprites.py .` dentro da pasta `assets/sprites` (precisa do Pillow). Também dá para editar os PNGs direto num editor de pixel art: a metade de baixo de cada PNG é a silhueta branca usada para piscar quando leva dano.

## Estrutura

```
project.godot
scenes/main.tscn        cena principal
scripts/main.gd         fases, cutscenes, spawn de inimigos, câmera, fundo, especiais em área
scripts/player.gd       MegaChad: movimento, armas, especiais, buffs, vida
scripts/enemy.gd        inimigos comuns (um bicho por fase)
scripts/boss.gd         a Macaca e os ataques dela
scripts/commander.gd    imagem do Tuk Tuk Sahur, comandante Pro Max (só aparece nas cutscenes)
scripts/bullet.gd       tiros do jogador (pistola, bola de fogo, havaiana, fragmentos)
scripts/enemy_bullet.gd tiro da Macaca
scripts/pickup.gd       moedas e buffs que caem
scripts/cutscene.gd     cutscenes de diálogo em 2.5D (abdução, desafio, vitória)
scripts/gameover.gd     cutscene de Game Over (invasão da Terra)
scripts/fx.gd           efeitos: estilhaços, raios, explosões, textos de impacto
scripts/gfx.gd          desenho de sprites, sombras, brilhos, luzes e texto pixelado
scripts/ambient.gd      partículas de ambiente de cada fase
shaders/hd2d.gdshader   pós-processamento HD-2D (bloom + desfoque de profundidade)
scripts/ui.gd           HUD, menu, armas, loja, cartas, fim de jogo
scripts/game_state.gd   moedas, arma escolhida, buffs, cartas e a fonte
assets/sprites/         sprites em pixel art + gerar_sprites.py
assets/fonts/           fonte Tiny5 (licença OFL)
assets/music/           músicas de cada fase e do menu
assets/backgrounds/     chão da Terra e fundos de espaço
assets/metrocity/       tiles originais do MetroCity
assets/CREDITOS.md      autores e licenças
```
