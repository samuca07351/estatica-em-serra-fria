extends RefCounted
## Mapeamento de teclado, mouse e controle de videogame.
## É criado por código para o projeto funcionar igual em qualquer computador.


static func configurar() -> void:
	_acao("mover_frente", [KEY_W], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_acao("mover_tras", [KEY_S], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_acao("mover_esquerda", [KEY_A], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_acao("mover_direita", [KEY_D], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_acao("olhar_esquerda", [KEY_LEFT], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_acao("olhar_direita", [KEY_RIGHT], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_acao("olhar_cima", [KEY_UP], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_acao("olhar_baixo", [KEY_DOWN], [], [[JOY_AXIS_RIGHT_Y, 1.0]])
	_acao("interagir", [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_A], [], [MOUSE_BUTTON_LEFT])
	_acao("atirar", [KEY_CTRL], [JOY_BUTTON_RIGHT_SHOULDER], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]], [MOUSE_BUTTON_LEFT])
	_acao("recarregar", [KEY_R], [JOY_BUTTON_X])
	_acao("lanterna", [KEY_F], [JOY_BUTTON_Y])
	_acao("pausar", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])
	_acao("tela_cheia", [KEY_F11])


static func _acao(nome: String, teclas: Array, botoes: Array = [], eixos: Array = [], mouse: Array = []) -> void:
	if InputMap.has_action(nome):
		InputMap.erase_action(nome)
	InputMap.add_action(nome, 0.25)
	for tecla in teclas:
		var evento := InputEventKey.new()
		evento.physical_keycode = tecla
		InputMap.action_add_event(nome, evento)
	for botao in botoes:
		var evento_botao := InputEventJoypadButton.new()
		evento_botao.button_index = botao
		InputMap.action_add_event(nome, evento_botao)
	for par in eixos:
		var evento_eixo := InputEventJoypadMotion.new()
		evento_eixo.axis = par[0]
		evento_eixo.axis_value = par[1]
		InputMap.action_add_event(nome, evento_eixo)
	for botao_mouse in mouse:
		var evento_mouse := InputEventMouseButton.new()
		evento_mouse.button_index = botao_mouse
		InputMap.action_add_event(nome, evento_mouse)
