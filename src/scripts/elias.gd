extends Node3D
## Elias, "o homem que ri": o antigo dono da cabana, sumido desde 1987.
## Homem agachado de cabelo grisalho comprido e sujo, jaqueta jeans, olhos
## arregalados e um sorriso largo demais. Anda aos trancos na direção do
## jogador, some e reaparece em outro canto da sala. Cai com cinco tiros.
## A pose muda em "quadros" (12 por segundo), como o vulto.

signal agarrou
signal morreu

const QUADRO := 1.0 / 12.0
const VIDA_TOTAL := 6
const DISTANCIA_AGARRAR := 1.4

enum Estado { OCULTO, SENTADO, RINDO, AVANCANDO, FERIDO, MORRENDO, MORTO }

var alvo: Node3D
var pontos: Array = []
var vida := VIDA_TOTAL
var estado := Estado.OCULTO

var _rng := RandomNumberGenerator.new()
var _tempo := 0.0
var _tempo_estado := 0.0
var _acumulado := 0.0
var _proximo_tranco := 0.0
var _proximo_riso := 0.0
var _ultimo_ponto := -1
var _tranco := 0.0

var _corpo: Node3D
var _tronco: Node3D
var _cabeca: Node3D
var _ombros: Array = []
var _cotovelos: Array = []
var _dedos: Array = []
var _cabelos: Array = []
var _alvo_tiro: StaticBody3D
var _forma_tiro: CollisionShape3D
var _sangue: CPUParticles3D
var _riso: AudioStreamPlayer3D
var _luz_rosto: OmniLight3D


func _ready() -> void:
	_rng.seed = 1987
	_montar()
	_esconder()


func configurar_som(riso: AudioStream) -> void:
	_riso.stream = riso


## Aparece parado num ponto (usado nas fotos de teste).
func aparecer(pos: Vector3) -> void:
	global_position = pos
	visible = true
	_mudar(Estado.RINDO)
	_tempo_estado = -1000.0


## Ri no escuro, sem aparecer (o som sai de onde ele vai surgir).
func rir_no_escuro(pos: Vector3) -> void:
	global_position = pos
	_tocar_riso(0.85)


## Fica agachado em cima da poltrona, rindo, esperando o jogador.
func sentar(pos: Vector3) -> void:
	global_position = pos
	visible = true
	_virar_para_alvo()
	_mudar(Estado.SENTADO)


## Começa a perseguição: pula da poltrona e vai atrás do jogador.
func comecar() -> void:
	vida = VIDA_TOTAL
	_ir_para_canto()
	_mudar(Estado.RINDO)


func ativo() -> bool:
	return visible and estado in [Estado.SENTADO, Estado.RINDO, Estado.AVANCANDO, Estado.FERIDO]


func e_meu_corpo(objeto: Object) -> bool:
	return objeto == _alvo_tiro


## Ponto do peito, para mirar (piloto automático e mira assistida).
func ponto_mira() -> Vector3:
	return _forma_tiro.global_position


## Recebe um tiro. Devolve verdadeiro se o tiro contou.
func levar_tiro(ponto: Vector3) -> bool:
	if not (estado in [Estado.RINDO, Estado.AVANCANDO, Estado.SENTADO]):
		return false
	vida -= 1
	_sangue.global_position = ponto
	_sangue.restart()
	_sangue.emitting = true
	_mudar(Estado.FERIDO)
	return true


func _mudar(novo: Estado) -> void:
	estado = novo
	_tempo_estado = 0.0
	_alvo_tiro.collision_layer = 2 if novo in [Estado.SENTADO, Estado.RINDO, Estado.AVANCANDO] else 0
	match novo:
		Estado.RINDO:
			_tocar_riso(1.0)
		Estado.AVANCANDO:
			_proximo_tranco = 0.2
			_proximo_riso = _rng.randf_range(1.5, 3.0)
		Estado.MORRENDO:
			_tocar_riso(0.6)


