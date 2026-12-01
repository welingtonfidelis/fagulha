extends Node
## `godot --headless --path . -- --teste-vale`: bateria da clareira (o mapa de entrada), sem janela.
## Confere o começo de pé, andar e correr, decolar e voar, a lagoa que esfria, o superaquecimento, o
## pouso de herói e de leve, a pedra do mirante, os cervos, o ciclo do dia e a chuva.
## Termina com "VALE OK (N pontos)" ou "VALE FALHOU: x de N" (código 1).

var m: Node
var il: Clareira
var a: Armadura
var cam: CameraVoo
var ciclo: CicloDia
var falhas := 0
var chovendo_depois := false  # o ciclo manteve chovendo=true depois de alguns quadros?
var pontos := 0


func rodar(main: Node) -> void:
	m = main
	il = main.ilha as Clareira
	a = main.armadura
	cam = main.camera
	ciclo = main.ciclo
	await _esperar(0.3)
	# VALE_SO_PONTO=45 roda só aquele ponto (para acertar um ponto novo sem esperar os outros)
	var so_ponto := OS.get_environment("VALE_SO_PONTO")
	if so_ponto != "":
		await call("_ponto_" + so_ponto)
	else:
		await _ponto_1()
		await _ponto_2()
		await _ponto_3()
		await _ponto_4()
		await _ponto_5()
		await _ponto_6()
		await _ponto_7()
		await _ponto_8()
		await _ponto_9()
		await _ponto_10()
		await _ponto_11()
		await _ponto_12()
		await _ponto_13()
		await _ponto_14()
		await _ponto_15()
		await _ponto_16()
		await _ponto_17()
		await _ponto_18()
		await _ponto_19()
		await _ponto_20()
		await _ponto_21()
		await _ponto_22()
		await _ponto_23()
		await _ponto_24()
		await _ponto_25()
		await _ponto_26()
		await _ponto_27()
		await _ponto_28()
		await _ponto_29()
		await _ponto_30()
		await _ponto_31()
		await _ponto_32()
		await _ponto_33()
		await _ponto_34()
		await _ponto_35()
		await _ponto_36()
		await _ponto_37()
		await _ponto_38()
		await _ponto_39()
		await _ponto_40()
		await _ponto_41()
		await _ponto_42()
		await _ponto_43()
		await _ponto_44()
		await _ponto_45()
		await _ponto_46()
		await _ponto_47()
		await _ponto_48()
		await _ponto_49()
	print("")
	if falhas == 0:
		print("VALE OK (%d pontos)" % pontos)
	else:
		print("VALE FALHOU: %d de %d" % [falhas, pontos])
	get_tree().quit(1 if falhas > 0 else 0)


func _ok(cond: bool, texto: String) -> void:
	pontos += 1
	if cond:
		print("  ok      ", texto)
	else:
		falhas += 1
		print("  FALHOU  ", texto)


func _esperar(seg: float) -> void:
	for i in roundi(seg * 60.0):
		await get_tree().physics_frame


func _soltar_tudo() -> void:
	for acao in ["frente", "tras", "esquerda", "direita", "pular", "correr", "soltar", "correr_alternar", "sentar", "espada", "voar", "pairar", "golpe", "mirar", "marcar", "atirar", "agir", "scanner", "luz", "roda", "granada"]:
		Input.action_release(acao)


func _apertar(acao: String) -> void:
	Input.action_press(acao)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(acao)


func _hv() -> float:
	return Vector2(a.velocity.x, a.velocity.z).length()


## Zera calor e superaquecimento (entre os pontos, e antes de cada um).
func _zerar() -> void:
	a.calor = 0.0
	a.superaquecido = false


## Forma de colisão em cápsula da armadura (para medir a altura do corpo).
func _capsula() -> CapsuleShape3D:
	for c in a.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is CapsuleShape3D:
			return (c as CollisionShape3D).shape as CapsuleShape3D
	return null


## Ponto de chão seco e plano a `dist` metros de `de`, em 24 direções; Vector2.INF se não achar.
func _ponto_livre(de: Vector2, dist: float) -> Vector2:
	for k in 24:
		var ang := TAU * k / 24.0
		var p := de + Vector2(cos(ang), sin(ang)) * dist
		if il.agua(p.x, p.y) == -INF and il.normal_em(p.x, p.y).y > 0.94 and il.altura(p.x, p.y) > Clareira.NIVEL + 0.5:
			return p
	return Vector2.INF


func _spawn_xz() -> Vector2:
	return Vector2(il.spawn.x, il.spawn.z)


## 1. começa de pé no chão, fora d'água, porte e cápsula do robô pequeno.
func _ponto_1() -> void:
	print("começa de pé no chão, fora d'água")
	_zerar()
	a.recomecar()
	await _esperar(1.0)
	var agua_aqui := il.agua(a.global_position.x, a.global_position.z)
	var cap := _capsula()
	var alt_cap := cap.height if cap else -1.0
	_ok(a.estado == Armadura.Estado.CHAO and a.is_on_floor() and agua_aqui == -INF
		and absf(Armadura.porte - 0.48) < 0.01 and absf(alt_cap - 1.2) < 0.05,
		"de pé no chão, fora d'água (%s, água %s), porte %.2f (esperado 0,48), cápsula %.2f m (esperado 1,2)"
		% [a.nome_estado(), str(agua_aqui), Armadura.porte, alt_cap])
	_soltar_tudo()


## 2. anda a Ajustes.ANDAR e corre a Ajustes.CORRER num rumo livre.
func _ponto_2() -> void:
	print("anda e corre num rumo livre")
	_zerar()
	a.recomecar()
	await _esperar(0.6)
	cam.yaw = il.spawn_yaw  # a frente da base dá para o campo (atrás fica a parede do hangar)
	Input.action_press("frente")
	await _esperar(2.0)
	var v_and := _hv()
	Input.action_press("correr")
	await _esperar(2.0)
	var v_cor := _hv()
	var est := a.nome_estado()
	_soltar_tudo()
	_ok(absf(v_and - Armadura.andar()) < 0.6 and absf(v_cor - Armadura.correr()) < 0.6 and a.estado == Armadura.Estado.CHAO,
		"anda a %.2f m/s (esperado %.1f) e corre a %.2f m/s (esperado %.1f), %s"
		% [v_and, Armadura.andar(), v_cor, Armadura.correr(), est])
	await _esperar(0.5)


## 3. segurar o pulo no chão decola e entra em voo, subindo mais de 18 m; com a câmera para baixo
## (pitch -0,3), continua em voo 2,5 s depois com mais de 6 m do chão.
func _ponto_3() -> void:
	print("pulo e botão de voo no ar")
	_zerar()
	a.recomecar()
	await _esperar(0.6)
	var y0 := a.global_position.y
	var topo := 0.0
	cam.pitch = 0.5
	await _apertar("pular")
	await _esperar(0.15)
	await _apertar("voar")
	for i in roundi(1.5 * 60.0):
		await get_tree().physics_frame
		topo = maxf(topo, a.global_position.y - y0)
	var estado_1 := a.nome_estado()
	var voo_1 := a.estado == Armadura.Estado.VOO
	# de novo, com a câmera olhando para baixo
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.6)
	cam.pitch = -0.3
	await _apertar("pular")
	await _esperar(0.15)
	await _apertar("voar")
	await _esperar(1.4)
	var alt := a.altura_do_chao()
	var voo_2 := a.estado == Armadura.Estado.VOO and alt > 1.0
	var estado_2 := a.nome_estado()
	cam.pitch = -0.12
	_ok(voo_1 and topo > 6.0 and voo_2,
		"pulo e L3 no ar liga o voo e sobe %.1f m com a câmera para cima (esperado mais de 6, %s); com pitch -0,3, 1,4 s depois: %s a %.1f m do chão (esperado voo com mais de 1 m)"
		% [topo, estado_1, estado_2, alt])
	_soltar_tudo()


## 4. a lagoa é água; rasante na lagoa esfria (calor 80 cai pelo menos 15 em 0,5 s).
func _ponto_4() -> void:
	print("a lagoa é água e a rasante esfria")
	_zerar()
	a.recomecar()
	await _esperar(0.3)
	var nivel_lagoa := il.agua(Clareira.LAGOA.x, Clareira.LAGOA.y)
	var campo := il.agua(a.global_position.x, a.global_position.z)
	a.calor = 80.0
	a.superaquecido = false
	a.teleportar(Vector3(Clareira.LAGOA.x, Clareira.NIVEL + 4.0, Clareira.LAGOA.y), Armadura.Estado.VOO)
	await _esperar(0.5)
	var calor: float = a.calor
	var na_agua := a.na_agua
	_ok(nivel_lagoa == Clareira.NIVEL and campo == -INF and calor <= 65.0,
		"lagoa agua %s (nível %.2f), campo %s; rasante a 4 m da água esfria de 80 para %.1f em 0,5 s (na_agua %s, esperado até 65)"
		% [str(nivel_lagoa), Clareira.NIVEL, str(campo), calor, str(na_agua)])
	_soltar_tudo()


## 5. superaquecer no voo: cai (AR), não religa, e pousando de mais de QUEDA_HEROI m tem pouso_forca 1.0.
func _ponto_5() -> void:
	print("superaquecer no voo: cai, não religa, pouso de herói")
	_zerar()
	a.recomecar()
	await _esperar(0.3)
	var sx := _spawn_xz()
	var ch := il.altura(sx.x, sx.y) + 60.0
	a.teleportar(Vector3(sx.x, ch, sx.y), Armadura.Estado.VOO)
	a.calor = 99.9
	a.superaquecido = false
	await _esperar(0.3)
	var caiu := a.estado == Armadura.Estado.AR and a.superaquecido
	# tenta religar: X e mirar no ar, superaquecido, não podem ligar o voo
	Input.action_press("pular")
	await _esperar(0.1)
	Input.action_release("pular")
	await _esperar(0.2)
	Input.action_press("mirar")
	await _esperar(0.3)
	Input.action_release("mirar")
	var nao_religou := a.estado == Armadura.Estado.AR and a.superaquecido
	var forca := -1.0
	var queda := -1.0
	for i in 8 * 60:
		await get_tree().physics_frame
		if a.estado == Armadura.Estado.POUSO or a.estado == Armadura.Estado.CHAO:
			forca = a.pouso_forca
			queda = a.queda_altura
			break
	_ok(caiu and nao_religou and forca == 1.0 and queda > Ajustes.QUEDA_HEROI,
		"superaquecido no voo: cai (%s), não religa (%s), pousou de %.1f m com pouso_forca %.1f (esperado 1,0 acima de %.0f m)"
		% [str(caiu), str(nao_religou), queda, forca, Ajustes.QUEDA_HEROI])
	_soltar_tudo()


## 6. superaquecido no chão libera em 100 / ESFRIA_SUPER_CHAO segundos, com folga de 1 s.
func _ponto_6() -> void:
	print("superaquecido no chão libera em 100 / ESFRIA_SUPER_CHAO s")
	_zerar()
	a.recomecar()
	await _esperar(0.5)
	a.calor = 100.0
	a.superaquecido = true
	var frames := 0
	while a.superaquecido and frames < 10 * 60:
		await get_tree().physics_frame
		frames += 1
	var liberou := frames / 60.0
	var esperado := 100.0 / Ajustes.ESFRIA_SUPER_CHAO
	_ok(not a.superaquecido and absf(liberou - esperado) <= 1.0,
		"superaquecido no chão libera em %.2f s (esperado %.2f s, folga 1 s; calor %.1f)" % [liberou, esperado, a.calor])
	_soltar_tudo()


## 7. soltar o voo a 7 m do chão dá pouso_forca 0,5 (queda leve).
func _ponto_7() -> void:
	print("soltar o voo a 7 m do chão")
	_zerar()
	a.recomecar()
	await _esperar(0.3)
	var sx := _spawn_xz()
	var ch := il.altura(sx.x, sx.y)
	a.teleportar(Vector3(sx.x, ch + 7.0, sx.y), Armadura.Estado.VOO)
	await get_tree().physics_frame
	var alt_soltar := a.altura_do_chao()
	await _apertar("voar")  # o L3 corta os jatos (o círculo virou a manobra)
	var forca := -1.0
	var queda := -1.0
	for i in 4 * 60:
		await get_tree().physics_frame
		if a.estado == Armadura.Estado.POUSO or a.estado == Armadura.Estado.CHAO:
			forca = a.pouso_forca
			queda = a.queda_altura
			break
	_ok(forca == 0.5,
		"cortar os jatos a %.1f m do chão: pousou com queda de %.1f m e pouso_forca %.2f (esperado 0,5)" % [alt_soltar, queda, forca])
	_soltar_tudo()


## 8. pedra do mirante: teleporte 12 m acima; pousa e fica mais de 2 m acima do chão do mapa.
func _ponto_8() -> void:
	print("pedra do mirante")
	_zerar()
	var mir := Clareira.MIRANTE
	var ch := il.altura(mir.x, mir.y)
	a.teleportar(Vector3(mir.x, ch + 12.0, mir.y), Armadura.Estado.AR)
	var estado_ini := a.nome_estado()
	var chegou := false
	for i in 8 * 60:
		await get_tree().physics_frame
		if a.estado == Armadura.Estado.CHAO and a.is_on_floor():
			chegou = true
			break
	await _esperar(0.5)
	var sobre := a.altura_do_chao()
	_ok(estado_ini == "no ar" and chegou and sobre > 2.0,
		"pedra do mirante em (%.0f, %.0f): começa %s, pousa %s, %.1f m acima do chão do mapa (esperado mais de 2; chão do mapa %.1f m)"
		% [mir.x, mir.y, estado_ini, str(chegou), sobre, ch])
	_soltar_tudo()


## 9. cervos: existem 3, nenhum dentro d'água; um cervo a 30 m parado continua pastando ou andando
## depois de 3 s; o robô a 6 m dele faz o cervo fugir em até 2 s.
func _ponto_9() -> void:
	print("cervos")
	_zerar()
	var cervos: Array[Cervo] = []
	for c in m.get_children():
		if c is Cervo:
			cervos.append(c as Cervo)
	var em_agua := 0
	for c in cervos:
		if il.agua(c.global_position.x, c.global_position.z) != -INF:
			em_agua += 1
	var existem := cervos.size() == 3 and cervos.size() == il.cervos_em.size() and em_agua == 0
	if cervos.is_empty():
		_ok(false, "cervos: nenhum cervo encontrado (cervos_em %d)" % il.cervos_em.size())
		_soltar_tudo()
		return
	var c0: Cervo = cervos[0]
	var pc := Vector2(c0.global_position.x, c0.global_position.z)
	var p30 := _ponto_livre(pc, 30.0)
	var p6 := _ponto_livre(pc, 6.0)
	if p30 == Vector2.INF or p6 == Vector2.INF:
		_ok(false, "cervos: chão seco a 30 m e a 6 m do cervo não achado em (%.0f, %.0f)" % [pc.x, pc.y])
		_soltar_tudo()
		return
	a.teleportar(Vector3(p30.x, il.altura(p30.x, p30.y) + 0.3, p30.y), Armadura.Estado.CHAO)
	await _esperar(3.0)
	var est_parado := c0.nome_estado()
	var dist30 := Vector2(a.global_position.x - c0.global_position.x, a.global_position.z - c0.global_position.z).length()
	var pasta := c0.estado == Cervo.Estado.PASTANDO or c0.estado == Cervo.Estado.ANDANDO
	a.teleportar(Vector3(p6.x, il.altura(p6.x, p6.y) + 0.3, p6.y), Armadura.Estado.CHAO)
	var fugiu := false
	for i in 2 * 60:
		await get_tree().physics_frame
		if c0.estado == Cervo.Estado.FUGINDO:
			fugiu = true
			break
	var est_fuga := c0.nome_estado()
	var dist6 := Vector2(a.global_position.x - c0.global_position.x, a.global_position.z - c0.global_position.z).length()
	_ok(existem and pasta and fugiu,
		"%d cervos (cervos_em %d, esperado 3), %d n'água (esperado 0); a %.1f m parado depois de 3 s: %s (esperado pastando ou andando); a %.1f m do robô: %s em até 2 s (esperado fugindo)"
		% [cervos.size(), il.cervos_em.size(), em_agua, dist30, est_parado, dist6, est_fuga])
	_soltar_tudo()


## 10. ciclo do dia: com minutos_por_dia 1,0, 5 s avançam ~2 h; eh_noite às 23 e não às 12.
func _ponto_10() -> void:
	print("ciclo do dia")
	_zerar()
	if ciclo == null:
		_ok(false, "main.ciclo existe")
		return
	ciclo.parado = false
	ciclo.minutos_por_dia = 1.0
	ciclo.hora = 10.0
	await _esperar(5.0)
	var avancou := fposmod(ciclo.hora - 10.0, 24.0)
	ciclo.hora = 23.0
	var noite := ciclo.eh_noite()
	ciclo.hora = 12.0
	var dia := not ciclo.eh_noite()
	ciclo.minutos_por_dia = 60.0
	ciclo.hora = 10.0
	_ok(avancou > 1.5 and avancou < 2.5 and noite and dia,
		"5 s com minutos_por_dia 1,0 avançam %.2f h (esperado entre 1,5 e 2,5); noite às 23 %s, não à noite às 12 %s"
		% [avancou, str(noite), str(not dia)])
	_soltar_tudo()


## Um voo reto de 3 s na altura (pitch 0), com ou sem chuva; devolve quanto o calor subiu.
func _voo_reto(com_chuva: bool) -> float:
	ciclo.chovendo = com_chuva
	ciclo.chuva = 1.0 if com_chuva else 0.0
	cam.pitch = 0.0
	var sx := _spawn_xz()
	a.teleportar(Vector3(sx.x, il.altura(sx.x, sx.y) + 60.0, sx.y), Armadura.Estado.VOO)
	a.calor = 30.0
	a.superaquecido = false
	await _esperar(0.2)
	var c0: float = a.calor
	await _esperar(3.0)
	var delta_calor: float = a.calor - c0
	chovendo_depois = ciclo.chovendo
	return delta_calor


## 11. chuva: Armadura.chuva acompanha ciclo.chuva e, em voo reto por 3 s, o calor sobe menos do que sem chuva.
func _ponto_11() -> void:
	print("chuva")
	_zerar()
	if ciclo == null:
		_ok(false, "main.ciclo existe")
		return
	var seco := await _voo_reto(false)
	var molhado := await _voo_reto(true)
	var acompanha := absf(Armadura.chuva - ciclo.chuva) < 0.01 and Armadura.chuva > 0.5
	var segurou := chovendo_depois
	var chuva_ciclo := ciclo.chuva
	var chuva_arm := Armadura.chuva
	ciclo.chuva = 0.0
	ciclo.chovendo = false
	_ok(acompanha and molhado < seco and segurou,
		"Armadura.chuva %.2f acompanha ciclo.chuva %.2f; chovendo ficou %s depois de 3 s; voo reto de 3 s: calor sobe %.1f com chuva e %.1f sem (esperado com chuva menos)"
		% [chuva_arm, chuva_ciclo, str(segurou), molhado, seco])
	_soltar_tudo()
	a.recomecar()


## Pane: acertos seguidos desligam o robô, o dia avança e ele religa frio num chão seguro a uns 100 m.
func _ponto_12() -> void:
	_soltar_tudo()
	_zerar()
	var ciclo: CicloDia = m.ciclo
	var xz := _spawn_xz()
	a.teleportar(Vector3(xz.x, m.ilha.altura(xz.x, xz.y) + 0.3, xz.y), Armadura.Estado.CHAO)
	await _esperar(0.5)
	a.avaria = 0
	a.graca_pane = 0.0
	ciclo.parado = true
	ciclo.hora = 10.0
	var panes0: int = a.panes
	for i in Ajustes.PANE_GOLPES - 1:
		a.levar_golpe(Vector3(1, 0, 0), 4.0)
	var antes: bool = a.em_pane
	a.levar_golpe(Vector3(1, 0, 0), 4.0)
	var entrou: bool = a.em_pane
	var onde := a.global_position
	await _esperar(Ajustes.PANE_TEMPO + 1.5)
	var andou := Vector2(a.global_position.x - onde.x, a.global_position.z - onde.z).length()
	var passou := fposmod(ciclo.hora - 10.0, 24.0)
	# o drone deixa o robô num chão seguro a uns 100 m (não mais na base nem no mesmo lugar)
	var seguro := LugarSeguro.serve(m.ilha, a.global_position.x, a.global_position.z)
	var g0: int = a.golpes
	a.levar_golpe(Vector3(1, 0, 0), 4.0)  # na graça depois de religar não conta
	_ok(not antes and entrou and not a.em_pane and a.panes == panes0 + 1 and a.calor < 1.0 and a.avaria == 0
			and absf(passou - Ajustes.PANE_HORAS) < 0.2 and andou > 40.0 and andou < 340.0 and seguro and a.golpes == g0,
		"pane: %d acertos desligam (antes %s, depois %s), religou com calor %.0f e avaria %d, o dia andou %.1f h (esperado %.1f), o drone o deixou a %.0f m num chão seguro (%s), golpe na graça ignorado (%d = %d)"
			% [Ajustes.PANE_GOLPES, antes, entrou, a.calor, a.avaria, passou, Ajustes.PANE_HORAS, andou, seguro, a.golpes, g0])
	a.graca_pane = 0.0
	ciclo.hora = 10.0
	ciclo.parado = false
	_zerar()


## Mecha da clareira: existe, fica longe do começo, desliga com tiros seguidos e religa quando o tempo salta.
func _ponto_13() -> void:
	var st: Mecha = null
	for n in m.get_children():
		if n is Mecha:
			st = n
	if st == null:
		_ok(false, "mecha: não há mecha na clareira")
		return
	var longe := Vector2(st.global_position.x, st.global_position.z).distance_to(_spawn_xz())
	var tiros := 0
	while not st.desligada and tiros < 12:
		st.levar_tiro(st.centro())
		tiros += 1
	await _esperar(0.3)
	var desligado: bool = st.desligada
	st.avancar_tempo(MaquinaPequena.TEMPO_DESLIGADA + 1.0)
	await _esperar(0.5)
	_ok(longe > 70.0 and desligado and tiros >= 3 and tiros <= 5 and not st.desligada and st.calor < 1.0,
		"mecha da clareira: a %.0f m do começo; %d tiros seguidos desligam (%s); o salto do tempo religa (%s, calor %.0f); ficha %s"
			% [longe, tiros, desligado, not st.desligada, st.calor, str(st.ficha)])


## Desligar o voo freia e despenca (robô pesado, não plana) e o tiro sai sem mirar.
func _ponto_14() -> void:
	_soltar_tudo()
	_zerar()
	a.graca_pane = 0.0
	var xz := _spawn_xz()
	var chao: float = m.ilha.altura(xz.x, xz.y)
	cam.yaw = m.ilha.rumo_livre(Vector3(xz.x, chao, xz.y), 60.0)
	cam.pitch = 0.0
	var frente := Vector3(-sin(cam.yaw), 0.0, -cos(cam.yaw))
	a.teleportar(Vector3(xz.x, chao + 60.0, xz.y), Armadura.Estado.VOO, frente * 28.0)
	await _esperar(0.4)
	var v_antes := _hv()
	# parar o voo: o R3 freia e paira; outro R3 cancela e ele cai (o círculo virou a manobra, 2026-11-18)
	await _apertar("pairar")
	await _esperar(1.0)
	var v_depois := _hv()
	var est := a.nome_estado()
	await _apertar("pairar")
	await _esperar(1.0)
	var vy := a.velocity.y
	await _esperar(4.5)
	var pousou := a.estado == Armadura.Estado.CHAO or a.estado == Armadura.Estado.POUSO
	_ok(v_antes > 20.0 and v_depois < v_antes * 0.45 and vy < -6.0 and pousou,
		"parar o voo: o R3 freia de %.0f para %.0f m/s em 1 s (%s); outro R3 solta e ele cai a %.0f m/s; pousou: %s" % [v_antes, v_depois, est, vy, pousou])
	await _esperar(1.5)
	_zerar()
	var t: Node = m.get("tiro")
	var n0: int = t.get("disparos")
	for k in 3:
		await _apertar("atirar")
		await _esperar(0.25)
	var n1: int = t.get("disparos")
	_ok(n1 - n0 >= 2 and not a.mirando, "atira sem mirar: %d disparos em três apertos no chão" % (n1 - n0))
	# voando não atira; no voo parado atira
	var xz2 := _spawn_xz()
	var ch2: float = m.ilha.altura(xz2.x, xz2.y)
	var fr := Vector3(-sin(cam.yaw), 0.0, -cos(cam.yaw))
	a.teleportar(Vector3(xz2.x, ch2 + 40.0, xz2.y), Armadura.Estado.VOO, fr * 22.0)
	await _esperar(0.3)
	var v0: int = t.get("disparos")
	for k in 2:
		await _apertar("atirar")
		await _esperar(0.3)
	var v1: int = t.get("disparos")
	Input.action_press("mirar")
	await _esperar(0.5)
	for k in 3:
		await _apertar("atirar")
		await _esperar(0.25)
	var v2: int = t.get("disparos")
	var est2 := a.nome_estado()
	Input.action_release("mirar")
	_ok(v1 == v0 and v2 - v1 >= 2 and a.estado == Armadura.Estado.PAIRAR,
		"no ar só atira no voo parado: voando %d disparos, parado %d (%s)" % [v1 - v0, v2 - v1, est2])
	await _apertar("soltar")
	Input.action_release("soltar")
	await _esperar(3.5)
	_soltar_tudo()
	_zerar()


## O vale maior: a clareira emenda no terreno de fora sem degrau, dá para pisar fora dela e o mar existe.
func _ponto_15() -> void:
	if not (m.ilha is Vale):
		return
	var v: Vale = m.ilha
	_soltar_tudo()
	_zerar()
	# degrau na linha dos 160 m: compara 5 cm para dentro e 5 cm para fora, em volta toda
	var pior := 0.0
	for k in range(-158, 159, 4):
		for lado: Array in [[160.0, float(k)], [-160.0, float(k)], [float(k), 160.0], [float(k), -160.0]]:
			var x: float = lado[0]
			var z: float = lado[1]
			var dentro := v.altura(x * 0.9997, z * 0.9997)
			var fora := v.altura(x * 1.0003, z * 1.0003)
			pior = maxf(pior, absf(dentro - fora))
	# pisar fora da clareira: campo ao sul
	var p := Vector3(-100.0, 0.0, 500.0)
	p.y = v.altura(p.x, p.z)
	a.teleportar(p + Vector3(0, 3.0, 0), Armadura.Estado.AR)
	await _esperar(1.5)
	var no_chao := a.is_on_floor() and absf(a.global_position.y - v.altura(a.global_position.x, a.global_position.z)) < 0.6
	# mar: bem ao sul há água no nível zero, e na terra não
	var mar := v.agua(0.0, Vale.F_META - 20.0)  # perto da borda sul do mapa
	var seco := v.agua(p.x, p.z)
	_ok(pior < 0.12 and no_chao and is_equal_approx(mar, Vale.MAR) and seco == -INF and v.arvores_fora > 5000,
		"vale: maior degrau na borda da clareira %.3f m; pisa no campo do sul (%s, a %.2f m do chão); mar na borda sul: %.1f; %d árvores fora"
			% [pior, no_chao, a.global_position.y - v.altura(a.global_position.x, a.global_position.z), mar, v.arvores_fora])
	a.recomecar()
	await _esperar(0.5)


