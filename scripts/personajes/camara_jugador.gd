class_name CamaraJugador
extends Camera3D
## Cámara en primera persona con temblor por «trauma», empujón de FOV e
## inclinaciones. Todo se escala con la opción de movimiento de cámara.

const FOV_BASE := 72.0
const PASO_MUELLE := 1.0 / 120.0  ## segundos por paso de los muelles

var _trauma := 0.0
var fov_base := FOV_BASE  ## se puede animar (cinemáticas)
var _fov_extra := 0.0
var _fov_vel := 0.0
var _inclinacion := 0.0
var _golpe := Vector2.ZERO
## Empujón con muelle (grados: x = cabeceo, y = giro, z = alabeo): la cámara
## acompaña al golpe y rebota un poco al volver.
var _empuje := Vector3.ZERO
var _empuje_vel := Vector3.ZERO
var _zoom := 0.0
var _zoom_t := -1.0
var _zoom_dur := 1.0
var _ruido := FastNoiseLite.new()
var _t := 0.0


func _ready() -> void:
	near = 0.03
	far = 220.0
	fov = FOV_BASE
	current = true
	_ruido.frequency = 2.2


func temblor(cantidad: float) -> void:
	_trauma = clampf(_trauma + cantidad, 0.0, 1.0)


## Temblor que se mantiene mientras se llame (el taladro cerca).
func temblor_minimo(cantidad: float) -> void:
	_trauma = maxf(_trauma, clampf(cantidad, 0.0, 1.0))


## Zoom de cinemática en tiempo real (no le afecta la cámara lenta): entra
## rápido, se mantiene y sale suave.
func zoom_temporal(grados: float, segundos: float) -> void:
	_zoom = grados
	_zoom_dur = maxf(segundos, 0.1)
	_zoom_t = 0.0


func empuje_fov(grados: float) -> void:
	_fov_vel += grados * 22.0


func inclinar(grados: float) -> void:
	_inclinacion += grados


## Golpe recibido: la cabeza se va hacia el lado al que empuja el golpe
## (con rebote) y algo hacia arriba.
func golpeada(lado: float) -> void:
	_golpe += Vector2(lado * 6.0, 7.0)
	var g := Numeros.f("sensacion", "giro_recibir")
	_empuje_vel += Vector3(g * 9.0, -lado * g * 16.0, lado * g * 9.0)


## Empujón al pegar. «giro»: hacia dónde va el golpe (-1 izquierda, 1
## derecha); «cabeceo»: positivo hacia arriba (gancho), negativo hacia
## abajo (martillazo); «fuerza»: 1 un puñetazo normal.
func empujar(giro: float, cabeceo: float, fuerza: float = 1.0) -> void:
	var g := Numeros.f("sensacion", "empuje_camara") * fuerza
	_empuje_vel += Vector3(cabeceo * g * 14.0, -giro * g * 14.0, -giro * g * 8.0)


func _process(delta: float) -> void:
	var dt := Tiempo.real_delta
	_t += dt * 30.0
	var m := Ajustes.movimiento_camara
	_trauma = maxf(_trauma - dt * 1.6, 0.0)
	var s := _trauma * _trauma * m
	var rx := _ruido.get_noise_2d(_t, 0.0) * 4.0 * s
	var ry := _ruido.get_noise_2d(0.0, _t) * 4.0 * s
	var rz := _ruido.get_noise_2d(_t, _t) * 6.0 * s
	# Los muelles avanzan en pasos cortos: con pasos largos (pocos
	# fotogramas por segundo) se descontrolaban y la cámara temblaba.
	var pasos := ceili(dt / PASO_MUELLE)
	var h := dt / maxf(pasos, 1)
	for _i in pasos:
		_fov_vel += (-140.0 * _fov_extra - 14.0 * _fov_vel) * h
		_fov_extra += _fov_vel * h
		_empuje_vel += (-260.0 * _empuje - 20.0 * _empuje_vel) * h
		_empuje += _empuje_vel * h
	var z := 0.0
	if _zoom_t >= 0.0:
		_zoom_t += dt
		var p := _zoom_t / _zoom_dur
		z = _zoom * (smoothstep(0.0, 0.15, p) * (1.0 - smoothstep(0.7, 1.0, p)))
		if p >= 1.0:
			_zoom_t = -1.0
	fov = fov_base + _fov_extra * m - z * m
	_inclinacion = lerpf(_inclinacion, 0.0, 1.0 - exp(-6.0 * dt))
	_golpe = _golpe.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * dt))
	_empuje = _empuje.clamp(Vector3.ONE * -14.0, Vector3.ONE * 14.0)
	var e := _empuje * m
	rotation_degrees = Vector3(rx + _golpe.y * m + e.x, ry + _golpe.x * m + e.y, rz + _inclinacion * m - _golpe.x * 0.6 * m + e.z)
	h_offset = 0.0
