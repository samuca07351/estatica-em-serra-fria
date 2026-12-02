extends RefCounted
## Todo o texto do jogo fica aqui: cartelas, falas, notas e objetivos.
## Cada fala é [nome, texto]. Para mudar a história, basta editar este arquivo.

const PROLOGO := [
	"Serra Fria, Minas Gerais.\nOutubro de 1994.",
	"Há três noites, a Rádio Serra FM saiu do ar\nàs 3h33 da manhã.",
	"Na mesma noite, Lúcia Prado, 17 anos,\nlocutora do programa da madrugada, desapareceu.",
	"Você veio de Belo Horizonte\npara consertar o transmissor da rádio.",
	"Você chegou tarde.\nA cidade já está dormindo.",
]

const EPILOGO := [
	"Às 6h12, a Rádio Serra FM voltou ao ar sozinha.\nO transmissor estava desligado da tomada.",
	"Os vizinhos do lago ouviram seis tiros às 3h33.\nNa cabana, a polícia não achou ninguém.\nSó cortinas vermelhas que ninguém sabe quem pendurou.",
	"Quem ouviu o programa da madrugada jura\nque eram duas vozes. Uma delas era a da Lúcia.",
	"A outra era a sua.",
	"Na placa da entrada da cidade,\nalguém riscou mais um número.",
]

const OBJETIVOS := {
	1: "Pegue a chave da rádio no Café da Serra.",
	2: "Vá até a Rádio Serra FM, na rua da antena de luz vermelha.",
	3: "Procure a fita da Lúcia na ponte do rio.",
	4: "Siga a trilha depois da ponte até a cabana do lago.",
	5: "Entre na cabana do lago.",
	6: "Ouça a fita no gravador.",
	7: "Pegue o revólver em cima da mesa.",
	8: "Atire no homem que ri.",
}

## Capítulo que começa em cada etapa.
const CAPITULOS := {
	1: ["I", "A chegada"],
	2: ["II", "O sinal"],
	3: ["III", "A ponte"],
	4: ["IV", "A floresta"],
	5: ["V", "A cabana"],
	7: ["VI", "O homem que ri"],
}

