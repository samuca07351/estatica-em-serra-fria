extends Node3D
## Personagem de poucos polígonos montado só com primitivas (caixas, cilindros,
## cápsulas e esferas). Respira devagar e vira a cabeça para o jogador quando
## ele chega perto. A frente do personagem é o eixo -Z, como no Godot.

var alvo_olhar: Node3D
var cabeca: Node3D
var _tronco: Node3D
var _tempo := 0.0
var _fase := 0.0
var _dormindo := false


func montar(cfg: Dictionary) -> void:
	var roupa: Color = cfg.get("roupa", Color(0.4, 0.4, 0.45))
	var pele: Color = cfg.get("pele", Color(0.78, 0.6, 0.48))
	var cabelo: Color = cfg.get("cabelo", Color(0.12, 0.09, 0.07))
	var calca: Color = cfg.get("calca", Color(0.14, 0.14, 0.18))
	var sentado: bool = cfg.get("sentado", false)
	_dormindo = cfg.get("dormindo", false)
	_fase = cfg.get("fase", 0.0)

	var m_roupa := _mat(roupa)
	var m_pele := _mat(pele)
	var m_cabelo := _mat(cabelo)
	var m_calca := _mat(calca)
	var m_escuro := _mat(Color(0.05, 0.04, 0.04))

	var quadril := 0.92
	if sentado:
		quadril = 0.62
		for lado in [-1.0, 1.0]:
			_caixa(self, Vector3(0.11 * lado, 0.6, -0.2), Vector3(0.16, 0.16, 0.46), m_calca)
			_caixa(self, Vector3(0.11 * lado, 0.3, -0.42), Vector3(0.15, 0.6, 0.16), m_calca)
			_caixa(self, Vector3(0.11 * lado, 0.03, -0.47), Vector3(0.14, 0.07, 0.26), m_escuro)
	else:
		for lado in [-1.0, 1.0]:
			_caixa(self, Vector3(0.11 * lado, 0.46, 0.0), Vector3(0.16, 0.9, 0.18), m_calca)
			_caixa(self, Vector3(0.11 * lado, 0.04, -0.05), Vector3(0.15, 0.08, 0.28), m_escuro)

	# Tronco com braços e cabeça; é um nó próprio para poder inclinar e respirar.
	_tronco = Node3D.new()
	_tronco.position = Vector3(0, quadril, 0)
	add_child(_tronco)
	var corpo := CylinderMesh.new()
	corpo.top_radius = 0.2
	corpo.bottom_radius = 0.17
	corpo.height = 0.62
	corpo.radial_segments = 8
	corpo.rings = 1
	_malha(_tronco, corpo, Vector3(0, 0.31, 0), m_roupa, Vector3(1.0, 1.0, 0.72))
	if cfg.get("avental", false):
		_caixa(_tronco, Vector3(0, 0.12, -0.13), Vector3(0.3, 0.5, 0.02), _mat(Color(0.85, 0.83, 0.78)))
	if cfg.get("distintivo", false):
		var m_ouro := _mat(Color(0.9, 0.75, 0.3))
		m_ouro.emission_enabled = true
		m_ouro.emission = Color(0.4, 0.3, 0.1)
		_caixa(_tronco, Vector3(-0.1, 0.45, -0.15), Vector3(0.06, 0.07, 0.02), m_ouro)

	for lado in [-1.0, 1.0]:
		var braco := CapsuleMesh.new()
		braco.radius = 0.06
		braco.height = 0.58
		braco.radial_segments = 6
		braco.rings = 2
		var no_braco := _malha(_tronco, braco, Vector3(0.25 * lado, 0.3, 0.0), m_roupa)
		no_braco.rotation.z = 0.12 * lado
		if sentado and not _dormindo:
			no_braco.rotation.x = -0.9
			no_braco.position.z = -0.14
		var mao := SphereMesh.new()
		mao.radius = 0.05
		mao.height = 0.1
		mao.radial_segments = 6
		mao.rings = 3
		var no_mao := _malha(no_braco, mao, Vector3(0, -0.31, 0), m_pele)
		no_mao.name = "Mao"

	var pescoco := CylinderMesh.new()
	pescoco.top_radius = 0.05
	pescoco.bottom_radius = 0.06
	pescoco.height = 0.1
	pescoco.radial_segments = 6
	_malha(_tronco, pescoco, Vector3(0, 0.66, 0), m_pele)

	cabeca = Node3D.new()
	cabeca.position = Vector3(0, 0.83, 0)
	_tronco.add_child(cabeca)
	var esfera := SphereMesh.new()
	esfera.radius = 0.12
	esfera.height = 0.27
	esfera.radial_segments = 8
	esfera.rings = 5
	_malha(cabeca, esfera, Vector3.ZERO, m_pele)
	var topo := SphereMesh.new()
	topo.radius = 0.13
	topo.height = 0.22
	topo.radial_segments = 8
	topo.rings = 4
	_malha(cabeca, topo, Vector3(0, 0.05, 0.025), m_cabelo)
	if cfg.get("coque", false):
		var coque := SphereMesh.new()
		coque.radius = 0.07
		coque.height = 0.14
		coque.radial_segments = 6
		coque.rings = 3
		_malha(cabeca, coque, Vector3(0, 0.1, 0.13), m_cabelo)
	for lado in [-1.0, 1.0]:
		_caixa(cabeca, Vector3(0.042 * lado, 0.01, -0.112), Vector3(0.03, 0.018, 0.01), m_escuro)
	_caixa(cabeca, Vector3(0, -0.03, -0.12), Vector3(0.025, 0.04, 0.03), m_pele)
	if cfg.get("chapeu", false):
		var m_chapeu := _mat(Color(0.25, 0.18, 0.11))
		var aba := CylinderMesh.new()
		aba.top_radius = 0.22
		aba.bottom_radius = 0.22
		aba.height = 0.02
		aba.radial_segments = 10
		_malha(cabeca, aba, Vector3(0, 0.1, 0), m_chapeu)
		var copa := CylinderMesh.new()
		copa.top_radius = 0.1
		copa.bottom_radius = 0.13
		copa.height = 0.12
		copa.radial_segments = 8
		_malha(cabeca, copa, Vector3(0, 0.17, 0), m_chapeu)

	if _dormindo:
		# Debruçado sobre a mesa: o tronco gira em torno do eixo X.
		_tronco.rotation.x = -1.05
		cabeca.rotation.x = 0.5


func _process(delta: float) -> void:
	if _tronco == null:
		return
	_tempo += delta
	var ritmo := 0.9 if _dormindo else 1.6
	_tronco.scale.y = 1.0 + sin(_tempo * ritmo + _fase) * 0.015
	if _dormindo or alvo_olhar == null:
		return
	# A cabeça gira (em Y) na direção do jogador, com limite.
	var desejado := 0.0
	var local := to_local(alvo_olhar.global_position)
	if local.length() < 5.0:
		desejado = clampf(atan2(-local.x, -local.z), -1.1, 1.1)
	cabeca.rotation.y = lerp_angle(cabeca.rotation.y, desejado, minf(delta * 3.0, 1.0))


func _mat(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 1.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	return m


func _malha(pai: Node3D, malha: Mesh, pos: Vector3, mat: Material, escala := Vector3.ONE) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = pos
	no.scale = escala
	no.material_override = mat
	pai.add_child(no)
	return no


func _caixa(pai: Node3D, pos: Vector3, tamanho: Vector3, mat: Material) -> MeshInstance3D:
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	return _malha(pai, caixa, pos, mat)
