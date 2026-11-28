extends SceneTree
# Rascunho das animações de espera (2026-11-28, doc §169): grava as nove, com o robô parado diante da base,
# quadro a quadro (um JPG por quadro, numa pasta por animação), para virar vídeo. A `Espera` só toca aqui, forçada
# uma de cada vez (o rascunho foi aprovado em 2026-11-28; no jogo ela sorteia sozinha).
# Rodar com o tempo fixo, para o vídeo sair na velocidade certa:
# godot --path . --fixed-fps 30 -s tools/rascunho_espera.gd -- --teste-vale <pasta>/ [--so arma,rabo]
var m: Node
var a: Armadura
var v: ArmaduraVisual
var pasta := ""
var cam: Camera3D
var so: Array = []
const FPS := 30
const ORDEM := ["arma", "olhar", "jato_pe", "espreguicar", "sacudir", "frio", "chuva", "cochilo", "rabo"]
const ACORDA := 11.5  # o cochilo não acaba sozinho: aqui um "botão" acorda o robô
const TEMPO_COCHILO := 14.0
const LARG := 1280
const ALT := 720
# de onde a câmera olha: graus para a direita do robô (negativo: a esquerda), distância e altura do alvo, em
# alturas do robô
const VISTA := {
	"arma": [38.0, 2.9, 0.55], "olhar": [-28.0, 3.0, 0.5], "jato_pe": [-48.0, 3.1, 0.5],
	"espreguicar": [-30.0, 3.4, 0.62], "sacudir": [-25.0, 3.0, 0.5], "frio": [-22.0, 2.7, 0.55],
	"chuva": [40.0, 3.1, 0.55], "cochilo": [-35.0, 2.6, 0.32], "rabo": [-30.0, 3.4, 0.5],
}


func _initialize() -> void:
	_rodar()


func _quadros(n: int) -> void:
	for i in n:
		await process_frame


func _esconder() -> void:
	for c in m.get_children():
		if c is CanvasLayer:
			c.visible = false


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		var x := args[i]
		if x == "--so" and i + 1 < args.size():
			so = Array(args[i + 1].split(","))
		elif not x.begins_with("--") and (i == 0 or (args[i - 1] != "--so" and args[i - 1] != "--poses")):
			pasta = x
	if pasta == "":
		pasta = "/tmp/rascunho_espera/"
	DirAccess.make_dir_recursive_absolute(pasta)
	Main.abertura_vista = true
	InteriorCilindro.ativo = true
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
	m.ciclo.hora = 10.0
	m.ciclo.parado = true
	a = m.armadura
	if m.memorias:
		m.memorias.fechar()
	a.recomecar()
	await _quadros(20)
	var b := BaseVale.boca_cilindro
	var eixo: Vector3 = m.oficina._eixo()
	var p := b + eixo * 40.0
	a.teleportar(Vector3(p.x, m.ilha.altura(p.x, p.z) + 0.4, p.z), Armadura.Estado.CHAO)
	await _quadros(90)
	_esconder()
	_sem_capim()
	cam = Camera3D.new()
	root.add_child(cam)
	v = a.visual
	v.vestir_melhorias(["arma_pistola"])
	await _quadros(10)
	var poses := args.find("--poses")
	if poses >= 0 and poses + 1 < args.size():
		# conferência: cada "nome:tempo" vira uma foto de quatro lados (frente, direita do robô, esquerda, cima)
		for item in args[poses + 1].split(","):
			var par := item.split(":")
			await _quatro_lados(par[0], float(par[1]))
		quit()
		return
	for nome: String in ORDEM:
		if so.is_empty() or nome in so:
			await _gravar(nome)
	print("pronto")
	quit()


## O capim alto tampava as pernas: os blocos de capim perto do robô somem no rascunho (a animação é que está
## em foco; as árvores, as flores e o chão ficam).
func _sem_capim() -> void:
	for n in m.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var mat: Material = g.material_override
		if mat == null and g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh and (g as MultiMeshInstance3D).multimesh.mesh:
			var me := (g as MultiMeshInstance3D).multimesh.mesh
			if me.get_surface_count() > 0:
				mat = me.surface_get_material(0)
		if mat is ShaderMaterial and (mat as ShaderMaterial).shader and String((mat as ShaderMaterial).shader.resource_path).ends_with("vale_capim.gdshader"):
			var bb := g.global_transform * g.get_aabb()
			if bb.grow(30.0).has_point(a.global_position + Vector3.UP * 0.5):
				g.visible = false