## Rio e mar: o rio sai da lagoa e chega ao mar descendo; longe da costa o robô entra em pane e volta à praia.
func _ponto_16() -> void:
	if not (m.ilha is Vale):
		return
	var v: Vale = m.ilha
	_soltar_tudo()
	_zerar()
	# o rio: água ao longo do trajeto, nível que só desce, e termina no mar
	var niveis: Array[float] = []
	var com_agua := 0
	var total := 0
	var s := v._rio_s_borda + 10.0
	while s < v._rio_s_foz - 10.0:
		var p := v._rio_ponto(s)
		var n := v.agua(p.x, p.y)
		total += 1
		if n > -INF:
			com_agua += 1
			niveis.append(n)
		s += 20.0
	var desce := true
	for i in range(1, niveis.size()):
		if niveis[i] > niveis[i - 1] + 0.01:
			desce = false
	var foz := v._rio_ponto(v._rio_s_foz + 15.0)
	# o mar: de pé na praia não há pane; a 300 m da costa há, e o robô volta para terra firme
	var lim: LimiteMar = null
	for n2 in m.get_children():
		if n2 is LimiteMar:
			lim = n2
	var ciclo: CicloDia = m.ciclo
	ciclo.parado = true
	var panes0: int = a.panes
	var longe := Vector3(0.0, 40.0, 1000.0)
	var dist_longe := v.distancia_da_costa(longe.x, longe.z)
	while dist_longe < LimiteMar.PANE + 30.0:
		longe.z += 40.0
		dist_longe = v.distancia_da_costa(longe.x, longe.z)
	a.teleportar(longe, Armadura.Estado.VOO, Vector3(0, 0, 5))
	await _esperar(0.6)
	var entrou: bool = a.em_pane
	# o drone colega vem buscar: chega por cima do robô antes de a tela escurecer, e depois volta ao posto
	var dr: DroneColega = m.drone
	var res0 := dr.resgates if dr else -1
	await _esperar(Ajustes.PANE_ESCURECE)
	var chegou := dr != null and dr.resgates == res0 + 1 and dr.chegou_a < 0.6
	await _esperar(Ajustes.PANE_TEMPO - Ajustes.PANE_ESCURECE + 3.0)
	await _esperar(2.5)
	var no_posto := dr != null and dr.modo == DroneColega.Modo.POSTO and dr.global_position.distance_to(dr.posto) < 3.2  # com o robô ali ele chega um pouco para o lado dele
	var em_terra := v.altura(a.global_position.x, a.global_position.z) > 1.0 and v.distancia_da_costa(a.global_position.x, a.global_position.z) < 1.0
	# reaparece em terra firme perto da praia mais perto, num chão seguro (não mais na base)
	em_terra = em_terra and LugarSeguro.serve(v, a.global_position.x, a.global_position.z) \
			and Vector2(a.global_position.x - v.spawn.x, a.global_position.z - v.spawn.z).length() > 50.0
	_ok(com_agua >= total - 1 and desce and v.agua(foz.x, foz.y) == Vale.MAR and lim != null and entrou and not a.em_pane and em_terra and a.panes == panes0 + 1 and chegou and no_posto
			and BaseVale.pecas_kit > 30 and m.find_child("FaiscaCaido", true, false) != null and m.find_child("CilindroDeMelhorias", true, false) != null,
		"rio e mar: água em %d de %d pontos do rio, nível só desce (%s), foz no mar (%.1f); a %.0f m da costa entra em pane (%s) e o drone o deixa em terra firme, num chão seguro (%s, altura %.1f m); o drone chegou sobre o robô (%s) e voltou ao posto (%s); base com %d peças dos kits"
			% [com_agua, total, desce, v.agua(foz.x, foz.y), dist_longe, entrou, em_terra, v.altura(a.global_position.x, a.global_position.z), chegou, no_posto, BaseVale.pecas_kit])
	a.graca_pane = 0.0
	ciclo.hora = 10.0
	ciclo.parado = false
	a.recomecar()
	await _esperar(0.5)


## Rio com curvas, paredões e ruínas: o rio serpenteia, as rochas e as três ruínas existem com colisão,
## e dá para pousar em cima do aqueduto.
func _ponto_17() -> void:
	if not (m.ilha is Vale):
		return
	var v: Vale = m.ilha
	_soltar_tudo()
	_zerar()
	# o rio do sul anda bem mais do que a linha reta entre a borda da clareira e a foz
	var de := v._rio_ponto(v._rio_s_borda)
	var ate := v._rio_ponto(v._rio_s_foz)
	var sinuoso := (v._rio_s_foz - v._rio_s_borda) / de.distance_to(ate)
	var rochas := 0
	var pedras := 0
	var obras := 0
	for n in v.get_children():
		if n.name == "Paredoes":
			rochas = n.get_child_count()
		elif String(n.name).begins_with("Ruina"):
			obras += 1
			pedras += n.get_child_count()
	# em cima do leito do aqueduto, sobre o segundo arco
	var lugar := Ruinas.ARCOS
	var chao := v.altura(lugar.x, lugar.y)
	var em_cima := Transform3D(Basis(Vector3.UP, lugar.z), Vector3(lugar.x, chao, lugar.y)) * Vector3(-11.0, Ruinas.NASCENCA + 8.2, 0.0)
	a.teleportar(em_cima, Armadura.Estado.AR)
	await _esperar(1.6)
	var sobre: float = a.global_position.y - chao
	_ok(sinuoso > 1.05 and rochas > 50 and obras == 5 and pedras > 300 and sobre > 13.0 and a.estado == Armadura.Estado.CHAO,
		"rio, paredões e ruínas: o rio anda %.2f vezes a reta; %d rochas com colisão nos paredões; %d ruínas com %d pedras; o robô pousa no aqueduto a %.1f m do chão"
			% [sinuoso, rochas, obras, pedras, sobre])


## 18. Vida fora da clareira: os lugares são sorteados em chão bom, espalhados pelo vale; os bichos nascem
## quando o robô chega perto e somem quando ele se afasta.
func _ponto_18() -> void:
	print("vida espalhada pelo vale")
	_soltar_tudo()
	_zerar()
	var vida: VidaVale = m.vida
	var v: Vale = m.ilha
	var ruins := 0
	var na_praia := 0
	var quadrantes := {}
	for l: Dictionary in vida.lugares:
		var p: Vector3 = l["pos"]
		var ruim := false
		if l["tipo"] in ["caranguejo", "foca", "gaivota", "gaivota_ar"]:
			# os bichos da praia da terra nova vivem rente ao mar: basta estarem na areia ou na duna, fora d'água
			na_praia += 1
			ruim = v.agua(p.x, p.z) > -INF or p.y < Vale.MAR + 0.2 or not (v.cobertura(p.x, p.z) in [4, 9])
		elif l["tipo"] == "pato":
			ruim = v.agua(p.x, p.z) == -INF  # os patos-arlequim vivem na água (doc §137.14)
		elif l["tipo"] == "corvo":
			ruim = (l["poleiros"] as Array).is_empty()  # os corvos voam: a casa é o meio das voltas
		elif l["tipo"] != "peixe":
			ruim = v.agua(p.x, p.z) > -INF or v.normal_em(p.x, p.z).y < 0.85 or p.y < Vale.MAR + 2.0 or Vector2(p.x, p.z).length() < VidaVale.CLAREIRA_FORA
		if ruim:
			ruins += 1
			print("  chão ruim: %s em %s (água %s, normal %.2f, cobertura %d)" % [l["tipo"], p, v.agua(p.x, p.z) > -INF, v.normal_em(p.x, p.z).y, v.cobertura(p.x, p.z)])
		quadrantes[Vector2i(int(signf(p.x)), int(signf(p.z)))] = true
	var manada: Dictionary = {}
	for l: Dictionary in vida.lugares:
		# uma manada que ainda não nasceu (longe de onde o robô está agora)
		if l["tipo"] == "cervo" and (l["nos"] as Array).is_empty() and (l["pos"] as Vector3).distance_to(a.global_position) > VidaVale.LONGE + 60.0:
			manada = l
			break
	var mp: Vector3 = manada["pos"]
	var antes: int = (manada["nos"] as Array).size()
	a.teleportar(Vector3(mp.x + 70.0, v.altura(mp.x + 70.0, mp.z) + 50.0, mp.z), Armadura.Estado.PAIRAR)
	Input.action_press("mirar")
	await _esperar(4.0)
	var perto: int = (manada["nos"] as Array).size()
	var no_chao := true
	for n: Node3D in manada["nos"]:
		if absf(n.global_position.y - v.altura(n.global_position.x, n.global_position.z)) > 0.6:
			no_chao = false
	a.teleportar(Vector3(mp.x + 500.0 * (-1.0 if mp.x > 0.0 else 1.0), 300.0, mp.z), Armadura.Estado.PAIRAR)
	await _esperar(4.0)
	var longe: int = (manada["nos"] as Array).size()
	Input.action_release("mirar")
	_ok(vida.lugares.size() >= 60 and ruins == 0 and na_praia >= 15 and quadrantes.size() == 4 and antes == 0 and perto >= 2 and no_chao and longe == 0,
		"vida do vale: %d lugares (%d na praia), %d em chão ruim, %d quadrantes; manada com %d cervos longe, %d ao chegar (no chão: %s), %d ao sair"
		% [vida.lugares.size(), na_praia, ruins, quadrantes.size(), antes, perto, no_chao, longe])


## 19. Mechas: são sorteados (cada um com a ficha dele), enxergam o robô e atacam conforme a arma (o de espada
## ou martelo bate, o de tiro atira), desligam com os tiros certos ou com o mergulho, e religam com o tempo.
func _ponto_19() -> void:
	print("mechas")
	_soltar_tudo()
	_zerar()
	var v: Vale = m.ilha
	var fichas_ok := true
	var grandes := 0
	var de_corpo: Mecha = null
	var de_tiro: Mecha = null
	var armas := {}
	for n: Node3D in m.inimigos.todas:
		var mc := n as Mecha
		if mc == null or mc.mech == null or not (String(mc.ficha.get("arma", "")) in ["tiro", "corpo", "costas"]):
			fichas_ok = false
			continue
		armas[mc.ficha["arma"]] = true
		if mc.chefe:
			grandes += 1
		elif mc.corpo_a_corpo and de_corpo == null:
			de_corpo = mc
		elif not mc.corpo_a_corpo and de_tiro == null:
			de_tiro = mc
	# o de espada ou martelo: o robô parado a 6 m leva o golpe
	var bateu := false
	var p := Vector3.ZERO
	if de_corpo:
		p = de_corpo.global_position + Vector3(6, 0, 0)
		a.teleportar(Vector3(p.x, v.altura(p.x, p.z) + 0.3, p.z), Armadura.Estado.CHAO)
		a.graca_pane = 0.0
		var g0: int = a.golpes
		for i in 14 * 60:
			await get_tree().physics_frame
			a.avaria = 0
			a.global_position = Vector3(p.x, a.global_position.y, p.z)
			if a.golpes > g0:
				bateu = true
				break
		# o mergulho com impacto perto desliga; o tempo religa
		a.golpe_chao.emit(de_corpo.global_position + Vector3(2, 0, 0))
		await _esperar(0.2)
	var caiu: bool = de_corpo != null and de_corpo.desligada
	if de_corpo:
		de_corpo.avancar_tempo(MaquinaPequena.TEMPO_DESLIGADA + 1.0)
	var voltou: bool = de_corpo != null and not de_corpo.desligada and de_corpo.religamentos == 1
	# o de tiro: vê o robô, caça e atira; os tiros certos desligam
	var cacou := false
	var atirou := false
	var antes_nao := false
	var depois_sim := false
	var deitou := false
	if de_tiro:
		# frio e sem recuar: na bateria inteira ele chegava aqui quente dos pontos de antes (ou do mergulho no
		# vizinho), recuava em vez de atirar e desligava um tiro antes (visto em 2026-11-22, com os soltos mais
		# lentos; sozinho o ponto passava)
		de_tiro.religar()
		de_tiro.recuando = false
		p = de_tiro.global_position + Vector3(0, 0, 20)
		a.teleportar(Vector3(p.x, v.altura(p.x, p.z) + 0.3, p.z), Armadura.Estado.CHAO)
		a.graca_pane = 0.0
		for i in 14 * 60:
			await get_tree().physics_frame
			a.avaria = 0
			if de_tiro.estado == Vigia.Estado.CACA:
				cacou = true
			if de_tiro.disparos > 0:
				break
		atirou = de_tiro.disparos > 0
		var precisa := ceili(100.0 / de_tiro.calor_tiro)
		for i in precisa - 1:
			de_tiro.levar_tiro(de_tiro.centro())
		antes_nao = not de_tiro.desligada
		de_tiro.levar_tiro(de_tiro.centro())
		depois_sim = de_tiro.desligada
		await _esperar(1.0)
		deitou = de_tiro.mech.atual == "Death"
	# projéteis: a bala chega depressa no robô parado, o míssil vira e estoura nele, e três balas valem um acerto
	var tipos := {}
	for n: Node3D in m.inimigos.todas:
		if not (n as Mecha).corpo_a_corpo:
			tipos[(n as Mecha).tipo_tiro] = true
	var bala_ok := false
	var missil_ok := false
	var tempo_bala := 9.0
	var tempo_missil := 9.0
	var avaria_3_balas := -1
	if de_tiro:
		de_tiro.religar()
		# ninguém luta sozinho nesta parte (um vizinho atirando estragava a medida): os tiros do teste saem à mão
		m.inimigos.process_mode = Node.PROCESS_MODE_DISABLED  # o gerente parado: senão ele reacorda os mechas
		v.colisao_arvores_ligada(false)  # sem árvores no caminho: aqui se mede o projétil (o ponto 29 mede o obstáculo)
		# o robô a 40 m, num rumo sem nada no caminho (uma pedra das plantas do chão pode nascer na linha
		# quando a cobertura do mapa muda: aconteceu em 2026-11-18 e a bala parava nela)
		var esp_b := a.get_world_3d().direct_space_state
		var rumo_b := -1
		p = de_tiro.global_position + Vector3(0, 0, 40)
		for k_b in 12:
			var cand := de_tiro.global_position + Vector3(sin(k_b * TAU / 12.0), 0, cos(k_b * TAU / 12.0)) * 40.0
			# o mesmo ponto que a bala mira: o meio do robô, a 0,6 m do chão (mirando 40 cm acima, o raio passava
			# por cima de uma pedra baixa que a bala pegava)
			var alvo_b := Vector3(cand.x, v.altura(cand.x, cand.z) + 0.6, cand.z)
			var q_b := PhysicsRayQueryParameters3D.create(de_tiro.centro() + Vector3(0, 1.0, 0), alvo_b, 1)
			# as mesmas camadas que a bala confere (1 e 2), sem contar o corpo do próprio mecha
			q_b.collision_mask = 1 | 2
			if de_tiro._acerto:
				q_b.exclude = [de_tiro._acerto.get_rid()]
			var bate_b := esp_b.intersect_ray(q_b)
			# e sem lombada no caminho: a bala para quando passa abaixo da altura do terreno
			var limpo := true
			var sai_b := de_tiro.centro() + Vector3(0, 1.0, 0)
			var chega_b := Vector3(cand.x, v.altura(cand.x, cand.z) + 0.5, cand.z)
			for passo_b in 21:
				var pt_b := sai_b.lerp(chega_b, passo_b / 20.0)
				if pt_b.y < v.altura(pt_b.x, pt_b.z) + 0.3:
					limpo = false
			if limpo and absf(alvo_b.y - de_tiro.centro().y) < 6.0 and bate_b.is_empty():
				p = cand
				rumo_b = k_b
				break
		a.teleportar(Vector3(p.x, v.altura(p.x, p.z) + 0.3, p.z), Armadura.Estado.CHAO)
		a.graca_pane = 0.0
		a.avaria = 0
		a._dano_frac = 0.0
		await _esperar(0.2)
		var g2: int = a.golpes
		var boca := de_tiro.centro() + Vector3(0, 1.0, 0)
		# até três tentativas: de vez em quando um bicho ou o drone cruza a linha e a bala para nele
		for tentativa in 3:
			de_tiro.atirar_em(boca, de_tiro.centro_alvo(), "bala", 0.0)
			for i in 120:
				await get_tree().physics_frame
				de_tiro.atualizar_tiros(1.0 / 60.0)
				if a.golpes > g2:
					bala_ok = true
					tempo_bala = i / 60.0
					break
			if bala_ok:
				break
			print("    a bala não acertou (tentativa %d): %s" % [tentativa + 1, de_tiro.ultimo_fim])
		for k in 2:
			de_tiro.atirar_em(boca, de_tiro.centro_alvo(), "bala", 0.0)
			for i in 60:
				await get_tree().physics_frame
				de_tiro.atualizar_tiros(1.0 / 60.0)
		avaria_3_balas = a.avaria
		a.avaria = 0
		a.velocity = Vector3.ZERO
		a.teleportar(Vector3(p.x, v.altura(p.x, p.z) + 0.3, p.z), Armadura.Estado.CHAO)
		await _esperar(0.2)
		g2 = a.golpes
		de_tiro.atirar_em(boca, de_tiro.centro_alvo(), "missil", 0.0)
		for i in 300:
			await get_tree().physics_frame
			de_tiro.atualizar_tiros(1.0 / 60.0)
			if a.golpes > g2:
				missil_ok = true
				tempo_missil = i / 60.0
				break
		m.inimigos.process_mode = Node.PROCESS_MODE_INHERIT
		v.colisao_arvores_ligada(true)
		de_tiro.desligar()
	a.avaria = 0
	a.graca_pane = 0.0
	_ok(tipos.size() >= 2 and bala_ok and tempo_bala < 0.55 and avaria_3_balas == 1 and missil_ok and tempo_missil > 0.6,
		"projéteis: %d tipos entre os mechas; a bala cruza 40 m em %.2f s e acerta (%s); três balas somam %d acerto; o míssil vira e estoura no robô parado (%s) em %.1f s"
		% [tipos.size(), tempo_bala, bala_ok, avaria_3_balas, missil_ok, tempo_missil])
	_ok(m.inimigos.todas.size() == 12 and grandes == 2 and fichas_ok and armas.size() >= 2 and bateu and caiu and voltou and cacou and atirou and antes_nao and depois_sim and deitou,
		"mechas: %d no vale (%d grandes), fichas certas (%s), %d jeitos de lutar; o de espada ou martelo acerta o robô parado (%s), o mergulho desliga (%s), o tempo religa (%s); o de tiro caça (%s), atira (%s), aguenta até o penúltimo tiro (%s), desliga no último (%s) e cai (%s)"
		% [m.inimigos.todas.size(), grandes, fichas_ok, armas.size(), bateu, caiu, voltou, cacou, atirou, antes_nao, depois_sim, deitou])


## 20. Sem grutas pequenas: só o Sumidouro cava o chão (além do nicho da Fundição e do chão aplainado dentro do
## Observatório). Fora deles a grade é a original (nada rebaixado, nenhum retângulo de chão refeito), inclusive
## onde ficava a gruta do Platô das Flores, e não há peça de gruta.
func _ponto_20() -> void:
	print("sem grutas pequenas")
	_soltar_tudo()
	_zerar()
	var v: Vale = m.ilha
	var cavados := 0
	var x := -Vale.F_META + 8.0
	while x < Vale.F_META - 8.0:
		var z := -Vale.F_META + 8.0
		while z < Vale.F_META - 8.0:
			if v._fora(x, z) < Cavernas.chao_antes(x, z) - 0.3 and Vector2(x, z).distance_to(Sumidouro.centro) > 120.0 \
					and Vector2(x, z).distance_to(Fundicao.CENTRO) > Fundicao.RAIO + 34.0 \
					and Vector2(x, z).distance_to(MarcosOeste.OBSERVATORIO) > MarcosOeste.CUPULA + 12.0:
				cavados += 1
			z += 8.0
		x += 8.0
	var pecas := m.find_children("Gruta*", "", true, false).size()
	var plato := absf(v.altura(815.0, -100.0) - Cavernas.chao_antes(815.0, -100.0))
	_ok(cavados == 0 and pecas == 0 and plato < 0.05 and Sumidouro.existe,
		"sem grutas: %d pontos cavados fora do Sumidouro, %d peças de gruta, o platô difere %.2f m do chão original; Sumidouro existe: %s"
		% [cavados, pecas, plato, Sumidouro.existe])



## 21. Sons: os arquivos montados existem, andar faz pisadas, atirar faz o tiro, e dentro do túnel o eco
## da caverna entra e a mata se cala.
func _ponto_21() -> void:
	print("sons")
	_soltar_tudo()
	_zerar()
	var faltam: Array[String] = []
	for nome: String in ["mata_dia_loop", "mata_fundo_loop", "mata_noite_loop", "chuva_loop", "trovao", "trovao_2",
			"riacho_loop", "rio_loop", "cachoeira_loop", "vento_loop", "caverna_loop", "folhagem_1", "folhagem_4",
			"motor_loop", "arrancada_loop", "decolagem", "pulo_duplo", "esquiva", "pouso_leve", "pouso_pesado",
			"golpe_chao", "motor_apaga", "passo_1", "passo_6", "tiro_1", "tiro_3", "impacto_1", "impacto_3",
			"maquina_desliga", "sentinela_desliga", "zangao_loop", "tiro_zangao_1", "tiro_zangao_2", "carrapato_loop",
			"sentinela_loop", "sentinela_passo", "tiro_sentinela", "alarme_calor", "marcar", "religar"]:
		if not ResourceLoader.exists(Som.PASTA % nome):
			faltam.append(nome)
	# pisadas e tiro, na clareira
	a.teleportar(il.spawn + Vector3(0, 0.3, 14.0), Armadura.Estado.CHAO, Vector3.ZERO)
	await _esperar(0.5)
	Sons.registro.clear()
	Sons.registrar = true
	Input.action_press("frente")
	await _esperar(2.0)
	Input.action_release("frente")
	var passos := 0
	for nome in Sons.registro:
		if nome.begins_with("passo_"):
			passos += 1
	await _esperar(0.4)
	Sons.registro.clear()
	Input.action_press("atirar")
	await _esperar(0.5)
	Input.action_release("atirar")
	var tiros := 0
	for nome in Sons.registro:
		if nome.begins_with("tiro_") or nome.begins_with("laser_"):
			tiros += 1
	Sons.registrar = false
	# fora e dentro do Sumidouro
	var fora: float = m.som_lugar.debug.get("na_caverna", -1.0)
	a.teleportar(Vector3(Sumidouro.centro.x, Sumidouro.piso + 3.0, Sumidouro.centro.y), Armadura.Estado.PAIRAR, Vector3.ZERO)
	await _esperar(3.0)
	var dentro: float = m.som_lugar.debug.get("na_caverna", -1.0)
	var eco: float = m.som_lugar.debug.get("caverna_db", -99.0)
	a.teleportar(il.spawn + Vector3(0, 0.3, 0), Armadura.Estado.CHAO, Vector3.ZERO)
	await _esperar(0.2)
	# nenhum tocador 3D em posição inválida (um só no infinito deixava o jogo inteiro mudo)
	var invalidos := 0
	for n in m.find_children("*", "AudioStreamPlayer3D", true, false):
		if not (n as AudioStreamPlayer3D).global_position.is_finite():
			invalidos += 1
	_ok(invalidos == 0 and faltam.is_empty() and passos >= 3 and passos <= 9 and tiros >= 1 and fora < 0.05 and dentro > 0.95 and eco > -20.0,
		"sons: %d tocadores em posição inválida; faltam %d arquivos %s; andando 2 s deu %d pisadas; atirando 0,5 s deu %d tiros; caverna fora %.2f, dentro do Sumidouro %.2f (eco a %.0f dB)"
		% [invalidos, faltam.size(), str(faltam) if not faltam.is_empty() else "", passos, tiros, fora, dentro, eco])


## 22. Decolagem segurando o pulo (o do chão e o duplo): sobe reto uns 10 m e sai voando; um toque curto não
## decola. Levantar de sentado leva um instante e só depois ele anda. Nenhuma peça de rocha tem furo por cima.
func _ponto_22() -> void:
	print("decolagem segurando o pulo, levantar e furos")
	_soltar_tudo()
	_zerar()
	a.recomecar()
	await _esperar(0.6)
	cam.pitch = 0.0
	var p0 := a.global_position
	var topo := 0.0
	var desvio := 0.0
	var decolou := false
	Input.action_press("pular")
	for i in 120:
		await get_tree().physics_frame
		if a.estado == Armadura.Estado.DECOLAGEM:
			decolou = true
			topo = maxf(topo, a.global_position.y - p0.y)
			desvio = maxf(desvio, Vector2(a.global_position.x - p0.x, a.global_position.z - p0.z).length())
	Input.action_release("pular")
	var voo_1 := a.estado == Armadura.Estado.VOO
	# no pulo duplo
	_zerar()
	a.recomecar()
	await _esperar(0.6)
	await _apertar("pular")
	await _esperar(0.3)
	var decolou_2 := false
	Input.action_press("pular")
	for i in 110:
		await get_tree().physics_frame
		if a.estado == Armadura.Estado.DECOLAGEM:
			decolou_2 = true
	Input.action_release("pular")
	var voo_2 := a.estado == Armadura.Estado.VOO and a._duplo_usado == false
	# toques curtos: pulo e pulo duplo sem decolar
	_zerar()
	a.recomecar()
	await _esperar(0.6)
	await _apertar("pular")
	await _esperar(0.3)
	await _apertar("pular")
	await _esperar(0.5)
	var so_pulo := a.estado == Armadura.Estado.AR
	# levantar de sentado
	a.recomecar()
	await _esperar(0.6)
	a.postura = 2
	await _esperar(0.3)
	var q0 := a.global_position
	Input.action_press("frente")
	await _esperar(0.1)
	var levantando := a.erguendo > 0.0 and a.postura == 0
	await _esperar(Ajustes.ERGUER_TEMPO * 0.6)
	var parado := Vector2(a.global_position.x - q0.x, a.global_position.z - q0.z).length()
	await _esperar(1.2)
	Input.action_release("frente")
	var andou := Vector2(a.global_position.x - q0.x, a.global_position.z - q0.z).length()
	# furos por cima das peças de rocha
	var furos := RochaMalha.furos(Sumidouro._mn, Sumidouro._mx, Sumidouro.vazio, Sumidouro.extra, 2.0).size()
	_ok(decolou and topo > 8.5 and desvio < 2.5 and voo_1 and decolou_2 and voo_2 and so_pulo and levantando and parado < 0.3 and andou > 0.8 and furos == 0,
		"segurar o pulo no chão decola (%s), sobe %.1f m com %.1f m de desvio e sai voando (%s); no pulo duplo também (%s, %s); toques curtos só pulam (%s); levantando de sentado (%s) andou %.2f m no começo e %.1f m depois; %d furos sobre as rochas"
		% [decolou, topo, desvio, voo_1, decolou_2, voo_2, so_pulo, levantando, parado, andou, furos])
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.3)


