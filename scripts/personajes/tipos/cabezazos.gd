class_name EnemigoCabezazos
extends EnemigoCasco
## El Cabezazos ([DOC] Futbolero): delantero que embiste dando cabezazos.
## Es la embestida del Casco con sus propios números ([cabezazos] en
## numeros.cfg): coge carrerilla y se esquiva apartándose a un lado (A o D).


## No lleva casco: lo que cae de arriba le hace daño como a cualquiera.
func _aguanta_objetos() -> bool:
	return false


## Sus golpes normales también son cabezazos cortos.
func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial == "embestida":
		return super(lado, especial)
	var s := 1.0 if lado == "derecha" else -1.0
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(-38, 12 * s, 0), "cabeza": Vector3(-24, 0, 0), "cadera_pos": Vector3(0, -0.06, -0.22)})
