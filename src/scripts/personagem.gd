extends Node3D
## Personagem de poucos polígonos montado só com primitivas (caixas, cilindros,
## cápsulas e esferas), com um esqueleto simples: quadril, joelhos, ombros,
## cotovelos e pescoço são nós que giram em volta da própria articulação.
## Respira devagar e vira a cabeça para o jogador quando ele chega perto.
## A frente do personagem é o eixo -Z, como no Godot.
##
## Opções de montar(): roupa, pele, cabelo, calca, sentado, dormindo, avental,
## coque, chapeu, distintivo, bigode, barba, fase.

var alvo_olhar: Node3D
var cabeca: Node3D
## Verdadeiro enquanto a fala dele está na caixa de diálogo: mexe a boca,
## balança a cabeça e gesticula.
var falando := false
var _tronco: Node3D
var _tempo := 0.0
var _fase := 0.0
var _dormindo := false
var _acao := ""
var _ombros: Array = []
var _cotovelos: Array = []
var _base_ombros: Array = []
var _base_cotovelos: Array = []
var _olhos: Array = []
var _boca: Node3D
var _proximo_piscar := 2.0
var _piscando := 0.0


func montar(cfg: Dictionary) -> void:
	var roupa: Color = cfg.get("roupa", Color(0.4, 0.4, 0.45))
	var pele: Color = cfg.get("pele", Color(0.78, 0.6, 0.48))
	var cabelo: Color = cfg.get("cabelo", Color(0.12, 0.09, 0.07))
	var calca: Color = cfg.get("calca", Color(0.14, 0.14, 0.18))
	var sentado: bool = cfg.get("sentado", false)
	_dormindo = cfg.get("dormindo", false)
	_fase = cfg.get("fase", 0.0)
	_acao = cfg.get("acao", "")
	_proximo_piscar = 1.0 + _fase

	var m_roupa := _mat(roupa, 0.95)
	var m_roupa_escura := _mat(roupa.darkened(0.35), 0.95)
	var m_pele := _mat(pele, 0.65)
	var m_cabelo := _mat(cabelo, 0.8)
	var m_calca := _mat(calca, 0.95)
	var m_sapato := _mat(Color(0.07, 0.05, 0.04), 0.4)
	var m_olho := _mat(Color(0.92, 0.9, 0.86), 0.3)
	var m_iris := _mat(Color(0.12, 0.08, 0.05), 0.2)
	var m_boca := _mat(pele.darkened(0.45).lerp(Color(0.5, 0.15, 0.15), 0.3), 0.6)
	var m_cinto := _mat(Color(0.1, 0.07, 0.05), 0.5)

	var quadril := 0.62 if sentado else 0.92

	# Pernas: coxa e canela em cápsulas, joelho articulado e sapato.
	_esfera(self, Vector3(0, quadril - 0.02, 0.0), 0.16, m_calca).scale = Vector3(1.05, 0.62, 0.75)
	for lado in [-1.0, 1.0]:
		var coxa := _no(self, Vector3(0.09 * lado, quadril - 0.04, 0.0))
		_malha(coxa, _capsula(0.078, 0.46), Vector3(0, -0.21, 0), m_calca)
		var joelho := _no(coxa, Vector3(0, -0.43, 0))
		_malha(joelho, _capsula(0.062, 0.44), Vector3(0, -0.2, 0), m_calca)
		var tornozelo := _no(joelho, Vector3(0, -0.42, 0))
		_caixa(tornozelo, Vector3(0, -0.035, -0.05), Vector3(0.095, 0.07, 0.25), m_sapato)
		_esfera(tornozelo, Vector3(0, -0.04, -0.16), 0.05, m_sapato).scale = Vector3(1.0, 0.7, 1.0)
		if sentado:
			coxa.rotation.x = 1.5
			joelho.rotation.x = -1.5

	# Tronco: barriga, peito arredondado e ombros; é um nó próprio para poder
	# inclinar e respirar.
	_tronco = _no(self, Vector3(0, quadril, 0))
	var barriga := CylinderMesh.new()
	barriga.top_radius = 0.165
	barriga.bottom_radius = 0.16
	barriga.height = 0.3
	barriga.radial_segments = 10
	barriga.rings = 1
	_malha(_tronco, barriga, Vector3(0, 0.15, 0), m_roupa).scale = Vector3(1.0, 1.0, 0.72)
	var peito := CylinderMesh.new()
	peito.top_radius = 0.2
	peito.bottom_radius = 0.165
	peito.height = 0.26
	peito.radial_segments = 10
	peito.rings = 1
	_malha(_tronco, peito, Vector3(0, 0.42, 0), m_roupa).scale = Vector3(1.0, 1.0, 0.68)
	_esfera(_tronco, Vector3(0, 0.55, 0), 0.2, m_roupa).scale = Vector3(1.0, 0.35, 0.68)
	for lado in [-1.0, 1.0]:
		_esfera(_tronco, Vector3(0.2 * lado, 0.52, 0), 0.075, m_roupa)
	# Cinto (só sem avental) e botões da camisa.
	if not cfg.get("avental", false):
		var cinto := CylinderMesh.new()
		cinto.top_radius = 0.165
		cinto.bottom_radius = 0.165
		cinto.height = 0.045
		cinto.radial_segments = 10
		_malha(_tronco, cinto, Vector3(0, 0.02, 0), m_cinto).scale = Vector3(1.02, 1.0, 0.75)
		_caixa(_tronco, Vector3(0, 0.02, -0.125), Vector3(0.05, 0.04, 0.012), _mat(Color(0.6, 0.55, 0.4), 0.3, 0.7))
		for k in 4:
			_esfera(_tronco, Vector3(0, 0.12 + k * 0.12, -0.12 - k * 0.006), 0.011, m_roupa_escura)
	# Gola da camisa em V.
	for lado in [-1.0, 1.0]:
		var gola := _caixa(_tronco, Vector3(0.045 * lado, 0.58, -0.1), Vector3(0.07, 0.1, 0.02), m_roupa_escura)
		gola.rotation = Vector3(0.25, 0.0, 0.55 * lado)
	if cfg.get("avental", false):
		var m_avental := _mat(Color(0.86, 0.84, 0.79), 0.9)
		_caixa(_tronco, Vector3(0, 0.1, -0.128), Vector3(0.3, 0.4, 0.015), m_avental)
		_caixa(_tronco, Vector3(0, 0.38, -0.13), Vector3(0.2, 0.2, 0.015), m_avental)
		_caixa(_tronco, Vector3(0, 0.12, -0.137), Vector3(0.16, 0.1, 0.01), _mat(Color(0.75, 0.73, 0.68), 0.9))
		for lado in [-1.0, 1.0]:
			var alca := _caixa(_tronco, Vector3(0.075 * lado, 0.53, -0.09), Vector3(0.025, 0.14, 0.012), m_avental)
			alca.rotation = Vector3(0.5, 0.0, 0.3 * lado)
	if cfg.get("distintivo", false):
		var m_ouro := _mat(Color(0.9, 0.75, 0.3), 0.3, 0.8)
		m_ouro.emission_enabled = true
		m_ouro.emission = Color(0.35, 0.25, 0.08)
		for r in [0.0, PI / 3.0, -PI / 3.0]:
			var ponta := _caixa(_tronco, Vector3(-0.1, 0.44, -0.135), Vector3(0.018, 0.075, 0.012), m_ouro)
			ponta.rotation.z = r
		# Paletó: lapelas escuras dos dois lados.
		for lado in [-1.0, 1.0]:
			var lapela := _caixa(_tronco, Vector3(0.08 * lado, 0.44, -0.128), Vector3(0.05, 0.24, 0.012), m_roupa_escura)
			lapela.rotation.z = 0.35 * lado

	# Braços com ombro e cotovelo: cada articulação gira em volta da própria
	# ponta. Girar em +X leva a mão para a frente (o -Z do personagem).
	for lado in [-1.0, 1.0]:
		var ombro := _no(_tronco, Vector3(0.22 * lado, 0.52, 0.0))
		var cotovelo := _no(ombro, Vector3(0, -0.29, 0))
		var pulso := _no(cotovelo, Vector3(0, -0.27, 0))
		_malha(ombro, _capsula(0.057, 0.33), Vector3(0, -0.14, 0), m_roupa)
		_malha(cotovelo, _capsula(0.05, 0.3), Vector3(0, -0.13, 0), m_roupa)
		_malha(cotovelo, _cilindro_malha(0.052, 0.052, 0.04), Vector3(0, -0.245, 0), m_roupa_escura)
		var mao := _caixa(pulso, Vector3(0, -0.045, 0), Vector3(0.065, 0.085, 0.03), m_pele)
		mao.name = "Mao"
		_caixa(pulso, Vector3(0, -0.105, -0.008), Vector3(0.06, 0.05, 0.026), m_pele).rotation.x = 0.35
		_caixa(pulso, Vector3(-0.035 * lado, -0.04, -0.012), Vector3(0.02, 0.06, 0.02), m_pele).rotation.z = 0.4 * lado
		if _dormindo:
			# Braços cruzados em cima da mesa, servindo de travesseiro.
			ombro.rotation.x = 2.75
			cotovelo.rotation.z = -1.5 * lado
		elif sentado:
			# Cotovelos junto do corpo e antebraços apoiados no balcão.
			ombro.rotation = Vector3(0.5, 0.0, 0.06 * lado)
			cotovelo.rotation.x = 1.05
		else:
			ombro.rotation.z = 0.1 * lado
			cotovelo.rotation.x = 0.18
		# Objeto na mão direita: o pano da Dona Marta ou a xícara do delegado.
		if lado > 0.0 and _acao == "limpar":
			_caixa(pulso, Vector3(0, -0.11, -0.02), Vector3(0.12, 0.025, 0.1), _mat(Color(0.85, 0.85, 0.8), 0.95))
		elif lado > 0.0 and _acao == "cafe":
			_malha(pulso, _cilindro_malha(0.035, 0.03, 0.07), Vector3(0, -0.09, -0.04), _mat(Color(0.88, 0.86, 0.82), 0.4))
		_ombros.append(ombro)
		_cotovelos.append(cotovelo)
		_base_ombros.append(ombro.rotation)
		_base_cotovelos.append(cotovelo.rotation)

	_malha(_tronco, _cilindro_malha(0.048, 0.055, 0.12), Vector3(0, 0.65, 0), m_pele)

	# Cabeça: crânio, queixo, nariz, orelhas, olhos com íris, sobrancelhas e boca.
	cabeca = _no(_tronco, Vector3(0, 0.69, 0))
	_esfera(cabeca, Vector3(0, 0.12, 0), 0.115, m_pele).scale = Vector3(0.92, 1.05, 1.0)
	_esfera(cabeca, Vector3(0, 0.045, -0.03), 0.078, m_pele).scale = Vector3(1.0, 0.8, 0.95)
	var nariz := _caixa(cabeca, Vector3(0, 0.1, -0.113), Vector3(0.026, 0.048, 0.03), m_pele)
	nariz.rotation.x = -0.3
	for lado in [-1.0, 1.0]:
		_esfera(cabeca, Vector3(0.107 * lado, 0.11, 0.005), 0.026, m_pele).scale = Vector3(0.45, 1.0, 0.75)
		# O olho é um nó (globo e íris juntos) para poder piscar achatando em Y.
		var olho := _no(cabeca, Vector3(0.041 * lado, 0.13, -0.096))
		_esfera(olho, Vector3.ZERO, 0.017, m_olho).scale = Vector3(1.15, 0.75, 0.6)
		_esfera(olho, Vector3(0, 0, -0.01), 0.009, m_iris)
		_olhos.append(olho)
		var sobrancelha := _caixa(cabeca, Vector3(0.043 * lado, 0.157, -0.104), Vector3(0.042, 0.011, 0.012), m_cabelo)
		sobrancelha.rotation.z = -0.12 * lado
	_boca = _no(cabeca, Vector3(0, 0.052, -0.103))
	_caixa(_boca, Vector3.ZERO, Vector3(0.046, 0.01, 0.012), m_boca)
	if cfg.get("bigode", false):
		_caixa(cabeca, Vector3(0, 0.072, -0.11), Vector3(0.07, 0.018, 0.014), m_cabelo)
	if cfg.get("barba", false):
		_esfera(cabeca, Vector3(0, 0.035, -0.035), 0.083, m_cabelo).scale = Vector3(1.02, 0.7, 0.95)
		_caixa(cabeca, Vector3(0, 0.052, -0.114), Vector3(0.04, 0.01, 0.01), m_boca)
	# Cabelo: uma calota que cobre o alto, a nuca e os lados.
	_esfera(cabeca, Vector3(0, 0.155, 0.012), 0.123, m_cabelo).scale = Vector3(0.98, 0.78, 1.02)
	_esfera(cabeca, Vector3(0, 0.1, 0.045), 0.105, m_cabelo).scale = Vector3(0.95, 0.85, 0.75)
	if cfg.get("coque", false):
		_esfera(cabeca, Vector3(0, 0.21, 0.09), 0.065, m_cabelo)
		for lado in [-1.0, 1.0]:
			_esfera(cabeca, Vector3(0.085 * lado, 0.12, -0.02), 0.05, m_cabelo).scale = Vector3(0.6, 1.2, 0.9)
	if cfg.get("chapeu", false):
		var m_chapeu := _mat(Color(0.25, 0.18, 0.11), 0.85)
		_malha(cabeca, _cilindro_malha(0.2, 0.21, 0.016), Vector3(0, 0.215, 0.0), m_chapeu)
		_malha(cabeca, _cilindro_malha(0.1, 0.125, 0.13), Vector3(0, 0.285, 0.0), m_chapeu)
		_malha(cabeca, _cilindro_malha(0.127, 0.127, 0.03), Vector3(0, 0.24, 0.0), _mat(Color(0.08, 0.06, 0.05), 0.8))

	if _dormindo:
		# Debruçado sobre a mesa: o tronco gira em torno do eixo X.
		_tronco.rotation.x = -1.05
		cabeca.rotation.x = 0.5


