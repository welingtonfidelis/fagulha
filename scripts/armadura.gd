class_name Armadura
extends CharacterBody3D
## A armadura de 2,6 m: anda, corre, pula, dá pulo duplo, esquiva, decola, voa, dá arrancada, plana,
## mergulha, paira mirando, solta e pousa.
## O voo é uma física de planador com motor: a gravidade age sempre, a velocidade gira para o nariz
## (sustentação), o motor empurra até a velocidade alvo e o arrasto segura o mergulho perto de 70 m/s.
## Os números ficam em Ajustes.

enum Estado { CHAO, AR, DECOLAGEM, VOO, PLANAR, POUSO, PAIRAR, FREAR, NADO }
const NOMES := ["chão", "no ar", "decolagem", "voo", "planando", "pouso", "pairando", "freando", "nadando"]

signal estado_mudou(novo: int)
signal superaqueceu
signal banho  # atravessou uma cachoeira
signal religou
signal entrou_pane
signal saiu_pane
signal voltou_base  # no meio da pane, com a tela escura: acabou de reaparecer na base

## Porte do corpo: 1,0 é a armadura de 2,6 m; o robô pequeno do vale usa 0,48 (1,2 m). O mapa define
## antes de criar a armadura. Mexe na cápsula de colisão e a câmera lê para chegar mais perto.
static var porte := 1.0
## Chuva (0 a 1), definida pelo ciclo do dia: ajuda a esfriar o motor.
static var vel_chao := 1.0  # robô pequeno anda e corre mais devagar (a passada é curta)
## No vale o andar e o correr têm velocidade própria (0: vale a de `Ajustes` vezes `vel_chao`). Desde
## 2026-11-19: 3,0 e 7,5 m/s (eram 2,1 e 6,3).
## Sentar saiu do jogo em 2026-11-19; a lógica fica, desligada, até haver outra coisa para "aproveitar a vista".
static var pode_sentar := false
static var vel_andar := 0.0
static var vel_correr := 0.0


static func andar() -> float:
	return vel_andar if vel_andar > 0.0 else Ajustes.ANDAR * vel_chao


static func correr() -> float:
	return vel_correr if vel_correr > 0.0 else Ajustes.CORRER * vel_chao

static var chuva := 0.0

var estado := Estado.CHAO
var calor := 0.0
var superaquecido := false
var arrancada := false  # efetiva neste quadro (para HUD, visual e câmera)
var na_agua := false  # esfriando por rasante ou dentro d'água
var dir_voo := Vector3.FORWARD  # para onde o nariz aponta no voo
var tremor := 0.0  # a câmera lê e treme
var giro_lateral := 0.0  # rad/s do nariz no plano (para inclinar o corpo e a câmera)
var mirando := false  # L2 no chão ou pairando
var esquivando := 0.0  # tempo que falta da esquiva (o visual e a câmera leem)
var esquiva_dir := Vector3.ZERO
## Manobras no ar com o círculo (2026-11-18): no voo, um giro de caça (com direção, desloca para aquele
## lado); pairando, um tranco lateral. O visual lê `manobra` (tempo que falta) e `manobra_lado`.
const MANOBRA_TEMPO := 0.55
const MANOBRA_PICO := 0.34  # s em que o empurrão de lado da esquiva no voo vale inteiro; depois freia forte
const MANOBRA_VEL := 24.0  # m/s do empurrão de lado
var manobra := 0.0
var manobra_lado := 1.0
var manobras := 0  # quantas fez (testes)
var saidas_da_agua := 0  # impulsos para fora d'água que já saem voando (testes)
var boiando := false  # na superfície, parado ou devagar: de pé, com os ombros fora d'água
var resfriado := 0.0  # segundos que faltam do aviso de "resfriado" no medidor (mergulho, cachoeira)
var mergulhos_frios := 0  # mergulhos que zeraram o calor (testes)
var _nado_solto := 0.0
var _x_agua := 0.0  # há quanto tempo o X está segurado dentro d'água
var cachoeiras := 0  # quantas vezes atravessou uma queda d'água e zerou o calor (testes)
var _na_queda := false
var _manobra_espera := 0.0
var _manobra_vel := Vector3.ZERO  # empurrão de lado, somado só na hora de andar
var _manobra_pico := 0.0
var _fora_dagua := 0.0  # acabou de disparar para fora d'água: por um instante sobe reto e não volta a nadar
var impulso := 0.0  # brilho rápido dos propulsores (pulo duplo, esquiva)
var tem_marcador := false
var marcador := Vector3.ZERO
var alvo_mira := Vector3.ZERO  # onde a mira bate (para a distância na tela)
var alvo_mira_ok := false
var pouso_forca := 0.0  # 0 pouso comum, 0,5 queda com estilo leve, 1 pouso de herói (o visual e os efeitos leem)
var clarao_tiro := 0.0  # brilho rápido do jato da mão direita a cada disparo
var atirando_e := 0.0  # o mesmo para o braço esquerdo (tiro duplo)
var atirando := 0.0  # tempo desde o último tiro (o visual aponta o braço mesmo sem mirar)
## Tempo desde o último lançamento dos ombros (granada, míssil): o corpo vira para a mira, mas o braço fica
## parado e a mão não dá lugar à arma do punho (os lançadores são nos ombros; pedido do usuário, 2026-11-23).
var lancando := 0.0
var mergulhando := false  # mergulho com impacto em andamento (o visual lê)
var base := Vector3.INF  # onde reaparece depois do curto (o mapa define; sem base, religa onde caiu)
var caido := false  # caiu por superaquecer: não religa nem paira até tocar o chão
var _ignicao := 0.0  # pausa curta ao ligar os jatos no ar, antes do empurrão
signal golpe_chao(onde: Vector3)
signal levou_golpe
var acelerador := 0.0  # no voo: -1 segurando, 0 cruzeiro, 1 acelerando (analógico esquerdo)
var inclinar := 0.0  # no voo: analógico esquerdo de lado, suavizado (o visual e a câmera inclinam)
var postura := 0  # no chão: 0 de pé, 1 abaixado, 2 sentado (o visual e a câmera leem)
var _abaixar_seg := false  # o botão de abaixar segue apertado desde que abaixou
var _abaixar_t := 0.0
var erguendo := 0.0  # tempo que falta para acabar de levantar de sentado (o visual lê; não anda nesse tempo)
var _pulo_seg := -1.0  # há quanto tempo o pulo está segurado desde o aperto (-1: soltou)
var _decola_y := 0.0  # de onde a decolagem começou
var travado := false  # a oficina da base conduz o robô (não anda, não cai, não esquenta)
var escaneando := false  # scanner aberto: primeira pessoa, sem tiro
var _planar_seg := -1.0  # há quanto tempo o botão de planar está segurado (-1: não está)
var _planar_botao := "voar"
var escudo_t := 0.0  # tempo que falta para o escudo de energia recarregar (0: pronto)
var escudo_cargas := Arsenal.ESCUDO_CARGAS  # acertos que o escudo ainda engole antes de quebrar (a pista põe o do degrau)
var _escudo_sossego := 0.0  # tempo desde o último acerto no escudo (gasto em parte, ele se enche de novo)
var escudos_gastos := 0  # testes
var jato_cortado := false  # um lugar onde os jatos não funcionam (a maresia do ninho da ave): com asas, o robô plana
var calor_extra := 0.0  # %/s que o lugar soma ao motor (o ar quente da torre da Fundição); só o MastroRadio escreve
# o ar do lugar (doc §137.11), lido do mapa a cada quadro da física; a Hud e o visual leem
var frio := 0.0  # 0 a 1: o frio da Montanha do Degelo segura o calor que sobe
var quente := 0.0  # 0 a 1: o ar quente da bacia das fontes apressa o calor que sobe
var vapor := 0.0  # 0 a 1: o vapor de uma poça quente logo abaixo (nada esfria e ainda soma calor)
var na_fonte := 0.0  # a força da fonte quente em cuja água (ou rente a ela) o robô está; 0 fora delas
## Lugares de sentar (sofá, poltrona, bancos da fogueira): [posição da bacia, frente, saída], no mundo.
## Quem monta o cenário enche a lista (`BaseLar.assento_em`).
static var assentos: Array = []
const ASSENTO_PERTO := 1.7
var convite_outro := false  # outra coisa perto pede o triângulo (o rádio da base): o sentar espera
var no_assento := false  # sentado num móvel: parado ali até andar ou apertar algo
var assento_yaw := 0.0  # para onde o corpo vira (o visual lê)
## Sentar num móvel tem três fases (o visual lê as duas): 0 sentando, 1 sentado, 2 levantando; `assento_p`
## vai de 0 a 1 dentro da fase de sentar ou de levantar.
var assento_fase := 1
var assento_p := 1.0
const SENTAR_TEMPO := 0.8
const LEVANTAR_TEMPO := 0.75
var _assento_de := Vector3.ZERO
var sentadas := 0  # vezes em que sentou num móvel (testes)
var _assento: Array = []
var contemplando := false  # apreciando a vista: a câmera sai de trás do robô e a tela fica limpa
var vistas := 0  # quantas vezes entrou nisso (testes)
var espada_t := 0.0  # tempo que falta do golpe de espada (o visual balança o braço e acende a lâmina)
var espada_lado := 1.0  # +1 da esquerda para a direita, -1 ao contrário
var luz_ligada := false  # a luz do peito (melhoria), ligada pelo jogador
var nado_rapido := false  # nadando com os jatos abertos (o visual e os efeitos leem)
var nados := 0  # quantas vezes entrou a nadar (testes)
# a física anda a 60 por segundo e a tela não: o corpo e a câmera aparecem entre os dois últimos passos,
# senão o robô dava trancos para a frente e para trás no voo
var _pos_ant := Vector3.ZERO
var _pos_fis := Vector3.ZERO
var _corte := true  # teleporte: não há de onde suavizar
var _frear_tempo := 0.0  # quanto dura a freada antes de os jatos desligarem
var _pairar_travado := false  # desligou o voo parado com o L2 ainda apertado: só volta a pairar apertando de novo
## O golpe ou a esquiva tirou o robô do chão (ladeira abaixo ele fica mais tempo no ar): o L2 que já estava
## segurado para mirar não liga o voo parado, só um aperto novo (pedido do usuário, 2026-11-23; doc §156).
var _ar_sem_querer := false
var _desde_golpe := 9.0
var _solto := false  # motor desligado ou travado no voo: cai pesado até pousar ou religar
var golpes := 0  # quantos golpes de máquina levou (testes)
var avaria := 0  # acertos acumulados; saram com o tempo
var _dano_frac := 0.0  # pedaço de acerto das balas, até somar um inteiro
var em_pane := false  # desligado por excesso de acertos (o visual, a tela e as máquinas leem)
var graca_pane := 0.0  # depois de religar, as máquinas não o enxergam por este tempo
var panes := 0
var _avaria_tempo := 0.0
var _pane_t := 0.0
var _pane_volta := Vector3.INF  # para onde o robô vai no meio da pane, se não houver lugar seguro (a base)
var _pane_de := Vector3.INF  # perto de onde procurar o lugar seguro (pane no mar: a praia); INF = onde ele caiu
## Desde 2026-11-21 o drone não leva mais o robô para a base: deixa a uns 100 m de onde ele desligou, num chão
## seguro (LugarSeguro). Quem cria passa a busca (recebe o ponto, devolve o lugar ou INF); sem ela, vai à base.
var achar_resgate := Callable()
var resgatado_em := Vector3.INF  # onde o drone deixou o robô na última pane (testes e fotos)
var queda_altura := 0.0  # metros caídos no último pouso

