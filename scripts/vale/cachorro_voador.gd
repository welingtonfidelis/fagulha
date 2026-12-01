class_name CachorroVoador
extends Node3D
## O cachorrinho voador (2026-11-28, doc §170; pedido do usuário: "ele precisa voar ja que grande parte do jogo
## nosso robo esta voando"). Um robô-cachorro do mesmo povo do nosso robô (tools/vale/cachorro.py), com jatinhos
## nas patas (o voo A).
##  - **solto, nas Fontes Quentes:** brinca em volta do gêiser e, quando ele jorra, sobe no jato e fica pairando
##    lá em cima. Com o robô chegando perto ele faz a reverência de brincar e foge num pulinho de jato: é
##    pega-pega. Encostando nele três vezes (corações, latido), a lembrança dele abre e ele passa a ir junto.
##  - **amigo:** segue o robô andando (trote) e voando (orelhas e rabo para trás no voo para a frente); paira
##    junto quando o robô paira ou nada; deita do lado quando o robô senta; espera do lado de fora da Fundição
##    (tem medo do barulho); de noite, com o robô na base, dorme na casinha dele (ao lado do sofá). Late para
##    as coisas que faltam achar por perto (peças, lembranças, sementes, robôs dormindo) e corre até elas.
## Não está no grupo "amigos" (não senta nos bancos nem dança); o scanner lê pelo grupo "cachorro".
## Quem cria passa `armadura`, `hud`, `memorias`, `pecas`, `robos` e `mapa`.

const MODELO := "res://assets/vale/amigos/cachorro.glb"
const CASINHA := "res://assets/vale/amigos/casinha.glb"
const ICONE := "res://assets/vale/amigos/icones/pata.png"
const CASINHA_L := Vector3(-7.8, 0.0, 5.4)  # na base (local), do lado do sofá
const TOQUES := 3
const PERTO_TOQUE := 1.8
const VE := 14.0  # o solto nota o robô
const FOGE := 4.6  # e foge quando ele chega a isso
const FUGA := 5.5  # m/s do pulinho de fuga
const ESPERA_FUGA := 2.2  # segundos parado brincando depois de cada fuga (dá para alcançar)
const CERCA := 16.0  # o solto não sai disso do gêiser
const LONGE := 70.0  # o amigo mais longe que isso aparece do lado do robô
const LATE_RAIO := 26.0
const LATE_DE_NOVO := 60.0  # segundos até latir de novo para a mesma coisa
const RAIZ := 0.208  # a altura da raiz em pé (0,26 m x a escala 0,8 do modelo)
# correndo junto do robô ele galopa (2026-12-01, doc §176): aos pulinhos do trote, na corrida, ele parecia uma bola
# quicando (4 pulos de 30 cm por segundo, sem tocar o chão). Entre estas velocidades o trote vira galope.
const GALOPE_DE := 4.5  # m/s
const GALOPE_ATE := 6.5
const GALOPE_ALTO := 0.16  # m: o salto de cada passada, só na metade do ciclo (na outra, as patas no chão)
## As poses, em graus no Godot ({junta: Vector3}, "_y": a altura da raiz). Vindas do desenho (cachorro.py).
const PE := {}
const SENTADO := {"_y": 0.188, "c_raiz": Vector3(-32, 0, 0), "c_cabeca": Vector3(26, 0, -14), "c_pataTE": Vector3(-58, 0, 0),
	"c_pataTD": Vector3(-58, 0, 0), "c_pataFE": Vector3(32, 0, 0), "c_pataFD": Vector3(32, 0, 0), "c_rabo": Vector3(30, 25, 0)}
const VOO := {"c_raiz": Vector3(4, 0, 0), "c_cabeca": Vector3(-4, 0, 0), "c_pataFE": Vector3(55, 0, 0), "c_pataFD": Vector3(55, 0, 0),
	"c_pataTE": Vector3(75, 0, 0), "c_pataTD": Vector3(75, 0, 0), "c_orelhaE": Vector3(98, -14, 0), "c_orelhaD": Vector3(98, 14, 0),
	"c_rabo": Vector3(-58, 0, 0)}
const PAIRA := {"c_raiz": Vector3(-8, 0, 0), "c_cabeca": Vector3(8, 0, 10), "c_pataFE": Vector3(-12, 0, 0), "c_pataFD": Vector3(-12, 0, 0),
	"c_pataTE": Vector3(14, 0, 0), "c_pataTD": Vector3(14, 0, 0), "c_orelhaE": Vector3(10, 0, 38), "c_orelhaD": Vector3(10, 0, -38),
	"c_rabo": Vector3(-10, 28, 0)}
