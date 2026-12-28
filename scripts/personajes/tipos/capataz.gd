class_name EnemigoCapataz
extends Enemigo
## El capataz, jefe de Obras ([DOC] capítulo 2 provisional), con guantes de
## hormigón. Fase 1: está en la grúa (GruaJefe). Fase 2, mano a mano: pega
## lento pero muy fuerte; su golpe especial es un mazazo con los dos puños
## de hormigón, de arriba abajo, que se esquiva con S.

func _al_crear() -> void:
	radio_golpe = 0.6


func _duracion_aviso() -> float:
	return super() * Numeros.f("capataz", "factor_aviso")


func empezar_ataque() -> void:
	if randf() < Numeros.f("capataz", "prob_mazazo"):
		combo_restante = 0
		_preparar_golpe("alto", "mazazo")
	else:
		super()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	return Poses.mazazo(true) if especial == "mazazo" else super(lado, especial)


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	return Poses.mazazo(false) if especial == "mazazo" else super(lado, especial)


func _al_acertar(a: Ataque) -> void:
	jugador.camara.temblor(0.5 if a.especial == "mazazo" else 0.3)
	Sonido.efecto("golpe_objeto", -2.0, 0.6)


func _al_fallar(a: Ataque) -> void:
	super(a)
	if a.especial == "mazazo":
		# El hormigón da contra el suelo.
		Efectos.polvo(get_parent(), global_position - global_basis.z * 1.0, 24)
		Sonido.efecto("caida", 0.0, 0.6)
		jugador.camara.temblor(0.3)
