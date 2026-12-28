class_name Tecnicas
extends RefCounted
## Técnicas: se lanzan en cámara lenta con trazos del ratón.
## Datos en datos/tecnicas.cfg (forma del trazo y nombre).
## Los números de cada una están en config/numeros.cfg, sección
## [tecnica_<id>] (si no la tiene, los de [tecnicas]).

static var _cfg: ConfigFile


static func _datos() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load("res://datos/tecnicas.cfg")
	return _cfg


static func forma(id: String) -> String:
	return _datos().get_value(id, "trazo", "")


## ¿Este trazo lanza esta técnica? ("lado" vale a izquierda o derecha)
static func coincide(id: String, trazo_hecho: String) -> bool:
	var f := forma(id)
	if f == "lado":
		return trazo_hecho in ["izquierda", "derecha"]
	return f == trazo_hecho


static func animacion(id: String) -> String:
	return _datos().get_value(id, "animacion", "gancho")


## Número de una técnica: [tecnica_<id>] o, si no está, [tecnicas].
static func numero(id: String, clave: String) -> float:
	if Numeros.tiene("tecnica_" + id, clave):
		return Numeros.f("tecnica_" + id, clave)
	return Numeros.f("tecnicas", clave)


static func efecto(id: String) -> String:
	return _datos().get_value(id, "efecto", "")


static func clave_nombre(id: String) -> String:
	return _datos().get_value(id, "nombre", id)


static func lista() -> PackedStringArray:
	return _datos().get_sections()
