extends Node3D
## Revólver calibre 38 na mão do jogador (modelo em primeira pessoa, preso na
## câmera). Seis balas no tambor; recarrega sozinho quando esvazia (ou com R).
## O tiro é um raio (raycast) que sai do centro da câmera: o que ele tocar
## primeiro é o que foi acertado.

signal recarga_comecou

const BALAS := 6
const INTERVALO := 0.3
const TEMPO_RECARGA := 1.7
const POSICAO := Vector3(0.19, -0.2, -0.4)

var camera: Camera3D
var excluir: Array = []
var balas := BALAS
var recarregando := false
var equipada := false

var _espera := 0.0
var _coice := 0.0
var _tempo := 0.0
var _subida := 0.0
var _tempo_recarga := 0.0
var _flash: Node3D
var _tempo_flash := 0.0
var _luz: OmniLight3D
var _tambor: Node3D
var _poeira: CPUParticles3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_montar()
	visible = false


func configurar(cam: Camera3D, ignorar: Array) -> void:
	camera = cam
	excluir = ignorar


func equipar() -> void:
	equipada = true
	visible = true
	balas = BALAS
	_subida = 0.0


func guardar() -> void:
	equipada = false


func pode_atirar() -> bool:
	return equipada and not recarregando and _espera <= 0.0 and balas > 0 and _subida > 0.8


## Atira. Devolve {origem, direcao, acerto} (acerto vazio se o raio não tocou
## em nada) ou um dicionário vazio se não deu para atirar agora.
func disparar() -> Dictionary:
	if not pode_atirar():
		if equipada and balas == 0:
			recarregar()
		return {}
	balas -= 1
	_espera = INTERVALO
	_coice = 1.0
	_tempo_flash = 0.06
	_flash.visible = true
	_flash.rotation.z = _rng.randf_range(0.0, TAU)
	_flash.scale = Vector3.ONE * _rng.randf_range(0.8, 1.3)
	_luz.light_energy = 6.0
	_tambor.rotation.z += TAU / 6.0
	var origem := camera.global_position
	var direcao := -camera.global_basis.z
	var consulta := PhysicsRayQueryParameters3D.create(origem, origem + direcao * 45.0, 3, excluir)
	var acerto := get_world_3d().direct_space_state.intersect_ray(consulta)
	if balas == 0:
		get_tree().create_timer(0.45).timeout.connect(recarregar)
	return {"origem": origem, "direcao": direcao, "acerto": acerto}


func recarregar() -> void:
	if recarregando or balas == BALAS or not equipada:
		return
	recarregando = true
	_tempo_recarga = 0.0
	recarga_comecou.emit()


## Poeira no ponto em que a bala bateu (parede, cortina, móvel).
func marcar_impacto(ponto: Vector3, normal: Vector3) -> void:
	_poeira.global_position = ponto + normal * 0.03
	_poeira.direction = normal
	_poeira.restart()
	_poeira.emitting = true


func _process(delta: float) -> void:
	_tempo += delta
	_espera -= delta
	_coice = move_toward(_coice, 0.0, delta * 5.0)
	_subida = move_toward(_subida, 1.0 if equipada else 0.0, delta * 2.6)
	if _subida <= 0.0 and not equipada:
		visible = false
	if _tempo_flash > 0.0:
		_tempo_flash -= delta
		if _tempo_flash <= 0.0:
			_flash.visible = false
	_luz.light_energy = move_toward(_luz.light_energy, 0.0, delta * 80.0)
	var giro := 0.0
	var baixa := 0.0
	if recarregando:
		_tempo_recarga += delta
		var k := clampf(_tempo_recarga / TEMPO_RECARGA, 0.0, 1.0)
		giro = sin(k * PI) * 0.9
		baixa = sin(k * PI) * 0.06
		_tambor.rotation.z += delta * 14.0 * sin(k * PI)
		if _tempo_recarga >= TEMPO_RECARGA:
			recarregando = false
			balas = BALAS
	# Posição: sobe ao equipar, balança de leve, dá coice no tiro.
	var balanco := Vector3(sin(_tempo * 1.3) * 0.004, sin(_tempo * 2.1) * 0.003, 0.0)
	position = POSICAO + balanco + Vector3(0, -0.35 * (1.0 - _subida) - baixa + _coice * 0.012, _coice * 0.07)
	rotation = Vector3(_coice * 0.45, 0.0, giro)


