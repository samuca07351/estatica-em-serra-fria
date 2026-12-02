extends Node3D
## Elias, "o homem que ri": o antigo dono da cabana, sumido desde 1987.
## Homem agachado de cabelo grisalho comprido e sujo, jaqueta jeans, olhos
## arregalados e um sorriso largo demais. Cai com seis tiros.
##
## O corpo é um esqueleto de nós (quadril, coxas, joelhos, tornozelos,
## tronco, peito, pescoço, cabeça, mandíbula, ombros, cotovelos, pulsos e
## duas falanges por dedo). Cada estado define uma pose-alvo e as juntas
## giram até ela com suavização exponencial; de vez em quando o corpo
## "congela" e dá um tranco, como um sinal que falha.
##
## Animações: agachado balançando na poltrona, risada (cabeça para trás e
## mandíbula abrindo no ritmo do "ha-ha"), engatinhar em arrancadas com as
## mãos alternando no chão, parar para encarar, bote com os braços abertos,
## encolher com o tiro e cair se debatendo até virar estática.

signal agarrou
signal morreu

const VIDA_TOTAL := 6
const DISTANCIA_AGARRAR := 1.4
const DISTANCIA_BOTE := 2.3
const VELOCIDADE := 2.7
const SUAVIDADE := 13.0

enum Estado { OCULTO, SENTADO, RINDO, AVANCANDO, FERIDO, MORRENDO, MORTO }

var alvo: Node3D
var pontos: Array = []
var vida := VIDA_TOTAL
var estado := Estado.OCULTO
## Verdadeiro enquanto a fala dele está na caixa de diálogo: a mandíbula
## acompanha as sílabas.
var falando := false

var _rng := RandomNumberGenerator.new()
var _tempo := 0.0
var _tempo_estado := 0.0
var _ultimo_ponto := -1
var _proximo_riso := 0.0
var _correndo := 0.0
var _parado := 0.0
var _lado_arrancada := 1.0
var _fase := 0.0
var _congelado := 0.0
var _proximo_tique := 1.5
var _tique := Vector3.ZERO
var _pose_teste := ""
var _pos_anterior := Vector3.ZERO
var _balanco_cabelo := Vector3.ZERO
var _abertura := 0.0
var _curva_dedos := 0.5
var _espalmar := 0.0

var _j := {}
var _dedos: Array = []
var _cabelos: Array = []
var _pupilas: Array = []
var _sobrancelhas: Array = []
var _corpo: Node3D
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


## Aparece parado num ponto, rindo (usado nas fotos de teste).
func aparecer(pos: Vector3) -> void:
	global_position = pos
	_pos_anterior = pos
	visible = true
	_mudar(Estado.RINDO)
	_tempo_estado = -1000.0


## Para as fotos de teste: prende o corpo numa pose ("engatinhar", "bote"...).
func testar_pose(nome: String) -> void:
	_pose_teste = nome


## Ri no escuro, sem aparecer (o som sai de onde ele vai surgir).
func rir_no_escuro(pos: Vector3) -> void:
	global_position = pos
	_tocar_riso(0.85)


## Fica agachado em cima da poltrona, rindo baixinho, esperando o jogador.
func sentar(pos: Vector3) -> void:
	global_position = pos
	_pos_anterior = pos
	visible = true
	_virar_para_alvo(1.0)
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
			_correndo = _rng.randf_range(0.45, 0.75)
			_parado = 0.0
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


# ---------------------------------------------------------------- estados

func _process(delta: float) -> void:
	_tempo += delta
	_tempo_estado += delta
	if not visible:
		return
	match estado:
		Estado.SENTADO:
			_virar_para_alvo(delta * 6.0)
		Estado.RINDO:
			_virar_para_alvo(delta * 8.0)
			if _tempo_estado > 1.1:
				_mudar(Estado.AVANCANDO)
		Estado.AVANCANDO:
			_virar_para_alvo(delta * 10.0)
			_avancar(delta)
		Estado.FERIDO:
			if _tempo_estado > 0.55:
				if vida <= 0:
					_mudar(Estado.MORRENDO)
				else:
					_ir_para_canto()
					_mudar(Estado.RINDO)
		Estado.MORRENDO:
			if _tempo_estado > 3.8:
				_esconder()
				morreu.emit()
				return
	_animar(delta)
	_pos_anterior = global_position


