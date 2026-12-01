extends CanvasLayer
## Interface 2D sobre a cena 3D: placar, vidas, nível, avisos e as telas de título,
## pausa e fim de jogo. Tudo é montado por código.

const COR_TEXTO := Color(0.92, 0.96, 1.0)
const COR_DESTAQUE := Color(0.45, 0.85, 1.0)
const COR_AMARELO := Color(1.0, 0.85, 0.3)
const COR_VERMELHO := Color(1.0, 0.35, 0.3)
const VIDAS_MAXIMAS := 5

var _placar: Control
var _pontos: Label
var _recorde: Label
var _nivel: Label
var _vidas: IconesVidas
var _aviso: Label
var _dica: Label
var _demo: Label
var _clarao: ColorRect
var _titulo: Control
var _pausa: Control
var _fim: Control
var _fim_pontos: Label
var _fim_recorde: Label
var _fim_novo: Label
var _piscantes: Array[Label] = []
var _tempo := 0.0
var _animacao_aviso: Tween
var _animacao_dica: Tween


## Ícones de nave desenhados com polígonos, um para cada vida.
class IconesVidas extends Control:
	var quantidade := 3:
		set(valor):
			quantidade = valor
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(5 * 30, 26)

	func _draw() -> void:
		for i in quantidade:
			var x := size.x - 14.0 - i * 30.0
			var pontos := PackedVector2Array([
				Vector2(x, 2), Vector2(x + 11, 22), Vector2(x, 16), Vector2(x - 11, 22),
			])
			draw_colored_polygon(pontos, Color(0.45, 0.85, 1.0))


func _ready() -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	_clarao = ColorRect.new()
	_clarao.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clarao.color = Color(1.0, 0.15, 0.1, 0.0)
	_clarao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_clarao)

	_montar_placar(raiz)
	_montar_titulo(raiz)
	_montar_pausa(raiz)
	_montar_fim(raiz)

	_aviso = _rotulo("", 64, COR_AMARELO)
	_aviso.set_anchors_preset(Control.PRESET_CENTER)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.grow_vertical = Control.GROW_DIRECTION_BOTH
	_aviso.position.y -= 150.0
	_aviso.modulate.a = 0.0
	raiz.add_child(_aviso)

	_dica = _rotulo("WASD ou setas: mover     Espaço: atirar     P: pausar", 20, COR_TEXTO)
	_dica.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_dica.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dica.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dica.offset_bottom = -24.0
	_dica.modulate.a = 0.0
	raiz.add_child(_dica)

	_demo = _rotulo("Modo demonstração: piloto automático apertando os mesmos comandos do teclado", 15, Color(0.75, 0.8, 0.9))
	_demo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_demo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_demo.offset_left = 20.0
	_demo.offset_bottom = -12.0
	_demo.visible = false
	raiz.add_child(_demo)


func _process(delta: float) -> void:
	_tempo += delta
	var alfa := 0.55 + 0.45 * sin(_tempo * 4.0)
	for rotulo in _piscantes:
		rotulo.modulate.a = alfa


# ---------------------------------------------------------------- telas

func mostrar_titulo() -> void:
	_titulo.visible = true
	_pausa.visible = false
	_fim.visible = false
	_placar.visible = false


func mostrar_jogo() -> void:
	_titulo.visible = false
	_pausa.visible = false
	_fim.visible = false
	_placar.visible = true
	if _animacao_dica:
		_animacao_dica.kill()
	_dica.modulate.a = 1.0
	_animacao_dica = create_tween()
	_animacao_dica.tween_interval(5.0)
	_animacao_dica.tween_property(_dica, "modulate:a", 0.0, 1.0)


func mostrar_pausa(visivel: bool) -> void:
	_pausa.visible = visivel


func mostrar_fim(pontos: int, recorde: int, novo_recorde: bool) -> void:
	_fim_pontos.text = "Pontos: %d" % pontos
	_fim_recorde.text = "Recorde: %d" % recorde
	_fim_novo.visible = novo_recorde
	_fim.visible = true


func atualizar_placar(pontos: int, recorde: int, vidas: int, nivel: int) -> void:
	_pontos.text = "PONTOS  %d" % pontos
	_recorde.text = "RECORDE  %d" % maxi(recorde, pontos)
	_nivel.text = "NÍVEL %d" % nivel
	_vidas.quantidade = clampi(vidas, 0, VIDAS_MAXIMAS)


func avisar(texto: String, cor := COR_AMARELO) -> void:
	_aviso.text = texto
	_aviso.label_settings.font_color = cor
	if _animacao_aviso:
		_animacao_aviso.kill()
	_aviso.modulate.a = 1.0
	_aviso.scale = Vector2.ONE
	_animacao_aviso = create_tween()
	_animacao_aviso.tween_interval(0.9)
	_animacao_aviso.tween_property(_aviso, "modulate:a", 0.0, 0.6)


func piscar_dano() -> void:
	_clarao.color.a = 0.38
	var animacao := create_tween()
	animacao.tween_property(_clarao, "color:a", 0.0, 0.45)


