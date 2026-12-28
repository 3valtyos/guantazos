class_name EnemigoArbitro
extends EnemigoCamarero
## El árbitro, jefe del Futbolero ([DOC] capítulo 4 provisional): pega golpes
## normales y lanza tarjetas amarillas y rojas, que se esquivan como los vasos
## del Camarero (andando o con su tecla). Dos amarillas hacen una roja, que
## hace más daño y aturde un momento. 1 de cada 6 de sus ataques es un amago.
## Le acompañan los dos linieres (LinieresJefe), a los que no se puede pegar.

var amarillas := 0  ## amarillas que le han dado al jugador desde la última roja
var tarjetas := 0  ## tarjetas sacadas (para las pruebas)
var rojas := 0
var _lanza := false  ## este turno saca tarjeta
var _decidido := false
var _tarjeta := "amarilla"
var silbato: MeshInstance3D


func _al_crear() -> void:
	usa_bandeja = false
	seccion_lanzar = "arbitro"
	silbato = cuerpo.sostener(ModelosObjetos.futbol("silbato"), "i", Vector3(0, -0.12, -0.04), Vector3.ZERO, 0.8)


func _prob_amago() -> float:
	return Numeros.f("arbitro", "prob_amago")


func _pose_guardia() -> Dictionary:
	return Poses.guardia()


## Al recibir el turno decide si saca tarjeta (desde lejos) o pega.
func _acercarse(delta: float, dist: float) -> void:
	if not _decidido:
		_decidido = true
		_lanza = _lanza or randf() < Numeros.f("arbitro", "prob_tarjeta")
	if _lanza and tiene_turno and not detras_del_jugador():
		super(delta, dist)
	else:
		_acercarse_cuerpo(delta, dist)


func _fin_ataque() -> void:
	_decidido = false
	super()


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	super(lado, especial, factor_aviso, amago)
	if ataque and especial == "vaso":
		_lanza = false
		_tarjeta = "roja" if amarillas >= 1 else "amarilla"
		tarjetas += 1
		rojas += 1 if _tarjeta == "roja" else 0
		ataque.dano = Dificultad.dano_recibido(Numeros.f("tarjetas", "dano_" + _tarjeta))
		if pelea.hud:
			pelea.hud.bocadillos.decir(self, tr("TARJETA_" + _tarjeta.to_upper()), 1.2)


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.aviso(lado)
	# Saca la tarjeta del bolsillo y la levanta bien alta, como en el campo.
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(4, -10, 0), "hombro_d": Vector3(175, 0, 10), "codo_d": Vector3(10, 0, 0), "cabeza": Vector3(10, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.golpe(lado)
	return Poses.mezclar(Poses.lanzar(), {"torso": Vector3(-8, 18, 0)})


func _malla_proyectil() -> Mesh:
	return ModelosObjetos.futbol("tarjeta_" + _tarjeta)


func _al_acertar(a: Ataque) -> void:
	if a.especial != "vaso":
		return
	if _tarjeta == "roja":
		amarillas = 0
		jugador.aturdido = Numeros.f("tarjetas", "segundos_aturdido_roja")
		Efectos.estrellas(get_parent(), jugador.global_position + Vector3(0, 1.9, 0) - jugador.global_basis.z * 0.4)
		Sonido.efecto("golpe_fuerte", 0.0, 1.1)
	else:
		amarillas += 1


func _al_llegar_proyectil(v: Node3D) -> void:
	Efectos.impacto(v.get_parent(), v.global_position, Vector3.UP, false)
	Sonido.efecto("zas", -8.0, 1.6)


func _al_morir(_t: String) -> void:
	if silbato:
		silbato.visible = false


## Pruebas: saca una tarjeta en su próximo turno.
func provocar(cosa: String) -> void:
	if cosa == "tarjeta":
		_lanza = true
		if estado in ["rondar", "acercarse"]:
			tiene_turno = true
			cambiar("acercarse")