## 23. O Sumidouro: o poço está aberto do alto do morro até o piso, a ponte cruza o poço, o túnel sai livre
## para a encosta, e o robô que cai pelo poço pousa no salão (com o eco de caverna).
func _ponto_23() -> void:
	print("sumidouro")
	_soltar_tudo()
	_zerar()
	var S := Sumidouro
	var eixo := Vector3(S.centro.x, S.piso, S.centro.y)
	var d := Vector3(S.dir.x, 0, S.dir.y)
	var espaco := a.get_world_3d().direct_space_state
	var raio := func(de: Vector3, ate: Vector3) -> Vector3:
		var hit := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, 1))
		return (hit["position"] as Vector3) if not hit.is_empty() else Vector3.INF
	# do alto do morro para baixo, ao lado da ponte: chega ao piso
	var lado_ponte := eixo + d * 5.0
	var fundo: Vector3 = raio.call(lado_ponte + Vector3(0, S.topo - S.piso + 8.0, 0), lado_ponte - Vector3(0, 6, 0))
	# no eixo, de cima da galeria: bate na ponte
	var ponte: Vector3 = raio.call(eixo + Vector3(0, S.ANEL_ALTURA + 6.0, 0), eixo)
	# do salão até fora da boca, pelo meio do túnel: nada no caminho
	var boca := Vector3(S.saida.x, S.saida_h + 3.5, S.saida.y)
	var tunel: Vector3 = raio.call(eixo + d * 26.0 + Vector3(0, 3.5, 0), boca + d * 4.0)
	# o robô cai pelo poço
	a.teleportar(lado_ponte + Vector3(0, S.topo - S.piso + 4.0, 0), Armadura.Estado.AR, Vector3.ZERO)
	var pousou := false
	for i in 10 * 60:
		await get_tree().physics_frame
		if a.is_on_floor():
			pousou = true
			break
	var onde := a.global_position.y - S.piso
	await _esperar(2.0)
	var eco: float = m.som_lugar.debug.get("na_caverna", -1.0)
	a.teleportar(il.spawn + Vector3(0, 0.3, 0), Armadura.Estado.CHAO, Vector3.ZERO)
	await _esperar(0.2)
	_ok(S.existe and fundo != Vector3.INF and absf(fundo.y - S.piso) < 2.0 and ponte != Vector3.INF and absf(ponte.y - S.piso - S.ANEL_ALTURA) < 1.5
			and tunel == Vector3.INF and pousou and absf(onde) < 2.0 and eco > 0.9 and S.topo - S.piso > 40.0,
		"sumidouro: %.0f m de fundura; o poço chega a %.1f m do piso; ponte a %.1f m; túnel livre até a boca (%s); o robô caiu pelo poço e pousou a %.1f m do piso (%s), eco %.2f"
		% [S.topo - S.piso, fundo.y - S.piso if fundo != Vector3.INF else 99.0, ponte.y - S.piso if ponte != Vector3.INF else -1.0, tunel == Vector3.INF, onde, pousou, eco])


## 24. Vibração, Zangão acima das copas, água da lagoa e morcegos do Sumidouro.
func _ponto_24() -> void:
	print("vibração, copas e vida do sumidouro")
	_soltar_tudo()
	_zerar()
	var v: Vale = m.ilha
	# vibração: cada ação deixa o tranco dela no registro
	a.teleportar(il.spawn + Vector3(0, 6.0, 12.0), Armadura.Estado.AR, Vector3.ZERO)
	Vibra.registro.clear()
	await _esperar(2.0)
	Input.action_press("atirar")
	await _esperar(0.4)
	Input.action_release("atirar")
	a.graca_pane = 0.0
	a.levar_golpe(Vector3(1, 0, 0), 2.0)
	a.golpe_chao.emit(a.global_position)
	await _esperar(0.3)
	var pousou := Vibra.registro.has("pouso_leve") or Vibra.registro.has("pouso_pesado")
	var vib := pousou and Vibra.registro.has("tiro") and Vibra.registro.has("levar_golpe") and Vibra.registro.has("golpe_chao")
	a.avaria = 0
	# (o Zangão, que voava por cima das copas, saiu do jogo: todas as máquinas andam no chão)
	# a lagoa do Sumidouro é água de verdade, e os morcegos se agitam com o robô no poço
	var S := Sumidouro
	var nivel := v.agua(S.centro.x, S.centro.y)
	var fora_dagua := v.agua(S.centro.x + 9.0, S.centro.y)
	var calmos := S.morcegos.agitados
	a.teleportar(Vector3(S.centro.x + 3.0, S.piso + 14.0, S.centro.y), Armadura.Estado.PAIRAR, Vector3.ZERO)
	Input.action_press("mirar")
	await _esperar(1.5)
	Input.action_release("mirar")
	var agitados := S.morcegos.agitados
	a.teleportar(il.spawn + Vector3(0, 0.3, 0), Armadura.Estado.CHAO, Vector3.ZERO)
	await _esperar(0.2)
	_ok(vib and absf(nivel - (S.piso - S.LAGOA_FUNDO)) < 0.01 and fora_dagua == -INF and calmos < 0.2 and agitados > 0.8,
		"vibração: %s; lagoa a %.2f m do piso; morcegos de %.2f a %.2f com o robô no poço"
		% [str(Vibra.registro.slice(0, 8)), nivel - S.piso, calmos, agitados])


## 25. A mira trava na máquina perto do centro (e o tiro travado acerta); longe do centro não trava. No poço
## fundo da cachoeira o robô nada: desce para onde a câmera olha, esfria, pula para fora na tona e, vindo
## rápido de baixo, rompe a lâmina voando.
func _ponto_25() -> void:
	(il as Vale).colisao_arvores_ligada(false)  # sem árvores entre o robô e a máquina (o ponto 29 mede o obstáculo)
	print("mira com trava e nado")
	_soltar_tudo()
	_zerar()
	var alvo_m: Node3D = null
	for n in get_tree().get_nodes_in_group("maquinas"):
		if n is MaquinaPequena and (n.call("ponto_de_trava") as Vector3).is_finite():
			alvo_m = n
			break
	var travou := false
	var acertou := false
	var sem_trava := false
	if alvo_m:
		var pm: Vector3 = alvo_m.call("ponto_de_trava")
		var chao := Vector2(pm.x + 22.0, pm.z)
		a.teleportar(Vector3(chao.x, il.altura(chao.x, chao.y) + 0.3, chao.y), Armadura.Estado.CHAO, Vector3.ZERO)
		a.graca_pane = 30.0  # as máquinas não reagem durante a medida
		Input.action_press("mirar")
		var calor0: float = alvo_m.get("calor")
		for desvio: float in [3.0, 16.0]:
			for i in 50:
				pm = alvo_m.call("ponto_de_trava")
				var d := pm - cam.global_position
				cam.yaw = atan2(-d.x, -d.z) + deg_to_rad(desvio)
				cam.pitch = atan2(d.y, Vector2(d.x, d.z).length())
				if desvio < 5.0 and i == 20:
					Input.action_press("atirar")
				await get_tree().physics_frame
			if desvio < 5.0:
				travou = m.tiro.travado == alvo_m
				Input.action_release("atirar")
				await _esperar(0.5)
				acertou = float(alvo_m.get("calor")) > calor0 or bool(alvo_m.get("desligada"))
			else:
				sem_trava = m.tiro.travado == null
		Input.action_release("mirar")
		a.graca_pane = 0.0
	# nado no poço da cachoeira
	_zerar()
	var poco := Vector3(Vale.POCO.x, Vale.POCO_NIVEL, Vale.POCO.y)
	var fundura := Vale.POCO_NIVEL - il.altura(poco.x, poco.z)
	a.teleportar(poco + Vector3(0, -3.0, 0), Armadura.Estado.AR, Vector3.ZERO)
	await _esperar(0.3)
	var nadando := a.estado == Armadura.Estado.NADO
	a.calor = 60.0
	cam.pitch = -0.7
	var y0 := a.global_position.y
	Input.action_press("frente")
	await _esperar(0.8)
	Input.action_release("frente")
	var desceu := y0 - a.global_position.y
	var esfriou := 60.0 - a.calor
	# junto da superfície, parado: fica na água, logo abaixo da lâmina (nadar para cima sairia voando)
	cam.pitch = 0.0
	a.teleportar(poco + Vector3(0, -0.9, 0), Armadura.Estado.AR, Vector3.ZERO)
	await _esperar(1.0)
	var na_tona := a.estado == Armadura.Estado.NADO and Vale.POCO_NIVEL - a.global_position.y < a.altura_corpo()
	await _esperar(0.2)
	# segurando o X na tona ele decola de pé, como no chão (um toque só sobe)
	Input.action_press("pular")
	await _esperar(0.9)
	Input.action_release("pular")
	var pulou := (a.estado == Armadura.Estado.DECOLAGEM or a.estado == Armadura.Estado.VOO) and a.global_position.y > Vale.POCO_NIVEL - 0.3
	# de baixo para cima com os jatos abertos: sai voando
	a.teleportar(poco + Vector3(0, -fundura + 1.5, 0), Armadura.Estado.AR, Vector3.ZERO)
	await _esperar(0.3)
	cam.pitch = 1.2
	Input.action_press("frente")
	await _apertar("correr_alternar")
	var saiu_voando := false
	for i in 150:
		await get_tree().physics_frame
		if a.estado == Armadura.Estado.VOO and a.global_position.y > Vale.POCO_NIVEL:
			saiu_voando = true
			break
	Input.action_release("frente")
	cam.pitch = -0.12
	# a correnteza das fitas vai no sentido em que o comprimento cresce: o nível tem de descer nesse sentido
	var rio_desce := true
	for cu in (il as Vale)._cursos:
		var sv: float = cu.fita_de
		while sv + 10.0 <= cu.fita_ate:
			if cu.nivel(sv + 10.0) > cu.nivel(sv) + 0.001:
				rio_desce = false
			sv += 10.0
	(il as Vale).colisao_arvores_ligada(true)
	_ok(rio_desce and alvo_m != null and travou and acertou and sem_trava and fundura > 9.0 and nadando and desceu > 1.5 and esfriou > 15.0 and na_tona and pulou and saiu_voando,
		"os rios só descem no sentido da correnteza (%s); mira: travou a 3° do centro (%s), o tiro travado acertou (%s), a 16° não trava (%s); poço com %.1f m de fundura: nada (%s), desceu %.1f m em 0,8 s, esfriou %.0f, parou na tona (%s), segurando o X decolou (%s), saiu voando de baixo (%s)"
		% [rio_desce, travou, acertou, sem_trava, fundura, nadando, desceu, esfriou, na_tona, pulou, saiu_voando])
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.3)


## 29. Física: um desnível baixo sobe andando e um alto barra; a colisão de cada árvore segue o modelo dela
## (tronco fino, copa sólida só onde há folhagem, livre por baixo); o projétil de mecha para na parede e a
## parede tapa a vista dele.
func _ponto_26() -> void:
	print("física: degraus, árvores e projéteis")
	_soltar_tudo()
	_zerar()
	var v: Vale = m.ilha
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	m.add_child(corpo)
	var caixa := func(centro: Vector2, tam: Vector2, alto: float) -> void:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(tam.x, alto + 3.0, tam.y)
		cs.shape = bx
		corpo.add_child(cs)
		cs.global_position = Vector3(centro.x, v.altura(centro.x, centro.y) + alto - (alto + 3.0) * 0.5, centro.y)
	var lugar := Vector3(-20.0, 0.0, 20.0)
	lugar.y = v.altura(lugar.x, lugar.z)
	caixa.call(Vector2(lugar.x, lugar.z - 4.0), Vector2(5.0, 3.0), 0.36)
	caixa.call(Vector2(lugar.x, lugar.z + 4.0), Vector2(5.0, 3.0), 0.95)
	a.teleportar(lugar + Vector3(0, 0.3, 0), Armadura.Estado.CHAO)
	await _esperar(0.5)
	var d0: int = a.degraus
	cam.yaw = 0.0
	Input.action_press("frente")
	await _esperar(2.2 * 2.1 / Armadura.andar())  # o tempo de chegar ao meio da caixa, na velocidade de andar de agora
	Input.action_release("frente")
	var subiu: bool = a.degraus > d0 and a.global_position.z < lugar.z - 2.6 and a.global_position.y > v.altura(a.global_position.x, a.global_position.z) + 0.25
	a.teleportar(lugar + Vector3(0, 0.3, 0), Armadura.Estado.CHAO)
	await _esperar(0.5)
	cam.yaw = PI
	Input.action_press("frente")
	await _esperar(2.5)
	Input.action_release("frente")
	var barrou: bool = a.global_position.z < lugar.z + 2.6
	_soltar_tudo()
	# uma árvore de folha larga sem vizinha por perto
	var qual := -1
	for i in v.arv_pos.size():
		if i >= v.arv_nome.size() or v.arv_nome[i].contains("pinheiro") or v.arv_nome[i].contains("betula"):
			continue
		var p := v.arv_pos[i]
		if Vector2(p.x, p.z).length() < 170.0 or Vector2(p.x, p.z).length() > 600.0:
			continue
		var so := true
		for k in v.arv_pos.size():
			if k != i and Vector2(v.arv_pos[k].x - p.x, v.arv_pos[k].z - p.z).length() < 16.0:
				so = false
				break
		if so:
			qual = i
			break
	var arvore_ok := false
	var txt := "nenhuma árvore isolada"
	if qual >= 0:
		var p := v.arv_pos[qual]
		var s := v.arv_escala[qual] / 0.8
		var f: Array = v.forma_da_arvore(v.arv_nome[qual])
		a.teleportar(p + Vector3(9.0, 0.6, 0.0), Armadura.Estado.CHAO)
		await _esperar(0.4)
		var espaco := a.get_world_3d().direct_space_state
		var de_cima := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 80, 0), p + Vector3(0, 0.5, 0), 2))
		var topo_y := ((de_cima["position"] as Vector3).y - p.y) if not de_cima.is_empty() else -1.0
		var de_lado := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(6, 1.0, 0), p + Vector3(0, 1.0, 0), 2))
		var tronco_r := Vector2((de_lado["position"] as Vector3).x - p.x, (de_lado["position"] as Vector3).z - p.z).length() if not de_lado.is_empty() else -1.0
		var y_baixo := (float(f[3]) - float(f[4]) * 0.5) * s - 0.5
		var fora := float(f[0]) * s + 0.7
		var por_baixo := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(9, y_baixo, fora), p + Vector3(-9, y_baixo, fora), 2))
		var copa_de := (float(f[3]) - float(f[4]) * 0.5) * s
		arvore_ok = topo_y > copa_de and topo_y < (float(f[3]) + float(f[4]) * 0.5) * s + 0.6 and tronco_r > 0.1 and tronco_r < 0.9 and por_baixo.is_empty()
		txt = "%s: copa sólida de %.1f a %.1f m (raio achado no topo %.1f m), tronco de %.2f m de raio, livre por baixo (%s)" % [v.arv_nome[qual], copa_de, topo_y, float(f[2]) * s, tronco_r, por_baixo.is_empty()]
	# o projétil do mecha para numa parede no meio do caminho, e a parede tapa a vista
	var mc: MaquinaPequena = m.inimigos.todas[0] if m.inimigos and not m.inimigos.todas.is_empty() else null
	var parou := false
	var sem_vista := false
	if mc:
		m.inimigos.process_mode = Node.PROCESS_MODE_DISABLED
		mc.religar()
		var pm := mc.global_position + Vector3(0, 0, 30)
		a.teleportar(Vector3(pm.x, v.altura(pm.x, pm.z) + 0.3, pm.z), Armadura.Estado.CHAO)
		a.graca_pane = 0.0
		caixa.call(Vector2(mc.global_position.x, mc.global_position.z + 14.0), Vector2(14.0, 1.2), 9.0)
		await _esperar(0.3)
		var g0: int = a.golpes
		var p0: int = mc.paradas
		var boca := mc.centro() + Vector3(0, 0.6, 0)
		sem_vista = not mc.alvo_visivel(200.0, boca)
		mc.atirar_em(boca, mc.centro_alvo(), "bala", 0.0)
		for i in 90:
			await get_tree().physics_frame
			mc.atualizar_tiros(1.0 / 60.0)
		parou = mc.paradas > p0 and a.golpes == g0
		mc.desligar()
		m.inimigos.process_mode = Node.PROCESS_MODE_INHERIT
	corpo.queue_free()
	_ok(subiu and barrou and arvore_ok and parou and sem_vista,
		"física: degrau de 36 cm subiu andando (%s), de 95 cm barrou (%s); %s; o projétil parou na parede (%s) e a parede tapa a vista do mecha (%s)"
		% [subiu, barrou, txt, parou, sem_vista])
	a.recomecar()
	await _esperar(0.3)


## 30. Mechas e bichos não atravessam tronco, pedra, ruína nem a base: há obstáculos registrados; um mecha em
## ronda dá a volta numa fila de pedras e chega do outro lado; um cervo fugindo também; um mecha cercado
## percebe que travou e muda de plano.
func _ponto_27() -> void:
	print("mechas e bichos desviam dos obstáculos")
	_soltar_tudo()
	_zerar()
	var v: Vale = m.ilha
	# o que já está registrado: um tronco e a parede da base barram; o estrado da base não
	var com_tronco := -1
	for i in v.arv_pos.size():
		if Vector2(v.arv_pos[i].x, v.arv_pos[i].z).length() > 200.0:
			com_tronco = i
			break
	var tronco_barra := com_tronco >= 0 and not Obstaculos.livre(v, v.arv_pos[com_tronco].x, v.arv_pos[com_tronco].z, 0.4)
	var tb := Transform3D(Basis(Vector3.UP, Ruinas.BASE.z), Vector3(Ruinas.BASE.x, 0, Ruinas.BASE.y))
	var parede := tb * Vector3(0.4, 0, 6.6)
	var estrado := tb * Vector3(0.0, 0, -1.0)
	var base_ok := not Obstaculos.livre(v, parede.x, parede.z, 0.4) and Obstaculos.livre(v, estrado.x, estrado.z, 0.4)
	# uma fila de pedras no campo aberto, atravessada no caminho
	var a0 := Vector3(-30.0, 0.0, 30.0)
	var b0 := Vector3(-30.0, 0.0, 8.0)
	var pedras: Array[Vector3] = []
	for k in range(-2, 3):
		pedras.append(Vector3(a0.x + k * 1.7, 0.0, 19.0))
		Obstaculos.registrar(a0.x + k * 1.7, 19.0, 1.0)
	var perto := func(p: Vector3, folga: float) -> bool:
		for q in pedras:
			if Vector2(p.x - q.x, p.z - q.z).length() < folga:
				return true
		return false
	# o mecha em ronda
	var mc: Vigia = null
	for n in m.inimigos.todas:
		if n is Vigia and not (n as Vigia).chefe:
			mc = n
			break
	var chegou := false
	var atravessou := false
	var desviou := false
	var destravou := false
	if mc:
		a.teleportar(Vector3(-30.0, v.altura(-30.0, 62.0) + 0.3, 62.0), Armadura.Estado.CHAO)
		a.graca_pane = 999.0  # ninguém o enxerga: o mecha fica em ronda
		await _esperar(0.3)
		mc.religar()
		mc.process_mode = Node.PROCESS_MODE_INHERIT
		mc.global_position = Vector3(a0.x, v.altura(a0.x, a0.z), a0.z)
		mc.estado = Vigia.Estado.RONDA
		mc.pista = Vector3.INF  # sem pista de outro ponto: a árvore a mandaria procurar
		mc._destino = b0
		mc._pausa = 0.0
		var d0: int = mc.desvios
		var menor := INF
		var passou_t := 0.0
		while passou_t < 40.0:  # por tempo de jogo: sem tela os quadros passam mais depressa que 60 por segundo
			await get_tree().process_frame
			passou_t += get_process_delta_time()
			if perto.call(mc.global_position, 1.0 + mc.altura_m * 0.3 * 0.7):
				atravessou = true
			menor = minf(menor, Vector2(mc.global_position.x - b0.x, mc.global_position.z - b0.z).length())
			if menor < 1.5:
				break
			if mc.estado == Vigia.Estado.RONDA and mc._pausa <= 0.0 and mc._destino.distance_to(b0) > 0.1 and menor > 1.5:
				mc._destino = b0  # se trocou de destino ao destravar, o teste devolve o mesmo alvo
		chegou = menor < 1.5
		print("    mecha: menor distância ao destino %.1f m, parou em %s, destravou %d vezes, velocidade de ronda %.1f" % [menor, mc.global_position, mc.destravou, Vigia.VEL_RONDA])
		desviou = mc.desvios > d0
	# um cervo fugindo na direção da fila
	var cv: Cervo = null
	for n in m.vida.get_children():
		if n is Cervo and n.get_script() == Cervo:  # cervo mesmo: raposa e lobo herdam dele e andam de outro jeito
			cv = n
			break
	if cv == null:
		# nenhum cervo nascido por perto (os lugares são sorteados): o teste cria o dele
		cv = Cervo.new()
		cv.mapa = v
		cv.ameaca = a
		cv.casa = Vector3(a0.x, v.altura(a0.x, a0.z), a0.z)
		cv.raio_casa = 34.0
		cv.semente = 4242
		cv.position = cv.casa
		m.vida.add_child(cv)
		await _esperar(0.3)
	var cervo_passou := false
	var cervo_atravessou := false
	if cv:
		cv.process_mode = Node.PROCESS_MODE_DISABLED  # só o passo, chamado à mão
		cv.global_position = Vector3(a0.x + 0.3, v.altura(a0.x, a0.z), a0.z)
		cv.rotation.y = 0.0
		for i in 60 * 8:
			cv._passo(1.0 / 60.0, 5.0, Vector3(0, 0, -1), false, 2.5)
			cv.rotation.y = lerp_angle(cv.rotation.y, atan2(-cv._rumo.x, -cv._rumo.z), 0.2)
			if perto.call(cv.global_position, 1.0 + cv.altura_bicho * 0.32 * 0.7):
				cervo_atravessou = true
			if cv.global_position.z < 12.0:
				cervo_passou = true
				break
		cv.process_mode = Node.PROCESS_MODE_INHERIT
	if mc:
		# cercado: um anel de pedras justo em volta dele; ele tem de notar que travou. O anel tinha 2,6 m fixos e
		# sobrava 1 m de folga: com o mapa refeito em 2026-11-22 o mecha passou a rodar dentro dela (andava mais
		# de 0,5 m a cada 1,2 s e nunca contava como preso). Agora a folga é de 0,2 m, pelo tamanho do corpo
		var c0 := mc.global_position
		var r_anel := 1.0 + mc.altura_m * 0.3 + 0.2
		for k in 10:
			Obstaculos.registrar(c0.x + cos(k * TAU / 10.0) * r_anel, c0.z + sin(k * TAU / 10.0) * r_anel, 1.0)
		mc._destino = c0 + Vector3(0, 0, -20)
		mc._pausa = 0.0
		var t0: int = mc.destravou
		var passou_t := 0.0
		while passou_t < 4.0:
			await get_tree().process_frame
			passou_t += get_process_delta_time()
			if mc.estado == Vigia.Estado.RONDA and mc._pausa > 0.0:
				mc._pausa = 0.0
		destravou = mc.destravou > t0 and mc.global_position.distance_to(c0) < 2.2
		mc.desligar()
	a.graca_pane = 0.0
	_ok(Obstaculos.quantos > 800 and tronco_barra and base_ok and mc != null and chegou and not atravessou and desviou and destravou and cv != null and cervo_passou and not cervo_atravessou,
		"desvio: %d obstáculos registrados, tronco barra (%s), parede da base barra e o estrado não (%s); o mecha deu a volta na fila de pedras e chegou (%s, atravessou: %s, desviou: %s); cercado, notou que travou (%s); o cervo deu a volta (%s, atravessou: %s)"
		% [Obstaculos.quantos, tronco_barra, base_ok, chegou, atravessou, desviou, destravou, cervo_passou, cervo_atravessou])
	a.recomecar()
	await _esperar(0.3)


## 31. O drone colega fala quando o robô chega perto, e com ele na mira o tiro não sai. Os passos e os bipes
## de síntese existem.
func _ponto_28() -> void:
	print("drone colega: fala e não leva tiro")
	_soltar_tudo()
	_zerar()
	var v: Vale = m.ilha
	var dr: DroneColega = m.drone
	var falou := false
	var poupou := false
	var nao_saiu := false
	var atira_longe := false
	if dr:
		a.teleportar(Vector3(-40.0, v.altura(-40.0, 10.0) + 0.3, 10.0), Armadura.Estado.CHAO)
		await _esperar(0.6)
		var b0 := dr.bipes
		var perto := dr.posto + Vector3(0, 0, -4.5)
		a.teleportar(Vector3(perto.x, v.altura(perto.x, perto.z) + 0.5, perto.z), Armadura.Estado.CHAO)
		await _esperar(1.0)
		falou = dr.bipes > b0 and int(Som.contagem.get("drone_1", 0)) + int(Som.contagem.get("drone_2", 0)) + int(Som.contagem.get("drone_3", 0)) + int(Som.contagem.get("drone_4", 0)) + int(Som.contagem.get("drone_5", 0)) + int(Som.contagem.get("drone_6", 0)) > 0
		# mira no drone (duas voltas: a câmera fica atrás do robô, então a pontaria é acertada a partir dela)
		for volta in 3:
			var d: Vector3 = dr.global_position - cam.global_position
			cam.yaw = atan2(-d.x, -d.z)
			cam.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			await _esperar(0.3)
		var d0: int = m.tiro.disparos
		var p0: int = m.tiro.poupados
		Input.action_press("atirar")
		await _esperar(0.6)
		Input.action_release("atirar")
		poupou = m.tiro.poupados > p0
		nao_saiu = m.tiro.disparos == d0
		# virado para o outro lado, atira normalmente
		cam.yaw += PI
		cam.pitch = 0.0
		await _esperar(0.4)
		d0 = m.tiro.disparos
		Input.action_press("atirar")
		await _esperar(0.5)
		Input.action_release("atirar")
		atira_longe = m.tiro.disparos > d0
	var arquivos := true
	for nome in ["passo_1", "passo_6", "drone_1", "drone_6"]:
		if not ResourceLoader.exists(Som.PASTA % nome):
			arquivos = false
	_ok(dr != null and falou and poupou and nao_saiu and atira_longe and arquivos,
		"drone: falou quando o robô chegou perto (%s); com ele na mira o tiro não sai (poupou: %s, nenhum disparo: %s) e para o outro lado sai (%s); sons de síntese presentes (%s)"
		% [falou, poupou, nao_saiu, atira_longe, arquivos])
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.3)


