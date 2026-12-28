class_name Piedras
extends Node3D
## Reguero de piedras que saltan del suelo y avanzan en línea recta: el Puño
## al suelo (la técnica del maestro de Superhéroes, y la del jugador cuando la
## aprende). Solo se ve y suena: el daño lo pone quien lo lanza.

var _desde := Vector3.ZERO
var _dir := Vector3.FORWARD
var _largo := 6.0
var _vel := 14.0
var _ancho := 1.5
var _frente := 0.0
var _ultima := 0.0


static func soltar(padre: Node, desde: Vector3, dir: Vector3, largo: float, velocidad: float, ancho: float) -> Piedras:
	var p := Piedras.new()
	padre.add_child(p)
	p._desde = Vector3(desde.x, desde.y, desde.z)
	var d := dir
	d.y = 0
	p._dir = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
	p._largo = largo
	p._vel = velocidad
	p._ancho = ancho
	Efectos.polvo(padre, desde + Vector3(0, 0.1, 0), 18)
	return p


func _process(delta: float) -> void:
	if _frente >= _largo:
		return
	_frente = minf(_frente + _vel * delta, _largo)
	var perp := Vector3(-_dir.z, 0, _dir.x)
	while _ultima + 0.35 <= _frente:
		_ultima += 0.35
		var cuantas := 2 if _ancho > 1.2 else 1
		for k in cuantas:
			var q := _desde + _dir * _ultima + perp * randf_range(-_ancho * 0.5, _ancho * 0.5)
			_piedra(q)
	if _frente >= _largo:
		get_tree().create_timer(1.2, false).timeout.connect(queue_free)


func _piedra(q: Vector3) -> void:
	var m := Materiales.malla_con(ModelosObjetos.superheroes("piedra"), Materiales.escenario())
	add_child(m)
	m.global_position = q + Vector3(0, -0.3, 0)
	m.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	var s := randf_range(0.8, 1.6)
	m.scale = Vector3.ONE * s
	var tw := m.create_tween()
	tw.tween_property(m, "global_position:y", q.y + randf_range(0.2, 0.55), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(m, "global_position:y", q.y - 0.4, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(m.queue_free)
	if randf() < 0.4:
		Efectos.polvo(self, q + Vector3(0, 0.05, 0), 4)
