class_name Tempos
extends RefCounted

## Quanto cada passo da montagem do mundo leva (`--tempos` imprime). Serve para saber o que vale guardar.

static var _t := 0
static var _mem := 0.0
static var ligado := false
static var ultimo := ""  # o último passo marcado (Respiro anota onde as paradas acontecem)


static func marca(nome: String) -> void:
	var agora := Time.get_ticks_msec()
	if ligado and _t > 0:
		# e quanto a memória da Godot cresceu no passo (o que pesa na memória, doc §174)
		var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		print("TEMPO %-28s %5d ms  %+7.1f MB (%6.0f MB)" % [nome, agora - _t, mem - _mem, mem])
		_mem = mem
	_t = agora
	ultimo = nome
	# entre um passo e outro a janela é atendida (Respiro)
	Respiro.agora()
