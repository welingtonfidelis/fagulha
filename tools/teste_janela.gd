extends SceneTree
# Confere o ModoTela (doc §174) fora do jogo: janela arrumada no meio na primeira vez, tela cheia, volta para
# janela, e o tamanho que a pessoa deixou fica. Não grava nada no save (mexe só nos ajustes em memória).
# Uso: godot --path . -s tools/teste_janela.gd


func _initialize() -> void:
	_rodar()


func _esp(n: int) -> void:
	for i in n:
		await process_frame


func _conta(passo: String) -> void:
	await _esp(30)
	var modos := {0: "janela", 1: "minimizada", 2: "maximizada", 3: "tela cheia", 4: "tela cheia exclusiva"}
	var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	print("%-34s %-11s dentro %s %s | inteira %s %s | área útil %s %s" % [passo,
		modos.get(DisplayServer.window_get_mode(), "?"),
		DisplayServer.window_get_position(), DisplayServer.window_get_size(),
		DisplayServer.window_get_position_with_decorations(), DisplayServer.window_get_size_with_decorations(),
		area.position, area.size])


func _rodar() -> void:
	ModoTela._decidido = true
	ModoTela.ligado = true
	Guardado.dados = {"ajustes": {"tela_cheia": false}}
	# como o Windows abre num laptop pequeno: cortada, com a barra de título para fora
	DisplayServer.window_set_position(Vector2i(-8, -31))
	await _conta("abrindo (fora do lugar)")
	ModoTela.aplicar()
	await _conta("1ª vez em janela (arrumada)")
	Guardado.dados["ajustes"]["tela_cheia"] = true
	ModoTela.aplicar()
	await _conta("tela cheia")
	Guardado.dados["ajustes"]["tela_cheia"] = false
	ModoTela.aplicar()
	await _conta("de volta à janela (arrumada)")
	DisplayServer.window_set_size(Vector2i(900, 500))
	DisplayServer.window_set_position(Vector2i(40, 80))
	ModoTela.aplicar()
	await _conta("a pessoa mudou (fica como está)")
	quit()
