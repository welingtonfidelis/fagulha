extends SceneTree
# Onde vai a memória do jogo depois da abertura (doc §174): os contadores da Godot, a memória do processo, e a
# conta por partes, com texturas, malhas, instâncias, colisão e dados guardados nos scripts, agrupada pelo
# sistema que criou cada coisa (o filho do main ou do mapa).
# Uso: godot --path . -s tools/medir_memoria.gd -- --teste-vale [--saida arquivo.txt]
var _linhas: PackedStringArray = []
var _m: Node


func _initialize() -> void:
	_rodar()


func _p(s: String) -> void:
	print(s)
	_linhas.append(s)


func _mb(b: float) -> String:
	return "%7.1f MB" % (b / 1048576.0)


func _rodar() -> void:
	Main.abertura_vista = true
	Respiro.mem_limiar = 20.0
	var m: Node = load("res://scenes/main.tscn").instantiate()
	_m = m
	root.add_child(m)
	var q := 0
	var antes := 0.0
	while m.get("pausa") == null or not (m.get("pausa") as Node).is_inside_tree() or m.get("armadura") == null:
		await process_frame
		q += 1
		var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		if mem - antes > 8.0:
			print("MEM %+7.1f MB (%6.0f MB) no quadro %d (passo %s)" % [mem - antes, mem, q, Tempos.ultimo])
		antes = mem
	for c in m.get_children():
		if c.get_script() and String(c.get_script().resource_path).ends_with("testes_vale.gd"):
			c.queue_free()
	for i in 120:
		await process_frame
		var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		if mem - antes > 8.0:
			print("MEM %+7.1f MB (%6.0f MB) no quadro %d depois da abertura" % [mem - antes, mem, i])
		antes = mem
	_p("== contadores da Godot ==")
	_p("estática (alocações da Godot, inclui Jolt e dados de script) %s" % _mb(Performance.get_monitor(Performance.MEMORY_STATIC)))
	_p("pico da estática                                            %s" % _mb(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)))
	_p("vídeo usado                                                 %s" % _mb(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))
	_p("  texturas                                                  %s" % _mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)))
	_p("  buffers (malhas, instâncias)                              %s" % _mb(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)))
	_p("objetos %d, recursos %d, nós %d" % [Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	var saida: Array = []
	var pid := str(OS.get_process_id())
	OS.execute("ps", ["-o", "rss=", "-p", pid], saida)
	_p("processo: RSS %s" % _mb(float(String(saida[0]).strip_edges()) * 1024.0))
	saida.clear()
	OS.execute("/usr/bin/footprint", ["-p", pid], saida, true)
	for l in String(saida[0]).split("\n"):
		if "Footprint" in l or "phys_footprint" in l or "IOKit" in l or "MALLOC" in l or "IOAccelerator" in l:
			_p("  footprint: " + l.strip_edges())
	_texturas()
	_malhas_e_colisao()
	_scripts()
	var arq := ""
	var args := OS.get_cmdline_user_args()
	var i := args.find("--saida")
	if i >= 0 and i + 1 < args.size():
		arq = args[i + 1]
	if arq != "":
		var f := FileAccess.open(arq, FileAccess.WRITE)
		f.store_string("\n".join(_linhas))
	quit()


## A Godot não expõe a lista de texturas do servidor ao script: a conta sai das texturas usadas pelos
## materiais da árvore (de superfície, de sobreposição e da malha), cada uma lida uma vez.
func _texturas() -> void:
	var vistas: Dictionary = {}
	var mats: Dictionary = {}
	var por: Dictionary = {}
	var total := 0
	var pilha: Array[Node] = [_m]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for c in n.get_children(true):
			pilha.append(c)
		var lista: Array[Material] = []
		if n is GeometryInstance3D:
			var g := n as GeometryInstance3D
			lista.append(g.material_override)
			lista.append(g.material_overlay)
		var mesh: Mesh = null
		if n is MeshInstance3D:
			mesh = (n as MeshInstance3D).mesh
			for i in (n as MeshInstance3D).get_surface_override_material_count():
				lista.append((n as MeshInstance3D).get_surface_override_material(i))
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			mesh = (n as MultiMeshInstance3D).multimesh.mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				lista.append(mesh.surface_get_material(i))
		for mat in lista:
			while mat != null and not mats.has(mat):
				mats[mat] = true
				for pr: Dictionary in mat.get_property_list():
					var v: Variant = mat.get(pr["name"])
					if v is Texture and not vistas.has(v):
						vistas[v] = true
						var b := _bytes_textura(v)
						total += b
						var nome := String((v as Resource).resource_path)
						if nome == "" or "::" in nome:
							nome = "%s %s (%s)" % [(v as Object).get_class(), _dim(v), String(mat.resource_path).get_file() if mat.resource_path != "" else "material solto"]
						por[nome] = int(por.get(nome, 0)) + b
				if mat is ShaderMaterial:
					var sm := mat as ShaderMaterial
					if sm.shader != null:
						for u: Dictionary in sm.shader.get_shader_uniform_list():
							var v: Variant = sm.get_shader_parameter(u["name"])
							if v is Texture and not vistas.has(v):
								vistas[v] = true
								var b := _bytes_textura(v)
								total += b
								var nome := String((v as Resource).resource_path)
								if nome == "" or "::" in nome:
									nome = "%s %s (%s, %s)" % [(v as Object).get_class(), _dim(v), String(sm.shader.resource_path).get_file(), u["name"]]
								por[nome] = int(por.get(nome, 0)) + b
				mat = mat.next_pass
	_p("\n== texturas usadas pelos materiais: %s em %d ==" % [_mb(total), vistas.size()])
	_topo(por, 30)


func _dim(t: Texture) -> String:
	if t is Texture2D:
		return "%dx%d" % [(t as Texture2D).get_width(), (t as Texture2D).get_height()]
	if t is Texture3D:
		return "%dx%dx%d" % [(t as Texture3D).get_width(), (t as Texture3D).get_height(), (t as Texture3D).get_depth()]
	return ""


func _bytes_textura(t: Texture) -> int:
	if t is Texture2DArray:
		var ta := t as Texture2DArray
		var im := ta.get_layer_data(0)
		return im.get_data_size() * ta.get_layers() if im != null else 0
	if t is Texture2D:
		var im := (t as Texture2D).get_image()
		return im.get_data_size() if im != null else 0
	if t is Texture3D:
		var b := 0
		for im: Image in (t as Texture3D).get_data():
			b += im.get_data_size()
		return b
	return 0


func _topo(por: Dictionary, n: int) -> void:
	var ks := por.keys()
	ks.sort_custom(func(a, b) -> bool: return por[a] > por[b])
	for k in ks.slice(0, n):
		_p("  %s  %s" % [_mb(por[k]), k])


func _topo_n(por: Dictionary, n: int) -> void:
	var ks := por.keys()
	ks.sort_custom(func(a, b) -> bool: return por[a] > por[b])
	for k in ks.slice(0, n):
		_p("  %7d  %s" % [por[k], k])


func _sistema(n: Node) -> String:
	var cam := String(_m.get_path_to(n)).split("/")
	if cam.size() >= 2 and cam[0] == "Mapa":
		var nome := cam[1].get_slice("@", 0)
		if nome == "":
			nome = "(soltos: " + cam[1].get_slice("@", 1) + ")"
		return "Mapa/" + nome
	return cam[0].get_slice("@", 0)


func _bytes_malha(mesh: Mesh) -> int:
	var b := 0
	var rid := mesh.get_rid()
	for s in mesh.get_surface_count():
		var d: Dictionary = RenderingServer.mesh_get_surface(rid, s)
		for k in ["vertex_data", "attribute_data", "skin_data", "index_data"]:
			if d.has(k):
				b += (d[k] as PackedByteArray).size()
		for lod: Dictionary in d.get("lods", []):
			b += (lod.get("index_data", PackedByteArray()) as PackedByteArray).size()
	return b


func _malhas_e_colisao() -> void:
	var malhas_vistas: Dictionary = {}
	var formas_vistas: Dictionary = {}
	var malha_por: Dictionary = {}
	var inst_por: Dictionary = {}
	var col_por: Dictionary = {}
	var t_malha := 0
	var t_inst := 0
	var t_col := 0
	var n_inst := 0
	var nos_por: Dictionary = {}
	var malhas_n_por: Dictionary = {}
	var classe_por: Dictionary = {}
	var pilha: Array[Node] = [_m]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for c in n.get_children(true):
			pilha.append(c)
		var sis := _sistema(n) if n != _m else "Main"
		nos_por[sis] = int(nos_por.get(sis, 0)) + 1
		classe_por[n.get_class()] = int(classe_por.get(n.get_class(), 0)) + 1
		var mesh: Mesh = null
		if n is MeshInstance3D:
			mesh = (n as MeshInstance3D).mesh
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			var mm := (n as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			if not malhas_vistas.has(mm.get_rid()):
				malhas_vistas[mm.get_rid()] = true
				var por_inst := 12 + (4 if mm.use_colors else 0) + (4 if mm.use_custom_data else 0)
				var b := mm.instance_count * por_inst * 4
				n_inst += mm.instance_count
				t_inst += b
				inst_por[sis] = int(inst_por.get(sis, 0)) + b
		if mesh != null and not malhas_vistas.has(mesh.get_rid()):
			malhas_vistas[mesh.get_rid()] = true
			malhas_n_por[sis] = int(malhas_n_por.get(sis, 0)) + 1
			var b := _bytes_malha(mesh)
			t_malha += b
			malha_por[sis] = int(malha_por.get(sis, 0)) + b
		if n is CollisionShape3D and (n as CollisionShape3D).shape != null:
			var sh: Shape3D = (n as CollisionShape3D).shape
			if not formas_vistas.has(sh.get_rid()):
				formas_vistas[sh.get_rid()] = true
				var b := 0
				if sh is ConcavePolygonShape3D:
					b = (sh as ConcavePolygonShape3D).get_faces().size() * 12
				elif sh is HeightMapShape3D:
					b = (sh as HeightMapShape3D).map_data.size() * 4
				elif sh is ConvexPolygonShape3D:
					b = (sh as ConvexPolygonShape3D).points.size() * 12
				t_col += b
				col_por[sis] = int(col_por.get(sis, 0)) + b
	_soltos()
	_p("\n== nós por sistema ==")
	_topo_n(nos_por, 20)
	_p("\n== nós por tipo ==")
	_topo_n(classe_por, 12)
	_p("\n== malhas diferentes por sistema ==")
	_topo_n(malhas_n_por, 15)
	_p("\n== malhas (vértices e índices na placa): %s em %d malhas ==" % [_mb(t_malha), malhas_vistas.size()])
	_topo(malha_por, 25)
	_p("\n== instâncias (multimesh): %s para %d instâncias ==" % [_mb(t_inst), n_inst])
	_topo(inst_por, 15)
	_p("\n== colisão (dados da forma; o Jolt monta a dele por cima, mais ou menos o mesmo tanto): %s em %d formas ==" % [_mb(t_col), formas_vistas.size()])
	_topo(col_por, 20)


## Dados guardados em variáveis dos scripts (alturas, grades, listas), nos nós e nas variáveis estáticas.
func _tam(v: Variant, fundo: int) -> int:
	match typeof(v):
		TYPE_PACKED_BYTE_ARRAY:
			return (v as PackedByteArray).size()
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT32_ARRAY:
			return v.size() * 4
		TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			return v.size() * 8
		TYPE_PACKED_VECTOR2_ARRAY:
			return v.size() * 8
		TYPE_PACKED_VECTOR3_ARRAY:
			return v.size() * 12
		TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_VECTOR4_ARRAY:
			return v.size() * 16
		TYPE_PACKED_STRING_ARRAY:
			return v.size() * 32
		TYPE_ARRAY:
			var b := (v as Array).size() * 24
			if fundo < 3:
				for e in v:
					b += _tam(e, fundo + 1)
			return b
		TYPE_DICTIONARY:
			var b := (v as Dictionary).size() * 64
			if fundo < 3:
				for e in (v as Dictionary).values():
					b += _tam(e, fundo + 1)
			return b
		TYPE_OBJECT:
			if v is Image:
				return (v as Image).get_data_size()
	return 0


func _scripts() -> void:
	var por: Dictionary = {}
	var total := 0
	var pilha: Array[Node] = [_m]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for c in n.get_children(true):
			pilha.append(c)
		var sc: Script = n.get_script()
		if sc == null:
			continue
		for pr: Dictionary in n.get_property_list():
			if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
				continue
			var b := _tam(n.get(pr["name"]), 0)
			if b > 262144:
				var k := "%s.%s" % [String(sc.resource_path).get_file(), pr["name"]]
				por[k] = int(por.get(k, 0)) + b
				total += b
	for c: Dictionary in ProjectSettings.get_global_class_list():
		var sc: Script = load(String(c["path"]))
		if sc == null:
			continue
		for pr: Dictionary in sc.get_script_property_list():
			var v: Variant = sc.get(pr["name"])
			if v == null:
				continue
			var b := _tam(v, 0)
			if b > 262144:
				var k := "static %s.%s" % [String(c["class"]), pr["name"]]
				por[k] = int(por.get(k, 0)) + b
				total += b
	_p("\n== dados nos scripts (só o que passa de 256 KB): %s ==" % _mb(total))
	_topo(por, 30)


## Os MultiMeshInstance3D soltos no mapa (sem nome): de que malha são, quantas instâncias têm, até onde aparecem.
func _soltos() -> void:
	var por: Dictionary = {}
	var inst: Dictionary = {}
	var mapa := _m.get_node_or_null("Mapa")
	if mapa == null:
		return
	for c in mapa.get_children(true):
		if not (c is MultiMeshInstance3D) or not String(c.name).begins_with("@"):
			continue
		var mmi := c as MultiMeshInstance3D
		var mesh := mmi.multimesh.mesh if mmi.multimesh else null
		var nome := "?"
		if mesh != null:
			nome = mesh.resource_path.get_file() if mesh.resource_path != "" else (mesh.resource_name if mesh.resource_name != "" else mesh.get_class())
		var faixa := "até %d m" % int(mmi.visibility_range_end) if mmi.visibility_range_end > 0.0 else "sem limite"
		if mmi.visibility_range_begin > 0.0:
			faixa = "de %d " % int(mmi.visibility_range_begin) + faixa
		var raiz := nome
		for corte in ["_Cylinder", "_tree", "_Cube", "_Plane", "_Retopology", "_Sphere", "_Icosphere"]:
			if corte in raiz:
				raiz = raiz.get_slice(corte, 0)
		var k := "%s | %s | %s" % [raiz, "longe" if mmi.visibility_range_begin > 0.0 else ("sombra" if mmi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else "perto"), ",".join(mmi.get_groups().map(func(g): return String(g)))]
		por[k] = int(por.get(k, 0)) + 1
		inst[k] = int(inst.get(k, 0)) + (mmi.multimesh.instance_count if mmi.multimesh else 0)
	_p("\n== MultiMesh soltos no mapa, por malha e faixa (nós, instâncias) ==")
	var ks := por.keys()
	ks.sort_custom(func(a, b) -> bool: return por[a] > por[b])
	for k in ks.slice(0, 45):
		_p("  %6d nós  %8d inst  %s" % [por[k], inst[k], k])
