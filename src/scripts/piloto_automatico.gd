extends Node
## Modo demonstração (usado para gravar o vídeo): um piloto automático joga a
## história inteira apertando as mesmas ações do teclado (Input.action_press).
## Ele segue uma lista de passos: andar até um ponto, mirar e interagir, esperar.
## Diálogos e notas são lidos com um tempo proporcional ao tamanho do texto.

var principal: Node
var registrar := false

const PASSOS := [
	["esperar", 1.5],
	["interagir", "carro"],
	["ir", Vector3(-2.6, 0, 55.6)],
	["interagir", "placa"],
	["ir", Vector3(-1.8, 0, 32.0)],
	["ir", Vector3(-2.6, 0, 18.2)],
	["ir", Vector3(-7.4, 0, 18.2)],
	["ir", Vector3(-8.0, 0, 20.5)],
	["interagir", "cartaz"],
	["ir", Vector3(-10.4, 0, 18.0)],
	["interagir", "delegado"],
	["ir", Vector3(-13.25, 0, 17.4)],
	["ir", Vector3(-13.25, 0, 16.95)],
	["interagir", "marta"],
	["interagir", "cafe"],
	["ir", Vector3(-13.25, 0, 18.6)],
	["ir", Vector3(-15.4, 0, 20.3)],
	["interagir", "joaquim"],
	["ir", Vector3(-17.9, 0, 18.8)],
	["interagir", "jukebox"],
	["interagir", "relogio"],
	["ir", Vector3(-9.0, 0, 18.2)],
	["ir", Vector3(-4.2, 0, 18.2)],
	["ir", Vector3(-2.2, 0, 4.0)],
	["ir", Vector3(-1.2, 0, -12.0)],
	["ir", Vector3(22.5, 0, -12.6)],
	["ir", Vector3(24.0, 0, -15.0)],
	["ir", Vector3(27.4, 0, -15.0)],
	["ir", Vector3(28.9, 0, -15.0)],
	["interagir", "transmissor"],
	["ir", Vector3(25.8, 0, -15.0)],
	["ir", Vector3(23.6, 0, -15.0)],
	["ir", Vector3(22.0, 0, -12.6)],
	["ir", Vector3(1.4, 0, -14.0)],
	["ir", Vector3(0.6, 0, -38.0)],
	["ir", Vector3(0.6, 0, -44.0)],
	["ir", Vector3(0.6, 0, -51.6)],
	["interagir", "fita"],
	["ir", Vector3(0.3, 0, -57.5)],
	["ir", Vector3(-2.0, 0, -66.0)],
	["ir", Vector3(-7.0, 0, -76.0)],
	["ir", Vector3(-9.0, 0, -88.0)],
	["ir", Vector3(-6.0, 0, -98.0)],
	["ir", Vector3(-12.0, 0, -108.0)],
	["ir", Vector3(-16.5, 0, -115.0)],
	["ir", Vector3(-17.4, 0, -120.0)],
	["interagir", "porta_cabana"],
	["ir", Vector3(100.0, 0, -105.0)],
	["ir", Vector3(100.0, 0, -109.2)],
	["ir", Vector3(102.8, 0, -112.4)],
	["ir", Vector3(104.5, 0, -112.9)],
	["ir", Vector3(104.5, 0, -115.6)],
	["interagir", "fotos"],
	["ir", Vector3(104.5, 0, -112.9)],
	["ir", Vector3(100.0, 0, -113.4)],
	["interagir", "radio_cabana"],
	["interagir", "gravador"],
	["interagir", "revolver"],
	["combater"],
]

var _i := 0
var _espera := 0.0
var _leitura := 0.0
var _mirando := 0.0
var _parado := 0.0
var _ultima_posicao := Vector3.ZERO
var _tempo_titulo := 0.0
var _tempo_fim := 0.0
var _tempo_total := 0.0
var _tocadas: Array = []
var _ultima_vista := Vector3.ZERO
var _reacao := 0.0
var _desvio := Vector3.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -10
	_rng.seed = 42


func _process(delta: float) -> void:
	for acao in _tocadas:
		Input.action_release(acao)
	_tocadas.clear()
	_tempo_total += delta
	if _tempo_total > 900.0:
		_log("tempo máximo atingido, encerrando")
		get_tree().quit()
		return
	match principal.nome_do_estado():
		"titulo":
			_tempo_titulo += delta
			if _tempo_titulo > 4.0:
				_tocar("interagir")
				_tempo_titulo = -1000.0
		"jogando":
			_jogar(delta)
		"fim":
			_soltar_tudo()
			_tempo_fim += delta
			if _tempo_fim > 7.0:
				_log("demonstração terminada")
				get_tree().quit()


func _jogar(delta: float) -> void:
	var hud: CanvasLayer = principal.hud
	if hud.ocupado():
		_soltar_movimento()
		if hud.sintonia.visible:
			_sintonizar(hud.sintonia)
			return
		if hud.pode_avancar():
			_leitura += delta
			if _leitura > hud.tempo_de_leitura():
				_tocar("interagir")
				_leitura = 0.0
		else:
			_leitura = 0.0
		return
	_leitura = 0.0
	if principal.em_cena:
		_soltar_movimento()
		return
	if _espera > 0.0:
		_espera -= delta
		_soltar_movimento()
		return
	if _i >= PASSOS.size():
		_soltar_movimento()
		return
	var passo: Array = PASSOS[_i]
	match passo[0]:
		"esperar":
			_espera = passo[1]
			_proximo()
		"ir":
			if _andar_ate(passo[1], delta):
				_proximo()
				_espera = 0.1
		"interagir":
			_interagir(passo[1], delta)
		"combater":
			_combater()


