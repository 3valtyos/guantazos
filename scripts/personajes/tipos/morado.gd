class_name EnemigoMorado
extends Enemigo
## El gigante morado, jefe de Superhéroes ([DOC] capítulo 8 provisional):
## muy grande y fuerte, con armadura dorada y un puño dorado. Diseño propio y
## sin nombre (decisión del autor).
## La armadura se rompe por partes (casco, peto y las dos hombreras): solo
## recibe daño donde ya no le queda armadura. Cada golpe en una pieza la va
## rompiendo; al romperse salta y él se vuelve más rápido (se mueve más
## deprisa, descansa menos y avisa algo antes, nunca menos del 80 %).
## Dónde se le da: de frente, a la cara el casco y al cuerpo el peto; de lado
## (más de 35° desde su frente), la hombrera de ese lado. Números en [morado]
## y [armadura].

var piezas := {}  ## nombre -> {"aguante": float, "malla": MeshInstance3D}
var rotas: Array[String] = []
var golpes_parados := 0  ## estadísticas (pruebas)
var ultima_pieza := ""


func _al_crear() -> void:
	radio_golpe = 0.7
	var articulacion := {"casco": "cabeza", "peto": "torso", "hombrera_d": "hombro_d", "hombrera_i": "hombro_i"}
	for p: String in (Numeros.n("armadura", "piezas") as Array):
		var mi := Materiales.malla_con(ModelosObjetos.superheroes(p), cuerpo.mat)
		(cuerpo.j[articulacion.get(p, "torso")] as Node3D).add_child(mi)
		piezas[p] = {"aguante": Numeros.f("armadura", "aguante_pieza"), "malla": mi}


func piezas_sanas() -> int:
	return piezas.size() - rotas.size()


func piezas_total() -> int:
	return piezas.size()


## Qué pieza tapa el golpe que viene de "desde" ("" si no la tapa ninguna).
func pieza_golpeada(desde: Node3D) -> String:
	var hacia := desde.global_position - global_position
	hacia.y = 0
	var frente := -global_basis.z
	frente.y = 0
	var ang := rad_to_deg(frente.normalized().angle_to(hacia.normalized())) if hacia.length() > 0.01 else 0.0
	if ang > Numeros.f("armadura", "angulo_hombrera"):
		# De lado: la hombrera de ese lado (su derecha es +X).
		return "hombrera_d" if hacia.dot(global_basis.x) > 0.0 else "hombrera_i"
	var zona := str(desde.get("zona_golpe")) if desde.get("zona_golpe") != null else "cara"
	return "casco" if zona == "cara" else "peto"


func recibir_golpe(cantidad: float, desde: Node3D, tipo_golpe: String = "normal") -> bool:
	if not se_puede_golpear() or desde == null:
		return super(cantidad, desde, tipo_golpe)
	var p := pieza_golpeada(desde)
	ultima_pieza = p
	if p == "" or not piezas.has(p) or p in rotas:
		return super(cantidad, desde, tipo_golpe)
	# La armadura se lleva el golpe: él no pierde vida.
	golpes_parados += 1
	var pz: Dictionary = piezas[p]
	pz.aguante -= cantidad
	var malla: MeshInstance3D = pz.malla
	Efectos.impacto(get_parent(), malla.global_position, (desde.global_position - malla.global_position).normalized(), true)
	cuerpo.aplastar(1.0)
	if pz.aguante <= 0.0:
		_romper(p)
		return true
	Sonido.efecto("golpe_objeto", -2.0, 1.6)
	if pelea and pelea.hud and golpes_parados % 4 == 1:
		pelea.hud.bocadillos.decir(self, tr("ARMADURA_PARA"), 0.8)
	return false


func _romper(p: String) -> void:
	rotas.append(p)
	var malla: MeshInstance3D = piezas[p].malla
	Efectos.lanzar_objeto(get_parent(), malla.mesh, malla.global_position, Vector3(randf_range(-2, 2), 4.5, randf_range(-2, 2)), cuerpo.scale.x)
	malla.visible = false
	Sonido.efecto("armadura_rota", 0.0)
	Efectos.cristales(get_parent(), malla.global_position)
	cuerpo.aplastar(4.0)
	if pelea:
		pelea.jugador.camara.temblor(0.35)
		if pelea.publico:
			pelea.publico.vitorear(1.5)
		if pelea.hud:
			pelea.hud.mostrar_mensaje(tr("ARMADURA_ROTA"), 1.6)


## Cada pieza rota: más rápido.
func _rapidez() -> float:
	return 1.0 + Numeros.f("armadura", "velocidad_por_pieza") * rotas.size()


func _ir_hacia(punto: Vector3, vel: float, delta: float) -> void:
	super(punto, vel * _rapidez(), delta)


func _duracion_aviso() -> float:
	return super() * maxf(1.0 - Numeros.f("armadura", "aviso_por_pieza") * rotas.size(), 0.8)


func _fin_ataque() -> void:
	super()
	descanso *= maxf(1.0 - Numeros.f("armadura", "descanso_por_pieza") * rotas.size(), 0.3)


func _al_acertar(_a: Ataque) -> void:
	Sonido.efecto("golpe_fuerte", -1.0, 0.75)
	jugador.camara.temblor(0.3)


## Para las pruebas: rompe la siguiente pieza al momento.
func provocar(cosa: String) -> void:
	if cosa == "armadura":
		for p: String in piezas:
			if not p in rotas:
				_romper(p)
				return
