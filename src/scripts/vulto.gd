extends Node3D
## O homem de casaco cinza: figura alta e magra, sem rosto, que aparece e some.
## Quando está visível, fica sempre virado para o jogador e treme de leve.

var alvo: Node3D
var _base := Vector3.ZERO
var _tempo := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 333
	_montar()
	visible = false


func aparecer(pos: Vector3) -> void:
	_base = pos
	global_position = pos
	visible = true
	_virar_para_alvo()


func sumir() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_tempo += delta
	_virar_para_alvo()
	# Tremor: pequenos saltos de posição, como um sinal ruim.
	if fmod(_tempo, 0.1) < delta:
		global_position = _base + Vector3(_rng.randf_range(-0.04, 0.04), 0.0, _rng.randf_range(-0.04, 0.04))


func _virar_para_alvo() -> void:
	if alvo == null:
		return
	var p := alvo.global_position
	p.y = global_position.y
	if p.distance_to(global_position) > 0.1:
		look_at(p, Vector3.UP)


func _montar() -> void:
	var m_casaco := _mat(Color(0.27, 0.27, 0.29), 0.0)
	var m_escuro := _mat(Color(0.03, 0.03, 0.035), 0.0)
	var m_pele := _mat(Color(0.82, 0.81, 0.79), 0.3)

	for lado in [-1.0, 1.0]:
		_caixa(Vector3(0.1 * lado, 0.22, 0), Vector3(0.1, 0.44, 0.11), m_escuro)
	var casaco := CylinderMesh.new()
	casaco.top_radius = 0.21
	casaco.bottom_radius = 0.36
	casaco.height = 1.5
	casaco.radial_segments = 8
	_malha(casaco, Vector3(0, 1.0, 0), m_casaco, Vector3(1.0, 1.0, 0.7))
	_caixa(Vector3(0, 1.72, 0), Vector3(0.58, 0.14, 0.26), m_casaco)
	for lado in [-1.0, 1.0]:
		var braco := CapsuleMesh.new()
		braco.radius = 0.055
		braco.height = 1.05
		braco.radial_segments = 6
		braco.rings = 2
		_malha(braco, Vector3(0.31 * lado, 1.2, 0), m_casaco)
		_caixa(Vector3(0.31 * lado, 0.6, 0), Vector3(0.06, 0.22, 0.05), m_pele)
	var gola := CylinderMesh.new()
	gola.top_radius = 0.15
	gola.bottom_radius = 0.12
	gola.height = 0.16
	gola.radial_segments = 8
	_malha(gola, Vector3(0, 1.84, 0), m_casaco)
	var pescoco := CylinderMesh.new()
	pescoco.top_radius = 0.05
	pescoco.bottom_radius = 0.05
	pescoco.height = 0.2
	pescoco.radial_segments = 6
	_malha(pescoco, Vector3(0, 1.92, 0), m_pele)
	# Cabeça lisa, sem rosto, com um brilho fraco para aparecer no escuro.
	var cabeca := SphereMesh.new()
	cabeca.radius = 0.13
	cabeca.height = 0.31
	cabeca.radial_segments = 10
	cabeca.rings = 6
	_malha(cabeca, Vector3(0, 2.12, 0), m_pele)
	# Luz fria e fraca na frente dele: sem ela, ele sumiria no escuro da floresta.
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 2.2, -1.2)
	luz.light_color = Color(0.62, 0.72, 0.95)
	luz.light_energy = 2.4
	luz.omni_range = 6.0
	luz.light_volumetric_fog_energy = 0.5
	add_child(luz)


func _mat(cor: Color, brilho: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 1.0
	if brilho > 0.0:
		m.emission_enabled = true
		m.emission = cor * brilho
	return m


func _malha(malha: Mesh, pos: Vector3, mat: Material, escala := Vector3.ONE) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = pos
	no.scale = escala
	no.material_override = mat
	add_child(no)
	return no


func _caixa(pos: Vector3, tamanho: Vector3, mat: Material) -> MeshInstance3D:
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	return _malha(caixa, pos, mat)
