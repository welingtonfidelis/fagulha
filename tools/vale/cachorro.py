# O cachorrinho voador (2026-11-28, pedido do usuário: o cachorro "precisa voar ja que grande parte do
# jogo nosso robo esta voando"). Um robô-cachorro feito pelo mesmo povo do nosso robô: creme e caramelo, juntas
# grafite, cabeça grande com o rosto de tela, orelhas compridas, coleira azul com a medalha laranja (as cores do
# nosso robô) e o rabo com uma luz na ponta. Três jeitos de voar para o usuário escolher:
#   A, jatinhos nas patas (como as botas do nosso robô); B, orelhas-hélice; C, orelhas de asa e jatinho no rabo.
# O nosso robô entra na folha para a escala e para o "voando junto".
#   blender -b --factory-startup -P tools/vale/cachorro.py -- <pasta>/x.png
# Grava <pasta>/cachorro_{frente,lado,sentado,voo_a,voo_b,voo_c,escala,junto}.png.
# Segunda rodada (2026-11-28): o usuário escolheu o voo A, pediu o cachorro um pouco menor (ESC), orelhas e rabo
# para trás no voo para a frente e que ele paire junto quando o jogador pairar (pose "paira"). Grava também
# cachorro_{voo_lado,paira,junto_paira}.png; com SO_A=1 deixa de fora os voos B e C.
# EXPORTAR=<arquivo.glb> exporta só o cachorro, em pé; com POSE=jogo vai o do jogo (assets/vale/amigos/cachorro.glb):
# juntas zeradas, já na escala ESC, com as chamas das patas (o jogo acende no voo) e a língua.
# CASINHA=<arquivo.glb> exporta a casinha dele, a do lado do sofá da base (assets/vale/amigos/casinha.glb).
import math
import os

AQUI = os.path.dirname(os.path.abspath(__file__))
os.environ["VARIANTE"] = ""
_fonte = open(os.path.join(AQUI, "robo_v2.py"), encoding="utf-8").read().split("# ---- fim do corpo:")[0]
exec(compile(_fonte, os.path.join(AQUI, "robo_v2.py"), "exec"))  # noqa: S102 (o nosso robô, para a escala)

import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

PASTA = os.path.dirname(SAIDA)
os.makedirs(PASTA, exist_ok=True)
ROBO = [ob for ob in bpy.data.objects]
ROBO_J = [raiz, tronco, cabeca, costas] + list(J.values())
ROBO_CHAMAS = list(CHAMAS)

CREME = mat_pbr("c_creme", (0.78, 0.66, 0.46), 0.0, 0.5)
CARAMELO = mat_pbr("c_caramelo", (0.62, 0.27, 0.07), 0.0, 0.45)
GRAFITE = mat_pbr("c_grafite", (0.035, 0.04, 0.045), 0.1, 0.6)
COLEIRA = mat_pbr("c_coleira", (0.008, 0.07, 0.36), 0.05, 0.4)
MEDALHA = mat_pbr("c_medalha", (0.9, 0.2, 0.01), 0.3, 0.35)
TELA = mat_pbr("c_tela", (0.008, 0.012, 0.02), 0.0, 0.12)
OLHO = mat_luz("c_olho", (0.35, 0.9, 1.0), 2.4)
LINGUA = mat_pbr("c_lingua", (0.85, 0.32, 0.38), 0.0, 0.5)
LUZ_RABO = mat_luz("c_luz_rabo", (1.0, 0.55, 0.15), 3.0)
BRASA_C = mat_luz("c_brasa", (1.0, 0.42, 0.10), 3.0)
CHAMA_C = mat_luz("c_chama", (1.0, 0.50, 0.18), 7.0)
BORRAO = mat_pbr("c_borrao", (0.75, 0.80, 0.85), 0.0, 0.3)
BORRAO.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.22
try:
    BORRAO.surface_render_method = "BLENDED"
except Exception:
    BORRAO.blend_method = "BLEND"


def entre(nome, a, b, r, mat, pai, segs=10, r2=None):
    a, b = Vector(a), Vector(b)
    d = b - a
    bm = bmesh.new()
    q = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r if r2 is None else r2, depth=d.length,
                          matrix=Matrix.Translation((a + b) * 0.5) @ q)
    return malha(nome, bm, mat, pai, 0, 1)