const DEITADO := {"_y": 0.1, "c_cabeca": Vector3(10, 0, 0), "c_pataFE": Vector3(-82, 0, 0), "c_pataFD": Vector3(-82, 0, 0),
	"c_pataTE": Vector3(82, 0, 0), "c_pataTD": Vector3(82, 0, 0), "c_orelhaE": Vector3(18, 0, 16), "c_orelhaD": Vector3(18, 0, -16),
	"c_rabo": Vector3(40, 20, 0)}
const BRINCA := {"_y": 0.165, "c_raiz": Vector3(18, 0, 0), "c_cabeca": Vector3(-30, 0, 0), "c_pataFE": Vector3(-45, 0, 0),
	"c_pataFD": Vector3(-45, 0, 0), "c_pataTE": Vector3(-14, 0, 0), "c_pataTD": Vector3(-14, 0, 0), "c_rabo": Vector3(-35, 0, 0)}
const JUNTAS := ["c_raiz", "c_cabeca", "c_rabo", "c_orelhaE", "c_orelhaD", "c_pataFE", "c_pataFD", "c_pataTE", "c_pataTD"]

## Testes e fotos.
var amigo := false
var toques := 0
var latidos := 0
var modo := "brinca"  # solto: brinca, foge, jato, feliz; amigo: segue, voa, paira, deita, espera, dorme

var armadura: Armadura
var hud: Hud
var memorias: Memorias
var pecas: PecasMundo
var robos: RoboAntigo
var mapa: Vale
var geiser: GeiserFonte
var casa := Vector3.INF  # o meio da casinha, no chão
var casa_frente := Vector3.BACK  # para onde a porta olha

var _cena: Node3D
var _j := {}
var _chamas: Array[MeshInstance3D] = []
var _brasas: Array[MeshInstance3D] = []  # o brilho das solas: só no ar (deitado, parecia farol)
var _pulo := 0.0  # a altura do salto de agora (só no galope)
var _lingua: Node3D
var _olhos: Array[Node3D] = []
var _icone: Sprite3D
var _casinha: Node3D
var _casinha_corpo: StaticBody3D
var _pos := Vector3.ZERO
var _vel := Vector3.ZERO
var _yaw := 0.0
var _no_ar := false
var _fase := 0.0
var _galope := 0.0  # a fase do galope (uma passada por volta)
var _gal := 0.0  # quanto do trote já virou galope (0 a 1)
var _t := 0.0
var _feliz := 0.0
var _parado := 0.0  # há quanto tempo ele não anda
var _alvo := Vector3.INF
var _vaga_t := 0.0
var _fuga_de := Vector3.ZERO
var _fuga_ate := Vector3.INF
var _fuga_s := 0.0
var _espera_fuga := 0.0
var _lado := 1.0
var _frente := Vector3.BACK
var _olhar := Vector3.INF
var _aviso := Vector3.INF
var _aviso_t := 0.0
var _late_n := 0
var _late_prox := 0.0
var _latiu := {}
var _procura_t := 1.0
var _rng := RandomNumberGenerator.new()
static var _coracao: Texture2D


func _ready() -> void:
	_rng.seed = 7171
	add_to_group("cachorro")
	set_meta("meio_altura", 0.35)
	if Guardado.ativo:
		var c = Guardado.progresso("cachorro")
		amigo = c is Dictionary and bool((c as Dictionary).get("amigo", false))
	_montar()
	_por_casinha()
	for i in 4:
		await get_tree().physics_frame
	var g := mapa.find_child("Geiser", true, false) if mapa else null
	geiser = g as GeiserFonte
	if geiser == null and not amigo:
		visible = false
		set_process(false)
		return
	if amigo:
		_perto_do_robo()
	else:
		_pos = geiser.global_position + Vector3(3.5, 0, 2.0)
		_pos.y = _chao(_pos)
	_ficha()
	_aplicar(0.0, true)


func _montar() -> void:
	_cena = (load(MODELO) as PackedScene).instantiate() as Node3D
	add_child(_cena)
	AmigoRobo.pintar(_cena, 0.04)  # pouca borda: contra o sol ele ficava todo branco
	for nome: String in JUNTAS + ["c_olhoE", "c_olhoD"]:
		_j[nome] = _cena.find_child(nome, true, false)
	for o: String in ["c_olhoE", "c_olhoD"]:
		if _j[o]:
			_olhos.append(_j[o])
	var fogo := StandardMaterial3D.new()
	fogo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fogo.albedo_color = Color(1.0, 0.62, 0.3, 0.85)
	fogo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fogo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fogo.cull_mode = BaseMaterial3D.CULL_DISABLED
	for mi: MeshInstance3D in _cena.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if n.begins_with("c_chama"):
			mi.material_override = fogo
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			_chamas.append(mi)
		elif n.begins_with("c_lingua"):
			_lingua = mi
		elif n.begins_with("c_brasa"):
			_brasas.append(mi)
	_icone = Sprite3D.new()
	_icone.texture = load(ICONE)
	_icone.pixel_size = 0.0024
	_icone.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icone.shaded = false
	_icone.position = Vector3(0, 1.25, 0)
	add_child(_icone)


