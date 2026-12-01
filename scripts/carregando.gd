class_name Carregando
extends CanvasLayer

## Tela de carregamento: o vale ao amanhecer. Enquanto o mundo é montado o céu clareia e o sol sobe por
## trás dos morros; uma linha fina embaixo mostra quanto falta e o que está sendo feito. A montagem chama
## `mostrar` entre os passos (Ilha.aviso); cada chamada desenha um quadro.

const LARANJA := Color(1.0, 0.62, 0.3)
const ROBO := preload("res://assets/ui/carga_robo.png")
const PES := [Vector2(40, 268), Vector2(62, 252)]  # onde o fogo sai, em pixels da figura


var _tela: Control
var _f := 0.0
var _texto := ""
var _fonte: Font
var _some := 1.0


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fonte = ThemeDB.fallback_font
	_tela = Control.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.draw.connect(_desenhar)
	add_child(_tela)


## Avança a tela para a fração `f` (0 a 1) com o passo `texto`, e espera o quadro ser desenhado.
func mostrar(f: float, texto: String) -> void:
	_f = maxf(_f, f)
	_texto = texto
	_tela.queue_redraw()
	if DisplayServer.get_name() == "headless":
		# sem janela (as baterias de teste) a Godot não desenha e nunca avisa o fim do quadro
		await get_tree().process_frame
		return
	await RenderingServer.frame_post_draw


## O mundo está pronto: a tela some devagar e sai.
func fechar() -> void:
	_f = 1.0
	_texto = ""
	var t := create_tween()
	t.tween_method(func(a: float) -> void:
		_some = a
		if is_instance_valid(_tela):
			_tela.queue_redraw(), 1.0, 0.0, 0.7).set_delay(0.15)
	t.tween_callback(queue_free)


