extends SceneTree
# Filme do cachorrinho amigo correndo junto do robô, visto de lado (doc §176): um quadro por passo, com a
# altura do pulo e a velocidade no log, para montar um GIF e comparar o jeito de andar e de correr.
# Uso: godot --path . --fixed-fps 30 -s tools/filme_cachorro.gd -- --teste-vale <pasta>/ [--andando] [--quadros N]
var m: Node
var a: Armadura
var pasta := ""
var cam: Camera3D


func _initialize() -> void:
	_rodar()


func _esp(n: int) -> void:
	for i in n:
		await process_frame


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	for x in args:
		if x.ends_with("/"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/filme_cachorro/"
	var quadros := 60
	var i := args.find("--quadros")
	if i >= 0 and i + 1 < args.size():
		quadros = int(args[i + 1])
	DirAccess.make_dir_recursive_absolute(pasta)
	Main.abertura_vista = true
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	while m.get("pausa") == null or not (m.get("pausa") as Node).is_inside_tree():
		await process_frame
	for c in m.get_children():
		if c.get_script() and String(c.get_script().resource_path).ends_with("testes_vale.gd"):
			c.queue_free()
	if m.pausa.visible:
		m.pausa.call("_continuar")
	paused = false
	await _esp(30)
	m.ciclo.hora = 10.0
	m.ciclo.parado = true
	a = m.armadura
	if m.memorias:
		m.memorias.fechar()
	m.hud.visible = false
	cam = Camera3D.new()
	m.add_child(cam)
	cam.fov = 40.0
	a.recomecar()
	await _esp(20)
	var c: CachorroVoador = m.cachorro
	# os três toques com tempo entre eles, como no jogo; a lembrança abre e é fechada
	c._tocar()
	await _esp(120)
	c._tocar()
	await _esp(100)
	c._tocar()
	await _esp(30)
	m.memorias.fechar()
	paused = false
	await _esp(20)
	print("amigo ", c.amigo, " pausado ", paused, " travado ", a.travado)
	# no campo da clareira, correndo (ou andando) em linha reta
	var de := Vector3(-100, 0, 500)
	a.teleportar(Vector3(de.x, m.ilha.altura(de.x, de.z) + 0.4, de.z), Armadura.Estado.CHAO)
	c._pos = a.global_position + Vector3(1.5, 0, 1.0)
	await _esp(20)
	# o movimento vem das ações (o analogico_teste só diz o quanto o analógico está inclinado)
	Input.action_press("frente")
	if not "--andando" in args:
		Input.action_press("correr")
	await _esp(75)
	print("robô ", a.estado, " vel ", a.velocity, " pausado ", paused)
	var hs: PackedStringArray = []
	for q in quadros:
		await process_frame
		var fr := c._frente
		var lado := Vector3(fr.z, 0, -fr.x)
		var chao := c._pos + c._vel / 30.0  # onde ele vai estar neste quadro (a câmera anda antes dele)
		cam.global_position = chao + lado * (c._lado * 3.4) + Vector3(0, 2.3, 0)
		cam.look_at(chao + Vector3(0, 0.25, 0))
		cam.make_current()
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var w := img.get_width()
		var h := img.get_height()
		# recorte em volta do chão debaixo dele: o pulo aparece contra o chão parado
		var sp := cam.unproject_position(c._pos + Vector3(0, 0.3, 0))
		var rw := w / 3
		var rh := h / 3
		var x0 := clampi(int(sp.x) - rw / 2, 0, w - rw)
		var y0 := clampi(int(sp.y) - rh / 2, 0, h - rh)
		img = img.get_region(Rect2i(x0, y0, rw, rh))
		img.save_png(pasta + "q%03d.png" % q)
		hs.append("%d pulo %.3f vel %.2f robô %.2f modo %s no_ar %s" % [q, c._pulo, Vector2(c._vel.x, c._vel.z).length(), Vector2(a.velocity.x, a.velocity.z).length(), c.modo, c._no_ar])
	Input.action_release("frente")
	Input.action_release("correr")
	for s in hs:
		print("QUADRO ", s)
	quit()
