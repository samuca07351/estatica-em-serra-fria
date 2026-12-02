extends Node3D
## Controla a história de "Estática em Serra Fria": estados do jogo, objetivos,
## interações com pessoas e objetos, cenas de susto, câmera da tela de título,
## estática na tela e o modo demonstração.
##
## Linha de comando (depois de "--"):
##   --demo  liga o piloto automático (usado para gravar o vídeo)
##   --log   imprime no console os eventos da história
##   --fotos=3,40,90 --pasta-fotos=C:/pasta  salva a tela nesses segundos (para o README)
##   --teste=cabana  começa na porta da cabana (para testar o fim sem jogar tudo)

const Controles := preload("res://scripts/controles.gd")
const Roteiro := preload("res://scripts/roteiro.gd")
const PilotoAutomatico := preload("res://scripts/piloto_automatico.gd")
const Arma := preload("res://scripts/arma.gd")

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
var arma: Node3D
var combate := false
var piloto: Node
var _no_quarto := false
var _teste := ""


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
		elif arg.begins_with("--teste="):
			_teste = arg.trim_prefix("--teste=")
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
	arma = Arma.new()
	arma.process_mode = Node.PROCESS_MODE_PAUSABLE
	jogador.camera.add_child(arma)
	arma.configurar(jogador.camera, [jogador.get_rid()])
	arma.recarga_comecou.connect(sons.recarga)
	mundo.elias.configurar_som(sons.stream("riso"))
	mundo.elias.agarrou.connect(_elias_agarrou)
	mundo.elias.morreu.connect(_elias_morreu)
	hud.fala_mostrada.connect(_ao_mostrar_fala)
	hud.dialogo_terminou.connect(_ao_mostrar_fala.bind(""))
	camera_titulo.make_current()
	hud.mostrar_titulo(true)
	hud.mostrar_jogo(false)
	sons.tocar_vento()
	if modo_demo:
		piloto = PilotoAutomatico.new()
		piloto.principal = self
		add_child(piloto)
	registrar_evento("jogo iniciado" + (" (demonstração)" if modo_demo else ""))
	if _teste != "":
		_iniciar_teste.call_deferred()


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
	sons.definir_tensao([0.0, 0.0, 0.15, 0.35, 0.6, 0.7, 0.55, 0.85, 1.0][clampi(n, 0, 8)])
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
	if combate:
		_alvo = {}
		hud.dica("[Clique] ou [E] atirar      [R] recarregar")
		hud.atualizar_municao(arma.balas, arma.recarregando)
		if Input.is_action_just_pressed("atirar") or Input.is_action_just_pressed("interagir"):
			_atirar()
		elif Input.is_action_just_pressed("recarregar"):
			arma.recarregar()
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
		"porta_cabana":
			if etapa >= 4 and not _no_quarto:
				_cena_entrar_quarto()
			else:
				_falar("porta_cedo")
		"gravador":
			if etapa == 6:
				_cena_fita_quarto()
			else:
				_falar("gravador_vazio")
		"revolver":
			if etapa == 7:
				_cena_revolver()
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
	# Na floresta e no quarto, a lanterna falha de vez em quando.
	if etapa >= 4 and etapa <= 6 and _tempo > _proxima_falha:
		_proxima_falha = _tempo + 18.0 + fmod(_tempo * 7.31, 14.0)
		jogador.falhar_lanterna(1.2)
		_pulso_estatica(0.2)


## Quem está falando mexe a boca e gesticula; os outros ficam quietos.
func _ao_mostrar_fala(nome: String) -> void:
	var quem := {"Dona Marta": "marta", "Delegado Aurélio": "delegado", "Seu Joaquim": "joaquim"}
	for chave in mundo.personagens:
		mundo.personagens[chave].falando = quem.get(nome, "") == chave
	mundo.elias.falando = nome == "Elias"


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


## A porta da cabana leva ao quarto das cortinas (que fica longe do mapa).
func _cena_entrar_quarto() -> void:
	em_cena = true
	_no_quarto = true
	hud.objetivo("")
	sons.clique()
	_pulso_estatica(0.7)
	await hud.escurecer(1.0, 0.7)
	sons.estalo()
	jogador.global_position = mundo.pontos["quarto_entrada"]
	jogador.velocity = Vector3.ZERO
	jogador.rotation.y = 0.0
	jogador.cabeca.rotation.x = 0.0
	mundo.entrar_quarto()
	registrar_evento("entrou no quarto das cortinas")
	await get_tree().create_timer(0.8).timeout
	_pulso_estatica(0.5)
	await hud.escurecer(0.0, 1.6)
	await _falar("quarto_chegada")
	_mudar_etapa(6)
	em_cena = false


## A fita da Lúcia; no fim dela, o escuro e a risada. Quando a luz volta,
## o Elias está agachado na poltrona e há um revólver na mesa.
func _cena_fita_quarto() -> void:
	em_cena = true
	mundo.ativar("gravador", false)
	mundo.ativar("radio_cabana", false)
	hud.objetivo("")
	sons.clique()
	sons.silenciar_3d("som_radio_cabana")
	sons.definir_sinal(0.15, 0.0)
	await _falar("fita_gravador")
	registrar_evento("fita ouvida, o Elias riu")
	mundo.apagar_quarto(true)
	jogador.forcar_lanterna_apagada(true)
	sons.definir_tensao(1.0)
	_estatica_base = 0.12
	mundo.elias.rir_no_escuro(mundo.pontos["elias_escuro"])
	await get_tree().create_timer(2.8).timeout
	mundo.elias.sentar(mundo.pontos["elias_poltrona"])
	mundo.mostrar_revolver()
	mundo.apagar_quarto(false)
	mundo.estrobo(true)
	jogador.forcar_lanterna_apagada(false)
	jogador.falhar_lanterna(0.8)
	_estatica_base = 0.0
	_pulso_estatica(0.9)
	sons.susto()
	await _virar_para(mundo.elias.ponto_mira(), 0.5)
	_mudar_etapa(7)
	em_cena = false