## O lugar da casinha dele na laje da base, com a porta para o campo. A casinha só aparece quando ele vira
## amigo (pedido do usuário, 2026-11-29); antes disso a base não tem nada dele.
func _por_casinha() -> void:
	if not BaseVale.t_base.origin.is_finite() or BaseVale.t_base == Transform3D.IDENTITY:
		return
	var tb := BaseVale.t_base
	casa = tb * CASINHA_L
	casa.y = maxf(mapa.altura(casa.x, casa.z), tb.origin.y + 0.1)
	casa_frente = (tb.basis * Vector3(0, 0, -1))
	casa_frente.y = 0.0
	casa_frente = casa_frente.normalized()
	if amigo:
		_montar_casinha()


func _montar_casinha() -> void:
	if _casinha != null or not casa.is_finite():
		return
	_casinha = (load(CASINHA) as PackedScene).instantiate() as Node3D
	_casinha.name = "CasinhaDoCachorro"
	_casinha.top_level = true  # fica na base (o nó do cachorro anda com ele)
	add_child(_casinha)
	_casinha.global_position = casa
	_casinha.rotation.y = atan2(casa_frente.x, casa_frente.z)
	AmigoRobo.pintar(_casinha, 0.12)
	_casinha_corpo = StaticBody3D.new()
	_casinha_corpo.collision_layer = 1
	_casinha_corpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.84, 0.78, 0.98)
	cs.shape = bx
	cs.position = Vector3(0, 0.39, 0)
	_casinha_corpo.add_child(cs)
	_casinha.add_child(_casinha_corpo)


func _ficha() -> void:
	if amigo:
		set_meta("ficha", {"nome": "Cachorrinho", "tipo": "robô · amigo",
			"linhas": ["Vai junto para todo lado.", "Late quando acha alguma coisa.", "Não entra na Fundição."]})
	else:
		set_meta("ficha", {"nome": "Cachorrinho", "tipo": "robô · brincalhão",
			"linhas": ["Brinca no vapor do gêiser.", "Foge de quem chega, mas volta.", "Encoste nele três vezes."]})


# ---------------------------------------------------------------- o chão

## A altura do chão debaixo de `p` (as lajes, os pisos e as pedras também), sem a casinha e o robô.
func _chao(p: Vector3) -> float:
	var h := mapa.altura(p.x, p.z)
	if not is_inside_tree():
		return h
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 0.7, p.z), Vector3(p.x, p.y - 40.0, p.z), 1)
	var fora: Array[RID] = []
	if armadura:
		fora.append(armadura.get_rid())
	if _casinha_corpo:
		fora.append(_casinha_corpo.get_rid())
	q.exclude = fora
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		return (r["position"] as Vector3).y
	return h


## O nível em que ele pisa: o chão ou, em cima d'água, pairando acima dela.
func _piso(p: Vector3) -> Array:
	var c := _chao(p)
	var w := mapa.agua(p.x, p.z)
	if w > c + 0.25:
		return [w + 0.7, true]
	return [c, false]


# ---------------------------------------------------------------- a cada quadro

func _process(delta: float) -> void:
	if armadura == null or mapa == null or get_tree().paused:
		return
	_t += delta
	_feliz = maxf(0.0, _feliz - delta)
	if amigo:
		_amigo(delta)
	else:
		_solto(delta)
	_aplicar(delta)