## Engatinha em arrancadas: corre um pedaço em zigue-zague, para, encara,
## e corre de novo. Perto do jogador, dá o bote.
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
	if _correndo > 0.0:
		_correndo -= delta
		var direcao := para.normalized().rotated(Vector3.UP, 0.35 * _lado_arrancada)
		var passo := minf(VELOCIDADE * delta, distancia - DISTANCIA_AGARRAR + 0.05)
		global_position += direcao * passo
		_fase += delta * 12.0
		if _correndo <= 0.0:
			_parado = _rng.randf_range(0.25, 0.55) if distancia > DISTANCIA_BOTE else 0.12
	else:
		_parado -= delta
		if _parado <= 0.0:
			_correndo = _rng.randf_range(0.45, 0.8)
			_lado_arrancada = -_lado_arrancada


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
	_pos_anterior = global_position
	visible = true
	_virar_para_alvo(1.0)


func _virar_para_alvo(peso: float) -> void:
	if alvo == null:
		return
	var para := alvo.global_position - global_position
	para.y = 0.0
	if para.length() < 0.1:
		return
	var yaw := atan2(-para.x, -para.z)
	rotation.y = lerp_angle(rotation.y, yaw, clampf(peso, 0.0, 1.0))


# ------------------------------------------------------------- animação

func _animar(delta: float) -> void:
	var t := _tempo
	# Tique: de vez em quando o corpo congela um instante e a cabeça dá um tranco.
	_proximo_tique -= delta
	if _proximo_tique <= 0.0 and estado in [Estado.SENTADO, Estado.AVANCANDO, Estado.RINDO]:
		_proximo_tique = _rng.randf_range(1.4, 3.2)
		_congelado = _rng.randf_range(0.1, 0.22)
		_tique = Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.7, 0.7))
	_tique = _tique.lerp(Vector3.ZERO, minf(delta * 2.0, 1.0))
	if _congelado > 0.0:
		_congelado -= delta
		return

	var pose := _pose_alvo(t)
	var k := 1.0 - exp(-SUAVIDADE * delta)
	if estado == Estado.FERIDO or estado == Estado.MORRENDO:
		k = 1.0 - exp(-30.0 * delta)
	for nome in pose:
		if _j.has(nome):
			var no: Node3D = _j[nome]
			no.rotation = no.rotation.lerp(pose[nome], k)
	# Os pés ficam sempre retos no chão, qualquer que seja a dobra da perna.
	for lado in ["e", "d"]:
		var coxa: Node3D = _j["coxa_" + lado]
		var joelho: Node3D = _j["joelho_" + lado]
		_j["tornozelo_" + lado].rotation.x = -(coxa.rotation.x + joelho.rotation.x + _j["quadril"].rotation.x)

	# Mandíbula, dedos e sobrancelhas.
	_j["mandibula"].rotation.x = lerpf(_j["mandibula"].rotation.x, -_abertura, k)
	for item in _dedos:
		var curva := clampf(_curva_dedos + sin(t * 9.0 + item[3] * 1.3) * (0.25 if estado == Estado.SENTADO else 0.08), 0.0, 1.0)
		var base: Node3D = item[0]
		var ponta: Node3D = item[1]
		base.rotation.x = lerpf(base.rotation.x, 0.15 + curva * 0.9, k)
		ponta.rotation.x = lerpf(ponta.rotation.x, 0.2 + curva * 1.1, k)
		base.rotation.z = lerpf(base.rotation.z, (item[3] - 1.5) * 0.12 * item[2] * (1.0 + _espalmar * 2.0), k)
	for i in _sobrancelhas.size():
		var s: Node3D = _sobrancelhas[i]
		s.position.y = 0.155 + (0.012 if i == 0 else 0.0) + absf(sin(t * 3.1 + i)) * 0.006

	# Olhos: as pupilas seguem o jogador, com pequenos saltos.
	if alvo:
		var local: Vector3 = _j["cabeca"].to_local(alvo.global_position + Vector3(0, 1.6, 0))
		var olhar := Vector2(clampf(local.x * 0.03, -0.009, 0.009), clampf((local.y - 0.11) * 0.02, -0.008, 0.008))
		for item in _pupilas:
			var no_pupila: Node3D = item[0]
			var base_p: Vector3 = item[1]
			no_pupila.position = base_p + Vector3(olhar.x, olhar.y, 0)

	# Cabelo: as mechas balançam com o movimento do corpo e um pouco sozinhas.
	var velocidade := (global_position - _pos_anterior) / maxf(delta, 0.001)
	var local_vel := global_transform.basis.inverse() * velocidade
	_balanco_cabelo = _balanco_cabelo.lerp(Vector3(-local_vel.z * 0.12, 0, local_vel.x * 0.12), minf(delta * 5.0, 1.0))
	for item in _cabelos:
		var raiz: Node3D = item[0]
		var meio: Node3D = item[1]
		var f: float = item[2]
		raiz.rotation.x = item[3] + _balanco_cabelo.x + sin(t * 1.7 + f) * 0.05
		raiz.rotation.z = item[4] + _balanco_cabelo.z + sin(t * 1.3 + f * 2.0) * 0.05
		meio.rotation.x = _balanco_cabelo.x * 0.8 + sin(t * 2.3 + f) * 0.08

	_luz_rosto.light_energy = (0.1 if _perto() else 0.9) + _rng.randf_range(-0.05, 0.05)
	_animar_corpo(delta)


