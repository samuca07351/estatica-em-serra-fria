extends Node3D
## Rota dos Asteroides: cena principal.
## Controla os estados do jogo (título, jogando, pausado, fim), cria asteroides e
## cristais, testa as colisões, conta pontos e vidas, aumenta a dificuldade com o tempo
## e move a câmera.
##
## Argumentos opcionais na linha de comando (depois de "--"):
##   --demo  liga o piloto automático (modo demonstração usado para gravar o vídeo)
##   --log   escreve no console os eventos da partida

const Asteroide := preload("res://scripts/asteroide.gd")
const Tiro := preload("res://scripts/tiro.gd")
const Cristal := preload("res://scripts/cristal.gd")
const Explosao := preload("res://scripts/explosao.gd")
const Controles := preload("res://scripts/controles.gd")
const PilotoAutomatico := preload("res://scripts/piloto_automatico.gd")

enum Estado { TITULO, JOGANDO, PAUSADO, FIM }

const LIMITE := Vector2(7.5, 3.8)
const Z_NASCIMENTO := -140.0
const Z_SUMIR := 14.0
const VIDAS_INICIAIS := 3
const VIDAS_MAXIMAS := 5
const SEGUNDOS_POR_NIVEL := 20.0
const MEIA_NAVE := Vector3(1.2, 0.3, 0.9) # metade da caixa de colisão da nave
const ARQUIVO_RECORDE := "user://recorde.cfg"

@onready var mundo: Node3D = $Mundo
@onready var nave: Node3D = $Mundo/Nave
@onready var asteroides: Node3D = $Mundo/Asteroides
@onready var tiros: Node3D = $Mundo/Tiros
@onready var cristais: Node3D = $Mundo/Cristais
@onready var efeitos: Node3D = $Mundo/Efeitos
@onready var camera: Camera3D = $Camera3D
@onready var hud: CanvasLayer = $Hud
@onready var sons: Node = $Sons

var estado := Estado.TITULO
var pontos := 0
var recorde := 0
var vidas := VIDAS_INICIAIS
var nivel := 1
var tempo_jogo := 0.0
var modo_demo := false

var _tempo_no_estado := 0.0
var _tempo_total := 0.0
var _proximo_asteroide := 0.0
var _proximo_cristal := 0.0
var _proximo_enfeite := 0.0
var _tremor := 0.0
var _camera_posicao := Vector3(0.0, 2.0, 8.5)
var _camera_mira := Vector3(0.0, -0.5, -25.0)
var _registrar := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	# A cena principal nunca pausa (precisa ler a tecla de despausar); o Mundo pausa.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mundo.process_mode = Node.PROCESS_MODE_PAUSABLE
	Controles.configurar()

	var argumentos := OS.get_cmdline_user_args()
	modo_demo = argumentos.has("--demo")
	_registrar = argumentos.has("--log")
	if modo_demo:
		_rng.seed = 20261202
		var piloto := PilotoAutomatico.new()
		piloto.principal = self
		piloto.registrar = _registrar
		add_child(piloto)
	else:
		_rng.randomize()
		recorde = _carregar_recorde()

	nave.limite = LIMITE
	nave.atirou.connect(_criar_tiro)
	hud.definir_demo(modo_demo)
	_ir_para_titulo()


func nome_do_estado() -> String:
	match estado:
		Estado.TITULO:
			return "titulo"
		Estado.JOGANDO:
			return "jogando"
		Estado.PAUSADO:
			return "pausado"
	return "fim"


# ---------------------------------------------------------------- laço do jogo

func _process(delta: float) -> void:
	_tempo_total += delta
	_tempo_no_estado += delta
	if Input.is_action_just_pressed("tela_cheia"):
		_alternar_tela_cheia()

	match estado:
		Estado.TITULO:
			if Input.is_action_just_pressed("comecar") or Input.is_action_just_pressed("atirar"):
				_comecar_partida()
		Estado.JOGANDO:
			if Input.is_action_just_pressed("pausar"):
				_pausar(true)
		Estado.PAUSADO:
			if Input.is_action_just_pressed("pausar") or Input.is_action_just_pressed("comecar"):
				_pausar(false)
		Estado.FIM:
			if _tempo_no_estado > 1.2 and Input.is_action_just_pressed("comecar"):
				_comecar_partida()

	_atualizar_camera(delta)


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	_mover_objetos(delta)
	match estado:
		Estado.JOGANDO:
			tempo_jogo += delta
			_atualizar_dificuldade()
			_criar_objetos(delta)
			_testar_colisoes(delta)
		Estado.TITULO:
			_criar_enfeites(delta)


