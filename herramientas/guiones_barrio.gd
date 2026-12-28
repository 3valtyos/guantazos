class_name GuionesBarrio
extends RefCounted
## Guiones automáticos para probar el barrio sin jugar a mano.

## Tamaño de la pantalla en las medidas de los controles táctiles (con la
## escala de la interfaz del móvil) y paso a píxeles de la ventana.
static func _pantalla(b: Barrio) -> Vector2:
	return b.get_tree().root.get_visible_rect().size


static func _escala_ventana(b: Barrio) -> float:
	return float(DisplayServer.window_get_size().y) / _pantalla(b).y


static func _a_ventana(b: Barrio, p: Vector2) -> Vector2:
	return p * _escala_ventana(b)


static func aplicar(b: Barrio, nombre: String) -> void:
	match nombre:
		"pisoton":
			# Rico, gigante: en cuanto empieza la pelea fuerza un pisotón y
			# pone al jugador a un lado para ver el pie apoyado.
			var st := {"hecho": -1}
			for k in range(100, 900):
				Captura.acciones[k] = func() -> void:
					var p := b.pelea
					if p == null:
						return
					if p.fase == "presentacion":
						p.empezar_tras_presentacion()
					var j := p.jefe as EnemigoCampeon
					if p.fase != "pelea" or j == null or not j.gigante:
						return
					if st.hecho < 0 and j.estado == "g_espera":
						st.hecho = k
						print("PISOTON en ", k)
						var lado := j.global_transform.basis.x.normalized()
						var frente := j.global_transform.basis.z.normalized()
						b.jugador.global_position = j.global_position + lado * 16.0 + frente * 3.0 + Vector3(0, 0.05, 0)
						b.jugador.mirar_hacia(j.global_position + frente * 3.0)
						b.jugador.cabeza.rotation.x = deg_to_rad(8.0)
						j._preparar_gigante("pisoton")
					if st.hecho > 0:
						b.jugador.cabeza.rotation.x = deg_to_rad(8.0)
						b.jugador.r.vida = 100.0
		"punto":
			_punto(b, true)
		"derrota":
			_punto(b, false)
		"jefe":
			Captura.acciones[30] = func() -> void:
				_ante_jefe(b)
			Captura.acciones[int(Captura.argumento("fin", "700"))] = func() -> void:
				var p := b.pelea
				if p == null:
					print("JEFE: no hay pelea")
					return
				print("JEFE: activos=", p.enemigos_activos().size(), " cola=", p.cola.size(), " reserva=", p.reserva_jefe.size(), " jefe=", p.jefe != null, " fase=", p.fase)
		"jefe_solo", "jefe_cinco":
			# Gana todas las peleas de la calle menos (con jefe_cinco) una de 4-5
			Captura.acciones[20] = func() -> void:
				var bd := Partida.barrio(b.id)
				for info in b.puntos.values():
					if nombre == "jefe_cinco" and info.tipos.size() >= 4 and not bd.has("_dejado"):
						bd["_dejado"] = true
						continue
					info.ganado = true
					bd.peleas_ganadas.append(info.id)
					b._quitar_figuras(info)
				print("QUEDAN antes del jefe: ", Barrios.matones_restantes(b.id).size())
			Captura.acciones[30] = func() -> void:
				_ante_jefe(b)
			_bot(b, 482)
			for k in range(481, 1500, 30):
				Captura.acciones[k] = func() -> void:
					var p := b.pelea
					if p and p.fase == "presentacion":
						print("JEFE: activos=", p.enemigos_activos().size(), " cola=", p.cola.size(), " reserva=", p.reserva_jefe.size(), " jefe=", p.jefe != null)
						p.empezar_tras_presentacion()
			Captura.acciones[int(Captura.argumento("fin", "6000"))] = func() -> void:
				print("FIN JEFE: vencido=", Partida.barrio(b.id).jefe_vencido, " coleccion=", Partida.d.coleccion, " final_visto=", Partida.d.final_visto, " vida=", b.jugador.r.vida)
		"maestro":
			Captura.acciones[30] = func() -> void:
				var n: Vector3 = b.sitios.sala_n
				b.jugador.global_position = b.sitios.puerta_sala + n * 3.0 + Vector3(0, 0.05, 0)
				b.jugador.rotation.y = atan2(n.x, n.z)
				Input.action_press("mover_adelante")
			Captura.acciones[100] = func() -> void: Input.action_release("mover_adelante")
			for k in range(481, 1500, 30):
				Captura.acciones[k] = func() -> void:
					var p := b.pelea
					if p and p.fase == "presentacion":
						print("MAESTRO: activos=", p.enemigos_activos().size(), " jefe=", p.jefe != null)
						p.empezar_tras_presentacion()
			_bot(b, 482)
			for k in range(600, int(Captura.argumento("fin", "6001")), int(Captura.argumento("cada", "400"))):
				Captura.acciones[k] = func() -> void:
					var p := b.pelea
					if p and p.jefe and is_instance_valid(p.jefe):
						print(k, " MAESTRO: vida=", int(p.jefe.vida), "/", int(p.jefe.vida_max), " est=", p.jefe.estado, " vida_j=", int(b.jugador.r.vida), _info_extra(b, p))
			# --poseer=N: en el fotograma N, la Posesión sobre el maestro (Fantasma).
			var f_poseer := int(Captura.argumento("poseer", "0"))
			if f_poseer > 0:
				Captura.acciones[f_poseer] = func() -> void:
					var p := b.pelea
					if p and p.jefe:
						Posesion.poseer(p.jefe, Tecnicas.numero("posesion", "segundos_medium"), true)
						print("POSESION maestro: estado=", p.jefe.estado, " se_puede_golpear=", p.jefe.se_puede_golpear(), " ojos=", p.jefe.cuerpo.aspecto.get("ojos"))
				for dk in [30, 60, 100, 140]:
					Captura.acciones[f_poseer + dk] = func() -> void:
						var p := b.pelea
						if p and p.jefe:
							print("POSESION maestro +", dk, ": estado=", p.jefe.estado, " poseido=", p.jefe.poseido != null, " ataque=", p.jefe.ataque != null, " ojos=", p.jefe.cuerpo.aspecto.get("ojos"))
			Captura.acciones[int(Captura.argumento("fin", "6001"))] = func() -> void:
				print("FIN MAESTRO: vencido=", Partida.barrio(b.id).maestro_vencido, " tecnicas=", Partida.d.tecnicas, " equipadas=", Partida.d.tecnicas_equipadas, " vida=", b.jugador.r.vida)
		"rendimiento":
			# 20 matones contra el jefe: 9 a la vez + público. Mide los fps
			# reales durante la pelea (el bot esquiva y pega).
			Captura.acciones[20] = func() -> void:
				_ante_jefe(b)
			for k in range(481, 1500, 30):
				Captura.acciones[k] = func() -> void:
					var p := b.pelea
					if p and p.fase == "presentacion":
						p.empezar_tras_presentacion()
			_bot(b, 482)
			var muestras: Array[float] = []
			for k in range(900, 2700, 30):
				Captura.acciones[k] = func() -> void:
					muestras.append(Engine.get_frames_per_second())
			Captura.acciones[2701] = func() -> void:
				var p := b.pelea
				var minimo := 1000.0
				var suma := 0.0
				for m in muestras:
					minimo = minf(minimo, m)
					suma += m
				print("RENDIMIENTO: activos=", p.enemigos_activos().size() if p else -1, " publico=", p.publico != null if p else false, " fps_medio=", suma / maxf(muestras.size(), 1), " fps_min=", minimo, " muestras=", muestras.size())
		"clic":
			# Como "punto", pero empieza la pelea con un clic de ratón de verdad
			# (pasa por todo el sistema de entrada, como uno real).
			Captura.acciones[30] = func() -> void:
				_ante_p1(b)
				Input.action_press("mover_adelante")
			Captura.acciones[160] = func() -> void: Input.action_release("mover_adelante")
			for k in range(170, 520, 25):
				Captura.acciones[k] = func() -> void: print(k, " fase=", b.pelea.fase if b.pelea else "-")
			Captura.acciones[520] = func() -> void:
				print("ANTES DEL CLIC: fase=", b.pelea.fase if b.pelea else "sin pelea")
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = true
				ev.position = Vector2(640, 360)
				Input.parse_input_event(ev)
			Captura.acciones[522] = func() -> void:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = false
				ev.position = Vector2(640, 360)
				Input.parse_input_event(ev)
			Captura.acciones[540] = func() -> void:
				print("TRAS EL CLIC: fase=", b.pelea.fase if b.pelea else "sin pelea", " control=", b.jugador.control)
		"publico":
			# Pelea del punto p1 terminada de golpe en el fotograma 650 para ver
			# cómo se va el público.
			_punto(b, true)
			Captura.acciones[651] = func() -> void:
				if b.pelea:
					for e in b.pelea.enemigos_activos():
						e.morir(Vector3.FORWARD, "normal")
				print("PUBLICO: pelea terminada en 651")
			for k in [700, 760, 820, 880, 960, 1100]:
				Captura.acciones[k + 1] = func() -> void:
					var n := b.mundo.find_children("*", "Publico", true, false).size()
					print("PUBLICO ", k, ": corros vivos=", n)
		"amago":
			# Amagos: el primero se aguanta (vendido), el segundo se pica con el
			# mismo enemigo (sin combo, es el que los enseña) y el tercero, con
			# otro enemigo (combo entero).
			Captura.acciones[30] = func() -> void:
				_ante_p1(b)
				Input.action_press("mover_adelante")
			Captura.acciones[160] = func() -> void: Input.action_release("mover_adelante")
			for k in range(481, 1500, 30):
				Captura.acciones[k] = func() -> void:
					if b.pelea and b.pelea.fase == "presentacion":
						b.pelea.empezar_tras_presentacion()
			var estado := {}
			var forzar := func(otro: bool) -> void:
				var p := b.pelea
				var lista := p.enemigos_activos()
				lista.sort_custom(func(x: Enemigo, y: Enemigo) -> bool: return x.global_position.distance_to(b.jugador.global_position) < y.global_position.distance_to(b.jugador.global_position))
				for e in lista:
					if otro and e == p.amagador:
						continue
					if not otro and p.amagador and e != p.amagador:
						continue
					e.estado = "rondar"
					e.ataque = null
					for a in p.ataques_pendientes():
						p.quitar_ataque(a)
					e.forzar_amago()
					estado["e"] = e
					estado["vida"] = b.jugador.r.vida
					print("AMAGO forzado por ", e.tipo, " lado=", e.ataque.lado if e.ataque else "-", " amago=", e.ataque.amago if e.ataque else false)
					return
			var picar := func() -> void:
				Input.action_press("concentrar")
			var informe := func(que: String) -> void:
				Input.action_release("concentrar")
				var e: Enemigo = estado.get("e")
				print(que, ": estado_enemigo=", e.estado if is_instance_valid(e) else "-", " dano_recibido=", snappedf(float(estado.get("vida", 0)) - b.jugador.r.vida, 0.1), " aguantados=", b.pelea.amagos_aguantados, " picados=", b.pelea.amagos_picados, " captura=", Captura._cuenta)
			Captura.acciones[620] = func() -> void: forzar.call(false)
			Captura.acciones[700] = func() -> void: informe.call("AGUANTADO")
			Captura.acciones[760] = func() -> void: forzar.call(false)
			for k in range(762, 830, 2):
				Captura.acciones[k] = func() -> void:
					picar.call()
					if Tiempo.lento and b.pelea.amagos_picados < 1:
						b.jugador._esquivar(estado.e.ataque.tecla if is_instance_valid(estado.e) and estado.e.ataque else "A")
			Captura.acciones[900] = func() -> void: informe.call("PICADO_SIN_COMBO")
			Captura.acciones[960] = func() -> void: forzar.call(true)
			for k in range(962, 1030, 2):
				Captura.acciones[k] = func() -> void:
					picar.call()
					if Tiempo.lento and b.pelea.amagos_picados < 2:
						b.jugador._esquivar(estado.e.ataque.tecla if is_instance_valid(estado.e) and estado.e.ataque else "A")
			Captura.acciones[1200] = func() -> void: informe.call("PICADO_CON_COMBO")
		"tecnica":
			# Dibuja con el ratón la forma de una técnica (--tecnica=id) en
			# cámara lenta, en medio de una pelea, y mira qué le pasa al rival.
			var id_t := Captura.argumento("tecnica", "la_ovacion")
			Captura.acciones[30] = func() -> void:
				_ante_p1(b)
				Input.action_press("mover_adelante")
				if not id_t in Partida.d.tecnicas:
					Partida.d.tecnicas.append(id_t)
				Partida.d.tecnicas_equipadas[0] = id_t
				b.jugador.r.energia = 100.0
			Captura.acciones[160] = func() -> void: Input.action_release("mover_adelante")
			for k in range(481, 1500, 30):
				Captura.acciones[k] = func() -> void:
					if b.pelea and b.pelea.fase == "presentacion":
						b.pelea.empezar_tras_presentacion()
			var dibujo := forma_raton(Tecnicas.forma(id_t))
			var info := {}
			Captura.acciones[640] = func() -> void:
				var p := b.pelea
				var e: Enemigo = null
				for x in p.enemigos_activos():
					if e == null or x.global_position.distance_to(b.jugador.global_position) < e.global_position.distance_to(b.jugador.global_position):
						e = x
				for x in p.enemigos_activos():
					x.descanso = 99.0  # que no ataquen mientras se prueba
				var d: Vector3 = e.global_position - b.jugador.global_position
				d.y = 0
				b.jugador.global_position = e.global_position - d.normalized() * 1.6
				b.jugador.rotation.y = atan2(-d.x, -d.z)
				b.jugador.r.energia = 100.0
				b.jugador.r.concentracion = 100.0
				info["e"] = e
				info["vida"] = e.vida
				Input.action_press("concentrar")
				b.jugador.maniobra_fallida.connect(func(r: String) -> void: print("  FALLO: ", r, " lento=", Tiempo.lento))
				b.jugador.tecnica_lanzada.connect(func(t: String) -> void: print("  LANZADA: ", t))
			# Con el clic pulsado de verdad (como al jugar), para que el trazo
			# no se cierre entre fotogramas.
			Captura.acciones[649] = func() -> void:
				Input.action_press("punetazo_derecho")
				info["t0"] = Time.get_ticks_msec()
			for k in dibujo.size():
				Captura.acciones[650 + k] = func() -> void: b.jugador._trazo(dibujo[k], 0.016)
			var fin_dibujo := 650 + dibujo.size()
			for kk in range(660, fin_dibujo, 60):
				Captura.acciones[kk] = func() -> void:
					print("  dibujando ", kk - 650, ": concentración=", snappedf(b.jugador.r.concentracion, 0.1), " fps=", Engine.get_frames_per_second(), " t=", Time.get_ticks_msec(), " factor=", b.jugador._factor_concentracion(true), " activo=", b.jugador.trazo.activo())
			Captura.acciones[fin_dibujo - 1] = func() -> void:
				print("TECNICA dibujada en ", dibujo.size(), " fotogramas (", snappedf((Time.get_ticks_msec() - int(info.t0)) / 1000.0, 0.1), " s reales): concentración que queda=", snappedf(b.jugador.r.concentracion, 0.1), " lento=", Tiempo.lento)
			Captura.acciones[fin_dibujo] = func() -> void: Input.action_release("punetazo_derecho")
			Captura.acciones[fin_dibujo + 2] = func() -> void: Input.action_release("concentrar")
			for k in [fin_dibujo + 40, fin_dibujo + 100, fin_dibujo + 200, fin_dibujo + 380]:
				Captura.acciones[k] = func() -> void:
					var e: Enemigo = info.e
					print("TECNICA ", id_t, " (", Tecnicas.forma(id_t), ") +", k - fin_dibujo, ": enemigo=", e.tipo, " estado=", e.estado, " dano=", snappedf(float(info.vida) - e.vida, 0.1), " energia=", int(b.jugador.r.energia), (" bandeja_tocados=" + str(b.jugador.bandeja_tocados)) if b.jugador.bandejas > 0 else "",
						(" poseido=%s ojos=%s solido=%s golpes_a_los_suyos=%d vueltas=%d" % [e.poseido != null, e.cuerpo.aspecto.get("ojos", "normal"), e.fantasma.solido if e.fantasma else true, Posesion.golpes_a_los_suyos, Posesion.vueltas]) if id_t == "posesion" else "")
		"peligros":
			# El láser, las tarjetas y el toro, provocados a voluntad: primero
			# quieto (le da), luego agachado o saliendo de la línea (no le da).
			# --peligro=laser|tarjeta|toro
			var cosa := Captura.argumento("peligro", "laser")
			for k in range(61, 1500, 20):
				Captura.acciones[k] = func() -> void:
					if b.pelea and b.pelea.fase == "presentacion":
						b.pelea.empezar_tras_presentacion()
			var quietos := func() -> void:
				for e in b.pelea.enemigos_activos():
					if e != b.pelea.jefe or cosa != "tarjeta":
						e.descanso = 99.0
						e.tiene_turno = false
			var antes := {}
			var lanzar := func(como: String) -> void:
				quietos.call()
				antes["vida"] = b.jugador.r.vida
				antes["como"] = como
				b.pelea.provocar(cosa)
			var mirar := func() -> void:
				print("PELIGRO ", cosa, " ", antes.como, ": dano=", snappedf(float(antes.vida) - b.jugador.r.vida, 0.1), " aturdido=", snappedf(b.jugador.aturdido, 0.1), " pendientes=", b.pelea.ataques_pendientes().size(), _info_extra(b, b.pelea) if cosa == "toro" else "")
			for k in range(200, 3000, 2):
				Captura.acciones[k] = func() -> void:
					if b.pelea and b.pelea.fase == "pelea":
						quietos.call()
						if antes.get("como", "") == "agachado" and b.pelea.ataques_pendientes().size() > 0:
							# Esquiva en cámara lenta con su tecla (S, agacharse).
							Input.action_press("concentrar")
							if Tiempo.lento:
								b.jugador._esquivar(b.pelea.ataques_pendientes()[0].tecla)
						elif antes.get("como", "") == "andando" and b.pelea.ataques_pendientes().size() > 0:
							# Sale de la línea: el toro cruza de lado, así que hacia delante.
							b.jugador.global_position += (-b.jugador.global_basis.z * 0.06) if cosa == "toro" else Vector3(0, 0, 0.06)
			if cosa == "toro":
				# El toro tiene que colocarse y volver: más tiempo entre pruebas.
				Captura.acciones[300] = func() -> void: lanzar.call("quieto")
				Captura.acciones[760] = mirar
				Captura.acciones[800] = func() -> void: lanzar.call("agachado")
				Captura.acciones[1260] = func() -> void:
					mirar.call()
					Input.action_release("concentrar")
				Captura.acciones[1300] = func() -> void: lanzar.call("andando")
				Captura.acciones[1760] = mirar
				Captura.acciones[1800] = func() -> void: lanzar.call("quieto")
				Captura.acciones[2260] = mirar
				return
			Captura.acciones[300] = func() -> void: lanzar.call("quieto")
			Captura.acciones[600] = mirar
			Captura.acciones[700] = func() -> void: lanzar.call("agachado")
			Captura.acciones[1000] = func() -> void:
				mirar.call()
				Input.action_release("concentrar")
			Captura.acciones[1100] = func() -> void: lanzar.call("andando")
			Captura.acciones[1400] = mirar
			Captura.acciones[1500] = func() -> void: lanzar.call("quieto")
			Captura.acciones[1800] = mirar
		"tarjetas":
			# El árbitro solo saca tarjetas y el jugador no esquiva: amarilla,
			# amarilla→roja (más daño y aturdido 1 s), y vuelta a empezar.
			for k in range(61, 1500, 20):
				Captura.acciones[k] = func() -> void:
					if b.pelea and b.pelea.fase == "presentacion":
						b.pelea.empezar_tras_presentacion()
			var previo := {"t": 0, "vida": 100.0}
			for k in range(200, 3000, 2):
				Captura.acciones[k] = func() -> void:
					var p := b.pelea
					if p == null or p.fase != "pelea" or not (p.jefe is EnemigoArbitro):
						return
					for e in p.enemigos_activos():
						if e != p.jefe:
							e.descanso = 99.0
							e.tiene_turno = false
					var arb := p.jefe as EnemigoArbitro
					arb._lanza = true
					b.jugador.r.vida = maxf(b.jugador.r.vida, 40.0)
					if arb.tarjetas != previo.t and arb.ataque == null:
						print("TARJETA ", arb.tarjetas, ": rojas=", arb.rojas, " amarillas=", arb.amarillas, " dano=", snappedf(float(previo.vida) - b.jugador.r.vida, 0.1), " aturdido=", snappedf(b.jugador.aturdido, 0.1))
						previo.t = arb.tarjetas
					if arb.ataque == null:
						previo.vida = b.jugador.r.vida
		"cargado":
			Captura.acciones[240] = func() -> void:
				var bd := Partida.barrio(b.id)
				print("CARGADO: tumbado=", b.jugador.tumbado, " vida=", b.jugador.r.vida, " dinero=", Partida.d.dinero, " derrotas=", Partida.d.derrotas_seguidas, " en_curso=", Partida.d.pelea_en_curso, " pos=", b.jugador.global_position, " quedan=", Barrios.matones_restantes(b.id).size(), " figuras_p1=", b.puntos["p1"].figuras.size())
		"revancha":
			# Jefe ya vencido; revancha con los 20. Los matones caen "por arte de
			# magia" para comprobar relevos y el premio dorado.
			Captura.acciones[20] = func() -> void:
				Partida.barrio(b.id).jefe_vencido = true
				_ante_jefe(b)
				b.jugador.rotation.y = PI
				b._empezar_jefe(true)
			for k in range(300, 1500, 30):
				Captura.acciones[k] = func() -> void:
					var p := b.pelea
					if p and p.fase == "presentacion":
						print("REVANCHA: activos=", p.enemigos_activos().size(), " cola=", p.cola.size(), " reserva=", p.reserva_jefe.size())
						p.empezar_tras_presentacion()
			for k in range(500, 3000, 25):
				Captura.acciones[k] = func() -> void:
					var p := b.pelea
					if p == null or p.fase != "pelea":
						return
					for e in p.enemigos_activos():
						if e != p.jefe or (p.cola.is_empty() and p.reserva_jefe.is_empty() and p.enemigos_activos().size() == 1):
							e.morir(Vector3.FORWARD, "normal")
							return
			Captura.acciones[int(Captura.argumento("fin", "3200"))] = func() -> void:
				print("FIN REVANCHA: coleccion=", Partida.d.coleccion)
		"extras":
			# Dentaduras y muñecos ([DOC] Jubilados): no cuentan en el contador y
			# la pelea no acaba mientras quede una dentadura. Pelea del primer
			# punto (o la fase pedida): salta una dentadura, caen todos los
			# demás, se comprueba que sigue la pelea y luego cae la dentadura.
			if Captura.argumento("fase", "") == "":
				Captura.acciones[30] = func() -> void:
					_ante_p1(b)
					Input.action_press("mover_adelante")
				Captura.acciones[160] = func() -> void: Input.action_release("mover_adelante")
			for k in range(301, 900, 10):
				Captura.acciones[k] = func() -> void:
					if b.pelea and b.pelea.fase == "presentacion":
						b.pelea.empezar_tras_presentacion()
			var st := {"contador": 0, "vencidos": 0}
			Captura.acciones[950] = func() -> void:
				var p := b.pelea
				st.contador = Barrios.matones_restantes(b.id).size()
				if p.jefe and p.jefe.has_method("provocar"):
					p.jefe.provocar("muneco")
				var d := p.soltar_dentadura(b.jugador.global_position - b.jugador.global_basis.z * 3.0)
				print("EXTRAS: dentadura=", d != null, " activos=", p.enemigos_activos().size())
			Captura.acciones[1000] = func() -> void:
				var p := b.pelea
				var n := 0
				for e in p.enemigos_activos():
					if not e.extra and e != p.jefe:
						e.vida = 0.0
						e.morir(Vector3.FORWARD, "normal")
						n += 1
				print("EXTRAS: caen ", n, " matones")
			Captura.acciones[1100] = func() -> void:
				var p := b.pelea
				var tipos: Array = []
				for e in p.enemigos_activos():
					tipos.append(e.tipo + ("(extra)" if e.extra else ""))
				st.vencidos = p.vencidos_matones
				print("EXTRAS: tras caer los matones fase=", p.fase, " quedan=", tipos, " vencidos=", p.vencidos_matones, " dentaduras_soltadas=", p.dentaduras_soltadas)
			Captura.acciones[1150] = func() -> void:
				var p := b.pelea
				if p.jefe and is_instance_valid(p.jefe) and p.jefe.se_puede_golpear():
					p.jefe.vida = 0.0
					p.jefe.morir(Vector3.FORWARD, "normal")
					print("EXTRAS: cae la jefa; activos=", p.enemigos_activos().size())
			if Captura.argumento("bot", "0") == "1":
				# Variante: la dentadura que queda la remata el bot.
				_bot(b, 1252)
				for k in range(1300, 3000, 150):
					Captura.acciones[k] = func() -> void:
						if b.pelea:
							print(k, " EXTRAS BOT:", _info_extra(b, b.pelea), " fase=", b.pelea.fase, " energia=", int(b.jugador.r.energia))
						else:
							print(k, " EXTRAS BOT: pelea terminada ganadas=", Partida.barrio(b.id).peleas_ganadas.size())
				return
			Captura.acciones[1250] = func() -> void:
				var p := b.pelea
				if p == null:
					print("EXTRAS: la pelea ya ha acabado")
					return
				var tipos: Array = []
				for e in p.enemigos_activos():
					tipos.append(e.tipo)
				print("EXTRAS: antes de la última dentadura fase=", p.fase, " quedan=", tipos)
				for e in p.enemigos_activos():
					e.vida = 0.0
					e.morir(Vector3.FORWARD, "normal")
			Captura.acciones[1400] = func() -> void:
				var p := b.pelea
				print("EXTRAS: FIN fase=", p.fase if p else "terminada", " vencidos=", p.vencidos_matones if p else -1, " (antes ", st.vencidos, ") contador antes=", st.contador, " ahora=", Barrios.matones_restantes(b.id).size(), " ganadas=", Partida.barrio(b.id).peleas_ganadas)
		"billete":
			# Cayetano ([DOC]): un billete que llega levanta al caído una sola
			# vez y solo cuenta al caer del todo; uno golpeado en el aire lo
			# deja en el suelo. En el primer punto de pelea.
			Captura.acciones[30] = func() -> void:
				_ante_p1(b)
				Input.action_press("mover_adelante")
			Captura.acciones[160] = func() -> void: Input.action_release("mover_adelante")
			for k in range(301, 900, 10):
				Captura.acciones[k] = func() -> void:
					if b.pelea and b.pelea.fase == "presentacion":
						b.pelea.empezar_tras_presentacion()
			var st := {}
			Captura.acciones[650] = func() -> void:
				var p := b.pelea
				for e in p.enemigos_activos():
					e.descanso = 99.0  # que no ataquen mientras se prueba
				st.v0 = p.vencidos_matones
				p.provocar("regla")
				var bi: Billetes = p.billetes
				var e1: Enemigo = (bi.get_child(0) as Billetes.BilleteVolando).enemigo
				st.e1 = e1
				print("BILLETE 1: lanzado a ", e1.tipo, " vencidos=", p.vencidos_matones, " pendientes=", bi.pendientes())
			Captura.acciones[740] = func() -> void:
				var p := b.pelea
				var e1: Enemigo = st.e1
				print("BILLETE 1: tras llegar estado=", e1.estado, " vida=", int(e1.vida), "/", int(e1.vida_max), " levantado=", e1.levantado_con_billete, " vencidos=", p.vencidos_matones, " (antes ", st.v0, ") levantados=", p.billetes.levantados)
				# Cae otra vez: ya no hay billete y cuenta una vez.
				e1.vida = 0.0
				e1.morir(Vector3.FORWARD, "normal")
				print("BILLETE 1: cae otra vez vencidos=", p.vencidos_matones, " pendientes=", p.billetes.pendientes(), " lanzados=", p.billetes.lanzados)
			Captura.acciones[800] = func() -> void:
				var p := b.pelea
				st.v1 = p.vencidos_matones
				p.provocar("regla")
				var bi: Billetes = p.billetes
				if bi.get_child_count() == 0:
					print("BILLETE 2: no se ha lanzado")
					return
				var bv := bi.get_child(bi.get_child_count() - 1) as Billetes.BilleteVolando
				st.e2 = bv.enemigo
				st.bv = bv
			# El jugador se pone junto al caído y golpea el billete cuando pasa cerca.
			Captura.acciones[801] = func() -> void:
				if not st.has("e2"):
					return
				var e2: Enemigo = st.e2
				var d: Vector3 = e2.global_position - b.jugador.global_position
				d.y = 0
				b.jugador.global_position = e2.global_position - d.normalized() * 1.0
				b.jugador.r.energia = 100.0
			for k in range(830, 876, 3):
				Captura.acciones[k] = func() -> void:
					if not st.has("bv") or not is_instance_valid(st.bv) or not st.bv.se_puede_golpear():
						return
					var bv: Node3D = st.bv
					var d: Vector3 = bv.global_position - b.jugador.global_position
					d.y = 0
					b.jugador.rotation.y = atan2(-d.x, -d.z)
					b.jugador._punetazo("d" if k % 2 == 0 else "i")
			Captura.acciones[900] = func() -> void:
				var p := b.pelea
				if not st.has("e2"):
					return
				var e2: Enemigo = st.e2
				print("BILLETE 2: golpeados=", p.billetes.golpeados, " estado=", e2.estado, " levantado=", e2.levantado_con_billete, " vencidos=", p.vencidos_matones, " (antes ", st.v1, ")")
			Captura.acciones[960] = func() -> void:
				var p := b.pelea
				print("BILLETE FIN: lanzados=", p.billetes.lanzados, " golpeados=", p.billetes.golpeados, " levantados=", p.billetes.levantados, " vencidos=", p.vencidos_matones, " activos=", p.enemigos_activos().size(), " total=", p.total_matones)
		"bot":
			# Para las fases de prueba (--fase=...): empieza la pelea que haya y
			# juega el bot; al final dice cómo ha ido.
			for k in range(61, int(Captura.argumento("fin", "5000")), 20):  # impares: los pares son del bot
				Captura.acciones[k] = func() -> void:
					if not is_instance_valid(b):
						return
					var p := b.pelea
					if p and p.fase == "presentacion":
						p.empezar_tras_presentacion()
					# El final: elige la corona (--corona=quedar|tirar|devolver).
					for n in b.hud.get_children():
						if n is ElegirCorona and not n.is_queued_for_deletion():
							print("CORONA: elijo ", Captura.argumento("corona", "tirar"))
							(n as ElegirCorona).elegido.emit(Captura.argumento("corona", "tirar"))
							n.queue_free()
			if Captura.argumento("bot", "1") == "1":
				_bot(b, 100)
			# --f6=N,M...: en esos fotogramas, como pulsar F6 (la regla del barrio).
			for f6 in Captura.argumento("f6", "").split(",", false):
				Captura.acciones[int(f6)] = func() -> void:
					if b.pelea:
						b.pelea.provocar("regla")
						print("F6: fantasmas=", Transparencia.forzado if Transparencia.forzado != "" else "normal")
			var fin := int(Captura.argumento("fin", "5000"))
			for k in range(601, fin, int(Captura.argumento("cada", "600"))):
				Captura.acciones[k] = func() -> void:
					if not is_instance_valid(b):
						return
					var p := b.pelea
					if p:
						var jt: String = (p.jefe.tipo + " vida=" + str(int(p.jefe.vida)) + " est=" + p.jefe.estado) if p.jefe and is_instance_valid(p.jefe) else "-"
						var gr: String = (" puerta=" + str(int(p.grua.puerta.vida)) + " pasadas=" + str(p.grua.pasadas) + " esquivadas=" + str(p.grua.esquivadas) + " aciertos=" + str(p.grua.aciertos) + " detras=" + str(p.grua.por_detras)) if p.grua else ""
						if p.grua and p.grua.puerta:
							gr += " d_puerta=" + str(snappedf(Vector2(b.jugador.global_position.x - p.grua.puerta.global_position.x, b.jugador.global_position.z - p.grua.puerta.global_position.z).length(), 0.01)) + " energia=" + str(int(b.jugador.r.energia)) + " pos=" + str(b.jugador.global_position.snapped(Vector3(0.1, 0.1, 0.1)))
						if p.jefe and is_instance_valid(p.jefe) and p.jefe is EnemigoPirata and is_instance_valid((p.jefe as EnemigoPirata).loro):
							var l: LoroPirata = (p.jefe as EnemigoPirata).loro
							gr += " loro=" + l.estado + " ataques=" + str(l.ataques) + " lado=" + str(l.de_lado) + " esq=" + str(l.esquivados) + " acert=" + str(l.aciertos) + " tumbado=" + str(l.tumbado)
						if p.arena:
							gr += " arena=" + str(p.arena.caidas) + "/" + str(p.arena.limpiadas_agitando + p.arena.limpiadas_tecla + p.arena.solas)
						if p.linieres:
							gr += " laser=" + str(p.linieres.disparos) + " esq=" + str(p.linieres.esquivados) + " acert=" + str(p.linieres.aciertos) + " a_la_vez=" + str(p.linieres.a_la_vez)
						if p.jefe and is_instance_valid(p.jefe) and p.jefe is EnemigoArbitro:
							gr += " tarjetas=" + str((p.jefe as EnemigoArbitro).tarjetas) + " rojas=" + str((p.jefe as EnemigoArbitro).rojas) + " amarillas=" + str((p.jefe as EnemigoArbitro).amarillas) + " aturdido=" + str(snappedf(b.jugador.aturdido, 0.1))
						if p.amagos > 0:
							gr += " amagos=" + str(p.amagos) + "/" + str(p.amagos_aguantados) + "/" + str(p.amagos_picados)
						gr += _info_extra(b, p)
						print(k, " BOT: fase=", p.fase, "/", p.fase_jefe, gr, " activos=", p.enemigos_activos().size(), " cola=", p.cola.size(), " reserva=", p.reserva_jefe.size(), " jefe=", jt, " vida_j=", int(b.jugador.r.vida))
			Captura.acciones[fin] = func() -> void:
				if not is_instance_valid(b):
					print("FIN BOT: ya no estamos en el barrio (corona=", Partida.d.corona, " terminado=", Partida.d.juego_terminado, ")")
					return
				var bd := Partida.barrio(b.id)
				print("FIN BOT: maestro_vencido=", bd.maestro_vencido, " jefe_vencido=", bd.jefe_vencido, " tecnicas=", Partida.d.tecnicas, " vida=", b.jugador.r.vida, " pelea=", b.pelea != null)
		"grua_vista":
			# Mira la puerta de la grúa y la bola desde delante (sin bot).
			var hecho := [false]
			for k in range(301, 2400, 10):
				Captura.acciones[k] = func() -> void:
					var p := b.pelea
					if p == null:
						return
					if p.fase == "presentacion":
						p.empezar_tras_presentacion()
					if p.fase != "pelea":
						return
					for e in p.enemigos:
						if is_instance_valid(e):
							e.en_combate = false
					if not hecho[0]:
						hecho[0] = true
						print("GRUA_VISTA en ", Engine.get_physics_frames(), " rect=", b.sitios.get("grua_rect"), " puerta=", b.sitios.puerta_grua, " punta=", b.sitios.get("punta_grua"))
						var n: Vector3 = b.sitios.jefe_n
						b.jugador.global_position = (b.sitios.puerta_grua as Vector3) + n * 4.5 + Vector3(0, 0.05, 0)
						b.jugador.rotation.y = atan2(n.x, n.z)
					if p.grua and p.grua._estado != "parada":
						print(Engine.get_physics_frames(), " bola=", p.grua.bola.global_position.snapped(Vector3(0.1,0.1,0.1)), " est=", p.grua._estado, " cam=", b.jugador.camara.global_position.snapped(Vector3(0.1,0.1,0.1)), " lento=", Tiempo.lento)
		"cruzar":
			# Vence al jefe a mano, abre la salida y cruza andando al siguiente barrio.
			Captura.acciones[30] = func() -> void:
				Partida.barrio(b.id).jefe_vencido = true
				b._abrir_salidas()
				var lista: Array = b.sitios.salidas.duplicate()
				# Primero la que abre el jefe (la del barrio siguiente).
				lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return str(x.abre) == "jefe_vencido" and str(y.abre) != "jefe_vencido")
				for s in lista:
					if b._salida_abierta(s):
						var d: Vector3 = s.dir
						b.jugador.global_position = (s.barrera as Vector3) - d * 4.0 + Vector3(0, 0.05, 0)
						b.jugador.rotation.y = atan2(-d.x, -d.z)
						print("CRUZAR: hacia ", s.a, " desde ", b.jugador.global_position)
						break
			Captura.acciones[90] = func() -> void: Input.action_press("mover_adelante")
			Captura.acciones[400] = func() -> void:
				Input.action_release("mover_adelante")
				print("CRUZAR: ahora en ", Partida.d.barrio_actual, " pos=", Partida.d.posicion)
		"mapa":
			Captura.acciones[30] = func() -> void:
				for k in 40:
					b.minimapa.descubrir(Vector3(randf_range(0, b.plano.limites.size.x), 0, randf_range(0, b.plano.limites.size.y)))
				b._alternar_mapa()
		"enterrado":
			# La cabeza del Enterrado: de lejos y de cerca, y en el mapa antes y
			# después de liberar el barrio.
			var cab := func() -> Vector3: return b.figura_maestro.global_position + Vector3(0, 1.45, 0)
			var mirar := func(dist: float, lado: float) -> void:
				var h: Vector3 = cab.call()
				var dir := Vector3(sin(lado), 0, cos(lado))
				b.jugador.global_position = Vector3(h.x, 0.05, h.z) + dir * dist
				b.jugador.mirar_hacia(h)
				b.jugador.rotation.y = atan2(dir.x, dir.z)
				b.jugador.cabeza.rotation.x = -atan2(1.62 - h.y, dist) * 0.8
			Captura.acciones[30] = func() -> void:
				print("ENTERRADO: cabeza en ", (cab.call() as Vector3).snapped(Vector3(0.01, 0.01, 0.01)), " cuerpo y=", b.figura_maestro.position.y, " liberado=", b._liberado())
				mirar.call(12.0, 0.6)
			Captura.acciones[60] = func() -> void: mirar.call(5.0, 0.6)
			Captura.acciones[90] = func() -> void:
				for k in 60:
					b.minimapa.descubrir(Vector3(randf_range(0, b.plano.limites.size.x), 0, randf_range(0, b.plano.limites.size.y)))
				b._alternar_mapa()
			Captura.acciones[120] = func() -> void:
				b._alternar_mapa()
				Partida.barrio(b.id).jefe_vencido = true
				b._actualizar_marcas()
				b._alternar_mapa()
				print("ENTERRADO: liberado=", b._liberado(), " marca maestro=", b.minimapa.marcas.any(func(m: Dictionary) -> bool: return m.tipo == "maestro"))
		"guantes2":
			# Los guantes del campeón 2.0 puestos: cambian de luz cada pocos segundos.
			Captura.acciones[25] = func() -> void:
				Partida.d.guantes = {"d": "campeon_2", "i": "campeon_2"}
				b.jugador.actualizar_guantes()
			for k in range(30, 1500, 30):
				Captura.acciones[k + 1] = func() -> void: print(k, " LUZ ", Guantes.luz_2(), " estilo=", b.jugador.punos.estilo)
		"vistas":
			# Recorrido de vistas fijas: --vistas=x,z,mx,mz,alto;... (alto: altura
			# a la que mira). Cada 40 fotogramas, la siguiente (captura en 40n+30).
			var lista := Captura.argumento("vistas", "").split(";", false)
			for k in lista.size():
				var v := lista[k].split(",")
				Captura.acciones[20 + 40 * k] = func() -> void:
					var p := Vector3(float(v[0]), 0.05, float(v[1]))
					var mira := Vector3(float(v[2]), float(v[4]) if v.size() > 4 else 1.6, float(v[3]))
					b.jugador.global_position = p
					var d := mira - p
					b.jugador.rotation.y = atan2(-d.x, -d.z)
					b.jugador.cabeza.rotation.x = atan2(d.y - 1.6, Vector2(d.x, d.z).length())
					print("VISTA ", k, " en ", p, " mirando ", mira)
		"ciudad":
			# La ciudad unida: se vence al jefe, se cruza andando al barrio de al
			# lado sin cargar nada y se abre el mapa de la ciudad.
			var d := {"t0": 0, "antes": ""}
			Captura.acciones[20] = func() -> void:
				print("CIUDAD inicio: activo=", b.id, " visibles=", b.barrios_visibles(), " pos=", b.jugador.global_position.snapped(Vector3(0.1, 0.1, 0.1)))
				Partida.barrio(b.id).jefe_vencido = true
				b._abrir_salidas()
				for s in b.sitios.salidas:
					if str(s.abre) == "jefe_vencido" and b._salida_abierta(s):
						var dd: Vector3 = s.dir
						b.jugador.global_position = (s.barrera as Vector3) - dd * 14.0 + Vector3(0, 0.05, 0)
						b.jugador.rotation.y = atan2(-dd.x, -dd.z)
						d.antes = b.id
						print("CIUDAD hacia ", s.a, " desde ", b.jugador.global_position.snapped(Vector3(0.1, 0.1, 0.1)), " visibles=", b.barrios_visibles())
						break
			Captura.acciones[70] = func() -> void:
				d.t0 = Time.get_ticks_msec()
				Input.action_press("mover_adelante")
			for f in range(80, 400, 20):
				Captura.acciones[f] = func() -> void:
					print("CIUDAD f", f, " activo=", b.id, " pos=", b.jugador.global_position.snapped(Vector3(0.1, 0.1, 0.1)), " visibles=", b.barrios_visibles(), " fps=", Engine.get_frames_per_second())
			Captura.acciones[400] = func() -> void:
				Input.action_release("mover_adelante")
				print("CIUDAD fin: de ", d.antes, " a ", b.id, " guardado=", Partida.d.barrio_actual, " visitado=", Partida.barrio(b.id).visitado, " escena=", b.get_parent().get_child_count())
			Captura.acciones[430] = func() -> void: b._alternar_mapa()
			Captura.acciones[470] = func() -> void: b.mapa.ampliar(b.id)
			Captura.acciones[530] = func() -> void: b.mapa.ampliar(d.antes)
			Captura.acciones[590] = func() -> void: b.mapa.volver()
			# Y de vuelta andando al barrio de antes.
			Captura.acciones[620] = func() -> void:
				b._alternar_mapa()
				b.jugador.rotation.y += PI
				Input.action_press("mover_adelante")
			Captura.acciones[820] = func() -> void:
				Input.action_release("mover_adelante")
				print("CIUDAD vuelta: activo=", b.id, " pos=", b.jugador.global_position.snapped(Vector3(0.1, 0.1, 0.1)), " visibles=", b.barrios_visibles())
		"dibujado":
			# Cuánto se ahorra sin dibujar los barrios lejanos: desde la entrada
			# mirando hacia los otros barrios, con y sin ocultarlos.
			var m := {"con": [], "sin": []}
			Captura.acciones[30] = func() -> void:
				var p: Vector3 = b.cfg.get_value("mapa", "inicio")
				b.jugador.global_position = p + Vector3(0, 0.05, 0)
				b.jugador.rotation.y = -PI / 2.0  # hacia el este, donde están los otros barrios
			var muestra := func(clave: String) -> void:
				m[clave].append([Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Engine.get_frames_per_second()])
			for f in range(80, 200, 10):
				Captura.acciones[f] = muestra.bind("con")
			Captura.acciones[210] = func() -> void:
				b._t_visibles = 1e9
				for bid in b.ciudad:
					(b.ciudad[bid].raiz as Node3D).visible = true
					(b.ciudad[bid].raiz as Node3D).process_mode = Node.PROCESS_MODE_INHERIT
			for f in range(260, 380, 10):
				Captura.acciones[f] = muestra.bind("sin")
			Captura.acciones[390] = func() -> void:
				for clave in ["con", "sin"]:
					var t := [0.0, 0.0, 0.0]
					for x in m[clave]:
						for i in 3:
							t[i] += x[i] / m[clave].size()
					print("DIBUJADO ", "ocultando lejanos" if clave == "con" else "todo visible   ", ": llamadas=", roundi(t[0]), " objetos=", roundi(t[1]), " fps=", roundi(t[2]))
		"barrera":
			# Salida cerrada (Obras -> Playa): desde 12 sitios cerca de la
			# barrera se anda hacia el final de la salida. Nadie debe pasar.
			var d := {"sal": null, "ini": [], "k": 0, "pasan": 0, "max": -99.0}
			Captura.acciones[30] = func() -> void:
				for s in b.sitios.salidas:
					if not b._salida_abierta(s):
						d.sal = s
				if d.sal == null:
					print("BARRERA: no hay salida cerrada")
					return
				var bar: Vector3 = d.sal.barrera
				var dir: Vector3 = d.sal.dir
				var r := RandomNumberGenerator.new()
				r.seed = 7
				var intentos := 0
				while d.ini.size() < 12 and intentos < 4000:
					intentos += 1
					var p := bar + Vector3(r.randf_range(-14, 14), 0, r.randf_range(-14, 14))
					if (p - bar).dot(dir) < -1.5 and ConstructorBarrio.libre(b.plano, p):
						d.ini.append(p)
				print("BARRERA en ", bar.snapped(Vector3(0.1, 0.1, 0.1)), " dir=", dir, " salidas de prueba=", d.ini.size())
			for k in 12:
				Captura.acciones[40 + k * 200] = func() -> void:
					if d.sal == null or k >= d.ini.size():
						return
					var p: Vector3 = d.ini[k]
					b.jugador.global_position = p + Vector3(0, 0.05, 0)
					var obj: Vector3 = d.sal.fin
					var dd := obj - p
					b.jugador.rotation.y = atan2(-dd.x, -dd.z)
					Input.action_press("mover_adelante")
				for f in range(41 + k * 200, 230 + k * 200, 3):
					Captura.acciones[f] = func() -> void:
						if d.sal == null or k >= d.ini.size():
							return
						# Va hacia el final de la salida, rodeando lo que pueda.
						var obj: Vector3 = d.sal.fin
						var dd: Vector3 = obj - b.jugador.global_position
						var lat := Vector3(-dd.z, 0, dd.x).normalized() * (6.0 if k % 2 == 0 else -6.0)
						var hacia := dd + (lat if (f / 30) % 2 == 0 else Vector3.ZERO)
						b.jugador.rotation.y = atan2(-hacia.x, -hacia.z)
						var ade: float = (b.jugador.global_position - d.sal.barrera).dot(d.sal.dir)
						d.max = maxf(d.max, ade)
				Captura.acciones[235 + k * 200] = func() -> void:
					Input.action_release("mover_adelante")
					if d.sal == null or k >= d.ini.size():
						return
					var ade: float = (b.jugador.global_position - d.sal.barrera).dot(d.sal.dir)
					if ade > 0.6:
						d.pasan += 1
					print("BARRERA intento ", k, ": desde ", (d.ini[k] as Vector3).snapped(Vector3(0.1, 0, 0.1)), " acaba a ", snappedf(ade, 0.01), " m de la barrera (+ = pasada)")
			Captura.acciones[2500] = func() -> void:
				print("BARRERA: pasan ", d.pasan, " de ", d.ini.size(), "; lo más lejos: ", snappedf(d.max, 0.01), " m")
		"tactil":
			# Controles del móvil (con --tactil): dedos de mentira en la
			# pantalla. Joystick, mirar, pausa y su X, y en la pelea los
			# puños, LENTO y una esquiva deslizando el pulgar.
			var datos := {"s": Vector2(1280, 720)}
			var dedo := func(i: int, p: Vector2, pulsado: bool) -> void:
				var ev := InputEventScreenTouch.new()
				ev.index = i
				ev.pressed = pulsado
				ev.position = _a_ventana(b, p)
				Input.parse_input_event(ev)
			var arrastre := func(i: int, p: Vector2, rel: Vector2) -> void:
				var ev := InputEventScreenDrag.new()
				ev.index = i
				ev.position = _a_ventana(b, p)
				ev.relative = rel * _escala_ventana(b)
				Input.parse_input_event(ev)
			Captura.acciones[29] = func() -> void:
				datos.s = _pantalla(b)
				print("TACTIL pantalla=", datos.s, " controles=", Entrada._capa_tactil._lienzo.size)
			Captura.acciones[30] = func() -> void:
				print("TACTIL activo=", Entrada.tactil)
				datos.pos = b.jugador.global_position
				dedo.call(0, Vector2(200, 560), true)
			Captura.acciones[32] = func() -> void: arrastre.call(0, Vector2(200, 470), Vector2(0, -90))
			Captura.acciones[70] = func() -> void:
				print("TACTIL andar: metros=", snappedf(b.jugador.global_position.distance_to(datos.pos), 0.01), " (", Input.get_action_strength("mover_adelante"), ")")
				arrastre.call(0, Vector2(200, 468), Vector2(0, -2))
			Captura.acciones[90] = func() -> void:
				dedo.call(0, Vector2(200, 468), false)
				datos.giro = b.jugador.rotation.y
				dedo.call(1, Vector2(650, 200), true)
			for k in range(92, 100):
				Captura.acciones[k] = func() -> void: arrastre.call(1, Vector2(650 + (k - 91) * 15, 200), Vector2(15, 0))
			Captura.acciones[102] = func() -> void:
				dedo.call(1, Vector2(770, 200), false)
				print("TACTIL mirar: giro=", snappedf(rad_to_deg(b.jugador.rotation.y - datos.giro), 0.1), " grados")
			Captura.acciones[130] = func() -> void: dedo.call(2, Vector2(datos.s.x - 266, 62), true)
			Captura.acciones[132] = func() -> void: dedo.call(2, Vector2(datos.s.x - 266, 62), false)
			Captura.acciones[150] = func() -> void:
				print("TACTIL pausa: menu=", b._menu != null, " pausado=", b.get_tree().paused)
				dedo.call(3, Vector2(datos.s.x - 52, 52), true)
			Captura.acciones[152] = func() -> void: dedo.call(3, Vector2(datos.s.x - 52, 52), false)
			Captura.acciones[170] = func() -> void:
				print("TACTIL X: menu=", b._menu != null, " pausado=", b.get_tree().paused)
				_ante_p1(b)
				dedo.call(0, Vector2(200, 560), true)
			Captura.acciones[172] = func() -> void: arrastre.call(0, Vector2(200, 470), Vector2(0, -90))
			Captura.acciones[300] = func() -> void: dedo.call(0, Vector2(200, 470), false)
			for k in range(302, 700, 6):
				Captura.acciones[k] = func() -> void:
					if b.pelea == null:
						return
					var bt := Vector2(datos.s.x - 115, datos.s.y - 120) if k % 12 == 2 else Vector2(datos.s.x - 280, datos.s.y - 92)
					if not datos.has("pelea"):
						datos.pelea = true
						print("TACTIL pelea: fase=", b.pelea.fase)
						b.jugador.golpe_acertado.connect(func(_o: Node, _d: float) -> void: datos.aciertos = int(datos.get("aciertos", 0)) + 1)
					if k < 560:
						dedo.call(4, bt, true)
					elif k == 560:
						print("TACTIL puños: fase=", b.pelea.fase, " aciertos=", datos.get("aciertos", 0))
						dedo.call(5, Vector2(datos.s.x - 150, datos.s.y - 285), true)
					elif k == 566:
						dedo.call(5, Vector2(datos.s.x - 150, datos.s.y - 285), false)
						print("TACTIL LENTO: lento=", Tiempo.lento, " concentrar=", Input.is_action_pressed("concentrar"))
						dedo.call(0, Vector2(200, 500), true)
					elif k == 572:
						arrastre.call(0, Vector2(110, 500), Vector2(-90, 0))
					elif k == 578:
						print("TACTIL esquiva: izquierda=", Input.is_action_pressed("mover_izquierda"), " lento=", Tiempo.lento)
					elif k == 590:
						dedo.call(0, Vector2(110, 500), false)
						dedo.call(5, Vector2(datos.s.x - 150, datos.s.y - 285), true)
					elif k == 596:
						dedo.call(5, Vector2(datos.s.x - 150, datos.s.y - 285), false)
						print("TACTIL LENTO otra vez: lento=", Tiempo.lento, " concentrar=", Input.is_action_pressed("concentrar"))
				Captura.acciones[k + 2] = func() -> void:
					if b.pelea != null and k < 560:
						var bt := Vector2(datos.s.x - 115, datos.s.y - 120) if k % 12 == 2 else Vector2(datos.s.x - 280, datos.s.y - 92)
						dedo.call(4, bt, false)
		"llegada":
			# La llegada a un barrio por primera vez: cartel, regla y mensaje.
			Captura.acciones[30] = func() -> void:
				Partida.d.tutoriales.erase("msg_" + b.id)
				b._primera_visita()
				b._mensaje(b.id)
		"telefono":
			# El móvil: un mensaje del entrenador (capturar ~80, 140, 260).
			Captura.acciones[60] = func() -> void:
				b.hud.telefono.recibir("MSG_TRAS_FANTASMA")
			# Una ayuda en mitad del mensaje: lo corta y el mensaje vuelve después.
			Captura.acciones[200] = func() -> void:
				b.hud.mostrar_tutorial(b.tr("TUTORIAL_COMER") % Ajustes.nombre_tecla("comer"), 4.0)
		"monitor":
			# Cada 60 fotogramas: fps, tiempos y llamadas de dibujo (para la
			# versión web). Empieza la pelea sola si hay presentación.
			for k in range(61, 3000, 60):
				Captura.acciones[k] = func() -> void:
					if b.pelea and b.pelea.fase == "presentacion":
						b.pelea.empezar_tras_presentacion()
					print("REND fps=", Engine.get_frames_per_second(),
						" proceso_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1),
						" fisica_ms=", snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1),
						" dibujos=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
						" objetos=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
						" nodos=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		"matones":
			# Superhéroes: los cinco matones, de uno en uno (extras), contra el
			# bot sin morir. Cuenta cuántas veces usa cada uno su ataque.
			Captura.acciones[30] = func() -> void:
				_ante_p1(b)
				Input.action_press("mover_adelante")
			Captura.acciones[160] = func() -> void: Input.action_release("mover_adelante")
			for k in range(161, 900, 20):
				Captura.acciones[k] = func() -> void:
					if b.pelea and b.pelea.fase == "presentacion":
						b.pelea.empezar_tras_presentacion()
			if Captura.argumento("bot", "1") == "1":
				_bot(b, 600)
			# --tipos=a,b (si no, los cinco matones del barrio)
			var tipos_m: Array = Array(Captura.argumento("tipos", "").split(",", false))
			if tipos_m.is_empty():
				tipos_m = b.cfg.get_value("personajes", "matones")
			var campo := {"rayas": "lanzadas", "verde": "golpes_fuertes", "capa": "vuelos", "pasamontanas": "sorpresas", "pasamontanas_rojo": "empujones",
				"sin_cabeza": "cabezas_lanzadas", "vecina": "empujados", "ascensor": "apariciones", "armadura_vacia": "piezas_caidas", "forzudo": "pesas_lanzadas"}
			var cuenta := {}
			var cada := int(Captura.argumento("cada", "700"))
			for i in tipos_m.size():
				var t: String = tipos_m[i]
				Captura.acciones[701 + i * cada] = func() -> void:
					var p := b.pelea
					if p == null:
						return
					for e in p.enemigos_activos():
						e.queue_free()
					p.aterrizajes = null
					var e := p.crear_extra(t, p.centro + Vector3(2.5, 0, 0))
					e.en_combate = true
					print("MATON ", t, " entra")
			for k in range(703, 701 + tipos_m.size() * cada, 10):
				Captura.acciones[k] = func() -> void:
					var p := b.pelea
					if p == null:
						return
					b.jugador.r.vida = 100.0
					for e in p.enemigos_activos():
						e.vida = maxf(e.vida, 30.0)
						if campo.has(e.tipo):
							cuenta[e.tipo] = maxi(int(cuenta.get(e.tipo, 0)), int(e.get(campo[e.tipo])))
						if e is EnemigoVecina:
							cuenta["vecina_gritos"] = maxi(int(cuenta.get("vecina_gritos", 0)), (e as EnemigoVecina).gritos)
							cuenta["vecina_empuje_m"] = maxf(float(cuenta.get("vecina_empuje_m", 0.0)), snappedf((e as EnemigoVecina).ultimo_empuje, 0.01))
						if e is EnemigoAscensor:
							cuenta["ascensor_en_pared"] = (e as EnemigoAscensor).en_pared
							cuenta["ascensor_descartados"] = (e as EnemigoAscensor).descartados
			Captura.acciones[701 + tipos_m.size() * cada] = func() -> void:
				print("MATONES: ataques propios=", cuenta, " vida=", b.jugador.r.vida)
				if Transparencia.veces_solido > 0:
					var mn := 99.0
					for x in Transparencia.ventanas:
						mn = minf(mn, x)
					print("FANTASMAS: veces_solido=", Transparencia.veces_solido, " ventanas=", Transparencia.ventanas.size(), " min=", snappedf(mn, 0.01), " atravesados=", Transparencia.atravesados, " golpes_en_solido=", Transparencia.golpes_en_solido)
		"aterrizaje":
			# Superhéroes: caídas desde el cielo. La primera (de la pelea) con
			# el jugador quieto debajo: le da. Las siguientes (extras con F6),
			# con el jugador saliendo andando de la sombra en cuanto la ve
			# (cada vez desde un sitio distinto, también pegado al borde).
			# Al final cuenta las caídas, los aciertos y el contador.
			Captura.acciones[30] = func() -> void:
				_ante_p1(b)
				Input.action_press("mover_adelante")
			Captura.acciones[160] = func() -> void: Input.action_release("mover_adelante")
			for k in range(161, 900, 20):
				Captura.acciones[k] = func() -> void:
					if b.pelea and b.pelea.fase == "presentacion":
						print("ATERRIZAJE: en la pelea ", b.pelea.enemigos.size() + b.pelea.cola.size() + (b.pelea.aterrizajes.faltan() if b.pelea.aterrizajes else 0), " matones, de ellos por el aire ", b.pelea.aterrizajes.faltan() if b.pelea.aterrizajes else 0)
						b.pelea.empezar_tras_presentacion()
			var estado := {"n": 0, "huyendo": false, "vida": 100.0}
			for k in range(120, 6000, 2):
				Captura.acciones[k] = func() -> void:
					var p := b.pelea
					if p == null or p.fase != "pelea" or p.aterrizajes == null:
						return
					for e in p.enemigos_activos():
						e.descanso = 99.0
						e.tiene_turno = false
					var at := p.aterrizajes
					var j := b.jugador
					if not at.cayendo.is_empty():
						if at.avisos.size() >= 2 and not estado.huyendo:
							# Sale andando de la sombra, en dirección contraria.
							estado.huyendo = true
							var lejos: Vector3 = j.global_position - (at.cayendo.pos as Vector3)
							lejos.y = 0
							if lejos.length() < 0.05:
								lejos = j.global_basis.x
							# Pegado al borde y huyendo hacia fuera: sale de lado.
							var radial: Vector3 = j.global_position - p.centro
							radial.y = 0
							if radial.length() > p.radio - 1.6 and lejos.normalized().dot(radial.normalized()) > 0.3:
								var lado := Vector3(-radial.z, 0, radial.x)
								lejos = lado if lado.dot(lejos) >= 0.0 else -lado
							j.rotation.y = atan2(-lejos.x, -lejos.z)
							Input.action_press("mover_adelante")
						return
					if estado.huyendo:
						estado.huyendo = false
						Input.action_release("mover_adelante")
						var av: Dictionary = at.avisos[at.avisos.size() - 1]
						print("CAIDA %d: distancia al empezar=%.2f al caer=%.2f radio=%.2f vida=%.0f" % [at.avisos.size(), av.distancia_al_empezar, av.distancia_al_caer, Numeros.f("aterrizaje", "radio"), j.r.vida])
					elif at.avisos.size() == 1 and estado.n == 0:
						estado.n = 1
						var av: Dictionary = at.avisos[0]
						print("CAIDA 1 (quieto): distancia al caer=%.2f vida=%.0f (de 100)" % [av.distancia_al_caer, j.r.vida])
						# Con la rodilla en el suelo, un golpe flojo lo tumba.
						for e in p.enemigos_activos():
							if e.estado == "rodilla":
								var v0: float = e.vida
								e.recibir_golpe(5.0, j, "normal")
								print("RODILLA: vida antes=", v0, " golpe=5 muerto=", e.vida <= 0.0, " estado=", e.estado)
					# Siguiente: cada vez desde otro sitio de la arena.
					if at.pendientes.is_empty() and at.caidos < 7 and at.cayendo.is_empty() and at.caidos >= 1:
						var a := at.caidos * 2.1
						var r := p.radio * (0.2 + 0.13 * at.caidos)
						j.global_position = p.centro + Vector3(sin(a), 0, cos(a)) * minf(r, p.radio - 0.2) + Vector3(0, 0.05, 0)
						j.r.vida = 100.0
						p.provocar("regla")
			Captura.acciones[int(Captura.argumento("fin", "2400"))] = func() -> void:
				var at := b.pelea.aterrizajes if b.pelea else null
				if at:
					print("ATERRIZAJE FIN: caidos=", at.caidos, " le dieron=", at.aciertos_jugador, " esquivados=", at.esquivados, " en la arena=", b.pelea.enemigos_activos().size(), " quedan=", Barrios.matones_restantes(b.id).size())
		"menus":
			Captura.acciones[30] = func() -> void:
				Partida.d.dinero = 120
				Partida.d.comida = ["mala", "buena", "buena", "muy_buena"]
				Partida.d.tecnicas = ["gancho_al_cielo"]
				Partida.anadir_guantes("cristal", 14, false)
				for k in 60:
					b.minimapa.descubrir(Vector3(randf_range(0, b.plano.limites.size.x), 0, randf_range(0, b.plano.limites.size.y)))
				b._alternar_mapa()
			Captura.acciones[60] = func() -> void: b._alternar_mapa()
			Captura.acciones[62] = func() -> void: b._abrir_inventario()
			Captura.acciones[90] = func() -> void: b._cerrar_menu()
			Captura.acciones[92] = func() -> void: b._abrir_pausa()
			Captura.acciones[120] = func() -> void:
				var mp: Node = b.get_node_or_null("Marco/MenuPausa")
				for n in b.find_children("*", "MenuPausa", true, false):
					n._opciones()
			Captura.acciones[150] = func() -> void:
				b._cerrar_menu()
				# Caja rompible (escondida del callejón)
				var e: Vector3 = b.sitios.escondidos[0]
				var hacia_puesto: Vector3 = b.cfg.get_value("mapa", "puesto")
				var desde: Vector3 = e + (hacia_puesto - e).normalized() * 1.2
				b.jugador.global_position = desde + Vector3(0, 0.05, 0)
				var d: Vector3 = e - desde
				b.jugador.rotation.y = atan2(-d.x, -d.z)
			for k in range(160, 260, 9):
				Captura.acciones[k] = func() -> void: b.jugador._punetazo("i" if k % 2 == 0 else "d")
			Captura.acciones[300] = func() -> void:
				print("MENUS: dinero=", Partida.d.dinero, " comida=", Partida.d.comida, " rotos=", Partida.barrio(b.id).get("objetos_rotos", []))


