extends Node3D
## Monta Serra Fria inteira por código: céu, neblina, chão, estradas, casas,
## o Café da Serra com o interior, a Rádio Serra FM com a antena, a ponte sobre
## o rio, a trilha na floresta, a cabana do lago e mais de mil árvores.
## Coordenadas em metros; Y é para cima e a cidade fica ao longo do eixo Z.

const Personagem := preload("res://scripts/personagem.gd")
const Vulto := preload("res://scripts/vulto.gd")
const Elias := preload("res://scripts/elias.gd")
const SHADER_AGUA := preload("res://shaders/agua.gdshader")
const SHADER_CEU := preload("res://shaders/ceu_noturno.gdshader")
const SHADER_CORTINA := preload("res://shaders/cortina.gdshader")
const SHADER_PISO := preload("res://shaders/piso_zigue.gdshader")

## Centro da mesa do quarto das cortinas (o "lado de dentro" da cabana).
## Ele fica longe da cidade, fora dos limites do mapa: o jogador só chega lá
## pela porta da cabana.
const MESA_QUARTO := Vector3(100, 0, -114.5)

## Caminho da trilha, da ponte até a porta da cabana (x, z).
const TRILHA := [
	Vector2(0, -58), Vector2(-2, -66), Vector2(-7, -76), Vector2(-9, -88),
	Vector2(-6, -98), Vector2(-12, -108), Vector2(-16.5, -115), Vector2(-18.5, -120),
]
const CENTRO_LAGO := Vector2(-44, -134)
const RAIO_LAGO := 15.0

var jogador: Node3D
var interativos: Array = []
var pontos := {}
var personagens := {}
var vulto: Node3D
var elias: Node3D
var ambiente: Environment
var lua: DirectionalLight3D

var _corpo: StaticBody3D
var _m := {}
var _rng := RandomNumberGenerator.new()
var _tempo := 0.0
var _piscantes: Array = []
var _antena: Array = []
var _luzes_quarto: Array = []
var _m_cupula: StandardMaterial3D
var _no_revolver: Node3D
var _no_fita: Node3D


func construir() -> void:
	_rng.seed = 1994
	_corpo = StaticBody3D.new()
	_corpo.name = "Colisoes"
	add_child(_corpo)
	_criar_materiais()
	_criar_ambiente()
	_criar_chao_e_estradas()
	_criar_limites()
	_criar_carro_e_placa()
	_criar_postes()
	_criar_casas()
	_criar_cafe()
	_criar_radio()
	_criar_ponte_e_rio()
	_criar_trilha()
	_criar_cabana_e_lago()
	_criar_quarto()
	_criar_arvores()
	vulto = Vulto.new()
	vulto.name = "Vulto"
	add_child(vulto)
	pontos["inicio"] = Vector3(-0.8, 0, 61)
	pontos["vulto_ponte"] = Vector3(5.0, 0, -62.0)
	pontos["vulto_trilha"] = Vector3(-13.0, 0, -94.5)
	pontos["cabana"] = Vector3(-22.5, 0, -120)
	pontos["porta_cabana"] = Vector3(-17.4, 0, -120)
	pontos["som_jukebox"] = Vector3(-19.3, 1.2, 19.4)
	pontos["som_rio"] = Vector3(0, 0.4, -50)
	pontos["som_radio"] = Vector3(30.2, 1.2, -15)


func definir_jogador(no: Node3D) -> void:
	jogador = no
	vulto.alvo = no
	elias.alvo = no
	for p in personagens.values():
		p.alvo_olhar = no


func interativo(id: String) -> Dictionary:
	for item in interativos:
		if item["id"] == id:
			return item
	return {}


func ativar(id: String, ativo: bool) -> void:
	var item := interativo(id)
	if not item.is_empty():
		item["ativo"] = ativo


func pegar_fita() -> void:
	if _no_fita:
		_no_fita.visible = false
	ativar("fita", false)


## Ao passar pela porta da cabana: some a lua e o céu, e a neblina e a luz
## ambiente ficam vermelhas.
func entrar_quarto() -> void:
	lua.visible = false
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color.BLACK
	ambiente.ambient_light_color = Color(0.4, 0.09, 0.08)
	ambiente.ambient_light_energy = 0.35
	ambiente.fog_light_color = Color(0.06, 0.0, 0.005)
	ambiente.fog_density = 0.03
	ambiente.volumetric_fog_albedo = Color(0.9, 0.5, 0.45)
	ambiente.volumetric_fog_density = 0.03
	ambiente.adjustment_saturation = 1.0


func apagar_quarto(apagado: bool) -> void:
	for luz in _luzes_quarto:
		luz.visible = not apagado
	_m_cupula.emission_energy_multiplier = 0.03 if apagado else 1.3


## Na luta, as lâmpadas do quarto piscam sem parar.
func estrobo(ligado: bool) -> void:
	for item in _piscantes:
		if item["luz"] in _luzes_quarto:
			item["chance"] = 0.3 if ligado else 0.0


func mostrar_revolver() -> void:
	_no_revolver.visible = true
	ativar("revolver", true)


func pegar_revolver() -> void:
	_no_revolver.visible = false
	ativar("revolver", false)


