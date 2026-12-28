class_name EnemigoPalas
extends EnemigoMartillo
## El de las Palas ([DOC] Playa): pega con una pala de playa. Pelea como el del
## Martillo (a veces un palazo de arriba, que se esquiva con S), con su pala y
## sus números en [palas].


func _al_crear() -> void:
	seccion = "palas"
	martillo = cuerpo.sostener(ModelosObjetos.playa("pala"), "d", Vector3(0, -0.14, -0.02), Vector3(-90, 0, 0))


func _al_acertar(a: Ataque) -> void:
	Sonido.efecto("golpe_objeto", -3.0, 1.3)
	if a.lado == "alto":
		jugador.camara.temblor(0.2)


func _al_fallar(a: Ataque) -> void:
	if a.lado == "alto" and a.resuelto == "esquivado":
		Efectos.arena(get_parent(), global_position - global_basis.z * 1.0, Vector3.UP, 14)