## Estadísticas de Jubilados y Cayetano para el informe del bot.
static func _info_extra(b: Barrio, p: Pelea) -> String:
	var s := ""
	if p.jefe is EnemigoCampeon:
		var c := p.jefe as EnemigoCampeon
		s += " campeon: gigante=" + str(c.gigante) + " fase=" + str(c.fase_gigante) + " est=" + c.estado + " esq=" + str(c.golpes_esquivados) \
			+ " acert=" + str(c.golpes_acertados) + " recibe=" + str(c.golpes_recibidos_gigante) + " combos=" + str(c.combos_hechos) \
			+ " conc_fin_combo=" + str(c.combos_concentracion) + " fallos_combo=" + str(c.combos_fallos) + " conc=" + str(int(b.jugador.r.concentracion))
	if p.jefe is EnemigoCasa:
		var c := p.jefe as EnemigoCasa
		s += " casa: portazos=" + str(c.portazos) + " lamparazos=" + str(c.lamparazos) + " esq=" + str(c.esquivados) + " acert=" + str(c.aciertos) + " golpes=" + str(c.golpes_recibidos) + " partes=" + str(c.partes.size())
	if p.jefe is EnemigoMedium:
		s += " velas=" + str((p.jefe as EnemigoMedium).velas_lanzadas) + " mesazos=" + str((p.jefe as EnemigoMedium).mesazos)
		if p.jefe.maestria:
			s += " fase=" + str(p.jefe.maestria.fase)
	var extras := 0
	var dent := 0
	for e in p.enemigos_activos():
		if e.extra:
			extras += 1
		if e is EnemigoDentadura:
			dent += 1
			s += " [dent " + e.estado + " d=" + str(snappedf(e.global_position.distance_to(b.jugador.global_position), 0.1)) + " v=" + str(int(e.vida)) + " c=" + str(e.en_combate) + "]"
	if p.dentaduras_soltadas > 0 or dent > 0:
		s += " dentaduras=" + str(p.dentaduras_soltadas) + " vivas=" + str(dent)
	if extras > 0:
		s += " extras=" + str(extras)
	if p.boina:
		s += " boina=" + str(p.boina.caidas) + "/" + str(p.boina.limpiadas_agitando + p.boina.limpiadas_tecla + p.boina.solas)
	if p.jefe and is_instance_valid(p.jefe) and p.jefe is EnemigoCosturera:
		var c := p.jefe as EnemigoCosturera
		s += " tejidos=" + str(c.tejidos) + " pinchazos=" + str(c.pinchazos) + " clavadas=" + str(c.clavadas)
	if p.curado_caramelos > 0.0:
		s += " caramelos=" + str(snappedf(p.curado_caramelos, 0.01))
	if b.jugador.atados > 0:
		s += " atados=" + str(b.jugador.atados)
	if p.billetes:
		var bi: Billetes = p.billetes
		s += " billetes=" + str(bi.lanzados) + "/golpeados=" + str(bi.golpeados) + "/levantados=" + str(bi.levantados)
	if p.toro:
		s += " toro=" + p.toro._estado + " embestidas=" + str(p.toro.embestidas) + " esq=" + str(p.toro.esquivadas) + " acert=" + str(p.toro.aciertos) + " arrollados=" + str(p.toro.arrollados) + " sin_aviso=" + str(p.toro.sin_aviso)
	if p.jefe and is_instance_valid(p.jefe) and p.jefe.maestria:
		var m: Maestria = p.jefe.maestria
		s += " fase=" + str(m.fase) + " guardia=" + str(snappedf(m.guardia, 0.01)) + " bloqueos=" + str(m.bloqueos) + " respuestas=" + str(m.respuestas) + " roturas=" + str(m.roturas) + " series=" + str(m.series_largas)
	if p.jefe and is_instance_valid(p.jefe) and p.jefe is EnemigoTorero:
		s += " capotazos=" + str((p.jefe as EnemigoTorero).capotazos)
	if p.jefe and is_instance_valid(p.jefe) and p.jefe is EnemigoMorado:
		var mo := p.jefe as EnemigoMorado
		s += " armadura=" + str(mo.piezas_sanas()) + "/" + str(mo.piezas_total()) + " rotas=" + str(mo.rotas) + " parados=" + str(mo.golpes_parados) + " rapidez=" + str(snappedf(mo._rapidez(), 0.01))
	if p.jefe and is_instance_valid(p.jefe) and p.jefe is EnemigoCalvo:
		s += " piedras=" + str((p.jefe as EnemigoCalvo).lanzadas_piedras)
	if p.aterrizajes:
		s += " caidas=" + str(p.aterrizajes.caidos) + "/faltan=" + str(p.aterrizajes.faltan()) + " le_dieron=" + str(p.aterrizajes.aciertos_jugador)
	var cuenta := {}
	for e in p.enemigos_activos():
		for clase: String in ["EnemigoRayas:lanzadas", "EnemigoVerde:golpes_fuertes", "EnemigoCapa:vuelos", "EnemigoPasamontanas:sorpresas", "EnemigoPasamontanasRojo:empujones"]:
			var t: PackedStringArray = clase.split(":")
			if e.get(t[1]) != null and int(e.get(t[1])) > 0:
				cuenta[e.tipo + "." + t[1]] = int(cuenta.get(e.tipo + "." + t[1], 0)) + int(e.get(t[1]))
	if not cuenta.is_empty():
		s += " ataques=" + str(cuenta)
	if MartilloVolador.lanzados > 0:
		s += " martillos=" + str(MartilloVolador.lanzados) + "/vueltos=" + str(MartilloVolador.vueltos) + "/en_vuelo=" + str(MartilloVolador.en_vuelo) + "/ida=" + str(MartilloVolador.golpes_ida) + "/vuelta=" + str(MartilloVolador.golpes_vuelta)
	s += " vencidos=" + str(p.vencidos_matones)
	return s


