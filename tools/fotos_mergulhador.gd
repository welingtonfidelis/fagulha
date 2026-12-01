extends SceneTree
# Fotos do mergulhador achado na lagoa da clareira (doc §144, §177): sentado na beira, de lado, de frente, de
# trás e de longe, e nadando; no log, a altura do chão e da água debaixo dos pés dele.
# Uso: godot --path . -s tools/fotos_mergulhador.gd -- --teste-vale <pasta>/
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


## A câmera olhando o amigo: `giro` 0 é de frente para ele, positivo vai para a direita dele.
func _olhar(r: AmigoRobo, dist := 2.8, giro := 0.5, alto := 0.9, alvo_y := 0.6, fov := 46.0) -> void:
	var f := Vector3(sin(r.rotation.y), 0, cos(r.rotation.y))
	var d := f.rotated(Vector3.UP, giro)
	var p := r.global_position
	_livre(p + d * dist + Vector3(0, alto, 0), p + Vector3(0, alvo_y, 0), fov)


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	for x in args:
		if x.ends_with("/"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/mergulhador/"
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
	a.recomecar()
	var ra: RoboAntigo = m.robo_antigo
	await _esp(20)
	ra.achar_robo(1)
	await _esp(10)
	m.memorias.fechar()
	paused = false
	await _esp(30)
	# o robô do jogador longe, para não roubar a cena (e sem acenos)
	a.teleportar(Vector3(60.0, m.ilha.altura(60.0, 120.0) + 0.4, 120.0), Armadura.Estado.CHAO)
	await _esp(30)
	var mer: AmigoRobo
	for r in ra.amigos:
		if r and r.tipo == "mergulhador":
			mer = r
	var v: Vale = m.ilha
	var beira: Array = mer.lugares["beira"]
	var p: Vector3 = beira[0]
	var f: Vector3 = beira[1]
	print("BEIRA em ", p, " virado para ", f, " água ", mer.nivel_agua, " roda ", mer.roda.size())
	# o chão e a água na linha em que ele está virado (para a frente são as pernas dele)
	for k in range(-8, 13):
		var q := p + f * (k * 0.15)
		print("  linha %+.2f m: chão %.3f água %.3f (água - chão %+.3f)" % [k * 0.15, v.altura(q.x, q.z), v.agua(q.x, q.z), v.agua(q.x, q.z) - v.altura(q.x, q.z)])
	mer._pos = p
	mer._yaw = AmigoRobo._yaw_de(f)
	mer._parar("beira")
	mer._aceno = 0.0
	mer._longe = false
	await _esp(60)
	_olhar(mer, 2.4, PI * 0.5, 0.75, 0.15, 46.0)
	await _foto("b1_beira_de_lado")
	_olhar(mer, 2.4, -PI * 0.5, 0.75, 0.15, 46.0)
	await _foto("b2_beira_do_outro_lado")
	_olhar(mer, 3.0, 0.5, 0.9, 0.2)
	await _foto("b3_beira_de_frente")
	_olhar(mer, 3.2, PI - 0.4, 1.2, 0.2)
	await _foto("b4_beira_de_tras")
	# como o jogador vê chegando da base: de pé no chão, uns 7 m para trás dele
	var pb := BaseVale.t_base.origin - mer.global_position
	pb.y = 0.0
	pb = pb.normalized()
	var de := mer.global_position + pb * 7.0 + Vector3(pb.z, 0, -pb.x) * 1.5
	_livre(Vector3(de.x, v.altura(de.x, de.z) + 1.5, de.z), mer.global_position + Vector3(0, 0.3, 0), 50.0)
	await _foto("b5_chegando_da_base")
	_olhar(mer, 8.0, 0.25, 3.6, 0.3, 50.0)
	await _foto("b6_beira_longe")
	if not mer.roda.is_empty():
		mer._pos = mer.roda[0]
		mer._parar("nadando")
		await _esp(90)
		_olhar(mer, 3.4, 0.6, 1.4, -0.1)
		await _foto("n1_nadando")
	quit()
