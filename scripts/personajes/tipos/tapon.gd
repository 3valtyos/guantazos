class_name EnemigoTapon
extends Enemigo
## El Tapón ([DOC] Futbolero): adulto diminuto. Solo se le da mirando hacia
## abajo: si el jugador pega con la vista al frente, el golpe le pasa por
## encima de la cabeza.


func recibir_golpe(cantidad: float, desde: Node3D, tipo_golpe: String = "normal") -> bool:
	if desde is Jugador and not mira_abajo(desde as Jugador):
		var j := desde as Jugador
		j.maniobra_fallida.emit("mira_abajo")
		cuerpo.aplastar(-1.0)
		Sonido.efecto("zas", -10.0, 1.4)
		if pelea and pelea.hud and not Partida.d.tutoriales.has("tapon"):
			Partida.d.tutoriales["tapon"] = true
			pelea.hud.mostrar_tutorial(tr("TUTORIAL_TAPON"), 5.0)
		return false
	return super(cantidad, desde, tipo_golpe)


static func mira_abajo(j: Jugador) -> bool:
	return rad_to_deg(j.cabeza.rotation.x) <= -Numeros.f("tapon", "grados_mirar_abajo")


## Tan bajito, casi siempre pega a las piernas.
func _elegir_lado() -> String:
	if _lado_proximo == "" and randf() < 0.4:
		return "bajo"
	return super()