## Pose-alvo de cada junta (rotação em radianos) para o estado atual.
func _pose_alvo(t: float) -> Dictionary:
	var nome := _pose_teste
	if nome == "":
		match estado:
			Estado.SENTADO:
				nome = "sentado"
			Estado.RINDO:
				nome = "rir"
			Estado.AVANCANDO:
				if alvo and alvo.global_position.distance_to(global_position) < DISTANCIA_BOTE:
					nome = "bote"
				elif _correndo > 0.0:
					nome = "engatinhar"
				else:
					nome = "encarar"
			Estado.FERIDO:
				nome = "ferido"
			Estado.MORRENDO:
				nome = "morrer"
			_:
				nome = "agachado"
	var p := _pose_agachado(t)
	_abertura = 0.04
	_curva_dedos = 0.55
	_espalmar = 0.0
	match nome:
		"sentado":
			# Balança para a frente e para trás, rindo baixinho de tempos em tempos.
			var risinho := absf(sin(t * 10.0)) if fmod(t, 4.0) < 1.2 else 0.0
			p["tronco"].x += sin(t * 2.4) * 0.12
			p["peito"].x += risinho * 0.06
			p["cabeca"] += Vector3(-0.1 + risinho * 0.15, 0, 0.45 * sin(t * 0.6))
			_abertura = 0.05 + risinho * 0.12
		"rir":
			var ha := absf(sin(t * 14.0))
			p["tronco"] = Vector3(-0.3, 0, 0)
			p["peito"] = Vector3(-0.05 + sin(t * 22.0) * 0.05, 0, 0)
			p["pescoco"] = Vector3(0.3, 0, 0)
			p["cabeca"] = Vector3(0.45 + ha * 0.12, 0, 0.2 * sin(t * 3.0))
			p["ombro_e"] = Vector3(0.6, 0, -0.65)
			p["ombro_d"] = Vector3(0.6, 0, 0.65)
			p["cotovelo_e"] = Vector3(0.9, 0, 0)
			p["cotovelo_d"] = Vector3(0.9, 0, 0)
			_abertura = 0.2 + ha * 0.22
			_espalmar = 0.6
			_curva_dedos = 0.2
		"engatinhar":
			# Quatro apoios: os braços alternam (seno) e as pernas vão no contrário.
			var s := sin(_fase)
			var c := sin(_fase + PI)
			p["quadril"] = Vector3(0.0, 0, 0)
			p["tronco"] = Vector3(-1.0, 0, 0)
			p["peito"] = Vector3(-0.3, 0, 0)
			p["pescoco"] = Vector3(0.95, 0, 0)
			p["cabeca"] = Vector3(0.6, 0, 0.25 * sin(_fase * 0.5))
			p["ombro_e"] = Vector3(1.55 + 0.55 * s, 0, -0.2)
			p["ombro_d"] = Vector3(1.55 + 0.55 * c, 0, 0.2)
			p["cotovelo_e"] = Vector3(0.25 - 0.25 * s, 0, 0)
			p["cotovelo_d"] = Vector3(0.25 - 0.25 * c, 0, 0)
			p["pulso_e"] = Vector3(-0.6, 0, 0)
			p["pulso_d"] = Vector3(-0.6, 0, 0)
			p["coxa_e"] = Vector3(1.2 + 0.35 * c, 0, -0.25)
			p["coxa_d"] = Vector3(1.2 + 0.35 * s, 0, 0.25)
			p["joelho_e"] = Vector3(-1.55 + 0.25 * s, 0, 0)
			p["joelho_d"] = Vector3(-1.55 + 0.25 * c, 0, 0)
			_abertura = 0.12
			_curva_dedos = 0.25
		"encarar":
			# Parado, meio erguido, cabeça inclinada como a de um bicho curioso.
			p["tronco"] = Vector3(-0.6, 0, 0)
			p["cabeca"] = Vector3(0.6, 0, 0.6 * sin(t * 1.2))
			_abertura = 0.08
			_curva_dedos = 0.8
		"bote":
			p["tronco"] = Vector3(-0.55, 0, 0)
			p["peito"] = Vector3(-0.1, 0, 0)
			p["pescoco"] = Vector3(0.35, 0, 0)
			p["cabeca"] = Vector3(0.25, 0, 0.15 * sin(t * 30.0))
			p["ombro_e"] = Vector3(2.1, 0, -0.55)
			p["ombro_d"] = Vector3(2.1, 0, 0.55)
			p["cotovelo_e"] = Vector3(0.15, 0, 0)
			p["cotovelo_d"] = Vector3(0.15, 0, 0)
			_abertura = 0.42
			_espalmar = 1.0
			_curva_dedos = 0.1
		"ferido":
			p["tronco"] = Vector3(0.3, 0, 0)
			p["peito"] = Vector3(0.25, 0, 0)
			p["pescoco"] = Vector3(-0.3, 0, 0)
			p["cabeca"] = Vector3(1.3, 0.4, 0.3)
			p["ombro_e"] = Vector3(0.2, 0, -1.3)
			p["ombro_d"] = Vector3(0.4, 0, 1.1)
			p["cotovelo_e"] = Vector3(1.4, 0, 0)
			p["cotovelo_d"] = Vector3(1.0, 0, 0)
			_abertura = 0.45
			_espalmar = 1.0
			_curva_dedos = 0.0
		"morrer":
			var k := _tempo_estado
			if k > 1.0 and k < 2.6:
				# Convulsões: alvos novos e aleatórios a cada instante.
				for junta in ["ombro_e", "ombro_d", "cotovelo_e", "cotovelo_d", "cabeca", "coxa_e", "coxa_d"]:
					p[junta] = Vector3(_rng.randf_range(-0.6, 2.2), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-1.2, 1.2))
			else:
				p["ombro_e"] = Vector3(0.0, 0, -1.4)
				p["ombro_d"] = Vector3(0.0, 0, 1.4)
				p["cabeca"] = Vector3(1.2, 0, 0.5)
			p["tronco"] = Vector3(0.2, 0, 0)
			_abertura = 0.5
	if falando:
		_abertura = 0.1 + 0.28 * absf(sin(t * 11.0)) * absf(sin(t * 2.7 + 1.0))
		p["cabeca"] += Vector3(sin(t * 5.0) * 0.08, 0, 0)
	p["cabeca"] += _tique
	return p