func _esconder() -> void:
	visible = false
	estado = Estado.OCULTO
	if _alvo_tiro:
		_alvo_tiro.collision_layer = 0


func _tocar_riso(tom: float) -> void:
	if _riso.stream == null:
		return
	_riso.pitch_scale = tom * _rng.randf_range(0.94, 1.06)
	_riso.play()


func _process(delta: float) -> void:
	_tempo += delta
	_tempo_estado += delta
	_acumulado += delta
	if not visible:
		return
	match estado:
		Estado.SENTADO:
			_virar_para_alvo()
		Estado.RINDO:
			_virar_para_alvo()
			if _tempo_estado > 1.1:
				_mudar(Estado.AVANCANDO)
		Estado.AVANCANDO:
			_virar_para_alvo()
			_avancar(delta)
		Estado.FERIDO:
			if _tempo_estado > 0.5:
				if vida <= 0:
					_mudar(Estado.MORRENDO)
				else:
					_ir_para_canto()
					_mudar(Estado.RINDO)
		Estado.MORRENDO:
			if _tempo_estado > 3.8:
				_esconder()
				morreu.emit()
	if _acumulado >= QUADRO:
		_acumulado = 0.0
		_posar()


func _avancar(delta: float) -> void:
	if alvo == null:
		return
	_proximo_riso -= delta
	if _proximo_riso <= 0.0:
		_proximo_riso = _rng.randf_range(2.0, 3.5)
		_tocar_riso(_rng.randf_range(0.9, 1.15))
	var para := alvo.global_position - global_position
	para.y = 0.0
	var distancia := para.length()
	if distancia < DISTANCIA_AGARRAR:
		agarrou.emit()
		_ir_para_canto()
		_mudar(Estado.RINDO)
		return
	_proximo_tranco -= delta
	if _proximo_tranco <= 0.0:
		# Um tranco: pula um pedaço de uma vez, sem andar no meio.
		_proximo_tranco = _rng.randf_range(0.33, 0.52)
		var passo := minf(0.95, distancia - DISTANCIA_AGARRAR + 0.1)
		var lado := Vector3(-para.z, 0.0, para.x).normalized()
		global_position += para.normalized() * passo + lado * _rng.randf_range(-0.25, 0.25)
		_tranco = 1.0


func _ir_para_canto() -> void:
	if pontos.is_empty() or alvo == null:
		return
	# Escolhe um dos cantos mais longe do jogador (e não o mesmo de antes).
	var ordem: Array = []
	for i in pontos.size():
		if i != _ultimo_ponto:
			ordem.append([pontos[i].distance_to(alvo.global_position), i])
	ordem.sort_custom(func(a, b): return a[0] > b[0])
	var escolha: int = ordem[_rng.randi_range(0, mini(2, ordem.size() - 1))][1]
	_ultimo_ponto = escolha
	global_position = pontos[escolha]
	visible = true
	_virar_para_alvo()


func _virar_para_alvo() -> void:
	if alvo == null:
		return
	var p := alvo.global_position
	p.y = global_position.y
	if p.distance_to(global_position) > 0.1:
		look_at(p, Vector3.UP)


