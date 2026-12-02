extends Node
## Todos os sons do jogo são sintetizados aqui, sem arquivos de áudio:
## vento, chiado de rádio, voz invertida, zumbido grave de tensão, o rio,
## a música da jukebox, passos, letras do diálogo, sustos e a pancada final.
## Cada som vira um AudioStreamWAV de 16 bits criado na memória.

const TAXA := 16000
const TAXA_MUSICA := 11025

var _streams := {}
var _vento: AudioStreamPlayer
var _drone: AudioStreamPlayer
var _estatica: AudioStreamPlayer
var _voz: AudioStreamPlayer
var _efeitos: Array = []
var _proximo_efeito := 0
var _tres_d := {}
var _rng := RandomNumberGenerator.new()
var _drone_alvo := -80.0
var _estatica_alvo := -80.0
var _voz_alvo := -80.0


func preparar() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 1994
	var inicio := Time.get_ticks_msec()
	_streams["vento"] = _para_wav(_gerar_vento(), true)
	_streams["drone"] = _para_wav(_gerar_drone(), true)
	_streams["estatica"] = _para_wav(_gerar_estatica(3.0), true)
	_streams["voz"] = _para_wav(_gerar_voz(), true, TAXA_MUSICA)
	_streams["rio"] = _para_wav(_gerar_rio(), true)
	var musica := _gerar_musica()
	_streams["musica"] = _para_wav(musica, true, TAXA_MUSICA)
	# No quarto das cortinas, a mesma música da jukebox toca de trás para frente.
	var invertida := musica.duplicate()
	invertida.reverse()
	_streams["musica_invertida"] = _para_wav(invertida, true, TAXA_MUSICA)
	_streams["riso"] = _para_wav(_gerar_riso(), false, TAXA_MUSICA)
	_streams["tiro"] = _para_wav(_gerar_tiro(), false)
	_streams["recarga"] = _para_wav(_gerar_recarga(), false)
	_streams["impacto"] = _para_wav(_gerar_impacto(), false)
	_streams["grito"] = _para_wav(_gerar_grito(), false, TAXA_MUSICA)
	_streams["estalo"] = _para_wav(_gerar_estalo(), false)
	_streams["passo_terra"] = _para_wav(_gerar_passo(false), false)
	_streams["passo_madeira"] = _para_wav(_gerar_passo(true), false)
	_streams["letra"] = _para_wav(_gerar_letra(), false)
	_streams["clique"] = _para_wav(_gerar_clique(), false)
	_streams["susto"] = _para_wav(_gerar_susto(), false)
	_streams["pancada"] = _para_wav(_gerar_pancada(), false)
	_streams["objetivo"] = _para_wav(_gerar_objetivo(), false)
	_vento = _criar_2d("vento", -16.0)
	_drone = _criar_2d("drone", -80.0)
	_estatica = _criar_2d("estatica", -80.0)
	_voz = _criar_2d("voz", -80.0)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_efeitos.append(p)
	print("Sons gerados em %d ms" % (Time.get_ticks_msec() - inicio))


