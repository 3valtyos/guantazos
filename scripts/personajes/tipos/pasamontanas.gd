class_name EnemigoPasamontanas
extends Enemigo
## El del pasamontañas ([DOC] Superhéroes, diseño propio): traje gris y
## pasamontañas negro con una rendija para los ojos. Su ataque es la sorpresa:
## desaparece en una nube de humo y sale de golpe a un lado del jugador, ya
## pegando. Siempre sale dentro de lo que se ve (nunca por la espalda) y avisa
## como un golpe normal, algo más corto. Números en [pasamontanas].

var sorpresas := 0  ## estadísticas (pruebas)
var _sitio := Vector3.ZERO


func se_puede_golpear() -> bool:
	return super() and estado != "escondido"


func _acercarse(delta: float, dist: float) -> void:
	if tiene_turno and estado == "acercarse" and dist > 1.6 and randf() < Numeros.f("pasamontanas", "prob_sorpresa") * delta * 4.0:
		_esconderse()
		return
	super(delta, dist)


func _esconderse() -> void:
	combo_restante = 0
	cambiar("escondido")
	sorpresas += 1
	Efectos.polvo(get_parent(), global_position + Vector3(0, 0.6, 0), 26)
	Sonido.efecto("zas", -4.0, 0.6)
	cuerpo.visible = false
	velocity = Vector3.ZERO


## Dónde sale: a un lado del jugador, dentro de lo que ve.
func _donde_salir() -> Vector3:
	var adelante := -jugador.global_basis.z
	adelante.y = 0
	adelante = adelante.normalized()
	var ang := deg_to_rad(Numeros.f("pasamontanas", "angulo_aparecer")) * (1.0 if randf() < 0.5 else -1.0)
	var dir := adelante.rotated(Vector3.UP, ang)
	var p := jugador.global_position + dir * Numeros.f("pasamontanas", "distancia_aparecer")
	if pelea:
		var off := p - pelea.centro
		off.y = 0
		if off.length() > pelea.radio - 0.8:
			p = pelea.centro + off.normalized() * (pelea.radio - 0.8)
	p.y = global_position.y
	return p


func _proceso_tipo(delta: float, _dist: float) -> bool:
	if estado != "escondido":
		return false
	_frenar(delta)
	if t_estado >= Numeros.f("pasamontanas", "segundos_escondido"):
		global_position = _donde_salir()
		var mira := Vector3(jugador.global_position.x, global_position.y, jugador.global_position.z)
		if mira.distance_to(global_position) > 0.1:
			look_at(mira, Vector3.UP)
		cuerpo.visible = true
		cuerpo.aplastar(-3.0)
		Efectos.polvo(get_parent(), global_position + Vector3(0, 0.6, 0), 20)
		cambiar("rondar")
		_preparar_golpe(["derecha", "izquierda", "alto"].pick_random(), "sorpresa", Numeros.f("pasamontanas", "factor_aviso_sorpresa"))
	return true


func cancelar_ataque() -> void:
	super()
	if estado == "escondido":
		cuerpo.visible = true


func morir(dir: Vector3, tipo_golpe: String) -> void:
	cuerpo.visible = true
	super(dir, tipo_golpe)