func _pose_agachado(t: float) -> Dictionary:
	return {
		"quadril": Vector3.ZERO,
		"coxa_e": Vector3(1.35, 0, -0.2), "coxa_d": Vector3(1.35, 0, 0.2),
		"joelho_e": Vector3(-1.45, 0, 0), "joelho_d": Vector3(-1.45, 0, 0),
		"tronco": Vector3(-0.45 + sin(t * 1.6) * 0.03, 0, 0),
		"peito": Vector3(-0.3 + sin(t * 1.6 + 0.5) * 0.02, 0, 0),
		"pescoco": Vector3(0.4, 0, 0),
		"cabeca": Vector3(0.55, sin(t * 0.7) * 0.15, 0.3 * sin(t * 0.5)),
		"ombro_e": Vector3(1.2, 0, -0.25), "ombro_d": Vector3(1.2, 0, 0.25),
		"cotovelo_e": Vector3(0.4, 0, 0), "cotovelo_d": Vector3(0.4, 0, 0),
		"pulso_e": Vector3(0.3, 0, 0), "pulso_d": Vector3(0.3, 0, 0),
	}


## Movimento do corpo inteiro: pulinho ao engatinhar, empurrão do tiro,
## queda e o achatamento final em estática.
func _animar_corpo(delta: float) -> void:
	var k := 1.0 - exp(-12.0 * delta)
	var alvo_pos := Vector3.ZERO
	var alvo_rot := Vector3.ZERO
	var alvo_escala := Vector3.ONE
	match estado:
		Estado.AVANCANDO:
			if _correndo > 0.0:
				alvo_pos = Vector3(0, -0.12 + absf(sin(_fase)) * 0.05, 0)
		Estado.FERIDO:
			alvo_pos = Vector3(0, 0, 0.3)
			alvo_rot = Vector3(0.4, 0, 0)
		Estado.MORRENDO:
			var m := _tempo_estado
			alvo_rot = Vector3(lerpf(0.4, 1.5, clampf(m, 0.0, 1.0)), 0, 0)
			alvo_pos = Vector3(0, -0.25 * clampf(m, 0.0, 1.0), 0.4 * clampf(m, 0.0, 1.0))
			if m > 2.6:
				var s := clampf(1.0 - (m - 2.6) / 1.2, 0.02, 1.0)
				alvo_escala = Vector3(1.0 + (1.0 - s) * 2.0, s, 1.0)
				alvo_pos.x = _rng.randf_range(-0.2, 0.2)
				k = 1.0
	_corpo.position = _corpo.position.lerp(alvo_pos, k)
	_corpo.rotation = _corpo.rotation.lerp(alvo_rot, k)
	_corpo.scale = _corpo.scale.lerp(alvo_escala, k)


