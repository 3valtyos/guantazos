class_name EnemigoCasco
extends Enemigo
## El del Casco ([DOC] Obras): embiste con la cabeza. Coge carrerilla desde
## lejos y carga en línea recta hacia donde estaba el jugador: se esquiva
## apartándose a un lado (A o D). Es el único al que no le hacen daño los
## objetos que caen.


## Números de la embestida: los de su tipo si los tiene (El Cabezazos), o los
## del Casco.
func _n(clave: String) -> float:
	return Numeros.f(tipo if Numeros.tiene(tipo, clave) else "casco", clave)


func _acercarse(delta: float, dist: float) -> void:
	if tiene_turno and not detras_del_jugador() and dist > _n("distancia_minima_embestida") \
			and dist < _n("distancia_maxima_embestida") and randf() < _n("prob_embestida"):
		_embestir(dist)
		return
	super(delta, dist)


func _embestir(dist: float) -> void:
	combo_restante = 0
	_preparar_golpe(["derecha", "izquierda"].pick_random(), "embestida", _n("factor_aviso_embestida"))
	if ataque:
		ataque.t_impacto += maxf(dist - 1.0, 0.0) / _n("velocidad_embestida")


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "embestida":
		return super(lado, especial)
	var p := Poses.embestida(true)
	p["torso"] = (p["torso"] as Vector3) + Vector3(0, 0, 12 if lado == "derecha" else -12)
	return p


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "embestida":
		return super(lado, especial)
	return Poses.embestida(false)


## Durante la carga corre en línea recta hacia donde estaba el jugador.
func _proceso_tipo(delta: float, _dist: float) -> bool:
	if estado != "golpe" or ataque == null or ataque.especial != "embestida":
		return false
	var hacia := ataque.pos_jugador_inicio - global_position
	hacia.y = 0
	if hacia.length() > 0.9:
		var v := hacia.normalized() * _n("velocidad_embestida")
		velocity.x = v.x
		velocity.z = v.z
		cuerpo.velocidad_andar = 6.0
	else:
		_frenar(delta)
	if pelea.reloj >= ataque.t_impacto:
		_resolver(ataque)
	return true


func _al_fallar(a: Ataque) -> void:
	super(a)
	if a.especial == "embestida":
		# Se pasa de largo y se tambalea.
		velocity += -global_basis.z * 3.0
		cuerpo.aplastar(2.0)
		Efectos.polvo(get_parent(), global_position, 10)


func _al_acertar(a: Ataque) -> void:
	if a.especial == "embestida":
		Sonido.efecto("golpe_fuerte", -2.0, 0.8)
		jugador.camara.temblor(0.35)


func recibir_golpe(cantidad: float, desde: Node3D, tipo_golpe: String = "normal") -> bool:
	if tipo_golpe == "objeto" and _aguanta_objetos():
		# El casco aguanta lo que cae de arriba: suena a lata y nada más.
		Sonido.efecto("golpe_objeto", 0.0, 1.4)
		cuerpo.aplastar(3.0)
		Efectos.polvo(get_parent(), cuerpo.pos_cabeza() + Vector3(0, 0.3, 0), 8)
		return false
	return super(cantidad, desde, tipo_golpe)


func _aguanta_objetos() -> bool:
	return true
