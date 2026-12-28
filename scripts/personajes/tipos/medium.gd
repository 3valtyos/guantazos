class_name EnemigoMedium
extends EnemigoCamarero
## La Médium, maestra de Fantasma ([DOC] capítulo 10 provisional; diseño
## propio y sin nombre): pelea sin levantarse de su mesa camilla. La mesa, la
## silla y ella flotan y se mueven juntas (excepción cómica del barrio, sin
## brillos). Lanza velas desde lejos (se esquivan como los vasos) y de cerca
## pega con la mesa. Si pierde enseña la Posesión.
## Números en [medium] y [tecnica_posesion].

const SENTADA := {
	"cadera_pos": Vector3(0, -0.3, 0.06), "pierna_d": Vector3(88, 0, 4), "rodilla_d": Vector3(-88, 0, 0),
	"pierna_i": Vector3(88, 0, -4), "rodilla_i": Vector3(-88, 0, 0),
}
const MESA_POS := Vector3(0, 0, -0.82)

var mesa: MeshInstance3D
var silla: MeshInstance3D
var velas_lanzadas := 0  ## estadísticas (pruebas)
var mesazos := 0
var _velas := false
var _reloj := 0.0


## La silla y la mesa camilla, para ella y para la figura que espera en el barrio.
static func poner_mesa(c: Cuerpo) -> Array[MeshInstance3D]:
	var s := Materiales.malla_con(ModelosObjetos.fantasma("silla_enea"), c.mat)
	c.add_child(s)
	var m := Materiales.malla_con(ModelosObjetos.fantasma("mesa_camilla"), c.mat)
	m.position = MESA_POS
	c.add_child(m)
	c.pose_fija = SENTADA
	return [s, m]


## Sentada con las manos sobre la mesa.
static func pose_mesa() -> Dictionary:
	return Poses.mezclar(Poses.mezclar(Poses.reposo(), SENTADA), {"torso": Vector3(-8, 0, 0), "cabeza": Vector3(-6, 0, 0),
		"hombro_d": Vector3(52, 0, 8), "codo_d": Vector3(40, 0, 0), "hombro_i": Vector3(52, 0, -8), "codo_i": Vector3(40, 0, 0)})


func _al_crear() -> void:
	usa_bandeja = false
	seccion_lanzar = "medium"
	var piezas := poner_mesa(cuerpo)
	silla = piezas[0]
	mesa = piezas[1]
	# La mesa choca: el jugador no se mete dentro de las faldas.
	var f := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.56
	cil.height = 1.0
	f.shape = cil
	f.position = MESA_POS + Vector3(0, 0.5 + Numeros.f("medium", "altura_flotar"), 0)
	add_child(f)


func _pose_guardia() -> Dictionary:
	return pose_mesa()


func _physics_process(delta: float) -> void:
	super(delta)
	cuerpo.velocidad_andar = 0.0  # no anda: flota con su mesa
	_reloj += delta
	if estado != "ko":
		cuerpo.position.y = Numeros.f("medium", "altura_flotar") + sin(_reloj * 2.2) * 0.06
	else:
		cuerpo.position.y = lerpf(cuerpo.position.y, 0.0, 1.0 - exp(-8.0 * delta))


func _acercarse(delta: float, dist: float) -> void:
	if not tiene_turno:
		cambiar("rondar")
		return
	if t_estado <= delta:
		_velas = randf() < Numeros.f("medium", "prob_velas")
	if _velas and not detras_del_jugador():
		super(delta, dist)
	else:
		_acercarse_cuerpo(delta, dist)


func _alcance() -> float:
	return super() + Numeros.f("medium", "alcance_extra_mesa")


func _lado_lanzar() -> String:
	return "alto" if randf() < 0.5 else "derecha"


func _malla_proyectil() -> Mesh:
	return ModelosObjetos.fantasma("vela")


func _al_llegar_proyectil(v: Node3D) -> void:
	Sonido.efecto("caida", -10.0, 1.6)
	Efectos.polvo(v.get_parent(), v.global_position, 4)


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial == "vaso":
		# Coge una vela de la mesa con la derecha y la levanta.
		return Poses.mezclar(pose_mesa(), {"torso": Vector3(6, -16, 0), "hombro_d": Vector3(150, 0, 20), "codo_d": Vector3(70, 0, 0), "cabeza": Vector3(-6, 16, 0)})
	# Mesazo: se echa atrás y levanta la mesa con las dos manos.
	return Poses.mezclar(pose_mesa(), {"torso": Vector3(14, 0, 0), "cabeza": Vector3(8, 0, 0),
		"hombro_d": Vector3(110, 0, 10), "codo_d": Vector3(30, 0, 0), "hombro_i": Vector3(110, 0, -10), "codo_i": Vector3(30, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial == "vaso":
		return Poses.mezclar(Poses.mezclar(Poses.lanzar(), SENTADA), {"torso": Vector3(-10, 14, 0)})
	return Poses.mezclar(pose_mesa(), {"torso": Vector3(-24, 0, 0), "cabeza": Vector3(-10, 0, 0),
		"hombro_d": Vector3(70, 0, 8), "codo_d": Vector3(4, 0, 0), "hombro_i": Vector3(70, 0, -8), "codo_i": Vector3(4, 0, 0)})


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	super(lado, especial, factor_aviso, amago)
	if ataque and especial != "vaso" and mesa:
		# La mesa sube y se inclina hacia ella: aviso bien visible.
		var tw := mesa.create_tween().set_parallel()
		tw.tween_property(mesa, "position", MESA_POS + Vector3(0, 0.45, 0.25), _aviso_actual * 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mesa, "rotation_degrees", Vector3(28, 0, 0), _aviso_actual * 0.8)


func _lanzar_golpe() -> void:
	super()
	if ataque and ataque.especial == "vaso":
		velas_lanzadas += 1
		Sonido.efecto("zas", -6.0, 1.2)
	elif ataque and mesa:
		# ¡Mesazo! La mesa sale hacia delante y vuelve a su sitio.
		mesazos += 1
		Sonido.efecto("chirrido", -8.0, 1.4)
		var tw := mesa.create_tween()
		tw.tween_property(mesa, "position", MESA_POS + Vector3(0, 0.15, -0.75), 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(mesa, "rotation_degrees", Vector3(-30, 0, 0), 0.08)
		tw.tween_interval(0.15)
		tw.tween_property(mesa, "position", MESA_POS, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(mesa, "rotation_degrees", Vector3.ZERO, 0.3)


func cancelar_ataque() -> void:
	super()
	if mesa and is_instance_valid(mesa):
		var tw := mesa.create_tween().set_parallel()
		tw.tween_property(mesa, "position", MESA_POS, 0.25)
		tw.tween_property(mesa, "rotation_degrees", Vector3.ZERO, 0.25)


func _al_morir(_t: String) -> void:
	pass


func morir(dir: Vector3, tipo_golpe: String) -> void:
	# Vencida: se queda sentada en su silla; la mesa cae al suelo.
	super(dir * 0.0, tipo_golpe)
