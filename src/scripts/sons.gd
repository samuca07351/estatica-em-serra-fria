extends Node
## Sons do jogo gerados por código (síntese simples), sem nenhum arquivo de áudio:
## ondas quadrada, triangular e senoidal, ruído filtrado e envelopes que decaem.
## A música é um laço de 8 segundos (4 compassos a 120 batidas por minuto).

const TAXA := 22050

var _tiro: AudioStreamPlayer
var _impacto: AudioStreamPlayer
var _explosao: AudioStreamPlayer
var _explosao_grande: AudioStreamPlayer
var _dano: AudioStreamPlayer
var _cristal: AudioStreamPlayer
var _nivel: AudioStreamPlayer
var _fim: AudioStreamPlayer
var _musica: AudioStreamPlayer


func _ready() -> void:
	_tiro = _tocador(_gerar_tiro(), -15.0, 6)
	_impacto = _tocador(_gerar_explosao(0.18, 11), -12.0, 4)
	_explosao = _tocador(_gerar_explosao(0.7, 3), -6.0, 6)
	_explosao_grande = _tocador(_gerar_explosao(1.4, 5), -3.0, 3)
	_dano = _tocador(_gerar_dano(), -4.0, 2)
	_cristal = _tocador(_gerar_arpejo([1046.5, 1318.5, 1568.0, 2093.0], 0.07), -10.0, 2)
	_nivel = _tocador(_gerar_arpejo([659.3, 987.8], 0.12), -10.0, 2)
	_fim = _tocador(_gerar_arpejo([523.3, 392.0, 311.1, 261.6], 0.22), -6.0, 1)
	_musica = _tocador(_gerar_musica(), -13.0, 1)
	_musica.play()


func tiro() -> void:
	_tiro.play()


func impacto() -> void:
	_impacto.play()


func explosao(grande: bool) -> void:
	if grande:
		_explosao_grande.play()
	else:
		_explosao.play()


func dano() -> void:
	_dano.play()
	_explosao_grande.play()


func cristal() -> void:
	_cristal.play()


func nivel() -> void:
	_nivel.play()


func fim() -> void:
	_fim.play()


func _tocador(som: AudioStreamWAV, volume_db: float, polifonia: int) -> AudioStreamPlayer:
	var tocador := AudioStreamPlayer.new()
	tocador.stream = som
	tocador.volume_db = volume_db
	tocador.max_polyphony = polifonia
	add_child(tocador)
	return tocador


