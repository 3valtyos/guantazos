class_name EnemigoCalvo
extends Enemigo
## El calvo de la silla, maestro de Superhéroes ([DOC] capítulo 8
## provisional): un hombre calvo en silla de ruedas (diseño propio y sin
## nombre). Rueda en vez de andar y pega desde la silla. Su técnica es el Puño
## al suelo: se inclina, golpea el suelo y salen piedras hacia el jugador por
## el suelo (se esquivan apartándose a un lado). La enseña si pierde.
## Números en [calvo] y [tecnica_puno_al_suelo].

const SENTADO := {
	"cadera_pos": Vector3(0, -0.3, 0.06), "pierna_d": Vector3(88, 0, 4), "rodilla_d": Vector3(-88, 0, 0),
	"pierna_i": Vector3(88, 0, -4), "rodilla_i": Vector3(-88, 0, 0),
}

var silla: MeshInstance3D
var lanzadas_piedras := 0  ## estadísticas (pruebas)


## La silla de ruedas, para él y para la figura que espera en el barrio.
static func poner_silla(c: Cuerpo) -> MeshInstance3D:
	var m := Materiales.malla_con(ModelosObjetos.superheroes("silla_ruedas"), c.mat)
	c.add_child(m)
	c.pose_fija = SENTADO
	return m


static func pose_silla() -> Dictionary:
	return Poses.mezclar(Poses.mezclar(Poses.reposo(), SENTADO), {"torso": Vector3(-4, 0, 0), "cabeza": Vector3(-4, 0, 0),
		"hombro_d": Vector3(10, 0, 14), "codo_d": Vector3(30, 0, 0), "hombro_i": Vector3(10, 0, -14), "codo_i": Vector3(30, 0, 0)})


func _al_crear() -> void:
	silla = poner_silla(cuerpo)


func _physics_process(delta: float) -> void:
	super(delta)
	# Rueda: las piernas no andan.
	cuerpo.velocidad_andar = 0.0


func empezar_ataque() -> void:
	if randf() < Numeros.f("calvo", "prob_piedras"):
		combo_restante = 0
		_preparar_golpe(["derecha", "izquierda"].pick_random(), "piedras", 1.2)
		if ataque:
			ataque.dano *= Numeros.f("calvo", "dano_piedras")
			# Las piedras tardan en llegar por el suelo.
			var dist := global_position.distance_to(jugador.global_position)
			ataque.t_impacto += maxf(dist - 1.0, 0.0) / Numeros.f("tecnica_puno_al_suelo", "velocidad")
		return
	super()


func _alcance() -> float:
	return super() + 0.3


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "piedras":
		return super(lado, especial)
	# Se echa hacia delante con el puño derecho en alto.
	return {"torso": Vector3(-10, 0, 0), "hombro_d": Vector3(160, 0, 20), "codo_d": Vector3(40, 0, 0), "cabeza": Vector3(-10, 0, 0)}


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "piedras":
		return super(lado, especial)
	# Puñetazo al suelo, a un lado de la silla.
	return {"torso": Vector3(40, 0, -10), "hombro_d": Vector3(60, 0, 30), "codo_d": Vector3(0, 0, 0), "cabeza": Vector3(20, 0, 0)}


func _lanzar_golpe() -> void:
	super()
	if ataque and ataque.especial == "piedras":
		lanzadas_piedras += 1
		Sonido.efecto("piedras", 0.0)
		jugador.camara.temblor(0.25)
		var hacia := ataque.pos_jugador_inicio - global_position
		hacia.y = 0
		Piedras.soltar(get_parent(), global_position + hacia.normalized() * 0.8, hacia.normalized(), hacia.length() + 1.0,
			Numeros.f("tecnica_puno_al_suelo", "velocidad"), Numeros.f("tecnica_puno_al_suelo", "ancho") * 0.6)


func golpe_acierta(a: Ataque) -> bool:
	if a.especial != "piedras":
		return super(a)
	if a.resuelto == "esquivado":
		return false
	if a.resuelto == "fallado":
		return true
	# Por el suelo y en línea: se esquiva apartándose a un lado (o con la tecla).
	var mov := jugador.global_position - a.pos_jugador_inicio
	mov.y = 0
	return mov.length() < Numeros.f("esquiva", "distancia_para_esquivar_andando") and global_position.distance_to(jugador.global_position) < Numeros.f("tecnica_puno_al_suelo", "alcance") + 1.0


func morir(dir: Vector3, tipo_golpe: String) -> void:
	# Vencido: se queda en la silla (no se cae de ella).
	super(dir * 0.0, tipo_golpe)
