extends Control
## Minijogo 2D do transmissor: girar o dial até achar o sinal escondido.
## Tudo é desenhado com _draw(): painel, escala de frequências, ponteiro,
## visor, medidor de sinal e um osciloscópio que vai do chiado à onda limpa.

signal sintonizado

const FREQ_MIN := 87.5
const FREQ_MAX := 108.0
const VELOCIDADE := 2.4      # MHz por segundo com a tecla apertada

var alvo := 96.3
var frequencia := 88.1
var ativo := false
var proximidade := 0.0       # 0 = só chiado, 1 = sinal limpo
var _travado := 0.0
var _tempo := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_rng.seed = 963


func abrir() -> void:
	frequencia = 88.1
	_travado = 0.0
	proximidade = 0.0
	ativo = true
	visible = true


func fechar() -> void:
	ativo = false
	visible = false


func _process(delta: float) -> void:
	if not visible or get_tree().paused:
		return
	_tempo += delta
	if ativo:
		var eixo := Input.get_axis("mover_esquerda", "mover_direita") + Input.get_axis("olhar_esquerda", "olhar_direita")
		eixo = clampf(eixo, -1.0, 1.0)
		frequencia = clampf(frequencia + eixo * VELOCIDADE * delta, FREQ_MIN, FREQ_MAX)
		var distancia := absf(frequencia - alvo)
		proximidade = pow(clampf(1.0 - distancia / 1.6, 0.0, 1.0), 2.0)
		if distancia < 0.12 and absf(eixo) < 0.1:
			_travado += delta
			if _travado > 1.2:
				frequencia = alvo
				proximidade = 1.0
				ativo = false
				sintonizado.emit()
		else:
			_travado = 0.0
	queue_redraw()


func _draw() -> void:
	var fonte := ThemeDB.fallback_font
	var tela := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0, 0, 0, 0.82))
	var painel := Rect2(tela / 2.0 - Vector2(430, 230), Vector2(860, 460))
	draw_rect(painel, Color(0.22, 0.14, 0.09))
	draw_rect(painel.grow(-14), Color(0.11, 0.1, 0.09))
	draw_rect(painel, Color(0.5, 0.38, 0.25), false, 3.0)
	var o := painel.position
	draw_string(fonte, o + Vector2(30, 48), "TRANSMISSOR  RÁDIO SERRA FM", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.85, 0.8, 0.7))

	# Escala de frequências.
	var escala := Rect2(o + Vector2(40, 80), Vector2(780, 90))
	draw_rect(escala, Color(0.9, 0.78, 0.5))
	var f := FREQ_MIN
	while f <= FREQ_MAX + 0.01:
		var x := escala.position.x + (f - FREQ_MIN) / (FREQ_MAX - FREQ_MIN) * escala.size.x
		var inteiro := absf(f - roundf(f)) < 0.01
		var grande := inteiro and int(roundf(f)) % 2 == 0
		var altura := 30.0 if grande else (18.0 if inteiro else 9.0)
		draw_line(Vector2(x, escala.end.y), Vector2(x, escala.end.y - altura), Color(0.15, 0.1, 0.05), 2.0)
		if grande:
			draw_string(fonte, Vector2(x - 16, escala.position.y + 30), str(int(roundf(f))), HORIZONTAL_ALIGNMENT_CENTER, 32, 18, Color(0.15, 0.1, 0.05))
		f += 0.5
	var xp := escala.position.x + (frequencia - FREQ_MIN) / (FREQ_MAX - FREQ_MIN) * escala.size.x
	draw_line(Vector2(xp, escala.position.y - 6), Vector2(xp, escala.end.y + 6), Color(0.85, 0.08, 0.05), 3.0)

	# Visor digital.
	var visor := Rect2(o + Vector2(40, 200), Vector2(250, 70))
	draw_rect(visor, Color(0.02, 0.05, 0.02))
	var texto_freq := ("%.1f MHz" % frequencia).replace(".", ",")
	draw_string(fonte, visor.position + Vector2(18, 50), texto_freq, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(0.3, 1.0, 0.4))

	# Medidor de sinal com 10 barras.
	draw_string(fonte, o + Vector2(320, 222), "SINAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.75, 0.7, 0.6))
	var acesas := int(roundf(proximidade * 10.0))
	for i in 10:
		var barra := Rect2(o + Vector2(320 + i * 22, 232 + (9 - i) * 2), Vector2(16, 36 - (9 - i) * 2))
		var cor := Color(0.2, 0.9, 0.3) if i < 7 else Color(0.95, 0.75, 0.2)
		draw_rect(barra, cor if i < acesas else Color(0.15, 0.15, 0.12))

	# Osciloscópio: chiado aleatório que vira uma onda limpa perto do sinal.
	var osc := Rect2(o + Vector2(570, 200), Vector2(250, 120))
	draw_rect(osc, Color(0.01, 0.04, 0.03))
	var pontos := PackedVector2Array()
	var meio := osc.position.y + osc.size.y / 2.0
	for i in 120:
		var t := float(i) / 119.0
		var onda := sin(t * 18.0 + _tempo * 9.0) * sin(t * 3.0 + _tempo * 1.7)
		var chiado := _rng.randf_range(-1.0, 1.0)
		var y := lerpf(chiado, onda, proximidade) * osc.size.y * 0.42
		pontos.append(Vector2(osc.position.x + t * osc.size.x, meio + y))
	draw_polyline(pontos, Color(0.35, 1.0, 0.55), 2.0)

	var ajuda := "A / D ou setas: girar o dial.   Pare quando o sinal ficar limpo."
	draw_string(fonte, o + Vector2(40, 410), ajuda, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.75, 0.72, 0.65))
	if _travado > 0.0 or (not ativo and proximidade >= 1.0):
		draw_string(fonte, o + Vector2(40, 330), "Sinal encontrado...", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.35, 0.3))
