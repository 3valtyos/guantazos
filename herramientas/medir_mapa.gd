extends SceneTree
## Mide cuánto cuesta levantar cada barrio: tiempo, vértices y colisiones.
## Uso: godot --headless --path . -s res://herramientas/medir_mapa.gd

func _initialize() -> void:
	await process_frame
	var medidor: GDScript = load("res://herramientas/medir_mapa_cuerpo.gd")
	medidor.medir(root)
	quit()
