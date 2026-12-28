extends RefCounted
## Guion de prueba del prólogo: espera la escena del gimnasio, anda calle
## abajo y pelea contra el peor con un bot que pega, esquiva y contraataca.


static func aplicar(p: Prologo) -> void:
	var sigue := {"k": 0, "aviso": false, "flechas": 0, "fin": Vector3.ZERO}
	for k in range(30, 6000, 2):
		Captura.acciones[k] = func() -> void:
			if not is_instance_valid(p):
				return
			var j := p.jugador
			if j == null:
				return
			match p.fase:
				"andar":
					# Sigue las flechas del suelo, como haría un jugador.
					if p.flechas and not p.flechas.flechas.is_empty():
						var fl: Array = p.flechas.flechas
						sigue.flechas = fl.size()
						sigue.fin = p.flechas.destino()
						while sigue.k < fl.size() - 1 and Vector2(fl[sigue.k].global_position.x - j.global_position.x, fl[sigue.k].global_position.z - j.global_position.z).length() < 2.0:
							sigue.k += 1
						var obj: Vector3 = fl[sigue.k].global_position if sigue.k < fl.size() - 1 else p.flechas.destino()
						var d := obj - j.global_position
						j.rotation.y = lerp_angle(j.rotation.y, atan2(-d.x, -d.z), 0.25)
					Input.action_press("mover_adelante")
				"pandilla":
					Input.action_release("mover_adelante")
					if not sigue.aviso:
						sigue.aviso = true
						var g: Vector3 = p.sitios.gimnasio
						print("PROLOGO pandilla: flechas=", sigue.flechas, " a ", snappedf(Vector2(j.global_position.x - sigue.fin.x, j.global_position.z - sigue.fin.z).length(), 0.1), " m del final, ", snappedf(Vector2(j.global_position.x - g.x, j.global_position.z - g.z).length(), 0.1), " m del gimnasio")
				"pelea":
					var pe := p.pelea
					if pe == null or pe.fase != "pelea":
						return
					if k % 120 == 0:
						print("PROLOGO t=", k, " consejos=", p._consejos.keys(), " vida_enemigo=", pe.enemigos[0].vida if not pe.enemigos.is_empty() else -1.0)
					var lista := pe.ataques_pendientes()
					if not lista.is_empty():
						Input.action_press("concentrar")
						if Tiempo.lento:
							j._esquivar(lista[0].tecla)
						return
					Input.action_release("concentrar")
					var act := pe.enemigos_activos()
					if act.is_empty():
						return
					var obj: Enemigo = act[0]
					var d: Vector3 = obj.global_position - j.global_position
					j.rotation.y = lerp_angle(j.rotation.y, atan2(-d.x, -d.z), 0.5)
					if d.length() > 1.7:
						j.global_position += d.normalized() * 0.1
					elif j.r.energia > 25 and k % 6 == 0:
						j._punetazo("i" if k % 12 == 0 else "d")
	Captura.acciones[int(Captura.argumento("fin", "5000"))] = func() -> void:
		if not is_instance_valid(p):
			print("FIN PROLOGO: terminado, prologo_hecho=", Partida.d.prologo_hecho, " guantes=", Partida.d.guantes_puestos, " pos=", Partida.d.posicion)
			return
		print("FIN PROLOGO: fase=", p.fase, " consejos=", p._consejos.keys(), " guantes=", Partida.d.guantes_puestos, " prologo_hecho=", Partida.d.prologo_hecho)