## 32. Melhorias: o robô básico esquenta três vezes mais rápido no voo e não tem nado rápido; chegando perto
## de uma peça ele pega, e entrando no cilindro da base ela é instalada e aparece no corpo.
func _ponto_29() -> void:
	print("melhorias: robô básico, achar a peça e instalar no cilindro")
	_soltar_tudo()
	_zerar()
	var pm: PecasMundo = m.pecas
	Melhorias.tudo = false
	Melhorias.achadas = []
	Melhorias.instaladas = []
	a.visual.vestir_melhorias()
	pm.repor()
	await _esperar(0.2)
	_ok(Melhorias.calor_voo() > Ajustes.CALOR_VOO * 2.5 and not Melhorias.nado_rapido() and Melhorias.esfria_chao() < Ajustes.ESFRIA_CHAO,
		"o básico esquenta em ~%d s de voo, sem nado rápido" % int(100.0 / Melhorias.calor_voo()))
	_ok(a.visual.pecas.keys() == ["arma_pistola"] and pm._nos.size() == Melhorias.NOMES.size(), "básico sem peças no corpo (só a pistola do punho); %d peças na ilha" % pm._nos.size())
	var seco := true
	for nome: String in pm.onde:
		var p: Vector3 = pm.onde[nome]
		var nivel: float = m.ilha.agua(p.x, p.z)
		if nivel != -INF and nivel > p.y:
			seco = false
	_ok(seco, "todas as peças em chão seco")
	var pa: Vector3 = pm.onde["antena"]
	# no facho de luz, 6 m acima da caixa, não pega; nem a 3 m de lado
	a.teleportar(pa + Vector3(0, 6.0, 0), Armadura.Estado.AR)
	await _esperar(0.1)
	var no_facho: bool = Melhorias.achadas.is_empty()
	a.teleportar(pa + Vector3(3.0, 0.3, 0), Armadura.Estado.CHAO)
	await _esperar(0.3)
	_ok(no_facho and Melhorias.achadas.is_empty(), "o facho de luz e a vizinhança não pegam a peça: só encostando na caixa")
	var pf: Vector3 = pm.onde["farol"]
	var esp_t := a.get_world_3d().direct_space_state
	var teto_t := esp_t.intersect_ray(PhysicsRayQueryParameters3D.create(pf + Vector3(0, 0.4, 0), pf + Vector3(0, 4.0, 0), 1))
	var da_boca := Vector2(pf.x, pf.z).distance_to(Sumidouro.saida)
	var da_queda := Vector2(pf.x, pf.z).distance_to(Vector2(Vale.POCO.x, Vale.POCO.y))
	_ok(Sumidouro.existe and da_boca < 45.0 and teto_t.is_empty() and not Sumidouro.no_vazio(pf + Vector3(0, 1.0, 0)),
		"a peça da luz fica na entrada do Sumidouro, do lado de fora (a %.0f m da boca e a %.0f m da cachoeira), com vão livre por cima" % [da_boca, da_queda])
	a.teleportar(pa + Vector3(0, 0.3, 0), Armadura.Estado.CHAO)
	await _esperar(0.4)
	_ok(Melhorias.achadas.has("antena") and not Melhorias.tem("antena"), "chegou perto: pegou a antena (ainda não vale)")
	# no chão, o drone vem e instala ali mesmo, sem voltar à base; o robô fica parado enquanto isso
	var travou_i: bool = a.travado
	var inst0: int = m.drone.instalacoes if m.drone else 0
	for i in 60 * 7:
		await get_tree().physics_frame
		if Melhorias.tem("antena"):
			break
	await _esperar(0.3)
	_ok(travou_i and Melhorias.tem("antena") and a.visual.pecas.has("antena") and not a.travado and pm.instalacoes == 1 and (m.drone == null or m.drone.instalacoes == inst0 + 1),
		"o drone vem e instala a antena no lugar (o robô parado: %s; no corpo: %s; solto depois: %s)" % [travou_i, a.visual.pecas.has("antena"), not a.travado])
	# a oficina da base continua sabendo instalar (os testes dela desligam o drone)
	pm.auto = false
	Melhorias.instaladas.erase("antena")
	Melhorias.achar("antena")
	# a oficina: convite na boca, entra, instala gastando energia, recusa sem energia e sai
	var of: Oficina = m.oficina
	var b := BaseVale.boca_cilindro
	Melhorias.energia = 100.0
	Melhorias.achar("farol")
	a.teleportar(Vector3(b.x, m.ilha.altura(b.x, b.z) + 0.4, b.z), Armadura.Estado.CHAO)
	await _esperar(0.5)
	var convite: bool = of.perto and m.hud.dica != "" and not Melhorias.tem("antena")
	await _apertar("agir")
	await _esperar(2.4)
	_ok(convite and of.fase == Oficina.Fase.ABERTA and a.travado, "quadrado na boca do cilindro abre a oficina (o robô entra e fica parado)")
	of.instalar("antena")
	await _esperar(2.3)
	_ok(Melhorias.tem("antena") and a.visual.pecas.has("antena"), "instalou a antena: no corpo do robô")
	of.instalar("farol")
	await _esperar(2.3)
	_ok(Melhorias.tem("farol") and Melhorias.achadas.is_empty(), "a segunda peça instala em seguida, sem esperar (não há mais energia da base)")
	of.sair()
	await _esperar(1.8)
	_ok(of.fase == Oficina.Fase.FORA and not a.travado and m.hud.visible, "saiu da oficina e o robô voltou ao jogador")
	Melhorias.instaladas.erase("farol")
	pm.auto = true
	await _esperar(0.7)
	var longe := Melhorias.sinais.is_empty()
	var pr: Vector3 = pm.onde["radiador"]
	var b0 := pm.bipes
	a.teleportar(Vector3(pr.x + 150.0, m.ilha.altura(pr.x + 150.0, pr.z) + 0.4, pr.z), Armadura.Estado.CHAO)
	await _esperar(0.8)
	_ok(longe and Melhorias.sinais.size() >= 1 and Melhorias.sinais.size() <= 2 and pm.bipes == b0 + Melhorias.sinais.size() and Melhorias.base.is_finite(),
		"a antena só capta peça por perto (%d sinal a 150 m), com bipe; a base está na bússola" % Melhorias.sinais.size())
	Melhorias.tudo = true
	Melhorias.instaladas = []
	Melhorias.energia = 100.0
	Melhorias.sinais.clear()
	a.visual.vestir_melhorias()
	pm.repor()


## 33. Scanner: a seta para a direita leva a câmera para os olhos do robô; com o círculo em cima do Faísca
## caído a leitura enche e sai a ficha; apertando de novo, volta à terceira pessoa.
func _ponto_30() -> void:
	print("scanner: primeira pessoa, leitura no círculo e ficha")
	_soltar_tudo()
	_zerar()
	var sc: Scanner = m.scanner
	var f := BaseVale.faisca_em
	var de := f + (a.global_position - f).normalized() * 0.0 + Vector3(4.5, 0, 3.0)
	a.teleportar(Vector3(de.x, m.ilha.altura(de.x, de.z) + 0.4, de.z), Armadura.Estado.CHAO)
	await _esperar(0.6)
	await _apertar("scanner")
	await _esperar(0.3)
	var entrou: bool = sc.ligado and cam.primeira and not a.visual.visible
	for volta in 3:
		var d: Vector3 = f + Vector3(0, 0.45, 0) - cam.global_position
		cam.yaw = atan2(-d.x, -d.z)
		cam.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await _esperar(0.2)
	var l0 := sc.leituras
	await _esperar(2.2)
	_ok(entrou and sc.leituras == l0 + 1 and String(sc.ficha.get("nome", "")) == "Faísca",
		"círculo em cima do Faísca: leitura completa e ficha (%s)" % String(sc.ficha.get("nome", "nada")))
	cam.yaw += PI
	await _esperar(1.2)
	var largou: bool = not (sc.alvo_atual is String)  # virado, o Faísca saiu do círculo (outro alvo pode ter entrado)
	await _apertar("scanner")
	await _esperar(0.3)
	_ok(largou and not sc.ligado and not cam.primeira and a.visual.visible, "virando a câmera o Faísca sai do círculo; apertando de novo volta à terceira pessoa")


## 34. A Fundição: a cratera é chata e sem árvores; ficar 18 s dentro liga a onda, os robôs saem da porta, vencidos
## dão experiência e sucata, a onda seguinte vem depois do respiro e sair da cratera para tudo. E a pistola:
## segurando o gatilho sai um tiro só.
func _ponto_31() -> void:
	print("fundição: cratera, ondas, recompensa e pistola")
	_soltar_tudo()
	_zerar()
	var v: Vale = m.ilha
	var f: Fundicao = m.fundicao
	var chato := true
	for lx: float in [-46.0, -20.0, 0.0, 20.0, 46.0]:
		for lz: float in [-36.0, -15.0, 0.0, 15.0, 36.0, 50.0]:
			var p := Fundicao.aqui(lx, 0, lz)
			if absf(v.altura(p.x, p.z) - Fundicao.PISO) > 0.3:
				chato = false
	var atras := Fundicao.aqui(0, 0, -Fundicao.MZ - 40.0)
	var morro := v.altura(atras.x, atras.z) - Fundicao.PISO
	_ok(f != null and chato and morro > 18.0 and not Ruinas.livre(Fundicao.CENTRO.x + 40.0, Fundicao.CENTRO.y),
		"o chão do galpão é chato, sem mata, e os fundos entram no morro (%.0f m acima do piso, 40 m atrás)" % morro)
	var meio := Vector3(Fundicao.CENTRO.x + 2.6, Fundicao.PISO + 0.4, Fundicao.CENTRO.y)
	a.teleportar(meio, Armadura.Estado.CHAO)
	await _esperar(0.5)
	# a pistola: gatilho segurado por 1 s dá um disparo; três apertos dão três
	cam.pitch = 0.5
	var d0: int = m.tiro.disparos
	Input.action_press("atirar")
	await _esperar(1.0)
	Input.action_release("atirar")
	var um: bool = m.tiro.disparos == d0 + 1
	for k in 3:
		await _apertar("atirar")
		await _esperar(0.3)
	_ok(um and m.tiro.disparos == d0 + 4, "pistola: segurar dá um tiro só; cada aperto, um (%d em 4)" % (m.tiro.disparos - d0))
	_zerar()
	# não há botão: quem entra é avisado, e ficando 18 s a horda começa (aqui a contagem é encurtada)
	var convite: bool = f.avisos_perigo >= 1 and f.fase == Fundicao.Fase.PARADA and not m.hud.dica.begins_with("{agir}  ligar")
	f.perigo_t = 0.4
	await _esperar(0.8)
	var contando: bool = f.fase == Fundicao.Fase.CONTAGEM and f.onda == 1
	await _esperar(Fundicao.T_CONTAGEM + 4.5)
	var esperado := Fundicao.receita(1).size()
	_ok(convite and contando and f.fase == Fundicao.Fase.ONDA and f.vivos.size() == esperado,
		"quem entra no galpão é avisado e, ficando lá, a onda 1 começa sozinha: %d robôs saem da porta" % f.vivos.size())
	# saem da porta e se abrem em leque: não ficam todos na mesma linha. Na onda 1 andam a 70% (§131): passam a
	# porta quase em fila e se abrem dos 6 s em diante (uns 16 m aos 7,5 s)
	await _esperar(3.0)
	var xs := []
	for mc0 in f.vivos:
		xs.append(mc0.global_position.x)
	var abertura: float = (xs.max() - xs.min()) if xs.size() > 1 else 0.0
	_ok(abertura > 6.0, "os robôs não saem em fila reta: 7,5 s depois da porta já abriram %.0f m" % abertura)
	Arsenal.xp = Arsenal.xp_do_nivel(2) - 5  # a um passo do nível 2: vencer a onda sobe de nível, com a aura
	var xp0 := Arsenal.xp
	var auras0 := int(EfeitosTiro.contagem.get("aura", 0))
	for mc in f.vivos.duplicate():
		mc.calor = 100.0
		mc.desligar()
	await _esperar(0.5)
	_ok(Arsenal.nivel() == 2 and f.subidas == 1 and int(EfeitosTiro.contagem.get("aura", 0)) == auras0 + 1, "subiu para o nível 2 e a aura apareceu em volta do robô")
	_ok(f.fase == Fundicao.Fase.RESPIRO and Arsenal.xp > xp0 and Arsenal.sucata >= esperado and m.hud.placar != "",
		"robôs vencidos: experiência %d, sucata %d, e o respiro começa" % [Arsenal.xp, Arsenal.sucata])
	a.calor = 0.0
	await _esperar(Fundicao.respiro_de(1) + 1.0)  # o respiro da 1ª é curto (6 s); esperar 16 s deixava a onda 2 derrubar o robô
	var segunda: bool = f.fase == Fundicao.Fase.ONDA and f.onda == 2
	a.teleportar(Vector3(Fundicao.CENTRO.x + Fundicao.SAIU + 12.0, v.altura(Fundicao.CENTRO.x + Fundicao.SAIU + 12.0, Fundicao.CENTRO.y) + 0.5, Fundicao.CENTRO.y), Armadura.Estado.CHAO)
	await _esperar(0.6)
	_ok(m.hud.resumo_t > 0.0 and m.hud._resumo_linhas.size() == 6 and String(m.hud._resumo_linhas[1][1]).ends_with("novo") and Arsenal.recorde == 1,
		"ao sair aparece o resumo da rodada, com o recorde novo (%s)" % String(m.hud._resumo_linhas[1][1] if m.hud._resumo_linhas.size() > 1 else "nada"))
	_ok(segunda and f.fase == Fundicao.Fase.PARADA and f.vivos.is_empty() and f.onda == 0 and m.hud.placar == "",
		"a onda 2 vem sozinha; saindo da cratera tudo para e a horda recomeça da onda 1 na volta")
	# o telhado segura o robô: solto de cima em vários pontos (painéis, emendas e nervuras) ele para em cima,
	# e voando depressa contra a lateral do arco ele não atravessa
	var em_cima := 0
	var pontos_teto := [Vector2(-30.0, 20.0), Vector2(-14.2, 28.5), Vector2(22.0, -30.0), Vector2(38.0, 0.0), Vector2(-44.0, 9.5), Vector2(9.8, 19.0)]
	for pt: Vector2 in pontos_teto:
		a.teleportar(Fundicao.aqui(pt.x, Fundicao.teto(pt.x) + 6.0, pt.y), Armadura.Estado.AR)
		await _esperar(1.6)
		var lz: float = a.global_position.z - Fundicao.CENTRO.y
		var lx: float = a.global_position.x - Fundicao.CENTRO.x
		if a.global_position.y - Fundicao.PISO > Fundicao.teto(lx) - 0.4 or absf(lx) > Fundicao.ARCO_A or absf(lz) > Fundicao.MZ + 1.0:
			em_cima += 1
	a.teleportar(Fundicao.aqui(-75.0, 8.0, 10.0), Armadura.Estado.VOO, Vector3(40.0, 0, 0))
	cam.yaw = -PI * 0.5
	cam.pitch = 0.0
	await _esperar(1.2)
	var fora_arco: bool = (a.global_position.x - Fundicao.CENTRO.x) < -Fundicao.ARCO_A * 0.75
	_ok(em_cima == pontos_teto.size() and fora_arco, "o telhado da forja segura o robô (%d de %d pousos em cima; voando contra a lateral, parou a %.0f m do meio)" % [em_cima, pontos_teto.size(), a.global_position.x - Fundicao.CENTRO.x])
	a.teleportar(meio, Armadura.Estado.CHAO)
	await _esperar(0.3)
	# o minichefe: aviso antes de sair, depois a barra de vida no alto; os sons novos existem
	a.teleportar(meio, Armadura.Estado.CHAO)
	await _esperar(0.3)
	f.ligar()
	var da_um: bool = f.onda == 1  # toda horda começa da onda 1
	f.onda = 5  # para o teste, pula direto para a do minichefe
	await _esperar(Fundicao.T_CONTAGEM + 1.2)
	var avisando: bool = f._chefe_t > 0.0 and f.chefe_vivo == null and m.hud.chefe_vida < 0.0
	await _esperar(Fundicao.T_AVISO_CHEFE + 2.0)
	var com_barra: bool = f.chefe_vivo != null and f.chefe_vivo is Mecha and String((f.chefe_vivo as Mecha).ficha.get("nome", "")) == "Canhoneiro" and m.hud.chefe_vida > 0.9 and m.hud.chefe_nome == "Canhoneiro"
	var sons_ok := true
	for nome_s: String in ["laser_pistola", "laser_rajada", "laser_precisao", "laser_duplo", "canhao_tiro", "canhao_carga", "missil_sai", "granada_sai", "explosao_1", "explosao_2",
			"espada_1", "espada_2", "trava", "sem_municao", "roda_abre", "roda_troca", "caixa_sai", "caixa_pega", "nivel", "fabricou", "onda_comeca", "onda_vencida", "chefe_aviso",
			"porta_abre", "chefe_cai", "perdeu"]:
		if not ResourceLoader.exists(Som.PASTA % nome_s):
			sons_ok = false
	_ok(avisando and com_barra and sons_ok, "minichefe: 2,6 s de aviso, depois o Canhoneiro sai e a barra de vida aparece; os 26 sons novos existem")
	f._parar("")
	var zerou: bool = f.onda == 0
	_ok(da_um and zerou, "toda horda começa da onda 1, e parar a rodada zera a contagem")
	_ok(Fundicao.receita(5)[0]["chefe"] and Fundicao.receita(10).size() < Fundicao.receita(9).size(), "de 5 em 5 ondas a receita traz um minichefe com escolta menor")
	# a dificuldade sobe aos poucos: só ataque de perto nas três primeiras; fuzis da 4ª, canhões da 7ª, mísseis da 10ª
	var so_perto := true
	for n in [1, 2, 3]:
		for d in Fundicao.receita(n):
			if d["arma"] != "corpo":
				so_perto = false
	var conta := func(n: int, arma: String) -> int:
		var q := 0
		for d in Fundicao.receita(n):
			if d["arma"] == arma:
				q += 1
		return q
	var perto_vivos := true
	for mc0 in f.vivos:
		perto_vivos = perto_vivos and mc0.corpo_a_corpo
	_ok(so_perto and conta.call(4, "bala") >= 1 and conta.call(4, "pesado") == 0 and conta.call(7, "pesado") >= 1 and conta.call(9, "missil") == 0 and conta.call(11, "missil") >= 1
		and conta.call(8, "corpo") >= 3, "ondas 1 a 3 só de perto; fuzis na 4ª (%d), canhões na 7ª (%d), mísseis depois da 10ª (%d na 11ª)" % [conta.call(4, "bala"), conta.call(7, "pesado"), conta.call(11, "missil")])
	# fabricáveis: sem a mira assistida a mira não trava; com materiais e nível, a oficina fabrica
	Arsenal.tudo = false
	_ok(not Arsenal.tem("mira") and Arsenal.falta("mira") != "" and Arsenal.golpes_pane() == Ajustes.PANE_GOLPES, "a mira assistida é fabricável: sem ela não trava, e sem materiais não fabrica")
	Arsenal.xp = Arsenal.xp_do_nivel(5)  # a vida extra pede o nível 5 (doc §158)
	Arsenal.sucata = 100
	Arsenal.nucleos = 9
	var fez: bool = Arsenal.fabricar("mira") and Arsenal.fabricar("escudo") and Arsenal.fabricar("vida")
	var sobra := Arsenal.sucata
	# o escudo de fábrica engole um acerto e quebra (2026-11-21: começa com 1 e sobe a 3 pelos degraus)
	var de_fabrica: int = Arsenal.escudo_cargas()
	a.escudo_t = 0.0
	a.escudo_cargas = Arsenal.escudo_cargas()
	a.avaria = 0
	a.levar_golpe(Vector3.FORWARD, 1.0)
	var quebrou_1: bool = a.escudo_t > 0.0 and a.avaria == 0
	# os dois degraus pedem nível 6 e 9 e levam o escudo a 2 e a 3 acertos, o máximo
	Arsenal.xp = Arsenal.xp_do_nivel(9)
	Arsenal.sucata += 80
	Arsenal.nucleos += 3
	Arsenal.chips += 1
	var d1: bool = Arsenal.melhorar("escudo") and Arsenal.escudo_cargas() == 2
	var d2: bool = Arsenal.melhorar("escudo") and Arsenal.escudo_cargas() == 3
	var no_topo: bool = not Arsenal.pode_melhorar("escudo") and Arsenal.falta_degrau("escudo") == "no topo"
	a.escudo_t = 0.0
	a.escudo_cargas = Arsenal.escudo_cargas()
	a.levar_golpe(Vector3.FORWARD, 1.0)
	var inteiro_2: bool = a.escudo_t <= 0.0 and a.escudo_cargas == 2
	a.levar_golpe(Vector3.FORWARD, 1.0)
	a.levar_golpe(Vector3.FORWARD, 1.0)
	a.visual.vestir_melhorias()
	var no_corpo: bool = a.visual.pecas.has("vida") and a.visual.pecas.has("escudo")
	_ok(no_corpo, "a vida extra (ombreiras) e o escudo (emissor nas costas) aparecem no robô")
	_ok(fez and Arsenal.tem("mira") and sobra == 15 and Arsenal.golpes_pane() == Ajustes.PANE_GOLPES + 1 and a.avaria == 0 and inteiro_2 and a.escudo_t > 0.0,
		"fabricou mira, escudo e vida extra: sobra %d de sucata, aguenta %d acertos e o escudo no topo engoliu três antes de quebrar" % [sobra, Arsenal.golpes_pane()])
	_ok(de_fabrica == 1 and quebrou_1 and d1 and d2 and no_topo,
		"escudo em degraus: de fábrica segura %d acerto (quebrou no primeiro: %s); os degraus o levam a 2 (%s) e a 3 (%s), e no 3 para (%s)" % [de_fabrica, quebrou_1, d1, d2, no_topo])
	Arsenal.tudo = true
	Arsenal.zerar()
	a.recomecar()


## 35. Armas: a rajada repete segurando; o canhão carrega e estoura em área; o tiro duplo solta dois; a
## granada desliga a máquina perto de onde cai; a roda (L1) troca a arma em câmera lenta e só deixa
## escolher o que foi fabricado.
func _ponto_32() -> void:
	print("armas: modos de tiro, granada e roda")
	_soltar_tudo()
	_zerar()
	var v: Vale = m.ilha
	var roda: RodaArmas = m.get_node("RodaArmas")
	var lugar := Vector3(-30.0, v.altura(-30.0, 60.0) + 0.4, 60.0)
	a.teleportar(lugar, Armadura.Estado.CHAO)
	cam.pitch = 0.3
	await _esperar(0.5)
	Arsenal.tudo = false
	Arsenal.fabricados = []
	Arsenal.modo = "pistola"
	roda.trocar("rajada")
	var travou: bool = Arsenal.modo == "pistola" and Arsenal.granadas_max() == 0
	Arsenal.tudo = true
	Arsenal.repor_granadas()
	roda.trocar("rajada")
	var d0: int = m.tiro.disparos
	Input.action_press("atirar")
	await _esperar(0.6)
	Input.action_release("atirar")
	var rajada: int = m.tiro.disparos - d0
	_ok(travou and Arsenal.modo == "rajada" and rajada >= 5, "sem fabricar não troca; a rajada repete segurando (%d tiros em 0,6 s)" % rajada)
	# a rajada esquenta: segurando direto ela enche, trava e não atira até esfriar (§128)
	await _esperar(2.0)
	var d_q: int = m.tiro.disparos
	Input.action_press("atirar")
	for i_q in 120:
		if m.tiro.rajada_quente:
			break
		await _esperar(0.05)
	var quente: bool = m.tiro.rajada_quente
	var d_trava: int = m.tiro.disparos
	await _esperar(0.8)
	var parada: bool = m.tiro.disparos == d_trava
	Input.action_release("atirar")
	await _esperar(3.0)
	_ok(quente and parada and not m.tiro.rajada_quente and d_trava - d_q >= 20,
		"a rajada esquenta: %d tiros e trava; travada não atira, e esfria em seguida" % (d_trava - d_q))
	_zerar()
	roda.trocar("duplo")
	await _esperar(0.3)
	var dd0: int = m.tiro.disparos
	await _apertar("atirar")
	await _esperar(0.1)
	var so_direito: bool = m.tiro.disparos == dd0 + 1
	await _esperar(0.3)
	Input.action_press("mirar")
	Input.action_press("atirar")
	await _esperar(0.25)
	var sem_mira: bool = not a.mirando and a.atirando_e > 0.0
	await _esperar(0.25)
	Input.action_release("mirar")
	Input.action_release("atirar")
	var dois: bool = so_direito and sem_mira and m.tiro.disparos == dd0 + 3 and a.visual.pecas.has("arma_duplo")
	_zerar()
	roda.trocar("canhao")
	await _esperar(0.4)
	d0 = m.tiro.disparos
	Input.action_press("atirar")
	await _esperar(0.7)
	var carregando: bool = m.tiro.carga > 0.4 and m.tiro.disparos == d0
	await _esperar(0.6)
	Input.action_release("atirar")
	await _esperar(0.2)
	_ok(dois and carregando and m.tiro.disparos == d0 + 1 and m.tiro.carga == 0.0, "tiro duplo: R2 um braço, L2 o outro (sem mirar, levantando o braço esquerdo); o canhão carrega e dispara ao soltar")
	# o estouro pega a máquina que está perto, e a de longe não
	var mc := Mecha.new()
	mc.mapa = v
	mc.casa = lugar + Vector3(0, 0, -14.0)
	mc.semente = 31
	m.add_child(mc)
	mc.global_position = mc.casa
	mc.pose_foto = 0
	await _esperar(0.3)
	var c0: float = mc.calor
	m.tiro._estouro(mc.centro() + Vector3(3.0, 0, 0), 2.0, 6.0)
	var pegou: bool = mc.calor > c0 + 10.0
	var c1: float = mc.calor
	m.tiro._estouro(mc.centro() + Vector3(14.0, 0, 0), 2.0, 6.0)
	var longe_nao: bool = mc.calor == c1
	# a granada sai em arco, cai e estoura
	_zerar()
	mc.calor = 0.0
	var g0: int = Arsenal.granadas
	for volta in 3:
		# a mira no chão, ao pé da mecha: é ali que a granada cai
		var dg: Vector3 = mc.global_position + Vector3(0, 0.1, 0) - cam.global_position
		cam.yaw = atan2(-dg.x, -dg.z)
		cam.pitch = atan2(dg.y, Vector2(dg.x, dg.z).length())
		await _esperar(0.2)
	Input.action_press("granada")
	await _esperar(0.3)
	var arco_g: PackedVector3Array = m.tiro.arco
	var sobe_g: Vector3 = (arco_g[1] - arco_g[0]).normalized() if arco_g.size() > 5 else Vector3.ZERO
	var cai_g: Vector3 = arco_g[arco_g.size() - 1] if arco_g.size() > 5 else Vector3.ZERO
	# sai a uns 70° e cai perto de onde a mira aponta (a mecha)
	var arco_ok: bool = arco_g.size() > 5 and Arsenal.granadas == g0 and rad_to_deg(asin(sobe_g.y)) > 60.0 and Vector2(cai_g.x - mc.global_position.x, cai_g.z - mc.global_position.z).length() < 5.0 and CameraVoo.afasta > 0.5
	Input.action_release("granada")
	await _esperar(3.4)
	_ok(arco_ok and pegou and longe_nao and Arsenal.granadas == g0 - 1 and m.tiro.granadas_jogadas >= 1 and m.tiro._granadas.is_empty() and mc.calor > 0.0,
		"segurando aparece o arco, que sai a 70° e cai onde a mira aponta, e a câmera recua; soltando, a granada esquenta a mecha (%.0f)" % mc.calor)
	# mísseis: segurando trava a máquina à frente; soltando sai um míssil que a segue
	_zerar()
	mc.calor = 0.0
	roda.trocar("misseis")
	var mi0: int = Arsenal.misseis
	for volta in 3:
		var dm: Vector3 = mc.centro() - cam.global_position
		cam.yaw = atan2(-dm.x, -dm.z)
		cam.pitch = atan2(dm.y, Vector2(dm.x, dm.z).length())
		await _esperar(0.2)
	Input.action_press("atirar")
	await _esperar(0.6)
	var travou_m: bool = m.tiro.travas.has(mc) and m.tiro.travas.size() <= 4 and Arsenal.misseis == mi0
	Input.action_release("atirar")
	await _esperar(0.25)
	var subindo := false
	for filho in m.tiro.get_children():
		if String(filho.name).begins_with("Missil") and (filho as Node3D).global_position.y > a.global_position.y + 2.0:
			subindo = true
	await _esperar(2.4)
	travou_m = travou_m and subindo
	# (outra mecha da ilha pode estar no cone e ser travada também: vale um míssil por alvo)
	_ok(travou_m and m.tiro.misseis_lancados >= 1 and Arsenal.misseis == mi0 - m.tiro.misseis_lancados and mc.calor > 30.0,
		"mísseis: segurando trava a mecha; soltando o míssil sobe do ombro, vira e acerta (calor %.0f, restam %d)" % [mc.calor, Arsenal.misseis])
	mc.queue_free()
	# as caixas das forjas: a de conserto apaga os acertos, a de munição enche os lançadores
	var fd: Fundicao = m.fundicao
	a.avaria = 2
	Arsenal.granadas = 0
	fd.soltar_caixa("conserto")
	fd.soltar_caixa("municao")
	await _esperar(5.0)
	for cx in fd._caixas.duplicate():
		a.teleportar((cx["no"] as Node3D).global_position + Vector3(0.5, 0.4, 0), Armadura.Estado.CHAO)
		await _esperar(0.4)
	_ok(fd.caixas_pegas == 2 and a.avaria == 0 and Arsenal.granadas == Arsenal.granadas_max() and Arsenal.misseis == Arsenal.misseis_max(),
		"caixas das forjas: a de conserto apagou os acertos e a de munição encheu os lançadores (%d pegas)" % fd.caixas_pegas)
	# a espada de laser: R3 no chão dá um golpe em arco que alterna de lado e esquenta a mecha à frente,
	# mas não a que está atrás
	_zerar()
	a.teleportar(lugar, Armadura.Estado.CHAO)
	cam.yaw = 0.0
	cam.pitch = 0.0
	await _esperar(0.4)
	var me1 := Mecha.new()
	var me2 := Mecha.new()
	for par in [[me1, Vector3(0, 0, -1.9)], [me2, Vector3(0, 0, 3.2)]]:  # a da frente ao alcance do braço com a lâmina curta
		var mx: Mecha = par[0]
		mx.mapa = v
		mx.casa = lugar + (par[1] as Vector3)
		mx.semente = 33
		m.add_child(mx)
		mx.global_position = mx.casa
		mx.pose_foto = 0
	await _esperar(0.3)
	var lado0: float = a.espada_lado
	var onde0: Vector3 = a.global_position
	await _apertar("espada")
	await _esperar(0.1)
	var acesa: bool = a.espada_t > 0.0 and a.espada_lado == -lado0
	await _esperar(0.5)
	await _apertar("espada")
	await _esperar(0.15)
	var andou_e: float = Vector2(a.global_position.x - onde0.x, a.global_position.z - onde0.z).length()
	_ok(acesa and m.tiro.golpes_espada == 2 and a.espada_lado == lado0 and me1.calor > 30.0 and me2.calor == 0.0 and a.calor < 1.0 and andou_e < 0.05,
		"espada: dois golpes, um de cada lado; a mecha da frente esquentou (%.0f), a de trás não, o motor do robô não aqueceu e ele não saiu do lugar (%.2f m)" % [me1.calor, andou_e])
	me1.queue_free()
	me2.queue_free()
	await _esperar(0.5)
	# chegando à base, no chão, munição e vida voltam
	Arsenal.granadas = 0
	Arsenal.misseis = 1
	a.avaria = 2
	var bb := BaseVale.boca_cilindro
	a.teleportar(Vector3(bb.x + 8.0, v.altura(bb.x + 8.0, bb.z + 5.0) + 0.4, bb.z + 5.0), Armadura.Estado.CHAO)
	await _esperar(0.5)
	_ok(Arsenal.granadas == Arsenal.granadas_max() and Arsenal.misseis == Arsenal.misseis_max() and a.avaria == 0 and m.oficina.recargas >= 1,
		"chegando à base no chão, munição e vida são recarregadas")
	a.teleportar(lugar, Armadura.Estado.CHAO)
	await _esperar(0.3)
	# a roda: abre em câmera lenta, o analógico direito escolhe e soltar troca
	roda.trocar("pistola")
	# um toque no L1 passa para a próxima arma, sem abrir a roda
	await _apertar("roda")
	await _esperar(0.1)
	var toque: bool = Arsenal.modo == "duplo" and not RodaArmas.aberta and Engine.time_scale == 1.0  # a ordem nova: pistola, duplo...
	roda.trocar("pistola")
	Input.action_press("roda")
	await _esperar(0.4)
	var abriu: bool = toque and RodaArmas.aberta and Engine.time_scale < 0.5 and CameraVoo.travada
	Input.action_press("olhar_direita")
	for k in 4:
		await get_tree().process_frame
	var apontou: String = roda.escolha
	Input.action_release("olhar_direita")
	Input.action_release("roda")
	for k in 3:
		await get_tree().process_frame
	_ok(abriu and not RodaArmas.aberta and Engine.time_scale == 1.0 and not CameraVoo.travada and Arsenal.modo == apontou and apontou != "pistola",
		"um toque no L1 passa para a próxima arma; segurando abre a roda em câmera lenta e soltar troca (%s)" % Arsenal.modo)
	Arsenal.modo = "pistola"
	_zerar()


