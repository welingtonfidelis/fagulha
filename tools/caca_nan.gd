extends Node
# Caça às bolas brancas (doc §178): leva o robô a pontos sorteados do mapa, olha em volta de alturas diferentes e
# procura o que a placa de vídeo estraga. Duas medidas em cada vista:
# - na imagem final, os pixels pretos cercados de claro (no meio do capim, um preto puro não é sombra);
# - no buffer de cor antes do tonemap (um efeito de compositor, `Detector`), os pixels NaN, infinitos e
#   negativos. Um NaN ou infinito no buffer o glow espalha numa bola.
# Em cada achado, um raio pelo pixel diz o que está ali.
# No projeto: godot --path . tools/caca_nan.tscn -- --teste-vale [<pasta>/] [--pontos=N] [--semente=N]
#   [--area=x0,z0,x1,z1] [--hora=H] [--dividir]
# Numa build exportada (que não roda `-s`): um override.cfg ao lado do executável com
#   [autoload]
#   CacaNan="*/caminho/caca_nan.gd"
# e ./Fagulha.x86_64 -- --teste-vale <pasta>/ [...]
# O `--teste-vale` é obrigatório: deixa o jogo salvo de fora (Guardado.ativo falso). A área padrão é o vale
# (-1150 a 1150 m); a hora, 10. Com --dividir, nas quatro primeiras vistas ruins esconde um shader de cada vez e
# diz qual deles some com o defeito. O resumo sai no terminal e em <pasta>/resultado.txt.

const GLSL := """
#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict readonly image2D cor;
layout(set = 0, binding = 1, std430) restrict buffer Conta {
	uint nan; uint inf; uint neg; uint px_nan; uint px_inf; uint px_neg;
} conta;
uint marca(ivec2 p) {
	return uint(p.x) | (uint(p.y) << 16);
}
void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	ivec2 t = imageSize(cor);
	if (p.x >= t.x || p.y >= t.y) {
		return;
	}
	vec3 c = imageLoad(cor, p).rgb;
	// pelos bits, que a matemática rápida da placa pode sumir com o isnan
	uvec3 b = floatBitsToUint(c);
	uvec3 ex = (b >> 23) & 0xFFu;
	uvec3 ma = b & 0x7FFFFFu;
	bvec3 cheio = equal(ex, uvec3(0xFFu));
	bvec3 sem_mantissa = equal(ma, uvec3(0u));
	bool n = (cheio.x && !sem_mantissa.x) || (cheio.y && !sem_mantissa.y) || (cheio.z && !sem_mantissa.z);
	bool i = (cheio.x && sem_mantissa.x) || (cheio.y && sem_mantissa.y) || (cheio.z && sem_mantissa.z);
	if (n) {
		if (atomicAdd(conta.nan, 1u) == 0u) {
			conta.px_nan = marca(p);
		}
	} else if (i) {
		if (atomicAdd(conta.inf, 1u) == 0u) {
			conta.px_inf = marca(p);
		}
	} else if (min(c.r, min(c.g, c.b)) < -0.001) {
		if (atomicAdd(conta.neg, 1u) == 0u) {
			conta.px_neg = marca(p);
		}
	}
}
"""

