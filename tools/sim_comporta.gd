extends SceneTree
# Temporário (2026-11-28): o usuário pegou as barbatanas e não alcançou o robô mergulhador. Simula a chegada de
# várias formas (da tona, mirando a comporta ou o robô, com erro de mira, com o analógico quase no fim).
# godot --headless --path . -s tools/sim_comporta.gd -- --teste-vale
var m: Node
var a: Armadura


func _initialize() -> void:
	_rodar()


func _quadros(n: int) -> void:
	for i in n:
		await physics_frame


func _rodar() -> void:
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
	await _quadros(30)
	a = m.armadura
	if m.memorias:
		m.memorias.fechar()
	var r2: RoboAntigo = m.robo_antigo
	var est: Node3D = r2.estatuas[1]
	var c := r2.comporta
	print("comporta ", c.round(), " robô ", est.global_position.round(), " tona ", Vale.REPRESA_NIVEL, " fundura ", snappedf(Vale.REPRESA_NIVEL - est.global_position.y, 0.1))
	Melhorias.instaladas = ["barbatanas"]
	# [nome, partida em relação à comporta, mira ("comporta" ou "robo"), erro de mira em graus, força do analógico, segura o O]
	var casos := [
		["fundo, mira certa na comporta", Vector3(-21, 0.8, 0), "comporta", 0.0, 1.0, false],
		["da tona, mira na comporta", Vector3(-22, 0, 0), "comporta", 0.0, 1.0, false],
		["da tona, mira no robô", Vector3(-22, 0, 0), "robo", 0.0, 1.0, false],
		["da tona, mira no robô, 10° torta", Vector3(-22, 0, 0), "robo", 10.0, 1.0, false],
		["da tona, mira no robô, 20° torta", Vector3(-22, 0, 0), "robo", 20.0, 1.0, false],
		["da tona, analógico a 95%", Vector3(-22, 0, 0), "robo", 0.0, 0.95, false],
		["da tona, analógico a 90%", Vector3(-22, 0, 0), "robo", 0.0, 0.9, false],
		["da tona, olhando reto e segurando O", Vector3(-22, 0, 0), "reto", 0.0, 1.0, true],
		["de lado (40° fora da linha), mira no robô", Vector3(-17, 0, 14), "robo", 0.0, 1.0, false],
		["solta o analógico a 6 m do robô", Vector3(-22, 0, 0), "robo", 0.0, 1.0, false, 6.0],
		["solta o analógico a 8 m do robô", Vector3(-22, 0, 0), "robo", 0.0, 1.0, false, 8.0],
		["SEM barbatanas, mira na comporta", Vector3(-22, 0, 0), "comporta", 0.0, 1.0, false, 0.0, true],
	]
	for caso: Array in casos:
		Melhorias.tudo = false
		Melhorias.instaladas = [] if caso.size() > 7 else ["barbatanas"]
		var solta_a: float = caso[6] if caso.size() > 6 else 0.0
		var parte: Vector3 = c + (caso[1] as Vector3)
		if (caso[1] as Vector3).y == 0.0:
			parte.y = Vale.REPRESA_NIVEL - 2.0
		a.teleportar(parte, Armadura.Estado.NADO)
		await _quadros(20)
		Input.action_press("frente", float(caso[4]))
		if caso[5]:
			Input.action_press("soltar")
		var menor := 999.0
		var chegou := -1.0
		var convites := [0, 0]
		var estados := {}
		var soltar_teste := 0.0
		for i in 60 * 30:
			a.nado_rapido = true
			var alvo: Vector3 = c if caso[2] == "comporta" else est.global_position + Vector3.UP * 1.0
			var para := (alvo - a.global_position).normalized()
			if caso[2] == "reto":
				para.y = 0.0
				para = para.normalized()
			para = para.rotated(Vector3.UP, deg_to_rad(float(caso[3])))
			m.camera.yaw = atan2(-para.x, -para.z)
			m.camera.pitch = asin(clampf(para.y, -1.0, 1.0))
			var d := a.global_position.distance_to(est.global_position)
			if solta_a > 0.0 and d < solta_a:
				Input.action_release("frente")
			menor = minf(menor, d)
			if d < RoboAntigo.PERTO and chegou < 0.0:
				chegou = i / 60.0
			if chegou >= 0.0 and i / 60.0 > chegou + 3.0:
				break
			if chegou >= 0.0:
				convites[0] += 1
				if m.hud.dica == "{agir}  acordar o robô":
					convites[1] += 1
				estados[a.estado] = estados.get(a.estado, 0) + 1
				soltar_teste = d
			await physics_frame
		# solta o analógico perto do robô: quanto tempo fica no alcance
		var fora_em := -1.0
		if chegou >= 0.0:
			Input.action_release("frente")
			for i in 120:
				await physics_frame
				if a.global_position.distance_to(est.global_position) > RoboAntigo.PERTO:
					fora_em = i / 60.0
					break
		Input.action_release("frente")
		Input.action_release("soltar")
		print("%-46s  %s  mais perto %.1f m; no alcance o convite apareceu em %d de %d quadros, estados %s; soltando o analógico sai do alcance em %.2f s" % [caso[0], ("chegou em %.1f s" % chegou) if chegou >= 0.0 else "NÃO chegou", menor, convites[1], convites[0], estados, fora_em])
		a.velocity = Vector3.ZERO
	quit()