func _criar_2d(nome: String, volume: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _streams[nome]
	p.volume_db = volume
	add_child(p)
	return p


## Cria os sons posicionados no espaço 3D (o volume cai com a distância).
func ligar_3d(mundo: Node3D) -> void:
	var lista := [
		["som_jukebox", "musica", -4.0, 2.0, 16.0],
		["som_rio", "rio", -2.0, 4.0, 30.0],
		["som_radio", "estatica", -20.0, 1.5, 10.0],
		["som_radio_cabana", "estatica", -14.0, 1.5, 14.0],
		["som_quarto", "musica_invertida", -3.0, 3.0, 24.0],
	]
	for item in lista:
		var p := AudioStreamPlayer3D.new()
		p.stream = _streams[item[1]]
		p.volume_db = item[2]
		p.unit_size = item[3]
		p.max_distance = item[4]
		if item[0] == "som_quarto":
			p.pitch_scale = 0.78
		p.position = mundo.pontos[item[0]]
		mundo.add_child(p)
		_tres_d[item[0]] = p


func comecar_ambiente() -> void:
	_vento.play()
	_drone.play()
	_estatica.play()
	_voz.play()
	for p in _tres_d.values():
		p.play()


func tocar_vento() -> void:
	if not _vento.playing:
		_vento.play()


func definir_tensao(nivel: float) -> void:
	_drone_alvo = lerpf(-40.0, -8.0, clampf(nivel, 0.0, 1.0)) if nivel > 0.0 else -80.0


func definir_sinal(estatica: float, voz: float) -> void:
	_estatica_alvo = lerpf(-40.0, -10.0, estatica) if estatica > 0.0 else -80.0
	_voz_alvo = lerpf(-40.0, -6.0, voz) if voz > 0.0 else -80.0


func silenciar_tudo() -> void:
	for p in [_vento, _drone, _estatica, _voz]:
		p.stop()
	for p in _tres_d.values():
		p.stop()
	_drone_alvo = -80.0
	_estatica_alvo = -80.0
	_voz_alvo = -80.0


func silenciar_3d(nome: String) -> void:
	if _tres_d.has(nome):
		_tres_d[nome].stop()


func _process(delta: float) -> void:
	var k := minf(delta * 3.0, 1.0)
	_drone.volume_db = lerpf(_drone.volume_db, _drone_alvo, k)
	_estatica.volume_db = lerpf(_estatica.volume_db, _estatica_alvo, minf(delta * 8.0, 1.0))
	_voz.volume_db = lerpf(_voz.volume_db, _voz_alvo, minf(delta * 8.0, 1.0))


func _efeito(nome: String, volume := 0.0, tom := 1.0) -> void:
	var p: AudioStreamPlayer = _efeitos[_proximo_efeito]
	_proximo_efeito = (_proximo_efeito + 1) % _efeitos.size()
	p.stream = _streams[nome]
	p.volume_db = volume
	p.pitch_scale = tom
	p.play()


func passo(madeira: bool) -> void:
	_efeito("passo_madeira" if madeira else "passo_terra", -9.0, _rng.randf_range(0.88, 1.12))


func letra(nome: String) -> void:
	var tom := 1.0
	if nome == "Dona Marta" or nome == "Lúcia (fita)":
		tom = 1.25
	elif nome == "Delegado Aurélio" or nome == "Seu Joaquim":
		tom = 0.8
	elif nome == "???":
		tom = 0.6
	elif nome == "Elias":
		tom = 0.68
	_efeito("letra", -24.0, tom * _rng.randf_range(0.95, 1.05))


func stream(nome: String) -> AudioStream:
	return _streams.get(nome)


func tiro() -> void:
	_efeito("tiro", 1.0, _rng.randf_range(0.94, 1.06))


func recarga() -> void:
	_efeito("recarga", -5.0)


func impacto() -> void:
	_efeito("impacto", -1.0, _rng.randf_range(0.9, 1.1))


func grito() -> void:
	_efeito("grito", 1.0)


func estalo() -> void:
	_efeito("estalo", -3.0, _rng.randf_range(0.85, 1.15))


func clique() -> void:
	_efeito("clique", -8.0)


func susto() -> void:
	_efeito("susto", -1.0)


func pancada() -> void:
	_efeito("pancada", 0.0)


func objetivo() -> void:
	_efeito("objetivo", -12.0)


# --------------------------------------------------------------- geradores

func _para_wav(amostras: PackedFloat32Array, laco: bool, taxa := TAXA) -> AudioStreamWAV:
	var dados := PackedByteArray()
	dados.resize(amostras.size() * 2)
	for i in amostras.size():
		dados.encode_s16(i * 2, int(clampf(amostras[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = taxa
	wav.stereo = false
	wav.data = dados
	if laco:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = amostras.size()
	return wav


## Junta o fim com o começo (cruzamento) para o laço não dar estalo.
func _fechar_laco(a: PackedFloat32Array, cruzar: int) -> PackedFloat32Array:
	var n := a.size() - cruzar
	var saida := PackedFloat32Array()
	saida.resize(n)
	for i in n:
		saida[i] = a[i]
	for i in cruzar:
		var t := float(i) / cruzar
		saida[i] = a[n + i] * (1.0 - t) + a[i] * t
	return saida


func _normalizar(a: PackedFloat32Array, pico: float) -> PackedFloat32Array:
	var maior := 0.0001
	for v in a:
		maior = maxf(maior, absf(v))
	for i in a.size():
		a[i] = a[i] / maior * pico
	return a


func _gerar_vento() -> PackedFloat32Array:
	var n := int(TAXA * 7.0)
	var a := PackedFloat32Array()
	a.resize(n)
	var filtro := 0.0
	var filtro2 := 0.0
	for i in n:
		var t := float(i) / TAXA
		var corte := 0.015 + 0.03 * (0.5 + 0.5 * sin(t * 0.9) * sin(t * 0.37 + 1.0))
		filtro += (_rng.randf_range(-1.0, 1.0) - filtro) * corte
		filtro2 += (filtro - filtro2) * corte
		a[i] = filtro2 * (0.6 + 0.4 * sin(t * 0.55))
	return _normalizar(_fechar_laco(a, TAXA / 2), 0.7)


func _gerar_drone() -> PackedFloat32Array:
	var n := int(TAXA * 8.0)
	var a := PackedFloat32Array()
	a.resize(n)
	var filtro := 0.0
	for i in n:
		var t := float(i) / TAXA
		filtro += (_rng.randf_range(-1.0, 1.0) - filtro) * 0.01
		var tom := sin(TAU * 55.0 * t) + 0.7 * sin(TAU * 55.5 * t) + 0.4 * sin(TAU * 82.4 * t + sin(t * 0.5))
		a[i] = tom * 0.3 * (0.7 + 0.3 * sin(TAU * t / 8.0)) + filtro * 1.5
	return _normalizar(_fechar_laco(a, TAXA / 2), 0.7)


func _gerar_estatica(segundos: float) -> PackedFloat32Array:
	var n := int(TAXA * segundos)
	var a := PackedFloat32Array()
	a.resize(n)
	var anterior := 0.0
	for i in n:
		var r := _rng.randf_range(-1.0, 1.0)
		var agudo := r - anterior * 0.6
		anterior = r
		if _rng.randf() < 0.0008:
			agudo *= 4.0
		a[i] = agudo
	return _normalizar(_fechar_laco(a, 2000), 0.5)


## Voz de rádio: harmônicos de uma frequência que oscila, filtrados por duas
## "formantes" que mudam a cada sílaba; no fim o som é tocado de trás para frente.
func _gerar_voz() -> PackedFloat32Array:
	var taxa := TAXA_MUSICA
	var n := int(taxa * 4.0)
	var a := PackedFloat32Array()
	a.resize(n)
	var fase := 0.0
	var silabas := []
	for s in 30:
		silabas.append([_rng.randf_range(450, 850), _rng.randf_range(1000, 2200), _rng.randf_range(0.3, 1.0)])
	var ganhos := PackedFloat32Array()
	ganhos.resize(11)
	for i in n:
		var t := float(i) / taxa
		var f0 := 170.0 + 25.0 * sin(t * 2.1) + 10.0 * sin(t * 7.3)
		fase += f0 / taxa
		var silaba: Array = silabas[int(t * 5.5) % silabas.size()]
		if i % 64 == 0:
			# As formantes mudam devagar: recalcula os ganhos a cada 64 amostras.
			for h in range(1, 11):
				var fh := f0 * h
				ganhos[h] = exp(-pow((fh - silaba[0]) / 220.0, 2.0)) + 0.6 * exp(-pow((fh - silaba[1]) / 320.0, 2.0)) + 0.05
		var envelope: float = pow(absf(sin(PI * t * 5.5)), 0.6) * silaba[2]
		var soma := 0.0
		for h in range(1, 11):
			soma += sin(TAU * fase * h) * ganhos[h]
		a[i] = soma * envelope
	a.reverse()
	return _normalizar(_fechar_laco(a, 1000), 0.6)


func _gerar_rio() -> PackedFloat32Array:
	var n := int(TAXA * 5.0)
	var a := PackedFloat32Array()
	a.resize(n)
	var f1 := 0.0
	var f2 := 0.0
	for i in n:
		var t := float(i) / TAXA
		f1 += (_rng.randf_range(-1.0, 1.0) - f1) * 0.12
		f2 += (f1 - f2) * 0.2
		a[i] = (f1 - f2 * 0.5) * (0.7 + 0.3 * sin(t * 3.1) * sin(t * 1.3))
	return _normalizar(_fechar_laco(a, 2000), 0.6)


## Música original da jukebox: acordes lentos de piano elétrico (Rém9, Sib7M,
## Solm9 e Lá7), baixo e vassourinha, num laço de 16 segundos.
func _gerar_musica() -> PackedFloat32Array:
	var taxa := TAXA_MUSICA
	var n := int(taxa * 16.0)
	var a := PackedFloat32Array()
	a.resize(n)
	var acordes := [
		[146.83, 174.61, 220.0, 261.63, 329.63],
		[116.54, 146.83, 174.61, 220.0, 293.66],
		[98.0, 116.54, 146.83, 174.61, 220.0],
		[110.0, 138.59, 164.81, 196.0, 277.18],
	]
	var baixos := [73.42, 58.27, 49.0, 55.0]
	var melodia := [[0.5, 587.33], [1.5, 523.25], [2.5, 440.0], [5.0, 587.33], [6.0, 698.46], [9.0, 466.16], [10.5, 440.0], [13.0, 554.37], [14.0, 659.25]]
	for c in 4:
		var t0 := c * 4.0
		for repique in [0.0, 2.0]:
			var forca := 1.0 if repique == 0.0 else 0.55
			for f in acordes[c]:
				_nota(a, taxa, t0 + repique, 2.0, f, 0.09 * forca, 0.9)
		_nota(a, taxa, t0, 1.9, baixos[c], 0.35, 1.6)
		_nota(a, taxa, t0 + 2.0, 1.9, baixos[c] * 1.5, 0.25, 1.6)
	for m in melodia:
		_nota(a, taxa, m[0], 1.5, m[1], 0.08, 1.4)
	var filtro := 0.0
	for batida in 16:
		if batida % 2 == 1:
			var inicio := int(batida * taxa)
			for i in int(taxa * 0.3):
				var t := float(i) / taxa
				filtro += (_rng.randf_range(-1.0, 1.0) - filtro) * 0.5
				a[(inicio + i) % n] += filtro * 0.05 * exp(-t * 12.0) * minf(t * 60.0, 1.0)
	return _normalizar(a, 0.75)


## Soma uma nota no buffer em laço. Os senos saem de uma recorrência
## (y[n] = 2cos(w) y[n-1] - y[n-2]) e o decaimento é uma multiplicação por
## amostra, o que é bem mais rápido do que chamar sin() e exp() toda vez.
func _nota(a: PackedFloat32Array, taxa: int, inicio: float, duracao: float, freq: float, volume: float, decaimento: float) -> void:
	var n := a.size()
	var i0 := int(inicio * taxa)
	var total := int(duracao * taxa)
	var w := TAU * freq / taxa
	var c1 := 2.0 * cos(w)
	var y := 0.0
	var y_ant := -sin(w)
	var c2 := 2.0 * cos(2.0 * w)
	var h := 0.0
	var h_ant := -sin(2.0 * w)
	var env := 1.0
	var k := exp(-decaimento / taxa)
	var env_h := 0.25
	var k_h := exp(-(decaimento + 6.0) / taxa)
	var ataque := 200.0 / taxa
	var soltura := 8.0 / taxa
	for i in total:
		var forma := minf(i * ataque, 1.0) * minf((total - i) * soltura, 1.0)
		a[(i0 + i) % n] += (y * env + h * env_h) * forma * volume
		var proximo := c1 * y - y_ant
		y_ant = y
		y = proximo
		var proximo_h := c2 * h - h_ant
		h_ant = h
		h = proximo_h
		env *= k
		env_h *= k_h


func _gerar_passo(madeira: bool) -> PackedFloat32Array:
	var n := int(TAXA * 0.16)
	var a := PackedFloat32Array()
	a.resize(n)
	var filtro := 0.0
	for i in n:
		var t := float(i) / TAXA
		filtro += (_rng.randf_range(-1.0, 1.0) - filtro) * (0.35 if madeira else 0.12)
		var corpo := sin(TAU * (130.0 if madeira else 70.0) * t) * exp(-t * 40.0) * (0.9 if madeira else 0.4)
		a[i] = (filtro * 1.2 + corpo) * exp(-t * (30.0 if madeira else 22.0))
	return _normalizar(a, 0.8)


func _gerar_letra() -> PackedFloat32Array:
	var n := int(TAXA * 0.035)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / TAXA
		a[i] = (1.0 if fmod(t * 520.0, 1.0) < 0.5 else -1.0) * exp(-t * 90.0)
	return _normalizar(a, 0.6)


func _gerar_clique() -> PackedFloat32Array:
	var n := int(TAXA * 0.04)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / TAXA
		a[i] = _rng.randf_range(-1.0, 1.0) * exp(-t * 160.0) + sin(TAU * 1800.0 * t) * exp(-t * 120.0) * 0.5
	return _normalizar(a, 0.7)


## Susto: acorde grave e dissonante, chiado forte e um guincho agudo subindo.
func _gerar_susto() -> PackedFloat32Array:
	var n := int(TAXA * 3.0)
	var a := PackedFloat32Array()
	a.resize(n)
	var filtro := 0.0
	for i in n:
		var t := float(i) / TAXA
		var env := minf(t * 40.0, 1.0) * exp(-t * 1.3)
		var grave := 0.0
		for f in [55.0, 58.27, 61.74, 82.41]:
			grave += (fmod(t * f, 1.0) * 2.0 - 1.0) * 0.25
		filtro += (_rng.randf_range(-1.0, 1.0) - filtro) * 0.6
		var guincho := sin(TAU * (1600.0 * t + 300.0 * t * t)) * 0.3 * exp(-t * 2.0)
		a[i] = (grave * 0.8 + filtro * 0.6 * exp(-t * 3.0) + guincho) * env
	return _normalizar(a, 0.95)


func _gerar_pancada() -> PackedFloat32Array:
	var n := int(TAXA * 2.5)
	var a := PackedFloat32Array()
	a.resize(n)
	var fase := 0.0
	var filtro := 0.0
	for i in n:
		var t := float(i) / TAXA
		fase += lerpf(90.0, 28.0, minf(t / 0.8, 1.0)) / TAXA
		filtro += (_rng.randf_range(-1.0, 1.0) - filtro) * 0.05
		a[i] = (sin(TAU * fase) + filtro * 0.8) * exp(-t * 1.6) * minf(t * 300.0, 1.0)
	return _normalizar(a, 0.95)


## Risada do Elias: sílabas "ha" com voz rouca (harmônicos filtrados pelas
## formantes da vogal A), um sopro de ar no começo de cada sílaba e
## distorção. Uma cópia uma oitava abaixo e duas vezes mais lenta é somada
## por baixo: parecem duas vozes rindo juntas.
func _gerar_riso() -> PackedFloat32Array:
	var taxa := TAXA_MUSICA
	var duracao := 1.5
	var n := int(taxa * duracao)
	var voz := PackedFloat32Array()
	voz.resize(n)
	var silabas := []
	var t := 0.0
	var k := 0
	while t < duracao - 0.2:
		silabas.append([t, _rng.randf_range(0.11, 0.15), 240.0 + 80.0 * sin(k * 1.9) + _rng.randf_range(-20.0, 20.0)])
		t += _rng.randf_range(0.13, 0.2)
		k += 1
	var ganhos := PackedFloat32Array()
	ganhos.resize(13)
	var fase := 0.0
	for s in silabas:
		var i0 := int(s[0] * taxa)
		var total := int(s[1] * taxa)
		var f0: float = s[2]
		for h in range(1, 13):
			var fh := f0 * h
			ganhos[h] = exp(-pow((fh - 780.0) / 200.0, 2.0)) + 0.7 * exp(-pow((fh - 1250.0) / 260.0, 2.0)) + 0.25 * exp(-pow((fh - 2600.0) / 400.0, 2.0)) + 0.03
		for j in total:
			var tt := float(j) / taxa
			var envelope := minf(tt * 80.0, 1.0) * exp(-tt * 14.0)
			fase += f0 * (1.0 - tt * 0.8) / taxa
			var soma := 0.0
			for h in range(1, 13):
				soma += sin(TAU * fase * h) * ganhos[h]
			var ar := _rng.randf_range(-1.0, 1.0) * exp(-tt * 60.0) * 0.8
			if i0 + j < n:
				voz[i0 + j] += soma * envelope * 0.25 + ar
	for i in n:
		voz[i] = tanh(voz[i] * 2.2)
	var a := PackedFloat32Array()
	a.resize(n * 2)
	for i in n * 2:
		a[i] = (voz[i] if i < n else 0.0) + voz[i >> 1] * 0.6
	return _normalizar(a, 0.9)


## Tiro de revólver: estalo seco, estrondo grave que cai de tom e uma cauda
## de ruído grave (o eco do quarto). No fim, uma saturação suave.
func _gerar_tiro() -> PackedFloat32Array:
	var n := int(TAXA * 1.2)
	var a := PackedFloat32Array()
	a.resize(n)
	var f1 := 0.0
	var f2 := 0.0
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		var r := _rng.randf_range(-1.0, 1.0)
		f1 += (r - f1) * 0.35
		f2 += (r - f2) * 0.04
		fase += lerpf(110.0, 38.0, minf(t / 0.25, 1.0)) / TAXA
		var valor := r * exp(-t * 70.0) * 1.2 + f1 * exp(-t * 18.0) + sin(TAU * fase) * exp(-t * 6.0) * 1.2 + f2 * exp(-t * 3.5) * 2.5
		a[i] = tanh(valor * minf(t * 4000.0, 1.0) * 1.5)
	return _normalizar(a, 0.98)


func _gerar_recarga() -> PackedFloat32Array:
	var n := int(TAXA * 1.6)
	var a := PackedFloat32Array()
	a.resize(n)
	for inicio in [0.05, 0.38, 0.52, 0.64, 0.76, 0.88, 1.0, 1.4]:
		var i0 := int(inicio * TAXA)
		for j in int(TAXA * 0.05):
			var t := float(j) / TAXA
			if i0 + j < n:
				a[i0 + j] += _rng.randf_range(-1.0, 1.0) * exp(-t * 260.0) + sin(TAU * 2300.0 * t) * exp(-t * 180.0) * 0.6
	return _normalizar(a, 0.7)


func _gerar_impacto() -> PackedFloat32Array:
	var n := int(TAXA * 0.4)
	var a := PackedFloat32Array()
	a.resize(n)
	var filtro := 0.0
	for i in n:
		var t := float(i) / TAXA
		filtro += (_rng.randf_range(-1.0, 1.0) - filtro) * 0.08
		a[i] = sin(TAU * 70.0 * t) * exp(-t * 18.0) + filtro * 2.5 * exp(-t * 11.0)
	return _normalizar(a, 0.9)


## Grito da criatura: quatro serras desafinadas descendo de tom com vibrato,
## mais chiado, tudo saturado.
func _gerar_grito() -> PackedFloat32Array:
	var taxa := TAXA_MUSICA
	var n := int(taxa * 2.4)
	var a := PackedFloat32Array()
	a.resize(n)
	var fases := [0.0, 0.3, 0.6, 0.9]
	var desvios := [1.0, 1.013, 0.987, 1.5]
	for i in n:
		var t := float(i) / taxa
		var f := lerpf(1100.0, 260.0, minf(t / 2.0, 1.0)) * (1.0 + 0.06 * sin(TAU * 9.0 * t))
		var soma := 0.0
		for v in 4:
			fases[v] = fmod(fases[v] + f * desvios[v] / taxa, 1.0)
			soma += (fases[v] * 2.0 - 1.0) * 0.3
		var envelope := minf(t * 30.0, 1.0) * clampf((2.4 - t) / 0.6, 0.0, 1.0)
		a[i] = tanh((soma + _rng.randf_range(-0.3, 0.3)) * envelope * 2.0)
	return _normalizar(a, 0.95)


## Estalo de osso: três batidas secas com um toque agudo.
func _gerar_estalo() -> PackedFloat32Array:
	var n := int(TAXA * 0.16)
	var a := PackedFloat32Array()
	a.resize(n)
	for inicio in [0.0, 0.035, 0.08]:
		var i0 := int(inicio * TAXA)
		for j in n - i0:
			var t := float(j) / TAXA
			a[i0 + j] += _rng.randf_range(-1.0, 1.0) * exp(-t * 320.0) + sin(TAU * 1800.0 * t) * exp(-t * 160.0) * 0.4
	return _normalizar(a, 0.8)


func _gerar_objetivo() -> PackedFloat32Array:
	var n := int(TAXA * 1.2)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / TAXA
		var f := 392.0 if t < 0.25 else 587.33
		a[i] = sin(TAU * f * t) * exp(-fmod(t, 0.25 if t < 0.25 else 10.0) * 3.0) * 0.6
	return _normalizar(a, 0.6)
