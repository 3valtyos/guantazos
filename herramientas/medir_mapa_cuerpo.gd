extends RefCounted


static func medir(root: Node) -> void:
	for id in ["borrachos", "obras", "playa"]:
		var raiz := Node3D.new()
		root.add_child(raiz)
		var t := Time.get_ticks_msec()
		var r := ConstructorBarrio.new().construir(id, raiz)
		var ms := Time.get_ticks_msec() - t
		var verts := 0
		var mallas := 0
		var formas := 0
		for n in raiz.find_children("*", "", true, false):
			if n is MeshInstance3D and n.mesh is ArrayMesh and n.mesh.get_surface_count() > 0:
				verts += (n.mesh as ArrayMesh).surface_get_array_len(0)
				mallas += 1
			if n is CollisionShape3D:
				formas += 1
		print("%s: %d ms, %d mallas, %d vértices, %d colisiones, salidas %d, vecinos %d, basura %d, escondidos %d" % [id, ms, mallas, verts, formas, r.sitios.salidas.size(), r.sitios.vecinos.size(), r.sitios.basura.size(), r.sitios.escondidos.size()])
		print("   sitios: ", r.sitios.keys())
		raiz.free()
