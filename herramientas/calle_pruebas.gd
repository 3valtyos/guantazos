extends Node
## Calle vacía de pruebas (paso 1 del orden de construcción):
## movimiento, cámara, puños y energía. Con --enemigo=tipo añade rivales
## para probar los pasos 2 a 5.

var jugador: Jugador
var hud: Hud
var marco: MarcoMundo
var mundo: Node3D
var pelea: Pelea


func _ready() -> void:
	Partida.nueva("Prueba", Captura.argumento("skin", "camarero"), "normal")
	Partida.d.guantes_puestos = true
	if Captura.argumento("cristal", "") == "1":
		Partida.d.guantes = {"d": "cristal", "i": "campeon"}
	var gu := Captura.argumento("guantes", "")  # --guantes=derecho,izquierdo
	if gu != "":
		var par := gu.split(",")
		Partida.d.guantes = {"d": par[0], "i": par[1] if par.size() > 1 else par[0]}
	Partida.aprender_tecnica("gancho_al_cielo")
	marco = MarcoMundo.new()
	add_child(marco)
	mundo = Node3D.new()
	mundo.name = "Mundo"
	marco.vista.add_child(mundo)
	Ambiente.crear(mundo)
	_calle()
	jugador = Jugador.new()
	mundo.add_child(jugador)
	jugador.global_position = Vector3(0, 0.05, 5)
	hud = Hud.new()
	add_child(hud)
	hud.jugador = jugador
	hud.marco = marco
	hud.bocadillos.camara = jugador.camara
	hud.bocadillos.marco = marco
	hud.conectar(jugador)
	hud.fijar_barrio("Calle de pruebas", 0)
	if not Captura.activa():
		Entrada.capturar(true)
	var enemigo := Captura.argumento("enemigo", "")
	if enemigo != "":
		var tipos := Array(enemigo.split(","))
		var p := Pelea.new()
		mundo.add_child(p)
		# --opciones=objetos_caen,arena... (reglas de los barrios)
		var op := {}
		for o in Captura.argumento("opciones", "").split(",", false):
			op[o] = true
		pelea = p
		p.configurar(jugador, hud, Vector3(0, 0, 4), 6.5, tipos, op)
		p.empezar_sin_presentacion()
	_guion()


func _calle() -> void:
	var mc := MallaCajas.new()
	mc.caja(Vector3(-40, -0.2, -60), Vector3(80, 0.2, 120), Color(0.3, 0.29, 0.31))
	for x in [-7.0, 5.0]:
		mc.caja(Vector3(x, 0, -60), Vector3(2.0, 0.15, 120), Color(0.62, 0.58, 0.55))
	for z in range(-50, 50, 4):
		mc.caja(Vector3(-0.1, 0, z), Vector3(0.2, 0.02, 2.0), Color(0.9, 0.88, 0.8))
	var k := 0
	for z in range(-50, 50, 9):
		Edificios.edificio(mc, -15.0, float(z), -7.0, float(z) + 9.0, 2 + (k % 3), ["e"], 100 + k)
		Edificios.edificio(mc, 7.0, float(z), 15.0, float(z) + 9.0, 2 + ((k + 1) % 3), ["o"], 200 + k)
		k += 1
	for z in range(-40, 40, 12):
		Edificios.farola(mc, Vector3(-6.4, 0, z))
		Edificios.farola(mc, Vector3(6.4, 0, z + 6))
	Edificios.arbol(mc, Vector3(-6.0, 0, -3), 4)
	Edificios.coche(mc, Vector3(3.2, 0, -9), true, 2)
	Edificios.banco(mc, Vector3(-6.8, 0.15, 2), true)
	mc.instancia(mundo)
	var suelo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(80, 0.2, 120)
	f.shape = b
	f.position.y = -0.1
	suelo.add_child(f)
	for x in [-11.0, 11.0]:
		var pf := CollisionShape3D.new()
		var pb := BoxShape3D.new()
		pb.size = Vector3(8, 20, 120)
		pf.shape = pb
		pf.position = Vector3(x, 10, 0)
		suelo.add_child(pf)
	mundo.add_child(suelo)
	for z in range(-40, 40, 12):
		Ambiente.luz(mundo, Vector3(-6.4, 3.9, z), Color(1, 0.75, 0.45), 1.2, 7.0)