## A ilha de 3 km (doc §79–80): o mar em toda a volta, as regiões novas e os marcos do leste.
func _ponto_33() -> void:
	print("ilha de 3 km e marcos do leste")
	_soltar_tudo()
	_zerar()
	var v: Vale = m.ilha
	# mar nas quatro bordas do mapa e terra nas regiões novas
	var bordas := true
	for p: Vector2 in [Vector2(0, -1480), Vector2(0, 1480), Vector2(-1480, 0), Vector2(1480, 0)]:
		if not is_equal_approx(v.agua(p.x, p.y), Vale.MAR):
			bordas = false
	var terras := true
	for p: Vector2 in [Vector2(1150, -1120), Vector2(1180, -480), Vector2(850, 800), Vector2(-830, 980), Vector2(-1150, -300), Vector2(0, -1150)]:
		if v.altura(p.x, p.y) < 3.0:
			terras = false
	_ok(bordas and terras, "ilha de 3 km: mar nas quatro bordas (%s) e terra nas regiões novas (%s)" % [bordas, terras])
	# a lagoa segura a água, o córrego corre do pé da represa ao mar e o leste não tem máquina hostil
	var lagoa := v.agua(Vale.REPRESA_LAGOA.x, Vale.REPRESA_LAGOA.y)
	var junto := v.agua(MarcosLeste.represa_x(-20.0) - 4.0, MarcosLeste.REPRESA.y - 20.0)
	var depois := v.agua(Vale.REPRESA_X + 2.0, MarcosLeste.REPRESA.y + 18.0)  # atrás da parede, fora do córrego: seco
	var corrego := v.agua(Vale.RIO_REPRESA[1].x, Vale.RIO_REPRESA[1].y)
	var hostis_leste := 0
	for mc: Node3D in m.inimigos.todas:
		if mc.global_position.x > 250.0:
			hostis_leste += 1
	_ok(is_equal_approx(lagoa, Vale.REPRESA_NIVEL) and is_equal_approx(junto, Vale.REPRESA_NIVEL) and depois == -INF and corrego > Vale.MAR and corrego < 14.0 and hostis_leste == 0,
		"represa: lagoa a %.1f m, água até a parede (%.1f), seco atrás dela (%s), córrego a %.1f m; %d máquinas hostis no leste" % [lagoa, junto, depois == -INF, corrego, hostis_leste])
	# os marcos existem, têm nome e são sólidos: um raio de cima acha a parede, o balcão do farol e um gigante
	var nomes := 0
	for l: Dictionary in m.locais.lista:
		if l["nome"] in ["A Represa Rachada", "O Farol Apagado", "O Sono dos Gigantes", "O Cais Submerso", "A Ilha do Relé", "A Fenda Escura", "Costa Quebrada", "Encostas do Dique", "Cabo do Vento", "Arquipélago Raso", "Chapada do Sudoeste"]:
			nomes += 1
	var espaco := a.get_world_3d().direct_space_state
	var bate := func(x: float, z: float) -> float:
		var r := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 400.0, z), Vector3(x, -20.0, z), 1))
		return (r["position"] as Vector3).y if not r.is_empty() else -INF
	var parede: float = bate.call(MarcosLeste.represa_x(-22.0), MarcosLeste.REPRESA.y - 22.0)
	# o alto do farol não fica em cima do pé: a torre pende para o mar
	var balcao: float = bate.call(MarcosLeste.farol_topo.x - 4.0, MarcosLeste.farol_topo.z + 4.0)
	var gd: Array = MarcosLeste.DORMINDO[1]
	var gigante: float = bate.call(MarcosLeste.GIGANTES.x + float(gd[0]), MarcosLeste.GIGANTES.y + float(gd[1]))
	var chao_g := v.altura(MarcosLeste.GIGANTES.x + float(gd[0]), MarcosLeste.GIGANTES.y + float(gd[1]))
	var chao_f := v.altura(MarcosLeste.FAROL.x, MarcosLeste.FAROL.y)
	_ok(nomes == 11 and parede > MarcosLeste.REPRESA_TOPO - 1.0 and balcao > chao_f + MarcosLeste.FAROL_ALTURA - 8.0 and gigante > chao_g + 25.0 and MarcosLeste.gigantes.size() == 4,
		"marcos do leste: %d nomes novos na lista; a parede da represa chega a %.0f m, o farol a %.0f m do chão, o gigante de pé a %.0f m; %d gigantes" % [
			nomes, parede, balcao - chao_f, gigante - chao_g, MarcosLeste.gigantes.size()])
	# os lugares de água: dá para pousar no começo do cais e na plataforma da torre; o contêiner aberto está no fundo
	var rumo := Vector2(cos(MarcosMar.CAIS_RUMO), sin(MarcosMar.CAIS_RUMO))
	var comeco := MarcosMar.CAIS + rumo * 8.0
	var tabuleiro: float = bate.call(comeco.x, comeco.y)
	var afundado := MarcosMar.CAIS + rumo * 78.0
	var trecho_fundo: float = bate.call(afundado.x, afundado.y)
	var plataforma: float = bate.call(MarcosMar.rele_topo.x + 1.5, MarcosMar.rele_topo.z + 1.5)
	var chao_r := v.altura(MarcosMar.RELE.x, MarcosMar.RELE.y)
	var ca := MarcosMar.conteiner_aberto
	_ok(tabuleiro > 1.8 and tabuleiro < 3.2 and trecho_fundo < 0.6 and plataforma > chao_r + 18.0 and ca.y < -2.0 and v.agua(ca.x, ca.z) == Vale.MAR
			and MarcosMar.conteineres >= 15 and MarcosMar.pilares == 12,
		"cais e relé: tabuleiro a %.1f m, trecho afundado a %.1f m, plataforma da torre a %.0f m do chão, contêiner aberto a %.1f m de fundura; %d contêineres, %d pilares" % [
			tabuleiro, trecho_fundo, plataforma - chao_r, -ca.y, MarcosMar.conteineres, MarcosMar.pilares])
	# a Fenda Escura: aberta (sem teto), funda, com os cogumelos e os morcegos
	var meio_f := FendaEscura.ponto(250.0)
	var chao_fe := v.altura(meio_f.x, meio_f.y)
	var beira_f := FendaEscura.ponto(250.0) + Vector2(-FendaEscura.rumo(250.0).y, FendaEscura.rumo(250.0).x) * 40.0
	var ceu_aberto: float = bate.call(meio_f.x, meio_f.y)
	_ok(absf(ceu_aberto - chao_fe) < 3.5 and v.altura(beira_f.x, beira_f.y) > chao_fe + 35.0 and FendaEscura.cogumelos.size() >= 12 and FendaEscura.bandos.size() == 3,
		"fenda escura: aberta para o céu, %.0f m de fundura, %d cogumelos, %d bandos de morcegos" % [v.altura(beira_f.x, beira_f.y) - chao_fe, FendaEscura.cogumelos.size(), FendaEscura.bandos.size()])
	_zerar()
	# o norte e o oeste: as torres de vento, o observatório e o navio encalhado
	var torre0 := MarcosOeste.TORRES[0]
	var topo_torre: float = bate.call(torre0.x, torre0.y)
	var cupula: float = bate.call(MarcosOeste.OBSERVATORIO.x + 7.0, MarcosOeste.OBSERVATORIO.y + 5.0)
	var chao_o := v.altura(MarcosOeste.OBSERVATORIO.x, MarcosOeste.OBSERVATORIO.y)
	var no_conves: float = bate.call(MarcosOeste.conves.x, MarcosOeste.conves.z)
	var nomes_o := 0
	for l: Dictionary in m.locais.lista:
		if l["nome"] in ["As Torres do Vento", "O Observatório", "O Casco Encalhado"]:
			nomes_o += 1
	_ok(nomes_o == 3 and MarcosOeste.torres_topo.size() == 5 and MarcosOeste.girando == 2 and topo_torre > v.altura(torre0.x, torre0.y) + 40.0
			and cupula > chao_o + 9.0 and no_conves > 2.5 and no_conves < 9.0 and v.agua(MarcosOeste.CASCO.x - 20.0, MarcosOeste.CASCO.y + 30.0) == Vale.MAR,
		"norte e oeste: %d nomes; %d torres de vento (%d girando), a primeira com %.0f m; cúpula do observatório a %.0f m do chão; convés do navio a %.1f m sobre o mar" % [
			nomes_o, MarcosOeste.torres_topo.size(), MarcosOeste.girando, topo_torre - v.altura(torre0.x, torre0.y), cupula - chao_o, no_conves])
	# os robôs parados têm a colisão da própria malha: os gigantes, os velhos da Fundição e o Faísca caído
	var fc := m.find_child("FaiscaCaido", true, false) as Node3D
	var em_cima_f: float = bate.call(fc.global_position.x, fc.global_position.z) if fc else -INF
	var chao_fc := v.altura(fc.global_position.x, fc.global_position.z) if fc else 0.0
	# a colisão dos gigantes continua em cima do corpo desenhado: a malha de agora contra a da montagem
	# (o ajuste que ergue mecha caído chegou a levantar os deitados até 4 m depois da colisão pronta)
	var desvio_g := 0.0
	for gi in MarcosLeste.gigantes.size():
		var gg := MarcosLeste.gigantes[gi] as Node3D
		var agora_g := MalhaCorpo.faces(gg, null)
		var antes_g: PackedVector3Array = MarcosLeste.malhas[gi]
		if agora_g.size() != antes_g.size():
			desvio_g = INF
			continue
		for vi in range(0, agora_g.size(), 11):
			desvio_g = maxf(desvio_g, agora_g[vi].distance_to(antes_g[vi]))
	_ok(desvio_g < 0.02, "gigantes: o corpo desenhado e a colisão coincidem (maior diferença %.3f m nos quatro)" % desvio_g)
	_ok(MarcosLeste.triangulos > 8000 and Fundicao.caidos_pecas >= 60 and BaseVale.faisca_pecas >= 8 and em_cima_f > chao_fc + 0.25 and em_cima_f < chao_fc + 2.5,
		"colisão pelo corpo: %d triângulos nos gigantes, %d peças com casco nos seis robôs velhos da Fundição, %d peças com casco no Faísca caído (o raio de cima acha o corpo dele a %.2f m do chão)" % [
			MarcosLeste.triangulos, Fundicao.caidos_pecas, BaseVale.faisca_pecas, em_cima_f - chao_fc])
	# as peças nos três círculos, e os dois níveis de radiador
	var pm: PecasMundo = m.pecas
	var base2 := Vector2(Melhorias.base.x, Melhorias.base.z)
	var dist := {}
	for nome: String in Melhorias.NOMES:
		var pp: Vector3 = pm.onde[nome]
		dist[nome] = Vector2(pp.x, pp.z).distance_to(base2)
	var perto_ok: bool = dist["antena"] < 90.0 and dist["farol"] < 800.0 and dist["celulas"] < 760.0
	var longe_ok: bool = dist["radiador2"] > 1700.0 and dist["bocais"] > 550.0 and dist["radiador"] < dist["radiador2"]
	var altos: bool = pm.onde["radiador2"].y > v.altura(MarcosLeste.FAROL.x, MarcosLeste.FAROL.y) + 50.0 \
		and pm.onde["bocais"].y > v.altura(pm.onde["bocais"].x, pm.onde["bocais"].z) + 25.0 \
		and pm.onde["barbatanas"].y > 0.8 and pm.onde["barbatanas"].y < 3.0 and v.agua(pm.onde["barbatanas"].x, pm.onde["barbatanas"].z) == Vale.MAR
	_ok(Melhorias.NOMES.size() == 10 and perto_ok and longe_ok and altos,
		"peças: %d; antena a %.0f m da base, luz a %.0f, células a %.0f; radiador a %.0f, bocais a %.0f (a %.0f m do chão), duplo a %.0f (a %.0f m do chão); barbatanas na ponta do cais (%.1f m sobre a água)" % [
			Melhorias.NOMES.size(), dist["antena"], dist["farol"], dist["celulas"], dist["radiador"], dist["bocais"],
			pm.onde["bocais"].y - v.altura(pm.onde["bocais"].x, pm.onde["bocais"].z), dist["radiador2"],
			pm.onde["radiador2"].y - v.altura(MarcosLeste.FAROL.x, MarcosLeste.FAROL.y), pm.onde["barbatanas"].y])
	var tudo_antes := Melhorias.tudo
	var inst_antes := Melhorias.instaladas.duplicate()
	Melhorias.tudo = false
	Melhorias.instaladas = []
	var t0 := 100.0 / Melhorias.calor_voo()
	Melhorias.instaladas = ["radiador"]
	var t1 := 100.0 / Melhorias.calor_voo()
	Melhorias.instaladas = ["radiador2"]
	var t2 := 100.0 / Melhorias.calor_voo()
	Melhorias.instaladas = ["radiador", "radiador2"]
	var t3 := 100.0 / Melhorias.calor_voo()
	Melhorias.tudo = tudo_antes
	Melhorias.instaladas = inst_antes
	_ok(t0 < 65.0 and t1 > 90.0 and t1 < 110.0 and t2 > 170.0 and is_equal_approx(t2, t3),
		"radiadores: básico voa %.0f s, com o de aletas %.0f s, com o duplo %.0f s (os dois juntos, %.0f s)" % [t0, t1, t2, t3])
	# as ideias de 2026-11-18: tiro sem calor, rastro no rasante, sair da água com o L3, vida na água e memórias
	_soltar_tudo()
	_zerar()
	a.recomecar()
	await _esperar(0.6)
	a.calor = 0.0
	var disp0: int = m.tiro.disparos
	for k_t in 6:
		await _apertar("atirar")
		await _esperar(0.25)
	_ok(m.tiro.disparos > disp0 and a.calor < 0.5, "atirar não esquenta: %d tiros e o calor em %.1f%%" % [m.tiro.disparos - disp0, a.calor])
	# voo rasante sobre o campo do sul: o rastro liga
	var ras0: float = m.mato.rasante_seg
	a.teleportar(Vector3(-100.0, v.altura(-100.0, 520.0) + 2.5, 520.0), Armadura.Estado.VOO, Vector3(16, 0, 0))
	cam.yaw = -PI * 0.5
	cam.pitch = 0.0
	await _esperar(1.2)
	var rastro: float = m.mato.rasante_seg - ras0
	_ok(rastro > 0.3, "voo rasante: o sopro levanta poeira e capim debaixo do robô (%.1f s de rastro em 1,2 s)" % rastro)
	# a água no jeito do voo: mergulhar zera o calor; entrar devagar nada devagar e entrar acelerado segue
	# acelerado; acelerado e apontando para cima sai voando; segurar o X na tona decola de pé
	var mergulho := MarcosMar.CAIS + Vector2(cos(MarcosMar.CAIS_RUMO), sin(MarcosMar.CAIS_RUMO)) * 70.0 + Vector2(0, 40)
	a.calor = 70.0
	var frios0: int = a.mergulhos_frios
	a.teleportar(Vector3(mergulho.x, -4.0, mergulho.y), Armadura.Estado.AR, Vector3(0, -2.0, 0))
	cam.pitch = 0.0
	await _esperar(0.5)
	var lento: bool = a.estado == Armadura.Estado.NADO and not a.nado_rapido
	var zerou: bool = a.calor < 1.0 and a.mergulhos_frios == frios0 + 1 and a.resfriado > 0.0
	# entrando acelerado, de cabeça
	a.teleportar(Vector3(mergulho.x, 6.0, mergulho.y), Armadura.Estado.VOO, Vector3(0, -22.0, 4.0))
	cam.pitch = -1.1
	Input.action_press("frente")
	await _esperar(0.7)
	var rapido: bool = a.estado == Armadura.Estado.NADO and a.nado_rapido
	# apontando só um pouco para baixo do horizonte, fica na água; a 10 graus ou mais para cima, sai voando,
	# mesmo no nado normal
	a.teleportar(Vector3(mergulho.x, -3.0, mergulho.y), Armadura.Estado.AR, Vector3(0, -1.0, 0))
	cam.pitch = 0.0
	await _esperar(0.6)
	Input.action_press("frente")
	await _esperar(2.0)
	var reto_fica: bool = a.estado == Armadura.Estado.NADO and not a.nado_rapido
	cam.pitch = 0.3
	var saidas0: int = a.saidas_da_agua
	var saiu_rumo := false
	for i_s in 60 * 5:
		await get_tree().physics_frame
		if a.estado == Armadura.Estado.VOO and a.global_position.y > 0.5:
			saiu_rumo = true
			break
	Input.action_release("frente")
	saiu_rumo = saiu_rumo and a.saidas_da_agua == saidas0 + 1
	# parado na superfície não boia de pé nem sai; segurando o X, decola
	cam.pitch = 0.0
	a.teleportar(Vector3(mergulho.x, -0.9, mergulho.y), Armadura.Estado.AR, Vector3.ZERO)
	await _esperar(1.2)
	var parado_fica: bool = a.estado == Armadura.Estado.NADO and not a.boiando and a.global_position.y < -a.altura_corpo() * 0.7
	Input.action_press("pular")
	await _esperar(0.9)
	var decolou: bool = a.estado == Armadura.Estado.DECOLAGEM or a.estado == Armadura.Estado.VOO
	await _esperar(1.2)
	Input.action_release("pular")
	_ok(lento and zerou and rapido and reto_fica and saiu_rumo and parado_fica and decolou and a.global_position.y > 3.0,
		"água: entrou devagar e nadou devagar (%s), o mergulho zerou o calor (%s); entrou acelerado e seguiu acelerado (%s); nadando reto fica na água (%s); a 17 graus para cima, no nado normal, saiu voando (%s); parado não boia nem sai (%s); segurando o X decola (%s)" % [
			lento, zerou, rapido, reto_fica, saiu_rumo, parado_fica, decolou])
	# atravessar a cachoeira zera o calor
	var cort: Array = v.cortinas[0]
	var meio_q: Vector3 = ((cort[0] as Vector3) + (cort[1] as Vector3)) * 0.5
	a.teleportar(meio_q + Vector3(0, 0, 14.0), Armadura.Estado.PAIRAR)
	await _esperar(0.2)
	a.calor = 80.0
	var cach0: int = a.cachoeiras
	a.teleportar(meio_q, Armadura.Estado.PAIRAR)
	await _esperar(0.3)
	# as da ilha (os dois degraus da cachoeira do poço e a represa, doc §164) e as dos rios de degelo da terra nova
	var n_tn: int = v.terra_nova.quedas.size() if v.terra_nova else 0
	_ok(v.cortinas.size() == 3 + n_tn and n_tn > 0 and a.cachoeiras == cach0 + 1 and a.calor < 5.0,
		"cachoeira: %d quedas no vale (%d na terra nova); atravessar uma zera o calor (de 80%% para %.0f%%)" % [v.cortinas.size(), n_tn, a.calor])
	# a vida na água: fundo plantado, e um cardume nasce quando o robô chega perto e some quando ele vai embora
	var va: VidaAgua = m.vida_agua
	var lugar_c: Dictionary = va.lugares[0]
	var pc2: Vector3 = lugar_c["pos"]
	a.teleportar(Vector3(pc2.x + 20.0, 30.0, pc2.z), Armadura.Estado.PAIRAR)
	Input.action_press("mirar")
	await _esperar(1.5)
	var nasceu: bool = lugar_c["no"] != null and (lugar_c["peixes"] as Array).size() == int(lugar_c["quantos"])
	var especies_v := {}
	var doces_v := 0
	var grandes_v := 0
	for lv: Dictionary in va.lugares:
		especies_v[lv["especie"]] = true
		if float(lv["nivel"]) > 1.0:
			doces_v += 1
		elif float(lv["raio"]) > 10.0:
			grandes_v += 1
	a.teleportar(Vector3(0, 300.0, 0), Armadura.Estado.PAIRAR)
	await _esperar(1.5)
	Input.action_release("mirar")
	_ok(va.plantas > 5000 and va.lugares.size() >= 80 and especies_v.size() >= 20 and doces_v >= 3 and grandes_v >= 5 and nasceu and lugar_c["no"] == null,
		"vida na água: %d plantas e pedras no fundo; %d cardumes de %d espécies (%d de água doce, %d de peixes grandes); o cardume nasce de perto (%s) e some de longe (%s)" % [
			va.plantas, va.lugares.size(), especies_v.size(), doces_v, grandes_v, nasceu, lugar_c["no"] == null])
	# as memórias: dez cristais, nenhum no lugar de uma peça; tocar abre o texto e para o jogo; fechar devolve
	var me: Memorias = m.memorias
	var longe_das_pecas := true
	for chave_m: String in me.onde:
		for nome_p: String in pm.onde:
			if (me.onde[chave_m] as Vector3).distance_to(pm.onde[nome_p]) < 6.0:
				longe_das_pecas = false
	var pt_m: Vector3 = me.onde["torres"]
	a.teleportar(pt_m + Vector3(0, 0.3, 0), Armadura.Estado.CHAO)
	for q_m in 40:
		await get_tree().process_frame
	var abriu_m: bool = me.aberta == "torres" and get_tree().paused and me._camada.visible
	me.fechar()
	await _esperar(0.3)
	_ok(me.onde.size() == 12 and Memorias.ORDEM.size() == 12 and me.onde.has("fundicao") and longe_das_pecas and abriu_m and me.aberta == "" and not get_tree().paused and me.lidas.has("torres"),
		"memórias: %d cristais e %d textos, nenhum em cima de uma peça (%s); tocar abre o texto e para o jogo (%s); fechar devolve o controle" % [me.onde.size(), Memorias.TEXTOS.size(), longe_das_pecas, abriu_m])
	_zerar()