func _mover_objetos(delta: float) -> void:
	for a in asteroides.get_children():
		a.atualizar(delta)
		if a.position.z > Z_SUMIR:
			a.queue_free()
	for t in tiros.get_children():
		if not t.atualizar(delta):
			t.queue_free()
	for c in cristais.get_children():
		c.atualizar(delta)
		if c.position.z > Z_SUMIR:
			c.queue_free()
	for e in efeitos.get_children():
		e.atualizar(delta)


# ---------------------------------------------------------------- estados

func _ir_para_titulo() -> void:
	estado = Estado.TITULO
	_tempo_no_estado = 0.0
	nave.reiniciar()
	nave.controlavel = false
	hud.mostrar_titulo()
	hud.atualizar_placar(0, recorde, VIDAS_INICIAIS, 1)


func _comecar_partida() -> void:
	estado = Estado.JOGANDO
	_tempo_no_estado = 0.0
	pontos = 0
	vidas = VIDAS_INICIAIS
	nivel = 1
	tempo_jogo = 0.0
	_proximo_asteroide = 1.2
	_proximo_cristal = _rng.randf_range(20.0, 26.0)
	for grupo in [asteroides, tiros, cristais]:
		for filho in grupo.get_children():
			filho.queue_free()
	nave.reiniciar()
	nave.controlavel = true
	hud.mostrar_jogo()
	hud.atualizar_placar(pontos, recorde, vidas, nivel)
	hud.avisar("VAI!", Color(0.45, 0.85, 1.0))
	_registrar_evento("partida começou")


func _pausar(pausado: bool) -> void:
	get_tree().paused = pausado
	estado = Estado.PAUSADO if pausado else Estado.JOGANDO
	_tempo_no_estado = 0.0
	hud.mostrar_pausa(pausado)
	_registrar_evento("pausado" if pausado else "voltou da pausa")


func _fim_de_jogo() -> void:
	estado = Estado.FIM
	_tempo_no_estado = 0.0
	nave.controlavel = false
	nave.visible = false
	_explodir(nave.position, 2.6, Color(0.45, 0.8, 1.0), 0.0)
	sons.fim()
	_tremor = 1.4
	var novo_recorde := pontos > recorde
	if novo_recorde:
		recorde = pontos
		if not modo_demo:
			_salvar_recorde()
	_registrar_evento("fim de jogo com %d pontos" % pontos)
	await get_tree().create_timer(1.3).timeout
	if estado == Estado.FIM:
		hud.mostrar_fim(pontos, recorde, novo_recorde)


# ---------------------------------------------------------------- criação de objetos

func _atualizar_dificuldade() -> void:
	var novo_nivel := 1 + int(tempo_jogo / SEGUNDOS_POR_NIVEL)
	if novo_nivel != nivel:
		nivel = novo_nivel
		hud.avisar("NÍVEL %d" % nivel)
		hud.atualizar_placar(pontos, recorde, vidas, nivel)
		sons.nivel()
		_registrar_evento("nível %d" % nivel)


func _velocidade_asteroides() -> float:
	return 28.0 + (nivel - 1) * 5.0


func _intervalo_asteroides() -> float:
	return maxf(0.22, 0.72 - (nivel - 1) * 0.08)


