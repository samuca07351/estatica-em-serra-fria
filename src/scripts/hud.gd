extends CanvasLayer
## Interface 2D desenhada sobre a cena 3D: tela de título, cartelas sobre fundo
## preto, diálogos com efeito de máquina de escrever, notas em papel, objetivo,
## dica de interação, títulos de capítulo, pausa, tela final e o minijogo de
## sintonia. Tudo é criado por código.

signal dialogo_terminou
signal nota_fechada
signal fala_mostrada(nome: String)

const Sintonia := preload("res://scripts/sintonia.gd")
const LETRAS_POR_SEGUNDO := 42.0
const CORES_NOMES := {
	"Você": Color(0.7, 0.82, 1.0),
	"Dona Marta": Color(1.0, 0.72, 0.5),
	"Delegado Aurélio": Color(0.72, 0.88, 0.62),
	"Seu Joaquim": Color(0.88, 0.82, 0.68),
	"???": Color(1.0, 0.3, 0.28),
	"Lúcia (fita)": Color(1.0, 0.42, 0.4),
	"Elias": Color(0.95, 0.8, 0.3),
}

var sons: Node
var sintonia: Control

var _fonte_texto: Font
var _fonte_titulo: Font
var _preto: ColorRect
var _cartela: Label
var _titulo: Control
var _titulo_piscar: Label
var _pausa: Control
var _fim: Control
var _fim_piscar: Label
var _dica: Label
var _mira: ColorRect
var _objetivo_caixa: VBoxContainer
var _objetivo: Label
var _capitulo: Label
var _demo: Label
var _caixa: Panel
var _nome: Label
var _fala: Label
var _seta: Label
var _nota: Control
var _nota_titulo: Label
var _nota_texto: Label
var _municao: Label
var _vermelho: ColorRect
var _tempo_acerto := 0.0

var _falas: Array = []
var _indice := 0
var _letras := 0.0
var _em_dialogo := false
var _em_nota := false
var _em_cartela := false
var _pular_cartela := false
var _tempo := 0.0
var _tempo_nota := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fonte_texto = _fonte_sistema(["Courier New", "Consolas", "Liberation Mono", "DejaVu Sans Mono", "monospace"])
	_fonte_titulo = _fonte_sistema(["Georgia", "Times New Roman", "Liberation Serif", "DejaVu Serif", "serif"], 600)
	_montar_jogo()
	_montar_dialogo()
	_montar_nota()
	sintonia = Sintonia.new()
	add_child(sintonia)
	_montar_preto()
	_montar_titulo()
	_montar_pausa()
	_montar_fim()


func _fonte_sistema(nomes: Array, peso := 400) -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(nomes)
	f.font_weight = peso
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return f


func _rotulo(pai: Node, texto: String, tamanho: int, cor: Color, fonte: Font = null) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", maxi(3, tamanho / 7))
	l.add_theme_font_override("font", fonte if fonte else _fonte_texto)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


func _montar_jogo() -> void:
	_mira = ColorRect.new()
	_mira.color = Color(1, 1, 1, 0.55)
	_mira.size = Vector2(4, 4)
	_mira.set_anchors_preset(Control.PRESET_CENTER)
	_mira.position = Vector2(638, 358)
	_mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mira.visible = false
	add_child(_mira)

	_dica = _rotulo(self, "", 22, Color(0.95, 0.92, 0.85))
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dica.position = Vector2(340, 560)
	_dica.size = Vector2(600, 30)

	_objetivo_caixa = VBoxContainer.new()
	_objetivo_caixa.position = Vector2(28, 22)
	_objetivo_caixa.size = Vector2(560, 60)
	_objetivo_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_objetivo_caixa)
	_rotulo(_objetivo_caixa, "OBJETIVO", 15, Color(0.7, 0.7, 0.72))
	_objetivo = _rotulo(_objetivo_caixa, "", 20, Color(0.97, 0.97, 0.97))
	_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objetivo.custom_minimum_size = Vector2(540, 0)
	_objetivo_caixa.visible = false

	_capitulo = _rotulo(self, "", 40, Color(0.92, 0.9, 0.86), _fonte_titulo)
	_capitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_capitulo.position = Vector2(0, 150)
	_capitulo.size = Vector2(1280, 120)
	_capitulo.modulate.a = 0.0

	# Balas do revólver, no canto de baixo à direita.
	_municao = _rotulo(self, "", 24, Color(0.95, 0.9, 0.8))
	_municao.position = Vector2(930, 640)
	_municao.size = Vector2(320, 40)
	_municao.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_municao.visible = false

	# Clarão vermelho quando o Elias alcança o jogador.
	_vermelho = ColorRect.new()
	_vermelho.color = Color(0.6, 0.0, 0.0, 0.0)
	_vermelho.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vermelho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vermelho)

	_demo = _rotulo(self, "MODO DEMONSTRAÇÃO (piloto automático)", 14, Color(1, 1, 1, 0.55))
	_demo.position = Vector2(930, 22)
	_demo.size = Vector2(330, 20)
	_demo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_demo.visible = false


