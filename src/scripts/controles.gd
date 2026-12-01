extends RefCounted
## Cria as ações de entrada do jogo (teclado e controle de videogame) por código.
## As teclas são "físicas": WASD funciona na mesma posição em qualquer layout de teclado.


static func configurar() -> void:
	_acao("mover_esquerda", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_acao("mover_direita", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_acao("mover_cima", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_acao("mover_baixo", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	_acao("atirar", [KEY_SPACE, KEY_J], [JOY_BUTTON_A], [])
	_acao("pausar", [KEY_P, KEY_ESCAPE], [JOY_BUTTON_START], [])
	_acao("comecar", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_START], [])
	_acao("tela_cheia", [KEY_F11], [], [])


static func _acao(nome: String, teclas: Array, botoes: Array, eixos: Array) -> void:
	if InputMap.has_action(nome):
		return
	InputMap.add_action(nome, 0.25)
	for tecla in teclas:
		var evento_tecla := InputEventKey.new()
		evento_tecla.physical_keycode = tecla
		InputMap.action_add_event(nome, evento_tecla)
	for botao in botoes:
		var evento_botao := InputEventJoypadButton.new()
		evento_botao.button_index = botao
		InputMap.action_add_event(nome, evento_botao)
	for eixo in eixos:
		var evento_eixo := InputEventJoypadMotion.new()
		evento_eixo.axis = eixo[0]
		evento_eixo.axis_value = eixo[1]
		InputMap.action_add_event(nome, evento_eixo)