const FALAS := {
	"carro": [
		["Você", "O rádio do carro só pega chiado desde a entrada da serra. Em todas as estações."],
	],
	"placa": [
		["Você", "\"Serra Fria. 1.140 metros. 2.031 habitantes.\""],
		["Você", "Alguém riscou o último número e escreveu um zero por cima."],
	],
	"cartaz": [],
	"jukebox": [
		["Você", "A jukebox toca sempre a mesma música. O disco não tem nome, só um desenho de antena."],
	],
	"cafe": [
		["Você", "Café passado no coador de pano. Forte, quente e um pouco amargo. Do jeito certo."],
	],
	"torta": [
		["Você", "Torta de queijo com goiabada. Falta um pedaço, e ninguém aqui parece estar comendo."],
	],
	"relogio": [
		["Você", "O relógio da parede parou às 3h33."],
	],
	"joaquim": [
		["Seu Joaquim", "Hm? A rádio... A menina conversava com alguém no ar. Toda madrugada, às três e pouco."],
		["Seu Joaquim", "Ninguém mais ouvia. Só eu. A outra voz falava de trás para frente."],
		["Você", "Ele voltou a dormir em cima de um prato de sopa fria."],
	],
	"joaquim_depois": [
		["Você", "Seu Joaquim está dormindo. Murmura um número: oitenta e sete... noventa e seis..."],
	],
	"delegado": [
		["Delegado Aurélio", "Você é quem veio consertar a rádio? Chegou tarde."],
		["Delegado Aurélio", "Já procuramos a menina na cidade inteira. Na serra, no rio, nos sítios. Nada."],
		["Delegado Aurélio", "Faça o seu serviço e vá embora cedo. A floresta depois da ponte não é lugar de andar de noite."],
		["Você", "Por quê?"],
		["Delegado Aurélio", "Porque a gente se perde lá dentro. E nem sempre é a gente que se perde."],
	],
	"delegado_depois": [
		["Delegado Aurélio", "Ainda aqui? A neblina não vai melhorar."],
	],
	"marta": [
		["Dona Marta", "Boa noite! Você deve ser quem a rádio mandou de Belo Horizonte. Senta, o café é por conta da casa."],
		["Dona Marta", "A chave do transmissor ficou comigo. A Lúcia me deu para guardar na sexta-feira, antes de sumir."],
		["Você", "Ela trabalhava aqui?"],
		["Dona Marta", "De tarde, no balcão. De madrugada, fazia o programa dela na rádio. Andava estranha, gravando barulho na floresta com aquele gravador."],
		["Dona Marta", "Na noite em que ela sumiu, a rádio ficou tocando só chiado até sair do ar. Mas quem escutou com atenção jura que tinha uma voz no meio."],
		["Dona Marta", "Toma a chave. A rádio fica no fim da rua da antena. É só seguir a luz vermelha."],
		["", "Você recebeu a chave do transmissor."],
	],
	"marta_depois": [
		["Dona Marta", "Vai com Deus. E não demora, que a neblina fecha rápido."],
	],
	"porta_radio": [
		["Você", "A porta da rádio está destrancada. A luz de dentro está acesa."],
	],
	"transmissor_trancado": [
		["Você", "O painel do transmissor está trancado. A chave deve estar com alguém da cidade."],
	],
	"transmissor_liga": [
		["Você", "O transmissor liga. Nenhuma estação. Só chiado em toda a faixa."],
		["Você", "Mas o ponteiro treme sozinho perto de uma frequência. Vou procurar o sinal."],
	],
	"mensagem_radio": [
		["???", "...alguém... alguém está ouvindo?"],
		["???", "Aqui é a Lúcia. Eu não sei que horas são aqui. Aqui é sempre três e trinta e três."],
		["???", "Eu deixei a fita na ponte, perto da luz que pisca. Ouve a fita. Ela explica o que eu não consigo explicar."],
		["???", "E não deixa a lanterna apagar. Ele não gosta de luz."],
		["Você", "A voz some. Sobra só o chiado e a luz vermelha da antena piscando lá fora."],
	],
	"transmissor_depois": [
		["Você", "Só chiado agora. O ponteiro não treme mais."],
	],
	"fita_cedo": [
		["Você", "Uma fita cassete encostada na grade da ponte. Melhor não mexer antes de falar com alguém."],
	],
	"depois_vulto_ponte": [
		["Você", "Tinha uma coisa ali. Do outro lado do rio. Alta demais. E a cabeça... estava pendurada de ponta-cabeça."],
		["Você", "A trilha da cabana começa logo depois da ponte."],
	],
	"fotos": [
		["Você", "Fotos da antena da rádio, tiradas da beira do lago. Em todas tem um vulto no canto."],
		["Você", "Em cada foto, ele está um pouco mais perto. Na última, ele está com a boca aberta. Na barriga."],
	],
	"radio_cabana": [
		["Você", "Um rádio velho, sem pilha e sem tomada. Mesmo assim, ele chia."],
	],
	"gravador_vazio": [
		["Você", "O gravador não faz mais barulho nenhum."],
	],
	"porta_cedo": [
		["Você", "A porta da cabana está fechada. Por baixo dela sai uma luz vermelha."],
	],
	"quarto_chegada": [
		["Você", "Isso não é a cabana. Por fora ela tem dois cômodos. Aqui dentro não acaba nunca."],
		["Você", "Tem uma música tocando de trás para frente. É a mesma da jukebox do café."],
		["Você", "E lá no fundo, em cima da mesa... o gravador da Lúcia."],
	],
	"fita_gravador": [
		["Lúcia (fita)", "Se você está ouvindo isso, você achou a cabana. Ou o que ela vira de madrugada."],
		["Lúcia (fita)", "O sinal não vem da floresta. Vem da antena. Toda vez que a rádio entra no ar às 3h33, ela abre uma porta. E alguma coisa atravessa."],
		["Lúcia (fita)", "O seu Elias, o dono desta cabana, atravessou em 1987. Ele mora aqui dentro desde então. E ele ri o tempo todo."],
		["Lúcia (fita)", "Eu desliguei o transmissor para fechar a porta. Mas eu estava do lado errado quando ela fechou."],
		["Lúcia (fita)", "Se você ouvir ele rindo, não deixa ele chegar perto. Ele..."],
		["", "A fita para. Alguém riu, bem perto do seu ouvido."],
	],
	"revolver": [
		["", "Um revólver calibre 38, carregado. Embaixo dele, um bilhete com a letra do delegado: \"PARA QUANDO ELE RIR. A.\""],
		["Elias", "Três e trinta e três! Três e trinta e três! Hora de brincar!"],
		["Elias", "A menina fechou a porta. Aí você veio e abriu de novo. Que bonzinho."],
		["Elias", "Agora eu posso sair. Mas primeiro eu quero o seu rosto. O meu já gastou."],
		["Você", "Fica longe de mim."],
	],
	"depois_elias": [
		["Você", "Ele sumiu. Virou chiado, igual ao rádio."],
		["Você", "Acabou. Acho que acabou."],
	],
	"fita_final": [
		["", "O gravador liga sozinho."],
		["Lúcia (fita)", "Você ligou o transmissor de novo, não ligou?"],
		["Lúcia (fita)", "Então o seu Elias não era o pior. Ele era só o que vinha na frente."],
		["Lúcia (fita)", "A outra coisa já sabe que você está aqui. Não olha para trás."],
	],
	"limite": [
		["Você", "Ainda não. Eu vim aqui para consertar a rádio."],
	],
}

const CARTAZ_TITULO := "DESAPARECIDA"
const CARTAZ_TEXTO := "LÚCIA PRADO, 17 anos.\n\nVista pela última vez na madrugada de 12 de outubro, saindo da Rádio Serra FM.\n\nUsava um casaco vermelho e levava um gravador de fita.\n\nQualquer informação, procure a Delegacia de Serra Fria."

const NOTA_TITULO := "Caderno da Lúcia, 12 de outubro"
const NOTA_TEXTO := "Toda madrugada, às 3h33, o transmissor capta uma coisa que não vem de nenhuma estação. Parece uma voz falando de trás para frente.\n\nGravei o som na beira do lago, na cabana do seu Elias, que está vazia desde 1987. Lá o chiado fica mais forte.\n\nTem uma coisa parada entre as árvores sempre que eu gravo. Alta demais, magra demais, com a cabeça pendurada de lado. Tem uma luz acesa dentro do peito dela, igual ao mostrador do rádio. Ela só fica olhando para a antena.\n\nSe eu sumir, ouçam a fita no gravador da cabana. Não levem a fita para a cidade."

const FICHA := "Estática em Serra Fria\nUm jogo de Samuel Batuira Ferreira Silva\nComputação Gráfica | PUC Minas | 2026"
