extends Node3D
## Controla a história de "Estática em Serra Fria": estados do jogo, objetivos,
## interações com pessoas e objetos, cenas de susto, câmera da tela de título,
## estática na tela e o modo demonstração.
##
## Linha de comando (depois de "--"):
##   --demo  liga o piloto automático (usado para gravar o vídeo)
##   --log   imprime no console os eventos da história
##   --fotos=3,40,90 --pasta-fotos=C:/pasta  salva a tela nesses segundos (para o README)

const Controles := preload("res://scripts/controles.gd")
const Roteiro := preload("res://scripts/roteiro.gd")
const PilotoAutomatico := preload("res://scripts/piloto_automatico.gd")

enum Estado { TITULO, JOGANDO, PAUSADO, FIM }

const ANGULO_INTERACAO := 0.42

@onready var mundo: Node3D = $Mundo
@onready var jogador: CharacterBody3D = $Jogador
@onready var camera_titulo: Camera3D = $CameraTitulo
@onready var hud: CanvasLayer = $Hud
@onready var sons: Node = $Sons
@onready var tela: ColorRect = $PosProcesso/Tela

var estado := Estado.TITULO
var etapa := 0
var em_cena := false
var modo_demo := false
var registrar := false
var _alvo: Dictionary = {}
var _tempo := 0.0
var _tempo_estado := 0.0
var _estatica := 0.0
var _estatica_base := 0.0
var _vulto_trilha := false
var _chegou_cabana := false
var _avisou_limite := false
var _falou := {}
var _proxima_falha := 25.0
var _fotos: Array = []
var _pasta_fotos := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mundo.process_mode = Node.PROCESS_MODE_PAUSABLE
	jogador.process_mode = Node.PROCESS_MODE_PAUSABLE
	Controles.configurar()
	var args := OS.get_cmdline_user_args()
	modo_demo = "--demo" in args
	registrar = "--log" in args
	for arg in args:
		if arg.begins_with("--fotos="):
			for parte in arg.trim_prefix("--fotos=").split(","):
				_fotos.append(parte.to_float())
		elif arg.begins_with("--pasta-fotos="):
			_pasta_fotos = arg.trim_prefix("--pasta-fotos=")
	mundo.construir()
	mundo.definir_jogador(jogador)
	sons.preparar()
	sons.ligar_3d(mundo)
	hud.sons = sons
	hud.definir_demo(modo_demo)
	jogador.passo.connect(_ao_dar_passo)
	jogador.lanterna_alternada.connect(sons.clique)
	jogador.position = mundo.pontos["inicio"]
	jogador.bloqueado = true
	camera_titulo.make_current()
	hud.mostrar_titulo(true)
	hud.mostrar_jogo(false)
	sons.tocar_vento()
	if modo_demo:
		var piloto := PilotoAutomatico.new()
		piloto.principal = self
		add_child(piloto)
	registrar_evento("jogo iniciado" + (" (demonstração)" if modo_demo else ""))


func nome_do_estado() -> String:
	match estado:
		Estado.TITULO:
			return "titulo"
		Estado.JOGANDO:
			return "jogando"
		Estado.PAUSADO:
			return "pausado"
	return "fim"


func alvo_atual_id() -> String:
	return _alvo.get("id", "")


func _input(evento: InputEvent) -> void:
	if estado != Estado.JOGANDO or modo_demo:
		return
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not em_cena and not hud.ocupado():
			jogador.girar_com_mouse(evento.relative)
	elif evento is InputEventMouseButton and evento.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	_tempo += delta
	_tempo_estado += delta
	if Input.is_action_just_pressed("tela_cheia"):
		var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if cheia else DisplayServer.WINDOW_MODE_FULLSCREEN)
	match estado:
		Estado.TITULO:
			_mover_camera_titulo()
			if Input.is_action_just_pressed("interagir") and _tempo_estado > 0.8:
				_comecar()
		Estado.JOGANDO:
			if Input.is_action_just_pressed("pausar") and not em_cena and not hud.ocupado():
				_pausar(true)
			else:
				_atualizar_jogo(delta)
		Estado.PAUSADO:
			if Input.is_action_just_pressed("pausar") or Input.is_action_just_pressed("interagir"):
				_pausar(false)
		Estado.FIM:
			if Input.is_action_just_pressed("interagir") and _tempo_estado > 2.0 and not modo_demo:
				get_tree().reload_current_scene()
	_estatica = move_toward(_estatica, _estatica_base, delta * 0.9)
	tela.material.set_shader_parameter("estatica", _estatica)
	if not _fotos.is_empty() and _tempo >= _fotos[0] and _pasta_fotos != "":
		_tirar_foto(_fotos.pop_front())


func _tirar_foto(segundo: float) -> void:
	await RenderingServer.frame_post_draw
	var imagem := get_viewport().get_texture().get_image()
	var caminho := _pasta_fotos.path_join("foto_%04d.jpg" % int(segundo))
	imagem.save_jpg(caminho, 0.9)
	registrar_evento("foto salva: " + caminho)


# ------------------------------------------------------------- estados

