extends SceneTree
# Quanto o jogo leva para sair (doc §174): abre o mundo como o jogo de verdade (com a tela de carregamento) e
# pede para fechar no meio do carregamento ou já com o mundo pronto. Não grava nada no save.
# Uso: godot --path . -s tools/medir_saida.gd -- --carregando [--no-mundo] [--segundos N]
#   a hora em que pediu para fechar sai em "SAIDA pedida"; a hora em que o processo acabou, o shell mede.
var m: Node


func _initialize() -> void:
	_rodar()


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var segundos := 6.0
	var i := args.find("--segundos")
	if i >= 0 and i + 1 < args.size():
		segundos = float(args[i + 1])
	Guardado.ativo = false
	Main.abertura_vista = true
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	var t0 := Time.get_ticks_msec()
	if "--no-mundo" in args:
		while m.get("pausa") == null or not (m.get("pausa") as Node).is_inside_tree():
			await process_frame
		for _q in 60:
			await process_frame
	else:
		while Time.get_ticks_msec() - t0 < segundos * 1000.0:
			await process_frame
	var maiores := []
	_contar(root, maiores)
	maiores.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for par in maiores.slice(0, 6):
		print("FILHOS %6d  %s" % [par[0], par[1]])
	print("SAIDA pedida aos %d ms do processo, %.3f s do relógio" % [Time.get_ticks_msec(), Time.get_unix_time_from_system()])
	quit()


func _contar(n: Node, lista: Array) -> void:
	var k := n.get_child_count()
	if k > 200:
		lista.append([k, str(n.get_path())])
	for c in n.get_children():
		_contar(c, lista)