# ---------- o cachorro (de frente para -Y, como o robô) ----------
C = {}
C["raiz"] = junta("c_raiz", (0, 0, 0.26))
C["cabeca"] = junta("c_cabeca", (0, -0.2, 0.38), C["raiz"])
C["rabo"] = junta("c_rabo", (0, 0.23, 0.34), C["raiz"])
for s, lado in ((1, "E"), (-1, "D")):
    C["orelha" + lado] = junta("c_orelha" + lado, (s * 0.14, -0.29, 0.64), C["cabeca"])
    C["olho" + lado] = junta("c_olho" + lado, (s * 0.058, -0.445, 0.545), C["cabeca"])
for nome, (x, y) in (("FE", (0.095, -0.12)), ("FD", (-0.095, -0.12)), ("TE", (0.095, 0.15)), ("TD", (-0.095, 0.15))):
    C["pata" + nome] = junta("c_pata" + nome, (x, y, 0.21), C["raiz"])
CHAMAS_C = []
casca("c_corpo", (0, 0.01, 0.27), (0.26, 0.42, 0.2), CREME, C["raiz"], base=(0.88, 0.94), topo=(0.9, 0.9), bevel=0.08)
casca("c_dorso", (0, 0.03, 0.36), (0.23, 0.34, 0.05), CARAMELO, C["raiz"], bevel=0.02)
caixa("c_peito", (0, -0.2, 0.26), (0.17, 0.03, 0.13), CREME, C["raiz"], bevel=0.03)
cil("c_nucleo", (0, -0.215, 0.26), 0.03, 0.03, 0.01, CALOR, C["raiz"], rot=(90, 0, 0), segs=10, bevel=0)
cil("c_pescoco", (0, -0.2, 0.39), 0.06, 0.06, 0.12, GRAFITE, C["cabeca"], rot=(-30, 0, 0), segs=12)
cil("c_coleira", (0, -0.205, 0.39), 0.072, 0.072, 0.035, COLEIRA, C["cabeca"], rot=(-30, 0, 0), segs=16, bevel=0.008)
cil("c_medalha", (0, -0.27, 0.35), 0.026, 0.026, 0.008, MEDALHA, C["cabeca"], rot=(60, 0, 0), segs=14, bevel=0.002)
casca("c_cranio", (0, -0.31, 0.53), (0.33, 0.28, 0.26), CREME, C["cabeca"], base=(0.9, 0.95), topo=(0.9, 0.9), bevel=0.06)
casca("c_testa", (0, -0.3, 0.645), (0.2, 0.2, 0.03), CARAMELO, C["cabeca"], bevel=0.01)
caixa("c_tela", (0, -0.443, 0.545), (0.23, 0.025, 0.12), TELA, C["cabeca"], bevel=0.035, segs=3)
for s, lado in ((1, "E"), (-1, "D")):
    cil("c_olho", (s * 0.058, -0.458, 0.545), 0.031, 0.031, 0.006, OLHO, C["olho" + lado], rot=(90, 0, 0), segs=16, bevel=0)
    casca("c_orelha", (s * 0.18, -0.29, 0.5), (0.045, 0.13, 0.23), CARAMELO, C["orelha" + lado], base=(0.8, 1.05), topo=(0.9, 0.8), bevel=0.02)
    cil("c_orelha_junta", (s * 0.16, -0.29, 0.625), 0.03, 0.03, 0.03, GRAFITE, C["orelha" + lado], rot=(0, 90, 0), segs=10)
casca("c_focinho", (0, -0.47, 0.445), (0.16, 0.13, 0.085), CREME, C["cabeca"], bevel=0.03)
esfera("c_nariz", (0, -0.535, 0.47), (0.032, 0.022, 0.024), GRAFITE, C["cabeca"], 16, 10)
LINGUA_OB = caixa("c_lingua", (0.02, -0.52, 0.395), (0.045, 0.03, 0.05), LINGUA, C["cabeca"], bevel=0.015)
for nome in ("FE", "FD", "TE", "TD"):
    j = C["pata" + nome]
    x, y = j.location.x, j.location.y
    cil("c_perna", (x, y, 0.145), 0.036, 0.033, 0.1, GRAFITE, j, segs=10)
    casca("c_bota", (x, y - 0.015, 0.06), (0.095, 0.13, 0.1), CARAMELO, j, base=(1.1, 1.1), topo=(0.85, 0.8), bevel=0.03)
    caixa("c_sola", (x, y - 0.015, 0.01), (0.09, 0.125, 0.02), GRAFITE, j, bevel=0.004)
    cil("c_brasa", (x, y - 0.0, -0.001), 0.028, 0.028, 0.004, BRASA_C, j, bevel=0, segs=10)
    CHAMAS_C.append(cil("c_chama", (x, y, -0.11), 0.03, 0.0, 0.2, CHAMA_C, j, rot=(180, 0, 0), bevel=0, segs=10))
