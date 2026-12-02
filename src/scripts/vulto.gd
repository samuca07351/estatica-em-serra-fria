extends Node3D
## A Coisa da Estática: criatura alta e esquelética que aparece e some.
## Pernas dobradas para trás, braços compridos demais (um deles dobra o
## cotovelo do lado errado), costelas abertas com um mostrador de rádio aceso
## dentro do peito, uma boca vertical cheia de dentes na barriga e a cabeça
## pendurada de lado, rachada por outra fenda de dentes de cima a baixo.
## Duas antenas saem das costas com a mesma luz vermelha da torre da rádio.
## A pose muda em "quadros" (9 por segundo), como animação em stop motion,
## e a pele usa um shader próprio que treme e "pula" como sinal ruim.

const SHADER_CARNE := preload("res://shaders/carne.gdshader")
const QUADRO := 1.0 / 9.0

var alvo: Node3D
var _base := Vector3.ZERO
var _tempo := 0.0
var _acumulado := 0.0
var _rng := RandomNumberGenerator.new()
var _furia := 0.0
var _furia_alvo := 0.0
var _mat_pele: ShaderMaterial

var _tronco: Node3D
var _pescoco: Node3D
var _cabeca: Node3D
var _trapos: Array = []
var _ombros: Array = []
var _cotovelos: Array = []
var _pulsos: Array = []
var _dedos: Array = []
var _costelas: Array = []
var _labios: Array = []
var _antenas: Array = []
var _ponteiro: Node3D
var _luz_peito: OmniLight3D
var _estalo := 0.0
var _estalo_lado := 1.0
var _proximo_estalo := 1.2


func _ready() -> void:
	_rng.seed = 333
	_montar()
	visible = false


func aparecer(pos: Vector3) -> void:
	_base = pos
	global_position = pos
	visible = true
	_virar_para_alvo()
	_posar()


func sumir() -> void:
	visible = false
	_furia_alvo = 0.0
	_furia = 0.0


