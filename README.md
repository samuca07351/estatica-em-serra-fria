# Rota dos Asteroides

Jogo 3D simples de nave espacial feito na game engine **Godot 4**, para a Parte 2 do trabalho de **Computação Gráfica (PUC Minas)**.

- **Aluno:** Samuel Batuira Ferreira Silva (Parte 2 feita individualmente, com autorização do professor)
- **Opção escolhida:** Opção 2, tema livre com game engine (aplicação interativa simples)
- **Engine:** Godot 4.7.2 (gratuita e de código aberto)

![Tela de jogo](presentation/capturas/jogo.jpg)

## Vídeo de demonstração

O vídeo está em [`presentation/demonstracao.mp4`](presentation/demonstracao.mp4) (1 min 31 s, 1280x720, 60 quadros por segundo, com som).

Ele mostra, em ordem: a tela de título com a câmera girando em volta da nave, uma partida com tiros e explosões, a pausa, os cristais de vida extra, a troca de nível, a nave sendo atingida, o fim de jogo e o início de uma nova partida.

O vídeo foi gravado pelo **Movie Maker** do próprio Godot, que grava quadro a quadro sem perder qualidade. Para isso, o jogo foi executado no **modo demonstração**: um piloto automático aperta as mesmas ações de teclado que o jogador (`Input.action_press`), então tudo o que aparece no vídeo é o código normal do jogo funcionando. Na apresentação em aula o jogo é jogado no teclado.

## O que foi feito

O jogador pilota uma nave que voa por um campo de asteroides. Os asteroides vêm do fundo da tela na direção da nave; é preciso desviar ou destruí-los a tiros. Asteroides maiores aguentam mais tiros e valem mais pontos. A cada 20 segundos o nível sobe: os asteroides ficam mais rápidos e aparecem com mais frequência. De vez em quando surge um cristal verde que dá uma vida extra. A partida acaba quando as vidas chegam a zero, e o recorde fica salvo no computador.

### Conteúdo de Computação Gráfica

| Assunto | Onde está no projeto |
|---|---|
| **Modelagem com primitivas e hierarquia de cena**: a nave é montada com cápsula, esfera, prisma, caixas e cilindros, cada peça com sua posição, rotação e escala, todas filhas de um nó `Modelo` | `src/cenas/nave.tscn` |
| **Malha gerada por código**: os asteroides são icosferas (icosaedro subdividido) com os vértices deslocados ao acaso e normais calculadas por face, o que dá o visual low poly; 6 variantes reaproveitadas | `src/scripts/asteroide.gd` |
| **Transformações geométricas a cada quadro**: translação (movimento da nave, dos asteroides e dos tiros), rotação (a nave inclina na direção em que vai; os asteroides giram) e escala (asteroides surgem crescendo; chamas dos motores tremem) | `nave.gd`, `asteroide.gd` |
| **Câmera em perspectiva**: segue a nave com interpolação suave, gira em órbita em volta da nave na tela de título e treme quando a nave é atingida | `principal.gd` (`_atualizar_camera`) |
| **Iluminação e materiais**: luz direcional principal, luz de recorte azulada, luz ambiente, luzes pontuais no motor, no cristal e nas explosões (que se apagam com animação); materiais PBR com cor, metal, rugosidade e emissão | `principal.tscn`, `ambiente.gd`, `explosao.gd` |
| **Shader de céu procedural**: fundo escuro, nebulosa feita com ruído fractal (fBm) e estrelas sorteadas numa grade 3D, tudo calculado por pixel | `src/shaders/ceu_espacial.gdshader` |
| **Efeitos de ambiente**: neblina de distância (os asteroides surgem do escuro), brilho (glow) nas partes que emitem luz e mapeamento de tons | `ambiente.gd` |
| **Sistemas de partículas**: rastro dos motores, fogo e destroços das explosões | `nave.gd`, `explosao.gd` |
| **Instanciamento (MultiMesh)**: 650 riscos de estrela desenhados a partir de uma única malha, cada um com sua transformação, dando a sensação de velocidade | `src/scripts/estrelas.gd` |
| **Detecção de colisão**: esfera contra caixa (asteroide contra nave) e teste "varrido" no eixo Z, que olha o caminho percorrido no passo inteiro, para o tiro rápido não atravessar o asteroide sem acertar | `principal.gd` (`_testar_colisoes`) |
| **Interface 2D sobre a cena 3D**: placar, recorde, nível, ícones de vidas desenhados com polígonos, avisos animados e telas de título, pausa e fim de jogo | `src/scripts/hud.gd` |
| **Som gerado por código**: laser, explosões, dano, cristal e uma música em laço, todos sintetizados com ondas e ruído filtrado, sem arquivos de áudio | `src/scripts/sons.gd` |

