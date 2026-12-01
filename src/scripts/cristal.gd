extends Node3D
## Cristal de energia: um octaedro verde e brilhante. Pegar dá uma vida extra.

const RAIO_COLETA := 1.3

var velocidade := 22.0
var ativo := true

var _tempo := 0.0
var _desenho: MeshInstance3D


func _ready() -> void:
	_desenho = MeshInstance3D.new()
	_desenho.mesh = _criar_octaedro()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 1.0, 0.55)
	material.metallic = 0.3
	material.roughness = 0.2
	material.emission_enabled = true
	material.emission = Color(0.2, 1.0, 0.45)
	material.emission_energy_multiplier = 1.6
	_desenho.material_override = material
	_desenho.scale = Vector3(0.55, 0.85, 0.55)
	add_child(_desenho)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.3, 1.0, 0.5)
	luz.light_energy = 2.0
	luz.omni_range = 4.0
	add_child(luz)


func atualizar(delta: float) -> void:
	_tempo += delta
	position.z += velocidade * delta
	_desenho.rotation.y += 2.5 * delta
	_desenho.position.y = sin(_tempo * 4.0) * 0.15


static func _criar_octaedro() -> ArrayMesh:
	var cima := Vector3(0, 1, 0)
	var baixo := Vector3(0, -1, 0)
	var anel: Array[Vector3] = [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a := anel[i]
		var b := anel[(i + 1) % 4]
		for ponta in [cima, baixo]:
			var p0: Vector3 = ponta
			var p1 := a
			var p2 := b
			var normal := (p1 - p0).cross(p2 - p0).normalized()
			if normal.dot(p0 + p1 + p2) < 0.0:
				var troca := p1
				p1 = p2
				p2 = troca
				normal = -normal
			st.set_normal(normal)
			st.add_vertex(p0)
			st.set_normal(normal)
			st.add_vertex(p2)
			st.set_normal(normal)
			st.add_vertex(p1)
	return st.commit()