func _criar_objetos(delta: float) -> void:
	_proximo_asteroide -= delta
	if _proximo_asteroide <= 0.0:
		_proximo_asteroide = _intervalo_asteroides() * _rng.randf_range(0.7, 1.3)
		var posicao: Vector2
		if _rng.randf() < 0.4:
			# Parte dos asteroides vem na direção de onde a nave está.
			posicao = Vector2(nave.position.x + _rng.randf_range(-1.0, 1.0), nave.position.y + _rng.randf_range(-0.6, 0.6))
		else:
			posicao = Vector2(_rng.randf_range(-LIMITE.x - 1.5, LIMITE.x + 1.5), _rng.randf_range(-LIMITE.y - 1.0, LIMITE.y + 1.0))
		_criar_asteroide(posicao, _velocidade_asteroides())

	_proximo_cristal -= delta
	if _proximo_cristal <= 0.0:
		_proximo_cristal = _rng.randf_range(24.0, 32.0)
		var cristal := Cristal.new()
		cristal.position = Vector3(_rng.randf_range(-LIMITE.x + 1.0, LIMITE.x - 1.0), _rng.randf_range(-LIMITE.y + 0.5, LIMITE.y - 0.5), Z_NASCIMENTO)
		cristais.add_child(cristal)
		_registrar_evento("cristal apareceu em (%.1f, %.1f)" % [cristal.position.x, cristal.position.y])


func _criar_enfeites(delta: float) -> void:
	# Na tela de título passam alguns asteroides pelos lados, longe da nave.
	_proximo_enfeite -= delta
	if _proximo_enfeite <= 0.0:
		_proximo_enfeite = _rng.randf_range(0.5, 1.1)
		var lado := -1.0 if _rng.randf() < 0.5 else 1.0
		_criar_asteroide(Vector2(lado * _rng.randf_range(5.0, 14.0), _rng.randf_range(-6.0, 6.0)), 24.0)


func _criar_asteroide(posicao: Vector2, velocidade_base: float) -> void:
	var asteroide := Asteroide.new()
	var raio := 0.6 + pow(_rng.randf(), 1.5) * 1.6
	asteroide.configurar(raio, velocidade_base * _rng.randf_range(0.85, 1.15), _rng)
	asteroide.position = Vector3(posicao.x, posicao.y, Z_NASCIMENTO)
	asteroides.add_child(asteroide)


func _criar_tiro(posicao: Vector3) -> void:
	var tiro := Tiro.new()
	tiro.position = posicao
	tiros.add_child(tiro)
	sons.tiro()


func _explodir(posicao: Vector3, tamanho: float, cor: Color, velocidade: float, com_destrocos := true) -> void:
	var explosao := Explosao.new()
	explosao.position = posicao
	efeitos.add_child(explosao)
	explosao.configurar(tamanho, cor, velocidade, com_destrocos)


# ---------------------------------------------------------------- colisões

func _testar_colisoes(delta: float) -> void:
	# 1) Tiros x asteroides. Os dois andam só no eixo Z, em sentidos opostos; o teste
	#    olha o caminho percorrido no passo inteiro, então tiro rápido não "atravessa".
	for t in tiros.get_children():
		if t.is_queued_for_deletion():
			continue
		for a in asteroides.get_children():
			if not a.ativo:
				continue
			var r: float = a.raio_colisao() + Tiro.RAIO
			var dx: float = t.position.x - a.position.x
			var dy: float = t.position.y - a.position.y
			if dx * dx + dy * dy > r * r:
				continue
			var alcance: float = a.raio_colisao() + Tiro.MEIO_COMPRIMENTO
			var depois: float = t.position.z - a.position.z
			var antes: float = depois + (Tiro.VELOCIDADE + a.velocidade) * delta
			if depois <= alcance and antes >= -alcance:
				t.queue_free()
				_acertar_asteroide(a, t.position)
				break

	# 2) Asteroides x nave: esfera contra a caixa da nave.
	if not nave.esta_invulneravel():
		for a in asteroides.get_children():
			if not a.ativo:
				continue
			var r: float = a.raio_colisao()
			var depois: float = a.position.z - nave.position.z
			var antes: float = depois - a.velocidade * delta
			if depois < -(r + MEIA_NAVE.z) or antes > r + MEIA_NAVE.z:
				continue
			var dx: float = a.position.x - nave.position.x
			var dy: float = a.position.y - nave.position.y
			var fora_x: float = dx - clampf(dx, -MEIA_NAVE.x, MEIA_NAVE.x)
			var fora_y: float = dy - clampf(dy, -MEIA_NAVE.y, MEIA_NAVE.y)
			if fora_x * fora_x + fora_y * fora_y < r * r:
				_nave_atingida(a)
				break

	# 3) Cristais x nave.
	for c in cristais.get_children():
		if not c.ativo:
			continue
		var depois: float = c.position.z - nave.position.z
		var antes: float = depois - c.velocidade * delta
		if depois < -Cristal.RAIO_COLETA or antes > Cristal.RAIO_COLETA:
			continue
		var lateral := Vector2(c.position.x - nave.position.x, c.position.y - nave.position.y)
		if lateral.length() < Cristal.RAIO_COLETA + 0.6:
			c.ativo = false
			c.queue_free()
			vidas = mini(vidas + 1, VIDAS_MAXIMAS)
			pontos += 50
			sons.cristal()
			hud.avisar("+1 VIDA", Color(0.4, 1.0, 0.55))
			hud.atualizar_placar(pontos, recorde, vidas, nivel)
			_registrar_evento("pegou cristal")


