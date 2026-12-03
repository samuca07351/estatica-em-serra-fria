# Estática em Serra Fria

`PPC-CC: PUC Poços de Caldas - Ciência da Computação`

`Disciplina: Computação Gráfica`

`2026 - 2º semestre`

## Integrante

- Samuel Batuira Ferreira Silva (samuca07351 - samuelbatuira767@gmail.com)

A Parte 1 é individual. A Parte 2, prevista para dupla, foi feita individualmente, com autorização do professor.

## Professor

- Will

## Tarefa 4

- **Parte 1 (2 pontos): modelagem no Blender**, feita na aula de 02/12. O arquivo editável está em [`src/parte1-blender/auladia2-1.blend`](src/parte1-blender/auladia2-1.blend). O `auladia2-1.blend1` ao lado é a cópia de segurança que o próprio Blender cria ao salvar.
- **Parte 2 (+2 pontos extras): o jogo Estática em Serra Fria**, descrito no resto deste arquivo. Opção 2: tema livre com game engine (aplicação interativa simples). O projeto editável está em [`src/`](src) e o vídeo de demonstração em [`presentation/demonstracao.mp4`](presentation/demonstracao.mp4).

## Ferramentas utilizadas

- **Godot 4.7.2**: game engine gratuita e de código aberto, usada no jogo da Parte 2.
- **GDScript**: a linguagem de programação da Godot, em que o jogo inteiro foi escrito, e a linguagem de shaders da Godot (parecida com GLSL), usada nos seis shaders próprios.
- **Blender**: modelagem da Parte 1.
- **ffmpeg**: conversão do vídeo de demonstração para MP4.
- **Git e GitHub**: versionamento e entrega.

## Parte 2: Estática em Serra Fria

Jogo 3D curto de mistério e terror em primeira pessoa, feito na game engine **Godot 4**.

![O homem que ri, no quarto das cortinas](presentation/capturas/tiroteio.jpg)

## Vídeo de demonstração

O vídeo está em [`presentation/demonstracao.mp4`](presentation/demonstracao.mp4) (9 min 13 s, 960x540, 30 quadros por segundo, com som).

Ele mostra a história inteira, do título ao fim: o prólogo, a chegada à cidade, as conversas no café, o minijogo do transmissor, a fita na ponte, as aparições da criatura, a floresta, o quarto das cortinas dentro da cabana, o tiroteio com o homem que ri, o susto final e o epílogo.

O vídeo foi gravado antes da última rodada de animações (o Elias engatinhando e as pessoas do café falando e gesticulando); essas aparecem jogando.

O vídeo foi gravado pelo **Movie Maker** do próprio Godot, que grava quadro a quadro sem perder qualidade. Para isso, o jogo foi executado no **modo demonstração**: um piloto automático aperta as mesmas ações de teclado que o jogador (`Input.action_press`), então tudo o que aparece no vídeo é o código normal do jogo funcionando. Na apresentação em aula o jogo é jogado no teclado e no mouse.

## A história

Serra Fria, Minas Gerais, outubro de 1994. Há três noites, a rádio da cidade saiu do ar às 3h33 da manhã, e na mesma noite Lúcia, a locutora do programa da madrugada, desapareceu. O jogador é quem veio de Belo Horizonte para consertar o transmissor.

A história tem seis capítulos:

1. **A chegada:** o jogador chega de carro, lê a placa da cidade e entra no Café da Serra, onde conversa com a dona do café, com o delegado e com um senhor que dorme sobre a mesa.
2. **O sinal:** na rádio, liga o transmissor e procura no dial uma frequência escondida (minijogo 2D). No meio do chiado, a voz da Lúcia pede ajuda.
3. **A ponte:** na ponte do rio, encontra a fita e o caderno da Lúcia. Do outro lado do rio, uma criatura alta demais observa.
4. **A floresta:** a trilha escura até o lago, com a lanterna falhando e a criatura aparecendo no caminho.
5. **A cabana:** por fora, uma cabana de madeira com uma luz vermelha vazando pelas frestas. Por dentro, um corredor e uma sala de cortinas vermelhas que não cabem na cabana, com uma música tocando de trás para frente. A fita da Lúcia conta quem mora ali.
6. **O homem que ri:** o Elias, dono da cabana, sumido desde 1987, aparece agachado na poltrona. Em cima da mesa há um revólver com um bilhete do delegado. O Elias avança aos trancos, some e reaparece pela sala. Quando ele cai, a fita volta a tocar sozinha, e a pior coisa da história está bem atrás do jogador.

