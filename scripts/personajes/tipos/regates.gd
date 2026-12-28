class_name EnemigoRegates
extends Enemigo
## El Regates ([DOC] Futbolero): extremo que regatea y finge golpes. Es quien
## enseña los amagos: 1 de cada 4 de sus ataques es un amago.

var _regate := 0.0


func _prob_amago() -> float:
	return Numeros.f("regates", "prob_amago")


## Mientras ronda, regatea: amaga a un lado y sale por el otro.
func _proceso_tipo(delta: float, _dist: float) -> bool:
	if estado != "rondar":
		return false
	_regate -= delta
	if _regate <= 0.0:
		_regate = randf_range(0.5, 1.1)
		var lado := global_basis.x * (1.0 if randf() < 0.5 else -1.0)
		velocity.x += lado.x * 4.0
		velocity.z += lado.z * 4.0
		cuerpo.aplastar(-1.0)
	return false
