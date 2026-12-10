# Missão na Macaca

Protótipo jogável em Godot 4 do jogo da disciplina de Desenvolvimento de Jogos, montado a partir do GDD.

## Como abrir

1. Instale o Godot 4.3 ou mais novo (versão padrão, GDScript).
2. No Project Manager, clique em **Importar** e escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** para jogar.

## Controles

| Comando | Ação |
| --- | --- |
| W A S D | Mover o MegaChad |
| Mouse | Mirar (o tiro é automático) |
| Clique | Escolher cartas e comprar na loja |
| Esc | Pausar |

## O que já funciona

- **4 fases:**
  1. Terra: os bonecos vêm cada vez mais rápido até a vida chegar a 0. Aí o MegaChad desmaia, é abduzido e o jogo vai para a fase 2.
  2. Galáxia distante: 30 abates para avançar.
  3. Perto de um sol: 45 abates para avançar.
  4. Perto de um buraco negro: luta contra a Macaca.
- **Vida:** começa em 100, e cada toque de inimigo ou tiro da Macaca tira 10. Nas fases 2 a 4, chegar a 0 encerra a partida.
- **Buffs cumulativos:** mais balas, cadência, dano, velocidade, ricochete e raio (o raio atravessa os inimigos em linha reta).
  - **Temporários:** caem dos inimigos e duram 10 segundos.
  - **Cartas no estilo ARAM:** no início das fases 3 e 4, você escolhe 2 cartas entre 3 opções. Elas duram até o fim da partida.
  - **Loja:** abre entre as fases e depois do fim da partida. Ela vende dois tipos de buff:
    - **De partida:** baratos (10, 20, 30...) e valem até o fim da partida atual.
    - **Permanentes:** caros (150, 300, 450...) e valem em todas as partidas seguintes.
- **Moedas:** caem dos inimigos e ficam salvas entre partidas. Quando morre, a Macaca solta 400 moedas, que dão para comprar buffs permanentes.
- **Telas:** a inicial tem Iniciar jogo novo e Fechar. A de pause (Esc) tem Continuar e Voltar para a tela inicial.
- **Música e cenários:** cada fase tem a sua música. A fase 1 acontece numa cidade vista de cima, no chão, e as outras usam fundos de espaço. Os créditos estão em `assets/CREDITOS.md`.
- **HUD:** vida e barra de poder no canto superior esquerdo, e ícones dos buffs centralizados embaixo.
- **Câmera:** segue o jogador e puxa um pouco para a mira, como no Enter the Gungeon.

## O que é provisório

- O MegaChad, os inimigos e a Macaca ainda são desenhados por código (`_draw`). Troque pelos sprites finais quando estiverem prontos.
- Os inimigos ainda estão a definir no GDD. Por enquanto são "bonecos" na Terra e criaturas alienígenas nas outras fases.
- A barra de poder enche com os abates, mas ainda não faz nada.
- Ainda não tem efeitos sonoros nem cutscenes.
- Os números de balanceamento estão no topo de `scripts/main.gd` e `scripts/player.gd`.

## Estrutura

```
project.godot
scenes/main.tscn        cena principal
scripts/main.gd         fases, spawn de inimigos, câmera, fundo
scripts/player.gd       MegaChad: movimento, tiro automático, buffs, vida
scripts/enemy.gd        inimigo básico
scripts/boss.gd         a Macaca
scripts/bullet.gd       tiro do jogador
scripts/enemy_bullet.gd tiro da Macaca
scripts/pickup.gd       moedas e buffs que caem
scripts/ui.gd           HUD, menu, loja, cartas, fim de jogo
scripts/game_state.gd   moedas e buffs permanentes (salvos entre partidas)
assets/music/           músicas de cada fase e do menu
assets/backgrounds/     chão da Terra e fundos de espaço
assets/metrocity/       tiles originais do MetroCity (para montar mais coisas na Terra)
assets/CREDITOS.md      autores e licenças
```
