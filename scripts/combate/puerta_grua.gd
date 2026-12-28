class_name PuertaGrua
extends StaticBody3D
## La puerta de la base de la grúa del capataz ([DOC] Obras, fase 1): el
## jugador la golpea hasta romperla (vida 200). Se golpea como un enemigo
## más (grupo "objetivo_pelea"), pero no pega ni se mueve.

signal rota

var vida := 200.0
var vida_max := 200.0
var radio_golpe := 0.9
var malla: MeshInstance3D
var _temblor := 0.0
var _rota := false
var _rot_base := Vector3.ZERO


func montar(pos: Vector3, normal: Vector3) -> void:
	vida_max = Numeros.f("grua", "vida_puerta")
	vida = vida_max
	add_to_group("golpeable")
	add_to_group("objetivo_pelea")
	collision_layer = 1
	global_position = pos
	rotation.y = atan2(-normal.x, -normal.z)  # el frente del modelo (-Z) mira hacia fuera
	_rot_base = rotation
	malla = MeshInstance3D.new()
	malla.mesh = ModelosObjetos.puerta_grua()
	malla.material_override = Materiales.escenario()
	add_child(malla)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.9, 2.4, 0.3)
	f.shape = b
	f.position = Vector3(0, 1.2, 0)
	add_child(f)


func se_puede_golpear() -> bool:
	return not _rota


func recibir_golpe(cantidad: float, desde: Node3D, _tipo: String = "normal") -> bool:
	if _rota:
		return false
	vida -= cantidad
	_temblor = 1.0
	Sonido.efecto("golpe_objeto", 0.0, randf_range(0.8, 1.0))
	var punto := global_position + Vector3(0, 1.4, 0) - global_basis.z * 0.2
	Efectos.impacto(get_parent(), punto, -global_basis.z, true)
	# Se va abollando y torciendo hacia dentro.
	var dano := 1.0 - vida / vida_max
	rotation = _rot_base + Vector3(-0.12 * dano, 0, 0.05 * dano * (1.0 if randf() < 0.5 else -1.0))
	if vida <= 0.0:
		romper(desde)
	return true


func romper(desde: Node3D = null) -> void:
	if _rota:
		return
	_rota = true
	vida = 0.0
	for c in get_children():
		if c is CollisionShape3D:
			c.disabled = true
	var dir := -global_basis.z
	if desde:
		dir = (global_position - desde.global_position)
		dir.y = 0
		dir = -dir.normalized() * 0.3 - global_basis.z
	Efectos.lanzar_objeto(get_parent(), malla.mesh, global_position + Vector3(0, 0.3, 0), dir.normalized() * 4.0 + Vector3(0, 5, 0), 1.4)
	Efectos.polvo(get_parent(), global_position + Vector3(0, 1.0, 0), 30)
	Sonido.efecto("romper", 4.0, 0.7)
	Sonido.efecto("puerta", 0.0, 0.6)
	malla.visible = false
	rota.emit()


func _process(delta: float) -> void:
	if _temblor > 0.0 and malla:
		_temblor = maxf(_temblor - delta * 5.0, 0.0)
		malla.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.04 * _temblor
