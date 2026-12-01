class_name Respiro
extends RefCounted

## Enquanto o mundo é montado, um passo pode levar segundos sem o motor voltar ao laço principal, e a janela
## fica sem atender o sistema. O Windows marca a janela que passa 5 s assim como "Não está respondendo" e,
## se a pessoa clica, oferece fechar o jogo: visto num laptop com i5-8265U em 2026-11-30, onde a abertura
## levou 2 min e passou metade dela assim (doc §173). `agora()` atende a janela, sem entregar tecla nem
## clique a ninguém, quando já faz um quarto de segundo da última vez; vai nos laços longos da montagem.
## Os quadros normais atendem a janela sozinhos. Só vale durante a abertura (`ligado`, que o main liga e
## desliga): no jogo, descartar teclas e cliques no meio de um laço comeria comandos do jogador.

const INTERVALO := 250  # ms entre um atendimento e outro
const LIMIAR := 300  # ms: uma parada maior que isto fica anotada quando `medindo`

static var ligado := false
static var _ult := 0
static var _de := ""
static var _de_pilha := ""
static var medindo := false  # tools/medir_carga.gd liga: anota as paradas longas e onde terminaram
static var maior := 0
static var paradas: Array[String] = []


static var mem_limiar := 0.0  # MB; acima de zero, avisa quem fez a memória crescer mais que isso (medir_memoria)
static var _mem := 0.0


static func agora() -> void:
	if not ligado:
		return
	if mem_limiar > 0.0:
		var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		if mem - _mem > mem_limiar:
			print("MEM %+7.1f MB (%6.0f MB) até %s" % [mem - _mem, mem, _pilha(2)])
		_mem = mem
	var t := Time.get_ticks_msec()
	if t - _ult < INTERVALO:
		return
	_atender()
	marcar(t, "")


## Atende a janela sem entregar tecla nem clique ao jogo: o sistema é atendido (o pedido de fechar inclusive)
## e a entrada chega a uma janela que, só naquele instante, não aceita entrada. O
## `force_process_and_drop_events` da Godot não servia: no Windows ele passa todas as mensagens ao tratamento
## padrão do sistema, e o X da janela (ou Alt+F4) no meio da abertura destruía a janela com o jogo ainda
## rodando, sem nunca sair (laptop do teste, 2026-11-30: processo vivo 4 min depois, sem janela, doc §174).
static func _atender() -> void:
	var arvore := Engine.get_main_loop() as SceneTree
	var raiz: Window = arvore.root if arvore else null
	if raiz == null:
		DisplayServer.process_events()
		return
	var antes := raiz.is_input_disabled()
	raiz.set_disable_input(true)
	DisplayServer.process_events()
	raiz.set_disable_input(antes)


static func _pilha(de := 3) -> String:
	return " < ".join(get_stack().slice(de, de + 3).map(func(f: Dictionary) -> String: return "%s:%d" % [String(f["source"]).get_file(), f["line"]]))


## Um atendimento da janela no tempo `t` (o laço principal chama com o nome "quadro" pela ferramenta de medir).
static func marcar(t: int, quem: String) -> void:
	if medindo and _ult > 0:
		var gap := t - _ult
		maior = maxi(maior, gap)
		if gap > LIMIAR:
			paradas.append("%5d ms  depois de [%s] %s  até %s" % [gap, _de, _de_pilha, quem if quem != "" else _pilha()])
	_ult = t
	_de = Tempos.ultimo
	if medindo:
		_de_pilha = quem if quem != "" else _pilha()