pts = [Vector((0, 0.23, 0.33)), Vector((0, 0.29, 0.39)), Vector((0, 0.32, 0.46)), Vector((0, 0.315, 0.52))]
for k in range(3):
    entre("c_rabo", pts[k], pts[k + 1], 0.024 - k * 0.004, CARAMELO if k % 2 == 0 else CREME, C["rabo"])
esfera("c_ponta_rabo", pts[3] + Vector((0, 0, 0.02)), (0.035, 0.035, 0.035), LUZ_RABO, C["rabo"], 14, 10)
CHAMA_RABO = cil("c_chama_rabo", (0, 0.34, 0.33), 0.03, 0.0, 0.18, CHAMA_C, C["rabo"], rot=(-90, 0, 0), bevel=0, segs=10)
BORRAO_OB = cil("c_borrao", (0, -0.31, 0.71), 0.42, 0.42, 0.004, BORRAO, C["cabeca"], segs=40, bevel=0)
EIXO_OB = cil("c_eixo", (0, -0.31, 0.67), 0.025, 0.025, 0.05, GRAFITE, C["cabeca"], segs=10, bevel=0)
CACHORRO = [ob for ob in bpy.data.objects if ob not in ROBO]
ESC = 0.8  # um pouco menor que o primeiro rascunho (a cabeça fica abaixo da cintura do nosso robô)
C["raiz"].scale = (ESC, ESC, ESC)



