extends SceneTree
# Fotos dos quatro robôs de 2026-11-28 (doc §170): cada um dormindo no lugar dele, o desafio pela metade e ele
# acordando; depois os quatro na base de dia (o fogo, a pesca, a rega, o toco) e a festa na fogueira de noite.
# Uso: godot --path . -s tools/fotos_amigos_novos.gd -- --teste-vale <pasta>/ [so_lugares|so_base]
var m: Node
var a: Armadura
var pasta := ""
var cam: Camera3D
var so := ""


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


## A câmera olhando o lugar `l` (de frente é o +z dele; `giro` positivo vai para a direita de quem está ali).
func _no_lugar(l: Node3D, dist := 3.2, giro := 0.4, alto := 1.2, alvo_y := 0.6, fov := 46.0, de_lado := Vector3.ZERO) -> void:
	var f := l.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var d := f.rotated(Vector3.UP, giro)
	var p := l.global_position + l.global_transform.basis * de_lado
	_livre(p + d * dist + Vector3(0, alto, 0), p + Vector3(0, alvo_y, 0), fov)


func _olhar(r: AmigoRobo, dist := 2.8, giro := 0.5, alto := 0.9, alvo_y := 0.6, fov := 46.0) -> void:
	var f := Vector3(sin(r.rotation.y), 0, cos(r.rotation.y))
	var d := f.rotated(Vector3.UP, giro)
	var p := r.global_position
	_livre(p + d * dist + Vector3(0, alto, 0), p + Vector3(0, alvo_y, 0), fov)


## O robô do jogador perto do lugar (para os ícones aparecerem), mas fora da foto.
func _jogador_perto(l: Node3D, longe := 16.0) -> void:
	var f := -l.global_transform.basis.z
	f.y = 0.0
	var p := l.global_position + f.normalized() * longe
	var y: float = m.ilha.altura(p.x, p.z)
	if l == (m.amigos_novos as AmigosNovos).lugares.get(4):
		p = l.global_position + Vector3(-5.0, 0, 3.0)
		var pt := BocaDegelo.piso_teto(p.x, p.z, BocaDegelo.salao.y)
		y = pt.x
	a.teleportar(Vector3(p.x, y + 0.4, p.z), Armadura.Estado.CHAO)


## Espera o robô `k` acordar até a lembrança e fecha a lembrança.
func _ate_achar(an: AmigosNovos, k: int) -> void:
	for i in 600:
		await process_frame
		if an.robos.achados[k]:
			break
	await _esp(5)
	m.memorias.fechar()
	paused = false
	await _esp(10)


## Põe o amigo em `o_que` já chegado (sem a caminhada).
func _forcar(r: AmigoRobo, o_que: String) -> void:
	match o_que:
		"rega":
			r._rega_i = 0
			r._depois = "rega"
			r._pos = (r._ponto_rega(0) as Array)[0]
			r._chegou()
		"banco", "cochilo":
			r._ir_assento(o_que)
			r._pos = r._alvo
			r._chegou()
		_:
			r._depois = o_que
			r._chegou()
	r._aceno = 0.0
	r._longe = false


func _rodar() -> void:
	for x in OS.get_cmdline_user_args():
		if x in ["so_lugares", "so_base"]:
			so = x
		elif not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/amigos_novos/"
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
	var an: AmigosNovos = m.amigos_novos
	var ra: RoboAntigo = m.robo_antigo
	print("lugares: ", an.lugares.keys())
	if so != "so_base":
		await _lugares(an)
	else:
		for k in range(2, 6):
			ra.achar_robo(k)
			await _esp(3)
			m.memorias.fechar()
	if so != "so_lugares":
		await _base(ra)
	quit()


