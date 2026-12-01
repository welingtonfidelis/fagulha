class_name ModoTela
extends RefCounted
## Tela cheia ou janela (Ajustes, doc §174). O jogo abre em tela cheia; em janela, ela fica do tamanho do jogo
## (1600×900), ou menor se a tela for pequena, no meio da tela. Só o jogo de verdade segue o ajuste: nos testes
## e nas fotos (qualquer argumento que não seja dos de jogar) e na Godot do Mac de desenvolvimento, a janela
## fica como abriu.

const SO_PARA_JOGAR := ["--tempos", "--sem-abertura"]
const TAMANHO := Vector2i(1600, 900)

static var ligado := false
static var _decidido := false
static var _arrumada := false  # a janela já foi posta no tamanho e no meio nesta vez que o jogo abriu


## Decide uma vez, no começo, se a janela segue o ajuste.
static func preparar() -> void:
	if _decidido:
		return
	_decidido = true
	var de_teste := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--") and not a in SO_PARA_JOGAR:
			de_teste = true
	ligado = not de_teste and DisplayServer.get_name() != "headless" and (OS.has_feature("template") or not OS.has_feature("macos"))


## Põe a janela como o ajuste pede (o main chama de novo quando o ajuste muda).
static func aplicar() -> void:
	preparar()
	if not ligado:
		return
	var modo := DisplayServer.window_get_mode()
	var esta_cheia := modo == DisplayServer.WINDOW_MODE_FULLSCREEN or modo == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if bool(Guardado.ajuste("tela_cheia")):
		_arrumada = false  # voltando para janela, ela é arrumada de novo
		if not esta_cheia:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if esta_cheia:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	elif _arrumada:
		return  # já está em janela (ou maximizada pela pessoa), do tamanho e no lugar que ela deixou
	elif modo != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	# na primeira vez sempre arruma: numa tela menor que 1600×900 o Windows abre a janela cortada, com a barra
	# de título para fora da tela (laptop 1366×768 do teste de 2026-11-30)
	_arrumada = true
	var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var cabe := minf(1.0, minf(area.size.x * 0.92 / TAMANHO.x, area.size.y * 0.92 / TAMANHO.y))
	var tam := Vector2i(roundi(TAMANHO.x * cabe), roundi(TAMANHO.y * cabe))
	DisplayServer.window_set_size(tam)
	# a posição e o tamanho da Godot são os de dentro da janela: a barra de título e as bordas entram na conta
	# para a janela inteira ficar no meio, com a barra à vista
	var borda := DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	var canto := DisplayServer.window_get_position() - DisplayServer.window_get_position_with_decorations()
	var pos := area.position + (area.size - tam - borda) / 2 + canto
	DisplayServer.window_set_position(Vector2i(maxi(pos.x, area.position.x + canto.x), maxi(pos.y, area.position.y + canto.y)))