Nenhum modelo, textura, som ou fonte de terceiros foi usado: tudo é criado pelo próprio projeto.

## Como jogar

| Tecla | Ação |
|---|---|
| W A S D ou setas | Mover a nave |
| Espaço (ou J) | Atirar |
| Enter | Começar / jogar de novo |
| P ou Esc | Pausar e continuar |
| F11 | Tela cheia |

Também funciona com controle de videogame (analógico esquerdo, botão A para atirar e Start para começar e pausar).

**Pontos:** asteroide pequeno 10, médio 20 (2 tiros), grande 30 (3 tiros); cristal 50 e +1 vida (máximo de 5). Começa com 3 vidas; depois de levar dano a nave pisca e fica 2 segundos invulnerável.

## Como executar

1. Baixe o Godot 4.7 (ou mais novo) em <https://godotengine.org/download>. A versão padrão já serve; não precisa instalar, é só descompactar.
2. Abra o Godot, clique em **Importar**, escolha o arquivo `src/project.godot` e depois em **Importar e Editar**.
3. Aperte **F5** (ou o botão de "play" no canto superior direito) para jogar.

Pela linha de comando (Windows, na pasta do repositório):

```
Godot_v4.7.2-stable_win64.exe --path src
```

- **Modo demonstração** (piloto automático): `Godot_v4.7.2-stable_win64.exe --path src -- --demo`
- **Computador sem placa de vídeo dedicada:** acrescente `--rendering-method gl_compatibility` para usar o renderizador OpenGL, mais leve.

### Como o vídeo foi gravado

```
Godot_v4.7.2-stable_win64_console.exe --path src --always-on-top --write-movie demonstracao.avi --fixed-fps 60 -- --demo
ffmpeg -i demonstracao.avi -c:v libx264 -preset slower -b:v 2100k -x264-params aq-mode=3 -pix_fmt yuv420p -pass 1 -an -f mp4 NUL
ffmpeg -i demonstracao.avi -c:v libx264 -preset slower -b:v 2100k -x264-params aq-mode=3 -pix_fmt yuv420p -pass 2 -c:a aac -b:a 96k -movflags +faststart presentation/demonstracao.mp4
```

O Godot grava um AVI (MJPEG) no tamanho da janela do projeto (1280x720), com o tempo fixo de 1/60 s por quadro, então o vídeo sai liso mesmo que o computador demore para desenhar. O ffmpeg converte para MP4 (H.264) em duas passadas, para o arquivo ficar com menos de 25 MB, o limite de envio pelo site do GitHub.

A opção `--always-on-top` é importante no Windows: se a janela do jogo ficar escondida atrás de outras, o Godot deixa de desenhar alguns quadros e o vídeo sai com trechos congelados. No fim da gravação o Godot informa quantos quadros desenhou; esse número precisa bater com a duração (aqui, 5456 quadros = 90,9 s a 60 por segundo).

## Estrutura do repositório

```
README.md                      este arquivo
presentation/
  demonstracao.mp4             vídeo de demonstração
  capturas/                    imagens do jogo usadas neste README
src/                           projeto Godot (arquivos editáveis)
  project.godot                configuração do projeto
  icon.svg                     ícone
  cenas/
    principal.tscn             cena principal: câmera, luzes, mundo, interface e sons
    nave.tscn                  modelo da nave montado com primitivas
  scripts/
    principal.gd               estados do jogo, criação de objetos, colisões, pontos e câmera
    nave.gd                    controle, inclinação, tiro e efeitos dos motores
    asteroide.gd               malha procedural, giro e dano dos asteroides
    tiro.gd                    laser
    cristal.gd                 cristal de vida extra (octaedro)
    explosao.gd                partículas de fogo, destroços e clarão
    estrelas.gd                campo de estrelas com MultiMesh
    ambiente.gd                céu, luz ambiente, neblina e brilho
    hud.gd                     interface 2D
    sons.gd                    síntese dos sons e da música
    controles.gd               mapeamento de teclado e controle
    piloto_automatico.gd       modo demonstração usado na gravação do vídeo
  shaders/
    ceu_espacial.gdshader      shader do céu procedural
```

Os arquivos `.uid` ao lado dos scripts e o `icon.svg.import` são gerados pelo Godot 4 para identificar e importar cada arquivo e devem ficar no repositório. A pasta `src/.godot/` é um cache que o Godot recria sozinho ao abrir o projeto (está no `.gitignore`).

## Imagens

| Título | Explosão | Pausa | Fim de jogo |
|---|---|---|---|
| ![Título](presentation/capturas/titulo.jpg) | ![Explosão](presentation/capturas/explosao.jpg) | ![Pausa](presentation/capturas/pausa.jpg) | ![Fim de jogo](presentation/capturas/fim.jpg) |
