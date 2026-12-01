extends Node3D
## Explosão: partículas de fogo, destroços de pedra e um clarão de luz que apaga.
## Os destroços continuam vindo na direção da câmera, como o asteroide vinha.

var velocidade := 0.0
var _restante := 1.8

static var _malha_fogo: SphereMesh
static var _malha_pedra: BoxMesh


## Monta a explosão. Chame depois de adicionar o nó na cena.
func configurar(tamanho: float, cor: Color, velocidade_origem: float, com_destrocos := true) -> void:
	velocidade = velocidade_origem * 0.3
	_preparar_malhas()

	var fogo := CPUParticles3D.new()
	fogo.one_shot = true
	fogo.explosiveness = 0.95
	fogo.amount = int(18 + 22 * tamanho)
	fogo.lifetime = 0.8
	fogo.local_coords = true
	fogo.mesh = _malha_fogo
	fogo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fogo.emission_sphere_radius = 0.35 * tamanho
	fogo.direction = Vector3(0.0, 0.0, 1.0)
	fogo.spread = 180.0
	fogo.gravity = Vector3.ZERO
	fogo.initial_velocity_min = 3.0 * tamanho
	fogo.initial_velocity_max = 9.0 * tamanho
	fogo.damping_min = 3.0
	fogo.damping_max = 6.0
	fogo.scale_amount_min = 0.8 * tamanho
	fogo.scale_amount_max = 1.8 * tamanho
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	fogo.scale_amount_curve = curva
	var cores := Gradient.new()
	cores.offsets = PackedFloat32Array([0.0, 0.2, 0.6, 1.0])
	cores.colors = PackedColorArray([
		Color(1.0, 1.0, 0.85, 1.0),
		cor,
		Color(cor.r * 0.7, cor.g * 0.25, cor.b * 0.15, 0.7),
		Color(0.1, 0.05, 0.05, 0.0),
	])
	fogo.color_ramp = cores
	add_child(fogo)
	fogo.emitting = true

	if com_destrocos:
		var pedras := CPUParticles3D.new()
		pedras.one_shot = true
		pedras.explosiveness = 1.0
		pedras.amount = int(8 + 8 * tamanho)
		pedras.lifetime = 1.6
		pedras.local_coords = true
		pedras.mesh = _malha_pedra
		pedras.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		pedras.emission_sphere_radius = 0.3 * tamanho
		pedras.direction = Vector3(0.0, 0.0, 1.0)
		pedras.spread = 180.0
		pedras.gravity = Vector3.ZERO
		pedras.initial_velocity_min = 4.0 * tamanho
		pedras.initial_velocity_max = 11.0 * tamanho
		pedras.damping_min = 1.0
		pedras.damping_max = 2.0
		pedras.angle_min = 0.0
		pedras.angle_max = 360.0
		pedras.scale_amount_min = 0.5 * tamanho
		pedras.scale_amount_max = 1.3 * tamanho
		pedras.scale_amount_curve = curva
		add_child(pedras)
		pedras.emitting = true

	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = 5.0 * tamanho
	luz.omni_range = 6.0 * tamanho
	add_child(luz)
	var animacao := create_tween()
	animacao.tween_property(luz, "light_energy", 0.0, 0.5)


func atualizar(delta: float) -> void:
	position.z += velocidade * delta
	_restante -= delta
	if _restante <= 0.0:
		queue_free()


static func _preparar_malhas() -> void:
	if _malha_fogo != null:
		return
	_malha_fogo = SphereMesh.new()
	_malha_fogo.radius = 0.16
	_malha_fogo.height = 0.32
	_malha_fogo.radial_segments = 8
	_malha_fogo.rings = 4
	var material_fogo := StandardMaterial3D.new()
	material_fogo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_fogo.vertex_color_use_as_albedo = true
	material_fogo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_fogo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_malha_fogo.material = material_fogo

	_malha_pedra = BoxMesh.new()
	_malha_pedra.size = Vector3(0.14, 0.1, 0.12)
	var material_pedra := StandardMaterial3D.new()
	material_pedra.albedo_color = Color(0.45, 0.38, 0.33)
	material_pedra.roughness = 0.9
	_malha_pedra.material = material_pedra