func dentro_de_construcao(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	if q.x > 90.0 and q.y < -98.0:
		return true
	if q.x > -20 and q.x < -6 and q.y > 13.5 and q.y < 22.5:
		return true
	if q.x > 25 and q.x < 31 and q.y > -17.5 and q.y < -12.5:
		return true
	if q.x > -26 and q.x < -19 and q.y > -123 and q.y < -117:
		return true
	return absf(q.x) < 2.0 and q.y < -42.0 and q.y > -58.0


func _process(delta: float) -> void:
	_tempo += delta
	# Luzes vermelhas da antena: acesas 0,8 s, apagadas 0,7 s.
	var acesa := fmod(_tempo, 1.5) < 0.8
	for no in _antena:
		no.visible = acesa
	# Lâmpadas com mau contato.
	for item in _piscantes:
		var luz: Light3D = item["luz"]
		var base: float = item["base"]
		var falha: bool = _rng.randf() < item["chance"]
		luz.light_energy = base * (_rng.randf_range(0.0, 0.3) if falha else 1.0)


# ---------------------------------------------------------------- materiais

func _criar_materiais() -> void:
	_m["chao"] = _mat_ruido(Color(0.045, 0.06, 0.04), Color(0.12, 0.11, 0.075), 0.06, 0.45, 11)
	_m["asfalto"] = _mat_ruido(Color(0.05, 0.05, 0.055), Color(0.12, 0.12, 0.13), 0.18, 0.6, 12)
	_m["terra"] = _mat_ruido(Color(0.1, 0.075, 0.05), Color(0.2, 0.15, 0.1), 0.12, 0.7, 13)
	_m["madeira"] = _mat_ruido(Color(0.17, 0.1, 0.06), Color(0.3, 0.19, 0.11), 0.1, 1.2, 14)
	_m["madeira_escura"] = _mat_ruido(Color(0.08, 0.05, 0.035), Color(0.17, 0.11, 0.07), 0.1, 1.2, 15)
	_m["parede_cafe"] = _mat_ruido(Color(0.36, 0.45, 0.41), Color(0.46, 0.53, 0.48), 0.05, 0.5, 16)
	_m["parede_casa"] = _mat_ruido(Color(0.36, 0.33, 0.29), Color(0.48, 0.45, 0.4), 0.05, 0.5, 17)
	_m["parede_radio"] = _mat_ruido(Color(0.3, 0.31, 0.33), Color(0.42, 0.43, 0.45), 0.08, 0.5, 18)
	_m["telhado"] = _mat_ruido(Color(0.2, 0.06, 0.05), Color(0.32, 0.11, 0.08), 0.15, 1.0, 19)
	_m["pedra"] = _mat_ruido(Color(0.18, 0.18, 0.19), Color(0.32, 0.32, 0.33), 0.2, 1.0, 20)
	_m["folha"] = _mat_ruido(Color(0.025, 0.05, 0.03), Color(0.07, 0.12, 0.07), 0.3, 0.8, 21)
	_m["tronco"] = _mat_cor(Color(0.11, 0.075, 0.055))
	_m["metal"] = _mat_cor(Color(0.3, 0.31, 0.33), 0.45, 0.6)
	_m["metal_escuro"] = _mat_cor(Color(0.08, 0.08, 0.09), 0.5, 0.5)
	_m["estofado"] = _mat_cor(Color(0.42, 0.05, 0.05), 0.7)
	_m["balcao"] = _mat_cor(Color(0.5, 0.08, 0.07), 0.4)
	_m["branco"] = _mat_cor(Color(0.85, 0.84, 0.8), 0.5)
	_m["papel"] = _mat_cor(Color(0.82, 0.78, 0.62), 1.0)
	_m["preto"] = _mat_cor(Color(0.02, 0.02, 0.02), 0.6)
	_m["vidro_escuro"] = _mat_cor(Color(0.015, 0.02, 0.035), 0.08)
	_m["janela_acesa"] = _mat_emissivo(Color(1.0, 0.78, 0.48), 1.6)
	_m["lampada"] = _mat_emissivo(Color(1.0, 0.82, 0.55), 3.0)
	_m["vermelho_luz"] = _mat_emissivo(Color(1.0, 0.08, 0.05), 4.0)
	_m["laranja_luz"] = _mat_emissivo(Color(1.0, 0.45, 0.1), 2.0)
	_m["verde_luz"] = _mat_emissivo(Color(0.2, 1.0, 0.35), 1.5)
	_m["placa_verde"] = _mat_cor(Color(0.06, 0.2, 0.1), 0.7)
	_m["carro"] = _mat_cor(Color(0.28, 0.05, 0.05), 0.35, 0.3)
	_m["pneu"] = _mat_cor(Color(0.03, 0.03, 0.03), 0.9)
	var xadrez := Image.create(2, 2, false, Image.FORMAT_RGB8)
	xadrez.set_pixel(0, 0, Color(0.75, 0.74, 0.7))
	xadrez.set_pixel(1, 1, Color(0.75, 0.74, 0.7))
	xadrez.set_pixel(1, 0, Color(0.06, 0.06, 0.07))
	xadrez.set_pixel(0, 1, Color(0.06, 0.06, 0.07))
	var piso := StandardMaterial3D.new()
	piso.albedo_texture = ImageTexture.create_from_image(xadrez)
	piso.uv1_triplanar = true
	piso.uv1_world_triplanar = true
	piso.uv1_scale = Vector3(1.0, 1.0, 1.0)
	piso.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	piso.roughness = 0.35
	_m["piso_xadrez"] = piso


func _mat_ruido(a: Color, b: Color, frequencia: float, escala: float, semente: int) -> StandardMaterial3D:
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = frequencia
	ruido.fractal_octaves = 4
	var gradiente := Gradient.new()
	gradiente.set_color(0, a)
	gradiente.set_color(1, b)
	var textura := NoiseTexture2D.new()
	textura.width = 128
	textura.height = 128
	textura.seamless = true
	textura.noise = ruido
	textura.color_ramp = gradiente
	var m := StandardMaterial3D.new()
	m.albedo_texture = textura
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(escala, escala, escala)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.95
	return m


func _mat_cor(cor: Color, rugosidade := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	m.metallic = metal
	return m


func _mat_emissivo(cor: Color, energia: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = energia
	return m


# ------------------------------------------------------------ peças básicas

func _malha(malha: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO, sombra := true) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = pos
	no.rotation = rot
	no.material_override = mat
	if not sombra:
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return no


func _caixa(pos: Vector3, tamanho: Vector3, mat: Material, colide := true, rot := Vector3.ZERO) -> MeshInstance3D:
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	var no := _malha(caixa, pos, mat, rot)
	if colide:
		_colisao_caixa(pos, tamanho, rot)
	return no


func _cilindro(pos: Vector3, raio_topo: float, raio_base: float, altura: float, mat: Material, segmentos := 8, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = raio_topo
	c.bottom_radius = raio_base
	c.height = altura
	c.radial_segments = segmentos
	c.rings = 1
	return _malha(c, pos, mat, rot)


func _esfera(pos: Vector3, raio: float, mat: Material, segmentos := 8) -> MeshInstance3D:
	var e := SphereMesh.new()
	e.radius = raio
	e.height = raio * 2.0
	e.radial_segments = segmentos
	e.rings = maxi(3, segmentos / 2)
	return _malha(e, pos, mat)


func _colisao_caixa(pos: Vector3, tamanho: Vector3, rot := Vector3.ZERO) -> void:
	var forma := BoxShape3D.new()
	forma.size = tamanho
	var c := CollisionShape3D.new()
	c.shape = forma
	c.position = pos
	c.rotation = rot
	_corpo.add_child(c)


func _luz(pos: Vector3, cor: Color, energia: float, alcance: float, sombra := false) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.position = pos
	luz.light_color = cor
	luz.light_energy = energia
	luz.omni_range = alcance
	luz.omni_attenuation = 1.2
	luz.shadow_enabled = sombra
	add_child(luz)
	return luz


func _texto(pos: Vector3, texto: String, tamanho: int, cor: Color, rot_y := 0.0, pixel := 0.01) -> Label3D:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = tamanho
	rotulo.pixel_size = pixel
	rotulo.modulate = cor
	rotulo.outline_size = 0
	rotulo.position = pos
	rotulo.rotation.y = rot_y
	rotulo.shaded = false
	rotulo.double_sided = false
	rotulo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	add_child(rotulo)
	return rotulo


func _interativo(id: String, pos: Vector3, texto: String, alcance := 2.4, ativo := true) -> void:
	interativos.append({"id": id, "pos": pos, "texto": texto, "alcance": alcance, "ativo": ativo})


func _piscar(luz: Light3D, chance: float) -> void:
	_piscantes.append({"luz": luz, "base": luz.light_energy, "chance": chance})


## Parede alinhada a X ou a Z, de a até b (em x, z), com vão de porta opcional.
func _parede(a: Vector2, b: Vector2, altura: float, mat: Material, porta_em := -1.0, largura := 1.4, espessura := 0.2) -> void:
	var comprimento := a.distance_to(b)
	var direcao := (b - a) / comprimento
	var trechos := []
	if porta_em < 0.0:
		trechos.append([0.0, comprimento])
	else:
		trechos.append([0.0, porta_em - largura / 2.0])
		trechos.append([porta_em + largura / 2.0, comprimento])
		_bloco_parede(a + direcao * porta_em, direcao, largura, 2.25, altura, mat, espessura)
	for t in trechos:
		var tamanho_trecho: float = t[1] - t[0]
		if tamanho_trecho > 0.01:
			_bloco_parede(a + direcao * (t[0] + tamanho_trecho / 2.0), direcao, tamanho_trecho, 0.0, altura, mat, espessura)


func _bloco_parede(centro: Vector2, direcao: Vector2, comprimento: float, y0: float, y1: float, mat: Material, espessura: float) -> void:
	var em_x := absf(direcao.x) > 0.5
	var tamanho := Vector3(comprimento if em_x else espessura, y1 - y0, espessura if em_x else comprimento)
	_caixa(Vector3(centro.x, (y0 + y1) / 2.0, centro.y), tamanho, mat)


## Prédio com interior: quatro paredes, piso, forro e telhado de duas águas.
func _predio(x0: float, z0: float, x1: float, z1: float, altura: float, parede: Material, piso: Material, lado_porta: String, porta_em: float, largura_porta: float) -> void:
	var cantos := {
		"norte": [Vector2(x0, z0), Vector2(x1, z0)],
		"sul": [Vector2(x0, z1), Vector2(x1, z1)],
		"oeste": [Vector2(x0, z0), Vector2(x0, z1)],
		"leste": [Vector2(x1, z0), Vector2(x1, z1)],
	}
	for lado in cantos:
		var par: Array = cantos[lado]
		if lado == lado_porta:
			_parede(par[0], par[1], altura, parede, porta_em, largura_porta)
		else:
			_parede(par[0], par[1], altura, parede)
	var largura := x1 - x0
	var fundo := z1 - z0
	_caixa(Vector3((x0 + x1) / 2.0, 0.0, (z0 + z1) / 2.0), Vector3(largura, 0.04, fundo), piso, false)
	_caixa(Vector3((x0 + x1) / 2.0, altura, (z0 + z1) / 2.0), Vector3(largura + 0.2, 0.12, fundo + 0.2), parede, false)
	var telhado := PrismMesh.new()
	telhado.size = Vector3(fundo + 0.8, 1.3, largura + 0.8)
	_malha(telhado, Vector3((x0 + x1) / 2.0, altura + 0.71, (z0 + z1) / 2.0), _m["telhado"], Vector3(0, PI / 2.0, 0))


## Janela: placa de fora (acesa ou vidro) e, se houver interior, placa escura por dentro.
func _janela(centro: Vector3, normal: Vector3, largura: float, altura: float, acesa: bool, com_interior := true) -> void:
	var em_x := absf(normal.x) > 0.5
	var tamanho := Vector3(0.04 if em_x else largura, altura, largura if em_x else 0.04)
	_caixa(centro + normal * 0.12, tamanho, _m["janela_acesa"] if acesa else _m["vidro_escuro"], false)
	if com_interior:
		_caixa(centro - normal * 0.12, tamanho, _m["vidro_escuro"], false)
	var moldura := Vector3(0.06 if em_x else largura + 0.12, 0.08, largura + 0.12 if em_x else 0.06)
	_caixa(centro + normal * 0.13 + Vector3(0, altura / 2.0, 0), moldura, _m["madeira_escura"], false)
	_caixa(centro + normal * 0.13 - Vector3(0, altura / 2.0, 0), moldura, _m["madeira_escura"], false)


# ------------------------------------------------------------- cenário geral

func _criar_ambiente() -> void:
	ambiente = Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	var ceu := Sky.new()
	var mat_ceu := ShaderMaterial.new()
	mat_ceu.shader = SHADER_CEU
	ceu.sky_material = mat_ceu
	ambiente.sky = ceu
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.1, 0.12, 0.18)
	ambiente.ambient_light_energy = 0.65
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_exposure = 1.15
	ambiente.fog_enabled = true
	ambiente.fog_light_color = Color(0.05, 0.06, 0.08)
	ambiente.fog_density = 0.032
	ambiente.fog_sky_affect = 0.7
	# A neblina volumétrica só existe no renderizador Forward+ (no OpenGL fica só a comum).
	ambiente.volumetric_fog_enabled = RenderingServer.get_current_rendering_method() == "forward_plus"
	ambiente.volumetric_fog_density = 0.018
	ambiente.volumetric_fog_albedo = Color(0.75, 0.78, 0.85)
	ambiente.volumetric_fog_length = 40.0
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 0.7
	ambiente.glow_bloom = 0.02
	ambiente.glow_hdr_threshold = 0.9
	ambiente.adjustment_enabled = true
	ambiente.adjustment_contrast = 1.1
	ambiente.adjustment_saturation = 0.8
	var mundo_env := WorldEnvironment.new()
	mundo_env.environment = ambiente
	add_child(mundo_env)

	lua = DirectionalLight3D.new()
	lua.light_color = Color(0.55, 0.63, 0.9)
	lua.light_energy = 0.42
	lua.shadow_enabled = true
	lua.directional_shadow_max_distance = 45.0
	lua.light_volumetric_fog_energy = 0.3
	lua.rotation_degrees = Vector3(-32, 155, 0)
	add_child(lua)
	# A lua do céu fica no sentido oposto ao da luz (o eixo +Z da luz).
	mat_ceu.set_shader_parameter("direcao_lua", lua.transform.basis.z.normalized())


func _criar_chao_e_estradas() -> void:
	var chao := PlaneMesh.new()
	chao.size = Vector2(300, 330)
	_malha(chao, Vector3(0, 0, -45), _m["chao"])
	var forma_chao := WorldBoundaryShape3D.new()
	var colisao_chao := CollisionShape3D.new()
	colisao_chao.shape = forma_chao
	_corpo.add_child(colisao_chao)

	var rua := PlaneMesh.new()
	rua.size = Vector2(6, 117)
	_malha(rua, Vector3(0, 0.012, 14), _m["asfalto"])
	var faixa_mat := _mat_cor(Color(0.55, 0.48, 0.2), 0.8)
	var z := 70.0
	while z > -43.0:
		_caixa(Vector3(0, 0.016, z), Vector3(0.12, 0.004, 1.6), faixa_mat, false)
		z -= 4.0
	var rua_antena := PlaneMesh.new()
	rua_antena.size = Vector2(22, 5)
	_malha(rua_antena, Vector3(14, 0.013, -12.5), _m["asfalto"])


func _criar_limites() -> void:
	var invisivel := [
		[Vector3(0, 2, 73.5), Vector3(150, 4, 1)],
		[Vector3(0, 2, -160), Vector3(150, 4, 1)],
		[Vector3(-70, 2, -45), Vector3(1, 4, 240)],
		[Vector3(70, 2, -45), Vector3(1, 4, 240)],
	]
	for par in invisivel:
		_colisao_caixa(par[0], par[1])


func _criar_carro_e_placa() -> void:
	# Sedã dos anos 80: carroceria, cabine com para-brisa e vidro traseiro
	# inclinados, colunas, para-choques cromados, grade, rodas com calota,
	# frisos, maçanetas, retrovisores, antena e placas. A frente é o -Z.
	var cx := 1.6
	var cz := 62.0
	var lata: Material = _m["carro"]
	var vidro: Material = _m["vidro_escuro"]
	var cromo := _mat_cor(Color(0.75, 0.75, 0.78), 0.2, 0.9)
	var borracha := _mat_cor(Color(0.03, 0.03, 0.03), 0.8)
	_caixa(Vector3(cx, 0.55, cz), Vector3(1.76, 0.5, 4.2), lata, false)
	_caixa(Vector3(cx, 0.27, cz), Vector3(1.66, 0.1, 3.9), borracha, false)
	_caixa(Vector3(cx, 0.805, cz - 1.35), Vector3(1.66, 0.02, 1.2), lata, false)
	_caixa(Vector3(cx, 1.3, cz + 0.42), Vector3(1.42, 0.06, 1.18), lata, false)
	_caixa(Vector3(cx, 1.04, cz - 0.4), Vector3(1.4, 0.7, 0.03), vidro, false, Vector3(0.8, 0, 0))
	_caixa(Vector3(cx, 1.04, cz + 1.25), Vector3(1.4, 0.7, 0.03), vidro, false, Vector3(-0.8, 0, 0))
	_caixa(Vector3(cx, 0.6, cz - 2.11), Vector3(0.95, 0.2, 0.02), borracha, false)
	for k in 3:
		_caixa(Vector3(cx, 0.53 + k * 0.07, cz - 2.125), Vector3(0.93, 0.015, 0.01), cromo, false)
	_caixa(Vector3(cx, 0.36, cz - 2.14), Vector3(1.82, 0.12, 0.1), cromo, false)
	_caixa(Vector3(cx, 0.36, cz + 2.14), Vector3(1.82, 0.12, 0.1), cromo, false)
	_caixa(Vector3(cx, 0.47, cz - 2.13), Vector3(0.42, 0.12, 0.01), _m["branco"], false)
	_caixa(Vector3(cx, 0.5, cz + 2.12), Vector3(0.42, 0.13, 0.01), _m["branco"], false)
	_texto(Vector3(cx, 0.5, cz + 2.13), "GZT-1994", 26, Color(0.05, 0.05, 0.05), 0.0, 0.0045)
	_cilindro(Vector3(cx - 0.75, 1.15, cz - 1.7), 0.004, 0.006, 0.9, _m["metal_escuro"], 4)
	_colisao_caixa(Vector3(cx, 0.7, cz), Vector3(1.9, 1.4, 4.3))
	for lado in [-1.0, 1.0]:
		var x: float = cx + 0.715 * lado
		_caixa(Vector3(x, 1.05, cz + 0.42), Vector3(0.03, 0.42, 1.28), vidro, false)
		_caixa(Vector3(x, 1.05, cz + 0.42), Vector3(0.05, 0.46, 0.07), lata, false)
		_caixa(Vector3(cx + 0.885 * lado, 0.6, cz), Vector3(0.02, 0.05, 3.9), borracha, false)
		for z in [-0.62, 0.42, 1.38]:
			_caixa(Vector3(cx + 0.882 * lado, 0.6, cz + z), Vector3(0.01, 0.48, 0.015), borracha, false)
		for z in [0.1, 1.1]:
			_caixa(Vector3(cx + 0.89 * lado, 0.72, cz + z), Vector3(0.02, 0.03, 0.13), cromo, false)
		_caixa(Vector3(cx + 0.95 * lado, 0.96, cz - 0.5), Vector3(0.1, 0.08, 0.05), borracha, false)
		for frente in [-1.0, 1.0]:
			var roda := Vector3(cx + 0.86 * lado, 0.32, cz + 1.35 * frente)
			_cilindro(roda, 0.32, 0.32, 0.22, _m["pneu"], 14, Vector3(0, 0, PI / 2.0))
			_cilindro(roda + Vector3(0.02 * lado, 0, 0), 0.19, 0.19, 0.22, cromo, 12, Vector3(0, 0, PI / 2.0))
			_cilindro(roda + Vector3(0.03 * lado, 0, 0), 0.07, 0.07, 0.22, borracha, 8, Vector3(0, 0, PI / 2.0))
		_caixa(Vector3(cx + 0.6 * lado, 0.62, cz - 2.11), Vector3(0.35, 0.14, 0.04), _m["lampada"], false)
		_caixa(Vector3(cx + 0.6 * lado, 0.62, cz - 2.095), Vector3(0.39, 0.18, 0.03), cromo, false)
		_caixa(Vector3(cx + 0.65 * lado, 0.65, cz + 2.1), Vector3(0.3, 0.12, 0.04), _m["vermelho_luz"], false)
		_caixa(Vector3(cx + 0.65 * lado, 0.53, cz + 2.1), Vector3(0.3, 0.06, 0.04), _m["laranja_luz"], false)
		var farol := SpotLight3D.new()
		farol.position = Vector3(cx + 0.6 * lado, 0.65, cz - 2.2)
		farol.rotation = Vector3(-0.07, 0, 0)
		farol.light_color = Color(1.0, 0.9, 0.7)
		farol.light_energy = 2.2
		farol.spot_range = 22.0
		farol.spot_angle = 22.0
		farol.light_volumetric_fog_energy = 1.0
		add_child(farol)
	_interativo("carro", Vector3(cx - 0.6, 1.0, cz - 0.5), "Olhar o carro", 3.0)

	var placa := Vector3(-4.2, 0, 54)
	for lado in [-1.0, 1.0]:
		_caixa(placa + Vector3(0.9 * lado, 0.9, 0), Vector3(0.08, 1.8, 0.08), _m["metal"], true)
	_caixa(placa + Vector3(0, 1.75, 0), Vector3(2.3, 1.15, 0.06), _m["placa_verde"], false)
	_texto(placa + Vector3(0, 1.75, 0.04), "BEM-VINDO A\nSERRA FRIA\n1.140 m    2.030 hab.", 40, Color(0.9, 0.92, 0.88), 0.0, 0.0075)
	_interativo("placa", placa + Vector3(0, 1.6, 0), "Ler a placa", 2.6)


func _criar_postes() -> void:
	var lugares := [
		Vector2(3.6, 55), Vector2(-3.6, 40), Vector2(3.6, 25), Vector2(-3.6, 10),
		Vector2(3.6, -5), Vector2(-3.6, -20), Vector2(3.6, -35), Vector2(14, -15.6),
	]
	for i in lugares.size():
		var p: Vector2 = lugares[i]
		var lado := -signf(p.x) if absf(p.x) > 0.1 else 0.0
		if i == lugares.size() - 1:
			lado = 0.0
		var luz := _poste(Vector3(p.x, 0, p.y), lado)
		if i == 5:
			_piscar(luz, 0.12)


func _poste(base: Vector3, lado: float) -> OmniLight3D:
	_cilindro(base + Vector3(0, 2.1, 0), 0.06, 0.08, 4.2, _m["metal_escuro"], 6)
	_colisao_caixa(base + Vector3(0, 2.0, 0), Vector3(0.2, 4.0, 0.2))
	var ponta := base + Vector3(lado * 0.9, 4.15, 0)
	_caixa(base + Vector3(lado * 0.45, 4.2, 0), Vector3(absf(lado) * 0.9 + 0.08, 0.06, 0.06), _m["metal_escuro"], false)
	_caixa(ponta, Vector3(0.4, 0.12, 0.25), _m["lampada"], false)
	var luz := _luz(ponta - Vector3(0, 0.2, 0), Color(1.0, 0.76, 0.48), 1.8, 11.0)
	luz.light_volumetric_fog_energy = 1.4
	return luz


func _criar_casas() -> void:
	var casas := [
		# centro x, centro z, largura x, fundo z, altura, janelas acesas
		[12.0, 30.0, 8.0, 7.0, 3.2, [true, false]],
		[13.0, 3.0, 7.0, 7.0, 3.0, [false, true]],
		[-13.0, -2.0, 8.0, 6.0, 3.0, [true, false]],
		[-12.0, 42.0, 7.0, 6.0, 3.1, [false, false]],
	]
	for c in casas:
		var cx: float = c[0]
		var cz: float = c[1]
		var largura: float = c[2]
		var fundo: float = c[3]
		var altura: float = c[4]
		_caixa(Vector3(cx, altura / 2.0, cz), Vector3(largura, altura, fundo), _m["parede_casa"])
		var telhado := PrismMesh.new()
		telhado.size = Vector3(fundo + 0.8, 1.4, largura + 0.8)
		_malha(telhado, Vector3(cx, altura + 0.7, cz), _m["telhado"], Vector3(0, PI / 2.0, 0))
		# A fachada fica virada para a rua (x = 0).
		var normal := Vector3(-signf(cx), 0, 0)
		var face := cx - signf(cx) * largura / 2.0
		var acesas: Array = c[5]
		_janela(Vector3(face, 1.6, cz - fundo * 0.25), normal, 1.2, 1.0, acesas[0], false)
		_janela(Vector3(face, 1.6, cz + fundo * 0.25), normal, 1.2, 1.0, acesas[1], false)
		_caixa(Vector3(face + normal.x * 0.11, 1.05, cz), Vector3(0.04, 2.1, 1.0), _m["madeira_escura"], false)
		# Detalhes: barrado de pedra, batente da porta, degrau, maçaneta e chaminé.
		_caixa(Vector3(cx, 0.2, cz), Vector3(largura + 0.08, 0.4, fundo + 0.08), _m["pedra"], false)
		_caixa(Vector3(face + normal.x * 0.12, 2.15, cz), Vector3(0.06, 0.1, 1.2), _m["madeira"], false)
		for lado_porta in [-1.0, 1.0]:
			_caixa(Vector3(face + normal.x * 0.12, 1.05, cz + 0.55 * lado_porta), Vector3(0.06, 2.1, 0.1), _m["madeira"], false)
		_caixa(Vector3(face + normal.x * 0.45, 0.08, cz), Vector3(0.6, 0.16, 1.4), _m["pedra"], false)
		_esfera(Vector3(face + normal.x * 0.15, 1.0, cz + 0.32), 0.035, _m["metal"], 6)
		_caixa(Vector3(cx + largura * 0.22, altura + 1.1, cz + fundo * 0.22), Vector3(0.5, 1.8, 0.5), _m["pedra"])
		_caixa(Vector3(cx + largura * 0.22, altura + 2.02, cz + fundo * 0.22), Vector3(0.6, 0.08, 0.6), _m["metal_escuro"], false)
		if acesas[0]:
			_luz(Vector3(face + normal.x * 1.2, 1.8, cz - fundo * 0.25), Color(1.0, 0.75, 0.45), 0.6, 4.0)

	# Capela com cruz, perto da saída da cidade.
	var capela := Vector3(-13.0, 0, -28.0)
	_caixa(capela + Vector3(0, 2.5, 0), Vector3(5.0, 5.0, 8.0), _m["parede_casa"])
	var telhado_capela := PrismMesh.new()
	telhado_capela.size = Vector3(8.6, 2.2, 5.6)
	_malha(telhado_capela, capela + Vector3(0, 6.1, 0), _m["telhado"], Vector3(0, PI / 2.0, 0))
	_caixa(capela + Vector3(2.0, 4.0, 0), Vector3(1.6, 8.0, 1.6), _m["parede_casa"])
	_caixa(capela + Vector3(2.85, 9.0, 0), Vector3(0.12, 2.0, 0.12), _m["metal_escuro"], false)
	_caixa(capela + Vector3(2.85, 9.4, 0), Vector3(0.12, 0.12, 1.0), _m["metal_escuro"], false)
	_caixa(capela + Vector3(2.52, 1.3, 0), Vector3(0.04, 2.6, 1.4), _m["madeira_escura"], false)
	_janela(capela + Vector3(2.5, 3.2, -2.5), Vector3(1, 0, 0), 0.7, 1.4, false, false)
	_janela(capela + Vector3(2.5, 3.2, 2.5), Vector3(1, 0, 0), 0.7, 1.4, false, false)


func _criar_cafe() -> void:
	var x0 := -20.0
	var z0 := 13.5
	var x1 := -6.0
	var z1 := 22.5
	_predio(x0, z0, x1, z1, 3.4, _m["parede_cafe"], _m["piso_xadrez"], "leste", 4.5, 1.6)
	for z in [15.2, 20.8]:
		_janela(Vector3(x1, 1.6, z), Vector3(1, 0, 0), 2.2, 1.2, true)
	for x in [-17.0, -13.0, -9.0]:
		_janela(Vector3(x, 1.7, z1), Vector3(0, 0, 1), 2.0, 1.1, true)
	_texto(Vector3(x1 + 0.16, 2.85, 18.0), "CAFÉ DA SERRA", 64, Color(1.0, 0.35, 0.55), PI / 2.0, 0.009)
	_texto(Vector3(x1 + 0.16, 2.0, 20.8), "ABERTO", 40, Color(0.35, 1.0, 0.45), PI / 2.0, 0.008)
	_luz(Vector3(x1 + 1.0, 2.8, 18.0), Color(1.0, 0.3, 0.5), 1.6, 7.0)
	_luz(Vector3(x1 + 1.5, 1.6, 15.2), Color(1.0, 0.75, 0.45), 0.8, 5.0)
	_luz(Vector3(x1 + 1.5, 1.6, 20.8), Color(1.0, 0.75, 0.45), 0.8, 5.0)

	for x in [-17.0, -13.0, -9.0]:
		var luz := _luz(Vector3(x, 3.05, 18.0), Color(1.0, 0.84, 0.62), 1.1, 7.5)
		if x == -9.0:
			_piscar(luz, 0.05)
		_cilindro(Vector3(x, 3.3, 18.0), 0.18, 0.25, 0.12, _m["lampada"], 8)

	# Balcão, prateleira e cafeteira.
	_caixa(Vector3(-13.5, 0.5, 15.6), Vector3(9.0, 1.0, 0.8), _m["madeira"])
	_caixa(Vector3(-13.5, 1.03, 15.6), Vector3(9.2, 0.06, 1.0), _m["balcao"], false)
	_caixa(Vector3(-13.5, 1.7, 13.75), Vector3(8.0, 0.05, 0.3), _m["madeira_escura"], false)
	_caixa(Vector3(-17.0, 1.25, 13.85), Vector3(0.6, 0.6, 0.5), _m["metal"], false)
	for i in 12:
		var cor := Color.from_hsv(_rng.randf(), 0.5, 0.35)
		_cilindro(Vector3(-16.5 + i * 0.55, 1.88, 13.75), 0.04, 0.05, 0.3, _mat_cor(cor, 0.2), 6)

	# Banquetas.
	for x in [-17.0, -15.5, -14.0, -12.5, -11.0, -9.5]:
		_cilindro(Vector3(x, 0.37, 16.6), 0.04, 0.05, 0.74, _m["metal"], 6)
		_cilindro(Vector3(x, 0.76, 16.6), 0.22, 0.22, 0.08, _m["estofado"], 10)
		_colisao_caixa(Vector3(x, 0.4, 16.6), Vector3(0.4, 0.8, 0.4))

	# Mesas com bancos estofados encostadas na parede sul.
	for bx in [-17.0, -13.0, -9.0]:
		_caixa(Vector3(bx, 0.77, 21.6), Vector3(0.8, 0.05, 1.5), _m["branco"], false)
		_cilindro(Vector3(bx, 0.38, 21.6), 0.05, 0.08, 0.76, _m["metal"], 6)
		for lado in [-1.0, 1.0]:
			_caixa(Vector3(bx + 0.75 * lado, 0.24, 21.6), Vector3(0.5, 0.48, 1.5), _m["estofado"], false)
			_caixa(Vector3(bx + 0.97 * lado, 0.75, 21.6), Vector3(0.08, 0.6, 1.5), _m["estofado"], false)
		_colisao_caixa(Vector3(bx, 0.5, 21.65), Vector3(2.1, 1.0, 1.6))

	# Jukebox com luz colorida.
	_caixa(Vector3(-19.55, 0.8, 19.4), Vector3(0.7, 1.6, 1.0), _m["madeira_escura"])
	_caixa(Vector3(-19.5, 1.5, 19.4), Vector3(0.74, 0.3, 0.92), _m["laranja_luz"], false)
	_caixa(Vector3(-19.18, 1.0, 19.4), Vector3(0.04, 0.5, 0.6), _m["vidro_escuro"], false)
	_luz(Vector3(-18.9, 1.5, 19.4), Color(1.0, 0.5, 0.2), 0.7, 3.5)
	_interativo("jukebox", Vector3(-19.4, 1.2, 19.4), "Olhar a jukebox", 2.6)

	# Cartaz de desaparecida, perto da porta.
	_caixa(Vector3(-7.4, 1.6, 22.38), Vector3(0.62, 0.86, 0.01), _m["papel"], false)
	_caixa(Vector3(-7.4, 1.55, 22.37), Vector3(0.3, 0.36, 0.01), _m["preto"], false)
	_texto(Vector3(-7.4, 1.92, 22.36), "DESAPARECIDA", 24, Color(0.5, 0.05, 0.05), PI, 0.006)
	_interativo("cartaz", Vector3(-7.4, 1.6, 22.3), "Ler o cartaz", 2.6)

	# Relógio parado na parede norte.
	_cilindro(Vector3(-15.5, 2.55, 13.63), 0.22, 0.22, 0.04, _m["branco"], 16, Vector3(PI / 2.0, 0, 0))
	_caixa(Vector3(-15.5 + 0.06, 2.55 - 0.07, 13.66), Vector3(0.025, 0.2, 0.01), _m["preto"], false, Vector3(0, 0, 0.6))
	_caixa(Vector3(-15.5 + 0.02, 2.55 - 0.09, 13.67), Vector3(0.02, 0.18, 0.01), _m["preto"], false, Vector3(0, 0, -2.9))
	_interativo("relogio", Vector3(-15.5, 2.55, 13.7), "Olhar o relógio", 6.0)

	# Xícara de café e torta no balcão.
	_cilindro(Vector3(-12.6, 1.075, 15.45), 0.11, 0.11, 0.015, _m["branco"], 12)
	_cilindro(Vector3(-12.6, 1.12, 15.45), 0.045, 0.04, 0.08, _m["branco"], 10)
	_interativo("cafe", Vector3(-12.6, 1.12, 15.45), "Tomar o café", 2.4)
	_cilindro(Vector3(-15.0, 1.1, 15.45), 0.17, 0.17, 0.07, _mat_cor(Color(0.85, 0.7, 0.35)), 12)
	_cilindro(Vector3(-15.0, 1.14, 15.45), 0.16, 0.16, 0.01, _mat_cor(Color(0.55, 0.1, 0.12)), 12)
	_interativo("torta", Vector3(-15.0, 1.12, 15.45), "Olhar a torta", 2.4)

	# Personagens.
	var marta := Personagem.new()
	marta.montar({"roupa": Color(0.55, 0.2, 0.25), "cabelo": Color(0.3, 0.3, 0.3), "avental": true, "coque": true, "pele": Color(0.72, 0.55, 0.43), "fase": 0.5, "acao": "limpar"})
	marta.position = Vector3(-13.5, 0, 14.75)
	marta.rotation.y = PI
	add_child(marta)
	personagens["marta"] = marta
	_interativo("marta", Vector3(-13.4, 1.6, 14.7), "Falar com Dona Marta", 2.7)

	var delegado := Personagem.new()
	delegado.montar({"roupa": Color(0.3, 0.27, 0.2), "calca": Color(0.18, 0.16, 0.12), "sentado": true, "chapeu": true, "distintivo": true, "bigode": true, "cabelo": Color(0.1, 0.08, 0.06), "pele": Color(0.62, 0.45, 0.34), "fase": 1.3, "acao": "cafe"})
	delegado.position = Vector3(-11.0, 0.16, 16.6)
	add_child(delegado)
	personagens["delegado"] = delegado
	_interativo("delegado", Vector3(-11.0, 1.55, 16.6), "Falar com o delegado", 2.4)

	var joaquim := Personagem.new()
	joaquim.montar({"roupa": Color(0.25, 0.3, 0.38), "cabelo": Color(0.75, 0.75, 0.72), "sentado": true, "dormindo": true, "barba": true, "fase": 2.0})
	joaquim.position = Vector3(-17.72, -0.14, 21.6)
	joaquim.rotation.y = -PI / 2.0
	add_child(joaquim)
	personagens["joaquim"] = joaquim
	_interativo("joaquim", Vector3(-17.0, 0.95, 21.6), "Acordar o senhor", 2.8)


func _criar_radio() -> void:
	var x0 := 25.0
	var z0 := -17.5
	var x1 := 31.0
	var z1 := -12.5
	_predio(x0, z0, x1, z1, 3.2, _m["parede_radio"], _m["madeira_escura"], "oeste", 2.5, 1.3)
	_janela(Vector3(28.0, 1.7, z1), Vector3(0, 0, 1), 1.4, 0.9, true)
	_texto(Vector3(x0 - 0.13, 2.75, -15.0), "RÁDIO SERRA FM 87,9", 48, Color(0.92, 0.92, 0.95), -PI / 2.0, 0.008)
	_caixa(Vector3(x0 - 0.3, 2.45, -15.0), Vector3(0.2, 0.08, 0.3), _m["lampada"], false)
	_luz(Vector3(x0 - 0.8, 2.3, -15.0), Color(1.0, 0.85, 0.6), 0.9, 6.0)

	var luz_interna := _luz(Vector3(28.0, 2.9, -15.0), Color(0.78, 0.88, 1.0), 1.0, 7.0)
	_piscar(luz_interna, 0.04)
	_caixa(Vector3(28.0, 3.1, -15.0), Vector3(1.2, 0.06, 0.2), _m["lampada"], false)

	# Mesa do transmissor com mostradores acesos.
	_caixa(Vector3(30.45, 0.55, -15.0), Vector3(0.9, 1.1, 3.0), _m["metal"])
	_caixa(Vector3(30.65, 1.35, -15.0), Vector3(0.5, 0.55, 2.8), _m["metal_escuro"], false, Vector3(0, 0, 0.35))
	for i in 7:
		var z := -16.2 + i * 0.4
		_caixa(Vector3(30.4, 1.35 + (i % 2) * 0.12, z), Vector3(0.04, 0.07, 0.12), _m["verde_luz"] if i % 3 else _m["laranja_luz"], false)
	_caixa(Vector3(30.36, 1.55, -15.0), Vector3(0.04, 0.16, 0.6), _m["laranja_luz"], false)
	_cilindro(Vector3(29.6, 0.6, -14.2), 0.02, 0.1, 1.2, _m["metal_escuro"], 6)
	_esfera(Vector3(29.6, 1.25, -14.2), 0.07, _m["metal_escuro"], 6)
	_caixa(Vector3(29.3, 0.45, -15.4), Vector3(0.5, 0.06, 0.5), _m["estofado"], false)
	_interativo("transmissor", Vector3(30.3, 1.2, -15.0), "Ligar o transmissor", 2.5)

	# Estante de fitas.
	_caixa(Vector3(27.5, 0.9, -17.2), Vector3(3.0, 1.8, 0.35), _m["madeira_escura"])
	for i in 40:
		var col := i % 20
		var linha := i / 20
		var cor := Color.from_hsv(_rng.randf(), 0.4, 0.4)
		_caixa(Vector3(26.2 + col * 0.13, 0.75 + linha * 0.6, -17.0), Vector3(0.1, 0.18, 0.05), _mat_cor(cor), false)

	# Antena: torre de treliça unida numa malha só, com luzes vermelhas.
	var base := Vector3(34.5, 0, -19.0)
	var altura := 27.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cantos := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	var niveis := 9
	for n in niveis:
		var y0 := altura * n / niveis
		var y1 := altura * (n + 1) / niveis
		var r0 := lerpf(1.3, 0.25, float(n) / niveis)
		var r1 := lerpf(1.3, 0.25, float(n + 1) / niveis)
		for k in 4:
			var c0: Vector2 = cantos[k]
			var c1: Vector2 = cantos[(k + 1) % 4]
			var a0 := Vector3(c0.x * r0, y0, c0.y * r0)
			var a1 := Vector3(c0.x * r1, y1, c0.y * r1)
			var b0 := Vector3(c1.x * r0, y0, c1.y * r0)
			var b1 := Vector3(c1.x * r1, y1, c1.y * r1)
			_viga(st, a0, a1, 0.09)
			_viga(st, a1, b1, 0.05)
			_viga(st, a0, b1, 0.04)
	st.generate_normals()
	var torre := st.commit()
	var no_torre := _malha(torre, base, _m["metal"])
	no_torre.name = "Antena"
	_colisao_caixa(base + Vector3(0, 2.0, 0), Vector3(2.8, 4.0, 2.8))
	for y in [altura + 0.3, altura * 0.55]:
		var bulbo := _esfera(base + Vector3(0, y, 0), 0.22, _m["vermelho_luz"], 8)
		var luz := _luz(base + Vector3(0, y, 0), Color(1.0, 0.1, 0.05), 3.0, 30.0)
		_antena.append(bulbo)
		_antena.append(luz)


## Acrescenta uma viga (caixa alongada) de a até b na malha da torre.
func _viga(st: SurfaceTool, a: Vector3, b: Vector3, espessura: float) -> void:
	var eixo := b - a
	var comprimento := eixo.length()
	var y := eixo / comprimento
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(espessura, comprimento, espessura)
	st.append_from(caixa, 0, Transform3D(Basis(x, y, z), (a + b) / 2.0))


func _criar_ponte_e_rio() -> void:
	var agua := PlaneMesh.new()
	agua.size = Vector2(300, 9)
	var mat_agua := ShaderMaterial.new()
	mat_agua.shader = SHADER_AGUA
	_malha(agua, Vector3(0, 0.03, -50), mat_agua, Vector3.ZERO, false)
	for z in [-45.3, -54.7]:
		_caixa(Vector3(0, 0.08, z), Vector3(300, 0.2, 0.7), _m["terra"], false)
		for i in 40:
			var x := _rng.randf_range(-60, 60)
			if absf(x) < 3.0:
				continue
			var pedra := _esfera(Vector3(x, 0.1, z + _rng.randf_range(-0.4, 0.4)), _rng.randf_range(0.2, 0.5), _m["pedra"], 5)
			pedra.scale = Vector3(1.0, 0.5, 0.8)
	# Paredes invisíveis nas margens, com vão só na ponte.
	for z in [-45.6, -54.4]:
		_colisao_caixa(Vector3(-76.05, 1.5, z), Vector3(147.9, 3.0, 0.4))
		_colisao_caixa(Vector3(76.05, 1.5, z), Vector3(147.9, 3.0, 0.4))

	# Tabuleiro e rampas (a ponte sobe 60 cm).
	_caixa(Vector3(0, 0.5, -50), Vector3(4.0, 0.2, 10.0), _m["madeira"])
	var angulo := atan2(0.6, 3.0)
	var comprimento := sqrt(9.0 + 0.36)
	var meia := 0.1
	_caixa(Vector3(0, 0.3 - cos(angulo) * meia, -43.5 - sin(angulo) * meia), Vector3(4.0, 0.2, comprimento), _m["madeira"], true, Vector3(angulo, 0, 0))
	_caixa(Vector3(0, 0.3 - cos(angulo) * meia, -56.5 + sin(angulo) * meia), Vector3(4.0, 0.2, comprimento), _m["madeira"], true, Vector3(-angulo, 0, 0))
	for lado in [-1.0, 1.0]:
		var z := -45.0
		while z >= -55.0:
			_caixa(Vector3(1.95 * lado, 1.1, z), Vector3(0.1, 1.0, 0.1), _m["madeira_escura"], false)
			z -= 2.0
		_caixa(Vector3(1.95 * lado, 1.55, -50.0), Vector3(0.08, 0.08, 10.2), _m["madeira_escura"], false)
		_caixa(Vector3(1.95 * lado, 1.1, -50.0), Vector3(0.06, 0.06, 10.2), _m["madeira_escura"], false)
		_colisao_caixa(Vector3(2.05 * lado, 1.2, -50.0), Vector3(0.15, 2.4, 16.0))
		for z_pilar in [-45.5, -54.5]:
			_caixa(Vector3(1.7 * lado, -0.2, z_pilar), Vector3(0.4, 1.2, 0.4), _m["pedra"], false)

	# Poste com mau contato na ponta norte: "perto da luz que pisca".
	_cilindro(Vector3(2.2, 2.6, -54.0), 0.05, 0.07, 4.0, _m["metal_escuro"], 6)
	_caixa(Vector3(1.8, 4.6, -54.0), Vector3(0.9, 0.06, 0.06), _m["metal_escuro"], false)
	_caixa(Vector3(1.4, 4.55, -54.0), Vector3(0.35, 0.1, 0.22), _m["lampada"], false)
	var luz_ponte := _luz(Vector3(1.4, 4.35, -54.0), Color(1.0, 0.78, 0.5), 1.6, 10.0)
	luz_ponte.light_volumetric_fog_energy = 1.5
	_piscar(luz_ponte, 0.2)

	# A fita da Lúcia, encostada na grade.
	_no_fita = Node3D.new()
	_no_fita.position = Vector3(1.45, 0.62, -53.4)
	add_child(_no_fita)
	var fita := MeshInstance3D.new()
	var caixa_fita := BoxMesh.new()
	caixa_fita.size = Vector3(0.11, 0.025, 0.07)
	fita.mesh = caixa_fita
	fita.material_override = _m["preto"]
	_no_fita.add_child(fita)
	var etiqueta := MeshInstance3D.new()
	var caixa_etiqueta := BoxMesh.new()
	caixa_etiqueta.size = Vector3(0.08, 0.004, 0.03)
	etiqueta.mesh = caixa_etiqueta
	etiqueta.material_override = _mat_emissivo(Color(0.9, 0.88, 0.8), 0.4)
	etiqueta.position = Vector3(0, 0.014, 0)
	_no_fita.add_child(etiqueta)
	_interativo("fita", Vector3(1.45, 0.7, -53.4), "Pegar a fita", 3.0, false)

	# Placa do começo da trilha.
	var placa := Vector3(2.6, 0, -59.5)
	_caixa(placa + Vector3(0, 0.8, 0), Vector3(0.1, 1.6, 0.1), _m["madeira_escura"], true)
	_caixa(placa + Vector3(0, 1.5, 0), Vector3(1.4, 0.45, 0.05), _m["madeira"], false)
	_texto(placa + Vector3(0, 1.5, 0.03), "← LAGO DO ELIAS  300 m", 32, Color(0.9, 0.85, 0.7), 0.0, 0.0065)


func _criar_trilha() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in TRILHA.size() - 1:
		var a: Vector2 = TRILHA[i]
		var b: Vector2 = TRILHA[i + 1]
		var lateral := (b - a).normalized().orthogonal() * 1.15
		var pa := Vector3(a.x + lateral.x, 0.015, a.y + lateral.y)
		var pb := Vector3(a.x - lateral.x, 0.015, a.y - lateral.y)
		var pc := Vector3(b.x + lateral.x, 0.015, b.y + lateral.y)
		var pd := Vector3(b.x - lateral.x, 0.015, b.y - lateral.y)
		for v in [pa, pc, pb, pb, pc, pd]:
			st.add_vertex(v)
		# Pedras na beira da trilha.
		for k in 3:
			var t := _rng.randf()
			var p := a.lerp(b, t)
			var lado := 1.0 if _rng.randf() < 0.5 else -1.0
			var pos := p + lateral * lado * _rng.randf_range(1.2, 1.7)
			var pedra := _esfera(Vector3(pos.x, 0.08, pos.y), _rng.randf_range(0.15, 0.35), _m["pedra"], 5)
			pedra.scale = Vector3(1.0, 0.6, 0.9)
	var malha := st.commit()
	var no := _malha(malha, Vector3.ZERO, _m["terra"], Vector3.ZERO, false)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Um tronco caído na beira do caminho.
	_cilindro(Vector3(-4.0, 0.25, -71.0), 0.25, 0.3, 5.0, _m["tronco"], 7, Vector3(PI / 2.0, 0.8, 0))


func _distancia_trilha(p: Vector2) -> float:
	var menor := INF
	for i in TRILHA.size() - 1:
		var a: Vector2 = TRILHA[i]
		var b: Vector2 = TRILHA[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		menor = minf(menor, p.distance_to(a + ab * t))
	return menor


func _criar_cabana_e_lago() -> void:
	var x0 := -26.0
	var z0 := -123.0
	var x1 := -19.0
	var z1 := -117.0
	_predio(x0, z0, x1, z1, 2.7, _m["madeira_escura"], _m["madeira"], "leste", 3.0, 1.2)
	# Por fora é uma cabana comum, mas as janelas e a fresta da porta vazam
	# uma luz vermelha. Por dentro, ela vira o quarto das cortinas.
	var vermelho_janela := _mat_emissivo(Color(0.9, 0.05, 0.04), 2.2)
	_caixa(Vector3(x0 - 0.12, 1.5, -120.0), Vector3(0.04, 0.8, 1.0), vermelho_janela, false)
	_caixa(Vector3(x1 + 0.12, 1.5, -121.8), Vector3(0.04, 0.7, 0.8), vermelho_janela, false)
	_caixa(Vector3(x1 + 0.03, 1.12, -120.0), Vector3(0.1, 2.24, 1.2), _m["madeira"])
	_caixa(Vector3(x1 + 0.09, 1.1, -119.62), Vector3(0.05, 0.05, 0.05), _m["metal"], false)
	_caixa(Vector3(x1 + 0.09, 0.02, -120.0), Vector3(0.03, 0.03, 1.1), vermelho_janela, false)
	_luz(Vector3(x1 + 0.9, 1.4, -121.8), Color(1.0, 0.1, 0.06), 1.1, 4.5)
	_luz(Vector3(x1 + 0.6, 0.3, -120.0), Color(1.0, 0.1, 0.06), 0.6, 2.5)
	_interativo("porta_cabana", Vector3(x1 + 0.1, 1.3, -120.0), "Entrar na cabana", 2.8)

	# Lago.
	var lago := CylinderMesh.new()
	lago.top_radius = RAIO_LAGO
	lago.bottom_radius = RAIO_LAGO
	lago.height = 0.04
	lago.radial_segments = 28
	var mat_agua := ShaderMaterial.new()
	mat_agua.shader = SHADER_AGUA
	mat_agua.set_shader_parameter("velocidade", 0.05)
	_malha(lago, Vector3(CENTRO_LAGO.x, 0.03, CENTRO_LAGO.y), mat_agua, Vector3.ZERO, false)
	var forma := CylinderShape3D.new()
	forma.radius = RAIO_LAGO - 0.5
	forma.height = 4.0
	var colisao := CollisionShape3D.new()
	colisao.shape = forma
	colisao.position = Vector3(CENTRO_LAGO.x, 2.0, CENTRO_LAGO.y)
	_corpo.add_child(colisao)
	for i in 36:
		var a := TAU * i / 36.0
		var p := CENTRO_LAGO + Vector2(cos(a), sin(a)) * (RAIO_LAGO + _rng.randf_range(0.0, 0.6))
		var pedra := _esfera(Vector3(p.x, 0.08, p.y), _rng.randf_range(0.2, 0.5), _m["pedra"], 5)
		pedra.scale = Vector3(1.0, 0.5, 0.9)


# ------------------------------------------------------ quarto das cortinas

## O lado de dentro da cabana: um corredor e uma sala fechados por cortinas
## de veludo vermelho (malha gerada com dobras), piso em zigue-zague preto e
## branco (shader), poltronas, abajures de pé, uma estátua sem rosto e a mesa
## com o gravador. Corredor: x 98,75 a 101,25 e z -100 a -108.
## Sala: x 94 a 106 e z -108 a -122.
func _criar_quarto() -> void:
	var m_cortina := ShaderMaterial.new()
	m_cortina.shader = SHADER_CORTINA
	var m_piso := ShaderMaterial.new()
	m_piso.shader = SHADER_PISO
	var m_teto := _mat_cor(Color(0.035, 0.008, 0.01), 1.0)
	var m_veludo := _mat_cor(Color(0.3, 0.03, 0.04), 0.75)
	var m_marmore := _mat_cor(Color(0.78, 0.76, 0.72), 0.3)
	var m_dourado := _mat_cor(Color(0.55, 0.42, 0.18), 0.35, 0.8)
	var m_laca := _mat_cor(Color(0.06, 0.035, 0.03), 0.15)
	_m_cupula = _mat_emissivo(Color(1.0, 0.82, 0.58), 1.3)

	var piso_corredor := PlaneMesh.new()
	piso_corredor.size = Vector2(2.5, 8.0)
	_malha(piso_corredor, Vector3(100, 0.006, -104), m_piso)
	var piso_sala := PlaneMesh.new()
	piso_sala.size = Vector2(12, 14)
	_malha(piso_sala, Vector3(100, 0.006, -115), m_piso)
	_caixa(Vector3(100, 3.35, -104), Vector3(2.7, 0.1, 8.2), m_teto, false)
	_caixa(Vector3(100, 4.35, -115), Vector3(12.4, 0.1, 14.4), m_teto, false)
	_caixa(Vector3(100, 3.85, -108.0), Vector3(2.6, 1.0, 0.12), m_veludo, false)

	# Cada cortina: início, fim, direção para dentro do quarto e altura.
	var paredes := [
		[Vector2(98.75, -100.0), Vector2(98.75, -108.0), Vector2(1, 0), 3.3],
		[Vector2(101.25, -100.0), Vector2(101.25, -108.0), Vector2(-1, 0), 3.3],
		[Vector2(98.75, -100.0), Vector2(101.25, -100.0), Vector2(0, -1), 3.3],
		[Vector2(94.0, -108.0), Vector2(94.0, -122.0), Vector2(1, 0), 4.3],
		[Vector2(106.0, -108.0), Vector2(106.0, -122.0), Vector2(-1, 0), 4.3],
		[Vector2(94.0, -122.0), Vector2(106.0, -122.0), Vector2(0, 1), 4.3],
		[Vector2(94.0, -108.0), Vector2(98.75, -108.0), Vector2(0, -1), 4.3],
		[Vector2(101.25, -108.0), Vector2(106.0, -108.0), Vector2(0, -1), 4.3],
	]
	for p in paredes:
		var a: Vector2 = p[0]
		var b: Vector2 = p[1]
		var n: Vector2 = p[2]
		_cortina(a, b, n, p[3], m_cortina)
		# Parede invisível logo atrás da cortina.
		var centro := (a + b) / 2.0 - n * 0.2
		var ao_longo_de_x := absf(a.y - b.y) < 0.01
		var tamanho := Vector3(absf(b.x - a.x) + 0.4, 4.4, 0.3) if ao_longo_de_x else Vector3(0.3, 4.4, absf(b.y - a.y) + 0.4)
		_colisao_caixa(Vector3(centro.x, 2.2, centro.y), tamanho)

	# Mesa redonda com o gravador, o rádio e, mais tarde, o revólver.
	var mesa := MESA_QUARTO
	_cilindro(mesa + Vector3(0, 0.72, 0), 0.5, 0.5, 0.04, m_laca, 16)
	_cilindro(mesa + Vector3(0, 0.36, 0), 0.04, 0.05, 0.7, m_dourado, 8)
	_cilindro(mesa + Vector3(0, 0.02, 0), 0.25, 0.28, 0.04, m_dourado, 12)
	_colisao_caixa(mesa + Vector3(0, 0.4, 0), Vector3(0.9, 0.8, 0.9))
	_caixa(mesa + Vector3(0.16, 0.775, 0.02), Vector3(0.28, 0.07, 0.16), _m["metal"], false)
	for dx in [-0.06, 0.06]:
		_cilindro(mesa + Vector3(0.16 + dx, 0.815, 0.02), 0.035, 0.035, 0.01, _m["preto"], 8)
	_interativo("gravador", mesa + Vector3(0.16, 0.8, 0.02), "Usar o gravador", 2.6)
	_caixa(mesa + Vector3(-0.2, 0.86, -0.14), Vector3(0.34, 0.24, 0.16), _m["madeira_escura"], false)
	_caixa(mesa + Vector3(-0.2, 0.88, -0.055), Vector3(0.16, 0.05, 0.01), _m["laranja_luz"], false)
	_interativo("radio_cabana", mesa + Vector3(-0.2, 0.88, -0.1), "Desligar o rádio", 2.6)
	_no_revolver = Node3D.new()
	_no_revolver.position = mesa + Vector3(-0.02, 0.755, 0.24)
	_no_revolver.rotation.y = 0.5
	add_child(_no_revolver)
	var m_arma := _mat_cor(Color(0.1, 0.1, 0.11), 0.3, 0.85)
	for peca in [[Vector3(0, 0.012, -0.1), Vector3(0.022, 0.022, 0.17)], [Vector3(0, 0.015, 0.0), Vector3(0.03, 0.05, 0.09)], [Vector3(0, 0.012, 0.08), Vector3(0.028, 0.03, 0.09)]]:
		var no_peca := MeshInstance3D.new()
		var caixa_peca := BoxMesh.new()
		caixa_peca.size = peca[1]
		no_peca.mesh = caixa_peca
		no_peca.position = peca[0]
		no_peca.material_override = m_arma
		_no_revolver.add_child(no_peca)
	var bilhete := MeshInstance3D.new()
	var papel := BoxMesh.new()
	papel.size = Vector3(0.12, 0.002, 0.16)
	bilhete.mesh = papel
	bilhete.position = Vector3(0.12, -0.003, 0.02)
	bilhete.material_override = _m["papel"]
	_no_revolver.add_child(bilhete)
	_no_revolver.visible = false
	_interativo("revolver", mesa + Vector3(-0.02, 0.77, 0.24), "Pegar o revólver", 2.6, false)

	_poltrona(Vector3(96.6, 0, -114.5), -PI / 2.0, m_veludo, m_dourado)
	_poltrona(Vector3(103.4, 0, -114.5), PI / 2.0, m_veludo, m_dourado)
	_poltrona(Vector3(100.0, 0, -120.3), PI, m_veludo, m_dourado)
	var cantos := [Vector3(95.0, 0, -109.0), Vector3(105.0, 0, -109.0), Vector3(95.0, 0, -121.0), Vector3(105.0, 0, -121.0)]
	for i in cantos.size():
		_abajur(cantos[i], i >= 2, m_dourado)
	_estatua(Vector3(97.3, 0, -121.2), m_marmore)

	# Mesinha com as fotos da antena, encostada na cortina da direita.
	var mesinha := Vector3(105.3, 0, -116.8)
	_caixa(mesinha + Vector3(0, 0.7, 0), Vector3(0.5, 0.04, 0.5), m_laca, false)
	_cilindro(mesinha + Vector3(0, 0.35, 0), 0.03, 0.03, 0.7, m_dourado, 6)
	_colisao_caixa(mesinha + Vector3(0, 0.4, 0), Vector3(0.55, 0.8, 0.55))
	for i in 3:
		var foto := _caixa(mesinha + Vector3(0.05, 0.8, -0.14 + i * 0.14), Vector3(0.01, 0.15, 0.12), _m["branco"], false)
		foto.rotation.z = 0.15
		var dentro := _caixa(mesinha + Vector3(0.043, 0.8, -0.14 + i * 0.14), Vector3(0.004, 0.11, 0.09), _m["preto"], false)
		dentro.rotation.z = 0.15
	_interativo("fotos", mesinha + Vector3(0, 0.85, 0), "Olhar as fotos", 2.6)

	var geral := _luz(Vector3(100, 3.9, -115), Color(1.0, 0.3, 0.25), 0.55, 14.0)
	_luzes_quarto.append(geral)
	_luzes_quarto.append(_luz(Vector3(100, 2.8, -103), Color(1.0, 0.35, 0.3), 0.6, 7.0))

	pontos["quarto_entrada"] = Vector3(100, 0, -100.9)
	pontos["elias_poltrona"] = Vector3(103.3, 0.5, -114.5)
	pontos["elias_escuro"] = Vector3(103.3, 0.8, -114.5)
	pontos["som_quarto"] = Vector3(100, 2.0, -116.0)
	pontos["som_radio_cabana"] = mesa + Vector3(-0.2, 0.9, -0.14)

	elias = Elias.new()
	elias.name = "Elias"
	add_child(elias)
	elias.pontos = [
		Vector3(96.2, 0, -110.4), Vector3(103.8, 0, -110.4), Vector3(95.8, 0, -117.6),
		Vector3(104.3, 0, -118.6), Vector3(101.8, 0, -120.4), Vector3(98.2, 0, -119.6),
	]


## Cortina com dobras: uma superfície que ondula (seno) ao longo da parede.
## A normal de cada vértice sai da derivada da onda, e a cor do vértice
## guarda se ele está numa dobra (escuro) ou numa crista (claro).
func _cortina(a: Vector2, b: Vector2, n: Vector2, altura: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d := b - a
	var comprimento := d.length()
	d /= comprimento
	var onda := 0.42
	var amplitude := 0.07
	var k := TAU / onda
	var colunas := int(ceil(comprimento / 0.06))
	var linhas := 6
	# O Godot desenha a face da frente quando os vértices vêm no sentido
	# horário. Visto de dentro do quarto, "s" cresce para a direita ou para a
	# esquerda conforme a parede, e a ordem dos vértices muda junto.
	var s_para_direita := d.dot(Vector2(n.y, -n.x)) > 0.0
	for i in colunas:
		var s0 := comprimento * i / colunas
		var s1 := comprimento * (i + 1) / colunas
		for j in linhas:
			var y0 := altura * j / linhas
			var y1 := altura * (j + 1) / linhas
			var cantos := [[s0, y0], [s1, y1], [s1, y0], [s0, y0], [s0, y1], [s1, y1]]
			if not s_para_direita:
				cantos = [[s0, y0], [s1, y0], [s1, y1], [s0, y0], [s1, y1], [s0, y1]]
			for c in cantos:
				var s: float = c[0]
				var desloc := amplitude * (1.0 + sin(k * s))
				var p := a + d * s + n * desloc
				var normal2 := (n - d * amplitude * k * cos(k * s)).normalized()
				var claro := 0.5 + 0.5 * sin(k * s)
				st.set_color(Color(claro, claro, claro))
				st.set_normal(Vector3(normal2.x, 0.0, normal2.y))
				st.add_vertex(Vector3(p.x, c[1], p.y))
	var no := _malha(st.commit(), Vector3.ZERO, mat, Vector3.ZERO, false)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Poltrona de veludo; a frente dela é o -Z local, girado por rot_y.
func _poltrona(pos: Vector3, rot_y: float, veludo: Material, pes: Material) -> void:
	var peca := Node3D.new()
	peca.position = pos
	peca.rotation.y = rot_y
	add_child(peca)
	var partes := [
		[Vector3(0, 0.25, 0), Vector3(0.8, 0.3, 0.7), veludo],
		[Vector3(0, 0.44, -0.02), Vector3(0.84, 0.12, 0.74), veludo],
		[Vector3(0, 0.88, 0.32), Vector3(0.86, 0.95, 0.16), veludo],
		[Vector3(-0.42, 0.62, 0.0), Vector3(0.14, 0.34, 0.76), veludo],
		[Vector3(0.42, 0.62, 0.0), Vector3(0.14, 0.34, 0.76), veludo],
	]
	for dx in [-0.33, 0.33]:
		for dz in [-0.28, 0.28]:
			partes.append([Vector3(dx, 0.05, dz), Vector3(0.05, 0.1, 0.05), pes])
	for parte in partes:
		var caixa := BoxMesh.new()
		caixa.size = parte[1]
		var no := MeshInstance3D.new()
		no.mesh = caixa
		no.position = parte[0]
		no.material_override = parte[2]
		peca.add_child(no)
	_colisao_caixa(pos + Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.85), Vector3(0, rot_y, 0))


func _abajur(pos: Vector3, sombra: bool, metal: Material) -> void:
	_cilindro(pos + Vector3(0, 0.02, 0), 0.18, 0.2, 0.04, metal, 10)
	_cilindro(pos + Vector3(0, 0.82, 0), 0.015, 0.015, 1.6, metal, 6)
	_cilindro(pos + Vector3(0, 1.66, 0), 0.16, 0.3, 0.34, _m_cupula, 12)
	var luz := _luz(pos + Vector3(0, 1.45, 0), Color(1.0, 0.72, 0.45), 1.8, 8.5, sombra)
	_luzes_quarto.append(luz)
	_piscar(luz, 0.0)
	_colisao_caixa(pos + Vector3(0, 0.8, 0), Vector3(0.35, 1.6, 0.35))


## Estátua pálida sem rosto num pedestal, com um braço erguido.
func _estatua(pos: Vector3, marmore: Material) -> void:
	_caixa(pos + Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.5), marmore)
	_cilindro(pos + Vector3(0, 1.38, 0), 0.12, 0.2, 0.76, marmore, 10)
	_esfera(pos + Vector3(0, 1.88, 0), 0.11, marmore, 10)
	var braco := _cilindro(pos + Vector3(0.18, 1.72, 0), 0.035, 0.04, 0.5, marmore, 6)
	braco.rotation.z = -0.5


func _livre_para_arvore(p: Vector2) -> bool:
	if p.x < -68.0 or p.x > 68.0 or p.y > 72.0 or p.y < -158.0:
		return false
	if p.y > -44.0 and p.x > -26.0 and p.x < 40.0:
		return false
	if p.y > -57.5 and p.y < -42.5:
		return false
	if _distancia_trilha(p) < 3.0:
		return false
	if p.x > -29.0 and p.x < -16.0 and p.y > -126.0 and p.y < -114.0:
		return false
	if p.distance_to(CENTRO_LAGO) < RAIO_LAGO + 2.5:
		return false
	# Clareiras onde o vulto aparece, para nenhuma árvore ficar na frente dele.
	if p.distance_to(Vector2(5.0, -62.0)) < 3.0 or p.distance_to(Vector2(-13.0, -94.5)) < 3.0:
		return false
	return p.distance_to(Vector2(0, -58)) > 4.5


func _criar_arvores() -> void:
	var pinheiros: Array = []
	var araucarias: Array = []
	var x := -68.0
	while x <= 68.0:
		var z := -158.0
		while z <= 72.0:
			var p := Vector2(x + _rng.randf_range(-1.4, 1.4), z + _rng.randf_range(-1.4, 1.4))
			if _livre_para_arvore(p) and _rng.randf() < 0.85:
				if _rng.randf() < 0.28:
					araucarias.append(p)
				else:
					pinheiros.append(p)
			z += 3.4
		x += 3.4
	# Algumas árvores soltas dentro da cidade.
	for p in [Vector2(8, 48), Vector2(-9, 55), Vector2(20, 20), Vector2(22, -2), Vector2(-21, 6), Vector2(-23, 30), Vector2(19, 50), Vector2(-17, 62), Vector2(26, 38), Vector2(9, -26), Vector2(-24, -14)]:
		pinheiros.append(p)
	_plantar(pinheiros, _malha_pinheiro(), 0.25)
	_plantar(araucarias, _malha_araucaria(), 0.22)


func _plantar(lista: Array, malha: Mesh, raio_tronco: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = lista.size()
	var forma := CylinderShape3D.new()
	forma.radius = raio_tronco
	forma.height = 4.0
	for i in lista.size():
		var p: Vector2 = lista[i]
		var s := _rng.randf_range(0.8, 1.35)
		var base := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.9, 1.15), s))
		mm.set_instance_transform(i, Transform3D(base, Vector3(p.x, 0, p.y)))
		var colisao := CollisionShape3D.new()
		colisao.shape = forma
		colisao.position = Vector3(p.x, 2.0, p.y)
		_corpo.add_child(colisao)
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	add_child(no)


func _malha_pinheiro() -> ArrayMesh:
	var malha := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.12
	tronco.bottom_radius = 0.2
	tronco.height = 3.0
	tronco.radial_segments = 6
	tronco.rings = 1
	st.append_from(tronco, 0, Transform3D(Basis(), Vector3(0, 1.5, 0)))
	st.set_material(_m["tronco"])
	st.commit(malha)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cone in [[1.7, 2.6, 2.6], [1.3, 2.2, 4.0], [0.9, 1.9, 5.3], [0.5, 1.4, 6.4]]:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = cone[0]
		c.height = cone[1]
		c.radial_segments = 7
		c.rings = 1
		st.append_from(c, 0, Transform3D(Basis(), Vector3(0, cone[2], 0)))
	st.set_material(_m["folha"])
	st.commit(malha)
	return malha


func _malha_araucaria() -> ArrayMesh:
	var malha := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.13
	tronco.bottom_radius = 0.24
	tronco.height = 9.0
	tronco.radial_segments = 6
	tronco.rings = 1
	st.append_from(tronco, 0, Transform3D(Basis(), Vector3(0, 4.5, 0)))
	st.set_material(_m["tronco"])
	st.commit(malha)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Copa em forma de taça, típica da araucária.
	for disco in [[2.9, 1.0, 1.0, 8.9], [2.6, 2.1, 0.5, 9.6], [1.6, 1.0, 0.6, 8.0]]:
		var c := CylinderMesh.new()
		c.top_radius = disco[0]
		c.bottom_radius = disco[1]
		c.height = disco[2]
		c.radial_segments = 9
		c.rings = 1
		st.append_from(c, 0, Transform3D(Basis(), Vector3(0, disco[3], 0)))
	st.set_material(_m["folha"])
	st.commit(malha)
	return malha