Jogando com calma, lendo tudo e explorando, a história leva cerca de 12 minutos. No modo demonstração ela leva 9 minutos.

Personagens, lugares, textos, sons e música são originais. A atmosfera (cidade pequena, café de beira de estrada, neblina, uma rádio estranha e uma sala de cortinas vermelhas com piso em zigue-zague) é uma homenagem às séries de mistério dos anos 90, como Twin Peaks, e aos jogos de terror independentes com visual de console antigo, sem usar nada deles: todos os modelos, texturas e sons são criados pelo próprio projeto.

## O que foi feito

O jogo combina exploração em **3D**, em primeira pessoa e com lanterna, com interface em **2D** por cima: diálogos, notas em papel, o objetivo atual, o minijogo de sintonia do rádio e o contador de balas. A imagem passa por um filtro que imita os consoles dos anos 90: baixa resolução, poucas cores com pontilhado, vinheta e chiado de TV nos sustos.

### As criaturas

- **A criatura da estática** (`vulto.gd`): alta e esquelética, com pernas que dobram para trás, um braço que dobra o cotovelo do lado errado, costelas abertas com um mostrador de rádio aceso dentro do peito, uma boca vertical cheia de dentes na barriga e a cabeça pendurada de ponta-cabeça por um pescoço quebrado. Das costas saem duas antenas com a mesma luz vermelha da torre da rádio. A pele usa um shader próprio, e a pose muda em "quadros" (9 por segundo), como animação em stop motion.
- **Elias, o homem que ri** (`elias.gd`): homem agachado de cabelo grisalho comprido, jaqueta jeans rasgada, olhos fundos e arregalados que seguem o jogador, dentes tortos e podres e um sorriso largo demais. Engatinha em arrancadas com as mãos alternando no chão, para e encara com a cabeça inclinada, abre os braços no bote, ri com duas vozes (a mandíbula abre no ritmo do "ha-ha"), se encolhe com cada tiro, some em estática e reaparece em outro canto. Leva seis tiros para cair, e cai se debatendo.

### Conteúdo de Computação Gráfica

