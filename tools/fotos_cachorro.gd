extends SceneTree
# Fotos do cachorrinho voador (doc §170): solto no gêiser, no jato, a reverência, o toque com corações; depois
# amigo seguindo no chão, voando, pairando, deitado com o robô sentado, esperando na Fundição, latindo para uma
# peça e dormindo na casinha de noite.
# Uso: godot --path . -s tools/fotos_cachorro.gd -- --teste-vale <pasta>/
var m: Node
var a: Armadura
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


func _livre(de: Vector3, para: Vector3, fov := 50.0) -> void:
	cam.fov = fov
	cam.global_position = de
	cam.look_at(para)
	cam.make_current()


## A câmera no cachorro: `giro` 0 é de frente para ele.
func _no_cao(c: CachorroVoador, dist := 2.2, giro := 0.6, alto := 0.6, alvo_y := 0.3, fov := 46.0) -> void:
	var f := Vector3(sin(c._yaw), 0, cos(c._yaw))
	var d := f.rotated(Vector3.UP, giro)
	var p := c.global_position
	_livre(p + d * dist + Vector3(0, alto, 0), p + Vector3(0, alvo_y, 0), fov)


func _rodar() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/cachorro/"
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
	cam = Camera3D.new()
	m.add_child(cam)
	a.recomecar()
	Melhorias.energia = 100.0
	await _esp(30)
	var c: CachorroVoador = m.cachorro
	var g := c.geiser.global_position
	print("geiser ", g, " casa ", c.casa)
	# ---- solto, no gêiser: o robô longe
	var longe := g + Vector3(30, 0, 0)
	a.teleportar(Vector3(longe.x, m.ilha.altura(longe.x, longe.z) + 0.4, longe.z), Armadura.Estado.CHAO)
	await _esp(240)
	print("modo solto: ", c.modo)
	_no_cao(c, 2.4, 0.7, 0.7, 0.3)
	await _foto("c01_solto_no_geiser")
	_livre(g + Vector3(7, 3.0, 7), g + Vector3(0, 1.0, 0), 55.0)
	await _foto("c02_geiser_de_longe")
	c.geiser.forcar(1.0)
	await _esp(200)
	print("modo no jorro: ", c.modo, " altura ", c._pos.y - g.y)
	_livre(g + Vector3(6.5, 3.5, 6.5), g + Vector3(0, 3.8, 0), 55.0)
	await _foto("c03_no_jato")
	_no_cao(c, 2.4, 0.5, 0.2, 0.2)
	await _foto("c04_no_jato_perto")
	# o jorro acaba e ele desce
	await _esp(500)
	print("modo depois: ", c.modo, " altura ", c._pos.y - c._chao(c._pos))
	# a reverência: o robô a 9 m
	var perto := c._pos + Vector3(9, 0, 0)
	a.teleportar(Vector3(perto.x, m.ilha.altura(perto.x, perto.z) + 0.4, perto.z), Armadura.Estado.CHAO)
	await _esp(60)
	print("modo com o robô perto: ", c.modo)
	_no_cao(c, 2.2, 0.9, 0.5, 0.25)
	await _foto("c05_reverencia")
	# a fuga: o robô chega a 3 m
	perto = c._pos + Vector3(3, 0, 0)
	a.teleportar(Vector3(perto.x, m.ilha.altura(perto.x, perto.z) + 0.4, perto.z), Armadura.Estado.CHAO)
	await _esp(40)
	print("modo com o robô a 3 m: ", c.modo)
	_livre(c._pos + Vector3(-1, 2.0, 6.0), c._pos + Vector3(0, 0.5, 0), 60.0)
	await _foto("c06_fugindo")
	await _esp(120)
	# o toque
	c._tocar()
	await _esp(12)
	_no_cao(c, 2.4, 0.6, 0.7, 0.5)
	await _foto("c07_toque_coracoes")
	await _esp(120)
	c._tocar()
	await _esp(100)
	c._tocar()
	await _esp(30)
	await _foto("c08_amigo")
	m.memorias.fechar()
	paused = false
	await _esp(20)
	print("amigo ", c.amigo, " toques ", c.toques, " latidos ", c.latidos)
	# ---- amigo: andando no chão (na clareira da base)
	var base := BaseVale.t_base * Vector3(4.0, 0, -16.0)
	a.teleportar(Vector3(base.x, m.ilha.altura(base.x, base.z) + 0.4, base.z), Armadura.Estado.CHAO)
	await _esp(30)
	Armadura.analogico_teste = Vector2(0.0, -0.55)
	await _esp(150)
	print("modo andando: ", c.modo, " dist ", c._pos.distance_to(a.global_position))
	var fr := c._frente
	_livre(a.global_position + fr * 5.0 + Vector3(fr.z, 0, -fr.x) * 3.0 + Vector3(0, 1.6, 0), (a.global_position + c._pos) * 0.5 + Vector3(0, 0.6, 0), 50.0)
	await _foto("c09_seguindo_no_chao")
	Armadura.analogico_teste = Vector2.INF
	# voando
	var ceu := a.global_position + Vector3(0, 30, 0)
	a.teleportar(ceu, Armadura.Estado.VOO, Vector3(0, 0, -18))
	c._pos = ceu + Vector3(2, 0, 2)
	await _esp(70)
	print("modo voando: ", c.modo, " estado ", a.estado, " dist ", c._pos.distance_to(a.global_position))
	fr = c._frente
	var lado := Vector3(fr.z, 0, -fr.x)
	_livre((a.global_position + c._pos) * 0.5 - lado * 5.5 + fr * 1.0 + Vector3(0, 0.8, 0), (a.global_position + c._pos) * 0.5 + Vector3(0, 0.3, 0), 50.0)
	await _foto("c10_voando_junto")
	_no_cao(c, 2.0, -1.4, 0.3, 0.2)
	await _foto("c11_voando_de_lado")
	# pairando
	a.teleportar(a.global_position, Armadura.Estado.PAIRAR, Vector3.ZERO)
	await _esp(90)
	print("modo pairando: ", c.modo, " estado ", a.estado)
	fr = c._frente
	_livre((a.global_position + c._pos) * 0.5 + fr * 5.0 + Vector3(0, 0.6, 0), (a.global_position + c._pos) * 0.5 + Vector3(0, 0.3, 0), 50.0)
	await _foto("c12_pairando_junto")
	# sentado num banco da fogueira: deita do lado
	var banco: Array = []
	for s: Array in Armadura.assentos:
		if (s[0] as Vector3).distance_to(BaseLar.fogueira) < 3.5:
			banco = s
			break
	if not banco.is_empty():
		a.teleportar((banco[2] as Vector3) + Vector3(0, 0.4, 0), Armadura.Estado.CHAO)
		await _esp(20)
		a._sentar_em(banco)
		await _esp(420)
		print("modo sentado: ", c.modo, " assento ", a.assento_atual())
		var fb: Vector3 = banco[1]
		print("cão ", c._pos, " assento ", banco[0], " frente ", fb, " modo ", c.modo)
		_livre((banco[0] as Vector3) + fb * 3.2 + Vector3(fb.z, 0, -fb.x) * 1.2 + Vector3(0, 1.3, 0), (banco[0] as Vector3) + fb * 0.6, 55.0)
		await _foto("c13_deitado_do_lado")
		a.recomecar()
		await _esp(20)
	# latindo para uma peça
	var nome := ""
	for k: String in m.pecas._nos:
		nome = k
		break
	if nome != "":
		var q: Vector3 = m.pecas.onde[nome]
		var junto := q + Vector3(12, 0, 0)
		a.teleportar(Vector3(junto.x, m.ilha.altura(junto.x, junto.z) + 0.4, junto.z), Armadura.Estado.CHAO)
		c._pos = a.global_position + Vector3(1.5, 0, 1.0)
		c._latiu.clear()
		await _esp(200)
		print("peca ", nome, " em ", q, " aviso ", c._aviso, " latidos ", c.latidos)
		_livre(q + Vector3(4.5, 2.2, 3.5), (q + c._pos) * 0.5 + Vector3(0, 0.3, 0), 55.0)
		await _foto("c14_latindo_para_peca")
	# na Fundição: espera do lado de fora
	var dentro := Vector3(Fundicao.CENTRO.x, Fundicao.PISO + 0.4, Fundicao.CENTRO.y + 10.0)
	a.teleportar(dentro, Armadura.Estado.CHAO)
	await _esp(200)
	print("modo na fundição: ", c.modo, " cão em ", c._pos)
	_livre(c._pos + Vector3(-3.5, 1.6, 4.5), c._pos + Vector3(0, 0.5, -3.0), 55.0)
	await _foto("c15_esperando_fora_da_fundicao")
	# a casinha de dia (vazia: o robô longe) e de noite com ele dormindo
	var junto_casa := c.casa + c.casa_frente * 5.0
	a.teleportar(Vector3(junto_casa.x, m.ilha.altura(junto_casa.x, junto_casa.z) + 0.6, junto_casa.z), Armadura.Estado.CHAO)
	c._perto_do_robo()
	await _esp(60)
	var cf := c.casa_frente
	_livre(c.casa + cf * 3.0 + Vector3(cf.z, 0, -cf.x) * 1.5 + Vector3(0, 1.4, 0), c.casa + Vector3(0, 0.35, 0), 50.0)
	await _foto("c16_casinha_de_dia")
	m.ciclo.hora = 22.0
	await _esp(400)
	print("modo de noite: ", c.modo)
	_livre(c.casa + cf * 1.8 + Vector3(cf.z, 0, -cf.x) * 0.6 + Vector3(0, 0.7, 0), c.casa + Vector3(0, 0.25, 0), 50.0)
	await _foto("c17_dormindo_na_casinha")
	quit()