## Conta no buffer de cor (antes do tonemap) os pixels NaN, infinitos e negativos de cada quadro, e soma até
## `zerar`.
class Detector extends CompositorEffect:
	var rd: RenderingDevice
	var shader := RID()
	var pipeline := RID()
	var buf := RID()
	var mutex := Mutex.new()
	var soma := [0, 0, 0]  # nan, inf, negativos
	var onde := [Vector2i(-1, -1), Vector2i(-1, -1), Vector2i(-1, -1)]
	var quadros := 0
	var erro := ""

	func _init() -> void:
		effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
		access_resolved_color = true
		rd = RenderingServer.get_rendering_device()
		RenderingServer.call_on_render_thread(_criar)

	func _criar() -> void:
		var src := RDShaderSource.new()
		src.language = RenderingDevice.SHADER_LANGUAGE_GLSL
		src.source_compute = GLSL
		var sp := rd.shader_compile_spirv_from_source(src)
		if sp.compile_error_compute != "":
			erro = sp.compile_error_compute
			return
		shader = rd.shader_create_from_spirv(sp)
		pipeline = rd.compute_pipeline_create(shader)
		var zeros := PackedByteArray()
		zeros.resize(24)
		buf = rd.storage_buffer_create(24, zeros)

	func zerar() -> void:
		mutex.lock()
		soma = [0, 0, 0]
		onde = [Vector2i(-1, -1), Vector2i(-1, -1), Vector2i(-1, -1)]
		quadros = 0
		mutex.unlock()

	func ler() -> Array:
		mutex.lock()
		var r := [soma.duplicate(), onde.duplicate(), quadros]
		mutex.unlock()
		return r

	func _render_callback(_tipo: int, dados: RenderData) -> void:
		if not pipeline.is_valid():
			return
		var rsb := dados.get_render_scene_buffers() as RenderSceneBuffersRD
		if rsb == null:
			return
		# o que o quadro anterior contou (buffer_get_data espera a placa: só serve para ferramenta)
		var lido := rd.buffer_get_data(buf).to_int32_array()
		mutex.lock()
		for k in 3:
			if lido[k] > 0:
				soma[k] += lido[k]
				if onde[k].x < 0:
					onde[k] = Vector2i(lido[3 + k] & 0xFFFF, (lido[3 + k] >> 16) & 0xFFFF)
		quadros += 1
		mutex.unlock()
		rd.buffer_clear(buf, 0, 24)
		var t := rsb.get_internal_size()
		var u0 := RDUniform.new()
		u0.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		u0.binding = 0
		u0.add_id(rsb.get_color_layer(0))
		var u1 := RDUniform.new()
		u1.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u1.binding = 1
		u1.add_id(buf)
		var us := UniformSetCacheRD.get_cache(shader, 0, [u0, u1])
		var cl := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(cl, pipeline)
		rd.compute_list_bind_uniform_set(cl, us, 0)
		rd.compute_list_dispatch(cl, (t.x + 7) / 8, (t.y + 7) / 8, 1)
		rd.compute_list_end()


var m: Node
var a: Node3D
var cam: Camera3D
var det: Detector
var pasta := ""
var linhas_saida := PackedStringArray()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not ("--teste-vale" in OS.get_cmdline_user_args()):
		push_error("caca_nan: falta --teste-vale (sem ele o jogo salvo seria usado)")
		get_tree().quit(1)
		return
	_rodar()