| Assunto | Onde está no projeto |
|---|---|
| **Modelagem com primitivas e hierarquia de cena**: a cidade inteira é montada por código com caixas, cilindros, prismas, esferas e toros: casas (com barrado de pedra, batente, degrau e chaminé), capela, o café com o interior (balcão, banquetas, mesas, jukebox, relógio), a rádio, a ponte com rampas, a cabana, o quarto das cortinas (poltronas, abajures, estátua, mesa), o carro (sedã dos anos 80 com para-brisa inclinado, colunas, rodas com calota, para-choques cromados, grade, frisos, retrovisores e placa) e o revólver (tambor com câmaras, extrator, cabo de madeira e a mão que segura). Os personagens têm rosto (olhos com íris, sobrancelhas, nariz, orelhas, boca), cabelo, bigode ou barba, gola, botões, cinto, avental, chapéu e distintivo | `src/scripts/mundo.gd`, `personagem.gd`, `arma.gd` |
| **Hierarquia de articulações (esqueleto simples)**: personagens, criatura e Elias têm ombro, cotovelo, quadril, joelho, pescoço e dedos como nós filhos; girar um nó move tudo o que está pendurado nele. Os braços dos personagens sentados apoiam no balcão e na mesa por essas rotações | `personagem.gd`, `vulto.gd`, `elias.gd` |
| **Animação procedural por esqueleto**: cada estado do Elias (agachado, rindo, engatinhando, encarando, bote, ferido, morrendo) é uma pose-alvo para cada junta, e as juntas giram até ela com suavização exponencial (`1 - e^(-k·dt)`); o engatinhar alterna braços e pernas com senos defasados de meio ciclo; os pés são mantidos retos somando as rotações da perna com sinal trocado; as mechas de cabelo balançam com a velocidade do corpo em coordenadas locais; as pupilas seguem o jogador (`to_local`). As pessoas do café piscam, mexem a boca e gesticulam quando falam, a Dona Marta limpa o balcão em círculos e o delegado toma café | `elias.gd` (`_animar`, `_pose_alvo`), `personagem.gd` |
| **Malhas geradas por código** (`SurfaceTool`): a antena de 27 m é uma treliça de vigas unidas numa malha só; a trilha é uma faixa de triângulos que segue uma polilinha; as árvores juntam cilindros e cones numa malha com duas superfícies; as cortinas são superfícies onduladas por um seno, com a normal de cada vértice calculada pela derivada da onda e a ordem dos vértices ajustada para a face da frente ficar para dentro da sala | `mundo.gd` (`_viga`, `_criar_trilha`, `_malha_pinheiro`, `_cortina`) |
| **Instanciamento (MultiMesh)**: cerca de 1.500 árvores desenhadas a partir de duas malhas, cada uma com rotação e escala próprias | `mundo.gd` (`_plantar`) |
| **Transformações geométricas e animação**: o jogador anda pela direção da entrada girada pela base do corpo; a câmera gira em Y no corpo e em X na cabeça; a cabeça balança ao andar; os personagens viram a cabeça para o jogador (`to_local` e `atan2`) e respiram (escala); a criatura e o Elias trocam de pose em quadros fixos e tremem; o Elias cai para trás, se debate e se achata até sumir | `jogador.gd`, `personagem.gd`, `vulto.gd`, `elias.gd` |
| **Câmeras**: primeira pessoa com olhar pelo mouse ou pelas setas; câmera da tela de título que desliza pela rua com `look_at`; viradas automáticas de câmera nas cenas de susto, com interpolação (tween); coice do tiro na câmera | `jogador.gd`, `principal.gd` (`_virar_para`, `_mover_camera_titulo`) |
| **Iluminação**: luz da lua (direcional, com sombras), luz ambiente, lanterna (spot com sombra), cerca de 30 luzes pontuais (postes, café, néon, rádio, abajures do quarto com sombra), lâmpadas com mau contato e o estrobo na luta, a luz do peito da criatura, o clarão do disparo | `mundo.gd`, `jogador.tscn`, `vulto.gd`, `arma.gd` |
| **Materiais e texturas procedurais**: materiais PBR; texturas de ruído (`FastNoiseLite` e `NoiseTexture2D`) com mapeamento triplanar em coordenadas do mundo; piso xadrez criado pixel a pixel; materiais emissivos nas janelas, lâmpadas e mostradores; mistura aditiva no clarão do tiro | `mundo.gd` (`_criar_materiais`), `arma.gd` |
| **Neblina**: neblina exponencial de distância e neblina volumétrica, que mostra o cone da lanterna e o halo das luzes; ao entrar na cabana, a lua some e a neblina e a luz ambiente ficam vermelhas | `mundo.gd` (`_criar_ambiente`, `entrar_quarto`) |
| **Shader de céu**: gradiente noturno, estrelas sorteadas numa grade 3D, lua com halo e nuvens de ruído fractal (fBm) que passam devagar | `src/shaders/ceu_noturno.gdshader` |
| **Shader de água**: a normal da superfície é perturbada por ruído animado, e as luzes refletem tremendo no rio e no lago | `src/shaders/agua.gdshader` |
| **Shader da pele da criatura**: veias e feridas desenhadas por ruído 3D, brilho de borda (Fresnel) para a silhueta aparecer no escuro e deformação dos vértices no shader de vértice, em quadros, com faixas do corpo que pulam para o lado como sinal de TV ruim | `src/shaders/carne.gdshader` |
| **Shader de cortina de veludo**: os vértices balançam como se uma corrente de ar passasse por baixo; o veludo fica mais claro nas bordas (Fresnel) e mais escuro nas dobras (cor do vértice) | `src/shaders/cortina.gdshader` |
| **Shader do piso em zigue-zague**: o padrão preto e branco é calculado a partir da posição no mundo, com uma onda triangular, sem nenhuma textura | `src/shaders/piso_zigue.gdshader` |
| **Shader de pós-processamento**: a imagem 3D é lida em 480x270, as cores são reduzidas com pontilhado ordenado (matriz de Bayer 4x4) e entram vinheta, linhas de varredura, granulado e, nos sustos, estática com faixas deslocadas e aberração cromática | `src/shaders/tela_antiga.gdshader` |
| **Tiro por raycast**: o tiro é um raio que sai do centro da câmera (`PhysicsRayQueryParameters3D`); camadas de colisão separam o que o jogador esbarra do que a bala acerta; uma mira assistida mede o ângulo entre o tiro e o peito do Elias e confere se não há parede no caminho | `principal.gd` (`_atirar`, `_mira_assistida`), `arma.gd` |
| **Partículas**: sangue escuro quando o tiro acerta e poeira quando bate na parede (`CPUParticles3D`) | `elias.gd`, `arma.gd` |
| **Interface 2D sobre a cena 3D**: diálogos com efeito de máquina de escrever, notas em papel, objetivo, títulos de capítulo, contador de balas, mira que fica vermelha no acerto, clarão vermelho quando o Elias alcança o jogador, pausa, tela final e o minijogo do transmissor desenhado com `_draw()` | `src/scripts/hud.gd`, `sintonia.gd` |
| **Colisão e física**: `CharacterBody3D` com cápsula; caixas, cilindros e plano como colisores; rampas inclinadas na ponte; paredes invisíveis atrás das cortinas | `jogador.gd`, `mundo.gd` |
| **Seleção de objetos**: o objeto que o jogador pode usar é escolhido pelo ângulo entre a direção da câmera e o objeto, e pela distância | `principal.gd` (`_procurar_interativo`) |
| **Som 3D e síntese**: a jukebox, o rio, os rádios, a música do quarto e a risada do Elias tocam posicionados no espaço; todos os sons são sintetizados por código: vento, chiado, voz de rádio invertida, música original da jukebox (que no quarto toca de trás para frente), passos, tiro, recarga, a risada com duas vozes (harmônicos filtrados pelas formantes da vogal A) e o grito da criatura | `src/scripts/sons.gd` |

