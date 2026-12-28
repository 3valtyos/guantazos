class_name EnemigoMuneco
extends Enemigo
## Muñeco de lana de Doña Puntada ([DOC] capítulo 5 provisional): copia en lana
## a un matón de un barrio anterior (reutiliza su modelo) y pelea a puñetazos
## en lugar de ella. Cae con pocos golpes y se deshace en un ovillo. No cuenta
## en el contador, no da botín y no lleva dentadura.

var copia := "tambaleante"


func _aspecto() -> Dictionary:
	return Aspectos.en_lana(Aspectos.de(copia), hash(copia) + get_instance_id())


func _al_crear() -> void:
	# Acaba de salir de las agujas: crece de golpe.
	cuerpo.scale = Vector3.ONE * 0.2
	create_tween().tween_property(cuerpo, "scale", Vector3.ONE * float(Aspectos.de(copia).get("escala", 1.0)) * 0.92, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _al_morir(_t: String) -> void:
	# Se deshace: el cuerpo se encoge y queda un ovillo rodando.
	Efectos.lana(get_parent(), cuerpo.pos_cabeza() - Vector3(0, 0.5, 0), 22)
	var tw := create_tween()
	tw.tween_property(cuerpo, "scale", Vector3.ONE * 0.05, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: cuerpo.visible = false)
	var ov: String = ["ovillo", "ovillo_azul", "ovillo_amarillo"][absi(get_instance_id()) % 3]
	Efectos.lanzar_objeto(get_parent(), ModelosObjetos.jubilados(ov), global_position + Vector3(0, 0.5, 0), Vector3(randf_range(-2, 2), 2.5, randf_range(-2, 2)), 1.6)