## Usado pelo atalho de teste: começa no passo de andar que vem antes do
## passo que interage com "id".
func pular_para(id: String) -> void:
	for i in PASSOS.size():
		if PASSOS[i][0] == "interagir" and PASSOS[i][1] == id:
			_i = maxi(0, i - 1)
			return


## Na luta: mira no peito do Elias e atira quando a mira está em cima dele.
func _combater() -> void:
	if not principal.combate:
		_soltar_movimento()
		if principal.etapa > 8:
			_proximo()
		return
	var elias: Node3D = principal.mundo.elias
	if not elias.ativo():
		_soltar_movimento()
		return
	# Como uma pessoa: demora um pouco para reagir quando ele some e aparece
	# em outro canto, e às vezes atira um pouco ao lado.
	var agora: Vector3 = elias.global_position
	if agora.distance_to(_ultima_vista) > 1.5:
		_reacao = _rng.randf_range(0.8, 1.4)
		_desvio = Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf_range(0.2, 0.6), 0.0) if _rng.randf() < 0.45 else Vector3.ZERO
	_ultima_vista = agora
	if _reacao > 0.0:
		_reacao -= get_process_delta_time()
		_soltar_movimento()
		return
	var mirou := _mirar(elias.ponto_mira() + _desvio)
	if mirou and principal.arma.pode_atirar():
		_tocar("atirar")
		_desvio = Vector3.ZERO


func _proximo() -> void:
	_i += 1
	_mirando = 0.0
	_parado = 0.0


func _interagir(id: String, delta: float) -> void:
	var item: Dictionary = principal.mundo.interativo(id)
	if item.is_empty():
		_log("interativo não existe: " + id)
		_proximo()
		return
	_mirando += delta
	var mirou := _mirar(item["pos"])
	if principal.alvo_atual_id() == id and (mirou or _mirando > 1.5):
		_soltar_movimento()
		_tocar("interagir")
		_proximo()
		_espera = 0.5
	elif _mirando > 4.0:
		_log("não alcançou " + id + " (alvo atual: " + principal.alvo_atual_id() + ")")
		_proximo()


func _mirar(alvo: Vector3) -> bool:
	var j: CharacterBody3D = principal.jogador
	var olho: Vector3 = j.camera.global_position
	var d := alvo - olho
	var yaw_alvo := atan2(-d.x, -d.z)
	var erro_yaw := wrapf(yaw_alvo - j.rotation.y, -PI, PI)
	var pitch_alvo := atan2(d.y, Vector2(d.x, d.z).length())
	var erro_pitch: float = pitch_alvo - j.cabeca.rotation.x
	_girar(erro_yaw, erro_pitch)
	return absf(erro_yaw) < 0.05 and absf(erro_pitch) < 0.06


func _girar(erro_yaw: float, erro_pitch: float) -> void:
	Input.action_release("olhar_esquerda")
	Input.action_release("olhar_direita")
	Input.action_release("olhar_cima")
	Input.action_release("olhar_baixo")
	if absf(erro_yaw) > 0.015:
		var forca := clampf(absf(erro_yaw) * 2.5 + 0.32, 0.32, 1.0)
		Input.action_press("olhar_esquerda" if erro_yaw > 0.0 else "olhar_direita", forca)
	if absf(erro_pitch) > 0.02:
		var forca_p := clampf(absf(erro_pitch) * 2.5 + 0.32, 0.32, 1.0)
		Input.action_press("olhar_cima" if erro_pitch > 0.0 else "olhar_baixo", forca_p)


func _andar_ate(alvo: Vector3, delta: float) -> bool:
	var j: CharacterBody3D = principal.jogador
	var d := alvo - j.global_position
	d.y = 0.0
	var distancia := d.length()
	if distancia < 0.4:
		_soltar_movimento()
		return true
	var yaw_alvo := atan2(-d.x, -d.z)
	var erro := wrapf(yaw_alvo - j.rotation.y, -PI, PI)
	_girar(erro, -0.1 - j.cabeca.rotation.x)
	if absf(erro) < 0.5:
		Input.action_press("mover_frente", 1.0 if distancia > 1.0 else 0.6)
	else:
		Input.action_release("mover_frente")
	# Se ficar preso em alguma coisa, pula para o próximo ponto.
	_parado += delta
	if _parado > 2.5:
		if j.global_position.distance_to(_ultima_posicao) < 0.3:
			_log("preso indo para %s, seguindo em frente" % str(alvo))
			_parado = 0.0
			return true
		_ultima_posicao = j.global_position
		_parado = 0.0
	return false


func _sintonizar(sintonia: Control) -> void:
	var falta: float = sintonia.alvo - sintonia.frequencia
	Input.action_release("mover_direita")
	if sintonia.ativo and falta > 0.05:
		Input.action_press("mover_direita", 1.0 if falta > 0.8 else 0.45)


func _tocar(acao: String) -> void:
	Input.action_press(acao)
	_tocadas.append(acao)


func _soltar_movimento() -> void:
	for acao in ["mover_frente", "mover_direita", "olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo"]:
		Input.action_release(acao)


func _soltar_tudo() -> void:
	_soltar_movimento()


func _log(texto: String) -> void:
	if principal:
		principal.registrar_evento("[piloto] " + texto)
