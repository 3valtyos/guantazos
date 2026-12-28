class_name RecursosJugador
extends RefCounted
## Las tres barras del jugador: vida, energía y concentración.
## Lógica pura (sin nodos) para poder probarla.

signal vida_cambiada(vida: float, maxima: float)

var vida := 100.0
var vida_max := 100.0
var energia := 100.0
var energia_max := 100.0
var concentracion := 100.0
var concentracion_max := 100.0
var agotado := false  ## energía a cero: no puede pegar hasta recuperar un poco
var _sin_pegar := 99.0


func _init() -> void:
	reiniciar_maximos()


func reiniciar_maximos() -> void:
	vida_max = Numeros.f("jugador", "vida_maxima")
	energia_max = Numeros.f("energia", "maxima")
	concentracion_max = Numeros.f("concentracion", "maxima")


func llenar() -> void:
	reiniciar_maximos()
	vida = vida_max
	energia = energia_max
	concentracion = concentracion_max
	agotado = false


func puede_pegar(coste: float = -1.0) -> bool:
	if coste < 0.0:
		coste = Numeros.f("energia", "coste_punetazo")
	return not agotado and energia >= coste


## Gasta la energía de un puñetazo o técnica. Devuelve false si no alcanza.
func gastar(coste: float) -> bool:
	if not puede_pegar(coste):
		return false
	energia -= coste
	_sin_pegar = 0.0
	if energia < Numeros.f("energia", "coste_punetazo"):
		agotado = true
	return true


## Clic sin energía: si el jugador sigue machacando, no descansa.
func intento_sin_energia() -> void:
	if Numeros.i("energia", "clic_agotado_reinicia_espera") == 1:
		_sin_pegar = 0.0


func acierto() -> void:
	concentracion = minf(concentracion + Numeros.f("concentracion", "recarga_por_acierto"), concentracion_max)


## dt_juego: tiempo de juego · dt_real: tiempo real · concentrando: Mayús en pelea
func actualizar(dt_juego: float, dt_real: float, concentrando: bool, factor_gasto: float = 1.0) -> void:
	_sin_pegar += dt_juego
	if _sin_pegar >= Numeros.f("energia", "espera_antes_de_recuperar"):
		energia = minf(energia + Numeros.f("energia", "recuperacion_por_segundo") * Guantes.recarga_2("energia") * dt_juego, energia_max)
	if agotado and energia >= Numeros.f("energia", "minima_para_volver_a_pegar"):
		agotado = false
	if concentrando:
		concentracion = maxf(concentracion - Numeros.f("concentracion", "gasto_por_segundo_real") * factor_gasto * dt_real, 0.0)
	else:
		concentracion = minf(concentracion + Numeros.f("concentracion", "recarga_por_segundo") * Guantes.recarga_2("concentracion") * dt_real, concentracion_max)


func danar(cantidad: float) -> void:
	vida = maxf(vida - cantidad, 0.0)
	vida_cambiada.emit(vida, vida_max)


## Cura un porcentaje de la vida máxima (0..1).
func curar(fraccion: float) -> void:
	vida = minf(vida + vida_max * fraccion, vida_max)
	vida_cambiada.emit(vida, vida_max)


func curar_hasta(valor: float) -> void:
	vida = maxf(vida, minf(valor, vida_max))
	vida_cambiada.emit(vida, vida_max)