func _montar_dialogo() -> void:
	_caixa = Panel.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.02, 0.02, 0.03, 0.86)
	estilo.border_color = Color(0.75, 0.72, 0.65, 0.6)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(4)
	_caixa.add_theme_stylebox_override("panel", estilo)
	_caixa.position = Vector2(170, 520)
	_caixa.size = Vector2(940, 170)
	_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caixa.visible = false
	add_child(_caixa)
	_nome = _rotulo(_caixa, "", 20, Color.WHITE)
	_nome.position = Vector2(24, 14)
	_fala = _rotulo(_caixa, "", 22, Color(0.93, 0.92, 0.88))
	_fala.position = Vector2(24, 48)
	_fala.size = Vector2(890, 110)
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_seta = _rotulo(_caixa, "[E]", 16, Color(0.8, 0.78, 0.7))
	_seta.position = Vector2(880, 138)


func _montar_nota() -> void:
	_nota = Control.new()
	_nota.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nota.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nota.visible = false
	add_child(_nota)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.7)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nota.add_child(fundo)
	var papel := ColorRect.new()
	papel.color = Color(0.86, 0.82, 0.7)
	papel.position = Vector2(300, 50)
	papel.size = Vector2(680, 600)
	papel.rotation = -0.012
	papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nota.add_child(papel)
	_nota_titulo = _rotulo(papel, "", 26, Color(0.45, 0.06, 0.05), _fonte_titulo)
	_nota_titulo.add_theme_constant_override("outline_size", 0)
	_nota_titulo.position = Vector2(40, 30)
	_nota_titulo.size = Vector2(600, 40)
	_nota_texto = _rotulo(papel, "", 19, Color(0.12, 0.1, 0.09))
	_nota_texto.add_theme_constant_override("outline_size", 0)
	_nota_texto.position = Vector2(40, 90)
	_nota_texto.size = Vector2(600, 460)
	_nota_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var fechar := _rotulo(papel, "E para fechar", 15, Color(0.35, 0.3, 0.25))
	fechar.add_theme_constant_override("outline_size", 0)
	fechar.position = Vector2(520, 562)


func _montar_preto() -> void:
	_preto = ColorRect.new()
	_preto.color = Color(0, 0, 0, 0)
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preto)
	_cartela = _rotulo(self, "", 30, Color(0.9, 0.88, 0.84), _fonte_titulo)
	_cartela.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cartela.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cartela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cartela.add_theme_constant_override("line_spacing", 10)
	_cartela.modulate.a = 0.0


func _montar_titulo() -> void:
	_titulo = Control.new()
	_titulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_titulo)
	var nome := _rotulo(_titulo, "ESTÁTICA EM SERRA FRIA", 66, Color(0.86, 0.12, 0.1), _fonte_titulo)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.position = Vector2(0, 170)
	nome.size = Vector2(1280, 90)
	var sub := _rotulo(_titulo, "Um mistério na serra mineira, outubro de 1994", 24, Color(0.85, 0.85, 0.82), _fonte_titulo)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 262)
	sub.size = Vector2(1280, 40)
	_titulo_piscar = _rotulo(_titulo, "Pressione E ou Enter para começar", 26, Color(1, 1, 1))
	_titulo_piscar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo_piscar.position = Vector2(0, 430)
	_titulo_piscar.size = Vector2(1280, 40)
	var ajuda := _rotulo(_titulo, "W A S D andar   |   mouse ou setas olhar   |   E interagir   |   F lanterna   |   Esc pausar", 17, Color(0.75, 0.75, 0.78))
	ajuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ajuda.position = Vector2(0, 500)
	ajuda.size = Vector2(1280, 30)
	var rodape := _rotulo(_titulo, "Computação Gráfica  |  PUC Minas  |  Samuel Batuira Ferreira Silva", 15, Color(0.6, 0.6, 0.62))
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rodape.position = Vector2(0, 672)
	rodape.size = Vector2(1280, 24)