func _perto() -> bool:
	return alvo != null and alvo.global_position.distance_to(global_position) < 2.6


# ---------------------------------------------------------------- montagem

func _montar() -> void:
	var m_pele := _mat(Color(0.56, 0.44, 0.37))
	var m_pele_escura := _mat(Color(0.36, 0.25, 0.21))
	var m_jeans := _mat(Color(0.2, 0.28, 0.42))
	var m_jeans_claro := _mat(Color(0.32, 0.4, 0.55))
	var m_calca := _mat(Color(0.12, 0.15, 0.22))
	var m_camisa := _mat(Color(0.38, 0.34, 0.28))
	var m_bota := _mat(Color(0.1, 0.07, 0.05))
	var m_cabelo := _mat(Color(0.4, 0.39, 0.37))
	var m_preto := _mat(Color(0.03, 0.02, 0.02))
	var m_boca := _mat(Color(0.2, 0.02, 0.03))
	var m_gengiva := _mat(Color(0.45, 0.12, 0.13))
	var m_dente := _mat(Color(0.84, 0.78, 0.55), 0.35)
	var m_dente_podre := _mat(Color(0.5, 0.42, 0.25), 0.2)
	var m_olho := _mat(Color(0.95, 0.86, 0.82), 0.6)
	var m_costura := _mat(Color(0.55, 0.45, 0.25))
	var m_mancha := _mat(Color(0.14, 0.05, 0.04))
	var m_barba := _mat(Color(0.3, 0.27, 0.25))
	var m_unha := _mat(Color(0.3, 0.26, 0.18))

	_corpo = _no(self, Vector3.ZERO)
	scale = Vector3.ONE * 1.12

	var quadril := _junta("quadril", _corpo, Vector3(0, 0.6, 0.05))
	_esfera(quadril, Vector3(0, -0.02, 0), 0.17, m_calca).scale = Vector3(1.15, 0.7, 0.85)

	# Pernas: coxa, joelho (com rasgo na calça) e tornozelo com bota de sola grossa.
	for lado in [-1.0, 1.0]:
		var sufixo := "e" if lado < 0.0 else "d"
		var coxa := _junta("coxa_" + sufixo, quadril, Vector3(0.12 * lado, 0, 0))
		_osso(coxa, 0.088, 0.46, m_calca)
		var joelho := _junta("joelho_" + sufixo, coxa, Vector3(0, -0.44, 0))
		_esfera(joelho, Vector3.ZERO, 0.075, m_calca)
		_caixa(joelho, Vector3(0, -0.02, -0.07), Vector3(0.07, 0.06, 0.02), m_pele)
		_osso(joelho, 0.07, 0.48, m_calca)
		var tornozelo := _junta("tornozelo_" + sufixo, joelho, Vector3(0, -0.48, 0))
		_caixa(tornozelo, Vector3(0, 0.05, 0), Vector3(0.13, 0.16, 0.13), m_bota)
		_caixa(tornozelo, Vector3(0, -0.03, -0.07), Vector3(0.12, 0.09, 0.27), m_bota)
		_caixa(tornozelo, Vector3(0, -0.085, -0.07), Vector3(0.13, 0.025, 0.29), m_preto)

	# Tronco em duas partes (barriga e peito) para a coluna poder curvar.
	var tronco := _junta("tronco", quadril, Vector3.ZERO)
	_malha(tronco, _cilindro_malha(0.2, 0.19, 0.32), Vector3(0, 0.16, 0), m_jeans).scale = Vector3(1.0, 1.0, 0.76)
	_caixa(tronco, Vector3(0, 0.18, -0.142), Vector3(0.14, 0.34, 0.02), m_camisa)
	_malha(tronco, _cilindro_malha(0.195, 0.195, 0.05), Vector3(0, 0.03, 0), m_bota).scale = Vector3(1.0, 1.0, 0.78)
	_caixa(tronco, Vector3(0, 0.03, -0.152), Vector3(0.06, 0.045, 0.012), m_costura)
	_caixa(tronco, Vector3(0.02, 0.2, -0.153), Vector3(0.06, 0.08, 0.008), m_mancha)
	var peito := _junta("peito", tronco, Vector3(0, 0.3, 0))
	_malha(peito, _cilindro_malha(0.23, 0.2, 0.3), Vector3(0, 0.15, 0), m_jeans).scale = Vector3(1.0, 1.0, 0.74)
	_caixa(peito, Vector3(0, 0.13, -0.152), Vector3(0.13, 0.28, 0.02), m_camisa)
	_caixa(peito, Vector3(-0.03, 0.08, -0.163), Vector3(0.04, 0.05, 0.008), m_mancha)
	for lado in [-1.0, 1.0]:
		_esfera(peito, Vector3(0.23 * lado, 0.26, 0), 0.085, m_jeans)
		var gola := _caixa(peito, Vector3(0.1 * lado, 0.29, -0.12), Vector3(0.1, 0.15, 0.035), m_jeans_claro)
		gola.rotation = Vector3(0.3, 0, 0.5 * lado)
		_caixa(peito, Vector3(0.13 * lado, 0.12, -0.16), Vector3(0.09, 0.1, 0.012), m_jeans)
		_caixa(peito, Vector3(0.13 * lado, 0.17, -0.166), Vector3(0.095, 0.03, 0.012), m_costura)
		_esfera(peito, Vector3(0.13 * lado, 0.16, -0.173), 0.008, m_costura)
		_caixa(peito, Vector3(0.078 * lado, 0.1, -0.162), Vector3(0.012, 0.3, 0.008), m_costura)

	# Braços: ombro, cotovelo e pulso; mãos com quatro dedos de duas
	# falanges e o polegar.
	for lado in [-1.0, 1.0]:
		var sufixo := "e" if lado < 0.0 else "d"
		var ombro := _junta("ombro_" + sufixo, peito, Vector3(0.26 * lado, 0.25, 0))
		_osso(ombro, 0.075, 0.34, m_jeans)
		var cotovelo := _junta("cotovelo_" + sufixo, ombro, Vector3(0, -0.31, 0))
		_osso(cotovelo, 0.066, 0.3, m_jeans)
		_malha(cotovelo, _cilindro_malha(0.07, 0.072, 0.05), Vector3(0, -0.27, 0), m_jeans_claro)
		var pulso := _junta("pulso_" + sufixo, cotovelo, Vector3(0, -0.3, 0))
		_caixa(pulso, Vector3(0, -0.045, 0), Vector3(0.085, 0.09, 0.038), m_pele)
		for k in 4:
			var base := _no(pulso, Vector3((k - 1.5) * 0.021, -0.09, -0.005))
			_osso(base, 0.012, 0.06, m_pele)
			var ponta := _no(base, Vector3(0, -0.058, 0))
			_osso(ponta, 0.011, 0.055, m_pele)
			_caixa(ponta, Vector3(0, -0.05, -0.008), Vector3(0.014, 0.018, 0.006), m_unha)
			_dedos.append([base, ponta, lado, float(k)])
		var polegar := _no(pulso, Vector3(-0.045 * lado, -0.03, -0.02))
		polegar.rotation = Vector3(0.5, 0, -0.6 * lado)
		_osso(polegar, 0.013, 0.07, m_pele)

	# Pescoço e cabeça.
	var pescoco := _junta("pescoco", peito, Vector3(0, 0.32, -0.01))
	_malha(pescoco, _cilindro_malha(0.055, 0.065, 0.13), Vector3(0, 0.05, 0), m_pele)
	_esfera(pescoco, Vector3(0, 0.06, -0.05), 0.018, m_pele)
	var cabeca := _junta("cabeca", pescoco, Vector3(0, 0.11, 0))
	_esfera(cabeca, Vector3(0, 0.08, 0), 0.13, m_pele).scale = Vector3(0.95, 1.12, 1.0)
	_esfera(cabeca, Vector3(0, 0.13, 0.025), 0.138, m_cabelo).scale = Vector3(1.0, 0.85, 1.0)
	for lado in [-1.0, 1.0]:
		_esfera(cabeca, Vector3(0.062 * lado, 0.05, -0.088), 0.036, m_pele).scale = Vector3(1.0, 0.8, 0.7)
		_esfera(cabeca, Vector3(0.124 * lado, 0.08, 0.0), 0.031, m_pele).scale = Vector3(0.45, 1.1, 0.75)
		# Olhos fundos: olheira escura, globo avermelhado e pupila pequena.
		_esfera(cabeca, Vector3(0.048 * lado, 0.11, -0.093), 0.045, m_pele_escura).scale = Vector3(1.1, 0.85, 0.5)
		_esfera(cabeca, Vector3(0.048 * lado, 0.11, -0.106), 0.032, m_olho)
		var pupila := _esfera(cabeca, Vector3(0.048 * lado, 0.11, -0.136), 0.011, m_preto)
		_pupilas.append([pupila, pupila.position])
		var sobrancelha := _caixa(cabeca, Vector3(0.05 * lado, 0.155, -0.12), Vector3(0.058, 0.015, 0.02), m_preto)
		sobrancelha.rotation.z = -0.45 * lado
		_sobrancelhas.append(sobrancelha)
		# Rugas: pés de galinha e o vinco do nariz até a boca.
		for r in 2:
			var ruga := _caixa(cabeca, Vector3(0.088 * lado, 0.1 + r * 0.018, -0.1), Vector3(0.025, 0.004, 0.005), m_pele_escura)
			ruga.rotation.z = (0.4 - r * 0.6) * lado
		var vinco := _caixa(cabeca, Vector3(0.05 * lado, 0.04, -0.118), Vector3(0.005, 0.06, 0.005), m_pele_escura)
		vinco.rotation.z = 0.5 * lado
	for k in 3:
		_caixa(cabeca, Vector3(0, 0.18 + k * 0.016, -0.115 + k * 0.007), Vector3(0.08 - k * 0.014, 0.005, 0.006), m_pele_escura)
	var nariz := _caixa(cabeca, Vector3(0.006, 0.065, -0.132), Vector3(0.034, 0.06, 0.04), m_pele)
	nariz.rotation = Vector3(-0.3, 0, 0.12)
	_caixa(cabeca, Vector3(0.006, 0.04, -0.145), Vector3(0.03, 0.01, 0.012), m_pele_escura)
	# Boca: fundo escuro, gengiva e a fileira de cima de dentes (tortos, alguns podres).
	_caixa(cabeca, Vector3(0, 0.005, -0.112), Vector3(0.16, 0.075, 0.02), m_boca)
	_caixa(cabeca, Vector3(0, 0.037, -0.122), Vector3(0.17, 0.014, 0.012), m_gengiva)
	for k in 10:
		var x := (k - 4.5) * 0.016
		var dente := _caixa(cabeca, Vector3(x, 0.022, -0.127), Vector3(0.014, _rng.randf_range(0.018, 0.026), 0.01), m_dente_podre if k in [2, 7] else m_dente)
		dente.rotation.z = _rng.randf_range(-0.15, 0.15)
	for lado in [-1.0, 1.0]:
		var canto := _caixa(cabeca, Vector3(0.09 * lado, 0.035, -0.105), Vector3(0.045, 0.016, 0.015), m_boca)
		canto.rotation.z = 0.6 * lado
	# Mandíbula: dentes de baixo, lábio e o queixo com barba por fazer.
	var mandibula := _junta("mandibula", cabeca, Vector3(0, 0.02, -0.02))
	for k in 10:
		var x2 := (k - 4.5) * 0.016
		_caixa(mandibula, Vector3(x2, -0.04, -0.106), Vector3(0.014, _rng.randf_range(0.016, 0.022), 0.01), m_dente_podre if k == 5 else m_dente)
	_caixa(mandibula, Vector3(0, -0.055, -0.1), Vector3(0.15, 0.014, 0.014), m_gengiva)
	_esfera(mandibula, Vector3(0, -0.05, -0.015), 0.088, m_barba).scale = Vector3(1.0, 0.78, 0.95)
	# Cabelo comprido, ralo e sujo: mechas de duas partes que balançam.
	# O ângulo 0 é a nuca (+Z); a faixa de -2,2 a 2,2 deixa o rosto livre.
	for k in 34:
		var a := _rng.randf_range(-2.2, 2.2)
		_mecha(cabeca, Vector3(sin(a) * 0.128, 0.15, cos(a) * 0.128), a, _rng.randf_range(0.15, 0.26), _rng.randf_range(0.12, 0.3))
	for lado in [-1.0, 1.0]:
		for k in 2:
			_mecha(cabeca, Vector3((0.1 + k * 0.022) * lado, 0.17, -0.07), PI, 0.18, 0.18)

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
	_pose_inicial()