func _comecar() -> void:
	estado = Estado.JOGANDO
	_tempo_estado = 0.0
	em_cena = true
	registrar_evento("começou")
	hud.mostrar_titulo(false)
	await hud.escurecer(1.0, 1.2)
	for texto in Roteiro.PROLOGO:
		await hud.cartela(texto, 5.0)
	jogador.camera.make_current()
	if not modo_demo:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sons.comecar_ambiente()
	sons.definir_tensao(0.0)
	hud.mostrar_jogo(true)
	await hud.escurecer(0.0, 2.0)
	_mudar_etapa(1)
	em_cena = false


func _pausar(sim: bool) -> void:
	estado = Estado.PAUSADO if sim else Estado.JOGANDO
	get_tree().paused = sim
	hud.mostrar_pausa(sim)
	if not modo_demo:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if sim else Input.MOUSE_MODE_CAPTURED
	registrar_evento("pausado" if sim else "continuou")


func _mudar_etapa(n: int) -> void:
	etapa = n
	hud.objetivo(Roteiro.OBJETIVOS.get(n, ""))
	sons.objetivo()
	if Roteiro.CAPITULOS.has(n):
		var cap: Array = Roteiro.CAPITULOS[n]
		hud.capitulo(cap[0], cap[1])
	mundo.ativar("fita", n == 3)
	sons.definir_tensao([0.0, 0.0, 0.15, 0.35, 0.6, 0.85][clampi(n, 0, 5)])
	registrar_evento("etapa %d: %s" % [n, Roteiro.OBJETIVOS.get(n, "")])


func _atualizar_jogo(_delta: float) -> void:
	var ocupado: bool = hud.ocupado()
	jogador.bloqueado = em_cena or ocupado
	if ocupado:
		hud.dica("")
		if Input.is_action_just_pressed("interagir"):
			hud.avancar()
		if hud.sintonia.visible:
			var p: float = hud.sintonia.proximidade
			sons.definir_sinal(1.0 - p * 0.7, p)
		return
	if em_cena:
		hud.dica("")
		return
	_alvo = _procurar_interativo()
	hud.dica("" if _alvo.is_empty() else "[E]  " + _alvo["texto"])
	if Input.is_action_just_pressed("interagir") and not _alvo.is_empty():
		_interagir(_alvo["id"])
		return
	_verificar_gatilhos()


func _procurar_interativo() -> Dictionary:
	var camera: Camera3D = jogador.camera
	var origem := camera.global_position
	var frente := -camera.global_transform.basis.z
	var melhor := {}
	var melhor_nota := -1.0
	for item in mundo.interativos:
		if not item["ativo"]:
			continue
		var para: Vector3 = item["pos"] - origem
		var distancia := para.length()
		if distancia > item["alcance"]:
			continue
		var angulo := frente.angle_to(para)
		if angulo > ANGULO_INTERACAO:
			continue
		var nota: float = 1.0 - angulo / ANGULO_INTERACAO + 0.3 * (1.0 - distancia / item["alcance"])
		if nota > melhor_nota:
			melhor_nota = nota
			melhor = item
	return melhor


# --------------------------------------------------------- interações

func _falar(chave: String) -> void:
	var falas: Array = Roteiro.FALAS.get(chave, [])
	if falas.is_empty():
		return
	hud.dialogo(falas)
	await hud.dialogo_terminou


func _interagir(id: String) -> void:
	registrar_evento("interagiu: " + id)
	_falou[id] = _falou.get(id, 0) + 1
	var vezes: int = _falou[id]
	match id:
		"cartaz":
			hud.nota(Roteiro.CARTAZ_TITULO, Roteiro.CARTAZ_TEXTO)
		"marta":
			if etapa == 1:
				await _falar("marta")
				_mudar_etapa(2)
			else:
				_falar("marta_depois")
		"delegado":
			_falar("delegado" if vezes == 1 else "delegado_depois")
		"joaquim":
			_falar("joaquim" if vezes == 1 else "joaquim_depois")
		"transmissor":
			if etapa < 2:
				_falar("transmissor_trancado")
			elif etapa == 2:
				_cena_transmissor()
			else:
				_falar("transmissor_depois")
		"fita":
			if etapa == 3:
				_cena_fita()
		"gravador":
			if etapa >= 4:
				_cena_final()
			else:
				_falar("gravador_vazio")
		_:
			_falar(id)


func _verificar_gatilhos() -> void:
	var p := jogador.global_position
	if not _avisou_limite and p.z > 70.5:
		_avisou_limite = true
		_falar("limite")
	if etapa == 4 and not _vulto_trilha and p.z < -84.0:
		_cena_vulto_trilha()
	if etapa == 4 and not _chegou_cabana and p.distance_to(mundo.pontos["cabana"]) < 8.0:
		_chegou_cabana = true
		_mudar_etapa(5)
	# Na floresta, a lanterna falha de vez em quando.
	if etapa >= 4 and _tempo > _proxima_falha:
		_proxima_falha = _tempo + 18.0 + fmod(_tempo * 7.31, 14.0)
		jogador.falhar_lanterna(1.2)
		_pulso_estatica(0.2)


