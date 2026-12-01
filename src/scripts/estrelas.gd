extends MultiMeshInstance3D
## Campo de estrelas em movimento (sensação de velocidade).
## Usa uma MultiMesh: uma só malha (um risco fino) desenhada centenas de vezes, cada
## cópia com a sua própria transformação. Quando passa da câmera, a estrela volta lá
## para o fundo.

const QUANTIDADE := 650
const Z_INICIO := -170.0
const Z_FIM := 12.0

var velocidade := 70.0
var _posicoes := PackedVector3Array()


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var risco := BoxMesh.new()
	risco.size = Vector3(0.035, 0.035, 1.8)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	risco.material = material

	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = risco
	multimesh.instance_count = QUANTIDADE
	custom_aabb = AABB(Vector3(-60.0, -40.0, Z_INICIO - 10.0), Vector3(120.0, 80.0, Z_FIM - Z_INICIO + 20.0))

	_posicoes.resize(QUANTIDADE)
	for i in QUANTIDADE:
		var p := Vector3.ZERO
		# Evita estrelas passando no meio da área onde a nave voa.
		while Vector2(p.x, p.y * 1.6).length() < 5.0:
			p = Vector3(rng.randf_range(-48.0, 48.0), rng.randf_range(-30.0, 30.0), rng.randf_range(Z_INICIO, Z_FIM))
		_posicoes[i] = p
		var brilho := rng.randf_range(0.35, 1.0)
		multimesh.set_instance_color(i, Color(0.75 * brilho, 0.85 * brilho, 1.0 * brilho))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))


func _process(delta: float) -> void:
	var comprimento := Z_FIM - Z_INICIO
	for i in QUANTIDADE:
		var p := _posicoes[i]
		p.z += velocidade * delta
		if p.z > Z_FIM:
			p.z -= comprimento
		_posicoes[i] = p
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
