class_name Comida
extends RefCounted
## Tipos de comida: mala (de la calle), buena (se compra), muy_buena
## (objetos escondidos) y recuperacion (la del suelo al perder).
## Los nombres concretos de cada comida están pendientes (apartado 13):
## de momento se usa un nombre genérico por tipo.

static func cura(tipo: String) -> float:
	match tipo:
		"mala":
			return Numeros.f("comida", "cura_mala")
		"buena":
			return Numeros.f("comida", "cura_buena")
		"muy_buena":
			return Numeros.f("comida", "cura_muy_buena")
	return 0.0


## Elige la comida que mejor cubre la vida que falta sin desperdiciar.
static func elegir(inventario: Array, falta: float, vida_max: float) -> String:
	var orden := ["mala", "buena", "muy_buena"]
	for t in orden:
		if t in inventario and cura(t) * vida_max >= falta:
			return t
	for k in range(orden.size() - 1, -1, -1):
		if orden[k] in inventario:
			return orden[k]
	return inventario[0]


static func clave_nombre(tipo: String) -> String:
	return "COMIDA_" + tipo.to_upper()
