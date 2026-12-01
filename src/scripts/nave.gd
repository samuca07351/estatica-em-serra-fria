extends Node3D
## Nave do jogador.
## Lê os controles, move a nave dentro da área de jogo (translação), inclina o modelo
## conforme a velocidade (rotação em Z e em X), atira e pisca quando está invulnerável.

signal atirou(posicao: Vector3)

const VELOCIDADE_MAXIMA := 12.0
const ACELERACAO := 70.0
const INTERVALO_TIRO := 0.13
const TEMPO_INVULNERAVEL := 2.0
const POSICAO_INICIAL := Vector3(0.0, -0.3, 0.0)

var limite := Vector2(7.5, 3.8)
var controlavel := false
var velocidade := Vector2.ZERO

var _espera_tiro := 0.0
var _invulneravel := 0.0
var _lado_canhao := 1.0
var _tempo := 0.0
var _chamas: Array[Node3D] = []

@onready var modelo: Node3D = $Modelo


func _ready() -> void:
	for lado in [-1.0, 1.0]:
		_criar_motor_aceso(Vector3(0.42 * lado, -0.06, 1.51))
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.4, 0.8, 1.0)
	luz.light_energy = 0.7
	luz.omni_range = 3.5
	luz.position = Vector3(0.0, 0.0, 1.9)
	modelo.add_child(luz)
	reiniciar()


func _physics_process(delta: float) -> void:
	_tempo += delta
	var entrada := Vector2.ZERO
	if controlavel:
		entrada = Input.get_vector("mover_esquerda", "mover_direita", "mover_baixo", "mover_cima")

	# Translação: acelera até a velocidade pedida e fica dentro dos limites da tela.
	velocidade = velocidade.move_toward(entrada * VELOCIDADE_MAXIMA, ACELERACAO * delta)
	position.x += velocidade.x * delta
	position.y += velocidade.y * delta
	if absf(position.x) > limite.x:
		position.x = clampf(position.x, -limite.x, limite.x)
		velocidade.x = 0.0
	if absf(position.y) > limite.y:
		position.y = clampf(position.y, -limite.y, limite.y)
		velocidade.y = 0.0

	# Rotação: a nave rola para o lado em que vai e levanta ou abaixa o nariz.
	var suavizar := 1.0 - exp(-10.0 * delta)
	var rolagem_alvo := -velocidade.x / VELOCIDADE_MAXIMA * 0.65
	var arfagem_alvo := velocidade.y / VELOCIDADE_MAXIMA * 0.3
	modelo.rotation.z = lerpf(modelo.rotation.z, rolagem_alvo, suavizar)
	modelo.rotation.x = lerpf(modelo.rotation.x, arfagem_alvo, suavizar)
	modelo.position.y = sin(_tempo * 2.2) * 0.05

	# Escala: as chamas dos motores tremem um pouco.
	var brilho := 1.0 + 0.18 * sin(_tempo * 57.0) + 0.1 * sin(_tempo * 23.0)
	for chama in _chamas:
		chama.scale = Vector3(1.0, 1.0, brilho)

	# Tiro: alterna entre o canhão da esquerda e o da direita.
	_espera_tiro -= delta
	if controlavel and Input.is_action_pressed("atirar") and _espera_tiro <= 0.0:
		_espera_tiro = INTERVALO_TIRO
		_lado_canhao = -_lado_canhao
		atirou.emit(global_position + Vector3(0.36 * _lado_canhao, -0.1, -1.0))

	# Invulnerável depois de levar dano: pisca.
	if _invulneravel > 0.0:
		_invulneravel -= delta
		modelo.visible = _invulneravel <= 0.0 or fmod(_invulneravel, 0.16) > 0.08


func esta_invulneravel() -> bool:
	return _invulneravel > 0.0


func ficar_invulneravel() -> void:
	_invulneravel = TEMPO_INVULNERAVEL


func reiniciar() -> void:
	position = POSICAO_INICIAL
	velocidade = Vector2.ZERO
	_invulneravel = 0.0
	_espera_tiro = 0.0
	modelo.rotation = Vector3.ZERO
	modelo.visible = true
	visible = true


func _criar_motor_aceso(posicao: Vector3) -> void:
	# Chama: um cone com material aditivo, preso num pivô no bocal para escalar só para trás.
	var pivo := Node3D.new()
	pivo.position = posicao
	modelo.add_child(pivo)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.13
	cone.height = 0.9
	cone.radial_segments = 12
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(0.25, 0.6, 1.0, 0.5)
	cone.material = material
	var chama := MeshInstance3D.new()
	chama.mesh = cone
	chama.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	chama.position = Vector3(0.0, 0.0, 0.45)
	pivo.add_child(chama)
	_chamas.append(pivo)

	# Rastro de partículas saindo do motor.
	var rastro := CPUParticles3D.new()
	rastro.amount = 24
	rastro.lifetime = 0.35
	rastro.local_coords = false
	rastro.direction = Vector3(0.0, 0.0, 1.0)
	rastro.spread = 6.0
	rastro.gravity = Vector3.ZERO
	rastro.initial_velocity_min = 7.0
	rastro.initial_velocity_max = 10.0
	rastro.scale_amount_min = 0.6
	rastro.scale_amount_max = 1.0
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	rastro.scale_amount_curve = curva
	var cores := Gradient.new()
	cores.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	cores.colors = PackedColorArray([Color(0.5, 0.8, 1.0, 0.7), Color(0.2, 0.45, 1.0, 0.4), Color(0.1, 0.2, 0.8, 0.0)])
	rastro.color_ramp = cores
	var bolinha := SphereMesh.new()
	bolinha.radius = 0.05
	bolinha.height = 0.1
	bolinha.radial_segments = 8
	bolinha.rings = 4
	var material_rastro := StandardMaterial3D.new()
	material_rastro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_rastro.vertex_color_use_as_albedo = true
	material_rastro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_rastro.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bolinha.material = material_rastro
	rastro.mesh = bolinha
	pivo.add_child(rastro)
