class_name Maestria
extends Node
## El mano a mano con un maestro, en tres fases según su vida ([PROPUESTA]):
## - Cada fase el maestro sale más magullado (moratones, arañazos, ropa rota),
##   avisa algo más rápido y encadena más golpes seguidos (series).
## - Guardia: a veces para tus puñetazos de frente; cuando él pega, se queda
##   descubierto. Si le pegas contra la guardia, puede devolvértela enseguida.
## - La barra de guardia se llena con cada esquiva con tecla, cada golpe en un
##   hueco y (poco) con los golpes parados. Llena, la guardia se rompe: queda
##   aturdido y recibe más daño un momento.
## Números en config/numeros.cfg, sección [maestria].

signal fase_cambiada(fase: int)
signal guardia_rota

var e: Enemigo
var fase := 1
var guardia := 0.0  ## 0..1
var rota := 0.0  ## segundos que le quedan con la guardia rota
var golpes_serie_hechos := 0
var serie_activa := false  ## hay una serie en marcha (desde el primer aviso)
var golpes_en_hueco := 0  ## golpes que le han entrado desde su último ataque
var _cambiando := 0.0
var _aspecto_base: Dictionary
## Para las pruebas.
var bloqueos := 0
var respuestas := 0
var roturas := 0
var series_largas := 0


func montar(enemigo: Enemigo) -> void:
	e = enemigo
	e.maestria = self
	_aspecto_base = e.cuerpo.aspecto.duplicate()
	var m := N("multiplicador_vida")
	e.vida_max *= m
	e.vida = e.vida_max


static func N(clave: String) -> float:
	return Numeros.f("maestria", clave)


func _process(delta: float) -> void:
	if e == null or not is_instance_valid(e) or e.vida <= 0.0:
		return
	var dt := delta
	guardia = maxf(guardia - N("guardia_baja_por_segundo") * dt, 0.0)
	if rota > 0.0:
		rota -= dt
		if rota <= 0.0:
			guardia = 0.0
	if _cambiando > 0.0:
		_cambiando -= dt
		if _cambiando <= 0.0 and e.estado == "cambio_fase":
			e.cambiar("rondar")
			e.descanso = 0.4
			e.cuerpo.pose(e._pose_guardia(), 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)
		return
	var v := e.vida / maxf(e.vida_max, 1.0)
	var deberia := 1
	if v <= N("umbral_fase_3"):
		deberia = 3
	elif v <= N("umbral_fase_2"):
		deberia = 2
	if deberia > fase:
		_pasar_a_fase(deberia)


# ---------------------------------------------------------------------
#  Fases
# ---------------------------------------------------------------------
func _pasar_a_fase(f: int) -> void:
	fase = f
	golpes_serie_hechos = 0
	rota = 0.0
	guardia = 0.0
	e.cancelar_ataque()
	if e.pelea:
		e.pelea.devolver_turno(e)
	e.cambiar("cambio_fase")
	_cambiando = N("segundos_cambio_fase")
	# Más magullado: moratones, arañazos y la ropa rota.
	var asp := _aspecto_base.duplicate()
	asp["danos"] = f - 1
	e.cuerpo.cambiar_aspecto(asp)
	e.cuerpo.pose(Poses.aturdido(), 0.12)
	e.cuerpo.aplastar(4.0)
	e.cuerpo.destellar(1.0)
	var padre := e.get_parent()
	var cab := e.cuerpo.pos_cabeza()
	Efectos.impacto(padre, cab - Vector3(0, 0.3, 0), Vector3.UP, true)
	Efectos.polvo(padre, e.global_position, 18)
	Efectos.jirones(padre, cab - Vector3(0, 0.55, 0), e.cuerpo.aspecto.get("camiseta", Color(0.5, 0.5, 0.5)))
	Sonido.efecto("golpe_fuerte", -2.0, 0.8)
	if e.jugador and e.jugador.camara:
		e.jugador.camara.temblor(0.45)
	if e.pelea and e.pelea.hud:
		e.pelea.hud.bocadillos.decir(e, tr("MAESTRO_FASE_%d" % f), 1.6)
	# Tras el gesto, se recompone en guardia, ya enfadado.
	var tw := e.create_tween()
	tw.tween_interval(N("segundos_cambio_fase") * 0.45)
	tw.tween_callback(func() -> void:
		if is_instance_valid(e) and e.estado == "cambio_fase":
			e.cuerpo.pose(Poses.mezclar(e._pose_guardia(), {"torso": Vector3(-12, 0, 0), "cabeza": Vector3(-10, 0, 0)}), 0.2, Tween.TRANS_BACK, Tween.EASE_OUT)
			e.cuerpo.aplastar(-3.0))
	fase_cambiada.emit(f)


func cambiando() -> bool:
	return _cambiando > 0.0


# ---------------------------------------------------------------------
#  Series de golpes
# ---------------------------------------------------------------------
func golpes_serie() -> int:
	return int(N("golpes_serie_%d" % fase))


func factor_aviso() -> float:
	return N("aviso_fase_%d" % fase)