func _lugares(an: AmigosNovos) -> void:
	# ---- o foguista, na fornalha de reserva na frente do Comboio da Neve
	var l: Node3D = an.lugares[2]
	_jogador_perto(l)
	await _esp(60)
	_no_lugar(l, 3.4, 0.45, 1.3, 0.6)
	await _foto("f1_foguista_dormindo")
	_no_lugar(l, 16.0, 0.25, 4.0, 2.0, 50.0)
	await _foto("f2_foguista_longe_comboio")
	an._esquentar(0.55)
	await _esp(10)
	_no_lugar(l, 2.6, 0.2, 0.9, 0.5)
	await _foto("f3_fornalha_esquentando")
	an._esquentar(1.0)
	await _esp(int((AmigosNovos.ACORDA * 0.5) * 60.0))
	_no_lugar(l, 3.4, 0.45, 1.3, 0.7)
	await _foto("f4_foguista_levantando")
	await _esp(int((AmigosNovos.ACORDA * 0.5 + 0.6) * 60.0))
	await _foto("f5_foguista_acenando")
	await _ate_achar(an, 2)
	_no_lugar(l, 4.0, 0.3, 1.6, 0.8)
	await _foto("f6_fornalha_acesa")
	# ---- o marujo, debaixo dos caixotes na areia depois do contêiner
	l = an.lugares[3]
	_jogador_perto(l)
	await _esp(60)
	_no_lugar(l, 3.2, 0.3, 1.3, 0.4)
	await _foto("m1_marujo_caixotes")
	_no_lugar(l, 22.0, 0.2, 7.0, 1.0, 55.0)
	await _foto("m2_marujo_longe_navio")
	an._quebrar_caixote(an._caixotes[0])
	an._quebrar_caixote(an._caixotes[1])
	await _esp(20)
	_no_lugar(l, 3.2, 0.3, 1.3, 0.4)
	await _foto("m3_dois_caixotes_quebrados")
	an._quebrar_caixote(an._caixotes[2])
	an._quebrar_caixote(an._caixotes[3])
	await _esp(int((AmigosNovos.ACORDA + 0.6) * 60.0))
	await _foto("m4_marujo_acenando")
	await _ate_achar(an, 3)
	# ---- o jardineiro, no bloco de gelo do salão da Boca do Degelo
	l = an.lugares[4]
	_jogador_perto(l)
	await _esp(60)
	_no_lugar(l, 3.0, 0.35, 1.0, 0.8)
	await _foto("j1_jardineiro_gelo")
	_no_lugar(l, 9.0, 0.5, 2.5, 1.2, 55.0)
	await _foto("j2_jardineiro_salao")
	an._rachar(Vector3.ZERO, 3)
	await _esp(10)
	_no_lugar(l, 2.4, 0.2, 0.9, 0.8)
	await _foto("j3_gelo_rachado")
	an._rachar(Vector3.ZERO, 3)
	await _esp(25)
	_no_lugar(l, 3.0, 0.35, 1.0, 0.8)
	await _foto("j4_gelo_quebrando")
	await _esp(int((AmigosNovos.ACORDA + 0.4) * 60.0))
	await _foto("j5_jardineiro_com_a_flor")
	await _ate_achar(an, 4)
	# ---- o sanfoneiro, no banco da rua de trás da praça, e os três sinos
	l = an.lugares[5]
	_jogador_perto(l)
	await _esp(60)
	_no_lugar(l, 2.8, 0.35, 1.1, 0.5)
	await _foto("s1_sanfoneiro_dormindo")
	_no_lugar(l, 13.0, -0.3, 5.0, 0.5, 60.0)
	await _foto("s2_banco_e_sinos")
	for i in 3:
		var s: Node3D = an._sinos[i]
		var para := (l.global_position - s.global_position)
		para.y = 0.0
		_livre(s.global_position + para.normalized() * 2.4 + Vector3(0, -0.6, 0), s.global_position + Vector3(0, -0.5, 0), 46.0)
		await _esp(5)
		await _foto("s3_sino_%d" % i)
	an.tocar_sino(0)
	await _esp(30)
	_no_lugar(l, 2.8, 0.35, 1.1, 0.5)
	await _foto("s4_sanfoneiro_mexendo")
	an.tocar_sino(1)
	await _esp(20)
	an.tocar_sino(2)
	await _esp(int((AmigosNovos.ACORDA + 0.6) * 60.0))
	await _foto("s5_sanfoneiro_acenando")
	await _ate_achar(an, 5)


func _base(ra: RoboAntigo) -> void:
	ra.achar_robo(0)
	await _esp(3)
	m.memorias.fechar()
	ra.achar_robo(1)
	await _esp(3)
	m.memorias.fechar()
	paused = false
	# o robô do jogador longe, para não roubar a cena
	a.teleportar(Vector3(60.0, m.ilha.altura(60.0, 120.0) + 0.4, 120.0), Armadura.Estado.CHAO)
	await _esp(60)
	var fog: AmigoRobo = ra.amigos[2]
	var mar: AmigoRobo = ra.amigos[3]
	var jar: AmigoRobo = ra.amigos[4]
	var san: AmigoRobo = ra.amigos[5]
	for r: AmigoRobo in [fog, mar, jar, san]:
		print(r.tipo, " lugares ", r.lugares.keys())
	_forcar(fog, "fogo")
	_forcar(mar, "pesca")
	_forcar(jar, "rega")
	_forcar(san, "toco")
	await _esp(120)
	_olhar(fog, 2.8, 0.6, 1.0, 0.5)
	await _foto("b1_foguista_fogo")
	_olhar(mar, 3.2, -0.7, 1.2, 0.4)
	await _foto("b2_marujo_pesca")
	_olhar(mar, 4.5, 0.9, 1.6, 0.0, 55.0)
	await _foto("b2b_marujo_pesca_linha")
	await _esp(60)
	_olhar(jar, 2.6, 0.9, 1.1, 0.5)
	await _foto("b3_jardineiro_rega")
	_forcar(jar, "flores")
	await _esp(30)
	_olhar(jar, 3.4, 0.5, 1.4, 0.3)
	await _foto("b4_jardineiro_flores")
	_olhar(san, 2.6, 0.5, 1.0, 0.5)
	await _foto("b5_sanfoneiro_toco")
	var tb := BaseVale.t_base
	_livre(tb * Vector3(6.6 + 7.5, 4.5, -9.2 - 7.5), tb * Vector3(6.6, 0.6, -9.2), 55.0)
	await _foto("b6_base_de_dia")
	# ---- a festa na fogueira
	m.ciclo.hora = 21.0
	await _esp(1500)
	for r: AmigoRobo in ra.amigos:
		if r:
			print(r.tipo, " na festa: ", r.estado, " ", r._depois)
	_livre(tb * Vector3(6.6 + 6.5, 3.2, -9.2 - 6.5), tb * Vector3(6.6, 0.6, -9.2), 55.0)
	await _foto("n1_festa_longe")
	_olhar(san, 2.6, 0.5, 1.0, 0.6)
	await _foto("n2_festa_sanfoneiro")
	_olhar(jar, 3.0, 0.3, 1.1, 0.6)
	await _foto("n3_festa_danca")
	_olhar(fog, 2.8, 0.6, 1.0, 0.5)
	await _foto("n4_festa_foguista")
