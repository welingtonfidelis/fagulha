extends SceneTree
# Mede as paradas da abertura: o maior intervalo em que a janela fica sem ser atendida (nem por um quadro nem
# pelo Respiro), do começo até o robô estar no mundo, e onde cada parada longa terminou. No Windows, uma
# janela que passa 5 s sem ser atendida vira "Não está respondendo" (doc §173).
# Uso: godot --path . -s tools/medir_carga.gd -- --teste-vale --carregando [--sem-cache] [--sondas]
var ultimo := 0
var maior_quadro := 0


func _initialize() -> void:
	Respiro.medindo = true
	ultimo = Time.get_ticks_msec()
	Respiro.marcar(ultimo, "início")
	process_frame.connect(_quadro)
	physics_frame.connect(func() -> void: _fase("física"))
	RenderingServer.frame_pre_draw.connect(func() -> void:
		_fase("antes do desenho")
		if sondas:
			_ver_sondas()
			_sondar())
	RenderingServer.frame_post_draw.connect(func() -> void: _fase("depois do desenho"))
	_rodar()


func _quadro() -> void:
	var t := Time.get_ticks_msec()
	_t_quadro = Time.get_ticks_usec()
	maior_quadro = maxi(maior_quadro, t - ultimo)
	ultimo = t
	_fase("quadro")
	Respiro.marcar(t, "quadro")


## Sondas: um nó vazio depois de cada filho do main e do mapa. O _process roda na ordem da árvore, então o
## intervalo entre duas sondas é o que o filho do meio gastou no seu _process (achar quem pesa num quadro).
class Sonda extends Node:
	var depois_de := ""
	static var marcas: Array = []
	func _process(_d: float) -> void:
		marcas.append([Time.get_ticks_usec(), depois_de])


var _m: Node
var sondas := "--sondas" in OS.get_cmdline_user_args()  # as sondas pesam com milhares de filhos: só quando pedidas


class Ponta extends Node:
	var nome := ""
	func _process(_d: float) -> void:
		Sonda.marcas.append([Time.get_ticks_usec(), nome])


func _sondar() -> void:
	if _m == null:
		return
	if not _m.has_meta("pontas"):
		_m.set_meta("pontas", true)
		var a := Ponta.new()
		a.nome = "PRIMEIRO _process"
		a.process_priority = -1000000
		_m.add_child(a)
		var b := Ponta.new()
		b.nome = "ÚLTIMO _process"
		b.process_priority = 1000000
		_m.add_child(b)
	for pai: Node in [_m, _m.get_node_or_null("Mapa")]:
		if pai == null:
			continue
		for c in pai.get_children():
			if c is Sonda or c.has_meta("sondado"):
				continue
			c.set_meta("sondado", true)
			var s := Sonda.new()
			s.depois_de = "%s/%s" % [pai.name, c.name]
			c.add_sibling(s)


func _ver_sondas() -> void:
	var ms: Array = Sonda.marcas
	ms.push_front([_t_quadro, "sinal process_frame"])
	ms.append([Time.get_ticks_usec(), "antes do desenho"])
	for i in range(1, ms.size()):
		var gap: int = int(ms[i][0]) - int(ms[i - 1][0])
		if gap > 150000:
			print("SONDA %d ms no _process entre [%s] e [%s]" % [gap / 1000, ms[i - 1][1], ms[i][1]])
	Sonda.marcas.clear()


var _t_quadro := 0
var _fase_t := 0
var _fase_nome := ""


## As fases de cada quadro: o que levou mais de 0,3 s entre uma e outra.
func _fase(nome: String) -> void:
	var t := Time.get_ticks_msec()
	if _fase_t > 0 and t - _fase_t > 300:
		print("FASE %d ms de [%s] a [%s] (passo %s)" % [t - _fase_t, _fase_nome, nome, Tempos.ultimo])
	_fase_t = t
	_fase_nome = nome


func _rodar() -> void:
	Main.abertura_vista = true
	var m: Node = load("res://scenes/main.tscn").instantiate()
	_m = m
	root.add_child(m)
	while m.get("pausa") == null or not (m.get("pausa") as Node).is_inside_tree() or m.get("armadura") == null:
		await process_frame
	for c in m.get_children():
		if c.get_script() and String(c.get_script().resource_path).ends_with("testes_vale.gd"):
			c.queue_free()
	for i in 30:
		await process_frame
	print("TOTAL %.1f s; maior intervalo entre quadros %.2f s; maior tempo sem atender a janela %.2f s" % [
		Time.get_ticks_msec() / 1000.0, maior_quadro / 1000.0, Respiro.maior / 1000.0])
	for l in Respiro.paradas:
		print(l)
	quit()