## 0 = parado, olhando; 1 = atacando (boca aberta, braços erguidos, tremendo).
func assustar(nivel: float) -> void:
	_furia_alvo = clampf(nivel, 0.0, 1.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_tempo += delta
	_acumulado += delta
	_furia = move_toward(_furia, _furia_alvo, delta * 2.5)
	_virar_para_alvo()
	var acesa := fmod(_tempo, 1.5) < 0.8
	for ponta in _antenas:
		ponta.visible = acesa
	# A pose só muda a cada "quadro": o movimento sai picado, de propósito.
	if _acumulado >= QUADRO:
		_acumulado = 0.0
		_posar()
		global_position = _base + Vector3(_rng.randf_range(-0.05, 0.05), 0.0, _rng.randf_range(-0.05, 0.05))


func _virar_para_alvo() -> void:
	if alvo == null:
		return
	var p := alvo.global_position
	p.y = global_position.y
	if p.distance_to(global_position) > 0.1:
		look_at(p, Vector3.UP)


func _posar() -> void:
	var t := _tempo
	var f := _furia
	_mat_pele.set_shader_parameter("agitacao", 0.25 + f * 0.75)
	_luz_peito.light_energy = 1.0 + f * 2.0 + _rng.randf_range(-0.3, 0.3)
	_tronco.rotation.x = -0.55 + f * 0.3 + sin(t * 1.3) * 0.04
	_tronco.rotation.z = 0.16 + sin(t * 0.7) * 0.05
	for c in _costelas:
		var respiro := 1.0 + sin(t * 1.9) * 0.06 + f * 0.08
		c.scale = Vector3(respiro, 1.0, respiro * 0.75)
	_ponteiro.position.x = sin(t * 3.1) * 0.07 + _rng.randf_range(-0.01, 0.01)

	# A boca da barriga abre e fecha; com fúria, escancara.
	var abertura := 0.25 + 0.15 * sin(t * 2.3) + f * 0.9
	for par in _labios:
		var labio: Node3D = par[0]
		labio.position.x = (0.03 + abertura * 0.05) * par[1]

	# Cabeça pendurada de lado, com estalos bruscos de vez em quando.
	_proximo_estalo -= QUADRO
	if _proximo_estalo <= 0.0:
		_proximo_estalo = _rng.randf_range(1.0, 2.6) * (1.0 - f * 0.6)
		_estalo = 1.0
		_estalo_lado = -_estalo_lado
	_estalo = maxf(0.0, _estalo - 0.25)
	# A cabeça desfaz a inclinação do tronco e do pescoço (para o rosto ficar
	# virado para o jogador) e gira meia volta: fica de ponta-cabeça.
	_cabeca.rotation = Vector3(
		-(_tronco.rotation.x + _pescoco.rotation.x) + _rng.randf_range(-0.06, 0.06),
		_estalo * 0.9 * _estalo_lado,
		PI - _pescoco.rotation.z + 0.35 + _rng.randf_range(-0.1, 0.1) - f * 0.5)
	for trapo in _trapos:
		trapo.rotation.x = clampf(trapo.rotation.x + _rng.randf_range(-0.06, 0.06), 0.0, 0.6)

	# Braços: um pende torto, o outro se estica para a frente.
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var ombro: Node3D = _ombros[i]
		var cotovelo: Node3D = _cotovelos[i]
		var pulso: Node3D = _pulsos[i]
		var balanco := sin(t * 1.1 + i * 2.0) * 0.08
		ombro.rotation = Vector3(0.6 + balanco + f * (1.3 if i == 1 else 0.9), 0.0, (0.16 + f * 0.25) * lado)
		cotovelo.rotation.x = (-0.4 if i == 0 else 0.45) + f * 0.2
		pulso.rotation.x = 0.25 + sin(t * 2.0 + i) * 0.15
	for item in _dedos:
		var curva := 0.5 + 0.5 * sin(_tempo * 2.4 + item[2] * 0.9) - _furia * 0.6
		item[0].rotation.x = 0.2 + curva * 0.5
		item[1].rotation.x = 0.3 + curva * 0.8


# ---------------------------------------------------------------- montagem

func _montar() -> void:
	_mat_pele = ShaderMaterial.new()
	_mat_pele.shader = SHADER_CARNE
	var pele := _mat_pele
	var m_boca := _mat(Color(0.42, 0.02, 0.04), 1.4)
	var m_fundo := _mat(Color(0.08, 0.0, 0.01), 0.3)
	var m_dente := _mat(Color(0.86, 0.83, 0.7), 0.45)
	var m_preto := _mat(Color(0.005, 0.005, 0.005), 0.0)
	var m_olho := _mat(Color(1.0, 1.0, 0.92), 6.0)
	var m_metal := _mat(Color(0.2, 0.2, 0.22), 0.0, 0.7)
	var m_vermelho := _mat(Color(1.0, 0.06, 0.04), 6.0)
	var m_mostrador := _mat(Color(1.0, 0.55, 0.15), 3.0)

	# Pernas arqueadas para fora e dobradas para trás (o joelho aponta para
	# trás, como num cão), de um jeito que nenhuma pessoa consegue ficar.
	for lado in [-1.0, 1.0]:
		var quadril := _no(self, Vector3(0.15 * lado, 1.5, 0))
		quadril.rotation = Vector3(0.45, 0.0, 0.42 * lado)
		_osso(quadril, 0.085, 0.72, pele)
		var joelho := _no(quadril, Vector3(0, -0.7, 0))
		joelho.rotation = Vector3(-1.1, 0.0, -0.75 * lado)
		_esfera(joelho, Vector3.ZERO, 0.075, pele)
		_osso(joelho, 0.06, 0.76, pele)
		var tornozelo := _no(joelho, Vector3(0, -0.74, 0))
		tornozelo.rotation = Vector3(0.9, 0.0, 0.3 * lado)
		_osso(tornozelo, 0.045, 0.34, pele)
		for k in 3:
			var garra := _no(tornozelo, Vector3((k - 1) * 0.04, -0.32, 0))
			garra.rotation = Vector3(1.3, 0.0, (k - 1) * 0.3)
			_osso(garra, 0.018, 0.22, pele)

	# Tronco curvado para a frente, torto para um lado, com uma corcunda.
	_tronco = _no(self, Vector3(0, 1.5, 0))
	_caixa(_tronco, Vector3(0, 0, 0), Vector3(0.32, 0.14, 0.18), pele)
	_cilindro(_tronco, Vector3(0, 0.22, 0), 0.07, 0.09, 0.38, pele)
	for i in 10:
		_esfera(_tronco, Vector3(0, 0.06 + i * 0.095, 0.08), 0.036, pele)
	var corcunda := _esfera(_tronco, Vector3(0.06, 0.88, 0.12), 0.2, pele)
	corcunda.scale = Vector3(1.5, 0.9, 1.0)
	# Trapos escuros pendurados nos ombros e nas costas.
	var m_trapo := _mat(Color(0.05, 0.045, 0.05), 0.0)
	for k in 9:
		var trapo := _no(_tronco, Vector3(_rng.randf_range(-0.32, 0.32), 0.98, _rng.randf_range(0.0, 0.16)))
		var comp := _rng.randf_range(0.5, 1.3)
		var largura := _rng.randf_range(0.07, 0.14)
		_caixa(trapo, Vector3(0, -comp / 2.0, 0), Vector3(largura, comp, 0.012), m_trapo)
		trapo.rotation = Vector3(_rng.randf_range(0.0, 0.5), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.25, 0.25))
		_trapos.append(trapo)
	# Costelas: anéis finos (toros) que se abrem e fecham com a respiração.
	for i in 6:
		var raio := 0.14 + sin(i / 5.0 * PI) * 0.05
		var toro := TorusMesh.new()
		toro.inner_radius = raio - 0.016
		toro.outer_radius = raio + 0.016
		toro.rings = 14
		toro.ring_segments = 4
		_costelas.append(_malha(_tronco, toro, Vector3(0, 0.44 + i * 0.085, 0), pele))
	var cavidade := _esfera(_tronco, Vector3(0, 0.65, 0), 0.12, m_fundo)
	cavidade.scale = Vector3(1.0, 2.0, 0.8)
	# Um mostrador de rádio aceso dentro do peito, com o ponteiro tremendo.
	_caixa(_tronco, Vector3(0, 0.66, -0.06), Vector3(0.2, 0.07, 0.02), m_mostrador)
	_ponteiro = _caixa(_tronco, Vector3(0, 0.66, -0.075), Vector3(0.01, 0.09, 0.01), m_vermelho)
	_luz_peito = OmniLight3D.new()
	_luz_peito.position = Vector3(0, 0.66, -0.3)
	_luz_peito.light_color = Color(1.0, 0.45, 0.15)
	_luz_peito.omni_range = 2.2
	_tronco.add_child(_luz_peito)
	# Boca vertical na barriga: dois lábios com fileiras de dentes.
	_caixa(_tronco, Vector3(0, 0.25, -0.055), Vector3(0.06, 0.3, 0.02), m_fundo)
	for lado in [-1.0, 1.0]:
		var labio := _no(_tronco, Vector3(0.03 * lado, 0.25, -0.075))
		_osso_centro(labio, 0.022, 0.32, m_boca)
		for k in 7:
			var dente := _caixa(labio, Vector3(-0.022 * lado, -0.13 + k * 0.043, -0.005), Vector3(0.034, 0.012, 0.014), m_dente)
			dente.rotation.z = 0.25 * lado
		_labios.append([labio, lado])
	_caixa(_tronco, Vector3(0, 0.97, 0.02), Vector3(0.58, 0.06, 0.1), pele)

	# Antenas nas costas, com luz vermelha piscando na ponta.
	for k in 2:
		var lado := -1.0 if k == 0 else 1.0
		var base := _no(_tronco, Vector3(0.12 * lado, 0.93, 0.07))
		base.rotation = Vector3(0.55 + k * 0.2, 0.0, -0.28 * lado)
		var comp := 0.95 if k == 0 else 0.65
		_cilindro(base, Vector3(0, comp / 2.0, 0), 0.006, 0.014, comp, m_metal)
		_caixa(base, Vector3(0, comp * 0.6, 0), Vector3(0.13, 0.008, 0.008), m_metal)
		_caixa(base, Vector3(0, comp * 0.35, 0), Vector3(0.09, 0.008, 0.008), m_metal)
		_antenas.append(_esfera(base, Vector3(0, comp, 0), 0.028, m_vermelho))

	# Pescoço quebrado: dobra para a frente e para baixo, e a cabeça fica
	# pendurada de ponta-cabeça na frente do ombro, olhando para o jogador.
	_pescoco = _no(_tronco, Vector3(0, 1.0, 0))
	_pescoco.rotation = Vector3(-1.95, 0.0, 0.5)
	_cilindro(_pescoco, Vector3(0, 0.25, 0), 0.035, 0.05, 0.52, pele)
	for i in 6:
		_esfera(_pescoco, Vector3(0, i * 0.1, 0.035), 0.034, pele)
	_cabeca = _no(_pescoco, Vector3(0, 0.54, 0))
	var cranio := _esfera(_cabeca, Vector3(0, 0.15, 0), 0.13, pele)
	cranio.scale = Vector3(0.9, 1.7, 0.95)
	_cabeca.scale = Vector3.ONE * 1.25
	# Fenda de dentes de cima a baixo no lugar do rosto.
	_caixa(_cabeca, Vector3(0, 0.13, -0.1), Vector3(0.05, 0.34, 0.05), m_boca)
	for lado in [-1.0, 1.0]:
		for k in 8:
			_caixa(_cabeca, Vector3(0.024 * lado, -0.02 + k * 0.038, -0.122), Vector3(0.024, 0.01, 0.012), m_dente)
	# Olhos desencontrados: buracos pretos com um ponto de luz no fundo.
	for olho in [[Vector3(-0.06, 0.27, -0.08), 0.032], [Vector3(0.065, 0.2, -0.085), 0.02], [Vector3(0.05, 0.31, -0.07), 0.013]]:
		_esfera(_cabeca, olho[0], olho[1], m_preto)
		_esfera(_cabeca, olho[0] + Vector3(0, 0, -olho[1] * 0.7), olho[1] * 0.42, m_olho)

	# Braços compridos demais, com dedos longos de duas falanges.
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var ombro := _no(_tronco, Vector3(0.3 * lado, 0.95, 0))
		_esfera(ombro, Vector3.ZERO, 0.05, pele)
		_osso(ombro, 0.055, 0.7, pele)
		var cotovelo := _no(ombro, Vector3(0, -0.68, 0))
		_esfera(cotovelo, Vector3.ZERO, 0.06, pele)
		_osso(cotovelo, 0.045, 0.72, pele)
		var pulso := _no(cotovelo, Vector3(0, -0.7, 0))
		_osso(pulso, 0.03, 0.16, pele)
		for k in 4:
			var dedo := _no(pulso, Vector3((k - 1.5) * 0.03, -0.15, 0))
			dedo.rotation.z = (k - 1.5) * 0.14 * lado
			_osso(dedo, 0.011, 0.22, pele)
			var ponta := _no(dedo, Vector3(0, -0.21, 0))
			_osso(ponta, 0.009, 0.17, pele)
			_dedos.append([dedo, ponta, k + i * 4])
		_ombros.append(ombro)
		_cotovelos.append(cotovelo)
		_pulsos.append(pulso)

	# Luz fria na frente dele: sem ela, ele sumiria no escuro da floresta.
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 2.0, -1.4)
	luz.light_color = Color(0.62, 0.72, 0.95)
	luz.light_energy = 2.0
	luz.omni_range = 6.0
	luz.light_volumetric_fog_energy = 0.5
	add_child(luz)
	_posar()