func _dizer(t: String) -> void:
	print(t)
	linhas_saida.append(t)
	var f := FileAccess.open(pasta + "resultado.txt", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(linhas_saida) + "\n")


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _rodar() -> void:
	var pontos := 60
	var semente := 7
	var dividir := false
	var area := Rect2(-1150.0, -1150.0, 2300.0, 2300.0)
	var hora := 10.0
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--pontos="):
			pontos = int(x.get_slice("=", 1))
		elif x == "--dividir":
			dividir = true
		elif x.begins_with("--semente="):
			semente = int(x.get_slice("=", 1))
		elif x.begins_with("--hora="):
			hora = float(x.get_slice("=", 1))
		elif x.begins_with("--area="):
			var v := x.get_slice("=", 1).split_floats(",")
			area = Rect2(v[0], v[1], v[2] - v[0], v[3] - v[1])
		elif not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = OS.get_user_data_dir() + "/caca_nan/"
	DirAccess.make_dir_recursive_absolute(pasta)
	await get_tree().process_frame
	# numa build, a cena de começo (Inicio) já abriu: sai para dar lugar ao vale
	var atual := get_tree().current_scene
	if atual and atual != self:
		atual.queue_free()
	Main.abertura_vista = true
	m = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(m)
	while m.get("pausa") == null or not (m.get("pausa") as Node).is_inside_tree():
		await get_tree().process_frame
	for c in m.get_children():
		if c.get_script() and String(c.get_script().resource_path).ends_with("testes_vale.gd"):
			c.queue_free()
	if m.pausa.visible:
		m.pausa.call("_continuar")
	get_tree().paused = false
	await _quadros(60)
	m.ciclo.hora = hora
	m.ciclo.parado = true
	a = m.armadura
	if m.memorias:
		m.memorias.fechar()
	for c in m.get_children():
		if c is CanvasLayer:
			c.visible = false
	cam = Camera3D.new()
	get_tree().root.add_child(cam)
	cam.current = true
	cam.far = 6000.0
	cam.fov = 70.0
	det = Detector.new()
	cam.compositor = Compositor.new()
	cam.compositor.compositor_effects = [det]
	await _quadros(5)
	if det.erro != "":
		_dizer("CACA erro no detector: " + det.erro)
	var esp: PhysicsDirectSpaceState3D = (m as Node3D).get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var vistas := 0
	var ruins := 0
	var totais := [0, 0, 0, 0]  # pretos na imagem, nan, inf, negativos
	var com := [0, 0, 0, 0]  # vistas com cada um
	var fotos := 0
	var achados := {}
	var feitos := 0
	var tentativas := 0
	var divididas := 0
	var atu := get_node_or_null("/root/Atualizacao")
	_dizer("CACA área (%.0f, %.0f) a (%.0f, %.0f), hora %.1f, %s, jogo %s" % [area.position.x, area.position.y, area.end.x,
		area.end.y, hora, RenderingServer.get_video_adapter_name(), atu.get("versao") if atu else "?"])
	while feitos < pontos and tentativas < pontos * 6:
		tentativas += 1
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 1500, z), Vector3(x, -600, z))
		var r := esp.intersect_ray(q)
		if r.is_empty():
			continue
		var chao: Vector3 = r["position"]
		if chao.y < -2.0:
			continue  # fundo do mar
		feitos += 1
		a.call("teleportar", chao + Vector3(0, 0.5, 0), Armadura.Estado.CHAO)
		await _quadros(40)
		for v in 6:
			var yaw := rng.randf() * TAU
			var alto: float = [2.6, 2.6, 6.0, 14.0, 30.0, 60.0][v]
			var longe: float = [6.5, 4.0, 10.0, 16.0, 30.0, 50.0][v]
			var tras := Vector3(sin(yaw), 0, cos(yaw)) * longe
			cam.global_position = chao + tras + Vector3(0, alto, 0)
			var olha := chao - tras * 1.5 + Vector3(0, 0.5, 0)
			cam.look_at(olha, Vector3.UP)
			await _quadros(2)
			det.zerar()
			var img := await _foto()
			var cont := _contar(img)
			var lido := det.ler()
			var s: Array = lido[0]
			var conta := [int(cont[0]), int(s[0]), int(s[1]), int(s[2])]
			vistas += 1
			for k in 4:
				totais[k] += conta[k]
				if conta[k] > 0:
					com[k] += 1
			if conta[0] == 0 and conta[1] == 0 and conta[2] == 0:
				continue
			ruins += 1
			# o lugar: o primeiro NaN, senão o primeiro infinito, senão o primeiro pixel preto
			var px: Vector2i = cont[1]
			if conta[1] > 0:
				px = lido[1][0]
			elif conta[2] > 0:
				px = lido[1][1]
			var o := "?"
			var ro := cam.project_ray_origin(Vector2(px))
			var rq := PhysicsRayQueryParameters3D.create(ro, ro + cam.project_ray_normal(Vector2(px)) * 3000.0)
			var rr := esp.intersect_ray(rq)
			var dist := -1.0
			if not rr.is_empty():
				var col: Object = rr["collider"]
				o = str((col as Node).get_path()) if col is Node else str(col)
				dist = ro.distance_to(rr["position"])
			achados[o] = int(achados.get(o, 0)) + 1
			_dizer("CACA ponto %d vista %d em (%.0f, %.0f, %.0f): pretos %d, nan %d, inf %d, neg %d (em %d quadros); em %s -> %s a %.0f m" % [
				feitos, v, chao.x, chao.y, chao.z, conta[0], conta[1], conta[2], conta[3], lido[2], px, o, dist])
			if fotos < 12:
				fotos += 1
				img.save_png(pasta + "caca_%02d_%d.png" % [feitos, v])
			if dividir and divididas < 4:
				divididas += 1
				await _dividir(feitos, v)
	_dizer("CACA fim: %d vistas em %d pontos, %d ruins; pretos %d (em %d vistas), nan %d (%d), inf %d (%d), neg %d (%d)" % [
		vistas, feitos, ruins, totais[0], com[0], totais[1], com[1], totais[2], com[2], totais[3], com[3]])
	for o in achados:
		_dizer("CACA onde: %s (%d vistas)" % [o, achados[o]])
	get_tree().quit()