func _montar_pausa() -> void:
	_pausa = Control.new()
	_pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pausa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pausa.visible = false
	add_child(_pausa)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pausa.add_child(fundo)
	var t := _rotulo(_pausa, "PAUSADO", 56, Color.WHITE, _fonte_titulo)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(0, 260)
	t.size = Vector2(1280, 80)
	var a := _rotulo(_pausa, "Esc ou E para continuar\nW A S D andar  |  mouse ou setas olhar  |  E interagir  |  F lanterna  |  F11 tela cheia\nCom o revólver: clique ou E atira, R recarrega", 18, Color(0.85, 0.85, 0.85))
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	a.position = Vector2(0, 360)
	a.size = Vector2(1280, 60)


func _montar_fim() -> void:
	_fim = Control.new()
	_fim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fim.visible = false
	add_child(_fim)
	var t := _rotulo(_fim, "FIM", 80, Color(0.86, 0.12, 0.1), _fonte_titulo)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(0, 190)
	t.size = Vector2(1280, 100)
	var ficha := _rotulo(_fim, "Estática em Serra Fria\nUm jogo de Samuel Batuira Ferreira Silva\nComputação Gráfica  |  PUC Minas  |  2026", 22, Color(0.85, 0.85, 0.82), _fonte_titulo)
	ficha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ficha.position = Vector2(0, 320)
	ficha.size = Vector2(1280, 110)
	_fim_piscar = _rotulo(_fim, "Obrigado por jogar.  Pressione Enter para jogar de novo.", 20, Color(1, 1, 1))
	_fim_piscar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fim_piscar.position = Vector2(0, 500)
	_fim_piscar.size = Vector2(1280, 30)


# ------------------------------------------------------------------ uso

func ocupado() -> bool:
	return _em_dialogo or _em_nota or _em_cartela or sintonia.visible


func em_cartela() -> bool:
	return _em_cartela


func pode_avancar() -> bool:
	if _em_dialogo:
		return _fala.visible_characters < 0 or _fala.visible_characters >= _fala.text.length()
	return _em_nota and _tempo_nota > 0.5


func tempo_de_leitura() -> float:
	if _em_nota:
		return 2.0 + _nota_texto.text.length() * 0.035
	return 1.0 + _fala.text.length() * 0.032


func avancar() -> void:
	if _em_cartela:
		_pular_cartela = true
		return
	if _em_nota:
		if _tempo_nota > 0.4:
			_em_nota = false
			_nota.visible = false
			nota_fechada.emit()
		return
	if not _em_dialogo:
		return
	if _fala.visible_characters >= 0 and _fala.visible_characters < _fala.text.length():
		_letras = _fala.text.length()
		_fala.visible_characters = -1
		return
	_indice += 1
	if _indice >= _falas.size():
		_em_dialogo = false
		_caixa.visible = false
		dialogo_terminou.emit()
	else:
		_mostrar_fala()


func dialogo(falas: Array) -> void:
	_falas = falas
	_indice = 0
	_em_dialogo = true
	_caixa.visible = true
	_mostrar_fala()


func _mostrar_fala() -> void:
	var fala: Array = _falas[_indice]
	var nome: String = fala[0]
	_nome.text = nome
	_nome.add_theme_color_override("font_color", CORES_NOMES.get(nome, Color(0.8, 0.8, 0.8)))
	_fala.text = fala[1]
	if nome == "":
		_fala.add_theme_color_override("font_color", Color(0.75, 0.75, 0.72))
	else:
		_fala.add_theme_color_override("font_color", Color(0.93, 0.92, 0.88))
	_letras = 0.0
	_fala.visible_characters = 0
	fala_mostrada.emit(nome)