func _posar() -> void:
	var t := _tempo
	var rindo := estado in [Estado.RINDO, Estado.SENTADO]
	_tranco = maxf(0.0, _tranco - 0.34)
	# Longe, uma luz fraca mostra o rosto; perto, a lanterna já basta (senão
	# o rosto estoura de branco).
	var perto := alvo != null and alvo.global_position.distance_to(global_position) < 2.6
	_luz_rosto.light_energy = (0.1 if perto else 0.9) + _rng.randf_range(-0.05, 0.05)
	var tremor := Vector3(_rng.randf_range(-0.02, 0.02), _rng.randf_range(-0.01, 0.01), 0)
	_corpo.position = tremor
	_corpo.rotation = Vector3(-0.3 * _tranco, 0.0, 0.0)
	_corpo.scale = Vector3.ONE
	_tronco.rotation.x = -0.75 + (sin(t * 26.0) * 0.06 if rindo else 0.0) - _tranco * 0.2
	_tronco.position.y = 0.6 + (absf(sin(t * 13.0)) * 0.03 if rindo else 0.0)
	# Cabeça: olha para o jogador, inclinada, e se joga para trás quando ri.
	_cabeca.rotation = Vector3(
		0.95 + (0.35 + sin(t * 20.0) * 0.12 if rindo else 0.0) + _rng.randf_range(-0.07, 0.07),
		_rng.randf_range(-0.06, 0.06),
		0.32 * sin(t * 0.8) + _rng.randf_range(-0.08, 0.08))
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		_ombros[i].rotation = Vector3(1.2 + sin(t * 3.0 + i) * 0.08 + _tranco * 0.6, 0.0, 0.25 * lado)
		_cotovelos[i].rotation.x = 0.35 + _tranco * 0.4
	for item in _dedos:
		item[0].rotation.x = 0.6 + 0.4 * sin(t * 5.0 + item[1])
	for fio in _cabelos:
		fio.rotation.x = clampf(fio.rotation.x + _rng.randf_range(-0.05, 0.05), -0.25, 0.25)

	match estado:
		Estado.FERIDO:
			# Recebe o tiro: o corpo é jogado para trás e a cabeça tomba.
			_corpo.rotation.x = 0.55
			_corpo.position.z = 0.25
			_cabeca.rotation.x = 1.6
		Estado.MORRENDO:
			var k := _tempo_estado
			if k < 1.0:
				_corpo.rotation.x = lerpf(0.55, 1.5, k)
				_corpo.position = Vector3(0, -0.25 * k, 0.4 * k)
			elif k < 2.6:
				_corpo.rotation.x = 1.5 + _rng.randf_range(-0.15, 0.15)
				_corpo.position = Vector3(_rng.randf_range(-0.05, 0.05), -0.25, 0.4)
				_ombros[0].rotation.x = _rng.randf_range(-0.5, 2.5)
				_ombros[1].rotation.x = _rng.randf_range(-0.5, 2.5)
				_cabeca.rotation.y = _rng.randf_range(-1.2, 1.2)
			else:
				# Some em estática: achata e treme até desaparecer.
				var s := clampf(1.0 - (k - 2.6) / 1.2, 0.02, 1.0)
				_corpo.rotation.x = 1.5
				_corpo.position = Vector3(_rng.randf_range(-0.2, 0.2), -0.25, 0.4)
				_corpo.scale = Vector3(1.0 + (1.0 - s) * 2.0, s, 1.0)


# ---------------------------------------------------------------- montagem

