class_name EnemigoAprendiz
extends Enemigo
## Los 5 Aprendices del campeón (barrio final, [DOC]): cada uno lleva una
## copia de los guantes de un jefe. Copias baratas: hacen lo mismo que los
## de verdad, pero a lo bruto y con su punto débil. Números en [aprendices].
##   cristal: pegan más fuerte, pero se rompen tras unos golpes y ya no.
##   hormigón: pegan muchísimo, pero avisan más despacio.
##   garfio: desde lejos te enganchan y te acercan de un tirón.
##   lana: cada pocos golpes que te dan, te atan los puños un momento.
##   cuernos: el golpe te lanza hacia atrás.

var copia := "cristal"
var golpes_dados := 0  ## estadísticas (pruebas)
var _cristal_roto := false
var _aciertos := 0


func _al_crear() -> void:
	copia = tipo.trim_prefix("aprendiz_")


static func A(clave: String) -> float:
	return Numeros.f("aprendices", clave)


func _prob_garfio(dist: float) -> bool:
	return copia == "garfio" and dist > Numeros.f("enemigos", "alcance_golpe") * 1.2 and dist < A("garfio_alcance") \
		and randf() < A("garfio_prob")


func _acercarse(delta: float, dist: float) -> void:
	if tiene_turno and not detras_del_jugador() and _prob_garfio(dist):
		combo_restante = 0
		_preparar_golpe(_elegir_lado(), "garfio")
		return
	super(delta, dist)


func _alcance() -> float:
	if ataque and ataque.especial == "garfio":
		return A("garfio_alcance")
	return super()


func _duracion_aviso() -> float:
	if copia == "hormigon":
		return super() * A("hormigon_aviso")
	return super()


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	super(lado, especial, factor_aviso, amago)
	if ataque == null:
		return
	match copia:
		"cristal":
			ataque.dano *= A("cristal_roto_multiplicador") if _cristal_roto else A("cristal_multiplicador")
		"hormigon":
			ataque.dano *= A("hormigon_multiplicador")
		"garfio":
			if especial == "garfio":
				ataque.dano = Dificultad.dano_recibido(A("garfio_dano"))


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial == "garfio":
		return Poses.espejo(Poses.mezclar(Poses.tirar(true), {"torso": Vector3(4, -25, 0)}))
	return super(lado, especial)


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial == "garfio":
		return Poses.espejo(Poses.tirar(false))
	return super(lado, especial)


func _lanzar_golpe() -> void:
	super()
	if ataque and not ataque.amago:
		golpes_dados += 1
		if ataque.especial == "garfio":
			Sonido.efecto("garfio", -2.0)
		if copia == "cristal" and not _cristal_roto and golpes_dados >= int(A("cristal_golpes")):
			_romper_cristal()


func _romper_cristal() -> void:
	_cristal_roto = true
	Sonido.efecto("cristal_roto", -2.0)
	Efectos.cristales(get_parent(), cuerpo.j.mano_d.global_position)
	Efectos.cristales(get_parent(), cuerpo.j.mano_i.global_position)
	if pelea and pelea.hud:
		pelea.hud.bocadillos.decir(self, tr("APRENDIZ_CRISTAL_ROTO"), 1.5)


func _al_acertar(a: Ataque) -> void:
	match copia:
		"garfio":
			if a.especial == "garfio":
				# Te engancha y te acerca de un tirón.
				var hacia := global_position - jugador.global_position
				hacia.y = 0
				var metros := minf(A("garfio_metros"), maxf(hacia.length() - 1.2, 0.0))
				jugador.empujar_metros(jugador.global_position - hacia.normalized(), metros)
		"lana":
			_aciertos += 1
			if _aciertos % int(A("lana_golpes")) == 0:
				jugador.bloquear_punos(A("lana_segundos"))
				Sonido.efecto("forcejeo", -4.0)
				if pelea and pelea.hud:
					pelea.hud.bocadillos.decir(self, tr("APRENDIZ_LANA_ATA"), 1.5)
		"cuernos":
			jugador.empujar_metros(global_position, A("cuernos_metros"))


func _aspecto() -> Dictionary:
	return Aspectos.de(tipo)