## Anda (ou voa) para `alvo`. `junto` é a velocidade do robô (ele acompanha sem ficar para trás); `ar` deixa
## subir (sem ele, fica no chão e cai se estiver no alto).
func _mover(alvo: Vector3, delta: float, vmax: float, ar: bool, junto := Vector3.ZERO) -> void:
	var para := alvo - _pos
	if not ar:
		para.y = 0.0
	var quer := junto + para * 2.6
	if quer.length() > vmax:
		quer = quer.normalized() * vmax
	if para.length() < 0.15 and junto.length() < 0.3:
		quer = Vector3.ZERO
	var acel := 34.0 if ar else 16.0
	if not ar:
		quer.y = _vel.y
	_vel = _vel.move_toward(quer, acel * delta)
	_pos += _vel * delta
	var piso: Array = _piso(_pos)
	var chao: float = piso[0]
	if ar:
		_pos.y = maxf(_pos.y, chao + 0.25)
		_no_ar = _pos.y > chao + 0.3 or piso[1]
	elif piso[1]:
		_pos.y = lerpf(_pos.y, chao, 1.0 - exp(-6.0 * delta))
		_vel.y = 0.0
		_no_ar = true
	elif _pos.y > chao + 0.3:
		_vel.y -= 14.0 * delta
		_pos.y = maxf(_pos.y + _vel.y * delta, chao)
		_no_ar = _pos.y > chao + 0.05
		if not _no_ar:
			_vel.y = 0.0
	else:
		_pos.y = chao
		_vel.y = 0.0
		_no_ar = false


# ---------------------------------------------------------------- solto, no gêiser

func _solto(delta: float) -> void:
	if geiser == null:
		return
	var g := geiser.global_position
	var p := armadura.global_position + Vector3(0, 0.6, 0)
	var eu := _pos + Vector3(0, 0.3, 0)
	var dh := Vector2(p.x - _pos.x, p.z - _pos.z).length()
	_icone.visible = _pos.distance_to(armadura.global_position) < 140.0
	_icone.position.y = 1.25 + sin(_t * 2.0) * 0.08
	_espera_fuga = maxf(0.0, _espera_fuga - delta)
	# encostou nele
	if _feliz <= 0.0 and eu.distance_to(p) < PERTO_TOQUE:
		_tocar()
		return
	if _feliz > 0.0:
		modo = "feliz"
		_olhar = armadura.global_position
		_mover(_pos, delta, 2.0, _no_ar)
		return
	if modo == "foge":
		_fuga_s += delta * FUGA / maxf(_fuga_de.distance_to(_fuga_ate), 0.5)
		var u := clampf(_fuga_s, 0.0, 1.0)
		var q := _fuga_de.lerp(_fuga_ate, u)
		var piso: Array = _piso(q)
		q.y = maxf(lerpf(_fuga_de.y, _fuga_ate.y, u), float(piso[0])) + sin(u * PI) * 1.3
		_vel = (q - _pos) / maxf(delta, 0.001)
		_pos = q
		_no_ar = u < 1.0
		if u >= 1.0:
			_pos.y = float(piso[0])
			_vel = Vector3.ZERO
			_no_ar = bool(piso[1])
			modo = "brinca"
			_espera_fuga = ESPERA_FUGA
		return
	# chegou perto: foge num pulinho (se não acabou de fugir)
	if dh < FOGE and _espera_fuga <= 0.0 and absf(p.y - eu.y) < 4.0:
		var longe := Vector3(_pos.x - p.x, 0, _pos.z - p.z)
		longe = longe.normalized() if longe.length() > 0.1 else Vector3(1, 0, 0)
		longe = longe.rotated(Vector3.UP, _rng.randf_range(-0.9, 0.9))
		var ate := _pos + longe * _rng.randf_range(7.0, 10.0)
		var de_g := Vector3(ate.x - g.x, 0, ate.z - g.z)
		if de_g.length() > CERCA:
			ate = g + de_g.normalized().rotated(Vector3.UP, 0.8 * _lado) * CERCA * 0.8
			_lado = -_lado
		ate.y = float(_piso(ate)[0])
		_fuga_de = _pos
		_fuga_ate = ate
		_fuga_s = 0.0
		modo = "foge"
		if _rng.randf() < 0.5:
			_latir()
		return
	# o gêiser jorrando: sobe no jato (se o robô não está brincando com ele)
	if geiser.fase == GeiserFonte.Fase.JORRO and dh > 8.0:
		modo = "jato"
		var topo := g + Vector3(0, GeiserFonte.ALTO + 3.2 + sin(_t * 1.7) * 0.35, 0)
		_mover(topo, delta, 6.0, true)
		_yaw += delta * 1.6
		_olhar = Vector3.INF
		return
	modo = "brinca"
	if dh < VE:
		# a reverência de brincar, olhando o robô
		_olhar = armadura.global_position
		var aqui := Vector3(_pos.x, _chao(_pos), _pos.z)
		_mover(aqui, delta, 3.0, _pos.y > aqui.y + 0.5)
		return
	_olhar = Vector3.INF
	_vaga_t -= delta
	if _vaga_t <= 0.0 or not _alvo.is_finite():
		var a := _rng.randf() * TAU
		_alvo = g + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(3.0, 9.0)
		_alvo.y = float(_piso(_alvo)[0])
		_vaga_t = _rng.randf_range(3.0, 6.0)
	_mover(_alvo, delta, 2.4, _pos.y > _chao(_pos) + 0.5)  # descendo do jato, desce pairando