## Delante del jefe, a 5 m de su sitio (desde el lado del inicio).
static func _ante_jefe(b: Barrio) -> void:
	var c: Vector3 = b.cfg.get_value("mapa", "jefe")
	var desde: Vector3 = b.cfg.get_value("mapa", "inicio")
	var d := (desde - c)
	d.y = 0
	d = d.normalized()
	b.jugador.global_position = c + d * 5.0 + Vector3(0, 0.05, 0)
	b.jugador.rotation.y = atan2(d.x, d.z)


## A 10 m del primer punto de pelea, mirando hacia él (luego anda).
static func _ante_p1(b: Barrio) -> void:
	var c: Vector3 = b.puntos.values()[0].pos
	var id_p := Captura.argumento("punto", "")  # --punto=f2: otro punto de pelea
	if id_p != "" and b.puntos.has(id_p):
		c = b.puntos[id_p].pos
	var desde: Vector3 = b.cfg.get_value("mapa", "inicio")
	var d := (desde - c)
	d.y = 0
	d = d.normalized()
	b.jugador.global_position = c + d * 9.0 + Vector3(0, 0.05, 0)
	b.jugador.rotation.y = atan2(d.x, d.z)


## Va al punto p1, ve la presentación, pelea con un bot que esquiva y
## contraataca (gana) o se queda quieto (pierde).
static func _punto(b: Barrio, ganar: bool) -> void:
	Captura.acciones[30] = func() -> void:
		_ante_p1(b)
		Input.action_press("mover_adelante")
	Captura.acciones[160] = func() -> void: Input.action_release("mover_adelante")
	for k in range(481, 1500, 30):
		Captura.acciones[k] = func() -> void:
			if b.pelea and b.pelea.fase == "presentacion":
				print("PRESENTACION: fase=", b.pelea.fase, " enemigos=", b.pelea.enemigos.size())
				b.pelea.empezar_tras_presentacion()
	Captura.acciones[25] = func() -> void:
		Partida.d.dinero = 100
		var gu := Captura.argumento("guantes", "")  # --guantes=derecho,izquierdo
		if gu != "":
			var par := gu.split(",")
			Partida.d.guantes = {"d": par[0], "i": par[1] if par.size() > 1 else par[0]}
			b.jugador.punos.poner_estilo("d", par[0])
			b.jugador.punos.poner_estilo("i", par[1] if par.size() > 1 else par[0])
	if Captura.argumento("ver_manos", "0") == "1":
		# Fotogramas impares que no usan ni el bot (pares) ni la presentación.
		for k in range(543, 700, 4):
			var kk := k
			Captura.acciones[k] = func() -> void:
				var pu := b.jugador.punos
				print(kk, " MANOS: en_vuelo=", MartilloVolador.en_vuelo, " fuera=", pu._fuera, " d_vacia=", pu.guante.d.mesh == ModelosObjetos.puno_fp(pu._aspecto, true), " i_vacia=", pu.guante.i.mesh == ModelosObjetos.puno_fp(pu._aspecto, false))
	if not ganar:
		Captura.acciones[491] = func() -> void: b.jugador.r.vida = 9.0
	else:
		_bot(b, 482)
	Captura.acciones[int(Captura.argumento("fin", "3990"))] = func() -> void:
		var bd := Partida.barrio(b.id)
		if MartilloVolador.lanzados > 0:
			print("MARTILLO: lanzados=", MartilloVolador.lanzados, " vueltos=", MartilloVolador.vueltos, " en_vuelo=", MartilloVolador.en_vuelo, " golpes_ida=", MartilloVolador.golpes_ida, " golpes_vuelta=", MartilloVolador.golpes_vuelta, " manos_libres=", not b.jugador.punos._fuera.d and not b.jugador.punos._fuera.i)
		if b.jugador.cornadas > 0:
			print("CUERNOS: cornadas=", b.jugador.cornadas, " lanzados=", b.jugador.lanzados_cuernos, " clavados=", b.jugador.cuernos_clavados)
		if Transparencia.veces_solido > 0:
			var v := Transparencia.ventanas
			var mn := 99.0
			var suma := 0.0
			for x in v:
				mn = minf(mn, x)
				suma += x
			print("FANTASMAS: veces_solido=", Transparencia.veces_solido, " ventanas=", v.size(), " min=", snappedf(mn, 0.01), " media=", snappedf(suma / maxf(v.size(), 1), 0.01), " atravesados=", Transparencia.atravesados, " golpes_en_solido=", Transparencia.golpes_en_solido)
		print("FIN: ganadas=", bd.peleas_ganadas, " dinero=", Partida.d.dinero, " vida=", b.jugador.r.vida, " derrotas=", Partida.d.derrotas_seguidas, " en_curso=", Partida.d.pelea_en_curso, " quedan=", Barrios.matones_restantes(b.id).size())


