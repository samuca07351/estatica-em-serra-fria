extends CharacterBody3D
## Jogador em primeira pessoa: anda, olha em volta, balança a cabeça ao andar,
## liga e desliga a lanterna e avisa quando dá um passo (para o som).

signal passo
signal lanterna_alternada

const VELOCIDADE := 3.0
const ACELERACAO := 11.0
const GRAVIDADE := 18.0
const SENSIBILIDADE_MOUSE := 0.0022
const VELOCIDADE_OLHAR := 2.2
const LIMITE_PITCH := 1.3
const ENERGIA_LANTERNA := 4.5
const ALTURA_OLHOS := 1.6

var bloqueado := false
var lanterna_ligada := true
var _balanco := 0.0
var _distancia_passo := 0.0
var _falha := 0.0          # segundos de lanterna falhando
var _apagada_forcada := false
var _rng := RandomNumberGenerator.new()

@onready var cabeca: Node3D = $Cabeca
@onready var camera: Camera3D = $Cabeca/Camera3D
@onready var lanterna: SpotLight3D = $Cabeca/Camera3D/Lanterna


func _ready() -> void:
	_rng.seed = 7
	lanterna.light_energy = ENERGIA_LANTERNA


func girar_com_mouse(relativo: Vector2) -> void:
	if bloqueado:
		return
	rotate_y(-relativo.x * SENSIBILIDADE_MOUSE)
	cabeca.rotation.x = clampf(cabeca.rotation.x - relativo.y * SENSIBILIDADE_MOUSE, -LIMITE_PITCH, LIMITE_PITCH)


func falhar_lanterna(segundos: float) -> void:
	_falha = maxf(_falha, segundos)


func forcar_lanterna_apagada(apagada: bool) -> void:
	_apagada_forcada = apagada


func _process(delta: float) -> void:
	if not bloqueado and Input.is_action_just_pressed("lanterna"):
		lanterna_ligada = not lanterna_ligada
		lanterna_alternada.emit()
	_atualizar_lanterna(delta)


func _physics_process(delta: float) -> void:
	var olhar := Vector2.ZERO
	var entrada := Vector2.ZERO
	if not bloqueado:
		olhar = Input.get_vector("olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo")
		entrada = Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	rotate_y(-olhar.x * VELOCIDADE_OLHAR * delta)
	cabeca.rotation.x = clampf(cabeca.rotation.x - olhar.y * VELOCIDADE_OLHAR * 0.7 * delta, -LIMITE_PITCH, LIMITE_PITCH)

	# Translação: a direção de entrada é girada pela base do corpo (rotação em Y).
	var direcao := transform.basis * Vector3(entrada.x, 0.0, entrada.y)
	direcao.y = 0.0
	var alvo := Vector3.ZERO
	if direcao.length() > 0.001:
		alvo = direcao.normalized() * VELOCIDADE * minf(entrada.length(), 1.0)
	velocity.x = move_toward(velocity.x, alvo.x, ACELERACAO * delta)
	velocity.z = move_toward(velocity.z, alvo.z, ACELERACAO * delta)
	velocity.y -= GRAVIDADE * delta
	move_and_slide()

	# Balanço da cabeça e passos, proporcionais à velocidade.
	var velocidade_chao := Vector2(velocity.x, velocity.z).length()
	var fator := clampf(velocidade_chao / VELOCIDADE, 0.0, 1.0)
	if is_on_floor() and velocidade_chao > 0.3:
		_balanco += delta * velocidade_chao * 2.4
		_distancia_passo += velocidade_chao * delta
		if _distancia_passo > 0.95:
			_distancia_passo = 0.0
			passo.emit()
	cabeca.position.y = lerpf(cabeca.position.y, ALTURA_OLHOS + sin(_balanco * 2.0) * 0.035 * fator, 0.3)
	cabeca.position.x = lerpf(cabeca.position.x, cos(_balanco) * 0.025 * fator, 0.3)


func _atualizar_lanterna(delta: float) -> void:
	var energia := ENERGIA_LANTERNA if lanterna_ligada else 0.0
	if _apagada_forcada:
		energia = 0.0
	if _falha > 0.0:
		_falha -= delta
		# Falha: a luz pisca de forma irregular.
		if _rng.randf() < 0.45:
			energia *= _rng.randf_range(0.0, 0.25)
	lanterna.light_energy = energia
	lanterna.visible = energia > 0.01