func _foto() -> Image:
	await _quadros(3)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	return img


## Os pixels pretos cercados de halo claro: [quantos, o primeiro].
func _contar(img: Image) -> Array:
	var w := img.get_width()
	var h := img.get_height()
	var dados := img.get_data()
	var n := 0
	var primeiro := Vector2i(-1, -1)
	# procura os bytes zerados (em C++), e só olha de perto os que têm os três canais quase 0
	var i := dados.find(0)
	var passos := 0
	while i != -1 and passos < 40000:
		passos += 1
		var pix := i / 3
		var b := pix * 3
		if dados[b] <= 3 and dados[b + 1] <= 3 and dados[b + 2] <= 3:
			var px := pix % w
			var py := pix / w
			if px >= 8 and py >= 8 and px < w - 8 and py < h - 8:
				var halo := (img.get_pixel(px + 6, py).get_luminance() + img.get_pixel(px - 6, py).get_luminance()
					+ img.get_pixel(px, py + 6).get_luminance() + img.get_pixel(px, py - 6).get_luminance()) / 4.0
				if halo > 0.45:
					n += 1
					if primeiro.x < 0:
						primeiro = Vector2i(px, py)
		i = dados.find(0, b + 3)
	return [n, primeiro]


## Quanto defeito há na vista em seis quadros: pretos na imagem + NaN + infinitos no buffer.
func _medir() -> int:
	var soma := 0
	for k in 6:
		det.zerar()
		var img := await _foto()
		var s: Array = det.ler()[0]
		soma += int(_contar(img)[0]) + int(s[0]) + int(s[1])
	return soma


## Esconde um shader de cada vez (todas as peças que o usam) e mede de novo.
func _dividir(ponto: int, vista: int) -> void:
	var grupos := {}
	for no in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := no as GeometryInstance3D
		if not g.is_visible_in_tree() or g.layers == 0:
			continue
		var mats: Array = [g.material_override, g.material_overlay]
		var malha: Mesh = null
		if g is MeshInstance3D:
			malha = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			malha = (g as MultiMeshInstance3D).multimesh.mesh
		if malha:
			for k in malha.get_surface_count():
				mats.append(malha.surface_get_material(k))
				if g is MeshInstance3D:
					mats.append((g as MeshInstance3D).get_surface_override_material(k))
		var nomes := {}
		for mt in mats:
			if mt is ShaderMaterial and (mt as ShaderMaterial).shader:
				nomes[(mt as ShaderMaterial).shader.resource_path.get_file()] = true
			elif mt is BaseMaterial3D:
				nomes["(padrão)"] = true
		if nomes.is_empty():
			nomes[g.get_class()] = true
		for nome in nomes:
			if not grupos.has(nome):
				grupos[nome] = []
			(grupos[nome] as Array).append(g)
	var base := await _medir()
	_dizer("CACA dividir ponto %d vista %d: %d em 6 quadros, %d shaders" % [ponto, vista, base, grupos.size()])
	if base == 0:
		return
	var linhas := []
	for nome in grupos:
		var lista: Array = grupos[nome]
		var antes := []
		for g in lista:
			antes.append((g as GeometryInstance3D).layers if is_instance_valid(g) else 0)
			if is_instance_valid(g):
				(g as GeometryInstance3D).layers = 0
		var soma := await _medir()
		for j in lista.size():
			if is_instance_valid(lista[j]):
				(lista[j] as GeometryInstance3D).layers = antes[j]
		linhas.append([soma, nome, lista.size()])
	linhas.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for l in linhas.slice(0, 6):
		_dizer("CACA   sem %s (%d peças): %d" % [l[1], l[2], l[0]])
