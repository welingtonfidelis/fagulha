extends Node

## A primeira cena do jogo: só a tela de carregamento. Os scripts do jogo (centenas, que main.tscn puxa de uma
## vez) são compilados aqui um a um, atendendo a janela entre um e outro (Respiro); depois a cena do jogo abre
## com eles prontos. Carregada direto, a compilação prendia a janela uns 5 s antes de qualquer coisa aparecer
## no laptop do teste de 2026-11-30 (doc §173). (Carregar main.tscn numa thread falha: a Godot não compila
## estes scripts fora da thread principal.)

const CENA := "res://scenes/main.tscn"
const QUADRO_MS := 200  # de quanto em quanto tempo a tela de carregamento é redesenhada


func _ready() -> void:
	var tempos := "--tempos" in OS.get_cmdline_user_args()
	if tempos:
		print("TEMPO cena de entrada aos %d ms" % Time.get_ticks_msec())
		Respiro.medindo = true
	ModoTela.aplicar()  # tela cheia (ou janela) já na tela de carregamento
	var carga := Carregando.new()
	add_child(carga)
	await carga.mostrar(0.0, "Abrindo o jogo")
	Respiro.ligado = true
	var scripts: Array[String] = []
	for c: Dictionary in ProjectSettings.get_global_class_list():
		var arq := String(c["path"])
		if arq.begins_with("res://scripts/"):
			scripts.append(arq)
	var quadro := Time.get_ticks_msec()
	for arq in scripts:
		load(arq)
		Respiro.agora()
		if Time.get_ticks_msec() - quadro > QUADRO_MS:
			await carga.mostrar(0.0, "Abrindo o jogo")
			quadro = Time.get_ticks_msec()
	var cena: PackedScene = load(CENA)
	Respiro.ligado = false
	if tempos:
		print("TEMPO %d scripts compilados aos %d ms; maior tempo sem atender a janela %d ms" % [scripts.size(), Time.get_ticks_msec(), Respiro.maior])
		for p in Respiro.paradas:
			print("TEMPO   ", p)
		Respiro.medindo = false
		Respiro.maior = 0
		Respiro.paradas.clear()
	get_tree().change_scene_to_packed(cena)
