extends SceneTree
# Fotos da tela de carregamento (doc §173): o nome e o robô em três pontos do progresso. Uso: godot --path . -s tools/fotos_carregando.gd -- <pasta>/
var pasta := ""


func _initialize() -> void:
	_rodar()


func _rodar() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/carregando/"
	DirAccess.make_dir_recursive_absolute(pasta)
	root.size = Vector2i(1600, 900)
	for _vez in 1:
		var c := Carregando.new()
		root.add_child(c)
		for par: Array in [[0.12, "Abrindo a clareira"], [0.54, "Espalhando flores e pedras"], [0.86, "Acendendo as forjas"]]:
			await c.mostrar(par[0], par[1])
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var nome := "t_%02d" % int(par[0] * 100)
			root.get_texture().get_image().save_png(pasta + nome + ".png")
			print("foto ", nome)
		c.queue_free()
		await process_frame
	quit()