var camera: CameraVoo
var ilha: Ilha
var visual: ArmaduraVisual
var ponto_inicio := Vector3.ZERO
var yaw_inicio := 0.0

var _tempo_estado := 0.0
var _tempo_super := 0.0
var _segurando := 0.0
var _pulo_vivo := false
var _correr_alt := false
const ANALOGICO_CHEIO := 0.93  # daqui para cima o analógico esquerdo conta como "até o fim"
static var analogico_teste := Vector2.INF  # os testes fingem o analógico por aqui
var convite_assento := ""  # o convite do HUD perto de um lugar de sentar ("{agir}  sentar")
var _x_seg := -1.0  # freando ou parado no ar: há quanto tempo o X está segurado (-1: não está)
var freadas := 0  # testes: quantas vezes o X no voo freou para parar no ar
var _arrancada_alt := false
var _fora_chao := 0.0
var _pulo_guardado := 0.0  # apertou o pulo um instante antes de tocar o chão: pula ao pousar (não gasta o pulo duplo)
var pulos_guardados := 0  # testes
var _pouso_tempo := 0.0
var _yaw_ultimo := 0.0
var _duplo_usado := false
var _origem_chao := false  # o pulo segurado veio do chão (decola) ou do ar (liga o voo)
var _esquiva_espera := 0.0
var _esquiva_ar_usada := false
var _graca := 0.0  # tempo restante em que o voo recém-decolado não desce
var _religa_rapido := false  # caiu por superaquecer e já esfriou: X religa na hora
var _pico_y := 0.0  # ponto mais alto desde que saiu do chão ou do voo (mede a queda)


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.5
	var forma := CapsuleShape3D.new()
	forma.radius = maxf(0.26, 0.5 * porte)
	forma.height = 2.5 * porte
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = Vector3(0, 1.28 * porte, 0)
	add_child(cs)
	visual = ArmaduraVisual.new()
	visual.name = "Visual"
	add_child(visual)


## Troca o modelo do robô (o novo ou o anterior): só o visual muda; as melhorias são vestidas de novo.
func trocar_modelo(caminho: String) -> void:
	if ArmaduraVisual.MODELO == caminho and visual != null:
		return
	ArmaduraVisual.MODELO = caminho
	var giro := 0.0
	if visual:
		giro = visual.rotation.y
		remove_child(visual)
		visual.queue_free()
	visual = ArmaduraVisual.new()
	visual.name = "Visual"
	add_child(visual)
	visual.rotation.y = giro


func em_voo() -> bool:
	return estado == Estado.VOO or estado == Estado.PLANAR or estado == Estado.DECOLAGEM


func motor_ligado() -> bool:
	return estado == Estado.VOO or estado == Estado.DECOLAGEM or estado == Estado.PAIRAR or estado == Estado.FREAR


func mirando_agora() -> bool:
	return mirando and (estado == Estado.CHAO or estado == Estado.PAIRAR)


## Chegando ao chão (voando baixo e descendo, ou caindo): o visual arma as pernas para o pouso.
func chegando_ao_chao() -> bool:
	if not (em_voo() or estado == Estado.AR or estado == Estado.PAIRAR):
		return false
	return velocity.y < -1.0 and altura_do_chao() < 1.2 + absf(velocity.y) * 0.22


func nome_estado() -> String:
	return NOMES[estado]


func altura_do_chao() -> float:
	return global_position.y - ilha.altura(global_position.x, global_position.z)


var golpe_de := Vector3.ZERO  # para onde o último acerto empurrou (do atacante para o robô)
var golpe_n := 0  # acertos recebidos, contando os do escudo (o HUD vê quando muda)
var golpe_no_escudo := false

## Para os testes e as fotos: põe a armadura num lugar, num estado e com uma velocidade.
## Golpe de uma máquina: empurra e esquenta. Com Ajustes.PANE_GOLPES acertos seguidos o robô entra em pane:
## desliga, o dia avança e ele religa no mesmo lugar (não há vida nem morte). Os acertos saram com o tempo.
## `dano` é quanto do acerto conta: 1 para um golpe ou um míssil, uma fração para uma bala (três balas valem
## um acerto).
func levar_golpe(direcao: Vector3, forca: float, dano := 1.0) -> void:
	if em_pane or graca_pane > 0.0:
		return
	# o HUD mostra de que lado veio (uma seta vermelha; azul se o escudo engoliu)
	golpe_de = direcao
	golpe_n += 1
	golpe_no_escudo = Arsenal.tem("escudo") and escudo_t <= 0.0
	# o escudo de energia (fabricável) engole três acertos (eram um; pedido do usuário, 2026-11-20) e, quebrado,
	# leva um tempo para recarregar
	if Arsenal.tem("escudo") and escudo_t <= 0.0:
		escudo_cargas -= 1
		_escudo_sossego = 0.0
		if escudo_cargas <= 0:
			escudo_t = Arsenal.ESCUDO_RECARGA
		escudos_gastos += 1
		tremor = maxf(tremor, 0.25)
		velocity += direcao.normalized() * forca * 0.3
		return
	velocity += direcao.normalized() * forca + Vector3(0, forca * 0.35, 0)
	_desde_golpe = 0.0
	calor = minf(100.0, calor + Ajustes.GOLPE_CALOR * dano)
	tremor = maxf(tremor, 0.3 + 0.5 * minf(dano, 1.0))
	golpes += 1
	levou_golpe.emit()
	_dano_frac += dano
	while _dano_frac >= 0.999:
		_dano_frac -= 1.0
		avaria += 1
	_avaria_tempo = Ajustes.AVARIA_SARA
	if avaria >= Arsenal.golpes_pane():
		_dano_frac = 0.0
		em_pane = true
		_pane_t = 0.0
		_pane_volta = base
		_pane_de = Vector3.INF
		if estado != Estado.CHAO:
			_mudar(Estado.AR)
		entrou_pane.emit()


## Pane sem golpe (longe demais no mar): desliga e, com a tela já escura, o drone o deixa em terra firme perto
## de `volta` (a praia mais perto).
func pane_forcada(volta: Vector3) -> void:
	if em_pane:
		return
	em_pane = true
	_pane_t = 0.0
	_pane_volta = base if base.is_finite() else volta
	_pane_de = volta
	if estado != Estado.CHAO:
		_mudar(Estado.AR)
	entrou_pane.emit()


## Laço do robô desligado: só cai e espera. Devolve true enquanto a pane durar.
func _pane(delta: float) -> bool:
	graca_pane = maxf(0.0, graca_pane - delta)
	if (avaria > 0 or _dano_frac > 0.0) and not em_pane:
		_avaria_tempo -= delta
		if _avaria_tempo <= 0.0:
			# sara um acerto inteiro; sem nenhum inteiro, some o pedaço que as balas deixaram (ele ficava para
			# sempre, e as marcas de vida não sumiam da tela)
			if avaria > 0:
				avaria -= 1
			else:
				_dano_frac = 0.0
			_avaria_tempo = Ajustes.AVARIA_SARA
	if not em_pane:
		return false
	postura = 0
	_pane_t += delta
	if _pane_volta.is_finite() and _pane_t >= Ajustes.PANE_VOLTA:
		# a tela já escureceu: o drone deixa o robô num chão seguro a uns 100 m dali (sem lugar, na base)
		var perto := _pane_de if _pane_de.is_finite() else global_position
		var lugar: Vector3 = achar_resgate.call(perto) if achar_resgate.is_valid() else Vector3.INF
		var na_base := not lugar.is_finite()
		global_position = _pane_volta if na_base else lugar
		_corte = true
		velocity = Vector3.ZERO
		_pane_volta = Vector3.INF
		_pane_de = Vector3.INF
		_pico_y = global_position.y
		resgatado_em = global_position
		if camera:
			if na_base and base.is_finite():
				camera.yaw = yaw_inicio
			camera.pitch = -0.12
		_mudar(Estado.AR)
		voltou_base.emit()
	velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
	velocity.y -= Ajustes.GRAVIDADE * delta
	move_and_slide()
	if is_on_floor() and estado != Estado.CHAO:
		_mudar(Estado.CHAO)
	if _pane_t >= Ajustes.PANE_TEMPO and is_on_floor() and not _pane_volta.is_finite():
		em_pane = false
		avaria = 0
		calor = 0.0
		superaquecido = false
		graca_pane = Ajustes.PANE_GRACA
		panes += 1
		saiu_pane.emit()
	return true