## O robô encostou nele: corações e latido; no terceiro, ele vira amigo.
func _tocar() -> void:
	toques += 1
	_feliz = 1.4
	_espera_fuga = 0.0
	_coracoes(_pos + Vector3(0, 0.7, 0), 3 if toques < TOQUES else 7)
	Som.toque3d(self, "coracao", _pos + Vector3(0, 0.4, 0), -2.0, 8.0, 60.0)
	_latir()
	if toques >= TOQUES:
		_virar_amigo()


func _virar_amigo() -> void:
	amigo = true
	modo = "segue"
	_montar_casinha()
	_icone.visible = false
	_ficha()
	if Guardado.ativo:
		Guardado.por_progresso("cachorro", {"amigo": true})
	Experiencia.descobrir("amigo:cachorro", Experiencia.ROBO, _pos + Vector3(0, 0.8, 0))
	if hud:
		hud.avisar("O cachorrinho vai com você", "ele late quando acha alguma coisa")
	if memorias:
		memorias.abrir("cachorro")


func _coracoes(onde: Vector3, n: int) -> void:
	if _coracao == null:
		_coracao = RaposaAmiga._textura_coracao()
	for i in n:
		var s := Sprite3D.new()
		s.texture = _coracao
		s.pixel_size = 0.0045
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.no_depth_test = true
		s.modulate = Color(1.0, 0.45, 0.6)
		get_parent().add_child(s)
		s.global_position = onde + Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(0.0, 0.25), _rng.randf_range(-0.35, 0.35))
		var tw := s.create_tween()
		tw.set_parallel(true)
		tw.tween_property(s, "global_position:y", s.global_position.y + 1.1, 1.2).set_delay(i * 0.08)
		tw.tween_property(s, "modulate:a", 0.0, 0.5).set_delay(0.7 + i * 0.08)
		tw.chain().tween_callback(s.queue_free)


func _latir() -> void:
	latidos += 1
	Som.toque3d(self, "latido_%d" % (1 + _rng.randi() % 3), _pos + Vector3(0, 0.45, 0), -1.0, 10.0, 90.0)
	_feliz = maxf(_feliz, 0.25)


# ---------------------------------------------------------------- amigo