func _montar() -> void:
	var m_pele := _mat(Color(0.56, 0.44, 0.37))
	var m_jeans := _mat(Color(0.2, 0.28, 0.42))
	var m_calca := _mat(Color(0.12, 0.15, 0.22))
	var m_camisa := _mat(Color(0.5, 0.46, 0.38))
	var m_bota := _mat(Color(0.1, 0.07, 0.05))
	var m_cabelo := _mat(Color(0.4, 0.39, 0.37))
	var m_preto := _mat(Color(0.03, 0.02, 0.02))
	var m_boca := _mat(Color(0.2, 0.02, 0.03))
	var m_dente := _mat(Color(0.84, 0.78, 0.55), 0.35)
	var m_olho := _mat(Color(0.95, 0.94, 0.9), 0.6)

	_corpo = _no(self, Vector3.ZERO)
	scale = Vector3.ONE * 1.12

	# Pernas agachadas: coxas para a frente, canelas para baixo.
	for lado in [-1.0, 1.0]:
		var quadril := _no(_corpo, Vector3(0.12 * lado, 0.6, 0.05))
		quadril.rotation = Vector3(1.35, 0.0, 0.18 * lado)
		_osso(quadril, 0.085, 0.46, m_calca)
		var joelho := _no(quadril, Vector3(0, -0.44, 0))
		joelho.rotation.x = -1.45
		_osso(joelho, 0.07, 0.5, m_calca)
		var pe := _caixa(joelho, Vector3(0, -0.5, -0.06), Vector3(0.12, 0.09, 0.26), m_bota)
		pe.rotation.x = 0.1
		_caixa(joelho, Vector3(0, -0.55, -0.06), Vector3(0.13, 0.025, 0.28), m_preto)
		_caixa(joelho, Vector3(0, -0.38, 0), Vector3(0.13, 0.14, 0.13), m_bota)
		# Rasgo no joelho da calça, mostrando a pele.
		_caixa(joelho, Vector3(0, -0.02, -0.07), Vector3(0.07, 0.05, 0.02), m_pele)

	# Tronco curvado sobre os joelhos, de jaqueta jeans aberta.
	_tronco = _no(_corpo, Vector3(0, 0.6, 0.05))
	var jaqueta := CylinderMesh.new()
	jaqueta.top_radius = 0.22
	jaqueta.bottom_radius = 0.19
	jaqueta.height = 0.6
	jaqueta.radial_segments = 8
	var no_jaqueta := _malha(_tronco, jaqueta, Vector3(0, 0.3, 0), m_jeans)
	no_jaqueta.scale = Vector3(1.0, 1.0, 0.75)
	_caixa(_tronco, Vector3(0, 0.3, -0.14), Vector3(0.14, 0.5, 0.02), m_camisa)
	var m_costura := _mat(Color(0.55, 0.45, 0.25))
	var m_mancha := _mat(Color(0.14, 0.05, 0.04))
	for lado in [-1.0, 1.0]:
		var gola := _caixa(_tronco, Vector3(0.09 * lado, 0.56, -0.12), Vector3(0.09, 0.14, 0.03), m_jeans)
		gola.rotation.z = 0.5 * lado
		# Bolsos de peito com aba e botão, e a costura da frente aberta.
		_caixa(_tronco, Vector3(0.12 * lado, 0.4, -0.15), Vector3(0.09, 0.1, 0.012), m_jeans)
		_caixa(_tronco, Vector3(0.12 * lado, 0.45, -0.155), Vector3(0.095, 0.03, 0.012), m_costura)
		_esfera(_tronco, Vector3(0.12 * lado, 0.44, -0.162), 0.008, m_costura)
		_caixa(_tronco, Vector3(0.075 * lado, 0.28, -0.152), Vector3(0.012, 0.5, 0.008), m_costura)
	# Cinto com fivela e manchas escuras na camisa.
	var cinto := CylinderMesh.new()
	cinto.top_radius = 0.19
	cinto.bottom_radius = 0.19
	cinto.height = 0.05
	cinto.radial_segments = 8
	_malha(_tronco, cinto, Vector3(0, 0.03, 0), m_bota).scale = Vector3(1.0, 1.0, 0.78)
	_caixa(_tronco, Vector3(0, 0.03, -0.15), Vector3(0.06, 0.045, 0.012), m_costura)
	_caixa(_tronco, Vector3(0.02, 0.22, -0.152), Vector3(0.06, 0.08, 0.008), m_mancha)
	_caixa(_tronco, Vector3(-0.03, 0.36, -0.152), Vector3(0.04, 0.05, 0.008), m_mancha)

	# Braços pendurados para a frente, com mãos em garra.
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var ombro := _no(_tronco, Vector3(0.25 * lado, 0.53, 0))
		_osso(ombro, 0.07, 0.34, m_jeans)
		var cotovelo := _no(ombro, Vector3(0, -0.31, 0))
		_osso(cotovelo, 0.06, 0.3, m_jeans)
		_caixa(cotovelo, Vector3(0, -0.32, 0), Vector3(0.08, 0.08, 0.05), m_pele)
		for k in 4:
			var dedo := _no(cotovelo, Vector3((k - 1.5) * 0.022, -0.35, -0.01))
			_osso(dedo, 0.012, 0.11, m_pele)
			_dedos.append([dedo, float(k)])
		_ombros.append(ombro)
		_cotovelos.append(cotovelo)

	# Cabeça: olhos arregalados, sobrancelhas erguidas e um sorriso de orelha a orelha.
	_cabeca = _no(_tronco, Vector3(0, 0.66, -0.02))
	var cranio := _esfera(_cabeca, Vector3(0, 0.08, 0), 0.13, m_pele)
	cranio.scale = Vector3(0.95, 1.12, 1.0)
	var topo := _esfera(_cabeca, Vector3(0, 0.13, 0.025), 0.138, m_cabelo)
	topo.scale = Vector3(1.0, 0.85, 1.0)
	# Queixo comprido com barba por fazer, maçãs do rosto, orelhas e rugas.
	var m_barba := _mat(Color(0.3, 0.27, 0.25))
	_esfera(_cabeca, Vector3(0, -0.01, -0.035), 0.09, m_barba).scale = Vector3(1.0, 0.8, 0.95)
	for lado in [-1.0, 1.0]:
		_esfera(_cabeca, Vector3(0.06 * lado, 0.05, -0.085), 0.035, m_pele).scale = Vector3(1.0, 0.8, 0.7)
		_esfera(_cabeca, Vector3(0.122 * lado, 0.08, 0.0), 0.03, m_pele).scale = Vector3(0.45, 1.1, 0.75)
		_caixa(_cabeca, Vector3(0.05 * lado, 0.085, -0.123), Vector3(0.03, 0.006, 0.006), m_preto)
	for k in 3:
		_caixa(_cabeca, Vector3(0, 0.18 + k * 0.018, -0.112 + k * 0.006), Vector3(0.08 - k * 0.012, 0.005, 0.006), m_boca)
	for lado in [-1.0, 1.0]:
		_esfera(_cabeca, Vector3(0.047 * lado, 0.11, -0.105), 0.03, m_olho)
		_esfera(_cabeca, Vector3(0.047 * lado, 0.11, -0.133), 0.011, m_preto)
		var sobrancelha := _caixa(_cabeca, Vector3(0.048 * lado, 0.155, -0.118), Vector3(0.055, 0.014, 0.02), m_preto)
		sobrancelha.rotation.z = -0.4 * lado
	_caixa(_cabeca, Vector3(0, 0.07, -0.13), Vector3(0.03, 0.05, 0.03), m_pele)
	_caixa(_cabeca, Vector3(0, 0.0, -0.117), Vector3(0.17, 0.065, 0.02), m_boca)
	for k in 10:
		var x := (k - 4.5) * 0.016
		_caixa(_cabeca, Vector3(x, 0.022, -0.126), Vector3(0.014, 0.022, 0.01), m_dente)
		_caixa(_cabeca, Vector3(x, -0.022, -0.126), Vector3(0.014, 0.02, 0.01), m_dente)
	for lado in [-1.0, 1.0]:
		var canto := _caixa(_cabeca, Vector3(0.09 * lado, 0.035, -0.105), Vector3(0.045, 0.016, 0.015), m_boca)
		canto.rotation.z = 0.6 * lado
	# Cabelo comprido, ralo e sujo: fios grossos pendurados em volta da cabeça.
	# O ângulo 0 é a nuca (+Z); a faixa de -2,2 a 2,2 deixa o rosto livre.
	for k in 26:
		var a := _rng.randf_range(-2.2, 2.2)
		var raio := 0.128
		var fio := _no(_cabeca, Vector3(sin(a) * raio, 0.15, cos(a) * raio))
		var comp := _rng.randf_range(0.3, 0.58)
		var cinza := _rng.randf_range(0.26, 0.42)
		_caixa(fio, Vector3(0, -comp / 2.0, 0), Vector3(0.03, comp, 0.012), _mat(Color(cinza, cinza * 0.98, cinza * 0.93)))
		fio.rotation = Vector3(0.0, a, _rng.randf_range(-0.15, 0.15))
		_cabelos.append(fio)
	# Mechas caindo dos lados do rosto, sem cobrir os olhos.
	for lado in [-1.0, 1.0]:
		for k in 2:
			var fio := _no(_cabeca, Vector3((0.1 + k * 0.022) * lado, 0.17, -0.07))
			_caixa(fio, Vector3(0, -0.17, 0), Vector3(0.024, 0.34, 0.01), m_cabelo)
			fio.rotation.z = 0.12 * lado
			_cabelos.append(fio)

	# Luz fraca no rosto, para o sorriso aparecer mesmo no escuro.
	_luz_rosto = OmniLight3D.new()
	_luz_rosto.position = Vector3(0, 1.1, -0.9)
	_luz_rosto.light_color = Color(1.0, 0.8, 0.6)
	_luz_rosto.omni_range = 2.4
	add_child(_luz_rosto)

	# Corpo invisível para os tiros (camada 2: o jogador não esbarra nele).
	_alvo_tiro = StaticBody3D.new()
	_alvo_tiro.collision_layer = 0
	_alvo_tiro.collision_mask = 0
	_forma_tiro = CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.42
	capsula.height = 1.35
	_forma_tiro.shape = capsula
	_forma_tiro.position = Vector3(0, 0.72, -0.12)
	_alvo_tiro.add_child(_forma_tiro)
	_corpo.add_child(_alvo_tiro)

	# Sangue escuro que espirra quando o tiro acerta.
	_sangue = CPUParticles3D.new()
	_sangue.top_level = true
	_sangue.emitting = false
	_sangue.one_shot = true
	_sangue.amount = 36
	_sangue.lifetime = 0.7
	_sangue.explosiveness = 1.0
	_sangue.spread = 70.0
	_sangue.direction = Vector3(0, 0.6, 1)
	_sangue.initial_velocity_min = 1.5
	_sangue.initial_velocity_max = 4.0
	_sangue.gravity = Vector3(0, -9.8, 0)
	_sangue.scale_amount_min = 0.6
	_sangue.scale_amount_max = 1.4
	var gota := BoxMesh.new()
	gota.size = Vector3(0.035, 0.035, 0.035)
	gota.material = _mat(Color(0.25, 0.0, 0.02), 0.2)
	_sangue.mesh = gota
	add_child(_sangue)

	_riso = AudioStreamPlayer3D.new()
	_riso.position = Vector3(0, 1.1, 0)
	_riso.unit_size = 4.0
	_riso.max_distance = 40.0
	_riso.volume_db = 2.0
	add_child(_riso)


func _mat(cor: Color, brilho := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.85
	m.rim_enabled = true
	m.rim = 0.2
	m.rim_tint = 0.6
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


func _osso(pai: Node3D, raio: float, comprimento: float, mat: Material) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = raio
	c.height = maxf(comprimento, raio * 2.0)
	c.radial_segments = 6
	c.rings = 2
	return _malha(pai, c, Vector3(0, -comprimento / 2.0, 0), mat)


func _caixa(pai: Node3D, pos: Vector3, tamanho: Vector3, mat: Material) -> MeshInstance3D:
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	return _malha(pai, caixa, pos, mat)


func _esfera(pai: Node3D, pos: Vector3, raio: float, mat: Material) -> MeshInstance3D:
	var e := SphereMesh.new()
	e.radius = raio
	e.height = raio * 2.0
	e.radial_segments = 10
	e.rings = 6
	return _malha(pai, e, pos, mat)