## Onde o robô aparece neste quadro: entre os dois últimos passos da física.
func pos_suave() -> Vector3:
	if _corte:
		return global_position
	return _pos_ant.lerp(_pos_fis, Engine.get_physics_interpolation_fraction()) + Vector3(0, _degrau_y, 0)


var degraus := 0  # quantos degraus subiu (testes)
var _querer_andar := Vector3.ZERO  # a direção que o jogador pede no chão
var _degrau_y := 0.0  # depois de subir um degrau o corpo desenhado alcança o de verdade aos poucos


## Andando no chão contra um desnível baixo (até Ajustes.DEGRAU), sobe nele como numa escada: confere se
## há obstáculo à frente, se cabe por cima e se lá em cima há piso em que dá para ficar de pé.
func _subir_degrau(delta: float) -> void:
	if estado != Estado.CHAO or not is_on_floor() or em_pane:
		return
	# para onde o jogador quer ir, e não a velocidade: encostado no degrau a velocidade já era zero, e o
	# robô ficava travado diante de beiras de 30 cm (visto pelo usuário na base, 2026-11-20)
	var h := Vector3(velocity.x, 0, velocity.z)
	if _querer_andar.length() > 0.3:
		h = _querer_andar.normalized() * maxf(h.length(), Armadura.andar())
	if h.length() < 0.6:
		return
	var frente := h.normalized() * maxf(h.length() * delta, 0.16)
	var t0 := global_transform
	var bate := KinematicCollision3D.new()
	if not test_move(t0, frente, bate):
		return
	# uma ladeira não é degrau: correndo depressa morro acima (logo depois de pousar do voo) cada quadro
	# contava como um degrau, o desconto do desenho acumulava e o robô afundava no chão por uns segundos,
	# subindo devagar depois (visto pelo usuário em 2026-11-18). Degrau é só o que barra de frente.
	if bate.get_normal().y > 0.45:
		return
	if test_move(t0, Vector3(0, Ajustes.DEGRAU, 0)):
		return
	var em_cima := t0.translated(Vector3(0, Ajustes.DEGRAU, 0))
	if test_move(em_cima, frente):
		return
	var la := em_cima.translated(frente)
	var col := KinematicCollision3D.new()
	if not test_move(la, Vector3(0, -Ajustes.DEGRAU, 0), col):
		return
	if col.get_normal().y < cos(floor_max_angle):
		return
	var sobe := Ajustes.DEGRAU + col.get_travel().y
	if sobe < 0.06:
		return
	global_position = la.origin + col.get_travel()
	_degrau_y = maxf(_degrau_y - sobe, -Ajustes.DEGRAU * 1.5)  # nunca mais que um degrau e meio de atraso
	degraus += 1


func teleportar(pos: Vector3, novo: int, vel := Vector3.ZERO) -> void:
	global_position = pos
	no_assento = false
	_fora_dagua = 0.0
	manobra = 0.0
	_manobra_vel = Vector3.ZERO
	_corte = true
	_pulo_seg = -1.0
	velocity = vel
	if vel.length() > 0.5:
		dir_voo = vel.normalized()
	elif camera:
		dir_voo = camera.mira()
	_mudar(novo)
	_pulo_vivo = false
	_arrancada_alt = false
	_correr_alt = false
	esquivando = 0.0
	if ilha:
		ilha.atualizar_colisao_arvores(pos, true)


func recomecar() -> void:
	# saindo no meio de uma pane (Voltar à base na pausa): avisa quem escureceu a tela e quem segurava o robô,
	# senão a tela ficava preta até a pane seguinte
	var estava_em_pane := em_pane
	em_pane = false
	_pane_volta = Vector3.INF
	avaria = 0
	calor = 0.0
	superaquecido = false
	teleportar(ponto_inicio, Estado.CHAO)
	if camera:
		camera.yaw = yaw_inicio
		camera.pitch = -0.12
	if estava_em_pane:
		saiu_pane.emit()


func _mudar(novo: int) -> void:
	if novo == estado:
		return
	estado = novo
	_tempo_estado = 0.0
	floor_snap_length = 0.5 if (novo == Estado.CHAO or novo == Estado.POUSO) else 0.0
	mergulhando = false
	if novo != Estado.FREAR and novo != Estado.PAIRAR:
		_x_seg = -1.0
	if novo != Estado.AR:
		_origem_chao = false  # só o pulo do chão (e o duplo logo depois) conta como saído do chão
		_ar_sem_querer = false
	if novo != Estado.CHAO:
		postura = 0
		_abaixar_seg = false
		erguendo = 0.0
	if novo != Estado.VOO:
		_arrancada_alt = false
		acelerador = 0.0
		inclinar = 0.0
		if novo != Estado.DECOLAGEM:
			_graca = 0.0
	if novo == Estado.CHAO or novo == Estado.POUSO:
		caido = false
	if novo == Estado.CHAO or novo == Estado.VOO or novo == Estado.PAIRAR:
		_religa_rapido = false
		_duplo_usado = false
		_esquiva_ar_usada = false
	estado_mudou.emit(novo)


func _physics_process(delta: float) -> void:
	_passo(delta)
	_pos_ant = global_position if _corte else _pos_fis
	_pos_fis = global_position
	_corte = false


func _passo(delta: float) -> void:
	_tempo_estado += delta
	convite_assento = ""
	if _pane(delta):
		return
	if escudo_t > 0.0:
		escudo_t = maxf(0.0, escudo_t - delta)
		if escudo_t <= 0.0:
			escudo_cargas = Arsenal.escudo_cargas()
	elif escudo_cargas > Arsenal.escudo_cargas():
		escudo_cargas = Arsenal.escudo_cargas()  # o escudo novo segura 1 (o valor inicial é o máximo)
	elif escudo_cargas < Arsenal.escudo_cargas():
		_escudo_sossego += delta
		if _escudo_sossego >= Arsenal.ESCUDO_RECARGA:
			escudo_cargas = Arsenal.escudo_cargas()
	if travado:
		return
	if no_assento:
		_passo_assento(delta)
		return
	# cochilando sentado (a `Espera`): o primeiro botão só acorda, e o robô levanta pelo `erguendo` (o X não pula)
	if visual and visual.espera and visual.espera.dormindo() and Espera.botao_agora():
		visual.espera.acordar(self)
		velocity = Vector3(0.0, minf(velocity.y, 0.0), 0.0)
		move_and_slide()
		return
	if Input.is_action_just_pressed("luz") and Melhorias.tem("farol"):
		luz_ligada = not luz_ligada
	var mira := camera.mira() if camera else -global_basis.z
	var mov := Input.get_vector("esquerda", "direita", "frente", "tras")
	# no tiro duplo o L2 é o gatilho do braço esquerdo: não mira
	mirando = Input.is_action_pressed("mirar") and not (Arsenal.modo == "duplo" and Arsenal.tem_arma("duplo"))
	_esquiva_espera = maxf(0.0, _esquiva_espera - delta)
	_desde_golpe += delta
	_manobra_espera = maxf(0.0, _manobra_espera - delta)
	_fora_dagua = maxf(0.0, _fora_dagua - delta)
	resfriado = maxf(0.0, resfriado - delta)
	manobra = maxf(0.0, manobra - delta)
	# a esquiva no voo: um pico brusco de velocidade lateral que vale inteiro por um instante e depois é freado
	# forte, para o robô assentar de volta no eixo do voo sem escorregar (antes o empurrão só ia morrendo devagar)
	_manobra_pico = maxf(0.0, _manobra_pico - delta)
	if _manobra_pico <= 0.0:
		_manobra_vel = _manobra_vel * exp(-14.0 * delta) if _manobra_vel.length() > 0.5 else Vector3.ZERO
	impulso = maxf(0.0, impulso - delta * 3.0)
	atirando = maxf(0.0, atirando - delta)
	atirando_e = maxf(0.0, atirando_e - delta)
	lancando = maxf(0.0, lancando - delta)
	espada_t = maxf(0.0, espada_t - delta)
	clarao_tiro = maxf(0.0, clarao_tiro - delta * 5.0)
	if ilha:
		ilha.atualizar_colisao_arvores(global_position)
	_entrar_no_nado()
	match estado:
		Estado.CHAO, Estado.POUSO:
			_chao(delta, mov)
		Estado.AR:
			_ar(delta, mov, mira)
		Estado.DECOLAGEM:
			_decolagem(delta, mira)
		Estado.VOO, Estado.PLANAR:
			_voo(delta, mov, mira)
		Estado.PAIRAR:
			_pairar(delta, mov, mira)
		Estado.FREAR:
			_frear(delta, mov, mira)
		Estado.NADO:
			_nado(delta, mov)
	if _fora_dagua > 0.35 and estado == Estado.VOO:
		velocity.y = maxf(velocity.y, 10.0)  # o impulso da saída da água leva o robô para cima da superfície
	_esquiva_aplicar(delta)
	_subir_degrau(delta)
	_degrau_y = move_toward(_degrau_y, 0.0, delta * 2.6)
	var antes := velocity
	velocity += _manobra_vel
	move_and_slide()
	velocity -= _manobra_vel
	_depois_de_mover(antes)
	_agua_e_calor(delta)
	tremor = maxf(0.0, tremor - delta * 1.5)
	# giro do nariz no plano, para inclinar nas curvas
	var yaw_agora := atan2(-dir_voo.x, -dir_voo.z)
	giro_lateral = lerpf(giro_lateral, wrapf(yaw_agora - _yaw_ultimo, -PI, PI) / delta, 1.0 - exp(-6.0 * delta))
	_yaw_ultimo = yaw_agora
	# (o limite do mar segura o robô bem antes; isto é só a rede de baixo. Eram 3 km, mas a terra nova vai
	# até uns 5,5 km do meio)
	if global_position.y < -40.0 or Vector2(global_position.x, global_position.z).length() > 7500.0:
		recomecar()
	_mira_e_marcador()