func _amigo(delta: float) -> void:
	_icone.visible = false
	var a := armadura
	var p := a.global_position
	var vj := a.velocity
	var hv := Vector2(vj.x, vj.z)
	if hv.length() > 1.5:
		_frente = Vector3(hv.x, 0, hv.y).normalized()
	elif a.visual:
		var y := a.visual.global_rotation.y
		_frente = _frente.slerp(Vector3(sin(y), 0, cos(y)), 1.0 - exp(-2.0 * delta)).normalized()
	var lado := Vector3(_frente.z, 0, -_frente.x)
	# longe demais (o drone levou o robô, a viagem rápida, um mergulho fundo): aparece atrás dele
	if _pos.distance_to(p) > LONGE and not _na_fundicao(p):
		_perto_do_robo()
	# os avisos: late para o que falta achar
	_procura_t -= delta
	if _procura_t <= 0.0:
		_procura_t = 1.0
		_procurar()
	if _aviso.is_finite():
		_aviso_t -= delta
		_late_prox -= delta
		if _late_n > 0 and _late_prox <= 0.0:
			_latir()
			_late_n -= 1
			_late_prox = 0.75
		if _aviso_t <= 0.0:
			_aviso = Vector3.INF
	var voando := a.em_voo() or a.motor_ligado() or a.estado == Armadura.Estado.AR or a.estado == Armadura.Estado.POUSO
	var alto := p.y - _chao(p) > 2.2
	# na Fundição: espera do lado de fora, sentado, olhando a porta
	if _na_fundicao(p) or (Fundicao.dentro_do_galpao(_pos) and not voando):
		modo = "espera"
		var fora := Vector3(clampf(p.x, Fundicao.CENTRO.x - 30.0, Fundicao.CENTRO.x + 30.0), _pos.y, Fundicao.CENTRO.y + Fundicao.MZ + 5.0)
		if _pos.distance_to(fora) > 20.0:
			_pos = fora
			_pos.y = _chao(_pos)
		_olhar = Vector3(fora.x, fora.y, Fundicao.CENTRO.y)
		_mover(fora, delta, 7.0, false)
		return
	# de noite, com o robô na base e no chão: dorme na casinha
	if casa.is_finite() and AmigoRobo.noite() and not voando and Vector2(p.x - casa.x, p.z - casa.z).length() < 35.0:
		var porta := casa + casa_frente * 0.75
		if modo != "dorme":
			if _pos.distance_to(porta) > 0.35:
				modo = "vai_dormir"
				_olhar = Vector3.INF
				_mover(porta, delta, 3.0, false)
				return
			modo = "dorme"
		_pos = _pos.lerp(casa + casa_frente * 0.12 + Vector3(0, 0.06, 0), 1.0 - exp(-4.0 * delta))
		_vel = Vector3.ZERO
		_yaw = lerp_angle(_yaw, atan2(casa_frente.x, casa_frente.z), 1.0 - exp(-4.0 * delta))
		_no_ar = false
		return
	if modo == "dorme" or modo == "vai_dormir":
		modo = "segue"
	# o robô sentado: deita do lado
	var assento := a.assento_atual()
	if assento.is_finite():
		modo = "deita"
		# na frente do assento, um pouco para o lado, olhando para fora como o robô
		var f_as: Vector3 = a._assento[1] if a._assento.size() > 1 else _frente
		f_as.y = 0.0
		f_as = f_as.normalized()
		var ali := assento + f_as * 0.95 + Vector3(f_as.z, 0, -f_as.x) * 0.35
		ali.y = _chao(ali + Vector3(0, 0.5, 0))
		_frente = f_as
		_olhar = Vector3.INF
		_mover(ali, delta, 7.0 if _pos.distance_to(ali) > 3.0 else 3.0, false)
		return
	# a oficina conduz o robô: espera onde está
	if a.travado:
		modo = "espera"
		_olhar = p
		_mover(_pos, delta, 2.0, false)
		return
	# no ar ou nadando: voa junto, do lado
	if voando or alto or a.estado == Armadura.Estado.NADO:
		var nadando := a.estado == Armadura.Estado.NADO
		var ponto := p + lado * (_lado * 1.9) - _frente * 1.1 + Vector3(0, 0.6 if nadando else -0.1, 0)
		modo = "paira" if (nadando or a.estado == Armadura.Estado.PAIRAR or a.estado == Armadura.Estado.FREAR or hv.length() < 3.0) else "voa"
		_olhar = _aviso if _aviso.is_finite() else Vector3.INF
		_mover(ponto, delta, vj.length() + 12.0, true, vj)
		return
	# no chão: trota do lado, ou corre até o que achou
	modo = "segue"
	var alvo := p + lado * (_lado * 1.35) - _frente * 0.8
	_olhar = Vector3.INF
	if _aviso.is_finite():
		var de := Vector3(_pos.x - _aviso.x, 0, _pos.z - _aviso.z)
		alvo = _aviso + (de.normalized() if de.length() > 0.1 else Vector3.RIGHT) * 2.2
		_olhar = _aviso
	if Fundicao.dentro_do_galpao(Vector3(alvo.x, _pos.y, alvo.z)):
		alvo = _pos
	var corre := maxf(7.0, hv.length() + 3.0)
	_mover(alvo, delta, corre, _no_ar and _pos.y > _chao(_pos) + 0.8, Vector3(vj.x, 0, vj.z) if not _aviso.is_finite() else Vector3.ZERO)


func _na_fundicao(p: Vector3) -> bool:
	return Fundicao.dentro_do_galpao(p)


## Aparece atrás do robô (no começo, com save de amigo, e quando fica longe demais).
func _perto_do_robo() -> void:
	var p := armadura.global_position
	var q := p - _frente * 2.2 + Vector3(_frente.z, 0, -_frente.x) * 1.2
	q.y = p.y + 0.5
	var piso: Array = _piso(q)
	q.y = maxf(float(piso[0]), p.y - 1.0) if armadura.estado == Armadura.Estado.CHAO else p.y
	_pos = q
	_vel = Vector3.ZERO


## As coisas para achar ainda no mundo: [chave, posição].
func _pendentes() -> Array:
	var lista: Array = []
	if pecas:
		for nome: String in pecas._nos:
			if pecas.onde.has(nome):
				lista.append(["peca:" + nome, pecas.onde[nome]])
	if memorias:
		for k: String in memorias.onde:
			if not memorias.lidas.has(k):
				lista.append(["memoria:" + k, memorias.onde[k]])
		for k: String in memorias.onde_faisca:
			if not memorias.lidas_faisca.has(k):
				lista.append(["lembranca:" + k, memorias.onde_faisca[k]])
	for i in Horta.na_bussola.size():
		var s: Vector3 = Horta.na_bussola[i]
		lista.append(["semente:%d,%d" % [int(s.x), int(s.z)], s])
	if robos:
		for k in robos.estatuas.size():
			var e := robos.estatuas[k]
			if e and is_instance_valid(e):
				lista.append(["robo:%d" % k, e.global_position])
	return lista


