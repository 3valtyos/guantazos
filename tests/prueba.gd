class_name Prueba
extends RefCounted
## Base de las pruebas.

var arbol: SceneTree
var fallos_locales := 0


func comprobar(cond: bool, mensaje: String) -> void:
	if not cond:
		fallos_locales += 1
		print("      ✗ ", mensaje)


func casi(a: float, b: float, mensaje: String, tol: float = 0.01) -> void:
	comprobar(absf(a - b) <= tol, "%s (esperado %s, obtenido %s)" % [mensaje, b, a])
