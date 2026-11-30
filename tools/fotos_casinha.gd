extends SceneTree
# Fotos da casinha do cachorro na base (doc §170): antes de ele virar amigo a laje não tem nada dele, e a casinha
# aparece no lugar dela assim que ele vira amigo.
# Uso: godot --path . -s tools/fotos_casinha.gd -- --teste-vale <pasta>/
var m: Node
var pasta := ""
var cam: Camera3D


func _initialize() -> void:
	_rodar()


func _esp(n: int) -> void:
	for i in n:
		await physics_frame


func _foto(nome: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta + nome + ".png")
	print("foto ", nome)


func _rodar() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/casinha/"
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
	if m.memorias:
		m.memorias.fechar()
	cam = Camera3D.new()
	m.add_child(cam)
	await _esp(30)
	var c: CachorroVoador = m.cachorro
	var cf := c.casa_frente
	var lado := Vector3(cf.z, 0, -cf.x)
	cam.fov = 50.0
	cam.global_position = c.casa + cf * 3.2 + lado * 1.6 + Vector3(0, 1.5, 0)
	cam.look_at(c.casa + Vector3(0, 0.35, 0))
	cam.make_current()
	print("antes de virar amigo: amigo %s, casinha %s, em %s" % [c.amigo, c._casinha != null, c.casa])
	await _foto("k01_base_sem_casinha")
	c._virar_amigo()
	await _esp(10)
	if m.memorias:
		m.memorias.fechar()
	paused = false
	await _esp(30)
	cam.make_current()
	print("depois de virar amigo: amigo %s, casinha %s, colisão %s" % [c.amigo, c._casinha != null, c._casinha_corpo != null])
	await _foto("k02_base_com_casinha")
	quit()