## Telas uma sobre a outra (relatório de QA de 2026-11-19): voltar à base no meio de uma pane clareia a tela;
## a pausa não abre sobre uma memória nem dentro da oficina; a oficina não abre com o robô preso pelo drone;
## apagar o progresso não é regravado; e há fundo de colisão fora do mapa.
func _ponto_34() -> void:
	_soltar_tudo()
	_zerar()
	a.recomecar()
	await _esperar(0.5)
	# pane + Voltar à base
	var pane: Pane = null
	for n in m.get_children():
		if n is Pane:
			pane = n
	a.graca_pane = 0.0
	for i in Ajustes.PANE_GOLPES:
		a.levar_golpe(Vector3(1, 0, 0), 4.0)
	var entrou: bool = a.em_pane
	await _esperar(Ajustes.PANE_ESCURECE + 0.6)
	# a pausa do jogo não tem mais "Voltar à base" (§125): desligado, o robô segue em pane com a pausa aberta
	m.pausa._abrir()
	await _esperar(0.1)
	var voltar_travado: bool = m.pausa.get("_botao_voltar") == null
	await _esperar(0.1)
	var segue_em_pane: bool = a.em_pane and m.pausa.visible
	m.pausa._continuar()
	await _esperar(0.3)
	# sair da pane por outro caminho (queda para fora do mundo) clareia a tela
	a.recomecar()
	await _esperar(2.4)
	var preto: ColorRect = pane.get("_preto")
	var clareou: bool = preto.color.a < 0.05 and not a.em_pane and not get_tree().paused
	# o controle desconecta: a pausa abre avisando
	var avisos0: int = m.pausa.avisos_controle
	Input.joy_connection_changed.emit(0, false)
	await _esperar(0.1)
	var avisou: bool = m.pausa.visible and get_tree().paused and m.pausa.avisos_controle == avisos0 + 1
	m.pausa._continuar()
	await _esperar(0.3)
	# com máquina ligada por perto, o drone não vem instalar
	var pm: PecasMundo = null
	for n in m.get_children():
		if n is PecasMundo:
			pm = n
	var luta_na_base: bool = pm.call("_luta_perto")
	var luta_ao_lado := false
	for n in get_tree().get_nodes_in_group("maquinas"):
		if not bool(n.get("desligada")):
			var onde_m: Vector3 = (n as Node3D).global_position
			a.global_position = onde_m + Vector3(6, 2, 0)
			luta_ao_lado = pm.call("_luta_perto")
			break
	a.recomecar()
	a.graca_pane = 0.0
	await _esperar(0.3)
	a.graca_pane = 0.0
	a.avaria = 0
	# memória aberta: a pausa não abre, e fechar a pausa (já fechada) não solta o jogo
	m.memorias.abrir("serra")
	await _esperar(0.3)
	var pode_com_memoria: bool = m.pausa.pode_abrir()
	m.pausa._continuar()
	await _esperar(0.3)
	var segue_parado: bool = get_tree().paused and m.memorias.aberta == "serra"
	m.memorias.fechar()
	await _esperar(0.2)
	var pode_depois: bool = m.pausa.pode_abrir()
	# oficina: não entra com o robô preso (o drone instalando), e com ela em uso a pausa não abre
	var entradas0: int = m.oficina.entradas
	a.travado = true
	m.oficina.entrar()
	var entrou_preso: bool = m.oficina.entradas != entradas0
	a.travado = false
	m.oficina.entrar()
	var pode_na_oficina: bool = m.pausa.pode_abrir()
	await _esperar(0.2)
	m.oficina.call("_fechar")
	m.oficina.get("_tela").visible = false
	# apagar o progresso: o que se grava depois não volta ao arquivo
	var dados0: Dictionary = Guardado.dados.duplicate(true)
	Guardado.recomecar_progresso()
	Guardado.por_progresso("pecas", ["antena"], false)
	var ficou_apagado: bool = (Guardado.progresso("pecas") as Array).is_empty()
	Guardado.apagado = false
	Guardado.dados = dados0
	# fora do mapa (além de F_META) há fundo para o robô que mergulha (desde 2026-11-22 o mar de fora fica a
	# TerraNova.FUNDO, 40 m; antes era a 14 m)
	var espaco := a.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(Vale.F_META + 60.0, 5.0, 40.0), Vector3(Vale.F_META + 60.0, TerraNova.FUNDO - 8.0, 40.0), 1)
	var fundo := espaco.intersect_ray(q)
	var fundo_y: float = fundo["position"].y if not fundo.is_empty() else -INF
	_ok(voltar_travado and segue_em_pane and avisou and not luta_na_base and luta_ao_lado and entrou and clareou and not pode_com_memoria and segue_parado and pode_depois and not entrou_preso and not pode_na_oficina and ficou_apagado and fundo_y > TerraNova.FUNDO - 8.0,
		"telas: a pausa não tem Voltar à base e, em pane, o robô segue desligado (%s, %s); controle desconectado abre a pausa (%s); drone espera com máquina perto (%s) e vem sem ela (%s); sair da pane clareia (%s, preto %.2f); pausa não abre sobre a memória (%s) nem a solta (%s), e abre depois (%s); oficina não entra com o robô preso (%s) e segura a pausa (%s); progresso apagado não é regravado (%s); fundo fora do mapa a %.1f m"
			% [voltar_travado, segue_em_pane, avisou, luta_ao_lado, not luta_na_base, clareou, preto.color.a, not pode_com_memoria, segue_parado, pode_depois, not entrou_preso, not pode_na_oficina, ficou_apagado, fundo_y])
	a.recomecar()
	await _esperar(0.3)


## As dicas do drone: aparecem uma de cada vez, com espaço entre elas, cada uma só uma vez, e a imagem do
## botão acompanha o aparelho em uso.
func _ponto_35() -> void:
	_soltar_tudo()
	_zerar()
	a.recomecar()
	await _esperar(0.3)
	var d: Dicas = null
	for n in m.get_children():
		if n is Dicas:
			d = n
	d.vistas = []
	d.set("_fila", [] as Array[String])
	d.set("_pausa", 0.0)
	var antes: int = d.mostradas
	await _esperar(1.2)
	var primeira: String = m.hud.conselho
	# perto do cilindro a dica da oficina entra na fila, mas espera a vez
	a.teleportar(BaseVale.boca_cilindro + Vector3(6, 1.0, 0), Armadura.Estado.AR)
	await _esperar(1.5)
	var esperou: bool = d.mostradas == antes + 1 and (d.get("_fila") as Array).has("oficina")
	d.set("_pausa", 0.0)
	await _esperar(0.8)
	var segunda: String = m.hud.conselho
	# a mesma dica não volta
	d.pedir("oficina")
	var nao_volta: bool = not (d.get("_fila") as Array).has("oficina")
	# a imagem do botão troca com o aparelho
	var pedacos_c: Array = Botoes.pedacos("{agir}", 1)
	var pedacos_t: Array = Botoes.pedacos("{agir}", 0)
	var imagens: bool = pedacos_c.size() == 1 and pedacos_c[0] is Texture2D and pedacos_t[0] is Texture2D and pedacos_c[0] != pedacos_t[0]
	# pulo guardado: apertar um instante antes de tocar o chão pula ao pousar, sem gastar o pulo duplo
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.6)
	var chao_y: float = a.global_position.y
	var guardados0: int = a.pulos_guardados
	a.teleportar(a.global_position + Vector3(0, 1.6, 0), Armadura.Estado.AR)
	var apertou := false
	var subiu := 0.0
	for i in 120:
		await get_tree().physics_frame
		if not apertou and a.velocity.y < 0.0 and a.altura_do_chao() < 0.5:
			Input.action_press("pular")
			apertou = true
		elif apertou:
			Input.action_release("pular")
			subiu = maxf(subiu, a.global_position.y - chao_y)
	Input.action_release("pular")
	var pulo_guardado: bool = apertou and a.pulos_guardados == guardados0 + 1 and subiu > 0.5
	_ok(pulo_guardado, "pulo guardado: apertado a %.1f m do chão na queda, o robô pula ao pousar (subiu %.2f m, %d guardado)" % [0.5, subiu, a.pulos_guardados - guardados0])
	await _esperar(1.0)
	_ok(primeira == Dicas.TEXTOS["chegada"] and esperou and segunda == Dicas.TEXTOS["oficina"] and nao_volta and imagens,
		"dicas do drone: a primeira é a da chegada (%s); a da oficina espera a vez (%s) e aparece depois (%s); não volta (%s); a imagem do botão muda entre controle e teclado (%s)"
			% [primeira == Dicas.TEXTOS["chegada"], esperou, segunda == Dicas.TEXTOS["oficina"], nao_volta, imagens])
	m.hud.conselho = ""
	a.recomecar()
	await _esperar(0.3)


## O que saiu dos relatórios em 2026-11-19: a engrenagem da Fundição só depois da visita, as máquinas longe do
## começo e das recompensas, o caderno da pausa e o final do Farol.
func _ponto_36() -> void:
	_soltar_tudo()
	_zerar()
	a.recomecar()
	await _esperar(0.3)
	var v: Vale = m.ilha
	# a Fundição na bússola só depois de visitada
	var item_f: Dictionary = {}
	for it in m.locais.lista:
		if it["nome"] == "A Fundição":
			item_f = it
	var visto0: bool = item_f.get("visto", false)
	item_f["visto"] = false
	var antes_f: bool = m.hud.call("_fundicao_vista")
	item_f["visto"] = true
	var depois_f: bool = m.hud.call("_fundicao_vista")
	item_f["visto"] = visto0
	# as máquinas: nenhuma a menos de 150 m da base, nem a menos de 100 m da peça das molas, nem a menos de
	# 100 m da memória dos Arcos; e a dupla está no Pátio das Máquinas
	var base := a.global_position
	var perto_base := 0
	var perto_molas := 0
	var perto_arcos := 0
	var no_patio := 0
	for n in get_tree().get_nodes_in_group("maquinas"):
		var p: Vector3 = (n as Node3D).global_position
		if n.get("casa") != null:
			p = n.get("casa")
		if Vector2(p.x - base.x, p.z - base.z).length() < 150.0:
			perto_base += 1
		if m.pecas.onde.has("molas") and p.distance_to(m.pecas.onde["molas"]) < 100.0:
			perto_molas += 1
		if m.memorias.onde.has("arcos") and p.distance_to(m.memorias.onde["arcos"]) < 100.0:
			perto_arcos += 1
		if Vector2(p.x - Ruinas.PATIO.x, p.z - Ruinas.PATIO.y).length() < 60.0:
			no_patio += 1
	# o caderno: só o que já foi visto
	var lidas0: Array = m.memorias.lidas.duplicate()
	m.memorias.lidas = ["serra", "arcos"]
	m.pausa._abrir()
	await _esperar(0.1)
	m.pausa._abrir_caderno()
	await _esperar(0.1)
	var botoes_mem: int = m.pausa.get("_caderno_memorias").get_child_count()
	var contas: String = (m.pausa.get("_caderno_contas") as Label).text
	m.pausa._fechar_caderno()
	m.pausa._continuar()
	await _esperar(0.3)
	# o caderno pelo botão próprio (touchpad / M) e a telinha de Sim e Não do sair (2026-11-20)
	var pc: Pausa = m.pausa
	var cad := InputEventAction.new()
	cad.action = "caderno"
	cad.pressed = true
	var cad0: int = pc.cadernos
	pc._unhandled_input(cad)
	await _esperar(0.1)
	var abriu_cad: bool = pc.visible and (pc.get("_pagina_caderno") as Control).visible and pc.get("_so_caderno") \
			and get_tree().paused and pc.cadernos == cad0 + 1 and (pc.get("_titulo") as Label).text == "Caderno"
	pc._unhandled_input(cad)
	await _esperar(0.3)
	var fechou_cad: bool = not pc.visible and not get_tree().paused
	pc._abrir()
	await _esperar(0.1)
	(pc.get("_botao_sair") as Button).grab_focus()
	pc._sair()
	await _esperar(0.1)
	var conf: Control = pc.get("_confirma")
	var pediu: bool = conf.visible and pc.get_viewport().gui_get_focus_owner() == pc.get("_confirma_nao")
	var desiste := InputEventAction.new()
	desiste.action = "ui_cancel"
	desiste.pressed = true
	pc._unhandled_input(desiste)
	await _esperar(0.1)
	var ficou: bool = not conf.visible and pc.visible and pc.get_viewport().gui_get_focus_owner() == pc.get("_botao_sair")
	pc._continuar()
	await _esperar(0.3)
	_ok(abriu_cad and fechou_cad and pediu and ficou and not get_tree().paused,
		"o caderno abre e fecha pelo próprio botão; sair pergunta Sim e Não, começa no Não e o círculo desiste (caderno abriu %s, fechou %s; telinha com foco no Não %s, desistiu e ficou na pausa %s)"
		% [abriu_cad, fechou_cad, pediu, ficou])
	# o farol: sem as dez memórias não há convite; com elas, a bússola aponta, o convite aparece e ele acende
	var farol: FarolFinal = m.farol
	a.teleportar(MarcosLeste.farol_topo + Vector3(0, 2.0, 0), Armadura.Estado.AR)
	await _esperar(0.6)
	var sem_convite: bool = not farol.pronto() and not m.hud.dica.begins_with("{agir}  acender")
	m.memorias.lidas = Memorias.ORDEM.duplicate()
	await _esperar(0.3)
	var convite: bool = m.hud.dica.begins_with("{agir}  acender") and m.hud.destino_final.is_finite()
	farol.acender()
	await _esperar(0.2)
	var pagina: bool = farol.aceso and get_tree().paused and not m.pausa.pode_abrir()
	for k in 2:
		await _esperar(1.4)
		Input.action_press("pular")
		await _esperar(0.1)
		Input.action_release("pular")
	await _esperar(0.3)
	var fechou: bool = not get_tree().paused and (farol.get("_gira") as Node3D).visible and not m.hud.destino_final.is_finite()
	_ok(not antes_f and depois_f and perto_base == 0 and perto_molas == 0 and perto_arcos == 0 and no_patio == 2 and botoes_mem == 2 and contas.contains("Memórias: 2 de %d" % Memorias.ORDEM.size())
			and sem_convite and convite and pagina and fechou,
		"relatórios: a Fundição só entra na bússola depois da visita (%s, %s); máquinas a menos de 150 m da base %d, perto da peça das molas %d, perto da memória dos Arcos %d, no Pátio %d; caderno com %d memórias (%s); farol sem convite antes (%s), com convite e rumo depois (%s), acende e para o jogo (%s), fecha e fica girando (%s)"
			% [not antes_f, depois_f, perto_base, perto_molas, perto_arcos, no_patio, botoes_mem, contas, sem_convite, convite, pagina, fechou])
	# o último chão firme é anotado no chão e não no ar; e as copas ficam fora do raio da câmera
	a.recomecar()
	await _esperar(0.8)
	m.call("_anotar_firme")
	var firme_chao: Vector3 = m.get("_ultimo_firme")
	a.teleportar(a.global_position + Vector3(30, 40, 0), Armadura.Estado.AR)
	await _esperar(0.1)
	m.call("_anotar_firme")
	var firme_ar: Vector3 = m.get("_ultimo_firme")
	a.teleportar(Vector3(140, v.altura(140, -600) + 0.5, -600), Armadura.Estado.CHAO)
	await _esperar(0.5)
	_ok(firme_chao.is_finite() and firme_ar == firme_chao and v.rids_copas.size() > 0 and v.rids_copas.size() == (v.get("_celulas_colisao") as Dictionary).size(),
		"retomar: o chão firme é anotado no chão (%s) e não muda no ar (%s); na mata, %d corpos de copa ficam fora do raio da câmera" % [firme_chao.is_finite(), firme_ar == firme_chao, v.rids_copas.size()])
	# desfaz
	farol.aceso = false
	(farol.get("_gira") as Node3D).visible = false
	m.memorias.lidas = lidas0
	m.hud.dica = ""
	a.recomecar()
	await _esperar(0.3)


## O robô redesenhado e a baia: o modelo do jogo tem todas as juntas que as poses usam, as chamas dos pés e
## dos estabilizadores, e os três cilindros da base estão lá, vazios e sólidos.
func _ponto_37() -> void:
	var vis: ArmaduraVisual = a.visual
	var faltam := 0
	for k in vis.j:
		if vis.j[k] == null:
			faltam += 1
	var novo: bool = ArmaduraVisual.corpo_novo()
	var cil: CilindrosBase = m.get_node_or_null("CilindrosBase")
	var tres: bool = cil != null and cil.cilindros.size() == 3
	var vazios := true
	var solidos := true
	if tres:
		for c in cil.cilindros:
			vazios = vazios and c.find_children("*", "Skeleton3D", true, false).is_empty() and c.get_child_count() <= 7
			solidos = solidos and not c.find_children("*", "StaticBody3D", true, false).is_empty()
	# as luvas: torcidas 90 graus em descanso, retas para mirar
	_soltar_tudo()
	a.recomecar()
	await _esperar(1.0)
	var luva := vis.modelo.find_child("luvaD", true, false) as Node3D
	var luva_e := vis.modelo.find_child("luvaE", true, false) as Node3D
	var descanso_d: float = rad_to_deg(luva.rotation.y) if luva else 999.0
	var descanso_e: float = rad_to_deg(luva_e.rotation.y) if luva_e else 999.0
	Input.action_press("mirar")
	await _esperar(0.8)
	var mira_d: float = rad_to_deg(luva.rotation.y) if luva else 999.0
	var mira_e: float = rad_to_deg(luva_e.rotation.y) if luva_e else 999.0
	var olhar_mira: String = vis.olhar
	var dedos := vis.modelo.find_child("dedosD", true, false) as Node3D
	var punho_fechado: bool = dedos != null and rad_to_deg(dedos.rotation.x) > 90.0
	Input.action_release("mirar")
	await _esperar(0.8)
	var volta_d: float = rad_to_deg(luva.rotation.y) if luva else 999.0
	var mao_aberta: bool = dedos != null and absf(rad_to_deg(dedos.rotation.x)) < 5.0
	var boca_ok: bool = vis.boca_da_arma(false) != null and vis.boca_da_arma(true) != null
	_ok(olhar_mira == "foco" and vis.olhar == "normal" and punho_fechado and mao_aberta and boca_ok,
		"mão e olhos: mirando, o olhar é '%s' e o punho fecha (%s); soltando, o olhar volta a '%s' e a mão abre (%s); os dois canos de tiro existem (%s)" % [olhar_mira, punho_fechado, vis.olhar, mao_aberta, boca_ok])
	_ok(absf(descanso_d + 90.0) < 2.0 and absf(descanso_e - 90.0) < 2.0 and absf(mira_d) < 2.0 and absf(mira_e - 90.0) < 2.0 and absf(volta_d + 90.0) < 2.0,
		"luvas: em descanso torcidas %.0f e %.0f graus; mirando, a direita fica reta (%.0f) e a esquerda segue torcida (%.0f); soltando a mira, volta (%.0f)" % [descanso_d, descanso_e, mira_d, mira_e, volta_d])
	# a tela de abertura é a pausa com outro rosto: para o jogo, esconde o que é de dentro da partida e, ao
	# continuar, a pausa volta ao normal
	var pz: Pausa = m.pausa
	pz.abrir_abertura()
	await _esperar(0.2)
	var ab_ok: bool = pz.visible and pz.abertura and get_tree().paused and pz.get("_titulo").text == "Fagulha" and pz.get("_botao_voltar") == null and (pz.get("_primeiro") as Button).text == "Começar"
	pz.call("_continuar")
	await _esperar(0.4)
	pz.call("_abrir")
	await _esperar(0.1)
	# na pausa da ilha o Novo jogo fica no fim, em vermelho (é o único jeito de apagar o progresso)
	var novo_b := pz.get("_botao_novo") as BotaoTablet
	var volta_ok: bool = not pz.abertura and pz.get("_titulo").text == "Pausa" and novo_b.visible and novo_b.perigo and novo_b.position.y > (pz.get("_botao_sair") as Control).position.y
	pz.call("_continuar")
	await _esperar(0.4)
	_ok(ab_ok and volta_ok and not get_tree().paused, "tela de abertura: abre com o nome do jogo e 'Começar' sem partida guardada (%s); depois a pausa volta ao normal (%s)" % [ab_ok, volta_ok])
	_ok(novo and faltam == 0 and vis.chamas.size() == 4 and tres and vazios and solidos,
		"robô redesenhado: é o modelo do jogo (%s), juntas que faltam %d, chamas %d; baia com três cilindros (%s), vazios (%s) e sólidos (%s)" % [novo, faltam, vis.chamas.size(), tres, vazios, solidos])


## O robô anterior e o apreciar a vista: sentado no Observatório até ser acordado; a lembrança dele não conta
## entre as dez; depois mora na base (§144): o jeito dele abre na aba Corpo, ninguém troca de robô, ele acena
## quando o robô chega e de noite sobe no telhado (de dia desce). E a seta para a esquerda, parado, tira a
## câmera de trás do robô e limpa a tela, até o jogador andar.
func _ponto_38() -> void:
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.5)
	var r: RoboAntigo = m.robo_antigo
	var la: bool = r != null and not r.achado and r.estatua != null and r.amigos[0] == null and not bool(Corpo.resgatados.get("antigo", false))
	var perto_obs: bool = la and Vector2(r.estatua.global_position.x, r.estatua.global_position.z).distance_to(MarcosOeste.OBSERVATORIO) < 60.0
	var lidas0: int = m.memorias.lidas.size()
	a.teleportar(r.estatua.global_position + Vector3(1.3, 0.4, 0.9), Armadura.Estado.CHAO)
	await _esperar(0.6)
	var convite: bool = m.hud.dica == "{agir}  acordar o robô"
	r.achar()
	await _esperar(0.2)
	var lembranca: bool = m.memorias.aberta == "robo_antigo" and get_tree().paused and m.memorias.lidas.size() == lidas0
	m.memorias.fechar()
	await _esperar(0.3)
	var amigo: AmigoRobo = r.amigos[0]
	var na_base: bool = r.achado and r.estatua == null and amigo != null and Corpo.resgatados.get("antigo", false) \
		and amigo.global_position.distance_to(BaseVale.t_base.origin) < 25.0
	# perto dos cilindros não há mais troca, e o robô segue o mesmo
	var cil: Node3D = null
	for n in m.find_children("*", "", true, false):
		if n is CilindrosBase:
			cil = (n as CilindrosBase).cilindros[0]
			break
	a.teleportar(cil.global_position + cil.global_basis.z * 1.5 + Vector3(0, 0.3, 0), Armadura.Estado.CHAO)
	await _esperar(0.6)
	var sem_troca: bool = m.hud.dica != "{agir}  trocar de robô" and ArmaduraVisual.MODELO.ends_with("robo_v2.glb")
	# o aceno: vai longe e volta para perto dele
	var acenos0 := amigo.acenos
	var longe := amigo.global_position + Vector3(40, 0, 0)
	a.teleportar(Vector3(longe.x, m.ilha.altura(longe.x, longe.z) + 0.4, longe.z), Armadura.Estado.CHAO)
	await _esperar(0.3)
	var perto := amigo.global_position + Vector3(4, 0, 3)
	a.teleportar(Vector3(perto.x, m.ilha.altura(perto.x, perto.z) + 0.4, perto.z), Armadura.Estado.CHAO)
	await _esperar(0.5)
	var acenou: bool = amigo.acenos == acenos0 + 1
	# de noite ele sobe no telhado; de dia desce
	var hora0: float = m.ciclo.hora
	var parado0: bool = m.ciclo.parado
	m.ciclo.parado = true
	m.ciclo.hora = 22.0
	amigo._pos = (amigo.lugares["telhado_chao"] as Array)[0]
	amigo._parar("campo")
	amigo._t = 0.0
	amigo._aceno = 0.0  # o aceno de cima ainda duraria 2 s, e acenando ele não anda
	await _esperar(3.0)
	var telhado: bool = amigo.estado == "telhado" and amigo.global_position.y > BaseVale.t_base.origin.y + 4.5
	m.ciclo.hora = 10.0
	await _esperar(2.5)
	var desceu: bool = amigo.estado != "telhado" and amigo.global_position.y < BaseVale.t_base.origin.y + 1.0
	m.ciclo.hora = hora0
	m.ciclo.parado = parado0
	m.hud.dica = ""
	_ok(la and perto_obs and convite and lembranca and na_base and sem_troca and acenou and telhado and desceu,
		"robô anterior: sentado no Observatório (%s, %s), convite (%s), a lembrança abre e não conta entre as dez (%s), vai morar na base e o jeito dele abre (%s), sem troca de robô (%s), acena (%s), de noite no telhado (%s) e de dia desce (%s)"
			% [la, perto_obs, convite, lembranca, na_base, sem_troca, acenou, telhado, desceu])
	# apreciar a vista
	a.recomecar()
	await _esperar(0.8)
	await _apertar("sentar")
	await _esperar(3.0)
	var vendo: bool = a.contemplando and m.camera.vista > 0.9 and m.hud.modulate.a < 0.05 and a.postura == 0
	Input.action_press("frente")
	await _esperar(1.2)
	Input.action_release("frente")
	var saiu: bool = not a.contemplando and m.camera.vista < 0.05 and m.hud.modulate.a > 0.9
	await _esperar(0.4)
	_ok(vendo and saiu, "apreciar a vista: parado, a seta para a esquerda leva a câmera para o lado e limpa a tela (%s); andar devolve tudo (%s)" % [vendo, saiu])