# ---------- luz, mundo e câmera ----------
def luz(nome, tipo, loc, alvo, energia, tam=1.0, cor=(1, 1, 1)):
    d = bpy.data.lights.new(nome, tipo)
    d.energy = energia
    d.color = cor
    if tipo == "AREA":
        d.size = tam
    o = bpy.data.objects.new(nome, d)
    o.location = loc
    o.rotation_euler = (Vector(alvo) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    col.objects.link(o)


luz("chave", "AREA", (-3.0, -3.5, 3.8), (0, 0, 0.5), 520, 2.5, (1.0, 0.95, 0.88))
luz("preenche", "AREA", (3.5, -2.5, 1.8), (0, 0, 0.5), 220, 3.0, (0.85, 0.9, 1.0))
luz("recorte", "AREA", (0.5, 4.0, 3.5), (0, 0, 0.7), 520, 2.0)
world = bpy.data.worlds.new("estudio")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.20, 0.22, 0.24, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.7
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 600
scene.render.resolution_y = 760
try:
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.eevee.taa_render_samples = 48
    scene.eevee.use_raytracing = True
except Exception as e:
    print("eevee", e)
cam_d = bpy.data.cameras.new("cam")
cam = bpy.data.objects.new("cam", cam_d)
col.objects.link(cam)
scene.camera = cam
chao = cil("chao", (0, 0, -0.012), 3.5, 3.5, 0.024, mat_pbr("chao", (0.22, 0.25, 0.18), 0.0, 0.95), raiz, segs=48, bevel=0)
chao.parent = None
chao.matrix_world = Matrix.Translation((0, 0, -0.012))


def mirar(loc, alvo, lente=55):
    cam.location = loc
    cam.rotation_euler = (Vector(alvo) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    cam_d.lens = lente


def ver(robo, cachorro=True):
    for ob in ROBO:
        ob.hide_render = not robo
    for ob in CACHORRO:
        ob.hide_render = not cachorro


def pose_c(nome, onde=(0, 0, 0)):
    for j in C.values():
        j.rotation_euler = (0, 0, 0)
    C["raiz"].location = Vector((0, 0, 0.26 * ESC)) + Vector(onde)
    for s, lado in ((1, "E"), (-1, "D")):
        C["orelha" + lado].location = (s * 0.14, -0.29, 0.64)
    BORRAO_OB.hide_render = EIXO_OB.hide_render = nome != "voo_b"
    for ch in CHAMAS_C + [CHAMA_RABO]:
        ch.hide_render = True
    LINGUA_OB.hide_render = True
    borrao = None
    if nome == "sentado":
        C["raiz"].rotation_euler = (math.radians(-32), 0, 0)
        C["raiz"].location = Vector((0, 0, 0.235 * ESC)) + Vector(onde)
        C["cabeca"].rotation_euler = (math.radians(26), math.radians(14), 0)
        for t in ("TE", "TD"):
            C["pata" + t].rotation_euler = (math.radians(-58), 0, 0)
        for f in ("FE", "FD"):
            C["pata" + f].rotation_euler = (math.radians(32), 0, 0)
        C["rabo"].rotation_euler = (math.radians(30), 0, math.radians(25))
        LINGUA_OB.hide_render = False
    elif nome == "voo_a":
        C["raiz"].location = Vector((0, 0, 0.95)) + Vector(onde)
        C["raiz"].rotation_euler = (math.radians(4), 0, 0)  # o focinho um tiquinho para baixo, indo para a frente
        C["cabeca"].rotation_euler = (math.radians(-4), 0, 0)  # olhando para onde vai
        for f in ("FE", "FD"):
            C["pata" + f].rotation_euler = (math.radians(55), 0, 0)
        for t in ("TE", "TD"):
            C["pata" + t].rotation_euler = (math.radians(75), 0, 0)
        # orelhas e rabo para trás, levados pelo vento
        for s, lado in ((1, "E"), (-1, "D")):
            C["orelha" + lado].rotation_euler = (math.radians(98), 0, math.radians(-s * 14))
        C["rabo"].rotation_euler = (math.radians(-58), 0, 0)
        for ch in CHAMAS_C:
            ch.hide_render = False
        LINGUA_OB.hide_render = False
    elif nome == "paira":
        # parado no ar junto com o jogador: corpo quase reto, as quatro patas para baixo soprando os jatos,
        # orelhas soltas para os lados e o rabo abanando
        C["raiz"].location = Vector((0, 0, 0.95)) + Vector(onde)
        C["raiz"].rotation_euler = (math.radians(-8), 0, 0)
        C["cabeca"].rotation_euler = (math.radians(8), math.radians(-10), 0)
        for f in ("FE", "FD"):
            C["pata" + f].rotation_euler = (math.radians(-12), 0, 0)
        for t in ("TE", "TD"):
            C["pata" + t].rotation_euler = (math.radians(14), 0, 0)
        for s, lado in ((1, "E"), (-1, "D")):
            C["orelha" + lado].rotation_euler = (math.radians(10), math.radians(-s * 38), 0)
        C["rabo"].rotation_euler = (math.radians(-10), 0, math.radians(28))
        for ch in CHAMAS_C:
            ch.hide_render = False
        LINGUA_OB.hide_render = False
    elif nome == "voo_b":
        C["raiz"].location = Vector((0, 0, 0.95)) + Vector(onde)
        for s, lado in ((1, "E"), (-1, "D")):
            C["orelha" + lado].location = (0.0, -0.31, 0.68)
            C["orelha" + lado].rotation_euler = (0, math.radians(-s * 88), math.radians(25))
        for nome_p in ("FE", "FD", "TE", "TD"):
            C["pata" + nome_p].rotation_euler = (math.radians(10 if nome_p[0] == "F" else -10), 0, 0)
        C["rabo"].rotation_euler = (math.radians(20), 0, math.radians(-30))
    elif nome == "voo_c":
        C["raiz"].location = Vector((0, 0, 0.95)) + Vector(onde)
        C["raiz"].rotation_euler = (math.radians(-6), 0, 0)
        for s, lado in ((1, "E"), (-1, "D")):
            C["orelha" + lado].rotation_euler = (math.radians(-10), math.radians(-s * 92), 0)
        for f in ("FE", "FD"):
            C["pata" + f].rotation_euler = (math.radians(35), 0, 0)
        for t in ("TE", "TD"):
            C["pata" + t].rotation_euler = (math.radians(-35), 0, 0)
        C["rabo"].rotation_euler = (math.radians(-55), 0, 0)
        CHAMA_RABO.hide_render = False
    atualizar()
    return borrao


def pose_robo(nome, onde=(0, 0, 0)):
    for e in ROBO_J:
        e.rotation_euler = (0, 0, 0)
    raiz.location = Vector((0, 0, 0.42)) + Vector(onde)
    for ch in ROBO_CHAMAS:
        ch.hide_render = True
    if nome == "pe":
        for s, lado in ((1, "E"), (-1, "D")):
            J["cotovelo" + lado].rotation_euler = (R(-12), 0, 0)
            J["luva" + lado].rotation_euler = (0, 0, R(s * 90))
    elif nome == "paira":
        raiz.rotation_euler = (R(6), 0, 0)
        for s, lado in ((1, "E"), (-1, "D")):
            J["ombro" + lado].rotation_euler = (R(-8), R(-s * 10), 0)
            J["cotovelo" + lado].rotation_euler = (R(-25), 0, 0)
            J["luva" + lado].rotation_euler = (0, 0, R(s * 90))
            J["quadril" + lado].rotation_euler = (R(-12), 0, 0)
            J["joelho" + lado].rotation_euler = (R(22), 0, 0)
            J["tornozelo" + lado].rotation_euler = (R(-8), 0, 0)
            J["aleta" + lado].rotation_euler = (0, 0, R(-s * 30))
        for ch in ROBO_CHAMAS:
            ch.hide_render = False
    elif nome == "voo":
        raiz.rotation_euler = (R(72), 0, 0)
        cabeca.rotation_euler = (R(-55), 0, 0)
        for s, lado in ((1, "E"), (-1, "D")):
            J["ombro" + lado].rotation_euler = (R(18), R(-s * 14), 0)
            J["cotovelo" + lado].rotation_euler = (R(-10), 0, 0)
            J["quadril" + lado].rotation_euler = (R(6), R(-s * 3), 0)
            J["joelho" + lado].rotation_euler = (R(18), 0, 0)
            J["tornozelo" + lado].rotation_euler = (R(40), 0, 0)
            J["aleta" + lado].rotation_euler = (0, 0, R(-s * 55))
            J["luva" + lado].rotation_euler = (0, 0, R(s * 90))
        for ch in ROBO_CHAMAS:
            ch.hide_render = False
    atualizar()


def render(nome):
    caminho = os.path.join(PASTA, "cachorro_%s.png" % nome)
    scene.render.filepath = caminho
    bpy.ops.render.render(write_still=True)


CASINHA = os.environ.get("CASINHA")
if CASINHA:
    # a casinha do cachorro: feita pelo mesmo povo, chapa creme, telhado caramelo, friso azul da coleira e a
    # medalha laranja em cima da porta; uma almofada azul dentro. A porta fica para -Y (a frente).
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    base = junta("casinha", (0, 0, 0))
    L, P, A = 0.78, 0.92, 0.52  # largura, fundo, altura da parede
    caixa("casinha_piso", (0, 0, 0.03), (L + 0.06, P + 0.06, 0.06), GRAFITE, base, bevel=0.01)
    for s in (1, -1):
        caixa("casinha_parede", (s * (L / 2 - 0.025), 0, 0.06 + A / 2), (0.05, P, A), CREME, base, bevel=0.012)
    caixa("casinha_fundo", (0, P / 2 - 0.025, 0.06 + A / 2), (L, 0.05, A), CREME, base, bevel=0.012)
    # a frente com a porta: dois montantes e a verga
    porta = 0.36
    for s in (1, -1):
        caixa("casinha_frente", (s * (porta / 2 + (L - porta) / 4), -P / 2 + 0.025, 0.06 + A / 2), ((L - porta) / 2, 0.05, A), CREME, base, bevel=0.012)
    caixa("casinha_verga", (0, -P / 2 + 0.025, 0.06 + A - 0.06), (porta, 0.05, 0.12), CREME, base, bevel=0.012)
    # as duas águas do telhado e a cumeeira
    for s in (1, -1):
        caixa("casinha_telhado", (s * 0.235, 0, 0.06 + A + 0.15), (0.56, P + 0.14, 0.04), CARAMELO, base, rot=(0, s * 33, 0), bevel=0.012)
    cil("casinha_cumeeira", (0, 0, 0.06 + A + 0.3), 0.03, 0.03, P + 0.16, COLEIRA, base, rot=(90, 0, 0), segs=12, bevel=0.004)
    # os oitões (os triângulos de cima, na frente e atrás)
    for y in (-P / 2 + 0.025, P / 2 - 0.025):
        bm = bmesh.new()
        vs = [bm.verts.new(v) for v in ((-L / 2, y - 0.025, 0.06 + A), (L / 2, y - 0.025, 0.06 + A), (0, y - 0.025, 0.06 + A + 0.27),
                                        (-L / 2, y + 0.025, 0.06 + A), (L / 2, y + 0.025, 0.06 + A), (0, y + 0.025, 0.06 + A + 0.27))]
        bm.faces.new((vs[0], vs[1], vs[2]))
        bm.faces.new((vs[5], vs[4], vs[3]))
        for a, b in ((0, 1), (1, 2), (2, 0)):
            bm.faces.new((vs[a], vs[b], vs[b + 3], vs[a + 3]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        malha("casinha_oitao", bm, CREME, base, 0, 1)
    # friso azul em volta e a medalha laranja em cima da porta
    caixa("casinha_friso", (0, -P / 2 - 0.004, 0.06 + A - 0.005), (L + 0.01, 0.012, 0.03), COLEIRA, base, bevel=0.004)
    cil("casinha_medalha", (0, -P / 2 - 0.008, 0.06 + A + 0.1), 0.05, 0.05, 0.014, MEDALHA, base, rot=(90, 0, 0), segs=20, bevel=0.003)
    esfera("casinha_almofada", (0, 0.08, 0.1), (0.3, 0.34, 0.06), COLEIRA, base, 20, 10)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in bpy.data.objects:
        if ob.type in ("MESH", "EMPTY"):
            ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=CASINHA, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_lights=False, export_cameras=False)
    print("exportado", CASINHA)
    os._exit(0)
EXPORTAR = os.environ.get("EXPORTAR")
if EXPORTAR:
    # POSE=pe|sentado|voo_a|voo_b|voo_c: só o cachorro, com as chamas e o borrão só no voo que usa
    POSE = os.environ.get("POSE", "pe")
    pose_c("pe" if POSE == "jogo" else POSE)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in CACHORRO:
        if POSE == "jogo":
            if ob not in (CHAMA_RABO, BORRAO_OB, EIXO_OB):
                ob.select_set(True)
        elif not ob.hide_render:
            ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=EXPORTAR, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_lights=False, export_cameras=False)
    print("exportado", EXPORTAR)
    os._exit(0)
for l in LAMINAS:
    l.hide_render = True
ver(False)
pose_c("pe")
mirar((-0.9, -1.72, 0.66), (0, -0.04, 0.29), 50)
render("frente")
mirar((2.0, -0.2, 0.5), (0, 0, 0.29), 50)
render("lado")
pose_c("sentado")
mirar((-1.0, -1.56, 0.58), (0, -0.08, 0.26), 50)
render("sentado")
SO_A = os.environ.get("SO_A")
for k in (("a",) if SO_A else ("a", "b", "c")):
    pose_c("voo_" + k)
    mirar((-1.3, -1.65, 1.3), (0, -0.05, 0.98), 50)
    render("voo_" + k)
pose_c("voo_a")
mirar((1.9, -0.3, 1.08), (0, 0.02, 0.98), 50)
render("voo_lado")
pose_c("paira")
mirar((-1.25, -1.65, 1.18), (0, -0.05, 0.9), 50)
render("paira")
ver(True)
for l in LAMINAS:
    l.hide_render = True
pose_robo("pe", (0.45, 0, 0))
pose_c("sentado", (-0.35, -0.1, 0))
mirar((-0.6, -3.4, 1.0), (0.05, 0, 0.55), 50)
render("escala")
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.42, 0.58, 0.78, 1)
chao.hide_render = True
pose_robo("voo", (0.15, 0.5, 1.15))
pose_c("voo_a", (-0.15, -0.45, 0.05))
mirar((-3.6, 0.2, 1.6), (0.0, 0.0, 1.22), 34)
render("junto")
pose_robo("paira", (0.3, 0, 0.9))
pose_c("paira", (-0.42, -0.25, 0.25))
mirar((-1.4, -3.6, 1.75), (-0.05, 0, 1.38), 40)
render("junto_paira")
print("pronto cachorro")
os._exit(0)
