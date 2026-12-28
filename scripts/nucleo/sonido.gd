extends Node
## Música, efectos y voces. Si falta un archivo, no suena y el juego sigue.
## En cámara lenta el sonido se apaga (filtro) y se oyen los latidos.

const CARPETA_AUDIO := "res://audio/"
const CARPETA_VOCES := "res://voces/"

var _cache := {}
var _pool: Array[AudioStreamPlayer] = []
var _musica_base: AudioStreamPlayer
var _musica_pelea: AudioStreamPlayer
var _latidos: AudioStreamPlayer
var _voz: AudioStreamPlayer
var _filtro_musica: AudioEffectLowPassFilter
var _filtro_efectos: AudioEffectLowPassFilter
var _intensidad := 0.0
var _intensidad_obj := 0.0
var _lento := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_crear_buses()
	for i in 24:
		var p := AudioStreamPlayer.new()
		p.bus = "Efectos"
		add_child(p)
		_pool.append(p)
	_musica_base = _reproductor("Musica")
	_musica_pelea = _reproductor("Musica")
	_latidos = _reproductor("Latidos")
	_voz = _reproductor("Voces")
	Tiempo.lento_cambiado.connect(func(_a: bool) -> void: pass)


func _reproductor(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _crear_buses() -> void:
	for nombre in ["Musica", "Efectos", "Voces", "Latidos"]:
		if AudioServer.get_bus_index(nombre) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nombre)
			AudioServer.set_bus_send(i, "Master")
	_filtro_musica = AudioEffectLowPassFilter.new()
	_filtro_musica.cutoff_hz = 20000
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Musica"), _filtro_musica)
	_filtro_efectos = AudioEffectLowPassFilter.new()
	_filtro_efectos.cutoff_hz = 20000
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Efectos"), _filtro_efectos)


func _cargar(ruta_sin_ext: String) -> AudioStream:
	if _cache.has(ruta_sin_ext):
		return _cache[ruta_sin_ext]
	var s: AudioStream = null
	for ext in [".ogg", ".wav", ".mp3"]:
		if ResourceLoader.exists(ruta_sin_ext + ext):
			s = load(ruta_sin_ext + ext)
			break
	_cache[ruta_sin_ext] = s
	return s


## Efecto con algo de variación de tono para que no canse.
var _ultima := {}  ## nombre -> última variante sonada


func efecto(nombre: String, volumen_db: float = 0.0, tono: float = 1.0, variacion: float = 0.07) -> void:
	var s := _cargar(CARPETA_AUDIO + nombre)
	if s == null:
		var variantes := []
		for k in range(1, 6):
			var v := _cargar(CARPETA_AUDIO + nombre + "_%d" % k)
			if v:
				variantes.append(v)
		if variantes.is_empty():
			return
		# Sin repetir la misma variante dos veces seguidas.
		s = variantes.pick_random()
		if variantes.size() > 1 and _ultima.get(nombre) == s:
			variantes.erase(s)
			s = variantes.pick_random()
		_ultima[nombre] = s
	for p in _pool:
		if not p.playing:
			p.stream = s
			p.volume_db = volumen_db
			p.pitch_scale = maxf(0.05, tono * randf_range(1.0 - variacion, 1.0 + variacion))
			p.play()
			return


# ---------------------------------------------------------------------
#  Música: una base callejera y una capa más intensa para las peleas.
# ---------------------------------------------------------------------

func musica(barrio: String) -> void:
	var b := _cargar(CARPETA_AUDIO + "musica_" + barrio)
	var p := _cargar(CARPETA_AUDIO + "musica_" + barrio + "_pelea")
	if b == null:
		b = _cargar(CARPETA_AUDIO + "musica_base")
		p = _cargar(CARPETA_AUDIO + "musica_base_pelea")
	if b == null or _musica_base.stream == b:
		return
	_en_bucle(b)
	_en_bucle(p)
	_musica_base.stream = b
	_musica_pelea.stream = p
	_musica_base.play()
	if p:
		_musica_pelea.play()
	_musica_pelea.volume_db = -60.0


func parar_musica() -> void:
	_musica_base.stop()
	_musica_pelea.stop()
	_musica_base.stream = null


## 0 = explorando · 1 = pelea
func intensidad(valor: float) -> void:
	_intensidad_obj = valor


func _process(_d: float) -> void:
	var dt := Tiempo.real_delta
	_intensidad = move_toward(_intensidad, _intensidad_obj, dt * 0.8)
	_musica_pelea.volume_db = linear_to_db(maxf(_intensidad, 0.0001))
	_musica_base.volume_db = linear_to_db(1.0 - _intensidad * 0.25)
	# Cámara lenta: el sonido se apaga y entran los latidos
	var objetivo := 1.0 if Tiempo.lento else 0.0
	_lento = move_toward(_lento, objetivo, dt * 6.0)
	var corte := lerpf(20000.0, 500.0, _lento)
	_filtro_musica.cutoff_hz = corte
	_filtro_efectos.cutoff_hz = lerpf(20000.0, 1400.0, _lento)
	if _lento > 0.01:
		if not _latidos.playing:
			_latidos.stream = _cargar(CARPETA_AUDIO + "latidos")
			_en_bucle(_latidos.stream)
			if _latidos.stream:
				_latidos.play()
		_latidos.volume_db = linear_to_db(_lento)
	elif _latidos.playing:
		_latidos.stop()


func _en_bucle(s: AudioStream) -> void:
	if s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		if w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
	elif s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true


# ---------------------------------------------------------------------
#  Voces
# ---------------------------------------------------------------------

## Reproduce una frase hablada. Devuelve su duración, o -1 si falta el audio
## (entonces solo sale el subtítulo).
func voz(archivo: String) -> float:
	var s := _cargar(CARPETA_VOCES + Ajustes.idioma_voces + "/" + archivo)
	if s == null:
		return -1.0
	_voz.stream = s
	_voz.play()
	return s.get_length()


func callar() -> void:
	_voz.stop()