func _acertar_asteroide(a: Node3D, ponto: Vector3) -> void:
	if a.levar_dano():
		a.ativo = false
		pontos += a.pontos
		_explodir(a.position, a.raio, Color(1.0, 0.55, 0.2), a.velocidade)
		sons.explosao(a.raio > 1.6)
		a.queue_free()
		hud.atualizar_placar(pontos, recorde, vidas, nivel)
	else:
		_explodir(ponto, 0.35, Color(1.0, 0.7, 0.35), a.velocidade, false)
		sons.impacto()


func _nave_atingida(a: Node3D) -> void:
	a.ativo = false
	_explodir(a.position, a.raio, Color(1.0, 0.45, 0.2), a.velocidade)
	a.queue_free()
	vidas -= 1
	_tremor = 1.0
	hud.piscar_dano()
	sons.dano()
	hud.atualizar_placar(pontos, recorde, vidas, nivel)
	_registrar_evento("nave atingida, vidas: %d" % vidas)
	if vidas <= 0:
		_fim_de_jogo()
	else:
		nave.ficar_invulneravel()


# ---------------------------------------------------------------- câmera

func _atualizar_camera(delta: float) -> void:
	var alvo_posicao: Vector3
	var alvo_mira: Vector3
	if estado == Estado.TITULO:
		# Na tela de título a câmera gira devagar em volta da nave para mostrar o modelo.
		var angulo := 0.55 + sin(_tempo_total * 0.35) * 0.6
		alvo_posicao = nave.position + Vector3(sin(angulo) * 5.5, 1.3, cos(angulo) * 5.5)
		alvo_mira = nave.position + Vector3(0.0, 0.1, 0.0)
	else:
		# Jogando: atrás e acima da nave, acompanhando um pouco o movimento dela.
		alvo_posicao = Vector3(nave.position.x * 0.6, 2.3 + nave.position.y * 0.75, 8.5)
		alvo_mira = Vector3(nave.position.x * 0.45, nave.position.y * 0.55 - 0.6, -25.0)
	var suavizar := 1.0 - exp(-3.5 * delta)
	_camera_posicao = _camera_posicao.lerp(alvo_posicao, suavizar)
	_camera_mira = _camera_mira.lerp(alvo_mira, suavizar)

	# Tremor da câmera quando a nave é atingida.
	_tremor = maxf(_tremor - delta * 1.8, 0.0)
	var sacudida := Vector3(sin(_tempo_total * 71.0), sin(_tempo_total * 53.0 + 1.3), 0.0) * _tremor * _tremor * 0.35
	camera.position = _camera_posicao + sacudida
	camera.look_at(_camera_mira + sacudida * 0.5, Vector3.UP)


# ---------------------------------------------------------------- utilidades

func _alternar_tela_cheia() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _carregar_recorde() -> int:
	var arquivo := ConfigFile.new()
	if arquivo.load(ARQUIVO_RECORDE) != OK:
		return 0
	return int(arquivo.get_value("jogo", "recorde", 0))


func _salvar_recorde() -> void:
	var arquivo := ConfigFile.new()
	arquivo.set_value("jogo", "recorde", recorde)
	arquivo.save(ARQUIVO_RECORDE)


func _registrar_evento(texto: String) -> void:
	if _registrar:
		print("[%6.1f s | jogo %5.1f s | %4d pts] %s" % [_tempo_total, tempo_jogo, pontos, texto])
