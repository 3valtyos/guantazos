class_name Caramelo
extends Area3D
## Caramelo en el suelo ([DOC] Jubilados): los que sueltan Doña Paca y la
## Lluvia de caramelos. No hacen daño al jugador; al recogerlos curan un 2 %
## de la vida, hasta un 10 % por pelea. Son de la pelea: se van con ella.

var pelea: Pelea
var _modelo: MeshInstance3D
var _t := 0.0
var _vida := 0.0
var _iman := 0.0
var _cayendo := true


## Sale de "desde" y cae en "hasta" (en el suelo).
static func soltar(p: Pelea, desde: Vector3, hasta: Vector3) -> Caramelo:
	var c := Caramelo.new()
	c.pelea = p
	p.add_child(c)
	var off := hasta - p.centro
	off.y = 0
	if off.length() > p.radio - 0.6:
		hasta = p.centro + off.normalized() * (p.radio - 0.6)
	c.global_position = Vector3(hasta.x, p.centro.y, hasta.z)
	c._caer_desde(desde)
	return c


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var f := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.6
	f.shape = s
	f.position.y = 0.5
	add_child(f)
	_modelo = Materiales.malla_con(ModelosObjetos.jubilados("caramelo_%d" % (randi() % 4)), Materiales.personaje())
	_modelo.scale = Vector3.ONE * 1.6
	add_child(_modelo)
	body_entered.connect(_al_entrar)
	_vida = Numeros.f("caramelos", "segundos_en_el_suelo")


func _caer_desde(desde: Vector3) -> void:
	var fin := Vector3(0, 0.15, 0)
	_modelo.global_position = desde
	var tw := create_tween()
	var ini := _modelo.position
	tw.tween_method(func(t: float) -> void:
		var p := ini.lerp(fin, t)
		p.y += sin(t * PI) * 1.2
		_modelo.position = p
		_modelo.rotation = Vector3(t * 9.0, t * 6.0, 0)
		, 0.0, 1.0, randf_range(0.45, 0.7))
	tw.tween_callback(func() -> void: _cayendo = false)


func _process(delta: float) -> void:
	_t += delta
	if not _cayendo:
		_modelo.position.y = 0.15 + absf(sin(_t * 3.0)) * 0.05
		_modelo.rotation.y = _t * 2.0
		_iman = Efectos.atraer(self, _iman, delta)
		if _iman < 0.0:
			var j := get_tree().get_first_node_in_group("jugador")
			if j:
				_al_entrar(j)
			return
	_vida -= delta
	if _vida <= 0.0:
		queue_free()


func _al_entrar(cuerpo: Node) -> void:
	if _cayendo or not cuerpo is Jugador or is_queued_for_deletion():
		return
	var j := cuerpo as Jugador
	var maximo := Numeros.f("caramelos", "maximo_por_pelea")
	var cura := minf(Numeros.f("caramelos", "cura"), maximo - pelea.curado_caramelos) if pelea else 0.0
	if cura > 0.0 and j.r.vida < j.r.vida_max:
		pelea.curado_caramelos += cura
		j.r.curar(cura)
		if pelea.hud:
			pelea.hud.mostrar_mensaje(tr("CARAMELO_CURA") % int(round(cura * 100.0)), 1.0)
	Sonido.efecto("recoger", -4.0, 1.3)
	Efectos.caramelos(get_parent(), global_position + Vector3(0, 0.3, 0), 6)
	queue_free()
