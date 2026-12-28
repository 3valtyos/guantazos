extends SceneTree
## Ejecuta todas las pruebas: godot --headless --path . -s res://tests/ejecutar.gd
## Cada archivo tests/test_*.gd tiene funciones test_*(). Usan comprobar().

var fallos := 0
var pasadas := 0


func _initialize() -> void:
	await process_frame
	var dir := DirAccess.open("res://tests")
	var archivos: Array[String] = []
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			archivos.append(f)
	archivos.sort()
	for f in archivos:
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			fallos += 1
			print("  FALLO ", f, " no se puede cargar")
			continue
		var obj: Object = script.new()
		obj.set("arbol", self)
		for m in obj.get_method_list():
			var nombre: String = m.name
			if not nombre.begins_with("test_"):
				continue
			obj.set("fallos_locales", 0)
			var r: Variant = obj.call(nombre)
			if r is Object and r.get_class() == "GDScriptFunctionState":
				await r.completed
			if obj.has_method("_esperar"):
				pass
			var fl: int = obj.get("fallos_locales")
			if fl == 0:
				pasadas += 1
				print("  OK   ", f, " · ", nombre)
			else:
				fallos += 1
				print("  FALLO ", f, " · ", nombre)
		if obj is Node:
			obj.free()
	print("\n%d pruebas correctas, %d fallidas" % [pasadas, fallos])
	quit(1 if fallos > 0 else 0)
