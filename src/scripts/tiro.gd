extends Node3D
## Tiro de laser: uma cápsula fina e brilhante que voa para a frente (eixo -Z).

const VELOCIDADE := 95.0
const RAIO := 0.12
const MEIO_COMPRIMENTO := 0.55
const DURACAO := 1.4

static var _malha: CapsuleMesh

var _restante := DURACAO


func _ready() -> void:
	if _malha == null:
		_malha = CapsuleMesh.new()
		_malha.radius = 0.07
		_malha.height = MEIO_COMPRIMENTO * 2.0
		_malha.radial_segments = 8
		_malha.rings = 2
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(1.0, 0.55, 0.25)
		_malha.material = material
	var desenho := MeshInstance3D.new()
	desenho.mesh = _malha
	desenho.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	add_child(desenho)


## Move o tiro. Devolve false quando ele já viveu o bastante e deve sumir.
func atualizar(delta: float) -> bool:
	position.z -= VELOCIDADE * delta
	_restante -= delta
	return _restante > 0.0