func _procurar() -> void:
	if _aviso.is_finite():
		return
	var p := armadura.global_position
	var melhor := Vector3.INF
	var chave := ""
	var menor := LATE_RAIO
	for par: Array in _pendentes():
		var q: Vector3 = par[1]
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < menor and d > 4.0 and absf(q.y - p.y) < 25.0 and _t - float(_latiu.get(par[0], -999.0)) > LATE_DE_NOVO:
			menor = d
			melhor = q
			chave = par[0]
	if chave == "":
		return
	_latiu[chave] = _t
	_aviso = melhor
	_aviso_t = 5.5
	_late_n = 3
	_late_prox = 0.3


# ---------------------------------------------------------------- a pose

static func _mix(a: Dictionary, b: Dictionary, f: float) -> Dictionary:
	var r := {}
	for k: String in JUNTAS:
		r[k] = (a.get(k, Vector3.ZERO) as Vector3).lerp(b.get(k, Vector3.ZERO), f)
	r["_y"] = lerpf(float(a.get("_y", RAIZ)), float(b.get("_y", RAIZ)), f)
	return r


## A pose de agora, do jeito dele, com o trote, o rabo abanando e o voo inclinado.
func _pose_agora(hv: float) -> Dictionary:
	var p: Dictionary
	var abana := 0.6
	if _no_ar:
		var avanco := smoothstep(2.0, 6.0, hv)
		if modo == "paira" or modo == "jato" or modo == "feliz":
			avanco = minf(avanco, 0.3)
		p = _mix(PAIRA, VOO, avanco)
		abana = 1.0 - avanco
		# a inclinação do voo: o nariz desce quando acelera, sobe quando freia
		_soma(p, "c_raiz", Vector3(clampf(-_vel.y * 2.0, -18.0, 18.0), 0, 0))
	elif modo == "dorme":
		p = _mix(DEITADO, DEITADO, 0.0)
		_soma(p, "c_cabeca", Vector3(16.0, 0, 0))
		abana = 0.0
	elif modo == "deita":
		p = _mix(DEITADO, DEITADO, 0.0)
		abana = 0.3
	elif hv > 0.3:
		p = _mix(PE, PE, 0.0)
		var amp := clampf(hv / 3.0, 0.35, 1.0) * 32.0
		var s := sin(_fase)
		var g := _gal
		# trote: as patas em diagonal. Galope: as da frente quase juntas e as de trás quase juntas, em oposição;
		# no alto do salto esticadas (as da frente para a frente, que é o negativo, e as de trás para trás),
		# no chão recolhidas debaixo do corpo
		_soma(p, "c_pataFE", Vector3(lerpf(s * amp, -sin(_galope) * 48.0, g), 0, 0))
		_soma(p, "c_pataFD", Vector3(lerpf(-s * amp, -sin(_galope - 0.35) * 48.0, g), 0, 0))
		_soma(p, "c_pataTE", Vector3(lerpf(-s * amp, sin(_galope - 0.5) * 44.0, g), 0, 0))
		_soma(p, "c_pataTD", Vector3(lerpf(s * amp, sin(_galope - 0.85) * 44.0, g), 0, 0))
		# as orelhas batem no trote e vão para trás no galope
		_soma(p, "c_orelhaE", Vector3(lerpf(8.0 + sin(_fase * 2.0) * 9.0, 38.0 + sin(_galope) * 12.0, g), 0, 0))
		_soma(p, "c_orelhaD", Vector3(lerpf(8.0 + sin(_fase * 2.0 + 0.4) * 9.0, 38.0 + sin(_galope + 0.3) * 12.0, g), 0, 0))
		# o corpo balança como cavalinho: o nariz sobe no impulso e desce na chegada; a cabeça compensa
		_soma(p, "c_raiz", Vector3(clampf(hv * 0.6, 0.0, 5.0) - cos(_galope) * 8.0 * g, 0, 0))
		_soma(p, "c_cabeca", Vector3(cos(_galope) * 5.0 * g, 0, 0))
		_soma(p, "c_rabo", Vector3(-28.0 * g, 0, 0))
		p["_y"] = lerpf(RAIZ + absf(sin(_fase)) * 0.018 * clampf(hv / 3.0, 0.3, 1.0), RAIZ - 0.012, g)
		abana = lerpf(0.8, 0.25, g)
	elif modo == "brinca" and _olhar.is_finite():
		p = _mix(BRINCA, BRINCA, 0.0)
		abana = 1.0
	elif _parado > 1.6 or modo == "espera":
		p = _mix(SENTADO, SENTADO, 0.0)
		abana = 0.5 if modo != "espera" else 0.15
	else:
		p = _mix(PE, PE, 0.0)
	# o rabo abanando (feliz abana mais)
	var forca := clampf(abana + (0.8 if _feliz > 0.0 else 0.0), 0.0, 1.4)
	_soma(p, "c_rabo", Vector3(0, sin(_t * 15.0) * 26.0 * forca, 0))
	# latindo: a cabeça dá um tranco para cima
	if _feliz > 0.0 and _feliz < 0.3:
		_soma(p, "c_cabeca", Vector3(-sin(_feliz / 0.3 * PI) * 14.0, 0, 0))
	# feliz no chão: pulinhos
	if modo == "feliz" and not _no_ar:
		p["_y"] = float(p["_y"]) + absf(sin(_t * 11.0)) * 0.09
	return p