func _process(delta: float) -> void:
	if _tronco == null:
		return
	_tempo += delta
	var t := _tempo + _fase
	var k := minf(delta * 6.0, 1.0)
	if _dormindo:
		# Respiração funda de quem dorme, e um tremor de vez em quando.
		_tronco.scale.y = 1.0 + sin(t * 0.9) * 0.03
		cabeca.rotation.z = sin(t * 0.45) * 0.04 + (0.06 * sin(t * 30.0) if fmod(t, 9.0) < 0.4 else 0.0)
		return
	_tronco.scale.y = 1.0 + sin(t * 1.6) * 0.015

	# Piscar: os olhos achatam por um instante a cada poucos segundos.
	_proximo_piscar -= delta
	if _proximo_piscar <= 0.0:
		_proximo_piscar = 2.2 + fmod(t * 3.7, 3.0)
		_piscando = 0.13
	_piscando -= delta
	for olho in _olhos:
		olho.scale.y = 0.12 if _piscando > 0.0 else 1.0

	# Boca e cabeça: enquanto fala, a boca abre e fecha e a cabeça acompanha.
	_boca.scale.y = (1.0 + 3.0 * absf(sin(t * 11.0)) * absf(sin(t * 2.3))) if falando else 1.0
	var aceno := sin(t * 4.5) * 0.06 if falando else 0.0
	cabeca.rotation.x = lerpf(cabeca.rotation.x, aceno, k)

	# Braço direito: gesticula ao falar; fora disso, a ação de cada um.
	var ombro_d: Node3D = _ombros[1]
	var cotovelo_d: Node3D = _cotovelos[1]
	var alvo_ombro: Vector3 = _base_ombros[1]
	var alvo_cotovelo: Vector3 = _base_cotovelos[1]
	if falando:
		alvo_ombro += Vector3(0.35 + 0.15 * sin(t * 3.0), 0.0, 0.1)
		alvo_cotovelo += Vector3(0.5 + 0.3 * sin(t * 4.3), 0.0, 0.0)
	elif _acao == "limpar":
		# Esfrega o balcão com o pano, em círculos.
		alvo_ombro = Vector3(0.85 + 0.1 * sin(t * 2.2), 0.0, 0.16 + 0.12 * cos(t * 2.2))
		alvo_cotovelo = Vector3(0.45, 0.0, 0.0)
	elif _acao == "cafe":
		# A cada 8 segundos, leva a xícara até a boca e toma um gole.
		var ciclo := fmod(t, 8.0)
		if ciclo > 5.5 and ciclo < 7.3:
			alvo_ombro = Vector3(0.35, 0.0, 0.3)
			alvo_cotovelo = Vector3(2.3, 0.0, 0.0)
	ombro_d.rotation = ombro_d.rotation.lerp(alvo_ombro, k)
	cotovelo_d.rotation = cotovelo_d.rotation.lerp(alvo_cotovelo, k)

	if alvo_olhar == null:
		return
	# A cabeça gira (em Y) na direção do jogador, com limite.
	var desejado := 0.0
	var local := to_local(alvo_olhar.global_position)
	if local.length() < 5.0:
		desejado = clampf(atan2(-local.x, -local.z), -1.1, 1.1)
	cabeca.rotation.y = lerp_angle(cabeca.rotation.y, desejado, minf(delta * 3.0, 1.0))


## Material com luz por pixel e uma borda clara (rim), para o personagem se
## destacar do fundo escuro.
func _mat(cor: Color, rugosidade := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	m.metallic = metal
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	return m


func _no(pai: Node3D, pos: Vector3) -> Node3D:
	var no := Node3D.new()
	no.position = pos
	pai.add_child(no)
	return no


func _capsula(raio: float, altura: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = raio
	c.height = maxf(altura, raio * 2.0)
	c.radial_segments = 8
	c.rings = 3
	return c


func _cilindro_malha(r_topo: float, r_base: float, altura: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_topo
	c.bottom_radius = r_base
	c.height = altura
	c.radial_segments = 10
	c.rings = 1
	return c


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


func _esfera(pai: Node3D, pos: Vector3, raio: float, mat: Material) -> MeshInstance3D:
	var e := SphereMesh.new()
	e.radius = raio
	e.height = raio * 2.0
	e.radial_segments = 12
	e.rings = 7
	return _malha(pai, e, pos, mat)