## Bot que esquiva con cámara lenta y contraataca en los huecos.
static func _bot(b: Barrio, desde: int) -> void:
	for k in range(desde, 12000, 2):
		Captura.acciones[k] = func() -> void:
			if not is_instance_valid(b):
				return
			var j := b.jugador
			var p := b.pelea
			if p == null or p.fase != "pelea" or j.r.vida <= 0:
				return
			# Juega bien los amagos: no pulsa nada.
			var lista := p.ataques_pendientes().filter(func(a: Ataque) -> bool: return not a.amago)
			if not lista.is_empty():
				Input.action_press("concentrar")
				if Tiempo.lento:
					j._esquivar(lista[0].tecla)
				return
			Input.action_release("concentrar")
			# Sale de las sombras rojas (Obras)
			if p.caida and p.caida.jugador_dentro():
				for sm in p.caida.sombras:
					var fuera: Vector3 = j.global_position - sm.pos
					fuera.y = 0
					if fuera.length() < 1.8:
						j.global_position += (fuera.normalized() if fuera.length() > 0.05 else Vector3.RIGHT) * 0.12
				return
			var obj: Enemigo = null
			var casa: EnemigoCasa = null
			for e in p.enemigos_activos():
				if e is EnemigoCasa:
					casa = e
					continue
				if obj == null or e.global_position.distance_to(j.global_position) < obj.global_position.distance_to(j.global_position):
					obj = e
			# Casa Encantada: si no hay nadie cerca, a pegar a la pared más cercana.
			if casa and (obj == null or obj.global_position.distance_to(j.global_position) > 2.6):
				var parte: ParteCasa = null
				for pc in casa.partes:
					if pc.se_puede_golpear() and (parte == null or pc.global_position.distance_to(j.global_position) < parte.global_position.distance_to(j.global_position)):
						parte = pc
				if parte:
					var dp: Vector3 = parte.global_position - j.global_position
					dp.y = 0
					j.rotation.y = lerp_angle(j.rotation.y, atan2(-dp.x, -dp.z), 0.5)
					if dp.length() > 1.4 + parte.radio_golpe:
						j.global_position += dp.normalized() * 0.1
					elif j.r.energia > 20:
						j._punetazo("i" if k % 4 == 0 else "d")
					return
			# Grúa: si no hay nadie cerca, a por la puerta.
			if p.grua and p.fase_jefe == "grua" and p.grua.puerta.se_puede_golpear() and (obj == null or obj.global_position.distance_to(j.global_position) > 2.6):
				var dp: Vector3 = p.grua.puerta.global_position - j.global_position
				dp.y = 0
				j.rotation.y = lerp_angle(j.rotation.y, atan2(-dp.x, -dp.z), 0.5)
				if dp.length() > 1.5:
					j.global_position += dp.normalized() * 0.1
				elif j.r.energia > 20:
					j._punetazo("i" if k % 4 == 0 else "d")
				return
			if obj == null:
				return
			var d: Vector3 = obj.global_position - j.global_position
			j.rotation.y = lerp_angle(j.rotation.y, atan2(-d.x, -d.z), 0.5)
			# Al Tapón se le pega mirando hacia abajo.
			# (y a las dentaduras).
			j.cabeza.rotation.x = deg_to_rad(-35.0) if (obj is EnemigoTapon or obj is EnemigoDentadura) else 0.0
			var vulnerable: bool = obj.estado in ["recuperar", "aturdido", "caido_solo", "dormido", "limpiandose", "clavado", "tejer", "capa", "peinarse"] or (obj.estado == "rondar" and j.r.energia > 60)
			var cerca := 1.7
			if obj is EnemigoCampeon and (obj as EnemigoCampeon).gigante:
				vulnerable = obj.se_puede_golpear()
				cerca = obj.radio_golpe + 0.6
			if j._contraataque > 0.0 or vulnerable:
				if d.length() > cerca:
					j.global_position += d.normalized() * 0.12
				elif j.r.energia > 20:
					j._punetazo("i" if k % 4 == 0 else "d")



