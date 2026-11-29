extends SceneTree
# Fotos da atualização pelo próprio jogo (doc §171): a tela de abertura com cada aviso e a página dos ajustes
# com a linha "Procurar atualizações" em cada estado. Os estados são postos à mão (o jogo rodando pelo projeto
# não procura nada).
# Uso: godot --path . -s tools/fotos_atualizacao.gd -- --teste-vale <pasta>/
var m: Node
var pasta := ""


func _initialize() -> void:
	_rodar()


func _esp(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nome: String) -> void:
	await _esp(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta + nome + ".png")
	print("foto ", nome)


func _estado(at: Node, e: String, nova := "", versao := "1.2.0", recem := false) -> void:
	at.estado = e
	at.nova = nova
	at.versao = versao
	at.recem_aplicado = recem
	at.progresso_fixo = 0.42


func _rodar() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/atualizacao/"
	DirAccess.make_dir_recursive_absolute(pasta)
	Main.abertura_vista = true
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	while m.get("pausa") == null or not (m.get("pausa") as Node).is_inside_tree():
		await process_frame
	for c in m.get_children():
		if c.get_script() and String(c.get_script().resource_path).ends_with("testes_vale.gd"):
			c.queue_free()
	await _esp(60)
	m.ciclo.hora = 17.0
	var at := root.get_node("Atualizacao")
	var pz: Pausa = m.pausa
	# ---- a abertura
	_estado(at, "em_dia", "", "1.2.1", true)
	pz.abrir_abertura()
	await _foto("a01_abertura_atualizado")
	_estado(at, "pronta", "1.2.2", "1.2.1")
	await _foto("a02_abertura_pronta")
	_estado(at, "inteira", "1.3.0")
	await _foto("a03_abertura_inteira")
	_estado(at, "em_dia", "", "1.2.0")
	await _foto("a04_abertura_sem_aviso")
	# ---- os ajustes, na linha da atualização
	pz._continuar()
	await _esp(10)
	pz._abrir()
	pz._abrir_ajustes()
	await _esp(4)
	pz._botao_atualizar.grab_focus()
	_estado(at, "em_dia", "", "1.2.1")
	await _foto("a05_ajustes_em_dia")
	_estado(at, "baixando", "1.2.2", "1.2.1")
	await _foto("a06_ajustes_baixando")
	_estado(at, "pronta", "1.2.2", "1.2.1")
	await _foto("a07_ajustes_pronta")
	_estado(at, "inteira", "1.3.0", "1.2.1")
	await _foto("a08_ajustes_inteira")
	Guardado.por_ajuste("atualizar", false)
	pz._escrever_ajustes()
	_estado(at, "desligado", "", "1.2.1")
	await _foto("a09_ajustes_desligado")
	pz._botao_vibra.grab_focus()
	await _foto("a10_ajustes_lista")
	quit()