static func _soma(p: Dictionary, junta: String, g: Vector3) -> void:
	p[junta] = (p[junta] as Vector3) + g


func _aplicar(delta: float, ja := false) -> void:
	var h := Vector3(_vel.x, 0, _vel.z)
	var hv := h.length()
	if hv > 0.25 and not _no_ar:
		_parado = 0.0
		_fase += delta * (7.0 + hv * 2.4)
		_galope += delta * (17.0 + hv * 0.6)  # 3,4 passadas por segundo a 7,5 m/s
	elif hv < 0.25:
		_parado += delta
	# para onde olha: para onde vai; parado, para o que interessa (o robô, o que achou)
	var quer := _yaw
	if modo == "feliz":
		quer = _yaw + delta * 9.0  # roda de alegria
	elif hv > 0.6:
		quer = atan2(h.x, h.z)
	elif _olhar.is_finite():
		quer = atan2(_olhar.x - _pos.x, _olhar.z - _pos.z)
	elif amigo and modo != "dorme":
		quer = atan2(_frente.x, _frente.z)
	_yaw = lerp_angle(_yaw, quer, 1.0 if ja else 1.0 - exp(-7.0 * delta))
	# andando ele trota com as patas no chão (só o corpo sobe e desce um pouco a cada passo, no `_y` da pose);
	# correndo, galopa: um salto comprido e baixo por passada, e na outra metade as patas no chão. (Antes ele
	# andava aos pulinhos de até 38 cm, para aparecer acima do capim; o usuário achou que ficava saltando,
	# 2026-12-01.)
	var pula := not _no_ar and hv > 1.2 and modo != "foge"
	var quer_gal := smoothstep(GALOPE_DE, GALOPE_ATE, hv) if pula and modo != "feliz" else 0.0
	_gal = lerpf(_gal, quer_gal, 1.0 if ja else 1.0 - exp(-5.0 * delta))
	var salto := GALOPE_ALTO * pow(maxf(0.0, sin(_galope)), 1.3) if pula else 0.0
	_pulo = lerpf(_pulo, salto * _gal, 1.0 if ja else 1.0 - exp(-(18.0 + 30.0 * _gal) * delta))
	global_position = _pos + Vector3(0, _pulo, 0)
	# o capim abre em volta dele, como em volta do robô (vale_capim.gdshader)
	RenderingServer.global_shader_parameter_set("cao_capim", Vector4(_pos.x, _pos.y, _pos.z, 0.0 if _no_ar else 1.0))
	_cena.rotation.y = _yaw
	var p := _pose_agora(hv)
	var k := 1.0 if ja else 1.0 - exp(-12.0 * delta)
	var raiz := _j["c_raiz"] as Node3D
	if raiz:
		raiz.position.y = lerpf(raiz.position.y, float(p["_y"]), k)
	for nome: String in JUNTAS:
		var no := _j[nome] as Node3D
		if no:
			var g: Vector3 = p[nome]
			no.rotation = no.rotation.lerp(Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z)), k)
	# os jatinhos das patas no ar, piscando
	for b in _brasas:
		b.visible = _no_ar
	for c in _chamas:
		c.visible = _no_ar
		if _no_ar:
			c.transparency = 0.15 + 0.3 * _rng.randf()
	if _lingua:
		_lingua.visible = modo != "dorme" and modo != "espera"
	var fecha := 0.15 if modo == "dorme" else 1.0
	for o in _olhos:
		o.scale.y = lerpf(o.scale.y, fecha, k)