func definir_demo(ativo: bool) -> void:
	_demo.visible = ativo


# ---------------------------------------------------------------- montagem

func _montar_placar(raiz: Control) -> void:
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_TOP_WIDE)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 28)
	margem.add_theme_constant_override("margin_top", 18)
	raiz.add_child(margem)
	_placar = margem

	var linha := HBoxContainer.new()
	margem.add_child(linha)

	var esquerda := VBoxContainer.new()
	esquerda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(esquerda)
	_pontos = _rotulo("PONTOS  0", 30, COR_TEXTO)
	esquerda.add_child(_pontos)
	_recorde = _rotulo("RECORDE  0", 17, Color(0.7, 0.78, 0.9))
	esquerda.add_child(_recorde)

	_nivel = _rotulo("NÍVEL 1", 26, COR_DESTAQUE)
	_nivel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha.add_child(_nivel)

	var direita := VBoxContainer.new()
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	direita.alignment = BoxContainer.ALIGNMENT_BEGIN
	linha.add_child(direita)
	var titulo_vidas := _rotulo("VIDAS", 17, Color(0.7, 0.78, 0.9))
	titulo_vidas.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	direita.add_child(titulo_vidas)
	_vidas = IconesVidas.new()
	_vidas.size_flags_horizontal = Control.SIZE_SHRINK_END
	direita.add_child(_vidas)


func _montar_titulo(raiz: Control) -> void:
	_titulo = Control.new()
	_titulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_titulo)

	var topo := VBoxContainer.new()
	topo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	topo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	topo.offset_top = 70.0
	topo.add_theme_constant_override("separation", 6)
	_titulo.add_child(topo)
	topo.add_child(_centralizado("ROTA DOS ASTEROIDES", 68, COR_DESTAQUE))
	topo.add_child(_centralizado("Desvie, atire e sobreviva o máximo que puder", 22, COR_TEXTO))

	var base := VBoxContainer.new()
	base.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	base.grow_horizontal = Control.GROW_DIRECTION_BOTH
	base.grow_vertical = Control.GROW_DIRECTION_BEGIN
	base.offset_bottom = -36.0
	base.add_theme_constant_override("separation", 10)
	_titulo.add_child(base)
	var iniciar := _centralizado("Pressione ENTER para começar", 30, COR_AMARELO)
	_piscantes.append(iniciar)
	base.add_child(iniciar)
	base.add_child(_centralizado("WASD ou setas: mover     Espaço: atirar     P: pausar     F11: tela cheia", 18, COR_TEXTO))
	base.add_child(_centralizado("Computação Gráfica  |  PUC Minas  |  Samuel Batuira Ferreira Silva", 15, Color(0.65, 0.7, 0.8)))


func _montar_pausa(raiz: Control) -> void:
	_pausa = ColorRect.new()
	_pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	(_pausa as ColorRect).color = Color(0.0, 0.0, 0.05, 0.5)
	_pausa.visible = false
	raiz.add_child(_pausa)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pausa.add_child(centro)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	centro.add_child(coluna)
	coluna.add_child(_centralizado("PAUSADO", 60, COR_DESTAQUE))
	var continuar := _centralizado("Pressione P para continuar", 24, COR_TEXTO)
	_piscantes.append(continuar)
	coluna.add_child(continuar)


func _montar_fim(raiz: Control) -> void:
	_fim = CenterContainer.new()
	_fim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fim.visible = false
	raiz.add_child(_fim)

	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.02, 0.03, 0.08, 0.78)
	estilo.border_color = Color(0.45, 0.85, 1.0, 0.6)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(14)
	estilo.content_margin_left = 60.0
	estilo.content_margin_right = 60.0
	estilo.content_margin_top = 30.0
	estilo.content_margin_bottom = 30.0
	painel.add_theme_stylebox_override("panel", estilo)
	_fim.add_child(painel)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)
	coluna.add_child(_centralizado("FIM DE JOGO", 60, COR_VERMELHO))
	_fim_pontos = _centralizado("Pontos: 0", 34, COR_TEXTO)
	coluna.add_child(_fim_pontos)
	_fim_recorde = _centralizado("Recorde: 0", 22, Color(0.7, 0.78, 0.9))
	coluna.add_child(_fim_recorde)
	_fim_novo = _centralizado("NOVO RECORDE!", 26, COR_AMARELO)
	coluna.add_child(_fim_novo)
	var de_novo := _centralizado("Pressione ENTER para jogar de novo", 24, COR_AMARELO)
	_piscantes.append(de_novo)
	coluna.add_child(de_novo)


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := LabelSettings.new()
	estilo.font_size = tamanho
	estilo.font_color = cor
	estilo.outline_size = maxi(4, int(tamanho / 6.0))
	estilo.outline_color = Color(0.0, 0.02, 0.08, 0.9)
	estilo.shadow_size = 6
	estilo.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	estilo.shadow_offset = Vector2(2, 3)
	rotulo.label_settings = estilo
	return rotulo


func _centralizado(texto: String, tamanho: int, cor: Color) -> Label:
	var rotulo := _rotulo(texto, tamanho, cor)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return rotulo
