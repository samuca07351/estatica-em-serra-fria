# Estática em Serra Fria

Jogo 3D curto de mistério e terror em primeira pessoa, feito na game engine **Godot 4**, para a Parte 2 do trabalho de **Computação Gráfica (PUC Minas)**.

- **Aluno:** Samuel Batuira Ferreira Silva (Parte 2 feita individualmente, com autorização do professor)
- **Opção escolhida:** Opção 2, tema livre com game engine (aplicação interativa simples)
- **Engine:** Godot 4.7.2 (gratuita e de código aberto)

![Dona Marta no Café da Serra](presentation/capturas/cafe.jpg)

## Vídeo de demonstração

O vídeo está em [`presentation/demonstracao.mp4`](presentation/demonstracao.mp4) (7 min 11 s, 960x540, 30 quadros por segundo, com som).

Ele mostra a história inteira, do título ao fim: o prólogo, a chegada à cidade, as conversas no café, o minijogo do transmissor, a fita na ponte, as aparições do vulto, a floresta, a cabana e o epílogo.

O vídeo foi gravado pelo **Movie Maker** do próprio Godot, que grava quadro a quadro sem perder qualidade. Para isso, o jogo foi executado no **modo demonstração**: um piloto automático aperta as mesmas ações de teclado que o jogador (`Input.action_press`), então tudo o que aparece no vídeo é o código normal do jogo funcionando. Na apresentação em aula o jogo é jogado no teclado e no mouse.

## A história

Serra Fria, Minas Gerais, outubro de 1994. Há três noites, a rádio da cidade saiu do ar às 3h33 da manhã, e na mesma noite Lúcia, a locutora do programa da madrugada, desapareceu. O jogador é quem veio de Belo Horizonte para consertar o transmissor.

A história tem cinco capítulos:

1. **A chegada:** o jogador chega de carro, lê a placa da cidade e entra no Café da Serra, onde conversa com a dona do café, com o delegado e com um senhor que dorme sobre a mesa.
2. **O sinal:** na rádio, liga o transmissor e procura no dial uma frequência escondida (minijogo 2D). No meio do chiado, uma voz pede ajuda.
3. **A ponte:** na ponte do rio, perto de um poste que pisca, encontra a fita e o caderno da Lúcia. Do outro lado do rio, um vulto observa.
4. **A floresta:** a trilha escura até o lago, com a lanterna falhando e o vulto aparecendo no caminho.
5. **A cabana:** na cabana do lago, a fita revela o que aconteceu com a Lúcia.

Jogando com calma, lendo tudo e explorando, a história leva cerca de 10 minutos. No modo demonstração ela leva 7 minutos.

Personagens, lugares, textos e música são originais. A atmosfera (cidade pequena, neblina, mistério na floresta e uma rádio estranha) é inspirada em séries e jogos de mistério dos anos 90, sem usar nada deles.

## O que foi feito

O jogo combina exploração em **3D**, em primeira pessoa e com lanterna, com interface em **2D** por cima: diálogos, notas em papel, o objetivo atual e o minijogo de sintonia do rádio. A imagem passa por um filtro que imita os consoles dos anos 90: baixa resolução, poucas cores com pontilhado, vinheta e chiado de TV nos sustos.

### Conteúdo de Computação Gráfica