func nota(titulo: String, texto: String) -> void:
	_nota_titulo.text = titulo
	_nota_texto.text = texto
	_tempo_nota = 0.0
	_em_nota = true
	_nota.visible = true


func cartela(texto: String, duracao: float) -> void:
	_em_cartela = true
	_pular_cartela = false
	_cartela.text = texto
	var entrada := create_tween()
	entrada.tween_property(_cartela, "modulate:a", 1.0, 0.8)
	var t := 0.0
	while t < duracao and not (_pular_cartela and t > 0.8):
		await get_tree().process_frame
		t += get_process_delta_time()
	entrada.kill()
	var saida := create_tween()
	saida.tween_property(_cartela, "modulate:a", 0.0, 0.6)
	await saida.finished
	_em_cartela = false


func escurecer(alvo: float, tempo: float) -> void:
	var tw := create_tween()
	tw.tween_property(_preto, "color:a", alvo, tempo)
	await tw.finished


func preto_imediato(alvo: float) -> void:
	_preto.color.a = alvo


func objetivo(texto: String) -> void:
	_objetivo.text = texto
	_objetivo_caixa.visible = texto != ""
	_objetivo_caixa.modulate = Color(1.6, 1.4, 0.9)
	var tw := create_tween()
	tw.tween_property(_objetivo_caixa, "modulate", Color.WHITE, 1.5)


func dica(texto: String) -> void:
	_dica.text = texto


func capitulo(numero: String, nome: String) -> void:
	_capitulo.text = "CAPÍTULO " + numero + "\n" + nome.to_upper()
	var tw := create_tween()
	tw.tween_property(_capitulo, "modulate:a", 1.0, 1.0)
	tw.tween_interval(2.5)
	tw.tween_property(_capitulo, "modulate:a", 0.0, 1.2)


func mostrar_jogo(sim: bool) -> void:
	_mira.visible = sim
	_objetivo_caixa.visible = sim and _objetivo.text != ""
	if not sim:
		_dica.text = ""
		_municao.visible = false


func mostrar_municao(sim: bool) -> void:
	_municao.visible = sim


func atualizar_municao(balas: int, recarregando: bool) -> void:
	if recarregando:
		_municao.text = "recarregando..."
	else:
		_municao.text = ".38   " + "● ".repeat(balas) + "○ ".repeat(6 - balas)


## A mira fica vermelha e maior por um instante quando o tiro acerta.
func acerto() -> void:
	_tempo_acerto = 0.18


## Clarão vermelho na tela.
func dano() -> void:
	_vermelho.color.a = 0.55
	var tw := create_tween()
	tw.tween_property(_vermelho, "color:a", 0.0, 0.9)


func mostrar_titulo(sim: bool) -> void:
	_titulo.visible = sim


func mostrar_pausa(sim: bool) -> void:
	_pausa.visible = sim


func mostrar_fim(sim: bool) -> void:
	_fim.visible = sim


func definir_demo(sim: bool) -> void:
	_demo.visible = sim


func _process(delta: float) -> void:
	_tempo += delta
	if _tempo_acerto > 0.0:
		_tempo_acerto -= delta
		_mira.color = Color(1.0, 0.15, 0.1, 0.95)
		_mira.size = Vector2(10, 10)
		_mira.position = Vector2(635, 355)
	else:
		_mira.color = Color(1, 1, 1, 0.55)
		_mira.size = Vector2(4, 4)
		_mira.position = Vector2(638, 358)
	if _titulo.visible:
		_titulo_piscar.modulate.a = 0.45 + 0.55 * absf(sin(_tempo * 2.2))
	if _fim.visible:
		_fim_piscar.modulate.a = 0.45 + 0.55 * absf(sin(_tempo * 2.0))
	if _em_nota:
		_tempo_nota += delta
	if _em_dialogo and _fala.visible_characters >= 0:
		var antes := int(_letras)
		_letras += delta * LETRAS_POR_SEGUNDO
		var agora := int(_letras)
		if agora >= _fala.text.length():
			_fala.visible_characters = -1
		else:
			_fala.visible_characters = agora
			if sons and agora / 3 != antes / 3:
				sons.letra(_falas[_indice][0])
	_seta.visible = _em_dialogo and _fala.visible_characters < 0 and fmod(_tempo, 1.0) < 0.6
