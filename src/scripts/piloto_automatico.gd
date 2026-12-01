extends Node
## Modo demonstração (usado para gravar o vídeo sem ninguém no teclado).
## O piloto "aperta" as mesmas ações que o jogador aperta no teclado, com
## Input.action_press, então o jogo roda exatamente o mesmo código de uma partida normal.
## Roteiro: título, partida (com uma pausa no meio), fim de jogo, nova partida e sai.

const LIMITE := Vector2(7.5, 3.8)
const MEIA_NAVE := Vector2(1.2, 0.3)

var principal: Node
var registrar := false

var _tempo := 0.0
var _tempo_estado := 0.0
var _estado_anterior := ""
var _ja_pausou := false
var _partidas := 0
var _espera_decisao := 0.0
var _alvo_atual := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -10


func _process(delta: float) -> void:
	_tempo += delta
	Input.action_release("comecar")
	Input.action_release("pausar")
	var estado: String = principal.nome_do_estado()
	if estado != _estado_anterior:
		if estado == "jogando" and _estado_anterior != "pausado":
			_partidas += 1
		_estado_anterior = estado
		_tempo_estado = 0.0
	_tempo_estado += delta

	match estado:
		"titulo":
			_soltar_tudo()
			if _tempo_estado > 5.0:
				Input.action_press("comecar")
		"jogando":
			_pilotar(delta)
			if not _ja_pausou and principal.tempo_jogo > 27.0:
				_ja_pausou = true
				Input.action_press("pausar")
		"pausado":
			_soltar_tudo()
			if _tempo_estado > 2.5:
				Input.action_press("pausar")
		"fim":
			_soltar_tudo()
			if _partidas == 1 and _tempo_estado > 5.5:
				Input.action_press("comecar")

	if _partidas >= 2 and principal.tempo_jogo > 6.0:
		_sair()
	if _tempo > 200.0:
		_sair()


func _sair() -> void:
	if registrar:
		print("[demo] fim da gravação em %.1f s" % _tempo)
	get_tree().quit()


func _pilotar(delta: float) -> void:
	var nave: Node3D = principal.nave
	var pos := Vector2(nave.position.x, nave.position.y)
	# Com o tempo o piloto "cansa": reage com atraso, erra a mira e desvia em cima da
	# hora. Assim a demonstração também mostra a nave sendo atingida e o fim de jogo.
	var cansaco := clampf((principal.tempo_jogo - 30.0) / 25.0, 0.0, 1.0)
	var folga := lerpf(0.6, -0.9, cansaco)
	var antecedencia := lerpf(1.0, 0.12, cansaco)

	_espera_decisao -= delta
	if _espera_decisao > 0.0:
		_mover_para(_alvo_atual - pos)
		return
	_espera_decisao = lerpf(0.0, 0.45, cansaco)

	# 1) Algum asteroide vai bater logo? Então foge dele.
	var perigo: Node3D = null
	var menor_tempo := INF
	for a in principal.asteroides.get_children():
		if not a.ativo:
			continue
		var dz: float = nave.position.z - a.position.z
		if dz < -1.0:
			continue
		var tempo_ate: float = dz / a.velocidade
		if tempo_ate > antecedencia:
			continue
		var r: float = a.raio_colisao()
		if absf(a.position.x - pos.x) < r + MEIA_NAVE.x + folga and absf(a.position.y - pos.y) < r + MEIA_NAVE.y + folga:
			if tempo_ate < menor_tempo:
				menor_tempo = tempo_ate
				perigo = a

	var alvo := pos
	if perigo != null:
		alvo = _rota_de_fuga(perigo, pos, folga)
	else:
		# 2) Se houver cristal, vai pegar. 3) Senão, mira no asteroide mais fácil de alcançar.
		var cristal := _cristal_mais_perto()
		if cristal != null:
			alvo = Vector2(cristal.position.x, cristal.position.y)
		else:
			var escolhido := _melhor_alvo(pos)
			if escolhido != null:
				alvo = Vector2(escolhido.position.x, escolhido.position.y)
				var t: float = principal.tempo_jogo
				alvo += Vector2(sin(t * 1.7), cos(t * 1.3)) * lerpf(0.0, 1.6, cansaco)

	_alvo_atual = alvo
	_mover_para(alvo - pos)
	if _algum_alinhado(pos):
		Input.action_press("atirar")
	else:
		Input.action_release("atirar")


func _rota_de_fuga(a: Node3D, pos: Vector2, folga: float) -> Vector2:
	var r: float = a.raio_colisao()
	var sobra_x: float = r + MEIA_NAVE.x + folga + 0.4
	var sobra_y: float = r + MEIA_NAVE.y + folga + 0.4
	var opcoes := [
		Vector2(a.position.x - sobra_x, pos.y), Vector2(a.position.x + sobra_x, pos.y),
		Vector2(pos.x, a.position.y - sobra_y), Vector2(pos.x, a.position.y + sobra_y),
	]
	var melhor := pos
	var menor := INF
	for opcao in opcoes:
		if absf(opcao.x) > LIMITE.x or absf(opcao.y) > LIMITE.y:
			continue
		var distancia: float = opcao.distance_to(pos)
		if distancia < menor:
			menor = distancia
			melhor = opcao
	return melhor


func _cristal_mais_perto() -> Node3D:
	for c in principal.cristais.get_children():
		if c.ativo and c.position.z < 0.5:
			return c
	return null


func _melhor_alvo(pos: Vector2) -> Node3D:
	var melhor: Node3D = null
	var menor_tempo := INF
	for a in principal.asteroides.get_children():
		if not a.ativo:
			continue
		var dz: float = -a.position.z
		if dz < 12.0 or dz > 100.0:
			continue
		var tempo_ate: float = dz / a.velocidade
		var distancia := Vector2(a.position.x, a.position.y).distance_to(pos)
		if absf(a.position.x) > LIMITE.x or absf(a.position.y) > LIMITE.y:
			continue
		if distancia / 10.0 > tempo_ate * 0.6:
			continue
		if tempo_ate < menor_tempo:
			menor_tempo = tempo_ate
			melhor = a
	return melhor


func _algum_alinhado(pos: Vector2) -> bool:
	for a in principal.asteroides.get_children():
		if not a.ativo:
			continue
		var dz: float = -a.position.z
		if dz < 3.0 or dz > 95.0:
			continue
		var r: float = a.raio_colisao() + 0.1
		if absf(a.position.x - pos.x) < r and absf(a.position.y - pos.y) < r:
			return true
	return false


func _mover_para(diferenca: Vector2) -> void:
	var ganho := 1.6
	_definir_eixo("mover_esquerda", "mover_direita", clampf(diferenca.x * ganho, -1.0, 1.0))
	_definir_eixo("mover_baixo", "mover_cima", clampf(diferenca.y * ganho, -1.0, 1.0))


func _definir_eixo(negativa: String, positiva: String, valor: float) -> void:
	if valor > 0.05:
		Input.action_press(positiva, valor)
		Input.action_release(negativa)
	elif valor < -0.05:
		Input.action_press(negativa, -valor)
		Input.action_release(positiva)
	else:
		Input.action_release(negativa)
		Input.action_release(positiva)


func _soltar_tudo() -> void:
	for acao in ["mover_esquerda", "mover_direita", "mover_cima", "mover_baixo", "atirar"]:
		Input.action_release(acao)