| Assunto | Onde está no projeto |
|---|---|
| **Modelagem com primitivas e hierarquia de cena**: a cidade inteira é montada por código com caixas, cilindros, prismas e esferas: casas, capela, o café com o interior (balcão, banquetas, mesas, jukebox, relógio), a rádio, a ponte com rampas, a cabana e o carro. Os personagens e o vulto são montados com primitivas em nós filhos (tronco, cabeça, braços) | `src/scripts/mundo.gd`, `personagem.gd`, `vulto.gd` |
| **Malhas geradas por código** (`SurfaceTool`): a antena de 27 m é uma treliça de vigas unidas numa malha só; a trilha é uma faixa de triângulos que segue uma polilinha; as árvores (pinheiro e araucária) juntam cilindros e cones numa malha com duas superfícies | `mundo.gd` (`_criar_radio`, `_viga`, `_criar_trilha`, `_malha_pinheiro`, `_malha_araucaria`) |
| **Instanciamento (MultiMesh)**: cerca de 1.500 árvores desenhadas a partir de duas malhas, cada uma com rotação e escala próprias | `mundo.gd` (`_plantar`) |
| **Transformações geométricas**: o jogador anda pela direção da entrada girada pela base do corpo; a câmera gira em Y no corpo e em X na cabeça; a cabeça balança ao andar; os personagens viram a cabeça para o jogador (`to_local` e `atan2`) e respiram (escala) | `jogador.gd`, `personagem.gd` |
| **Câmeras**: primeira pessoa com olhar pelo mouse ou pelas setas; câmera da tela de título que desliza pela rua com `look_at`; viradas automáticas de câmera nas cenas de susto, com interpolação (tween) | `jogador.gd`, `principal.gd` (`_virar_para`, `_mover_camera_titulo`) |
| **Iluminação**: luz da lua (direcional, com sombras), luz ambiente, lanterna (spot com sombra), faróis do carro, cerca de 25 luzes pontuais (postes, café, néon, rádio, cabana), lâmpadas com mau contato, luzes vermelhas da antena piscando e a luz fria do vulto | `mundo.gd`, `jogador.tscn`, `vulto.gd` |
| **Materiais e texturas procedurais**: materiais PBR; texturas de ruído (`FastNoiseLite` e `NoiseTexture2D`) com mapeamento triplanar em coordenadas do mundo; piso xadrez criado pixel a pixel; materiais emissivos nas janelas, lâmpadas e mostradores | `mundo.gd` (`_criar_materiais`) |
| **Neblina**: neblina exponencial de distância e neblina volumétrica, que mostra o cone da lanterna e o halo dos postes | `mundo.gd` (`_criar_ambiente`) |
| **Shader de céu**: gradiente noturno, estrelas sorteadas numa grade 3D, lua com halo e nuvens de ruído fractal (fBm) que passam devagar | `src/shaders/ceu_noturno.gdshader` |
| **Shader de água**: a normal da superfície é perturbada por ruído animado, e as luzes refletem tremendo no rio e no lago | `src/shaders/agua.gdshader` |
| **Shader de pós-processamento**: a imagem 3D é lida em 480x270, as cores são reduzidas com pontilhado ordenado (matriz de Bayer 4x4) e entram vinheta, linhas de varredura, granulado e, nos sustos, estática com faixas deslocadas e aberração cromática | `src/shaders/tela_antiga.gdshader` |
| **Interface 2D sobre a cena 3D**: diálogos com efeito de máquina de escrever, notas em papel, objetivo, títulos de capítulo, pausa, tela final e o minijogo do transmissor desenhado com `_draw()` (escala de frequências, ponteiro, visor, medidor de sinal e osciloscópio) | `src/scripts/hud.gd`, `sintonia.gd` |
| **Colisão e física**: `CharacterBody3D` com cápsula; caixas, cilindros e plano como colisores; rampas inclinadas na ponte; paredes invisíveis nas margens do rio | `jogador.gd`, `mundo.gd` |
| **Seleção de objetos**: o objeto que o jogador pode usar é escolhido pelo ângulo entre a direção da câmera e o objeto, e pela distância | `principal.gd` (`_procurar_interativo`) |
| **Som 3D e síntese**: a jukebox, o rio e os rádios tocam posicionados no espaço, com volume caindo pela distância; todos os sons são sintetizados por código (vento, chiado, voz de rádio invertida, música original da jukebox, passos, sustos) | `src/scripts/sons.gd` |

Nenhum modelo, textura, som ou música de terceiros foi usado: tudo é criado pelo próprio projeto. Os textos usam fontes do sistema (Courier New e Georgia, no Windows).

## Como jogar

| Tecla | Ação |
|---|---|
| W A S D | Andar |
| Mouse ou setas | Olhar em volta |
| E (ou Espaço, Enter, clique) | Interagir, avançar o diálogo, fechar a nota |
| F | Ligar e desligar a lanterna |
| Esc ou P | Pausar e continuar |
| F11 | Tela cheia |

No minijogo do transmissor, A e D (ou as setas) giram o dial. Quando o sinal fica limpo, é só soltar a tecla.

Também funciona com controle de videogame (analógicos para andar e olhar, A para interagir, Y para a lanterna, Start para pausar).

## Como executar

1. Baixe o Godot 4.7 (ou mais novo) em <https://godotengine.org/download>. A versão padrão já serve; não precisa instalar, é só descompactar.
2. Abra o Godot, clique em **Importar**, escolha o arquivo `src/project.godot` e depois em **Importar e Editar**.
3. Aperte **F5** (ou o botão de "play" no canto superior direito) para jogar.