## Movimientos de ratón (en píxeles, uno por fotograma) que dibujan una forma.
static func forma_raton(forma: String) -> Array:
	var pts: Array = []
	match forma:
		"arriba":
			for k in 16:
				pts.append(Vector2(0, -12))
		"abajo":
			for k in 16:
				pts.append(Vector2(0, 12))
		"lado", "derecha":
			for k in 16:
				pts.append(Vector2(12, 0))
		"izquierda":
			for k in 16:
				pts.append(Vector2(-12, 0))
		"u", "u_invertida":
			var s := 1.0 if forma == "u" else -1.0
			var prev := Vector2(-80, 0)
			for k in range(1, 31):
				var ang := PI * float(k) / 30.0
				var q := Vector2(-cos(ang) * 80.0, s * sin(ang) * 110.0)
				pts.append(q - prev)
				prev = q
		"ocho":
			var prev := Vector2(0, -110)
			for k in range(1, 61):
				var t := TAU * float(k) / 60.0
				var q := Vector2(sin(2.0 * t) * 55.0, -cos(t) * 110.0)
				pts.append(q - prev)
				prev = q
		"zigzag":
			# Cuatro tramos de izquierda a derecha, empezando hacia abajo.
			for tramo in 4:
				var bajar := 1.0 if tramo % 2 == 0 else -1.0
				for k in 8:
					pts.append(Vector2(7.0, bajar * 14.0))
		"estrella":
			# Estrella de cinco puntas y su círculo, de un trazo, despacio (6 s,
			# como a mano) y algo torcida: empieza en la punta de arriba.
			var ruta: Array[Vector2] = []
			for k in 6:
				var a := -PI / 2.0 + TAU * ((2 * k) % 5) / 5.0 + 0.12
				ruta.append(Vector2(cos(a) * 120.0, sin(a) * 105.0))
			for k in range(1, 41):
				var a := -PI / 2.0 + 0.12 + TAU * k / 40.0
				ruta.append(Vector2(cos(a) * 128.0, sin(a) * 112.0))
			var largo := 0.0
			for k in range(1, ruta.size()):
				largo += ruta[k].distance_to(ruta[k - 1])
			var pasos := int(Captura.argumento("fotogramas_dibujo", "360"))
			var paso := largo / pasos
			var prev := ruta[0]
			var pos := ruta[0]
			var k := 1
			while k < ruta.size() and pts.size() < pasos:
				var hasta := ruta[k]
				if pos.distance_to(hasta) <= paso:
					pos = hasta
					k += 1
					continue
				pos = pos + (hasta - pos).normalized() * paso
				pts.append(pos - prev)
				prev = pos
	return pts