## Luzes de noite e ações por lugar: de noite os marcos acendem e de dia não; atravessar o Anel acende o aro,
## passar rente a uma torre parada a faz girar, o fundo do poço solta o cardume que anda com o robô, pousar
## no alto da Árvore-Mãe traz os pássaros, e apreciar a vista no cume ao pôr do sol acende os lugares visitados.
func _ponto_39() -> void:
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.3)
	var hora0: float = m.ciclo.hora
	var parado0: bool = m.ciclo.parado
	m.ciclo.parado = true
	m.ciclo.hora = 22.0
	await _esperar(0.5)
	var de_noite: int = m.luzes_noite.acesas
	var total_luzes: int = get_tree().get_nodes_in_group(LuzesNoite.GRUPO).size()
	m.ciclo.hora = 13.0
	await _esperar(0.5)
	var de_dia: int = m.luzes_noite.acesas
	_ok(total_luzes >= 10 and de_noite >= 5 and de_dia == 0, "luzes de noite: %d pontos nos marcos e nas memórias; à noite %d acesos (as das torres piscam), de dia %d" % [total_luzes, de_noite, de_dia])
	var ac: AcoesLugar = m.acoes
	var c0: int = ac.contagem
	var v: Vale = m.ilha as Vale
	# o Anel
	var eixo: Vector3 = ac.get("_anel_eixo")
	a.teleportar(Marcos.anel - eixo * 30.0, Armadura.Estado.VOO, eixo * 24.0)
	for i in 150:
		a.velocity = eixo * 24.0
		await get_tree().physics_frame
	var anel: bool = ac.feitas.has("anel") and (ac.get("_anel_luz") as MeshInstance3D).visible
	# uma torre parada
	var rot: Node3D = null
	for it: Array in MarcosOeste.rotores:
		if String(it[1]) != "gira":
			rot = it[0]
			break
	var b0: Basis = rot.global_basis
	a.teleportar(rot.global_position + rot.global_basis.z.normalized() * 4.0 + Vector3(-30, 6, 0), Armadura.Estado.VOO, Vector3(20, 0, 0))
	for i in 180:
		a.velocity = Vector3(20, 0, 0)
		await get_tree().physics_frame
	await _esperar(3.0)
	var torre: bool = (ac.feitas.get("torres", []) as Array).size() == 1 and not rot.global_basis.is_equal_approx(b0)
	# o fundo do poço
	a.teleportar(Vector3(Vale.POCO.x, Vale.POCO_NIVEL - 7.5, Vale.POCO.y), Armadura.Estado.NADO)
	await _esperar(0.5)
	a.teleportar(Vector3(Vale.POCO.x + 3.0, Vale.POCO_NIVEL - 0.6, Vale.POCO.y), Armadura.Estado.NADO)
	await _esperar(6.0)
	var perto := 0
	var cd: Peixes = ac.get("_cardume")
	if cd:
		for p in cd.posicoes():
			if Vector2(p.x - a.global_position.x, p.z - a.global_position.z).length() < 6.5:
				perto += 1
	var cardume: bool = ac.feitas.has("cardume") and perto >= 6
	# o alto da Árvore-Mãe
	a.teleportar(Marcos.copas_mae[0] + Vector3(0, 6, 0), Armadura.Estado.AR)  # em cima de uma das touceiras de folhas
	await _esperar(12.0)
	var na_copa := 0
	var bd: Passaros = ac.get("_bando")
	if bd:
		for p in bd.posicoes():
			if p.y > Marcos.arvore_mae.y + 15.0 and Vector2(p.x - a.global_position.x, p.z - a.global_position.z).length() < 10.0:
				na_copa += 1
	var arvore: bool = ac.feitas.has("arvore") and na_copa >= 5
	# o cume ao pôr do sol
	var cume: Vector3 = v.cume
	a.teleportar(Vector3(cume.x + 16.0, v.altura(cume.x + 16.0, cume.z + 9.0) + 0.5, cume.z + 9.0), Armadura.Estado.CHAO)
	m.ciclo.hora = 18.2
	await _esperar(1.5)
	await _apertar("sentar")
	await _esperar(2.5)
	var vistos := 0
	for it: Dictionary in m.locais.lista:
		if it["visto"]:
			vistos += 1
	var pontos: int = (ac.get("_vista_pontos") as Array).size()
	var cume_ok: bool = ac.feitas.has("cume") and pontos == vistos and pontos > 0
	Input.action_press("frente")
	await _esperar(2.5)
	Input.action_release("frente")
	var apagou: bool = (ac.get("_vista_pontos") as Array).is_empty()
	m.ciclo.hora = hora0
	m.ciclo.parado = parado0
	m.hud.dica = ""
	_ok(anel and torre and cardume and arvore and cume_ok and apagou and ac.contagem > c0 and ac.feitas.size() == 5,
		"ações por lugar: o Anel acende (%s), a torre parada gira (%s), o cardume acompanha (%s, %d peixes perto), os pássaros pousam na copa (%s, %d), o cume acende os %d lugares visitados (%s) e apaga ao sair (%s)"
			% [anel, torre, cardume, perto, arvore, na_copa, pontos, cume_ok, apagou])


## A pista do Anel, as cenas da vista e a música do passeio: a pista existe no eixo do Anel, com lajes faltando
## e postes que só acendem com o aro; uma cena pedida acontece depois de uns segundos de vista e não se repete
## na mesma vista; a música toca, respeita o descanso e não emenda uma na outra.
func _ponto_40() -> void:
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.3)
	var total_lajes := int((Pista.ANTES + Pista.DEPOIS) / Pista.LAJE) * 2
	var no_meio: int = Pista.em(Pista.meio.x + Pista.rumo.x * 30.0, Pista.meio.y + Pista.rumo.y * 30.0)
	var fora: int = Pista.em(Pista.meio.x - Pista.rumo.y * 40.0, Pista.meio.y + Pista.rumo.x * 40.0)
	var pista: bool = Pista.lajes.size() > total_lajes * 0.6 and Pista.lajes.size() < total_lajes and Pista.postes >= 5 and no_meio > 0 and fora == 0
	var cv: CenasVista = m.cenas_vista
	var vistas0: int = cv.vistas
	CenasVista.forcar = "folhas"
	await _apertar("sentar")
	await _esperar(CenasVista.DEMORA - 1.5)
	var ainda_nao: bool = cv.vistas == vistas0
	await _esperar(3.0)
	var veio: bool = cv.vistas == vistas0 + 1 and cv.ultima == "folhas"
	await _esperar(3.0)
	var uma_so: bool = cv.vistas == vistas0 + 1
	CenasVista.forcar = ""
	Input.action_press("frente")
	await _esperar(0.6)
	Input.action_release("frente")
	var mu: MusicaPasseio = m.musica
	mu.espera = 30.0
	var cedo: bool = mu.tocar("lugar")
	mu.espera = 0.0
	var toca: bool = mu.tocar("lugar")
	var emenda: bool = mu.tocar("voo")
	var descansa: bool = mu.espera > MusicaPasseio.DESCANSO
	(mu.get("_toca") as AudioStreamPlayer).stop()
	_ok(pista and ainda_nao and veio and uma_so and not cedo and toca and not emenda and descansa,
		"pista, cenas e música: a pista tem %d de %d lajes e %d postes (%s); a cena só vem depois de uns segundos (%s, %s) e uma só por vista (%s); a música respeita o descanso (%s), toca (%s), não emenda (%s) e descansa depois (%s)"
			% [Pista.lajes.size(), total_lajes, Pista.postes, pista, ainda_nao, veio, uma_so, not cedo, toca, not emenda, descansa])


## Os robozinhos do Sumidouro e o mergulhador da Represa: os pequenos só aparecem com a luz do peito e, achados,
## vão brincar na base; a correnteza da comporta barra o nado rápido sem as barbatanas e deixa passar com elas;
## o mergulhador achado ganha o cilindro dele e pode ser usado.
func _ponto_41() -> void:
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.3)
	var tudo0: bool = Melhorias.tudo
	Melhorias.tudo = true
	var mi: MiniRobos = m.minis
	var robos: Array = mi.get("_robos")
	var primeiro: Node3D = (robos[0] as Dictionary)["no"]
	a.luz_ligada = false
	a.teleportar(mi.no_escuro + Vector3(5.0, 0.4, 2.0), Armadura.Estado.CHAO)
	await _esperar(0.8)
	var no_escuro: bool = not primeiro.visible and not mi.achados
	a.luz_ligada = true
	await _esperar(0.5)
	var com_luz: bool = primeiro.visible and not mi.achados
	a.teleportar(mi.no_escuro + Vector3(1.5, 0.4, 0.5), Armadura.Estado.CHAO)
	await _esperar(0.6)
	var acordou: bool = mi.achados and m.memorias.aberta == "robozinhos"
	m.memorias.fechar()
	a.luz_ligada = false
	await _esperar(6.0)
	var patio: Vector3 = BaseVale.t_base * MiniRobos.PATIO
	var no_patio := 0
	for r: Dictionary in robos:
		var p: Vector3 = (r["no"] as Node3D).global_position
		if Vector2(p.x - patio.x, p.z - patio.z).length() < MiniRobos.PATIO_RAIO + 0.6:
			no_patio += 1
	_ok(no_escuro and com_luz and acordou and no_patio == 5, "robozinhos: no escuro não aparecem (%s), com a luz do peito aparecem (%s), chegando perto acordam e abre a lembrança (%s); depois os %d brincam no pátio da base" % [no_escuro, com_luz, acordou, no_patio])
	# a correnteza da comporta
	var r2: RoboAntigo = m.robo_antigo
	var perto := {}
	for com: bool in [false, true]:
		Melhorias.tudo = com
		a.teleportar(r2.comporta + Vector3(-21.0, 0.8, 0.0), Armadura.Estado.NADO)
		await _esperar(0.4)
		Input.action_press("frente")
		await _esperar(0.1)
		a.nado_rapido = true
		var menor := 999.0
		for i in 60 * 13:
			var para := (r2.comporta - a.global_position).normalized()
			m.camera.yaw = atan2(-para.x, -para.z)
			m.camera.pitch = asin(clampf(para.y, -1.0, 1.0))
			if r2.estatuas[1]:
				menor = minf(menor, a.global_position.distance_to(r2.estatuas[1].global_position))
			await get_tree().physics_frame
		Input.action_release("frente")
		perto[com] = menor
	var convite: bool = m.hud.dica == "{agir}  acordar o robô"
	r2.achar_robo(1)
	await _esperar(0.2)
	var lembranca: bool = m.memorias.aberta == "robo_mergulhador"
	m.memorias.fechar()
	a.recomecar()
	await _esperar(0.5)
	# ele vai morar na lagoa da clareira, sentado no raso da prainha; o jeito dele abre e veste o robô
	var mer: AmigoRobo = r2.amigos[1]
	var lagoa := Vector2(Clareira.LAGOA.x, Clareira.LAGOA.y)
	var na_lagoa: bool = mer != null and Corpo.resgatados.get("mergulhador", false) and mer.roda.size() >= 8 \
		and Vector2(mer.global_position.x, mer.global_position.z).distance_to(lagoa) < Clareira.LAGOA.z
	for parte: String in Corpo.PARTES:
		Corpo.vestido[parte] = "mergulhador"
	a.visual.vestir_corpo(Corpo.vestido)
	var vestido: bool = a.visual._enxertos.size() > 20 and ArmaduraVisual.MODELO.ends_with("robo_v2.glb")
	Corpo.zerar()
	a.visual.vestir_corpo(Corpo.vestido)
	Melhorias.tudo = tudo0
	m.hud.dica = ""
	_ok(float(perto[false]) > 10.0 and float(perto[true]) < RoboAntigo.PERTO and convite and lembranca and na_lagoa and vestido,
		"mergulhador: sem as barbatanas a correnteza segura o robô a %.1f m dele; com elas, chega a %.1f m; convite (%s), lembrança (%s), vai morar na lagoa da clareira (%s) e o conjunto dele veste o robô (%s)"
			% [float(perto[false]), float(perto[true]), convite, lembranca, na_lagoa, vestido])


## O ninho da ave e o mastro do Relé: a maresia apaga os jatos (sem asas o robô cai no mar; com elas plana e
## pousa no ninho, e a ave acorda e passa a aparecer no céu); no mastro, o campo da antena faz o motor travar
## antes da cabine com o radiador simples e deixa chegar com o duplo; ligar o receptor abre a lembrança e
## acende a luz distante.
func _ponto_42() -> void:
	_soltar_tudo()
	var tudo0: bool = Melhorias.tudo
	var inst0: Array = Melhorias.instaladas.duplicate()
	var n: NinhoAve = m.ninho
	var res := {}
	for com: bool in [false, true]:
		Melhorias.tudo = false
		Melhorias.instaladas = ["radiador2", "asas"] if com else ["radiador2"]
		a.recomecar()
		await _esperar(0.3)
		a.teleportar(n.tampo + Vector3(-260.0, 150.0, 0.0), Armadura.Estado.VOO, Vector3(28, 0, 0))
		a.calor = 0.0
		var perto := 999.0
		var planou := false
		for i in 60 * 30:
			var para := n.tampo + Vector3(0, 2.0, 0) - a.global_position
			m.camera.yaw = atan2(-para.x, -para.z)
			m.camera.pitch = clampf(atan2(para.y, Vector2(para.x, para.z).length()), -0.9, 0.3)
			perto = minf(perto, a.global_position.distance_to(n.tampo))
			planou = planou or a.estado == Armadura.Estado.PLANAR
			if n.achada or (not com and a.estado == Armadura.Estado.NADO):
				break
			await get_tree().physics_frame
		res[com] = [perto, planou, n.achada, a.estado]
	var sem: Array = res[false]
	var com_a: Array = res[true]
	var lembranca: bool = m.memorias.aberta == "ave_grande"
	m.memorias.fechar()
	n.aparecer()
	await _esperar(0.5)
	var no_ceu: bool = n.no_ceu and (n.get("_ave") as Node3D).visible and (n.get("_ave") as Node3D).global_position.y > 200.0
	_ok(float(sem[0]) > 60.0 and not bool(sem[1]) and not bool(sem[2]) and int(sem[3]) == Armadura.Estado.NADO and bool(com_a[1]) and bool(com_a[2]) and lembranca and no_ceu,
		"ninho da ave: sem asas a maresia apaga os jatos e o robô cai no mar a %.0f m do ninho; com asas ele plana (%s) e pousa nele (%s); abre a lembrança (%s) e a ave aparece no céu (%s)"
			% [float(sem[0]), bool(com_a[1]), bool(com_a[2]), lembranca, no_ceu])
	a.jato_cortado = false
	var t: MastroRadio = m.torre
	var subida := {}
	for peca: String in ["radiador", "radiador2"]:
		Melhorias.instaladas = [peca]
		a.recomecar()
		await _esperar(0.4)
		a.calor = 0.0
		a.superaquecido = false
		a.teleportar(t.pe + Vector3(9.0, MastroRadio.PATAMAR + 3.0, 9.0), Armadura.Estado.VOO, Vector3(0, 20, 0))
		var perto := 999.0
		var quente := false
		var alvo_c := t.topo + Vector3(1.2, 1.2, 1.4)
		Input.action_press("frente")
		for i in 60 * 14:
			var para := alvo_c - a.global_position
			m.camera.yaw = atan2(-para.x, -para.z)
			m.camera.pitch = clampf(atan2(para.y, Vector2(para.x, para.z).length()), -1.2, 1.2)
			var d := a.global_position.distance_to(t.topo + Vector3(0, 1.0, 0))
			perto = minf(perto, d)
			quente = quente or a.superaquecido
			if d < MastroRadio.ABRIGO or quente:
				break
			await get_tree().physics_frame
		Input.action_release("frente")
		subida[peca] = [perto, quente]
	a.calor_extra = 0.0
	a.recomecar()
	await _esperar(0.3)
	a.calor = 0.0
	a.superaquecido = false
	a.teleportar(t.receptor + Vector3(1.3, 0.3, 1.3), Armadura.Estado.CHAO)
	await _esperar(1.0)
	var convite: bool = m.hud.dica == "{agir}  ligar o receptor"
	var abrigo: bool = not t.no_campo and a.calor_extra == 0.0
	t.call("_ligar")
	await _esperar(0.2)
	var sinal: bool = t.ligado and m.memorias.aberta == "sinal_de_fora" and bool(LuzesNoite.ligadas.get("sinal", false))
	m.memorias.fechar()
	Melhorias.tudo = tudo0
	Melhorias.instaladas = inst0
	m.hud.dica = ""
	a.recomecar()
	await _esperar(0.3)
	var s1: Array = subida["radiador"]
	var s2: Array = subida["radiador2"]
	_ok(bool(s1[1]) and float(s1[0]) > MastroRadio.ABRIGO + 5.0 and not bool(s2[1]) and float(s2[0]) < MastroRadio.ABRIGO and convite and abrigo and sinal,
		"mastro do Relé: com o radiador simples o motor trava a %.0f m da cabine; com o duplo o robô chega nela (%.1f m) sem travar; na cabine não esquenta (%s); convite (%s); ligar o receptor abre a lembrança e acende a luz distante (%s)"
			% [float(s1[0]), float(s2[0]), abrigo, convite, sinal])


## A vibração nova: o motor quente (de 80% para cima) zumbe e o frio não; um marcador novo na bússola dá um
## toque; o escudo engolindo um acerto também; e o contador de mísseis aparece ao segurar o gatilho.
func _ponto_43() -> void:
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.5)
	a.calor = 40.0
	await _esperar(0.3)
	var frio: bool = not Vibra.calor_avisando
	a.calor = 92.0
	await _esperar(0.2)
	var quente: bool = Vibra.calor_avisando
	a.calor = 0.0
	await _esperar(0.3)
	Vibra.registro.clear()
	a.marcador = a.global_position + Vector3(40, 0, 0)
	a.tem_marcador = true
	await _esperar(0.6)
	var toques: int = Vibra.registro.count("marcador")
	a.tem_marcador = false
	await _esperar(0.3)
	var modo0: String = Arsenal.modo
	var tudo0: bool = Arsenal.tudo
	Arsenal.tudo = true
	Arsenal.modo = "misseis"
	Arsenal.repor_granadas()
	await _esperar(3.0)
	var antes: float = m.hud.get("_missil_visto")
	Input.action_press("atirar")
	await _esperar(0.5)
	var segurando: float = m.hud.get("_missil_visto")
	Input.action_release("atirar")
	await _esperar(0.4)
	Arsenal.modo = modo0
	Arsenal.tudo = tudo0
	_ok(frio and quente and toques == 2 and antes < 0.05 and segurando > 0.9,
		"vibração e mísseis: motor a 40%% não zumbe (%s) e a 92%% zumbe (%s); marcador novo na bússola dá %d toques; o contador de mísseis aparece ao segurar o gatilho (%.2f → %.2f)"
			% [frio, quente, toques, antes, segurando])


## A leva de 2026-11-20: degraus da base sobem andando; os tampos da Árvore-Mãe seguram o pouso; dá para passar
## por baixo das torres do Relé e a lembrança dele está no patamar; debaixo da terra fica escuro, não chove e
## nada voa; debaixo d'água não chove; a música da vista toca enquanto se aprecia a vista; a janela de peça
## nova abre, para o jogo e fecha.
func _ponto_44() -> void:
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.3)
	var v: Vale = m.ilha as Vale
	var tb: Transform3D = BaseVale.t_base
	# da areia para cima da laje da base, andando
	var d0: int = a.degraus
	a.teleportar(tb * Vector3(0.0, 0.6, -8.0), Armadura.Estado.CHAO)
	await _esperar(0.6)
	var alvo_l: Vector3 = tb * Vector3(0.0, 0.3, 0.0)
	Input.action_press("frente")
	for i in 60 * 6:
		var para := alvo_l - a.global_position
		m.camera.yaw = atan2(-para.x, -para.z)
		if Vector2(para.x, para.z).length() < 1.3:
			break
		await get_tree().physics_frame
	Input.action_release("frente")
	var na_laje: bool = Vector2(a.global_position.x - alvo_l.x, a.global_position.z - alvo_l.z).length() < 1.6 and a.degraus > d0
	# a Árvore-Mãe
	var pousos := 0
	for c: Vector3 in Marcos.copas_mae:
		a.teleportar(c + Vector3(0, 5, 0), Armadura.Estado.AR)
		await _esperar(2.0)
		if a.estado == Armadura.Estado.CHAO and absf(a.global_position.y - c.y) < 0.6:
			pousos += 1
	# o Relé: por baixo da torre velha e do mastro, e a lembrança no patamar
	var esp: PhysicsDirectSpaceState3D = (m as Node3D).get_world_3d().direct_space_state
	var pe_t := Vector3(MarcosMar.RELE.x, v.altura(MarcosMar.RELE.x, MarcosMar.RELE.y) + 4.0, MarcosMar.RELE.y)
	var livre_t: bool = esp.intersect_ray(PhysicsRayQueryParameters3D.create(pe_t + Vector3(9, 0, 0), pe_t + Vector3(-9, 0, 0), 1)).is_empty()
	var mastro: MastroRadio = m.torre
	var pe_m: Vector3 = mastro.pe + Vector3(0, 4.0, 0)
	var livre_m: bool = esp.intersect_ray(PhysicsRayQueryParameters3D.create(pe_m + Vector3(12, 0, 0), pe_m + Vector3(-12, 0, 0), 1)).is_empty()
	var mem: Vector3 = m.memorias.onde["rele"]
	var no_patamar: bool = absf(mem.y - MarcosMar.rele_topo.y) < 0.6 and Vector2(mem.x - MarcosMar.rele_topo.x, mem.z - MarcosMar.rele_topo.z).length() < 2.7
	_ok(na_laje and pousos == Marcos.copas_mae.size() and pousos >= 3 and livre_t and livre_m and no_patamar,
		"degraus e colisões: da areia sobe na laje da base andando (%s); pousa nos %d tampos da Árvore-Mãe (%d); passa por baixo da torre do Relé (%s) e do mastro (%s); a lembrança do Relé está no patamar (%s)"
			% [na_laje, Marcos.copas_mae.size(), pousos, livre_t, livre_m, no_patamar])
	# debaixo da terra e debaixo d'água
	var hora0: float = m.ciclo.hora
	var parado0: bool = m.ciclo.parado
	var chuva0: float = m.ciclo.chuva
	m.ciclo.parado = true
	m.ciclo.hora = 13.0
	m.ciclo.chuva = 1.0
	var S := Sumidouro
	a.teleportar(Vector3(S.centro.x + S.dir.x * 10.0, S.piso + 0.6, S.centro.y + S.dir.y * 10.0), Armadura.Estado.CHAO)
	await _esperar(2.5)
	var gotas: GPUParticles3D = m.ciclo.get("_gotas")
	var no_escuro: bool = m.ciclo.escuro > 0.95 and m.ciclo.env.ambient_light_energy < 0.2 and not gotas.emitting
	var ar_limpo := true
	for n: Node in m.find_children("*", "PetalasAr", true, false) + m.find_children("*", "PoeiraLuz", true, false):
		for g: Node in ([n] if n is GPUParticles3D else []) + n.find_children("*", "GPUParticles3D", true, false):
			ar_limpo = ar_limpo and not (g as GPUParticles3D).emitting
	a.teleportar(tb * Vector3(0.0, 1.0, -30.0), Armadura.Estado.CHAO)
	await _esperar(2.0)
	var fora: bool = m.ciclo.escuro < 0.3 and gotas.emitting
	a.teleportar(Vector3(Vale.POCO.x, Vale.POCO_NIVEL - 6.0, Vale.POCO.y), Armadura.Estado.NADO)
	m.camera.pitch = 0.6
	await _esperar(1.2)
	var cam_p: Vector3 = m.camera.cam.global_position
	var submerso: bool = v.agua(cam_p.x, cam_p.z) > cam_p.y
	var sem_chuva_na_agua: bool = not submerso or not gotas.emitting
	m.ciclo.chuva = chuva0
	m.ciclo.hora = hora0
	m.ciclo.parado = parado0
	_ok(no_escuro and ar_limpo and fora and submerso and sem_chuva_na_agua,
		"cavernas e água: no Sumidouro fica escuro e não chove (%s) e nada voa no ar (%s); fora volta a luz e a chuva (%s); com a câmera debaixo d'água (%s) a chuva some (%s)"
			% [no_escuro, ar_limpo, fora, submerso, sem_chuva_na_agua])
	# a música da vista e a janela de peça nova
	a.recomecar()
	await _esperar(0.8)
	var mu: MusicaPasseio = m.musica
	await _apertar("sentar")
	await _esperar(0.6)
	var tocando: bool = a.contemplando and mu.vista_tocando
	Input.action_press("frente")
	await _esperar(0.8)
	Input.action_release("frente")
	var parou: bool = not mu.vista_tocando
	var cp := CartaoPeca.new()
	m.add_child(cp)
	cp.mostrar("asas")
	cp.mostrar("farol")
	await _esperar(0.3)
	var aberto: bool = cp.visible and cp.aberto == "asas" and get_tree().paused and not m.pausa.pode_abrir()
	cp.fechar()
	await _esperar(0.2)
	var segundo: bool = cp.aberto == "farol" and get_tree().paused
	cp.fechar()
	await _esperar(0.2)
	var fechou: bool = not cp.visible and not get_tree().paused and cp.mostrados == 2
	cp.queue_free()
	_ok(tocando and parou and aberto and segundo and fechou,
		"música e janela: a música da vista toca ao apreciar a vista (%s) e para ao sair (%s); a janela de peça nova abre e para o jogo (%s), mostra a seguinte (%s) e fecha (%s)"
			% [tocando, parou, aberto, segundo, fechou])


