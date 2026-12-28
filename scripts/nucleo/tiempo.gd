extends Node
## Control del tiempo: cámara lenta, paradas de golpe («hit stop») y
## tiempo real. Todo lo demás usa el delta normal, que ya va frenado.

signal lento_cambiado(activo: bool)

var lento := false:
	set(v):
		if v != lento:
			lento = v
			lento_cambiado.emit(v)
var factor_extra := 1.0  ## para cinemáticas (p. ej. golpe final a cámara lenta)
var real_delta := 0.0
var _parada_hasta := 0
var _ultimo := 0
var reloj_real := 0.0
var _grabando := false
var _ms_video := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	if Numeros.web():
		# Navegador: la física va a menos pasos por segundo. Si un fotograma
		# tarda, no se acumulan pasos de física (eso lo hacía ir aún más lento).
		Engine.physics_ticks_per_second = Numeros.i("web", "pasos_fisica")
		Engine.max_physics_steps_per_frame = Numeros.i("web", "max_pasos_por_fotograma")
	_ultimo = Time.get_ticks_usec()
	_grabando = Engine.get_write_movie_path() != ""


func _process(_d: float) -> void:
	var ahora := Time.get_ticks_usec()
	real_delta = minf(float(ahora - _ultimo) / 1000000.0, 0.1)
	_ultimo = ahora
	if _grabando:
		# Grabando un vídeo (--write-movie): el tiempo «real» es el del vídeo,
		# no lo que tarda el ordenador en dibujar cada fotograma.
		# (el delta de grabación es fijo y ya va escalado por time_scale)
		real_delta = _d / maxf(Engine.time_scale, 0.0001)
		_ms_video += real_delta * 1000.0
	reloj_real += real_delta
	var escala := 1.0
	if lento:
		escala *= Numeros.f("camara_lenta", "velocidad")
	escala *= factor_extra
	if _ms() < _parada_hasta:
		escala *= 0.02
	Engine.time_scale = escala


## Congela el juego un instante para que el golpe pese.
func parada(segundos: float) -> void:
	if segundos <= 0.0:
		return
	_parada_hasta = maxi(_parada_hasta, _ms() + int(segundos * 1000.0))


func en_parada() -> bool:
	return _ms() < _parada_hasta


func _ms() -> int:
	return int(_ms_video) if _grabando else Time.get_ticks_msec()


func reiniciar() -> void:
	lento = false
	factor_extra = 1.0
	_parada_hasta = 0
	Engine.time_scale = 1.0