## Converte amostras (-1 a 1) em um áudio WAV de 16 bits.
func _para_wav(amostras: PackedFloat32Array, repetir := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(amostras.size() * 2)
	for i in amostras.size():
		bytes.encode_s16(i * 2, int(clampf(amostras[i], -1.0, 1.0) * 32767.0))
	var som := AudioStreamWAV.new()
	som.format = AudioStreamWAV.FORMAT_16_BITS
	som.mix_rate = TAXA
	som.stereo = false
	som.data = bytes
	if repetir:
		som.loop_mode = AudioStreamWAV.LOOP_FORWARD
		som.loop_begin = 0
		som.loop_end = amostras.size()
	return som


func _gerar_tiro() -> AudioStreamWAV:
	# Onda quadrada com a frequência caindo rápido: o "piu" do laser.
	var n := int(TAXA * 0.16)
	var a := PackedFloat32Array()
	a.resize(n)
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		var frequencia := 1500.0 * exp(-t * 14.0) + 260.0
		fase = fmod(fase + frequencia / TAXA, 1.0)
		var onda := 1.0 if fase < 0.5 else -1.0
		a[i] = onda * exp(-t * 20.0) * 0.4
	return _para_wav(a)


func _gerar_explosao(duracao: float, semente: int) -> AudioStreamWAV:
	# Ruído branco passando por um filtro passa-baixa que vai fechando, mais um "tum" grave.
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var n := int(TAXA * duracao)
	var a := PackedFloat32Array()
	a.resize(n)
	var filtrado := 0.0
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		var corte := 0.35 * exp(-t * 3.0 / duracao) + 0.03
		filtrado += (rng.randf_range(-1.0, 1.0) - filtrado) * corte
		fase += (55.0 + 70.0 * exp(-t * 9.0)) / TAXA
		var grave := sin(TAU * fase) * exp(-t * 7.0)
		var envelope := exp(-t * 4.5 / duracao)
		a[i] = (filtrado * 1.6 + grave * 0.6) * envelope
	return _para_wav(a)


func _gerar_dano() -> AudioStreamWAV:
	# Tom descendente "quebrado" (quadrada) para quando a nave é atingida.
	var n := int(TAXA * 0.5)
	var a := PackedFloat32Array()
	a.resize(n)
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		fase = fmod(fase + (420.0 * exp(-t * 3.0) + 80.0) / TAXA, 1.0)
		var onda := 1.0 if fase < 0.35 else -1.0
		a[i] = onda * exp(-t * 5.0) * 0.35
	return _para_wav(a)


func _gerar_arpejo(notas: Array, duracao_nota: float) -> AudioStreamWAV:
	# Notas em sequência com onda triangular (som de "pegou um item").
	var por_nota := int(TAXA * duracao_nota)
	var cauda := int(TAXA * 0.25)
	var n := por_nota * notas.size() + cauda
	var a := PackedFloat32Array()
	a.resize(n)
	for k in notas.size():
		var frequencia: float = notas[k]
		var inicio := k * por_nota
		for i in range(inicio, n):
			var t := float(i - inicio) / TAXA
			var fase := fmod(t * frequencia, 1.0)
			var triangular := 4.0 * absf(fase - 0.5) - 1.0
			a[i] += triangular * exp(-t * 9.0) * 0.3
	return _para_wav(a)


func _gerar_musica() -> AudioStreamWAV:
	# 4 compassos (Lá menor, Fá, Dó, Sol) a 120 BPM: baixo, arpejo, bumbo e chimbal.
	var batida := 0.5
	var compasso := batida * 4.0
	var n := int(TAXA * compasso * 4.0)
	var a := PackedFloat32Array()
	a.resize(n)
	var acordes := [
		[110.0, 130.81, 164.81],
		[87.31, 110.0, 130.81],
		[130.81, 164.81, 196.0],
		[98.0, 123.47, 146.83],
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var ruido_anterior := 0.0
	for i in n:
		var t := float(i) / TAXA
		var acorde: Array = acordes[int(t / compasso) % 4]
		var raiz: float = acorde[0]

		# Baixo: colcheias, alternando a fundamental e a oitava, onda quadrada suave.
		var colcheia := int(t / (batida * 0.5))
		var t_colcheia := fmod(t, batida * 0.5)
		var f_baixo := raiz * (2.0 if colcheia % 4 == 2 else 1.0)
		var baixo := (1.0 if fmod(t * f_baixo, 1.0) < 0.5 else -1.0) * exp(-t_colcheia * 5.0) * 0.11

		# Arpejo: semicolcheias percorrendo as notas do acorde duas oitavas acima.
		var semicolcheia := int(t / (batida * 0.25))
		var t_semi := fmod(t, batida * 0.25)
		var f_arpejo: float = acorde[semicolcheia % 3] * 4.0
		var fase := fmod(t * f_arpejo, 1.0)
		var arpejo := (4.0 * absf(fase - 0.5) - 1.0) * exp(-t_semi * 14.0) * 0.07

		# Bumbo nos tempos 1 e 3: seno com a frequência caindo.
		var t_batida := fmod(t, batida)
		var tempo_do_compasso := int(t / batida) % 4
		var bumbo := 0.0
		if tempo_do_compasso == 0 or tempo_do_compasso == 2:
			bumbo = sin(TAU * (50.0 * t_batida + 9.0 * (1.0 - exp(-t_batida * 30.0)))) * exp(-t_batida * 9.0) * 0.32

		# Chimbal no contratempo: ruído com passa-alta, bem curto.
		var ruido := rng.randf_range(-1.0, 1.0)
		var agudo := ruido - ruido_anterior
		ruido_anterior = ruido
		var chimbal := 0.0
		if t_batida > batida * 0.5:
			chimbal = agudo * exp(-(t_batida - batida * 0.5) * 45.0) * 0.05

		a[i] = baixo + arpejo + bumbo + chimbal
	return _para_wav(a, true)