## A base nova (telheiro, cantinho, bancada, horta, fogueira) e a cabeça do Vigia em árvore (Beehave).
func _ponto_45() -> void:
	var v: Vale = m.ilha as Vale
	var tb: Transform3D = BaseVale.t_base
	var esp := (m as Node3D).get_world_3d().direct_space_state
	# o telheiro cobre o cantinho e a bancada, e deixa o céu aberto em cima do estrado de nascer
	var cob := func(l: Vector3) -> bool:
		var de: Vector3 = tb * l
		return not esp.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + Vector3(0, 12, 0), 1)).is_empty()
	var coberto: bool = cob.call(Vector3(-3.0, 1.6, 4.0)) and cob.call(Vector3(1.5, 1.6, 4.6)) and cob.call(Vector3(6.2, 3.2, 5.6))
	var aberto: bool = not cob.call(Vector3(0.0, 1.0, 0.0)) and not cob.call(Vector3(0.0, 1.0, -3.0))
	var na_laje := func(w: Vector3) -> bool:
		var l: Vector3 = tb.affine_inverse() * w
		return absf(l.x + 1.0) < 10.5 and l.z > -5.25 and l.z < 7.25
	var horta_fora: bool = BaseLar.horta.is_finite() and not na_laje.call(BaseLar.horta) and BaseLar.canteiros == 3
	var fogo_fora: bool = BaseLar.fogueira.is_finite() and not na_laje.call(BaseLar.fogueira)
	var banc: Vector3 = tb.affine_inverse() * BaseLar.bancada
	var bancada_coberta: bool = BaseLar.bancada.is_finite() and cob.call(banc + Vector3(0, 1.2, -0.8)) and m.find_child("TelaDoJogo", true, false) != null
	# o robô anda do estrado até o sofá sem travar
	a.recomecar()
	await _esperar(0.5)
	var alvo_l := Vector3(-3.0, 0.3, 3.6)
	a.teleportar(tb * Vector3(-0.6, 0.4, 1.2), Armadura.Estado.CHAO)
	await _esperar(0.4)
	m.camera.yaw = atan2(-(tb.basis * (alvo_l - Vector3(-0.6, 0, 1.2))).x, -(tb.basis * (alvo_l - Vector3(-0.6, 0, 1.2))).z)
	Input.action_press("frente")
	var chegou := false
	for i in 4 * 60:
		await get_tree().physics_frame
		var l: Vector3 = tb.affine_inverse() * a.global_position
		if Vector2(l.x - alvo_l.x, l.z - alvo_l.z).length() < 1.3:
			chegou = true
			break
	Input.action_release("frente")
	_ok(coberto and aberto and horta_fora and fogo_fora and bancada_coberta and chegou and BaseLar.moveis >= 18 and BaseLar.luzinhas >= 25,
		"base nova: telheiro cobre cantinho, bancada e baia (%s) e deixa o estrado a céu aberto (%s); horta fora da laje com %d canteiros (%s); fogueira fora (%s); bancada com TV debaixo da cobertura (%s); o robô anda até o tapete (%s); %d móveis, %d luzinhas"
			% [coberto, aberto, BaseLar.canteiros, horta_fora, fogo_fora, bancada_coberta, chegou, BaseLar.moveis, BaseLar.luzinhas])
	# sentar nos móveis (o botão de apreciar a vista, perto de um assento) e a fogueira só de noite e sem chuva
	a.recomecar()
	await _esperar(0.4)
	var sentou := false
	var levantou := false
	var lugares: int = Armadura.assentos.size()
	if lugares > 0:
		var lugar: Array = Armadura.assentos[0]
		a.teleportar(lugar[2], Armadura.Estado.CHAO)
		await _esperar(0.6)
		# perto de um móvel o triângulo (agir) senta (§125; antes era a seta de apreciar a vista)
		await _apertar("agir")
		await _esperar(1.2)
		sentou = a.no_assento and a.postura == 2 and a.global_position.distance_to(lugar[0]) < 0.15
		Input.action_press("frente")
		await _esperar(0.5)
		Input.action_release("frente")
		await _esperar(Armadura.LEVANTAR_TEMPO + 0.2)  # levantar leva um instante
		levantou = not a.no_assento and a.postura == 0 and not a.contemplando and a.estado == Armadura.Estado.CHAO
	var fogo: Fogueira = m.find_child("Fogueira", true, false)
	var hora0: float = m.ciclo.hora
	var parado0: bool = m.ciclo.parado
	var chuva0: float = m.ciclo.chuva
	var chovendo0: bool = m.ciclo.chovendo
	m.ciclo.parado = true
	m.ciclo.chovendo = false  # num teste comprido a chuva do ciclo pode estar no meio
	m.ciclo.chuva = 0.0
	m.ciclo.hora = 13.0
	await _esperar(2.5)
	var de_dia_apagada: bool = fogo != null and not fogo.acesa and fogo.forca < 0.05 and not fogo.luz.visible
	m.ciclo.hora = 22.0
	await _esperar(3.5)
	var de_noite_acesa: bool = fogo != null and fogo.acesa and fogo.forca > 0.9
	m.ciclo.chovendo = true
	m.ciclo.chuva = 1.0
	await _esperar(2.5)
	var na_chuva_apagada: bool = fogo != null and not fogo.acesa and fogo.forca < 0.05
	m.ciclo.chovendo = chovendo0
	m.ciclo.chuva = chuva0
	m.ciclo.hora = hora0
	m.ciclo.parado = parado0
	_ok(lugares >= 9 and sentou and levantou and de_dia_apagada and de_noite_acesa and na_chuva_apagada,
		"sentar e fogueira: %d lugares de sentar; o robô senta no sofá (%s) e levanta ao andar (%s); a fogueira fica apagada de dia (%s), acende de noite (%s) e apaga na chuva (%s)"
			% [lugares, sentou, levantou, de_dia_apagada, de_noite_acesa, na_chuva_apagada])
	# a árvore do Vigia: caça, perde de vista e procura onde viu, volta; quente, recua; e avisa o vizinho
	var um: Vigia = null
	var dois: Vigia = null
	for n in m.inimigos.todas:
		if n is Vigia and not (n as Vigia).chefe and not (n as Vigia).corpo_a_corpo and (n as Vigia).arvore != null:
			if um == null:
				um = n
			elif dois == null:
				dois = n
	var cacou := false
	var procurou := false
	var foi_olhar := false
	var voltou := false
	var recuou := false
	var afastou := false
	var avisou := false
	if um and dois:
		var c := Vector3(-30.0, 0, 62.0)
		for par: Array in [[um, Vector3(0, 0, 0)], [dois, Vector3(9, 0, 4)]]:
			var q: Vigia = par[0]
			q.religar()
			q.process_mode = Node.PROCESS_MODE_INHERIT
			var w: Vector3 = c + par[1]
			q.global_position = Vector3(w.x, v.altura(w.x, w.z), w.z)
			q.casa = q.global_position
			q.estado = Vigia.Estado.RONDA
			q.pista = Vector3.INF
			q.sem_ver = 99.0
			q._pausa = 99.0
		# o segundo fica de costas num buraco de vista: quem vê é só o primeiro
		a.graca_pane = 0.0
		var onde := c + Vector3(0, 0, 17)
		a.teleportar(Vector3(onde.x, v.altura(onde.x, onde.z) + 0.3, onde.z), Armadura.Estado.CHAO)
		var av0 := dois.avisada
		for i in 5 * 60:
			await get_tree().physics_frame
			a.avaria = 0
			if um.estado == Vigia.Estado.CACA:
				cacou = true
				break
		avisou = dois.avisada > av0 or dois.estado == Vigia.Estado.CACA
		# quente: recua de frente para o robô
		um.calor = 72.0
		um._sem_tiro = 0.0
		var d0 := um.global_position.distance_to(a.global_position)
		for i in 3 * 60:
			await get_tree().physics_frame
			a.avaria = 0
			a.global_position = Vector3(onde.x, a.global_position.y, onde.z)
			um._sem_tiro = 0.0
			if um.estado == Vigia.Estado.RECUA:
				recuou = true
		afastou = um.global_position.distance_to(a.global_position) > d0 + 2.0
		um.calor = 0.0
		um.recuando = false
		await _esperar(1.0)
		# some de vista: ele vai procurar onde viu por último, olha em volta e volta para casa
		var visto := um.visto_em
		# (o robô fica a 30 m, sem ser visto: longe demais, o jogo congela as máquinas)
		var some := visto + Vector3(30.0, 0, 6.0)
		a.teleportar(Vector3(some.x, v.altura(some.x, some.z) + 0.3, some.z), Armadura.Estado.CHAO)
		a.graca_pane = 999.0
		var perto := INF
		for i in 30 * 60:
			await get_tree().physics_frame
			if um.estado == Vigia.Estado.PROCURA:
				procurou = true
				perto = minf(perto, Vector2(um.global_position.x - visto.x, um.global_position.z - visto.z).length())
			if procurou and (um.estado == Vigia.Estado.VOLTA or um.estado == Vigia.Estado.RONDA):
				voltou = true
				break
		foi_olhar = perto < 3.5
		a.graca_pane = 0.0
		for q2: Vigia in [um, dois]:
			q2.avancar_tempo(1.0)
	a.recomecar()
	await _esperar(0.3)
	_ok(VigiaArvore.arvores > 0 and cacou and avisou and recuou and afastou and procurou and foi_olhar and voltou,
		"árvore do Vigia (Beehave): %d árvores; vê e caça (%s), avisa a vizinha (%s), quente recua (%s) e se afasta (%s), sem ver procura (%s) onde viu por último (%s) e depois volta (%s)"
			% [VigiaArvore.arvores, cacou, avisou, recuou, afastou, procurou, foi_olhar, voltou])


## 46. O corpo em peças (doc §143 e §146): vestir troca as peças de fábrica pelas do conjunto; o rabo balança
## parado e estica correndo; na aba Corpo da oficina as setas de cada linha trocam a peça e ela já aparece no robô,
## segurar veste a montagem (a linha Inteiro troca as seis; um braço muda sem o outro), a peça fechada por nível
## não veste, a câmera chega perto da parte em foco e o △ afasta; saindo, o robô fica com o corpo vestido.
## Na aba Corpo, as setas da linha até a peça `chave` (no máximo uma volta).
func _por_peca(of: Oficina, linha: String, chave: String) -> void:
	for i in Corpo.ordem().size():
		if String(of._montagem.get("tronco" if linha == "inteiro" else linha, "")) == chave:
			return
		of._trocar_peca(linha, 1)


func _ponto_46() -> void:
	print("corpo em peças: troca, rabo e aba da oficina")
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.5)
	var v: ArmaduraVisual = a.visual
	Corpo.zerar()
	for parte: String in Corpo.PARTES:
		Corpo.vestido[parte] = "gato"
	v.vestir_corpo(Corpo.vestido)
	var fabrica_vista := 0
	for n in v.modelo.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("guardada") and (n as MeshInstance3D).visible:
			fabrica_vista += 1
	var enxertos: int = v._enxertos.size()
	var gomos: int = v._rabo.size()
	# o rabo, no chão batido da base (aberto para correr para +x)
	a.teleportar(Vector3(-6.0, m.ilha.altura(-6.0, 44.0) + 0.4, 44.0), Armadura.Estado.CHAO)
	await _esperar(0.8)
	var q1: Quaternion = v._rabo[0].quaternion if gomos > 0 else Quaternion.IDENTITY
	await _esperar(0.5)
	var q2: Quaternion = v._rabo[0].quaternion if gomos > 0 else Quaternion.IDENTITY
	var balanca: bool = q1.angle_to(q2) > 0.03
	var parado_estica: float = v._rabo_estica
	cam.yaw = -PI * 0.5
	Input.action_press("frente")
	Input.action_press("correr")
	await _esperar(1.2)
	var estica: float = v._rabo_estica
	_soltar_tudo()
	await _esperar(0.8)
	_ok(enxertos > 40 and fabrica_vista == 0 and gomos >= 3 and balanca and parado_estica < 0.1 and estica > 0.8,
		"vestiu o Gato: %d peças novas, nenhuma de fábrica à vista (%d); rabo de %d gomos balança parado (%s) e estica correndo (%.2f → %.2f)"
			% [enxertos, fabrica_vista, gomos, balanca, parado_estica, estica])
	# a aba Corpo
	Corpo.zerar()
	v.vestir_corpo(Corpo.vestido)
	var of: Oficina = m.oficina
	var b := BaseVale.boca_cilindro
	a.teleportar(Vector3(b.x, m.ilha.altura(b.x, b.z) + 0.4, b.z), Armadura.Estado.CHAO)
	await _esperar(0.5)
	of.entrar()
	await _esperar(2.4)
	var aberta: bool = of.fase == Oficina.Fase.ABERTA
	of._mudar_aba(4 - of.aba)
	await _esperar(0.2)
	# a linha Inteiro: as setas até o Urso, as seis juntas
	of._escolher("linha_inteiro")
	_por_peca(of, "inteiro", "urso")
	var previa: bool = v.corpo["tronco"] == "urso" and v.corpo["pernaE"] == "urso" and Corpo.vestido["tronco"] == ""
	of.instalar("linha_inteiro")
	await _esperar(2.3)
	var vestiu: bool = Corpo.vestido.values().count("urso") == 6 and v.corpo == Corpo.vestido
	# só a cabeça de Gato, depois só o braço D de Cachorro (o E fica de Urso)
	of._escolher("linha_cabeca")
	_por_peca(of, "cabeca", "gato")
	of.instalar("linha_cabeca")
	await _esperar(2.3)
	var so_cabeca: bool = Corpo.vestido["cabeca"] == "gato" and Corpo.vestido["tronco"] == "urso"
	of._escolher("linha_bracoD")
	_por_peca(of, "bracoD", "cachorro")
	await _esperar(0.8)
	# a câmera perto do braço D; o △ afasta para a câmera de sempre
	var cam_perto: bool = of._cam.global_position.distance_to(of._junta("ombroD")) < 2.6
	of._perto = false
	await _esperar(0.8)
	var cam_longe: bool = of._cam.global_position.distance_to(of._cam_longe.origin) < 0.1
	of.instalar("linha_bracoD")
	await _esperar(2.3)
	var so_um_braco: bool = Corpo.vestido["bracoD"] == "cachorro" and Corpo.vestido["bracoE"] == "urso" and v.corpo == Corpo.vestido
	Corpo.tudo = false
	of._escolher("linha_pernaD")
	_por_peca(of, "pernaD", "cavaleiro")
	of.instalar("linha_pernaD")
	await _esperar(0.3)
	var fechado: bool = Arsenal.nivel() >= Corpo.nivel("cavaleiro") or (of.fase == Oficina.Fase.ABERTA and Corpo.vestido["pernaD"] == "urso")
	Corpo.tudo = true
	of.sair()
	await _esperar(1.8)
	var voltou: bool = of.fase == Oficina.Fase.FORA and v.corpo == Corpo.vestido and not a.travado
	_ok(aberta and previa and vestiu and so_cabeca and so_um_braco and cam_perto and cam_longe and fechado and voltou,
		"aba Corpo: prévia no robô (%s), vestiu o Urso inteiro (%s), depois só a cabeça de Gato (%s) e só o braço D de Cachorro (%s); câmera perto da parte (%s) e longe com o △ (%s); fechado por nível não veste (%s); saindo fica o vestido (%s)"
			% [previa, vestiu, so_cabeca, so_um_braco, cam_perto, cam_longe, fechado, voltou])
	Corpo.zerar()
	v.vestir_corpo(Corpo.vestido)
	a.recomecar()
	await _esperar(0.3)


## Quadros com a câmera do jogo apontada para `alvo` (a mira volta ao ponto a cada quadro).
func _mirar_em(alvo: Vector3, quadros: int) -> void:
	for i in quadros:
		var d := alvo - cam.global_position
		cam.yaw = atan2(-d.x, -d.z)
		cam.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await get_tree().physics_frame


## 47. O tiro que bate na água (2026-11-23). A água não tem colisão: o raio do tiro passava pela lâmina e parava no
## fundo. Agora o caminho para na lâmina e cada arma tem o seu respingo; a granada entra, afunda e estoura embaixo.
func _ponto_47() -> void:
	print("tiro na água: para na lâmina, respingo e granada que afunda")
	_soltar_tudo()
	_zerar()
	# um ponto da lagoa da Clareira com mais de 1,5 m de fundura, e a margem seca na direção da base
	var c := Vector2(Clareira.LAGOA.x, Clareira.LAGOA.y)
	var lago := Vector3.INF
	for i in 400:
		var ang := TAU * float(i % 20) / 20.0
		var q := c + Vector2(cos(ang), sin(ang)) * (float(i / 20) * 0.6)
		var s := il.agua(q.x, q.y)
		if s != -INF and s - il.altura(q.x, q.y) > 1.5:
			lago = Vector3(q.x, s, q.y)
			break
	var rumo := (_spawn_xz() - Vector2(lago.x, lago.z)).normalized()
	var margem := Vector3.INF
	for i in 200:
		var q := Vector2(lago.x, lago.z) + rumo * (float(i) * 0.5)
		if il.agua(q.x, q.y) == -INF:
			q += rumo * 2.0
			margem = Vector3(q.x, il.altura(q.x, q.y), q.y)
			break
	# a conta da entrada: de cima até o fundo acha a lâmina; em terra seca e de dentro d'água, nada
	var fundo := Vector3(lago.x, il.altura(lago.x, lago.z), lago.z)
	var corta := TiroAgua.cruzamento(il, lago + Vector3(-6.0, 5.0, 0.0), fundo)
	var na_lamina := corta.is_finite() and absf(corta.y - lago.y) < 0.05
	var sp := il.spawn
	var em_terra := not TiroAgua.cruzamento(il, sp + Vector3(0, 5.0, 0), sp + Vector3(2.0, -0.5, 0)).is_finite()
	var de_dentro := not TiroAgua.cruzamento(il, fundo + Vector3(0, 0.3, 0), fundo + Vector3(1.0, 0.1, 0)).is_finite()
	# a pistola mirando a lagoa: o tiro para na lâmina, conta um acerto na água e toca o respingo. Os colegas
	# saem da vista enquanto isso: o mergulhador (achado num ponto anterior) senta na beira da lagoa do lado da
	# base (§177), bem na frente da mira, e com colega na mira o tiro não sai
	var escondidos: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group("amigos"):
		if (n as Node3D).visible:
			(n as Node3D).visible = false
			escondidos.append(n as Node3D)
	var poupados0: int = m.tiro.poupados
	Arsenal.modo = "pistola"
	a.visual.vestir_melhorias()
	a.teleportar(margem + Vector3(0, 0.3, 0), Armadura.Estado.CHAO)
	var fins := []
	var anota := func(_o: Vector3, f: Vector3) -> void: fins.append(f)
	m.tiro.disparou.connect(anota)
	var acertos0: int = m.tiro.acertos_agua
	var lasers0 := int(TiroAgua.contagem.get("laser", 0))
	var sons0 := 0
	for k in 3:
		sons0 += int(Som.contagem.get("agua_tiro_%d" % (k + 1), 0))
	Input.action_press("mirar")
	await _mirar_em(lago, 40)
	Input.action_press("atirar")
	await _mirar_em(lago, 2)
	Input.action_release("atirar")
	await _mirar_em(lago, 30)
	Input.action_release("mirar")
	m.tiro.disparou.disconnect(anota)
	var poupados: int = m.tiro.poupados - poupados0
	for n in escondidos:
		n.visible = true
	var parou := not fins.is_empty() and il.agua((fins[0] as Vector3).x, (fins[0] as Vector3).z) != -INF \
		and absf((fins[0] as Vector3).y - il.agua((fins[0] as Vector3).x, (fins[0] as Vector3).z)) < 0.1
	var sons := 0
	for k in 3:
		sons += int(Som.contagem.get("agua_tiro_%d" % (k + 1), 0))
	var respingou: bool = m.tiro.acertos_agua > acertos0 and int(TiroAgua.contagem.get("laser", 0)) > lasers0 and sons > sons0
	# a granada no meio da lagoa: entra, afunda e estoura embaixo (cúpula), em até 4 s
	var granadas0 := Arsenal.granadas
	Arsenal.granadas = 3
	var estouros0: int = m.tiro.estouros_agua
	var cupulas0 := int(TiroAgua.contagem.get("cupula", 0))
	var entradas0 := int(TiroAgua.contagem.get("entrada", 0))
	Input.action_press("granada")
	await _mirar_em(lago, 30)
	Input.action_release("granada")
	var estourou := false
	for i in 240:
		await _mirar_em(lago, 1)
		if m.tiro.estouros_agua > estouros0:
			estourou = true
			break
	var afundou := estourou and int(TiroAgua.contagem.get("cupula", 0)) > cupulas0 and int(TiroAgua.contagem.get("entrada", 0)) > entradas0
	_ok(lago.is_finite() and margem.is_finite() and na_lamina and em_terra and de_dentro and parou and respingou and afundou,
		"a entrada na água acha a lâmina (%s), em terra seca e de dentro d'água não (%s, %s); a pistola na lagoa para na lâmina (%s, %d tiros presos por colega na mira) e respinga com som (%s); a granada entra, afunda e estoura embaixo (%s)"
			% [na_lamina, em_terra, de_dentro, parou, poupados, respingou, afundou])
	_soltar_tudo()
	Arsenal.granadas = granadas0
	a.recomecar()
	await _esperar(0.5)


func _ponto_48() -> void:
	print("animações de espera: parado ele se distrai, mexer corta, o cochilo acorda sem pular, olha os bichos")
	_soltar_tudo()
	_zerar()
	a.recomecar()
	await _esperar(1.0)
	# na bateria inteira, máquinas acordadas pelos pontos anteriores rondam a base (e a espera não toca com
	# máquina ligada perto): o robô vai para um chão sem nenhuma a 70 m, e as ligadas a 150 m ficam paradas
	var ligadas: Array[Node3D] = []
	for grupo: String in ["vigias", "maquinas"]:
		for n in get_tree().get_nodes_in_group(grupo):
			if n is Node3D and n.get("desligada") != true:
				ligadas.append(n)
	var lugar := _spawn_xz()
	for dist: float in [0.0, 40.0, 80.0, 120.0, 160.0, 200.0]:
		var q := _spawn_xz() if dist == 0.0 else _ponto_livre(_spawn_xz(), dist)
		if q == Vector2.INF:
			continue
		var livre := true
		for n in ligadas:
			if Vector2(n.global_position.x - q.x, n.global_position.z - q.y).length() < 70.0:
				livre = false
		if livre:
			lugar = q
			break
	a.teleportar(Vector3(lugar.x, il.altura(lugar.x, lugar.y) + 0.4, lugar.y), Armadura.Estado.CHAO)
	var paradas := {}
	for n in ligadas:
		if Vector2(n.global_position.x - lugar.x, n.global_position.z - lugar.y).length() < 150.0:
			paradas[n] = n.process_mode
			n.process_mode = Node.PROCESS_MODE_DISABLED
	await _esperar(1.0)
	var e: Espera = a.visual.espera
	Espera.ligada = true
	a._desde_golpe = 99.0
	# parado, depois de `COMECA` segundos começa uma
	var tocou := ""
	for i in roundi((Espera.COMECA + 2.0) * 60.0):
		await get_tree().physics_frame
		if e.atual != "":
			tocou = e.atual
			break
	if tocou == "":
		var apertados := []
		for acao: String in Espera.ACOES:
			if InputMap.has_action(acao) and Input.is_action_pressed(acao):
				apertados.append(acao)
		print("    sem espera: estado %d pane %s travado %s escaneando %s assento %s postura %d erguendo %.1f mirando %s golpe %.1f graça %.1f perigo %s vel %.2f apertados %s parado %.1f" % [a.estado, a.em_pane, a.travado,
			a.escaneando, a.no_assento, a.postura, a.erguendo, a.mirando_agora(), a._desde_golpe, a.graca_pane, e._perigo, _hv(), apertados, e.parado])
	# mexer o analógico corta na hora
	Input.action_press("frente")
	await get_tree().physics_frame
	await get_tree().process_frame
	var cortou := tocou != "" and e.atual == ""
	Input.action_release("frente")
	await _esperar(0.5)
	# o cochilo (parado mais de um minuto, aqui adiantado): senta e dorme; o X só acorda e levanta, sem pular
	e.parado = Espera.COCHILO_EM
	await _esperar(2.5)
	var dormiu := e.dormindo() and e.senta
	var y0 := a.global_position.y
	await _apertar("pular")
	var acordou := dormiu and not e.dormindo() and a.erguendo > 0.0
	var nao_pulou := a.estado == Armadura.Estado.CHAO and a.global_position.y < y0 + 0.2
	await _esperar(1.5)
	# um bicho a 2 m vira o alvo do olhar; a 40 m não
	var perto := Node3D.new()
	var longe := Node3D.new()
	m.add_child(perto)
	m.add_child(longe)
	perto.add_to_group("bichos")
	longe.add_to_group("bichos")
	perto.global_position = a.global_position + Vector3(2.0, 0.0, 0.0)
	longe.global_position = a.global_position + Vector3(-40.0, 0.0, 0.0)
	var acha_perto := e._bicho_perto(a) == perto
	m.remove_child(perto)
	perto.free()
	var ignora_longe := e._bicho_perto(a) != longe
	longe.queue_free()
	Espera.ligada = false
	for n: Node in paradas:
		if is_instance_valid(n):
			n.process_mode = paradas[n]
	_ok(tocou != "" and cortou and dormiu and acordou and nao_pulou and acha_perto and ignora_longe,
		"esperas: parado tocou '%s'; mexer corta (%s); o cochilo senta e dorme (%s); o X só acorda e levanta (%s), sem pular (%s); um bicho a 2 m vira alvo do olhar (%s), a 40 m não (%s)"
			% [tocou, cortou, dormiu, acordou, nao_pulou, acha_perto, ignora_longe])
	_soltar_tudo()
	a.recomecar()
	await _esperar(0.5)


## Os amigos de 2026-11-28 (doc §170): cada um dos quatro acorda pelo desafio do lugar dele (a fornalha, os
## caixotes, o gelo, os sinos) e vai morar na base; o antigo e o jardineiro não vão juntos ao canteiro de plantar;
## o cachorro vira amigo no terceiro toque; e o mural põe a foto de quem foi achado quando o robô chega perto.
func _ponto_49() -> void:
	print("amigos novos: os quatro acordam, a horta sem trombada, o cachorro e o mural")
	_soltar_tudo()
	_zerar()
	a.recomecar()
	await _esperar(0.5)
	var hora0: float = ciclo.hora
	ciclo.hora = 10.0
	var an: AmigosNovos = m.amigos_novos
	var ra: RoboAntigo = m.robo_antigo
	var acordou := {}
	an._esquentar(1.0)
	acordou["foguista"] = await _ate_acordar(ra, 2)
	for c: Node3D in an._caixotes.duplicate():
		an._quebrar_caixote(c)
	acordou["marujo"] = await _ate_acordar(ra, 3)
	for i in 2:
		an._rachar(Vector3.ZERO, 3)
	acordou["jardineiro"] = await _ate_acordar(ra, 4)
	for i in 3:
		an.tocar_sino(i)
	acordou["sanfoneiro"] = await _ate_acordar(ra, 5)
	var todos := true
	for t: String in acordou:
		todos = todos and bool(acordou[t])
	var na_base := true
	for k in range(2, 6):
		var r: AmigoRobo = ra.amigos[k]
		# perto da base (o marujo pesca no riacho, a uns 50 m dela) e com o jeito aberto na aba Corpo
		na_base = na_base and r != null and r.global_position.distance_to(BaseVale.t_base.origin) < 70.0 \
			and bool(Corpo.resgatados.get(r.tipo, false))
	# a horta: com o antigo indo para as covas, o jardineiro não vai regar; com o jardineiro regando, o antigo
	# não vai para as covas; com o canteiro livre, o antigo vai
	if not ra.achados[0]:
		ra.achar_robo(0)
		await _esperar(0.1)
		m.memorias.fechar()
		await _esperar(0.1)
	var ant: AmigoRobo = ra.amigos[0]
	var jar: AmigoRobo = ra.amigos[4]
	var regou := false
	var foi_junto := false
	var foi_livre := false
	if ant and jar and ant.lugares.has("horta"):
		ant._levantar()
		ant._andar_para((ant.lugares["horta"] as Array)[0], "horta")
		for i in 30:
			jar._levantar()
			jar._ultimo = ""
			jar._proximo_novo()
			regou = regou or jar._depois == "rega"
		jar._levantar()
		jar._rega_i = 0
		jar._andar_para((jar._ponto_rega(0) as Array)[0], "rega")
		for i in 30:
			ant._levantar()
			ant._ultimo = ""
			ant._proximo_antigo()
			foi_junto = foi_junto or ant._depois == "horta"
		jar._ir("flores")
		for i in 30:
			ant._levantar()
			ant._ultimo = ""
			ant._proximo_antigo()
			foi_livre = foi_livre or ant._depois == "horta"
	var horta_ok := ant != null and jar != null and not regou and not foi_junto and foi_livre
	# o cachorro: três toques
	var c: CachorroVoador = m.cachorro
	var lembranca_cao := c.amigo
	if not c.amigo:
		for i in CachorroVoador.TOQUES:
			c._tocar()
		lembranca_cao = m.memorias.aberta == "cachorro"
		await _esperar(0.1)
		m.memorias.fechar()
		await _esperar(0.1)
	# o mural: perto dele, as fotos dos achados aparecem uma a uma
	var mu: MuralAmigos = m.mural
	var pl := mu.placa
	var fr := pl.global_transform.basis.z.normalized()
	var perto := pl.global_position + fr * 3.0
	a.teleportar(Vector3(perto.x, BaseVale.t_base.origin.y + 0.5, perto.z), Armadura.Estado.CHAO)
	for i in 60 * 20:
		await get_tree().physics_frame
		if "foguista" in mu.vistos and "sanfoneiro" in mu.vistos and "cachorro" in mu.vistos:
			break
	var no_mural := "foguista" in mu.vistos and "marujo" in mu.vistos and "jardineiro" in mu.vistos \
		and "sanfoneiro" in mu.vistos and "cachorro" in mu.vistos
	ciclo.hora = hora0
	a.recomecar()
	await _esperar(0.5)
	_ok(todos and na_base and horta_ok and c.amigo and lembranca_cao and no_mural,
		"amigos novos: acordam pelo desafio (%s) e moram na base (%s); com o antigo nas covas o jardineiro não rega (%s), regando ele o antigo não vai (%s), livre vai (%s); o cachorro vira amigo no 3º toque (%s, lembrança %s); o mural mostra as fotos (%s: %s)"
			% [acordou, na_base, not regou, not foi_junto, foi_livre, c.amigo, lembranca_cao, no_mural, mu.vistos])


## Espera o robô `k` acordar (até a lembrança abrir) e fecha a lembrança; diz se acordou.
func _ate_acordar(ra: RoboAntigo, k: int) -> bool:
	for i in 60 * 8:
		await get_tree().physics_frame
		if ra.achados[k]:
			break
	await _esperar(0.1)
	m.memorias.fechar()
	await _esperar(0.1)
	return ra.achados[k]