func _camera(nome: String) -> void:
	var vis: Array = VISTA[nome]
	var h: float = a.altura_corpo()
	var frente := -v.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var direita := frente.cross(Vector3.UP).normalized()
	var ang := deg_to_rad(float(vis[0]))
	var alvo := a.global_position + Vector3.UP * h * float(vis[2])
	cam.current = true
	cam.fov = 32.0
	cam.global_position = alvo + (frente * cos(ang) + direita * sin(ang)) * h * float(vis[1]) * 0.78 + Vector3.UP * h * 0.08
	cam.look_at(alvo, Vector3.UP)


func _gravar(nome: String) -> void:
	if nome == "chuva":
		m.ciclo.chovendo = true
		m.ciclo.chuva = 1.0
		m.ciclo._fim_chuva = 1.0e9
		await _quadros(60)
	if nome == "rabo":
		var gato := {}
		for parte: String in Corpo.PARTES:
			gato[parte] = "gato"
		v.vestir_corpo(gato)
		await _quadros(20)
	await _quadros(15)
	_camera(nome)
	DirAccess.make_dir_recursive_absolute(pasta + nome)
	var dura: float = TEMPO_COCHILO if nome == "cochilo" else float(Espera.DURA[nome]) + 0.5
	var n := int(dura * FPS)
	Espera.forcada = nome
	for i in n:
		var tt := float(i) / FPS
		if nome == "cochilo" and i == int(ACORDA * FPS):
			Espera.forcada = ""
			v.espera.acordar(a)
		elif nome != "cochilo" and i == int(float(Espera.DURA[nome]) * FPS):
			Espera.forcada = ""
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(LARG, ALT, Image.INTERPOLATE_BILINEAR)
		img.save_jpg(pasta + "%s/%04d.jpg" % [nome, i], 0.9)
		if "--log-cabeca" in OS.get_cmdline_user_args():
			var rc := (v.j["cabeca"] as Node3D).rotation_degrees
			print("CAB %.3f %.2f %.2f %.2f" % [tt, rc.x, rc.y, rc.z])
	Espera.forcada = ""
	if nome == "chuva":
		m.ciclo.chovendo = false
		m.ciclo.chuva = 0.0
	await _quadros(30)
	print("gravou ", nome, " (", n, " quadros)")


func _quatro_lados(nome: String, quando: float) -> void:
	if nome == "rabo":
		var gato := {}
		for parte: String in Corpo.PARTES:
			gato[parte] = "gato"
		v.vestir_corpo(gato)
		await _quadros(20)
	await _quadros(20)
	Espera.forcada = nome
	await _quadros(int(quando * FPS))
	var h: float = a.altura_corpo()
	var frente := -v.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var direita := frente.cross(Vector3.UP).normalized()
	var alvo := a.global_position + Vector3.UP * h * 0.45
	var vistas := [frente, direita, -direita, Vector3.UP]
	var imgs: Array[Image] = []
	get_root().get_tree().paused = true
	for d: Vector3 in vistas:
		cam.current = true
		cam.fov = 32.0
		var up := Vector3.UP if d != Vector3.UP else frente
		cam.global_position = alvo + d * h * 2.4
		cam.look_at(alvo, up)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
		imgs.append(img)
	get_root().get_tree().paused = false
	var folha := Image.create(1280, 720, false, imgs[0].get_format())
	for k in 4:
		folha.blit_rect(imgs[k], Rect2i(0, 0, 640, 360), Vector2i((k % 2) * 640, (k / 2) * 360))
	folha.save_jpg(pasta + "pose_%s_%.1f.jpg" % [nome, quando], 0.9)
	print("pose ", nome, " ", quando)
	Espera.forcada = ""
	await _quadros(40)