func _morro(tam: Vector2, base: float, alto: float, fase: float, larg: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	var n := 48
	for i in n + 1:
		var x := tam.x * i / n
		var u := float(i) / n * larg + fase
		var y := base - alto * (0.55 + 0.30 * sin(u * 2.1) + 0.15 * sin(u * 5.3 + 1.2))
		pts.append(Vector2(x, y))
	pts.append(Vector2(tam.x, tam.y))
	pts.append(Vector2(0, tam.y))
	_tela.draw_colored_polygon(pts, cor)


func _desenhar() -> void:
	var tam := _tela.size
	var a := _some
	var dia := smoothstep(0.0, 1.0, _f)
	# céu: da noite ao amanhecer, mais claro perto do horizonte
	var alto := Color(0.035, 0.05, 0.085).lerp(Color(0.16, 0.25, 0.40), dia)
	var baixo := Color(0.07, 0.085, 0.12).lerp(Color(0.86, 0.56, 0.34), dia)
	var faixas := 90
	for k in faixas:
		var c := alto.lerp(baixo, pow(float(k) / (faixas - 1), 1.6))
		c.a = a
		_tela.draw_rect(Rect2(0, tam.y * 0.72 * k / faixas, tam.x, tam.y * 0.72 / faixas + 1.0), c)
	# o sol sobe por trás do morro do fundo
	var horizonte := tam.y * 0.66
	var sol := Vector2(tam.x * 0.47, horizonte + tam.y * 0.10 - tam.y * 0.17 * dia)
	_tela.draw_circle(sol, tam.y * 0.11, Color(1.0, 0.72, 0.42, 0.10 * dia * a))
	_tela.draw_circle(sol, tam.y * 0.045, Color(1.0, 0.86, 0.62, (0.25 + 0.75 * dia) * a))
	# três linhas de morros, a de trás mais clara
	var sombra := 0.35 + 0.65 * dia
	_morro(tam, horizonte + tam.y * 0.04, tam.y * 0.20, 0.4, 5.0, Color(0.17 * sombra, 0.24 * sombra, 0.27 * sombra, a))
	_morro(tam, horizonte + tam.y * 0.13, tam.y * 0.17, 2.3, 3.6, Color(0.085 * sombra, 0.16 * sombra, 0.14 * sombra, a))
	_morro(tam, horizonte + tam.y * 0.25, tam.y * 0.15, 5.1, 2.4, Color(0.035 * sombra, 0.075 * sombra, 0.06 * sombra, a))
	_tela.draw_rect(Rect2(0, horizonte + tam.y * 0.24, tam.x, tam.y), Color(0.03 * sombra, 0.065 * sombra, 0.052 * sombra, a))
	# o nome, como na tela de abertura (o negrito do Tablet, com a sombra leve embaixo)
	var k := tam.y / 900.0
	var tn := int(78 * k)
	var largura := tam.x
	_tela.draw_string(Tablet.negrito(), Vector2(2.0 * k, tam.y * 0.30 + 4.0 * k), "Fagulha", HORIZONTAL_ALIGNMENT_CENTER, largura, tn, Color(0, 0, 0, 0.25 * a))
	_tela.draw_string(Tablet.negrito(), Vector2(0, tam.y * 0.30), "Fagulha", HORIZONTAL_ALIGNMENT_CENTER, largura, tn, Color(1.0, 0.97, 0.9, a))
	_tela.draw_string(_fonte, Vector2(0, tam.y * 0.30 + 44.0 * k), "Em Busca do Sossego", HORIZONTAL_ALIGNMENT_CENTER, largura, int(25 * k), Color(1.0, 0.9, 0.78, 0.9 * a))
	# a linha do progresso e o passo
	if _texto != "":
		var larg := tam.x * 0.28
		var x0 := (tam.x - larg) * 0.5
		var y := tam.y * 0.90
		_tela.draw_rect(Rect2(x0, y, larg, 2.0 * k), Color(1, 1, 1, 0.16 * a))
		_tela.draw_rect(Rect2(x0, y, larg * _f, 2.0 * k), Color(LARANJA, a))
		_robo(Vector2(x0 + larg * _f, y - 88.0 * k), k, a)
		var tt := int(15 * k)
		var wt := _fonte.get_string_size(_texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tt).x
		_tela.draw_string(_fonte, Vector2((tam.x - wt) * 0.5, y + 26.0 * k), _texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tt, Color(1, 1, 1, 0.7 * a))


## O robô do jogo voando por cima da linha, na ponta do progresso: sobe, desce e inclina de leve conforme
## avança, com o fogo dos pés tremendo atrás. A figura é o próprio robô (o corpo do começo) visto de lado,
## renderizado por tools/fotos_robo_carga.gd (doc §173).
func _robo(onde: Vector2, k: float, a: float) -> void:
	var tex: Texture2D = ROBO
	var esc := 230.0 * k / tex.get_width()
	var onda := _f * 21.0
	var sobe := sin(onda) * 7.0 * k + sin(onda * 0.37 + 1.0) * 4.0 * k
	var inclina := -cos(onda) * 0.09
	_tela.draw_set_transform(onde + Vector2(0, sobe), inclina, Vector2(esc, esc))
	var meio := tex.get_size() * 0.5
	# o fogo sai da sola dos pés, para trás e um pouco para cima (em pixels da figura)
	var treme := 0.75 + 0.25 * sin(_f * 173.0)
	var rumo := Vector2(-0.86, -0.5)
	var lado := Vector2(-rumo.y, rumo.x)
	for pe: Vector2 in PES:
		var p := pe - meio
		_tela.draw_colored_polygon(PackedVector2Array([p + lado * 24.0, p - lado * 24.0, p + rumo * 170.0 * treme]), Color(LARANJA, 0.9 * a))
		_tela.draw_colored_polygon(PackedVector2Array([p + lado * 12.0, p - lado * 12.0, p + rumo * 85.0 * treme]), Color(1.0, 0.9, 0.7, a))
	_tela.draw_texture(tex, -meio, Color(1, 1, 1, a))
	_tela.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