func _montar() -> void:
	var m_metal := StandardMaterial3D.new()
	m_metal.albedo_color = Color(0.1, 0.1, 0.115)
	m_metal.metallic = 0.85
	m_metal.roughness = 0.32
	var m_madeira := StandardMaterial3D.new()
	m_madeira.albedo_color = Color(0.32, 0.17, 0.08)
	m_madeira.roughness = 0.6
	var m_pele := StandardMaterial3D.new()
	m_pele.albedo_color = Color(0.7, 0.53, 0.42)
	var m_manga := StandardMaterial3D.new()
	m_manga.albedo_color = Color(0.13, 0.12, 0.11)
	var m_escuro := StandardMaterial3D.new()
	m_escuro.albedo_color = Color(0.01, 0.01, 0.01)

	_cilindro(Vector3(0, 0.025, -0.13), 0.011, 0.011, 0.16, m_metal, Vector3(PI / 2.0, 0, 0))
	_caixa(Vector3(0, 0.038, -0.13), Vector3(0.012, 0.01, 0.16), m_metal)
	_caixa(Vector3(0, 0.049, -0.205), Vector3(0.004, 0.012, 0.008), m_metal)
	_caixa(Vector3(0, 0.015, -0.01), Vector3(0.03, 0.06, 0.1), m_metal)
	var cao := _caixa(Vector3(0, 0.05, 0.036), Vector3(0.008, 0.022, 0.014), m_metal)
	cao.rotation.x = -0.5
	_caixa(Vector3(0, -0.022, -0.012), Vector3(0.006, 0.006, 0.045), m_metal)
	_caixa(Vector3(0, -0.012, -0.004), Vector3(0.004, 0.022, 0.004), m_metal)
	var cabo := _caixa(Vector3(0, -0.045, 0.05), Vector3(0.028, 0.09, 0.04), m_madeira)
	cabo.rotation.x = -0.35
	# Detalhes: haste do extrator embaixo do cano, gatilho, alça de mira,
	# placas do cabo mais escuras com parafuso e a boca do cano.
	_cilindro(Vector3(0, 0.006, -0.12), 0.007, 0.007, 0.12, m_metal, Vector3(PI / 2.0, 0, 0))
	var gatilho := _caixa(Vector3(0, -0.018, -0.004), Vector3(0.005, 0.02, 0.006), m_metal)
	gatilho.rotation.x = 0.4
	_caixa(Vector3(0, 0.049, 0.02), Vector3(0.012, 0.006, 0.012), m_metal)
	var m_placa := StandardMaterial3D.new()
	m_placa.albedo_color = Color(0.2, 0.1, 0.05)
	m_placa.roughness = 0.8
	for lado in [-1.0, 1.0]:
		var placa := _caixa(Vector3(0.0145 * lado, -0.047, 0.05), Vector3(0.003, 0.07, 0.03), m_placa)
		placa.rotation.x = -0.35
		_cilindro(Vector3(0.0165 * lado, -0.045, 0.05), 0.003, 0.003, 0.002, m_metal, Vector3(0, 0, PI / 2.0))
	_cilindro(Vector3(0, 0.025, -0.211), 0.006, 0.006, 0.002, m_escuro, Vector3(PI / 2.0, 0, 0))
	_tambor = Node3D.new()
	_tambor.position = Vector3(0, 0.02, -0.03)
	add_child(_tambor)
	var tambor := CylinderMesh.new()
	tambor.top_radius = 0.026
	tambor.bottom_radius = 0.026
	tambor.height = 0.05
	tambor.radial_segments = 12
	var no_tambor := MeshInstance3D.new()
	no_tambor.mesh = tambor
	no_tambor.rotation.x = PI / 2.0
	no_tambor.material_override = m_metal
	_tambor.add_child(no_tambor)
	for i in 6:
		var a := TAU * i / 6.0
		var furo := CylinderMesh.new()
		furo.top_radius = 0.006
		furo.bottom_radius = 0.006
		furo.height = 0.004
		furo.radial_segments = 6
		var no_furo := MeshInstance3D.new()
		no_furo.mesh = furo
		no_furo.rotation.x = PI / 2.0
		no_furo.position = Vector3(cos(a) * 0.016, sin(a) * 0.016, -0.026)
		no_furo.material_override = m_escuro
		_tambor.add_child(no_furo)
	# Mão fechada no cabo (palma, dedos dobrados na frente e polegar por cima)
	# e a manga do casaco.
	_caixa(Vector3(0.004, -0.05, 0.062), Vector3(0.05, 0.07, 0.055), m_pele)
	for k in 3:
		var dedo := _caixa(Vector3(0.0, -0.04 - k * 0.018, 0.026), Vector3(0.052, 0.016, 0.022), m_pele)
		dedo.rotation.x = -0.2
	var polegar := _caixa(Vector3(-0.022, -0.008, 0.035), Vector3(0.016, 0.016, 0.05), m_pele)
	polegar.rotation.y = 0.2
	var manga := _caixa(Vector3(0.012, -0.075, 0.2), Vector3(0.075, 0.075, 0.22), m_manga)
	manga.rotation.x = -0.2

	# Clarão do disparo: dois planos cruzados que brilham, mais uma luz.
	_flash = Node3D.new()
	_flash.position = Vector3(0, 0.025, -0.24)
	add_child(_flash)
	var m_flash := StandardMaterial3D.new()
	m_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_flash.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m_flash.albedo_color = Color(1.0, 0.75, 0.35, 0.9)
	m_flash.cull_mode = BaseMaterial3D.CULL_DISABLED
	for r in [0.0, PI / 2.0]:
		var plano := QuadMesh.new()
		plano.size = Vector2(0.09, 0.09)
		var no_plano := MeshInstance3D.new()
		no_plano.mesh = plano
		no_plano.material_override = m_flash
		no_plano.rotation = Vector3(0, r, PI / 4.0)
		_flash.add_child(no_plano)
	var estrela := QuadMesh.new()
	estrela.size = Vector2(0.14, 0.03)
	var no_estrela := MeshInstance3D.new()
	no_estrela.mesh = estrela
	no_estrela.material_override = m_flash
	_flash.add_child(no_estrela)
	_flash.visible = false
	_luz = OmniLight3D.new()
	_luz.position = Vector3(0, 0.03, -0.3)
	_luz.light_color = Color(1.0, 0.7, 0.35)
	_luz.light_energy = 0.0
	_luz.omni_range = 8.0
	add_child(_luz)
	# Luz bem fraca e curta só para o revólver não sumir no escuro.
	var apoio := OmniLight3D.new()
	apoio.position = Vector3(-0.05, 0.12, 0.05)
	apoio.light_color = Color(0.9, 0.85, 0.8)
	apoio.light_energy = 0.35
	apoio.omni_range = 0.45
	add_child(apoio)

	_poeira = CPUParticles3D.new()
	_poeira.top_level = true
	_poeira.emitting = false
	_poeira.one_shot = true
	_poeira.amount = 14
	_poeira.lifetime = 0.5
	_poeira.explosiveness = 1.0
	_poeira.spread = 35.0
	_poeira.initial_velocity_min = 0.8
	_poeira.initial_velocity_max = 2.0
	_poeira.gravity = Vector3(0, -4.0, 0)
	var grao := BoxMesh.new()
	grao.size = Vector3(0.02, 0.02, 0.02)
	var m_grao := StandardMaterial3D.new()
	m_grao.albedo_color = Color(0.5, 0.45, 0.4)
	grao.material = m_grao
	_poeira.mesh = grao
	add_child(_poeira)


func _caixa(pos: Vector3, tamanho: Vector3, mat: Material) -> MeshInstance3D:
	var c := BoxMesh.new()
	c.size = tamanho
	var no := MeshInstance3D.new()
	no.mesh = c
	no.position = pos
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return no


func _cilindro(pos: Vector3, r1: float, r2: float, altura: float, mat: Material, rot: Vector3) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r1
	c.bottom_radius = r2
	c.height = altura
	c.radial_segments = 8
	var no := MeshInstance3D.new()
	no.mesh = c
	no.position = pos
	no.rotation = rot
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return no