Nenhum modelo, textura, som ou música de terceiros foi usado: tudo é criado pelo próprio projeto. Os textos usam fontes do sistema (Courier New e Georgia, no Windows).

## Como jogar

| Tecla | Ação |
|---|---|
| W A S D | Andar |
| Mouse ou setas | Olhar em volta |
| E (ou Espaço, Enter, clique) | Interagir, avançar o diálogo, fechar a nota |
| F | Ligar e desligar a lanterna |
| Clique, E ou Ctrl | Atirar (no capítulo VI) |
| R | Recarregar |
| Esc ou P | Pausar e continuar |
| F11 | Tela cheia |

No minijogo do transmissor, A e D (ou as setas) giram o dial. Quando o sinal fica limpo, é só soltar a tecla.

Também funciona com controle de videogame (analógicos para andar e olhar, A para interagir, RT para atirar, X para recarregar, Y para a lanterna, Start para pausar).

## Como executar

1. Baixe o Godot 4.7 (ou mais novo) em <https://godotengine.org/download>. A versão padrão já serve; não precisa instalar, é só descompactar.
2. Abra o Godot, clique em **Importar**, escolha o arquivo `src/project.godot` e depois em **Importar e Editar**.
3. Aperte **F5** (ou o botão de "play" no canto superior direito) para jogar.

Pela linha de comando (Windows, na pasta do repositório):

```
Godot_v4.7.2-stable_win64.exe --path src
```

- **Modo demonstração** (piloto automático): `Godot_v4.7.2-stable_win64.exe --path src -- --demo`
- **Começar direto na porta da cabana** (para mostrar o final sem jogar tudo): `Godot_v4.7.2-stable_win64.exe --path src -- --teste=cabana`
- **Computador sem placa de vídeo dedicada:** acrescente `--rendering-method gl_compatibility` para usar o renderizador OpenGL, mais leve (nele a neblina volumétrica não aparece).

### Como o vídeo foi gravado

```
Godot_v4.7.2-stable_win64_console.exe --path src --resolution 1280x720 --always-on-top --write-movie gravacao.avi --fixed-fps 30 -- --demo
ffmpeg -i gravacao.avi -vf scale=960:540:flags=area -c:v libx264 -preset slower -b:v 270k -x264-params aq-mode=3 -pix_fmt yuv420p -pass 1 -an -f mp4 NUL
ffmpeg -i gravacao.avi -vf scale=960:540:flags=area -c:v libx264 -preset slower -b:v 270k -x264-params aq-mode=3 -pix_fmt yuv420p -pass 2 -c:a aac -b:a 64k gravacao-540p.mp4
ffmpeg -i gravacao-540p.mp4 -c:v copy -af loudnorm=I=-20:TP=-1.5:LRA=14 -ar 48000 -c:a aac -b:a 64k -movflags +faststart presentation/demonstracao.mp4
```