## Põe as juntas direto na pose agachada (sem suavizar), para ele não
## aparecer pela primeira vez "de pé".
func _pose_inicial() -> void:
	var pose := _pose_agachado(0.0)
	for nome in pose:
		_j[nome].rotation = pose[nome]


## Uma mecha de cabelo: raiz presa no couro cabeludo e uma segunda parte
## pendurada no meio, cada uma girando sozinha.
func _mecha(cabeca: Node3D, pos: Vector3, angulo: float, comp1: float, comp2: float) -> void:
	var cinza := _rng.randf_range(0.26, 0.44)
	var cor := Color(cinza, cinza * 0.97, cinza * 0.88)
	var mat := _mat(cor)
	var largura := _rng.randf_range(0.024, 0.038)
	var raiz := _no(cabeca, pos)
	var inclinacao_x := _rng.randf_range(-0.05, 0.2)
	var inclinacao_z := _rng.randf_range(-0.15, 0.15)
	raiz.rotation = Vector3(inclinacao_x, angulo, inclinacao_z)
	_caixa(raiz, Vector3(0, -comp1 / 2.0, 0), Vector3(largura, comp1, 0.012), mat)
	var meio := _no(raiz, Vector3(0, -comp1, 0))
	_caixa(meio, Vector3(0, -comp2 / 2.0, 0), Vector3(largura * 0.8, comp2, 0.01), mat)
	_cabelos.append([raiz, meio, _rng.randf_range(0.0, TAU), inclinacao_x, inclinacao_z])


func _junta(nome: String, pai: Node3D, pos: Vector3) -> Node3D:
	var no := _no(pai, pos)
	no.name = nome
	_j[nome] = no
	return no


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
	c.radial_segments = 8
	c.rings = 2
	return _malha(pai, c, Vector3(0, -comprimento / 2.0, 0), mat)


func _cilindro_malha(r_topo: float, r_base: float, altura: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_topo
	c.bottom_radius = r_base
	c.height = altura
	c.radial_segments = 10
	c.rings = 1
	return c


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
