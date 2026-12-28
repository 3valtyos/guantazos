class_name EnemigoMartillo
extends Enemigo
## El del Martillo ([DOC] Obras): intenta clavarle el martillo al jugador.
## Su golpe fuerte es un martillazo de arriba abajo, que se esquiva con S.

var martillo: MeshInstance3D
## Los que heredan (El de las Palas) leen sus números de su sección.
var seccion := "martillo"


func _al_crear() -> void:
	martillo = cuerpo.sostener(ModelosObjetos.herramienta("martillo"), "d", Vector3(0, -0.17, -0.02), Vector3(-90, 0, 0))


func _elegir_lado() -> String:
	if _lado_proximo == "" and randf() < Numeros.f(seccion, "prob_martillazo"):
		return "alto"
	return super()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	return Poses.mazazo(true) if lado == "alto" else super(lado, especial)


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	return Poses.mazazo(false) if lado == "alto" else super(lado, especial)


func _al_acertar(a: Ataque) -> void:
	if a.lado == "alto":
		Sonido.efecto("golpe_objeto", -2.0, 0.7)


func _al_fallar(a: Ataque) -> void:
	super(a)
	if a.lado == "alto" and a.resuelto == "esquivado":
		# El martillo se clava en el suelo: tarda en sacarlo.
		Efectos.polvo(get_parent(), global_position - global_basis.z * 1.0, 12)
		Sonido.efecto("golpe_objeto", -4.0, 0.6)


func _al_morir(_t: String) -> void:
	if martillo:
		Efectos.lanzar_objeto(get_parent(), martillo.mesh, martillo.global_position, Vector3(randf_range(-2, 2), 4, randf_range(-2, 2)))
		martillo.visible = false
