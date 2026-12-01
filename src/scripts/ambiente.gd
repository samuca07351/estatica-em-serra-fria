extends WorldEnvironment
## Ambiente da cena: céu espacial feito por shader, luz ambiente, neblina de distância
## (os asteroides surgem do escuro) e brilho (glow) nas partes que emitem luz.

const CEU_ESPACIAL := preload("res://shaders/ceu_espacial.gdshader")


func _ready() -> void:
	var material_ceu := ShaderMaterial.new()
	material_ceu.shader = CEU_ESPACIAL
	var ceu := Sky.new()
	ceu.sky_material = material_ceu

	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = ceu
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.32, 0.38, 0.6)
	ambiente.ambient_light_energy = 0.55
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.fog_enabled = true
	ambiente.fog_light_color = Color(0.02, 0.03, 0.07)
	ambiente.fog_density = 0.012
	ambiente.fog_sky_affect = 0.0
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 0.6
	ambiente.glow_bloom = 0.04
	ambiente.glow_hdr_threshold = 0.9
	environment = ambiente
