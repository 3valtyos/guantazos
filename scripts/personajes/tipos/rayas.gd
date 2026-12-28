class_name EnemigoRayas
extends EnemigoCamarero
## El del traje de rayas ([DOC] Superhéroes, diseño propio): traje ceñido
## rojo y azul con anillos negros en el pecho. Su ataque es lanzar: tira una
## bola de cinta pegajosa desde lejos. Se esquiva como los vasos del Camarero
## (apartándose o con su tecla). Números en [rayas].

var lanzadas := 0  ## estadísticas (pruebas)


func _al_crear() -> void:
	usa_bandeja = false
	seccion_lanzar = "rayas"


func _pose_guardia() -> Dictionary:
	return Poses.guardia()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.aviso(lado)
	# Agachado, con la mano atrás preparando el lanzamiento.
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(10, -24, 0), "hombro_d": Vector3(-40, 0, 40), "codo_d": Vector3(60, 0, 0),
		"pierna_d": Vector3(-20, 0, 0), "rodilla_d": Vector3(40, 0, 0), "pierna_i": Vector3(-20, 0, 0), "rodilla_i": Vector3(40, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.golpe(lado)
	return Poses.mezclar(Poses.lanzar(), {"torso": Vector3(-6, 20, 0)})


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	super(lado, especial, factor_aviso, amago)
	if ataque and especial == "vaso":
		ataque.dano = Dificultad.dano_recibido(Numeros.f("rayas", "dano_proyectil"))


func _lanzar_golpe() -> void:
	super()
	if ataque and ataque.especial == "vaso":
		lanzadas += 1


func _malla_proyectil() -> Mesh:
	return ModelosObjetos.superheroes("cinta")


func _al_llegar_proyectil(v: Node3D) -> void:
	Sonido.efecto("golpe_objeto", -6.0, 1.4)
	Efectos.polvo(v.get_parent(), v.global_position, 6)


func _al_acertar(a: Ataque) -> void:
	if a.especial == "vaso":
		jugador.camara.temblor(0.2)