func _ao_dar_passo() -> void:
	sons.passo(mundo.dentro_de_construcao(jogador.global_position))


# --------------------------------------------------------------- cenas

func _cena_transmissor() -> void:
	await _falar("transmissor_liga")
	hud.sintonia.abrir()
	sons.definir_sinal(1.0, 0.0)
	registrar_evento("sintonia aberta")
	await hud.sintonia.sintonizado
	registrar_evento("sinal encontrado")
	sons.definir_sinal(0.35, 1.0)
	_pulso_estatica(0.35)
	await get_tree().create_timer(1.5).timeout
	hud.sintonia.fechar()
	_estatica_base = 0.08
	await _falar("mensagem_radio")
	_estatica_base = 0.0
	sons.definir_sinal(0.0, 0.0)
	sons.silenciar_3d("som_radio")
	_mudar_etapa(3)


func _cena_fita() -> void:
	em_cena = true
	mundo.pegar_fita()
	sons.clique()
	hud.nota(Roteiro.NOTA_TITULO, Roteiro.NOTA_TEXTO)
	await hud.nota_fechada
	await get_tree().create_timer(0.6).timeout
	mundo.vulto.aparecer(mundo.pontos["vulto_ponte"])
	jogador.falhar_lanterna(2.5)
	sons.susto()
	_pulso_estatica(0.6)
	registrar_evento("vulto apareceu do outro lado do rio")
	await _virar_para(mundo.pontos["vulto_ponte"] + Vector3(0, 1.9, 0), 0.9)
	await get_tree().create_timer(2.2).timeout
	mundo.vulto.sumir()
	_pulso_estatica(0.4)
	await get_tree().create_timer(0.8).timeout
	await _falar("depois_vulto_ponte")
	_mudar_etapa(4)
	em_cena = false


func _cena_vulto_trilha() -> void:
	_vulto_trilha = true
	mundo.vulto.aparecer(mundo.pontos["vulto_trilha"])
	jogador.falhar_lanterna(1.6)
	sons.susto()
	_pulso_estatica(0.5)
	registrar_evento("vulto apareceu na trilha")
	var t := 0.0
	while t < 2.6 and jogador.global_position.distance_to(mundo.pontos["vulto_trilha"]) > 6.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	mundo.vulto.sumir()
	_pulso_estatica(0.3)


func _cena_final() -> void:
	em_cena = true
	etapa = 6
	hud.objetivo("")
	sons.clique()
	sons.silenciar_3d("som_radio_cabana")
	sons.definir_sinal(0.15, 0.0)
	await _falar("fita_gravador")
	registrar_evento("fita ouvida, cena final")
	mundo.apagar_cabana()
	jogador.forcar_lanterna_apagada(true)
	sons.definir_tensao(1.0)
	sons.definir_sinal(0.8, 0.5)
	_estatica_base = 0.15
	await get_tree().create_timer(1.6).timeout
	mundo.vulto.aparecer(mundo.pontos["vulto_porta"])
	await _virar_para(mundo.pontos["vulto_porta"] + Vector3(0, 2.0, 0), 1.6)
	jogador.forcar_lanterna_apagada(false)
	jogador.falhar_lanterna(1.5)
	sons.susto()
	_estatica_base = 0.0
	_pulso_estatica(1.0)
	await get_tree().create_timer(1.4).timeout
	hud.preto_imediato(1.0)
	hud.mostrar_jogo(false)
	sons.silenciar_tudo()
	sons.pancada()
	mundo.vulto.sumir()
	registrar_evento("tela preta")
	await get_tree().create_timer(3.0).timeout
	for texto in Roteiro.EPILOGO:
		await hud.cartela(texto, 5.0)
	_fim()


func _fim() -> void:
	estado = Estado.FIM
	_tempo_estado = 0.0
	hud.mostrar_fim(true)
	if not modo_demo:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	registrar_evento("fim")


## Gira o corpo (Y) e a cabeça (X) do jogador até olhar para um ponto.
func _virar_para(ponto: Vector3, tempo: float) -> void:
	var d: Vector3 = ponto - jogador.camera.global_position
	var yaw := atan2(-d.x, -d.z)
	var alvo_yaw := jogador.rotation.y + wrapf(yaw - jogador.rotation.y, -PI, PI)
	var alvo_pitch := atan2(d.y, Vector2(d.x, d.z).length())
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(jogador, "rotation:y", alvo_yaw, tempo)
	tw.tween_property(jogador.cabeca, "rotation:x", alvo_pitch, tempo)
	await tw.finished


func _pulso_estatica(valor: float) -> void:
	_estatica = maxf(_estatica, valor)


func _mover_camera_titulo() -> void:
	var t := minf(_tempo, 60.0)
	camera_titulo.position = Vector3(3.0 + sin(_tempo * 0.1) * 0.6, 2.1, 68.0 - t * 0.35)
	camera_titulo.look_at(Vector3(-7.0, 2.6, 18.0), Vector3.UP)


func registrar_evento(texto: String) -> void:
	if registrar:
		print("[%6.1f s] %s" % [_tempo, texto])
