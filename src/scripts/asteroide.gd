extends Node3D
## Asteroide.
## A malha é gerada por código: uma icosfera subdividida com os vértices deslocados ao
## acaso, desenhada com normais por face (visual low poly). Cada asteroide gira, voa
## na direção da nave e pisca ao levar um tiro.

const VARIANTES := 6
const TEMPO_SURGIR := 0.35

static var _malhas: Array[ArrayMesh] = []

var raio := 1.0
var velocidade := 30.0
var vida := 1
var pontos := 10
var giro := Vector3.ZERO
var ativo := true

var _malha: MeshInstance3D
var _material: StandardMaterial3D
var _flash := 0.0
var _idade := 0.0


func configurar(novo_raio: float, nova_velocidade: float, rng: RandomNumberGenerator) -> void:
	raio = novo_raio
	velocidade = nova_velocidade
	if raio < 1.1:
		vida = 1
	elif raio < 1.7:
		vida = 2
	else:
		vida = 3
	pontos = vida * 10
	giro = Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
	rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)

	if _malhas.is_empty():
		_gerar_malhas()
	_malha = MeshInstance3D.new()
	_malha.mesh = _malhas[rng.randi() % VARIANTES]
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.albedo_color = Color(0.5, 0.42, 0.36).lerp(Color(0.62, 0.6, 0.58), rng.randf())
	_material.roughness = 0.95
	_material.emission_enabled = true
	_material.emission = Color(1.0, 0.55, 0.25)
	_material.emission_energy_multiplier = 0.0
	_malha.material_override = _material
	_malha.scale = Vector3.ONE * 0.01
	add_child(_malha)


## Move e gira o asteroide. Chamado pela cena principal a cada passo de física.
func atualizar(delta: float) -> void:
	_idade += delta
	position.z += velocidade * delta
	rotation += giro * delta
	var surgir := clampf(_idade / TEMPO_SURGIR, 0.0, 1.0)
	_malha.scale = Vector3.ONE * raio * maxf(surgir, 0.01)
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 7.0, 0.0)
		_material.emission_energy_multiplier = _flash * 3.0


## Raio usado nas colisões (um pouco menor que o desenho, para ser justo com o jogador).
func raio_colisao() -> float:
	return raio * 0.85


## Tira uma vida do asteroide. Devolve true se ele foi destruído.
func levar_dano() -> bool:
	vida -= 1
	_flash = 1.0
	return vida <= 0


static func _gerar_malhas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in VARIANTES:
		_malhas.append(_criar_malha_rochosa(rng))


static func _criar_malha_rochosa(rng: RandomNumberGenerator) -> ArrayMesh:
	# 1) Icosaedro (12 vértices, 20 faces) com os vértices na esfera de raio 1.
	var t := (1.0 + sqrt(5.0)) / 2.0
	var vertices: Array[Vector3] = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1),
	]
	for i in vertices.size():
		vertices[i] = vertices[i].normalized()
	var faces: Array = [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
		[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
	]

	# 2) Subdivisão: cada triângulo vira 4 (80 faces), com os pontos médios na esfera.
	var cache := {}
	var novas: Array = []
	for f in faces:
		var a := _ponto_medio(f[0], f[1], vertices, cache)
		var b := _ponto_medio(f[1], f[2], vertices, cache)
		var c := _ponto_medio(f[2], f[0], vertices, cache)
		novas.append([f[0], a, c])
		novas.append([f[1], b, a])
		novas.append([f[2], c, b])
		novas.append([a, b, c])
	faces = novas

	# 3) Deformação: cada vértice anda para dentro ou para fora, e a forma é achatada.
	var achatamento := Vector3(rng.randf_range(0.85, 1.15), rng.randf_range(0.7, 0.95), rng.randf_range(0.85, 1.2))
	for i in vertices.size():
		vertices[i] = vertices[i] * rng.randf_range(0.78, 1.12) * achatamento

	# 4) Malha com normal por face. O Godot considera frente a face em sentido horário.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in faces:
		var p0: Vector3 = vertices[f[0]]
		var p1: Vector3 = vertices[f[1]]
		var p2: Vector3 = vertices[f[2]]
		var normal := (p1 - p0).cross(p2 - p0).normalized()
		var centro := (p0 + p1 + p2) / 3.0
		if normal.dot(centro) < 0.0:
			var troca := p1
			p1 = p2
			p2 = troca
			normal = -normal
		var tom := rng.randf_range(0.78, 1.0)
		st.set_color(Color(tom, tom, tom))
		st.set_normal(normal)
		st.add_vertex(p0)
		st.set_normal(normal)
		st.add_vertex(p2)
		st.set_normal(normal)
		st.add_vertex(p1)
	return st.commit()


static func _ponto_medio(i: int, j: int, vertices: Array[Vector3], cache: Dictionary) -> int:
	var chave := Vector2i(mini(i, j), maxi(i, j))
	if cache.has(chave):
		return cache[chave]
	vertices.append(((vertices[i] + vertices[j]) * 0.5).normalized())
	cache[chave] = vertices.size() - 1
	return vertices.size() - 1