## Acciones automáticas para las capturas de prueba.
func _guion() -> void:
	var g := Captura.argumento("guion", "")
	match g:
		"punos":
			Captura.acciones[20] = func() -> void: jugador._punetazo("d")
			Captura.acciones[23] = func() -> void: print("energia tras 1 golpe: ", jugador.r.energia)
			for k in 20:
				Captura.acciones[40 + k * 4] = func() -> void: jugador._punetazo("i" if k % 2 == 0 else "d")
			Captura.acciones[130] = func() -> void: print("energia tras spam: ", jugador.r.energia, " agotado=", jugador.r.agotado)
		"lento":
			Captura.acciones[100] = func() -> void: Input.action_press("concentrar")
			Captura.acciones[200] = func() -> void: Input.action_release("concentrar")
		"bordes":
			# Bordes rojos al venir un golpe; se quitan al pulsar Shift.
			var estado := {"visto": -1, "shift": -1}
			for k in range(31, 900, 2):
				Captura.acciones[k] = func() -> void:
					var ab: AvisoBordes = jugador.pelea.hud.aviso_bordes
					var hay: bool = not jugador.pelea.ataques_pendientes().is_empty()
					if hay and ab.visible and estado.visto < 0:
						estado.visto = k
						print("BORDES: visibles en ", k, " lento=", Tiempo.lento)
					if estado.visto > 0 and estado.shift < 0 and k >= estado.visto + 10:
						estado.shift = k
						Input.action_press("concentrar")
					if estado.shift > 0 and k == estado.shift + 10:
						print("BORDES: tras Shift visibles=", ab.visible, " lento=", Tiempo.lento, " ataques=", jugador.pelea.ataques_pendientes().size())
						Input.action_release("concentrar")
		"fallos":
			# Cada maniobra fallida en cámara lenta debe decir su razón.
			var vistas: Array[String] = []
			jugador.maniobra_fallida.connect(func(r: String) -> void:
				if vistas.is_empty() or vistas[vistas.size() - 1] != r:
					vistas.append(r))
			for e in get_tree().get_nodes_in_group("enemigo"):
				e.en_combate = false
				e.global_position = Vector3(0, 0, -2)
			Captura.acciones[40] = func() -> void: Input.action_press("concentrar")
			Captura.acciones[49] = func() -> void: print("ESQUIVA antes: pos=", jugador.global_position, " cabeza=", jugador.cabeza.position)
			Captura.acciones[57] = func() -> void: print("ESQUIVA durante: pos=", jugador.global_position, " cabeza=", jugador.cabeza.position)
			Captura.acciones[99] = func() -> void: print("ESQUIVA después: pos=", jugador.global_position, " cabeza=", jugador.cabeza.position)
			# Esquivar sin golpe
			Captura.acciones[50] = func() -> void: Input.action_press("mover_izquierda")
			Captura.acciones[52] = func() -> void: Input.action_release("mover_izquierda")
			# Mover el ratón sin clic en cámara lenta: no dibuja
			Captura.acciones[60] = func() -> void:
				for k in 6:
					jugador._trazo(Vector2(0, -25), 0.016, false)
				print("SIN CLIC: puntos=", jugador.trazo.puntos.size())
			# Trazo en zigzag: mal ejecutado
			Captura.acciones[70] = func() -> void:
				for k in 8:
					jugador._trazo(Vector2(30 if k % 2 == 0 else -30, -8), 0.016, true)
				jugador._trazo(Vector2.ZERO, 0.016, false)
			# Trazo recto hacia arriba sin saber técnicas
			Captura.acciones[100] = func() -> void:
				Partida.d.tecnicas = []
				Partida.d.tecnicas_equipadas = ["", "", ""]
				for k in 6:
					jugador._trazo(Vector2(0, -25), 0.016, true)
				jugador._trazo(Vector2.ZERO, 0.016, false)
			# Sabe la técnica pero no la tiene equipada
			Captura.acciones[130] = func() -> void:
				Partida.d.tecnicas = ["gancho_al_cielo"]
				for k in 6:
					jugador._trazo(Vector2(0, -25), 0.016, true)
				jugador._trazo(Vector2.ZERO, 0.016, false)
			# Equipada pero nadie al alcance (enemigos lejos)
			Captura.acciones[160] = func() -> void:
				Partida.d.tecnicas_equipadas = ["gancho_al_cielo", "", ""]
				for e in get_tree().get_nodes_in_group("enemigo"):
					e.global_position = Vector3(0, 0, -1.5) + Vector3(randf_range(-0.5, 0.5), 0, 0)
				jugador.global_position = Vector3(0, 0.05, 5.5)
				jugador.rotation.y = PI
				for k in 6:
					jugador._trazo(Vector2(0, -25), 0.016, true)
				jugador._trazo(Vector2.ZERO, 0.016, false)
			# Sin energía (mirando al enemigo, a tiro)
			Captura.acciones[190] = func() -> void:
				jugador.rotation.y = 0.0
				jugador.global_position = Vector3(0, 0.05, -0.2)
				jugador.r.energia = 5.0
				for k in 6:
					jugador._trazo(Vector2(0, -25), 0.016, true)
				jugador._trazo(Vector2.ZERO, 0.016, false)
			# Sin concentración
			Captura.acciones[220] = func() -> void: jugador.r.concentracion = 0.0
			Captura.acciones[260] = func() -> void:
				Input.action_release("concentrar")
				print("FALLOS: ", vistas)
		"esquivar":
			# Bot: pulsa Mayús cuando hay un golpe en camino y la tecla correcta.
			var bot := func() -> void: pass
			for k in range(60, 1200, 2):
				Captura.acciones[k] = func() -> void:
					var p: Pelea = jugador.pelea
					if p == null:
						return
					var lista := p.ataques_pendientes()
					if lista.is_empty():
						Input.action_release("concentrar")
						return
					Input.action_press("concentrar")
					if Tiempo.lento:
						jugador._esquivar(lista[0].tecla)
			Captura.acciones[1190] = func() -> void: print("vida tras esquivar todo: ", jugador.r.vida)
		"bueno":
			for f in range(100, 3590, 30):
				Captura.acciones[f + 1] = func() -> void:
					if is_instance_valid(pelea):
						for e in pelea.enemigos:
							if e is EnemigoPirata and is_instance_valid(e):
								Engine.set_meta("pirata", "garfios=%d enganches=%d" % [e.garfios, e.enganches])
			# Bot que juega bien: esquiva con cámara lenta y contraataca en el hueco.
			for k in range(40, 3600, 2):
				Captura.acciones[k] = func() -> void:
					var p: Pelea = jugador.pelea
					if p == null or jugador.r.vida <= 0:
						return
					var lista := p.ataques_pendientes()
					if not lista.is_empty():
						Input.action_press("concentrar")
						if Tiempo.lento:
							jugador._esquivar(lista[0].tecla)
						return
					Input.action_release("concentrar")
					var obj := jugador.buscar_objetivo(30.0, 180.0)
					if obj == null:
						return
					var d: Vector3 = obj.global_position - jugador.global_position
					jugador.rotation.y = lerp_angle(jugador.rotation.y, atan2(-d.x, -d.z), 0.5)
					var vulnerable: bool = obj.estado in ["recuperar", "aturdido", "caido_solo"] or (obj.estado == "rondar" and jugador.r.energia > 60)
					if jugador._contraataque > 0.0 or vulnerable:
						if d.length() > 1.7:
							jugador.global_position += d.normalized() * 0.12
						elif jugador.r.energia > 20:
							jugador._punetazo("i" if k % 4 == 0 else "d")
			Captura.acciones[3590] = func() -> void:
				var vivos := 0
				for e in get_tree().get_nodes_in_group("enemigo"):
					if e.estado != "ko" and not e.caido_del_todo:
						vivos += 1
				print("BUENO: vida jugador=", jugador.r.vida, " enemigos vivos=", vivos)
				if Engine.has_meta("pirata"):
					print("BUENO pirata: ", Engine.get_meta("pirata"))
		"arena":
			# Playa: cae, se limpia agitando, se va sola, no cae en cámara
			# lenta y se limpia con la tecla si está la opción.
			Captura.acciones[30] = func() -> void:
				for x in pelea.enemigos:
					x.cancelar_ataque()
					x.en_combate = false
				Ajustes.arena_con_tecla = false
			Captura.acciones[40] = func() -> void: pelea.arena.provocar("regla")
			Captura.acciones[72] = func() -> void: print("ARENA cae: en_pantalla=", pelea.arena.en_pantalla, " caidas=", pelea.arena.caidas)
			for k in range(80, 150):
				Captura.acciones[k] = func() -> void:
					var sentido := 1.0 if (k / 6) % 2 == 0 else -1.0
					jugador.rotation.y += 0.1 * sentido
			Captura.acciones[151] = func() -> void: print("ARENA agitar: en_pantalla=", pelea.arena.en_pantalla, " limpiadas_agitando=", pelea.arena.limpiadas_agitando)
			Captura.acciones[200] = func() -> void: pelea.arena.provocar("regla")
			Captura.acciones[520] = func() -> void: print("ARENA a los 5 s: en_pantalla=", pelea.arena.en_pantalla)
			Captura.acciones[600] = func() -> void: print("ARENA sola: en_pantalla=", pelea.arena.en_pantalla, " solas=", pelea.arena.solas)
			Captura.acciones[620] = func() -> void: Input.action_press("concentrar")
			Captura.acciones[640] = func() -> void:
				print("ARENA lento=", Tiempo.lento)
				pelea.arena.provocar("regla")
			Captura.acciones[700] = func() -> void:
				print("ARENA en lento: en_pantalla=", pelea.arena.en_pantalla, " caidas_en_lento=", pelea.arena.caidas_en_lento, " lento=", Tiempo.lento)
				Input.action_release("concentrar")
			Captura.acciones[720] = func() -> void:
				Ajustes.arena_con_tecla = true
				pelea.arena.provocar("regla")
			Captura.acciones[760] = func() -> void: Input.action_press("limpiar_arena")
			Captura.acciones[762] = func() -> void: Input.action_release("limpiar_arena")
			Captura.acciones[770] = func() -> void:
				print("ARENA tecla: en_pantalla=", pelea.arena.en_pantalla, " limpiadas_tecla=", pelea.arena.limpiadas_tecla)
				Ajustes.arena_con_tecla = false
			Captura.acciones[2600] = func() -> void:
				var a: ArenaOjos = pelea.arena
				print("ARENA total: caidas=", a.caidas, " agitando=", a.limpiadas_agitando, " tecla=", a.limpiadas_tecla, " solas=", a.solas, " en_lento=", a.caidas_en_lento, " en_pantalla=", a.en_pantalla)
		"ola":
			# La Ola: 4 puñetazos la cargan (15 + 4 × 3 = 27), se dibuja a la
			# derecha y aparta a los de delante 3 m a la derecha; luego otra a
			# la izquierda sin carga (15).
			Partida.aprender_tecnica("la_ola")
			var datos := {"antes": {}, "vida": {}}
			var foto := func() -> void:
				for e in pelea.enemigos:
					datos.antes[e] = e.global_position
					datos.vida[e] = e.vida
			var medir := func(nombre: String) -> void:
				var x: Vector3 = jugador.global_basis.x
				for e in pelea.enemigos:
					if not datos.antes.has(e):
						continue
					var d: Vector3 = e.global_position - datos.antes[e]
					print("OLA ", nombre, ": ", e.tipo, " apartado_derecha=", snappedf(d.dot(x), 0.01), " m, quitado=", snappedf(datos.vida[e] - e.vida, 0.1), " estado=", e.estado)
			Captura.acciones[30] = func() -> void:
				var k := 0
				for e in pelea.enemigos:
					e.cancelar_ataque()
					e.en_combate = false
					e.vida = 500.0
					e.global_position = jugador.global_position - jugador.global_basis.z * 2.0 + jugador.global_basis.x * (k - 1) * 0.9
					k += 1
			for k in 4:
				Captura.acciones[40 + k * 12] = func() -> void:
					var e: Enemigo = pelea.enemigos[1]
					var d: Vector3 = e.global_position - jugador.global_position
					jugador.rotation.y = atan2(-d.x, -d.z)
					jugador.r.energia = 100.0
					jugador._punetazo("i" if k % 2 == 0 else "d")
				Captura.acciones[47 + k * 12] = func() -> void:
					print("OLA puño ", k, ": vida central=", pelea.enemigos[1].vida, " carga=", jugador.carga_ola, " d=", snappedf((pelea.enemigos[1].global_position - jugador.global_position).length(), 0.01), " estado=", pelea.enemigos[1].estado)
			Captura.acciones[95] = func() -> void:
				print("OLA carga=", jugador.carga_ola, " tecnicas=", Partida.d.tecnicas_equipadas)
				for e in pelea.enemigos:
					e.en_combate = true
					e.descanso = 99.0
					e.global_position = jugador.global_position - jugador.global_basis.z * 2.0 + jugador.global_basis.x * (pelea.enemigos.find(e) - 1) * 0.9
				foto.call()
				jugador.r.energia = 100.0
				jugador.r.concentracion = 100.0
				Input.action_press("concentrar")
			Captura.acciones[99] = func() -> void: Input.action_press("punetazo_izquierdo")
			for k in range(101, 111):
				Captura.acciones[k] = func() -> void: Entrada._raton += Vector2(16, 1)
			Captura.acciones[112] = func() -> void: Input.action_release("punetazo_izquierdo")
			Captura.acciones[114] = func() -> void: Input.action_release("concentrar")
			Captura.acciones[175] = func() -> void:
				medir.call("derecha")
				print("OLA carga tras usarla=", jugador.carga_ola)
			Captura.acciones[200] = func() -> void:
				for e in pelea.enemigos:
					e.cancelar_ataque()
					e.descanso = 99.0
					e.global_position = jugador.global_position - jugador.global_basis.z * 2.0 + jugador.global_basis.x * (pelea.enemigos.find(e) - 1) * 0.9
					e.cambiar("rondar")
				foto.call()
				jugador.r.energia = 100.0
				jugador.r.concentracion = 100.0
				Input.action_press("concentrar")
			Captura.acciones[204] = func() -> void: Input.action_press("punetazo_izquierdo")
			for k in range(206, 216):
				Captura.acciones[k] = func() -> void: Entrada._raton += Vector2(-16, 1)
			Captura.acciones[217] = func() -> void: Input.action_release("punetazo_izquierdo")
			Captura.acciones[219] = func() -> void: Input.action_release("concentrar")
			Captura.acciones[280] = func() -> void: medir.call("izquierda")
		"loro":
			# El loro del pirata: 1) de frente, dos puñetazos y cae; 2) de lado,
			# el jugador se gira solo y se agacha (S) para esquivarlo.
			var d := {"loro": null}
			Captura.acciones[30] = func() -> void:
				var pir: EnemigoPirata = null
				for x in pelea.enemigos:
					if x is EnemigoPirata:
						pir = x
				for x in pelea.enemigos:
					x.cancelar_ataque()
					x.descanso = 999.0
				d.loro = pir.loro
				pir.loro.set_meta("forzar_lado", "frente")
				pir.loro.provocar("loro")
			for k in range(31, 400):
				Captura.acciones[k] = func() -> void:
					var l: LoroPirata = d.loro
					if l == null:
						return
					for x in pelea.enemigos:
						x.descanso = 999.0
					if l.estado == "aviso" and l.ataques == 1 and l.golpes < 2 and not jugador.punos.ocupada("d") and not jugador.punos.ocupada("i"):
						var off: Vector3 = l.global_position - jugador.global_position
						jugador.rotation.y = atan2(-off.x, -off.z)
						jugador.r.energia = 100.0
						jugador._punetazo("d" if l.golpes == 0 else "i")
						print("LORO frente: puñetazo con el loro a ", snappedf(Vector2(off.x, off.z).length(), 0.01), " m, golpes=", l.golpes)
			Captura.acciones[150] = func() -> void:
				var l: LoroPirata = d.loro
				print("LORO frente: estado=", l.estado, " tumbado=", l.tumbado, " golpes=", l.golpes, " aciertos_al_jugador=", l.aciertos, " vida_j=", jugador.r.vida)
				l.estado = "hombro"
				l.set_meta("forzar_lado", "lado")
				l.provocar("loro")
				d["giro0"] = jugador.rotation.y
			for k in range(151, 900):
				Captura.acciones[k] = func() -> void:
					var l: LoroPirata = d.loro
					if l.estado == "aviso" and not d.has("giro_aviso"):
						d["giro_aviso"] = jugador.rotation.y
						var off: Vector3 = l.global_position - jugador.global_position
						d["angulo_loro0"] = rad_to_deg((-jugador.global_basis.z).signed_angle_to(off * Vector3(1, 0, 1), Vector3.UP))
					if l.estado == "aviso" and not d.has("agachado") and l.ataque and pelea.reloj > l.ataque.t_impacto - 0.5:
						d["agachado"] = true
						var off: Vector3 = l.global_position - jugador.global_position
						d["angulo_loro1"] = rad_to_deg((-jugador.global_basis.z).signed_angle_to(off * Vector3(1, 0, 1), Vector3.UP))
						Input.action_press("concentrar")
					if d.has("agachado") and Tiempo.lento and not d.has("esquivo"):
						d["esquivo"] = true
						var lista := pelea.ataques_pendientes()
						d["tecla"] = lista[0].tecla if not lista.is_empty() else "?"
						jugador._esquivar(d.tecla)
					if d.has("esquivo") and l.estado != "aviso" and l.estado != "picado":
						Input.action_release("concentrar")
			Captura.acciones[900] = func() -> void:
				Input.action_release("concentrar")
				var l: LoroPirata = d.loro
				print("LORO lado: de_lado=", l.de_lado, " ángulo del loro al avisar=", snappedf(d.get("angulo_loro0", 999.0), 1), "º, medio segundo antes del picotazo=", snappedf(d.get("angulo_loro1", 999.0), 1), "º, tecla=", d.get("tecla", "-"), " esquivados=", l.esquivados, " aciertos=", l.aciertos, " vida_j=", jugador.r.vida)
		"cristal":
			# Guante de cristal a un golpe de romperse: se rompe, se pone otro
			# (unos 10 s) y la mano vuelve a pegar.
			var datos := {"roto": -1}
			Captura.acciones[30] = func() -> void:
				var e: Enemigo = pelea.enemigos[0]
				for x in pelea.enemigos:
					x.cancelar_ataque()
					x.en_combate = false
				var d: Vector3 = e.global_position - jugador.global_position
				jugador.rotation.y = atan2(-d.x, -d.z)
				jugador.global_position = e.global_position - d.normalized() * 1.4
				e.vida = 10000.0
				jugador._golpes_cristal.d = Guantes.golpes_para_romperse(Partida.d.guantes.d) - 1
			Captura.acciones[40] = func() -> void:
				jugador.r.energia = 100.0
				jugador._punetazo("d")
			for k in range(41, 800):
				Captura.acciones[k] = func() -> void:
					if datos.roto < 0 and jugador.punos.cambiando_guante("d"):
						datos.roto = k
						datos["ms"] = Time.get_ticks_msec()
						print("CRISTAL roto en el fotograma ", k, " estilo=", jugador.punos.estilo.d)
						var durs := []
						for t in jugador.punos._seq.d:
							durs.append(snappedf(t[2], 0.01))
						print("CRISTAL tramos pendientes=", durs, " actual=", jugador.punos._tramo.d.get("dur", -1))
					if datos.roto > 0 and not datos.has("libre") and not jugador.punos.ocupada("d"):
						datos["libre"] = k
						print("CRISTAL mano libre tras ", snappedf((Time.get_ticks_msec() - datos.ms) / 1000.0, 0.01), " s reales, estilo=", jugador.punos.estilo.d, " cambiando=", jugador.punos.cambiando_guante("d"))
					if k == 799:
						print("CRISTAL izquierda ocupada=", jugador.punos.ocupada("i"))
		"garfio":
			# Guantes de garfio: un matón quieto a 3,5 m (fuera del puñetazo).
			# El puño lo engancha y lo trae; la mano tarda 1 s en volver.
			var datos := {"t0": 0, "libre": -1}
			Captura.acciones[30] = func() -> void:
				for x in pelea.enemigos:
					x.cancelar_ataque()
					x.en_combate = false
				var e: Enemigo = pelea.enemigos[0]
				jugador.global_position = e.global_position - (-e.global_basis.z) * -3.5
				var d: Vector3 = e.global_position - jugador.global_position
				jugador.rotation.y = atan2(-d.x, -d.z)
				e.vida = 500.0
			Captura.acciones[40] = func() -> void:
				var e: Enemigo = pelea.enemigos[0]
				print("GARFIO antes: distancia=", snappedf((e.global_position - jugador.global_position).length(), 0.01), " vida=", e.vida)
				jugador.r.energia = 100.0
				e.en_combate = true
				e.descanso = 99.0
				jugador._punetazo("d")
				datos.t0 = Engine.get_physics_frames()
			for k in range(41, 200):
				Captura.acciones[k] = func() -> void:
					if k == 75:
						var e: Enemigo = pelea.enemigos[0]
						print("GARFIO tras el tirón: distancia=", snappedf((e.global_position - jugador.global_position).length(), 0.01), " estado=", e.estado)
					if datos.libre < 0 and datos.t0 > 0 and not jugador.punos.ocupada("d"):
						datos.libre = Engine.get_physics_frames() - datos.t0
			Captura.acciones[200] = func() -> void:
				var e: Enemigo = pelea.enemigos[0]
				print("GARFIO después: distancia=", snappedf((e.global_position - jugador.global_position).length(), 0.01), " vida=", e.vida, " (quitado ", 500.0 - e.vida, ") mano libre tras ", snappedf(datos.libre / 60.0, 0.01), " s")
		"guantes":
			# Golpea con la derecha a un matón quieto durante 5 s: cuántos
			# golpes salen y cuánto quitan con los guantes de --guantes.
			var datos := {"vida": 0.0, "golpes": 0}
			Captura.acciones[30] = func() -> void:
				var e: Enemigo = pelea.enemigos[0]
				for x in pelea.enemigos:
					x.cancelar_ataque()
					x.en_combate = false
				var d: Vector3 = e.global_position - jugador.global_position
				jugador.rotation.y = atan2(-d.x, -d.z)
				jugador.global_position = e.global_position - d.normalized() * 1.4
				e.vida = 10000.0
				datos.vida = e.vida
				jugador.punos.impacto.connect(func(_l: String) -> void: datos.golpes += 1)
			for k in range(40, 340, 2):
				Captura.acciones[k] = func() -> void:
					jugador.r.energia = 100.0
					jugador._punetazo("d")
			Captura.acciones[341] = func() -> void:
				var e: Enemigo = pelea.enemigos[0]
				print("GUANTES ", Partida.d.guantes.d, ": golpes=", datos.golpes, " dano_total=", datos.vida - e.vida, " por_golpe=", (datos.vida - e.vida) / maxf(datos.golpes, 1), " atados=", jugador.atados, " atado_ahora=", snappedf(e.atado, 0.1), " lana=", jugador.carga_lana)
		"clavo":
			# El Clavo deja al matón clavado (4 s; 1 s si es jefe o maestro) y,
			# si le cae un objeto mientras está clavado, se lo lleva.
			Partida.aprender_tecnica("clavo")
			var datos := {"t0": 0.0, "fin": -1.0, "vida": 0.0}
			Captura.acciones[30] = func() -> void:
				for e in pelea.enemigos:
					e.cancelar_ataque()
					e.en_combate = false
				if pelea.caida:
					pelea.caida.activa = false
				var e: Enemigo = pelea.enemigos[0]
				var d: Vector3 = e.global_position - jugador.global_position
				jugador.rotation.y = atan2(-d.x, -d.z)
				jugador.global_position = e.global_position - d.normalized() * 1.6
			Captura.acciones[45] = func() -> void:
				pelea.enemigos[0].en_combate = true
			Captura.acciones[50] = func() -> void: Input.action_press("concentrar")
			Captura.acciones[54] = func() -> void: Input.action_press("punetazo_izquierdo")
			for k in range(56, 66):
				Captura.acciones[k] = func() -> void: Entrada._raton += Vector2(1, 14)
			Captura.acciones[67] = func() -> void: Input.action_release("punetazo_izquierdo")
			Captura.acciones[70] = func() -> void: Input.action_release("concentrar")
			for k in range(68, 600):
				Captura.acciones[k] = func() -> void:
					var e: Enemigo = pelea.enemigos[0]
					if e.estado == "clavado" and datos.t0 == 0.0:
						datos.t0 = pelea.reloj
						print("CLAVO: clavado ", e.tipo, " vida=", e.vida, " (", e.vida_max, " - 20)")
						if pelea.caida:
							datos.vida = e.vida
							pelea.caida.soltar(e.global_position)
					elif e.estado != "clavado" and datos.t0 > 0.0 and datos.fin < 0.0:
						datos.fin = pelea.reloj
						print("CLAVO: suelto tras ", snappedf(datos.fin - datos.t0, 0.05), " s; el objeto le quitó ", datos.vida - e.vida if datos.vida > 0.0 else 0.0)
			Captura.acciones[600] = func() -> void:
				print("CLAVO: fin; t0=", datos.t0, " fin=", datos.fin, " tecnicas=", Partida.d.tecnicas_equipadas, " energia=", jugador.r.energia)
		"tecnica":
			Partida.aprender_tecnica("gancho_al_cielo")
			Captura.acciones[50] = func() -> void: Input.action_press("concentrar")
			Captura.acciones[54] = func() -> void: Input.action_press("punetazo_izquierdo")
			for k in range(56, 66):
				Captura.acciones[k] = func() -> void: Entrada._raton += Vector2(1, -14)
			Captura.acciones[67] = func() -> void: Input.action_release("punetazo_izquierdo")
			for k in [55, 66, 70, 75]:
				Captura.acciones[k] = func() -> void:
					for e in get_tree().get_nodes_in_group("enemigo"):
						var off: Vector3 = e.global_position - jugador.global_position
						print("TEC ", k, " d=", snappedf(off.length(), 0.01), " ang=", snappedf(rad_to_deg((-jugador.camara.global_basis.z).angle_to(off.normalized())), 1), " lento=", Tiempo.lento, " trazo=", jugador.trazo.puntos.size(), " ocupada=", jugador.punos.ocupada("d"), " meta=", jugador.punos.get_meta("tecnica", ""))
			for k in [90, 120, 160, 200]:
				Captura.acciones[k] = func() -> void:
					print("TECNICA ", k, ": energia=", jugador.r.energia, " vida jugador=", jugador.r.vida)
					for e in get_tree().get_nodes_in_group("enemigo"):
						print("TECNICA ", k, ": ", e.tipo, " estado=", e.estado, " vida=", e.vida, " y=", snappedf(e.global_position.y, 0.01))
			Captura.acciones[140] = func() -> void: Input.action_release("concentrar")
		"pasivo":
			# Jugador quieto que no se gira: nadie debe pegarle por la espalda sin empujar.
			var empujones := [0]
			Captura.acciones[30] = func() -> void:
				jugador.pelea.hud.radar.visible = true
			for k in range(31, 2400, 1):
				Captura.acciones[k] = func() -> void:
					for e in get_tree().get_nodes_in_group("enemigo"):
						if e.estado == "empujar" and e.t_estado < 0.02:
							empujones[0] += 1
			Captura.acciones[2390] = func() -> void:
				print("PASIVO: vida=", jugador.r.vida, " por_detras=", jugador.golpes_por_detras, " empujones=", empujones[0])
				for e in pelea.enemigos:
					if e is EnemigoPirata:
						print("PASIVO pirata: garfios=", e.garfios, " enganches=", e.enganches)
		"agarre":
			# Se deja agarrar y luego se suelta alternando clics.
			var soltado := [false]
			for k in range(30, 1500, 3):
				Captura.acciones[k] = func() -> void:
					if jugador.agarrado():
						jugador._clic_agarre("i" if k % 2 == 0 else "d")
						soltado[0] = true
			Captura.acciones[1490] = func() -> void:
				print("AGARRE: se ha soltado=", soltado[0], " agarrado ahora=", jugador.agarrado(), " vida=", jugador.r.vida)
		"spam":
			# Clics sin pensar contra el grupo: debe perder.
			for k in range(30, 3000, 3):
				Captura.acciones[k] = func() -> void:
					if jugador.r.vida <= 0 or jugador.pelea == null:
						return
					var obj := jugador.buscar_objetivo(30.0, 180.0)
					if obj:
						var d: Vector3 = obj.global_position - jugador.global_position
						jugador.rotation.y = atan2(-d.x, -d.z)
						if d.length() > 1.6:
							jugador.global_position += d.normalized() * 0.15
					jugador._punetazo("i" if k % 2 == 0 else "d")
			Captura.acciones[2990] = func() -> void:
				var vivos := 0
				var p = jugador.pelea
				for e in get_tree().get_nodes_in_group("enemigo"):
					if e.estado != "ko" and not e.caido_del_todo:
						vivos += 1
				print("SPAM: vida jugador=", jugador.r.vida, " enemigos vivos=", vivos)
		"caida":
			# Objetos que caen: sobre el jugador quieto (20), sobre un matón (30,
			# o 0 si es El del Casco) y sobre el jugador que se aparta (0).
			var v0 := [0.0, 0.0]
			Captura.acciones[30] = func() -> void:
				pelea.caida.activa = false
				for e in pelea.enemigos:
					e.cancelar_ataque()
					e.en_combate = false
				v0[0] = jugador.r.vida
				print("CAIDA: sombra puesta=", pelea.caida.soltar(jugador.global_position))
			Captura.acciones[100] = func() -> void: print("CAIDA: icono de casco activo=", hud.casco.activo)
			Captura.acciones[170] = func() -> void:
				print("CAIDA: jugador quieto pierde ", v0[0] - jugador.r.vida, " (debe ser 20)")
				var e: Enemigo = pelea.enemigos[0]
				v0[1] = e.vida
				pelea.caida.soltar(e.global_position)
			Captura.acciones[310] = func() -> void:
				var e: Enemigo = pelea.enemigos[0]
				print("CAIDA: ", e.tipo, " pierde ", v0[1] - e.vida)
				v0[0] = jugador.r.vida
				pelea.caida.soltar(jugador.global_position)
			Captura.acciones[330] = func() -> void: Input.action_press("mover_derecha")
			Captura.acciones[400] = func() -> void: Input.action_release("mover_derecha")
			Captura.acciones[460] = func() -> void:
				print("CAIDA: jugador que se aparta pierde ", v0[0] - jugador.r.vida, " (debe ser 0); dentro=", pelea.caida.jugador_dentro())
				pelea.caida.activa = true
			# Muchas a la vez: nunca más de 2 y siempre separadas
			var maximo := [0, 99.0]
			for k in range(470, 2400, 7):
				Captura.acciones[k] = func() -> void:
					pelea.caida.soltar()
					maximo[0] = maxi(maximo[0], pelea.caida.sombras.size())
					if pelea.caida.sombras.size() == 2:
						var a: Vector3 = pelea.caida.sombras[0].pos
						var b: Vector3 = pelea.caida.sombras[1].pos
						maximo[1] = minf(maximo[1], Vector2(a.x - b.x, a.z - b.z).length())
			Captura.acciones[2400] = func() -> void:
				print("CAIDA: maximo de sombras a la vez=", maximo[0], " separacion minima=", snappedf(maximo[1], 0.01), " caidas=", pelea.caida.caidas)
		"debug":
			for k in [60, 90, 105, 120, 150]:
				Captura.acciones[k] = func() -> void:
					for e in get_tree().get_nodes_in_group("enemigo"):
						print(k, " ", e.tipo, " est=", e.estado, " d=", snappedf((e.global_position - jugador.global_position).length(), 0.01), " turno=", e.tiene_turno)
		"andar":
			Captura.acciones[10] = func() -> void: Input.action_press("mover_adelante")
			Captura.acciones[70] = func() -> void:
				Input.action_release("mover_adelante")
				print("posicion tras 1s andando: ", jugador.global_position)
