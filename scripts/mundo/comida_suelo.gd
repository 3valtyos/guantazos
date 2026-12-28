class_name ComidaSuelo
extends Area3D
## Comida en el suelo: la que se cae al recibir un golpe comiendo, o la
## que aparece al lado al despertar tras perder. Se recoge al pasar por
## encima. La de recuperación se come en el acto y cura hasta 50.

var tipo := "mala"
var _t := 0.0
var _modelo: MeshInstance3D
var _vida := 0.0
var _iman := 0.0


static func soltar(padre: Node, pos: Vector3, t: String) -> ComidaSuelo:
	var c := ComidaSuelo.new()
	c.tipo = t
	padre.add_child(c)
	c.global_position = Vector3(pos.x, 0.0, pos.z)
	return c


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var f := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.7
	f.shape = s
	f.position.y = 0.5
	add_child(f)
	_modelo = Materiales.malla_con(ModelosObjetos.comida(tipo), Materiales.personaje())
	add_child(_modelo)
	body_entered.connect(_al_entrar)
	scale = Vector3.ONE * 0.01
	create_tween().tween_property(self, "scale", Vector3.ONE * 1.6, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if tipo != "recuperacion":
		_vida = Numeros.f("comida", "segundos_en_el_suelo")


func _process(delta: float) -> void:
	_t += delta
	_modelo.position.y = 0.25 + sin(_t * 3.0) * 0.06
	_modelo.rotation.y = _t * 1.5
	# Imán (si cabe en el inventario o es la de recuperación).
	if _t > 0.4 and (tipo == "recuperacion" or (Partida.d.comida as Array).size() < Numeros.i("comida", "limite_inventario")):
		_iman = Efectos.atraer(self, _iman, delta)
		if _iman < 0.0:
			var j := get_tree().get_first_node_in_group("jugador")
			if j:
				_al_entrar(j)
			return
	if _vida > 0.0:
		_vida -= delta
		if _vida <= 0.0:
			queue_free()


func _al_entrar(cuerpo: Node) -> void:
	if not cuerpo is Jugador or is_queued_for_deletion():
		return
	var j := cuerpo as Jugador
	if tipo == "recuperacion":
		j.r.curar_hasta(Numeros.f("derrota", "comida_al_lado_cura_hasta"))
		Sonido.efecto("tragar", -2.0)
		Efectos.migas(get_parent(), global_position + Vector3(0, 0.5, 0))
		queue_free()
		return
	if Partida.anadir_comida(tipo):
		Sonido.efecto("recoger", -4.0)
		queue_free()