func _cena_revolver() -> void:
	em_cena = true
	mundo.pegar_revolver()
	sons.clique()
	arma.equipar()
	hud.atualizar_municao(arma.balas, false)
	hud.mostrar_municao(true)
	await _virar_para(mundo.elias.ponto_mira(), 0.6)
	await _falar("revolver")
	_mudar_etapa(8)
	combate = true
	mundo.elias.comecar()
	registrar_evento("começou a luta com o Elias")
	em_cena = false


func _atirar() -> void:
	var tiro: Dictionary = arma.disparar()
	if tiro.is_empty():
		return
	sons.tiro()
	_pulso_estatica(0.15)
	jogador.cabeca.rotation.x = minf(jogador.cabeca.rotation.x + 0.035, 1.2)
	var acerto: Dictionary = tiro["acerto"]
	var acertou := false
	if not acerto.is_empty() and mundo.elias.e_meu_corpo(acerto["collider"]):
		acertou = mundo.elias.levar_tiro(acerto["position"])
	elif _mira_assistida(tiro["origem"], tiro["direcao"]):
		acertou = mundo.elias.levar_tiro(mundo.elias.ponto_mira())
	if acertou:
		sons.impacto()
		sons.estalo()
		hud.acerto()
		_pulso_estatica(0.35)
		registrar_evento("acertou o Elias (vida %d)" % mundo.elias.vida)
	elif not acerto.is_empty():
		arma.marcar_impacto(acerto["position"], acerto["normal"])


## Ajuda na mira: se o tiro passou bem perto do peito do Elias e não há
## nada no caminho, conta como acerto (com mouse a mira já é precisa; isso
## ajuda no controle de videogame).
func _mira_assistida(origem: Vector3, direcao: Vector3) -> bool:
	if not mundo.elias.ativo():
		return false
	var para: Vector3 = mundo.elias.ponto_mira() - origem
	if para.length() > 25.0 or direcao.angle_to(para) > 0.07:
		return false
	var consulta := PhysicsRayQueryParameters3D.create(origem, origem + para * 0.95, 1, [jogador.get_rid()])
	return jogador.get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


func _elias_agarrou() -> void:
	sons.susto()
	_pulso_estatica(1.0)
	hud.dano()
	jogador.falhar_lanterna(0.8)
	registrar_evento("o Elias alcançou o jogador")


func _elias_morreu() -> void:
	combate = false
	hud.mostrar_municao(false)
	hud.dica("")
	registrar_evento("o Elias morreu")
	_cena_final()


## Depois do Elias, o silêncio; a fita volta sozinha e a criatura aparece
## atrás do jogador.
func _cena_final() -> void:
	em_cena = true
	etapa = 9
	hud.objetivo("")
	mundo.estrobo(false)
	sons.definir_tensao(0.0)
	await get_tree().create_timer(2.0).timeout
	await _falar("depois_elias")
	arma.guardar()
	sons.clique()
	await _falar("fita_final")
	registrar_evento("cena final")
	mundo.apagar_quarto(true)
	jogador.forcar_lanterna_apagada(true)
	sons.definir_tensao(1.0)
	sons.definir_sinal(0.8, 0.5)
	_estatica_base = 0.15
	await get_tree().create_timer(1.6).timeout
	# A criatura surge atrás do jogador (sempre dentro da sala).
	var atras: Vector3 = jogador.global_position + jogador.global_basis.z * 2.8
	atras = Vector3(clampf(atras.x, 95.0, 105.0), 0.0, clampf(atras.z, -121.0, -109.0))
	mundo.vulto.aparecer(atras)
	mundo.vulto.assustar(0.3)
	sons.estalo()
	await _virar_para(atras + Vector3(0, 1.9, 0), 1.6)
	jogador.forcar_lanterna_apagada(false)
	jogador.falhar_lanterna(1.2)
	sons.susto()
	_estatica_base = 0.0
	_pulso_estatica(0.8)
	await get_tree().create_timer(1.3).timeout
	# O bote: num quadro ela está longe, no outro está colada no rosto.
	var perto: Vector3 = jogador.global_position + (atras - jogador.global_position).normalized() * 1.2
	perto.y = 0.0
	mundo.vulto.aparecer(perto)
	mundo.vulto.assustar(1.0)
	sons.grito()
	_pulso_estatica(1.0)
	_virar_para(perto + Vector3(0, 2.0, 0), 0.25)
	await get_tree().create_timer(1.0).timeout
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


## Atalho de teste: pula o começo e põe o jogador na porta da cabana.
func _iniciar_teste() -> void:
	estado = Estado.JOGANDO
	_tempo_estado = 0.0
	hud.mostrar_titulo(false)
	jogador.camera.make_current()
	sons.comecar_ambiente()
	hud.mostrar_jogo(true)
	if _teste == "cabana":
		jogador.global_position = mundo.pontos["porta_cabana"] + Vector3(1.5, 0, 0)
		jogador.rotation.y = PI / 2.0
		_mudar_etapa(4)
		if piloto:
			piloto.pular_para("porta_cabana")
	registrar_evento("teste: " + _teste)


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