Pela linha de comando (Windows, na pasta do repositório):

```
Godot_v4.7.2-stable_win64.exe --path src
```

- **Modo demonstração** (piloto automático): `Godot_v4.7.2-stable_win64.exe --path src -- --demo`
- **Computador sem placa de vídeo dedicada:** acrescente `--rendering-method gl_compatibility` para usar o renderizador OpenGL, mais leve (nele a neblina volumétrica não aparece).

### Como o vídeo foi gravado

```
Godot_v4.7.2-stable_win64_console.exe --path src --always-on-top --write-movie gravacao.avi --fixed-fps 30 -- --demo
ffmpeg -i gravacao.avi -vf scale=960:540:flags=area -c:v libx264 -preset slower -b:v 380k -x264-params aq-mode=3 -pix_fmt yuv420p -pass 1 -an -f mp4 NUL
ffmpeg -i gravacao.avi -vf scale=960:540:flags=area -c:v libx264 -preset slower -b:v 380k -x264-params aq-mode=3 -pix_fmt yuv420p -pass 2 -c:a aac -b:a 64k gravacao-540p.mp4
ffmpeg -i gravacao-540p.mp4 -c:v copy -af loudnorm=I=-20:TP=-1.5:LRA=14 -ar 48000 -c:a aac -b:a 64k -movflags +faststart presentation/demonstracao.mp4
```

O Godot grava um AVI (MJPEG) no tamanho da janela do projeto (1280x720), com o tempo fixo de 1/30 s por quadro, então o vídeo sai liso mesmo que o computador demore para desenhar. O ffmpeg reduz a imagem para 960x540 (o filtro de tela já desenha em 480x270, então 960x540 é exatamente o dobro) e converte para MP4 (H.264) em duas passadas, para o arquivo ficar com menos de 25 MB, o limite de envio pelo site do GitHub. A última linha só equilibra o volume do som.

A opção `--always-on-top` é importante no Windows: se a janela do jogo ficar escondida atrás de outras, o Godot deixa de desenhar alguns quadros e o vídeo sai com trechos congelados.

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
    principal.tscn             cena principal: mundo, jogador, câmera do título, filtro de tela, interface e sons
    jogador.tscn               jogador em primeira pessoa com câmera e lanterna
  scripts/
    principal.gd               estados do jogo, história, interações, cenas de susto e câmera do título
    roteiro.gd                 todos os textos: prólogo, falas, notas, objetivos e epílogo
    mundo.gd                   monta a cidade, a floresta, a ponte, a cabana, as luzes e as colisões
    jogador.gd                 movimento, olhar, balanço da cabeça, passos e lanterna
    personagem.gd              personagens de poucos polígonos que respiram e olham para o jogador
    vulto.gd                   o homem de casaco cinza
    hud.gd                     interface 2D
    sintonia.gd                minijogo 2D do transmissor
    sons.gd                    síntese de todos os sons e da música
    controles.gd               mapeamento de teclado, mouse e controle
    piloto_automatico.gd       modo demonstração usado na gravação do vídeo
  shaders/
    tela_antiga.gdshader       filtro de tela no estilo dos consoles antigos
    ceu_noturno.gdshader       céu noturno procedural
    agua.gdshader              água do rio e do lago
```

Os arquivos `.uid` ao lado dos scripts e o `icon.svg.import` são gerados pelo Godot 4 para identificar e importar cada arquivo e devem ficar no repositório. A pasta `src/.godot/` é um cache que o Godot recria sozinho ao abrir o projeto (está no `.gitignore`).

## Imagens

| Título | Rua | Transmissor | Ponte |
|---|---|---|---|
| ![Título](presentation/capturas/titulo.jpg) | ![Rua](presentation/capturas/rua.jpg) | ![Transmissor](presentation/capturas/transmissor.jpg) | ![Ponte](presentation/capturas/ponte.jpg) |

| Trilha | Cabana | Porta | Fim |
|---|---|---|---|
| ![Trilha](presentation/capturas/trilha.jpg) | ![Cabana](presentation/capturas/cabana.jpg) | ![Porta](presentation/capturas/porta.jpg) | ![Fim](presentation/capturas/fim.jpg) |