O Godot grava um AVI (MJPEG) no tamanho da janela (1280x720), com o tempo fixo de 1/30 s por quadro, então o vídeo sai liso mesmo que o computador demore para desenhar. O ffmpeg reduz a imagem para 960x540 (o filtro de tela já desenha em 480x270, então 960x540 é exatamente o dobro) e converte para MP4 (H.264) em duas passadas, para o arquivo ficar com menos de 25 MB, o limite de envio pelo site do GitHub. A última linha só equilibra o volume do som.

A opção `--always-on-top` é importante no Windows: se a janela do jogo ficar escondida atrás de outras, o Godot deixa de desenhar alguns quadros e o vídeo sai com trechos congelados.

## Estrutura do repositório

```
README.md                      este arquivo
presentation/
  demonstracao.mp4             vídeo de demonstração
  capturas/                    imagens do jogo usadas neste README
src/                           arquivos editáveis: o projeto Godot da Parte 2 e o arquivo do Blender da Parte 1
  parte1-blender/
    auladia2-1.blend           Parte 1: modelagem feita no Blender na aula de 02/12
    auladia2-1.blend1          cópia de segurança que o Blender cria ao salvar
    .gdignore                  faz a Godot ignorar esta pasta ao abrir o projeto
  project.godot                configuração do projeto
  icon.svg                     ícone
  cenas/
    principal.tscn             cena principal: mundo, jogador, câmera do título, filtro de tela, interface e sons
    jogador.tscn               jogador em primeira pessoa com câmera e lanterna
  scripts/
    principal.gd               estados do jogo, história, interações, cenas de susto, tiro e câmera do título
    roteiro.gd                 todos os textos: prólogo, falas, notas, objetivos e epílogo
    mundo.gd                   monta a cidade, a floresta, a ponte, a cabana, o quarto das cortinas, as luzes e as colisões
    jogador.gd                 movimento, olhar, balanço da cabeça, passos e lanterna
    personagem.gd              personagens de poucos polígonos que respiram e olham para o jogador
    vulto.gd                   a criatura da estática
    elias.gd                   o homem que ri: modelo, perseguição, tiros e queda
    arma.gd                    o revólver em primeira pessoa: tiro por raycast, coice, clarão e recarga
    hud.gd                     interface 2D
    sintonia.gd                minijogo 2D do transmissor
    sons.gd                    síntese de todos os sons e da música
    controles.gd               mapeamento de teclado, mouse e controle
    piloto_automatico.gd       modo demonstração usado na gravação do vídeo
  shaders/
    tela_antiga.gdshader       filtro de tela no estilo dos consoles antigos
    ceu_noturno.gdshader       céu noturno procedural
    agua.gdshader              água do rio e do lago
    carne.gdshader             pele da criatura (veias, feridas e deformação dos vértices)
    cortina.gdshader           cortina de veludo que balança
    piso_zigue.gdshader        piso em zigue-zague calculado no shader
```

Os arquivos `.uid` ao lado dos scripts e o `icon.svg.import` são gerados pelo Godot 4 para identificar e importar cada arquivo e devem ficar no repositório. A pasta `src/.godot/` é um cache que o Godot recria sozinho ao abrir o projeto (está no `.gitignore`).

## Imagens

| Título | Café | Transmissor | Ponte |
|---|---|---|---|
| ![Título](presentation/capturas/titulo.jpg) | ![Café](presentation/capturas/delegado.jpg) | ![Transmissor](presentation/capturas/transmissor.jpg) | ![Ponte](presentation/capturas/ponte.jpg) |

| Cabana | Corredor | Quarto | Homem que ri |
|---|---|---|---|
| ![Cabana](presentation/capturas/cabana.jpg) | ![Corredor](presentation/capturas/corredor.jpg) | ![Quarto](presentation/capturas/quarto.jpg) | ![Homem que ri](presentation/capturas/elias.jpg) |

| A criatura | Fim |
|---|---|
| ![A criatura](presentation/capturas/criatura.jpg) | ![Fim](presentation/capturas/fim.jpg) |