## Al acabar un golpe: ¿sigue la serie? (aunque lo hayan esquivado).
func otro_golpe() -> bool:
	if not serie_activa:
		return false
	golpes_serie_hechos += 1
	if golpes_serie_hechos < golpes_serie() and rota <= 0.0 and not cambiando():
		if golpes_serie_hechos == 1:
			series_largas += 1
		return true
	fin_serie()
	return false


func fin_serie() -> void:
	golpes_serie_hechos = 0
	serie_activa = false


## Mientras quedan golpes de la serie, apenas se recupera entre uno y otro.
func en_mitad_de_serie() -> bool:
	return serie_activa and golpes_serie_hechos + 1 < golpes_serie() and rota <= 0.0 and not cambiando()


# ---------------------------------------------------------------------
#  Guardia
# ---------------------------------------------------------------------
## Antes de recibir un golpe. Devuelve el daño que le entra, o -1 si lo para.
func antes_de_recibir(cantidad: float, desde: Node3D, tipo: String) -> float:
	if cambiando():
		return -1.0
	if rota > 0.0:
		return cantidad * N("multiplicador_guardia_rota")
	var tecnica := tipo.begins_with("tecnica_")
	if tecnica:
		_llenar(N("guardia_por_tecnica"))
		return cantidad
	# Cuando pega (o se recupera de pegar) está descubierto: el hueco. Pero
	# solo unos pocos golpes: luego se recompone y se cubre (con la guardia
	# rota, en cambio, barra libre).
	if e.estado in ["aviso", "golpe", "recuperar", "aturdido", "clavado", "barrido", "limpiandose"]:
		if e.estado in ["aviso", "golpe", "recuperar", "aturdido"]:
			golpes_en_hueco += 1
			if golpes_en_hueco > int(N("golpes_por_hueco")):
				if e.estado in ["aviso", "golpe"]:
					# Mientras carga el golpe, se tapa con el otro brazo.
					bloqueos += 1
					Sonido.efecto("bloqueo", -4.0, randf_range(1.0, 1.15))
					e.cuerpo.aplastar(1.0)
					return cantidad * (1.0 - N("reduccion_bloqueo"))
				return _bloquear(cantidad, true)
			if e.estado in ["recuperar", "aturdido"]:
				_llenar(N("guardia_por_golpe_hueco"))
		return cantidad
	if desde == null:
		return cantidad
	var hacia := desde.global_position - e.global_position
	hacia.y = 0
	var de_frente := rad_to_deg((-e.global_basis.z).angle_to(hacia.normalized())) < N("angulo_bloqueo")
	var bloquea := e.estado == "cubierto" or randf() < N("prob_bloqueo_%d" % fase)
	if not (de_frente and bloquea):
		return cantidad
	return _bloquear(cantidad, false)


func _bloquear(cantidad: float, tras_hueco: bool) -> float:
	bloqueos += 1
	_llenar(N("guardia_por_bloqueo"))
	if rota > 0.0:
		return cantidad * N("multiplicador_guardia_rota")
	Sonido.efecto("bloqueo", -2.0, randf_range(0.95, 1.1))
	e.cuerpo.aplastar(1.5)
	if e.estado != "cubierto":
		# Se cubre un momento y, si puede, te la devuelve enseguida.
		e.cancelar_ataque()
		e._cubrirse()
		e.t_estado = maxf(Numeros.f("enemigos", "segundos_cubierto") - N("segundos_bloqueo"), 0.0)
		if tras_hueco or randf() < N("prob_respuesta_%d" % fase):
			# Te la devuelve al bajar la guardia (en el mano a mano nadie más
			# espera turno).
			e.descanso = 0.0
			e.tiene_turno = true
			respuestas += 1
	return cantidad * (1.0 - N("reduccion_bloqueo"))


## Empieza un ataque suyo: se abre un hueco nuevo.
func nuevo_ataque() -> void:
	golpes_en_hueco = 0


## Esquivado con su tecla.
func al_esquivado() -> void:
	_llenar(N("guardia_por_esquiva"))


func _llenar(cuanto: float) -> void:
	if rota > 0.0 or cuanto <= 0.0:
		return
	guardia = minf(guardia + cuanto, 1.0)
	if guardia >= 1.0:
		_romper()


func _romper() -> void:
	roturas += 1
	rota = N("segundos_guardia_rota")
	golpes_serie_hechos = 0
	e.cancelar_ataque()
	if e.pelea:
		e.pelea.devolver_turno(e)
	e.aturdir(rota)
	e.cuerpo.aplastar(5.0)
	e.cuerpo.destellar(1.0)
	Efectos.cristales(e.get_parent(), e.cuerpo.pos_cabeza() - Vector3(0, 0.4, 0))
	Efectos.estrellas(e.get_parent(), e.cuerpo.pos_cabeza() + Vector3(0, 0.3, 0))
	Sonido.efecto("cristal_roto", -2.0, 0.8)
	if e.jugador and e.jugador.camara:
		e.jugador.camara.temblor(0.3)
	if e.pelea and e.pelea.hud:
		e.pelea.hud.aviso_grande(tr("MAESTRO_GUARDIA_ROTA"))
	guardia_rota.emit()