func _plano_camera() -> Basis:
	return camera.basis_plano() if camera else Basis.IDENTITY


# ---------------------------------------------------------------- chão e pulo

func _chao(delta: float, mov: Vector2) -> void:
	# a ação de alternar a corrida ficou sem botão (era o L3); o analógico até o fim e o Shift correm
	var quieto := Vector2(velocity.x, velocity.z).length() < 1.2
	if Input.is_action_just_pressed("correr_alternar"):
		_correr_alt = not _correr_alt
	if mov.length() < 0.15:
		_correr_alt = false
	# correr: empurrar o analógico até o fim (2026-11-20) ou o Shift
	var correr := Input.is_action_pressed("correr") or _correr_alt or analogico().length() > ANALOGICO_CHEIO
	var postura_antes := postura
	erguendo = maxf(0.0, erguendo - delta)
	_abaixar(delta, mov, correr, quieto)
	var dir := _plano_camera() * Vector3(mov.x, 0.0, mov.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	_querer_andar = dir
	var vmax := Armadura.correr() if correr else Armadura.andar()
	if mirando:
		vmax = Ajustes.ANDAR_MIRANDO * vel_chao
	if postura == 1:
		vmax = minf(vmax, Ajustes.ANDAR_ABAIXADO * vel_chao)
	elif postura == 2 or erguendo > 0.0:
		vmax = 0.0
	if na_agua:
		vmax *= 0.5
	if estado == Estado.POUSO:
		vmax *= 0.25
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if esquivando > 0.0:
		hv *= exp(-Ajustes.ESQUIVA_FREIO * delta)  # no arranque de jato o robô só desliza e perde força
	else:
		# ganhar velocidade leva um instante; parar e inverter é mais firme
		var acelera := dir.length() > 0.1 and hv.dot(dir) >= -0.1 and hv.length() <= vmax + 0.5
		hv = hv.move_toward(dir * vmax, (Ajustes.ACEL_CHAO if acelera else Ajustes.FREIO_CHAO) * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	velocity.y -= Ajustes.GRAVIDADE * delta
	if estado == Estado.POUSO and _tempo_estado >= _pouso_tempo:
		_mudar(Estado.CHAO)
	if estado == Estado.CHAO and postura == 2 and Input.is_action_just_pressed("pular"):
		postura = 0  # sentado, o X só levanta
	elif estado == Estado.CHAO and (Input.is_action_just_pressed("pular") or _pulo_guardado > 0.0) and erguendo <= 0.0:
		if _pulo_guardado > 0.0:
			pulos_guardados += 1
		_pulo_guardado = 0.0
		velocity.y = Ajustes.PULO * Melhorias.pulo()
		_origem_chao = true
		_segurando = 0.0
		_pulo_seg = 0.0
		_mudar(Estado.AR)
		_pulo_vivo = true
	elif estado == Estado.CHAO and Input.is_action_just_pressed("soltar"):
		postura = 0
		_tentar_esquiva(mov)
	# levantar de sentado leva um instante (o visual encolhe as pernas, apoia e sobe)
	if postura_antes == 2 and postura == 0 and estado == Estado.CHAO and esquivando <= 0.0:
		erguendo = Ajustes.ERGUER_TEMPO
	elif postura != 0 or esquivando > 0.0:
		erguendo = 0.0


## O analógico esquerdo do controle, sem o teclado (x: direita, y: para trás). Serve para o que depende de
## quanto ele está inclinado: correr, nadar rápido e parar no ar.
func analogico() -> Vector2:
	if analogico_teste.is_finite():
		return analogico_teste
	var melhor := Vector2.ZERO
	for id: int in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(id, JOY_AXIS_LEFT_X), Input.get_joy_axis(id, JOY_AXIS_LEFT_Y))
		if v.length() > melhor.length():
			melhor = v
	return melhor


## O lugar de sentar vago mais perto do robô (lista vazia: nenhum ao alcance). O que tem um robozinho sentado
## fica de fora, e o robô senta no próximo vago (no outro lado do sofá; doc §157).
## O assento `p` tem alguém: um robozinho jogando (`MiniRobos`) ou o robô antigo no banco da fogueira
## (`AmigoRobo`). Antes só os robozinhos contavam, e o robô sentava em cima do antigo (doc §163).
func assento_tomado(p: Vector3) -> bool:
	return MiniRobos.lugar_ocupado(p) or (is_inside_tree() and AmigoRobo.assento_tomado(get_tree(), p))


func assento_perto() -> Array:
	var melhor: Array = []
	var md := ASSENTO_PERTO
	var tomado := false  # um assento ao alcance tem robozinho: o vago do lado pode estar um pouco mais longe
	for lugar: Array in assentos:
		var p: Vector3 = lugar[0]
		var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
		if d < ASSENTO_PERTO and absf(p.y - global_position.y) < 1.6 and assento_tomado(p):
			tomado = true
	if tomado:
		md = ASSENTO_PERTO + 1.0
	for lugar: Array in assentos:
		var p: Vector3 = lugar[0]
		var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
		if d < md and absf(p.y - global_position.y) < 1.6 and not assento_tomado(p):
			md = d
			melhor = lugar
	return melhor


## Onde a bacia do robô apoia, sentado num móvel (INF: não está sentado).
func assento_atual() -> Vector3:
	return _assento[0] if no_assento and not _assento.is_empty() else Vector3.INF


func _sentar_em(lugar: Array) -> void:
	_assento = lugar
	no_assento = true
	sentadas += 1
	_assento_t = 0.0
	var f: Vector3 = lugar[1]
	assento_yaw = atan2(-f.x, -f.z)
	velocity = Vector3.ZERO
	postura = 2
	erguendo = 0.0
	assento_fase = 0
	assento_p = 0.0
	_assento_de = global_position


## Sentado num móvel. Sentando, o robô chega à frente do móvel já de costas para ele, dobra os joelhos e
## leva a bacia para trás até o assento; depois fica ali até andar ou apertar qualquer ação. Levantando,
## joga o tronco à frente, empurra com as pernas e sai para a frente do móvel, de pé no chão.
func _passo_assento(delta: float) -> void:
	velocity = Vector3.ZERO
	postura = 2
	calor = maxf(0.0, calor - 12.0 * delta)
	_assento_t += delta
	var p: Vector3 = _assento[0]
	var fora: Vector3 = _assento[2]
	match assento_fase:
		0:
			assento_p = minf(1.0, _assento_t / SENTAR_TEMPO)
			var chega := smoothstep(0.0, 0.4, assento_p)
			var desce := smoothstep(0.3, 1.0, assento_p)
			var de_pe := _assento_de.lerp(Vector3(fora.x, _assento_de.y, fora.z), chega)
			global_position = de_pe.lerp(p, desce)
			if assento_p >= 1.0:
				assento_fase = 1
				_assento_t = 0.0
		1:
			var mov := Input.get_vector("esquerda", "direita", "frente", "tras")
			var sai := mov.length() > 0.3 or em_pane or escaneando
			for acao: String in ["sentar", "pular", "soltar", "atirar", "mirar", "espada", "correr", "agir", "voar"]:
				if InputMap.has_action(acao) and Input.is_action_just_pressed(acao) and _tempo_estado > 0.0 and _assento_t > 0.3:
					sai = true
			if sai:
				assento_fase = 2
				assento_p = 0.0
				_assento_t = 0.0
				return
			global_position = global_position.lerp(p, 1.0 - exp(-9.0 * delta))
		2:
			assento_p = minf(1.0, _assento_t / LEVANTAR_TEMPO)
			global_position = p.lerp(fora, smoothstep(0.2, 0.9, assento_p))
			if assento_p >= 1.0 or em_pane:
				no_assento = false
				contemplando = false
				postura = 0
				erguendo = 0.0
				_assento_t = 0.0
				assento_fase = 1
				assento_p = 1.0
				teleportar(fora, Estado.CHAO)


var _assento_t := 0.0


## Sentar (seta para a esquerda / Ctrl): um toque senta, parado; outro toque, mexer o analógico ou apertar o
## X levanta. Correr sempre levanta. (Agachar saiu: não tinha uso no jogo.)
func _abaixar(delta: float, mov: Vector2, correr: bool, quieto: bool) -> void:
	if estado != Estado.CHAO or esquivando > 0.0:
		contemplando = false
		postura = 0
		_abaixar_seg = false
		return
	# sentar num móvel (sofá, poltrona, bancos da fogueira): perto dele, o triângulo (agir) senta; outro
	# toque, andar ou qualquer ação levanta (2026-11-20, pedido do usuário; antes era a seta de apreciar a vista)
	if not em_pane and not travado and not escaneando and not mirando_agora() and not contemplando:
		var lugar := [] if convite_outro else assento_perto()
		if not lugar.is_empty():
			convite_assento = "{agir}  sentar"
			if Input.is_action_just_pressed("agir"):
				_sentar_em(lugar)
				return
	# sentar é um toque na seta para a esquerda (Ctrl), parado; outro toque levanta. Agachar saiu do jogo
	# (sentar saiu do jogo em 2026-11-19; desligado por `pode_sentar`)
	if not pode_sentar:
		postura = 0
		# no lugar do sentar: apreciar a vista. Um toque, parado, e a câmera sai de trás do robô para o jogador
		# olhar a paisagem; outro toque, andar ou qualquer ação volta ao jogo
		if contemplando:
			var sai := mov.length() > 0.3 or em_pane or travado or escaneando
			# o triângulo não sai: apreciando a vista ele tira foto (Album)
			for acao: String in ["sentar", "pular", "soltar", "atirar", "mirar", "espada", "correr"]:
				if InputMap.has_action(acao) and Input.is_action_just_pressed(acao):
					sai = true
			if sai:
				contemplando = false
		elif Input.is_action_just_pressed("sentar") and quieto and not em_pane and not travado and not escaneando and not mirando_agora():
			contemplando = true
			vistas += 1
		return
	if Input.is_action_just_pressed("sentar"):
		if postura == 0 and quieto:
			postura = 2
		else:
			postura = 0
	if postura == 2 and mov.length() > 0.35:
		postura = 0
	if postura != 0 and correr:
		postura = 0


func _ar(delta: float, mov: Vector2, mira: Vector3) -> void:
	velocity.y -= Ajustes.GRAVIDADE * (Ajustes.QUEDA_PESADA if _solto else 1.0) * delta
	var dir := _plano_camera() * Vector3(mov.x, 0.0, mov.y)
	var lim := Armadura.correr()
	var alvo := dir.limit_length(1.0) * lim
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if hv.length() > lim:
		# sem motor não plana: o ar tira a velocidade de lado que sobrou do voo ou do arranque
		hv = hv.move_toward(hv.normalized() * lim, Ajustes.ARRASTO_QUEDA * (1.6 if _solto else 1.0) * delta)
	if alvo.length() > 0.1 or hv.length() < lim:
		hv = hv.move_toward(alvo, Ajustes.ACEL_AR * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	if mergulhando:
		# mergulho com impacto: jatos cortados, desce reto e rápido até bater
		velocity.x *= exp(-6.0 * delta)
		velocity.z *= exp(-6.0 * delta)
		velocity.y = move_toward(velocity.y, -Ajustes.MERGULHO_VEL, 220.0 * delta)
		return
	if not mirando:
		_pairar_travado = false
	var mira_paira := mirando and not _pairar_travado and (not _ar_sem_querer or Input.is_action_just_pressed("mirar"))
	var quer_pairar := mira_paira or Input.is_action_just_pressed("pairar")
	if quer_pairar and not superaquecido and not caido:
		_solto = false
		_mudar(Estado.PAIRAR)
		return
	# segurar o pulo (o do chão ou o duplo) decola: sobe reto uns 10 m e sai voando para a frente
	if Input.is_action_just_pressed("pular"):
		_pulo_seg = 0.0
	elif Input.is_action_pressed("pular") and _pulo_seg >= 0.0:
		_pulo_seg += delta
		if _pulo_seg >= Ajustes.DECOLAR_SEGURAR and not superaquecido and not caido:
			# o pulo que saiu do chão decola (com as melhorias de pulo ele já passa de 4 m quando o segurar
			# conta, e ligava o voo direto rente ao chão); caindo do alto, liga o voo direto
			if altura_do_chao() > 4.0 and not _origem_chao:
				# já no alto: segurar o X liga o voo direto, sem a subida da decolagem (antes era só no L3)
				_pulo_vivo = false
				_ligar_voo(mira)
			else:
				_decolar()
			return
	else:
		_pulo_seg = -1.0
	if _pulo_vivo:
		# segurando o pulo, os jatos estendem a subida por um instante
		if Input.is_action_pressed("pular") and _segurando < Ajustes.PULO_SEGURA_TEMPO and velocity.y > 0.0:
			_segurando += delta
			velocity.y += Ajustes.PULO_SEGURA * delta
			impulso = maxf(impulso, 0.5)
		else:
			_pulo_vivo = false
	if Input.is_action_just_pressed("voar") and not superaquecido and not caido:
		# o botão de voo no ar liga os jatos: o robô deita e acelera para onde a câmera aponta
		_pulo_vivo = false
		_ligar_voo(mira)
		return
	_pulo_guardado = maxf(0.0, _pulo_guardado - delta)
	if Input.is_action_just_pressed("pular") and velocity.y < 0.0 and altura_do_chao() < 0.55 and altura_do_chao() > -0.5:
		# caindo, quase no chão: o aperto fica guardado e vira um pulo ao pousar
		_pulo_guardado = 0.14
	elif Input.is_action_just_pressed("pular") and not superaquecido and not caido and not _duplo_usado:
		_duplo_usado = true
		_ar_sem_querer = false  # o pulo duplo é de propósito: mirando, paira como sempre
		velocity.y = maxf(velocity.y, Ajustes.PULO_DUPLO * Melhorias.pulo())
		calor = minf(100.0, calor + Ajustes.CALOR_PULO_DUPLO)
		impulso = 1.0
		_pulo_vivo = false
	if Input.is_action_just_pressed("soltar"):
		_tentar_esquiva(mov)
	elif Input.is_action_just_pressed("golpe") and not caido:
		_mergulhar()


## Mergulho com impacto (triângulo no voo, parado no ar ou caindo): corta os jatos e despenca reto.
func _mergulhar() -> void:
	if altura_do_chao() < Ajustes.MERGULHO_ALTURA_MIN:
		return
	mergulhando = true
	_pulo_vivo = false
	_solto = false
	_pico_y = maxf(_pico_y, global_position.y)
	velocity = Vector3(velocity.x * 0.3, minf(velocity.y, -12.0), velocity.z * 0.3)
	impulso = 1.0
	tremor = maxf(tremor, 0.3)
	_mudar(Estado.AR)
	mergulhando = true  # _mudar zera


func _decolar() -> void:
	_pulo_vivo = false
	_pulo_seg = -1.0
	_solto = false
	_decola_y = global_position.y
	calor = minf(100.0, calor + Ajustes.CALOR_DECOLAGEM)
	tremor = maxf(tremor, 0.35)
	impulso = 1.0
	_mudar(Estado.DECOLAGEM)


## Decolagem: de pé, sobe reto DECOLAGEM_SUBIDA metros (ou até bater num teto) e então deita e sai voando
## para onde a câmera aponta.
func _decolagem(delta: float, mira: Vector3) -> void:
	velocity.y = move_toward(velocity.y, Ajustes.DECOLAGEM_VEL, 60.0 * delta)
	var plano := Vector3(mira.x, 0.0, mira.z).normalized()
	var hv := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, 14.0 * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	dir_voo = (plano * 0.2 + Vector3.UP).normalized()
	if global_position.y - _decola_y >= Ajustes.DECOLAGEM_SUBIDA or _tempo_estado >= Ajustes.DECOLAGEM_TEMPO \
			or (is_on_ceiling() and _tempo_estado > 0.15):
		_graca = Ajustes.DECOLAGEM_GRACA
		dir_voo = (plano + Vector3.UP * 1.2).normalized()
		velocity += plano * 5.0
		_ligar_voo(mira)


func _ligar_voo(mira: Vector3) -> void:
	_solto = false
	if superaquecido:
		return
	if estado != Estado.DECOLAGEM:
		dir_voo = velocity.normalized() if velocity.length() > 6.0 else mira
		if velocity.length() < 8.0:
			velocity.y = maxf(velocity.y, Ajustes.IGNICAO_IMPULSO)
		calor = minf(100.0, calor + Ajustes.CALOR_IGNICAO)
		_ignicao = Ajustes.IGNICAO_TEMPO
		impulso = 1.0
		# ligado perto do chão, o nariz não desce abaixo do horizonte por um instante
		if altura_do_chao() < 8.0:
			_graca = Ajustes.DECOLAGEM_GRACA
	_mudar(Estado.VOO)


# ---------------------------------------------------------------- voo e planar

static func girar_para(a: Vector3, b: Vector3, max_ang: float) -> Vector3:
	var ang := a.angle_to(b)
	if ang < 0.0001:
		return b.normalized()
	return a.slerp(b, minf(1.0, max_ang / ang)).normalized()


func _voo(delta: float, mov: Vector2, mira: Vector3) -> void:
	# recém-decolado: mesmo com a câmera olhando para baixo, o nariz fica um pouco acima do horizonte,
	# para o voo não bater no chão logo de saída; a trava solta aos poucos
	if _graca > 0.0:
		_graca -= delta
		var piso := 0.12 * clampf(_graca / 0.5, 0.0, 1.0)
		if mira.y < piso:
			mira = Vector3(mira.x, piso, mira.z).normalized()
	var v := velocity.length()
	var taxa := lerpf(Ajustes.GIRO_LENTO, Ajustes.GIRO_RAPIDO, clampf(v / Ajustes.VEL_TOPO, 0.0, 1.0))
	if estado == Estado.PLANAR:
		taxa *= Melhorias.giro_planar()
	# inclinar o analógico esquerdo para o lado da curva fecha a curva
	var virando := dir_voo.cross(mira).y  # > 0: virando para a esquerda
	if absf(mov.x) > 0.2 and signf(-mov.x) == signf(virando) and absf(virando) > 0.02:
		taxa *= 1.0 + Ajustes.CURVA_INCLINADA * absf(mov.x)
	dir_voo = girar_para(dir_voo, mira, taxa * delta)
	inclinar = lerpf(inclinar, mov.x, 1.0 - exp(-6.0 * delta))
	var motor := estado == Estado.VOO
	# acelerador no analógico esquerdo: neutro é o cruzeiro, todo para a frente é a arrancada, para trás segura
	acelerador = (-mov.y if absf(mov.y) > 0.15 else 0.0) if motor else 0.0
	arrancada = motor and acelerador > 0.85
	if _ignicao > 0.0:
		# pausa de ignição: um instante suspenso, e então o empurrão para onde a câmera aponta
		_ignicao -= delta
		velocity *= exp(-5.0 * delta)
		impulso = 1.0
		if _ignicao <= 0.0:
			velocity += dir_voo * Ajustes.IGNICAO_EMPURRAO
			tremor = maxf(tremor, 0.25)
		return
	# gravidade
	velocity += Vector3.DOWN * Ajustes.G_VOO * delta
	# motor: empurra até a velocidade alvo, perdendo força acima do teto
	if motor:
		var frente := maxf(acelerador, 0.0)
		var alvo := lerpf(Melhorias.voo_alvo(), Melhorias.arrancada_alvo(), frente)
		if acelerador < 0.0:
			alvo = lerpf(Melhorias.voo_alvo(), Ajustes.FREIO_ALVO, -acelerador)
		var ao_longo := velocity.dot(dir_voo)
		var maximo := lerpf(Ajustes.EMPUXO_MAX, Ajustes.EMPUXO_ARRANCADA, frente)
		var emp := clampf((alvo - ao_longo) * Ajustes.EMPUXO_GANHO, 0.0, maximo)
		emp *= 1.0 - smoothstep(Ajustes.TETO, Ajustes.TETO + Ajustes.TETO_FAIXA, global_position.y)
		velocity += dir_voo * emp * delta
		if acelerador < 0.0 and ao_longo > alvo:
			# segurando: os jatos freiam de verdade (só o arrasto do ar demorava demais)
			velocity -= dir_voo * minf((ao_longo - alvo) * Ajustes.EMPUXO_GANHO, Ajustes.FREIO_AR) * -acelerador * delta
	# sustentação: a velocidade gira para o nariz (fraca devagar)
	var vlen := velocity.length()
	var sust := Ajustes.SUSTENTACAO * clampf(vlen / (Ajustes.VOO_ALVO * 0.7), 0.12, 1.0)
	velocity = velocity.lerp(dir_voo * vlen, clampf(sust * delta, 0.0, 1.0))
	# arrasto
	velocity -= velocity * (Melhorias.arrasto_planar() if estado == Estado.PLANAR else Ajustes.ARRASTO) * vlen * delta
	# deslize lateral com o analógico esquerdo
	var lado := dir_voo.cross(Vector3.UP)
	if lado.length() > 0.1:
		velocity += lado.normalized() * mov.x * Ajustes.LATERAL * delta
	# planando devagar demais, o nariz cai
	if estado == Estado.PLANAR and vlen < Melhorias.estol():
		dir_voo = girar_para(dir_voo, (dir_voo + Vector3.DOWN).normalized(), 1.2 * delta)
	# botões (2026-11-20, pedido do usuário): no voo, um toque no X freia com os jatos para a frente e para
	# no ar; com as asas, segurar o X troca o jato pelo planador e de volta. Um toque no Shift corta tudo e o
	# robô cai; segurar o Shift também troca para o planador. Sem as asas o X freia na hora. (O L3 fazia o
	# papel do Shift no controle e ficou sem ação: lá, para cair, é o toque no X e depois segurar o X.)
	if estado == Estado.PLANAR or Melhorias.tem("asas"):
		if Input.is_action_just_pressed("voar"):
			_planar_seg = 0.0
			_planar_botao = "voar"
		elif Input.is_action_just_pressed("pular"):
			_planar_seg = 0.0
			_planar_botao = "pular"
		if _planar_seg >= 0.0:
			if Input.is_action_pressed(_planar_botao):
				_planar_seg += delta
				if _planar_seg >= Ajustes.PLANAR_SEGURAR:
					_planar_seg = -1.0
					_pulo_vivo = false
					if estado == Estado.VOO:
						_mudar(Estado.PLANAR)
					elif not superaquecido:
						_mudar(Estado.VOO)
					return
			else:
				# soltou antes: era um toque. O do Shift corta; o do X freia e para no ar
				_planar_seg = -1.0
				if _planar_botao == "voar":
					_cortar_jatos()
					return
				if not superaquecido and not jato_cortado:
					_frear_e_pairar()
					return
	elif Input.is_action_just_pressed("voar"):
		_cortar_jatos()
		return
	elif Input.is_action_just_pressed("pular") and not superaquecido:
		_frear_e_pairar()
		return
	if Input.is_action_just_pressed("soltar"):
		# o círculo no voo é a manobra (a freada ficou com o X e o L2, que param no ar, e o Shift, que corta)
		_manobrar(mov)
	elif Input.is_action_just_pressed("golpe"):
		_mergulhar()
	elif (Input.is_action_just_pressed("mirar") or Input.is_action_just_pressed("pairar")) and not superaquecido:
		_mudar(Estado.PAIRAR)  # no voo, apertar o L2 ou o F freia e paira (segurado de antes não conta)


## O botão de voo de novo corta os jatos na hora: fica de pé e cai com a gravidade comum, levando o embalo;
## dá para religar a qualquer momento.
func _cortar_jatos() -> void:
	_pulo_vivo = false
	_pulo_seg = -1.0
	_x_seg = -1.0
	_duplo_usado = true
	_solto = false
	_mudar(Estado.AR)


## O toque no X no voo: os jatos viram para a frente, o robô fica de pé no ar e o embalo morre; quando
## acaba, ele fica parado no ar (PAIRAR).
func _frear_e_pairar() -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	_frear_tempo = lerpf(Ajustes.FREAR_TEMPO_MIN, Ajustes.FREAR_TEMPO, clampf(v / 30.0, 0.0, 1.0))
	_x_seg = -1.0
	_pulo_vivo = false
	freadas += 1
	tremor = maxf(tremor, 0.2)
	_mudar(Estado.FREAR)


## Freando para parar no ar: de pé, pés e mãos para a frente, os jatos seguram o embalo. Quando acaba,
## fica pairando. O X vale aqui como no voo parado (toque volta a voar, segurar desliga e cai).
func _frear(delta: float, mov: Vector2, mira: Vector3) -> void:
	var k := exp(-Ajustes.FREAR_FORCA * delta)
	velocity.x *= k
	velocity.z *= k
	velocity.y = velocity.y * exp(-3.0 * delta) - Ajustes.G_VOO * 0.3 * delta
	impulso = maxf(impulso, 0.9)
	tremor = maxf(tremor, 0.15)
	if _botao_x_parado(delta, mira):
		return
	if Input.is_action_just_pressed("golpe"):
		_mergulhar()
	elif _tempo_estado >= _frear_tempo or Vector2(velocity.x, velocity.z).length() < 2.5:
		_mudar(Estado.PAIRAR)
	elif mov.length() > 0.5 and _tempo_estado > 0.15:
		_mudar(Estado.PAIRAR)  # já mexendo o analógico: assume o voo parado na hora


## O X parado no ar (freando ou pairando): um toque volta a voar para a frente; segurar desliga os jatos e o
## robô cai. Devolve true se mudou de estado.
func _botao_x_parado(delta: float, mira: Vector3) -> bool:
	if Input.is_action_just_pressed("pular"):
		_x_seg = 0.0
	elif _x_seg >= 0.0:
		if Input.is_action_pressed("pular"):
			_x_seg += delta
			if _x_seg >= Ajustes.PLANAR_SEGURAR:
				_cortar_jatos()
				return true
		else:
			_x_seg = -1.0
			if not superaquecido:
				_ligar_voo(mira)
				return true
	return false


# ---------------------------------------------------------------- nado

func altura_corpo() -> float:
	return 2.6 * porte


## Em água funda, com o corpo já debaixo da lâmina e sem estar subindo, o robô passa a nadar.
func _entrar_no_nado() -> void:
	if _fora_dagua > 0.0:
		return  # disparou para fora com o L3: não volta a nadar no mesmo impulso
	if ilha == null or estado == Estado.NADO or estado == Estado.DECOLAGEM or velocity.y > 1.5:
		return
	var nivel := ilha.agua(global_position.x, global_position.z)
	if nivel == -INF or nivel - global_position.y < Ajustes.NADO_ENTRA * altura_corpo():
		return
	if nivel - ilha.altura(global_position.x, global_position.z) < Ajustes.NADO_FUNDURA * altura_corpo():
		return
	# quem entra acelerado (voando, mergulhando de cabeça) segue no nado rápido; quem entra devagar, no normal
	var rapido_na_entrada := velocity.length() > Ajustes.NADO_VEL + 3.0
	velocity *= 0.45 if velocity.length() > Ajustes.NADO_RAPIDO else 1.0
	nado_rapido = rapido_na_entrada
	_nado_solto = 0.0
	_x_agua = 0.0
	# mergulhar zera o calor na hora (e o medidor mostra "resfriado" por uns segundos); na água das fontes
	# quentes, não: ali ela esfria aos poucos, na metade da velocidade de outra água (doc §137.11)
	if ilha.fonte_em(global_position.x, global_position.z) == 0.0:
		calor = 0.0
		resfriado = 3.0
		mergulhos_frios += 1
	nados += 1
	_solto = false
	caido = false
	_mudar(Estado.NADO)


## Nado com os jatos: o analógico esquerdo leva para onde a câmera aponta (olhando para baixo, desce), o X
## sobe, o O desce e o L3 abre os jatos (nado rápido). Parado ele fica boiando no lugar. Na lâmina, o X pula
## para fora; chegando rápido de baixo para cima, sai voando. No raso volta a andar.
func _nado(delta: float, mov: Vector2) -> void:
	var nivel := ilha.agua(global_position.x, global_position.z)
	var alt := altura_corpo()
	if nivel == -INF or nivel - ilha.altura(global_position.x, global_position.z) < Ajustes.NADO_FUNDURA * alt * 0.8:
		_duplo_usado = false
		_mudar(Estado.AR)  # raso: afunda até o chão e anda
		return
	# A água no jeito do voo (pedido do usuário, 2026-11-18): a câmera aponta, o analógico leva, e o
	# analógico até o fim (ou o Shift) é o acelerador. O nado rápido vale para todos; as barbatanas o deixam mais veloz. Na superfície o robô boia
	# de pé, com a cabeça e os ombros fora, e o X dá o impulso para fora e já engata o voo.
	if Input.is_action_just_pressed("correr_alternar") or Input.is_action_just_pressed("correr") or Input.is_action_just_pressed("voar"):
		nado_rapido = not nado_rapido
	if analogico().length() > ANALOGICO_CHEIO:
		nado_rapido = true  # como no chão: o analógico até o fim é o nado rápido
	# solto por mais de 0,8 s, volta ao nado normal (um instante sem direção não tira o embalo de quem mergulhou)
	_nado_solto = _nado_solto + delta if (mov.length() < 0.15 and not Input.is_action_pressed("pular")) else 0.0
	if _nado_solto > 0.8:
		nado_rapido = false
	var b := Basis.from_euler(Vector3(camera.pitch, camera.yaw, 0.0)) if camera else Basis.IDENTITY
	var dir := (b * Vector3(mov.x, 0.0, mov.y)).limit_length(1.0)
	var alvo := dir * ((Ajustes.NADO_RAPIDO if Melhorias.nado_rapido() else Ajustes.NADO_RAPIDO * 0.78) if nado_rapido else Ajustes.NADO_VEL)
	var vert := (1.0 if Input.is_action_pressed("pular") else 0.0) - (1.0 if Input.is_action_pressed("soltar") else 0.0)
	alvo.y += vert * Ajustes.NADO_SOBE
	velocity = velocity.move_toward(alvo, Ajustes.NADO_ACEL * delta)
	if velocity.length() > 1.0:
		dir_voo = velocity.normalized()
	impulso = maxf(impulso, 0.6 if nado_rapido else 0.0)
	# a lâmina: a cabeça fica logo abaixo dela. (O boiar de pé, com os ombros de fora, saiu: o usuário achou
	# estranho, 2026-11-19.)
	var limite := nivel - alt * 0.8
	boiando = false
	# segurar o X sai voando de pé, como a decolagem do chão: sobe reto uns 10 m e segue para a frente
	_x_agua = _x_agua + delta if Input.is_action_pressed("pular") else 0.0
	if global_position.y >= limite - 0.4 and _x_agua >= Ajustes.DECOLAR_SEGURAR and not superaquecido and not caido:
		_x_agua = 0.0
		boiando = false
		saidas_da_agua += 1
		_fora_dagua = 1.0
		_decolar()
		return
	if global_position.y >= limite and velocity.y >= 0.0:
		# nadando (normal ou acelerado) e apontando 10 graus ou mais para cima: rompe a lâmina e sai voando
		# nesse rumo. Eram 30 graus e só acelerado; o usuário pediu mais fácil (2026-11-19). Parado não sai.
		if velocity.length() > Ajustes.NADO_VEL * 0.6 and dir.length() > 0.3 and dir.normalized().y >= 0.17 and not superaquecido:
			_graca = Ajustes.DECOLAGEM_GRACA
			_fora_dagua = 1.0
			saidas_da_agua += 1
			# sai no rumo em que o jogador aponta, com um mínimo de subida para livrar a superfície
			var sai_r := (dir.normalized() + Vector3.UP * 0.25).normalized()
			velocity = sai_r * maxf(velocity.length(), 14.0)
			dir_voo = sai_r
			boiando = false
			_mudar(Estado.VOO)
			return
		velocity.y = minf(velocity.y, (limite - global_position.y) * 4.0)


# ---------------------------------------------------------------- pairar, esquiva e mira

func _pairar(delta: float, mov: Vector2, mira: Vector3) -> void:
	var dir := _plano_camera() * Vector3(mov.x, 0.0, mov.y)
	var hv := Vector3(velocity.x, 0.0, velocity.z).move_toward(dir.limit_length(1.0) * Ajustes.PAIRAR_VEL, Ajustes.PAIRAR_FREIO * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	velocity.y = move_toward(velocity.y, sin(_tempo_estado * 2.2) * 0.25, Ajustes.PAIRAR_FREIO * delta)
	dir_voo = Vector3(mira.x, 0.0, mira.z).normalized() if Vector2(mira.x, mira.z).length() > 0.05 else dir_voo
	# voo parado: fica assim mesmo soltando o L2. Um toque no X (ou o Shift) volta a voar para a frente;
	# segurar o X desliga os jatos e cai; o F também cancela.
	if _botao_x_parado(delta, mira):
		return
	if Input.is_action_just_pressed("voar"):
		_ligar_voo(mira)
	elif Input.is_action_just_pressed("golpe"):
		_mergulhar()
	elif Input.is_action_just_pressed("pairar"):
		# F de novo cancela o voo parado: cai com a gravidade comum
		_pairar_travado = mirando
		_mudar(Estado.AR)
	elif Input.is_action_just_pressed("soltar"):
		# pairando, o círculo é um tranco de lado (ou para trás, sem direção); segurar o X cancela o voo parado
		_manobrar(mov)


## A manobra do círculo no ar. No voo: giro de caça; com o analógico para um lado, o robô gira e se desloca
## para lá. Pairando: um tranco para onde o analógico aponta (para trás, sem direção).
func _manobrar(mov: Vector2) -> void:
	if _manobra_espera > 0.0 or superaquecido:
		return
	manobras += 1
	_manobra_espera = 0.75
	calor = minf(100.0, calor + 3.0)
	tremor = maxf(tremor, 0.25)
	impulso = 1.0
	if estado == Estado.PAIRAR:
		var dir := _plano_camera() * Vector3(mov.x, 0.0, mov.y)
		if dir.length() < 0.2:
			dir = _plano_camera() * Vector3(0.0, 0.0, 1.0)
		esquiva_dir = dir.normalized()
		esquivando = Ajustes.ESQUIVA_TEMPO
		_manobra_vel = esquiva_dir * 22.0
		_manobra_pico = 0.12
		manobra = 0.3
		manobra_lado = 0.0
		return
	var lado := signf(mov.x) if absf(mov.x) > 0.3 else 0.0
	manobra = MANOBRA_TEMPO
	manobra_lado = lado if lado != 0.0 else 1.0
	if lado != 0.0:
		var direita := Vector3(dir_voo.x, 0.0, dir_voo.z).normalized().cross(Vector3.UP)
		_manobra_vel = direita * lado * MANOBRA_VEL
		_manobra_pico = MANOBRA_PICO


func _tentar_esquiva(mov: Vector2) -> void:
	if _esquiva_espera > 0.0 or superaquecido:
		return
	if estado == Estado.AR:
		if _esquiva_ar_usada:
			return
		_esquiva_ar_usada = true
	var dir := _plano_camera() * Vector3(mov.x, 0.0, mov.y)
	if dir.length() < 0.2:
		dir = _plano_camera() * Vector3(0.0, 0.0, 1.0)  # sem direção: para trás
	esquiva_dir = dir.normalized()
	esquivando = Ajustes.ESQUIVA_TEMPO
	# arranque de jato: um empurrão só, que o chão e o ar vão freando (nada de velocidade forçada)
	var v0 := esquiva_dir * Ajustes.ESQUIVA_VEL * vel_chao
	velocity.x = v0.x
	velocity.z = v0.z
	velocity.y = maxf(velocity.y, Ajustes.ESQUIVA_SALTO if estado == Estado.CHAO else 1.5)
	tremor = maxf(tremor, 0.2)
	_esquiva_espera = Ajustes.ESQUIVA_ESPERA
	calor = minf(100.0, calor + Ajustes.CALOR_ESQUIVA)
	impulso = 1.0


func _esquiva_aplicar(delta: float) -> void:
	if esquivando <= 0.0:
		return
	esquivando = maxf(0.0, esquivando - delta)


## Onde a mira bate, e o marcador (R2 mirando marca; mirando para o céu apaga; chegando perto some).
func _mira_e_marcador() -> void:
	alvo_mira_ok = false
	if camera and mirando_agora():
		var de := camera.global_position
		var para := de + camera.mira() * Ajustes.ALCANCE_MIRA
		var q := PhysicsRayQueryParameters3D.create(de, para, 1 | 2, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			alvo_mira = hit["position"]
			alvo_mira_ok = true
		if Input.is_action_just_pressed("marcar"):
			tem_marcador = alvo_mira_ok
			marcador = alvo_mira
	if tem_marcador and global_position.distance_to(marcador) < 6.0 and not mirando:
		tem_marcador = false


func _depois_de_mover(antes: Vector3) -> void:
	# batidas de lado (árvore, encosta íngreme)
	if em_voo() or estado == Estado.AR:
		for i in get_slide_collision_count():
			var col := get_slide_collision(i)
			var n := col.get_normal()
			if n.y > cos(floor_max_angle):
				continue
			var impacto := -antes.dot(n)
			# de frente a mais de 22 m/s, ou de través em alta velocidade
			if (impacto > Ajustes.VOO_ALVO * 0.85 or (impacto > Ajustes.VOO_ALVO * 0.55 and antes.length() > Ajustes.VOO_ALVO * 1.1)) and em_voo():
				velocity = velocity * 0.3 + n * 4.0
				tremor = maxf(tremor, 0.8)
				_mudar(Estado.AR)
				break
			elif impacto > 2.0:
				velocity *= 1.0 - clampf(impacto / Ajustes.VEL_TOPO, 0.0, 0.3)
	# pouso
	if is_on_floor():
		_fora_chao = 0.0
		_solto = false
		if estado == Estado.AR or em_voo() or estado == Estado.PAIRAR or estado == Estado.FREAR:
			# a força do pouso segue a altura da queda: de alto, pouso de herói; de baixo, com estilo leve
			queda_altura = maxf(0.0, _pico_y - global_position.y)
			var bateu := mergulhando
			var forte := queda_altura > Ajustes.QUEDA_HEROI or (em_voo() and antes.length() > Ajustes.ARRANCADA_ALVO + 4.0) or bateu
			var leve := (queda_altura > Ajustes.QUEDA_LEVE and estado == Estado.AR) or caido
			# todo pouso de voo, de voo parado ou de queda maior que um pulo tem a sua animação
			var toque := em_voo() or estado == Estado.PAIRAR or estado == Estado.FREAR or queda_altura > Ajustes.QUEDA_TOQUE
			if forte or leve:
				pouso_forca = 1.0 if forte else 0.5
				tremor = maxf(tremor, 0.9 if forte else 0.3)
				_pouso_tempo = (0.95 if forte else 0.4) * Melhorias.tranco()
				if caido:
					_pouso_tempo = Ajustes.RECUPERA_SUPER  # caiu superaquecido: leva um tempo para se recompor
				if bateu:
					tremor = maxf(tremor, 1.2)
					golpe_chao.emit(global_position)
				velocity.x *= 0.2 if forte else 0.5
				velocity.z *= 0.2 if forte else 0.5
				_mudar(Estado.POUSO)
			elif toque:
				pouso_forca = 0.25
				tremor = maxf(tremor, 0.12)
				_pouso_tempo = 0.24
				var hvt := Vector3(velocity.x, 0.0, velocity.z).limit_length(Armadura.correr() * 1.4)
				velocity.x = hvt.x * 0.8
				velocity.z = hvt.z * 0.8
				if em_voo():
					_correr_alt = true
				_mudar(Estado.POUSO)
			else:
				pouso_forca = 0.0
				var hv := Vector3(velocity.x, 0.0, velocity.z).limit_length(Armadura.correr() * 1.4)
				velocity.x = hv.x
				velocity.z = hv.z
				if em_voo():
					_correr_alt = true
				_pouso_tempo = 0.0
				_mudar(Estado.CHAO)
	elif estado == Estado.CHAO:
		_fora_chao += get_physics_process_delta_time()
		if _fora_chao > 0.15:
			_pulo_vivo = false
			_mudar(Estado.AR)
			_ar_sem_querer = esquivando > 0.0 or _desde_golpe < 0.6  # saiu do chão pelo golpe ou pela esquiva


# ---------------------------------------------------------------- água e calor

func _agua_e_calor(delta: float) -> void:
	na_agua = ilha.agua_perto(global_position) if ilha else false
	var ar := ilha.clima(global_position) if ilha else Vector3.ZERO
	frio = ar.x
	quente = ar.y
	vapor = ar.z
	na_fonte = ilha.fonte_em(global_position.x, global_position.z) if ilha and na_agua else 0.0
	# mede a queda: o pico é a altura ao sair do chão ou do voo
	if is_on_floor() or estado != Estado.AR:
		_pico_y = global_position.y
	else:
		_pico_y = maxf(_pico_y, global_position.y)
	var taxa := 0.0
	match estado:
		Estado.CHAO, Estado.POUSO:
			taxa = -Melhorias.esfria_chao()
		Estado.AR:
			taxa = -Ajustes.ESFRIA_AR
		Estado.DECOLAGEM:
			taxa = 0.0
		Estado.VOO:
			if dir_voo.y < Ajustes.MERGULHO_Y:
				taxa = -Ajustes.ESFRIA_VOO_MERGULHO
			else:
				taxa = Melhorias.calor_voo() * (1.0 + Ajustes.CALOR_SUBIDA * maxf(0.0, dir_voo.y))
				if arrancada:
					taxa *= Melhorias.calor_arrancada()
				elif acelerador > 0.0:
					taxa *= 1.0 + (Melhorias.calor_arrancada() - 1.0) * acelerador
		Estado.PLANAR:
			taxa = -Ajustes.ESFRIA_MERGULHO if dir_voo.y < Ajustes.MERGULHO_Y else -Ajustes.ESFRIA_PLANAR
		Estado.PAIRAR:
			taxa = Melhorias.calor_pairar()
		Estado.NADO:
			taxa = -Ajustes.NADO_ESFRIA
	# atravessar uma queda d'água zera o calor na hora (e levanta quem caiu superaquecido)
	var na_queda := ilha != null and ilha.na_cachoeira(global_position + Vector3(0, altura_corpo() * 0.5, 0))
	if na_queda and not _na_queda:
		cachoeiras += 1
		calor = 0.0
		resfriado = 3.0
		tremor = maxf(tremor, 0.2)
		banho.emit()
	_na_queda = na_queda
	# o ar do lugar (doc §137.11): no frio da montanha o motor esquenta devagar e esfria depressa; na bacia das
	# fontes esquenta depressa
	if taxa > 0.0:
		taxa *= (1.0 - Ajustes.FRIO_CORTE * frio) * (1.0 + Ajustes.QUENTE_GANHO * quente)
	elif taxa < 0.0:
		taxa *= 1.0 + Ajustes.FRIO_ESFRIA * frio
	var no_chao := estado == Estado.CHAO or estado == Estado.POUSO
	var na_agua_quente := na_fonte > 0.0 and (no_chao or estado == Estado.NADO)
	if vapor > 0.0 and not no_chao and estado != Estado.NADO:
		# voando no vapor de uma poça, nada esfria e ele ainda soma calor
		if taxa < 0.0:
			taxa *= 1.0 - vapor
		taxa += Ajustes.FONTE_CALOR * vapor * Melhorias.fator_radiador()
	if na_agua and na_fonte == 0.0:
		taxa = minf(taxa, 0.0) - Ajustes.ESFRIA_AGUA
	elif na_agua_quente:
		# dentro da água de uma poça, a pé ou nadando: esfria, mas na metade da velocidade de outra água
		taxa = (minf(taxa, 0.0) - Ajustes.ESFRIA_AGUA) * Ajustes.FONTE_AGUA
	if chuva > 0.3:
		taxa -= Ajustes.ESFRIA_CHUVA * chuva
	if superaquecido:
		# 12 s para esfriar no ar, 5 s no chão; a água e a chuva aceleram (a das fontes, na metade), e o frio da
		# montanha também
		taxa = -(Ajustes.ESFRIA_SUPER_CHAO if no_chao else Ajustes.ESFRIA_SUPER_AR) * (1.0 + Ajustes.FRIO_ESFRIA * frio)
		if na_agua and na_fonte == 0.0:
			taxa -= Ajustes.ESFRIA_AGUA
		elif na_agua_quente:
			taxa -= Ajustes.ESFRIA_AGUA * Ajustes.FONTE_AGUA
		if chuva > 0.3:
			taxa -= Ajustes.ESFRIA_CHUVA * chuva
	calor = clampf(calor + (taxa + calor_extra) * delta, 0.0, 100.0)
	# onde os jatos não funcionam: quem tem asas passa a planar; quem não tem, cai
	if jato_cortado and motor_ligado():
		if Melhorias.tem("asas") and estado == Estado.VOO:
			_mudar(Estado.PLANAR)
		else:
			_pulo_vivo = false
			_duplo_usado = true
			_solto = true
			_mudar(Estado.AR)
	if not superaquecido and calor >= 100.0:
		superaquecido = true
		_tempo_super = 0.0
		tremor = maxf(tremor, 0.5)
		if motor_ligado() or estado == Estado.PLANAR:
			_pulo_vivo = false
			_duplo_usado = true
			_solto = true
			_mudar(Estado.AR)
			caido = true  # o motor trava e o robô cai; se não esfriar a tempo, pousa como der
		superaqueceu.emit()
	elif superaquecido:
		_tempo_super += delta
		if calor <= Ajustes.RELIGA_EM:
			superaquecido = false
			_religa_rapido = false
			religou.emit()
	if estado != Estado.VOO:
		arrancada = false


func _process(delta: float) -> void:
	if visual:
		visual.position = pos_suave() - global_position + visual.desvio_giro
		visual.atualizar(delta, self)