func _mat(cor: Color, brilho: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.6
	m.metallic = metal
	if brilho > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = brilho
	return m


func _no(pai: Node3D, pos: Vector3) -> Node3D:
	var no := Node3D.new()
	no.position = pos
	pai.add_child(no)
	return no


func _malha(pai: Node3D, malha: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = pos
	no.material_override = mat
	pai.add_child(no)
	return no


## Osso que sai do pivô para baixo (o pivô fica na articulação).
func _osso(pai: Node3D, raio: float, comprimento: float, mat: Material) -> MeshInstance3D:
	return _malha(pai, _capsula(raio, comprimento), Vector3(0, -comprimento / 2.0, 0), mat)


func _osso_centro(pai: Node3D, raio: float, comprimento: float, mat: Material) -> MeshInstance3D:
	return _malha(pai, _capsula(raio, comprimento), Vector3.ZERO, mat)


func _capsula(raio: float, altura: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = raio
	c.height = maxf(altura, raio * 2.0)
	c.radial_segments = 6
	c.rings = 2
	return c


func _caixa(pai: Node3D, pos: Vector3, tamanho: Vector3, mat: Material) -> MeshInstance3D:
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	return _malha(pai, caixa, pos, mat)


func _esfera(pai: Node3D, pos: Vector3, raio: float, mat: Material) -> MeshInstance3D:
	var e := SphereMesh.new()
	e.radius = raio
	e.height = raio * 2.0
	e.radial_segments = 8
	e.rings = 4
	return _malha(pai, e, pos, mat)


func _cilindro(pai: Node3D, pos: Vector3, raio_topo: float, raio_base: float, altura: float, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = raio_topo
	c.bottom_radius = raio_base
	c.height = altura
	c.radial_segments = 6
	c.rings = 1
	return _malha(pai, c, pos, mat)
