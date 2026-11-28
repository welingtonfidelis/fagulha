# Os amigos novos (2026-11-28, pedido do usuário: "adorei a ideia dos amigos, vamos fazer"; rascunho aprovado com
# "pode levar"). Quatro robôs com o corpo do nosso (robo_v2.py: o mesmo esqueleto,
# então o jogo anima igual), cada um com cores, roupa e um objeto próprios: o foguista do Comboio da Neve, o marujo
# do navio encalhado, o jardineiro da Boca do Degelo e o sanfoneiro do vilarejo. Sem arma na luva (são amigos).
#   VARIANTE=foguista|marujo|jardineiro|sanfoneiro blender -b --factory-startup -P tools/vale/amigos.py -- <pasta>/x.png
# Grava <pasta>/<variante>_{frente,lado,costas,achado,base}.png (os painéis do rascunho).
# EXPORTAR=<arquivo.glb> exporta o modelo; POSE=jogo é o do jogo (assets/vale/amigos/<variante>.glb): em pé, com o
# esqueleto do nosso robô e, presos no punho direito, os objetos de usar (nomes com "mao_", o jogo mostra na hora:
# a pá, a vara com a junta "ponta_vara" e o regador com a junta "bico_regador"). POSE=pe|festa ficou para as fotos.
import math
import os

AQUI = os.path.dirname(os.path.abspath(__file__))
VARIANTE = os.environ.get("VARIANTE", "foguista")
_fonte = open(os.path.join(AQUI, "robo_v2.py"), encoding="utf-8").read().split("# ---- fim do corpo:")[0]
exec(compile(_fonte, os.path.join(AQUI, "robo_v2.py"), "exec"))  # noqa: S102 (o corpo e o esqueleto do nosso robô)

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

PASTA = os.path.dirname(SAIDA)
os.makedirs(PASTA, exist_ok=True)
LADOS = ((1, "E"), (-1, "D"))
_tirar("cano_calco", "cano", "luz_arma", "antena", "ponta_antena")
bpy.data.objects.remove(crista)


def tingir(mat, rgb, metal=None, rug=None):
    p = mat.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = tuple(rgb) + (1,)
    if metal is not None:
        p.inputs["Metallic"].default_value = metal
    if rug is not None:
        p.inputs["Roughness"].default_value = rug


def brilho(mat, rgb):
    mat.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = tuple(rgb) + (1,)


def trocar(nomes, mat):
    for ob in bpy.data.objects:
        if ob.type == "MESH" and ob.name.split(".")[0] in nomes:
            ob.data.materials[0] = mat


def vidro_gelo(nome, cor, alfa):
    m = mat_pbr(nome, cor, 0.0, 0.08)
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Alpha"].default_value = alfa
    p.inputs["Emission Color"].default_value = (0.35, 0.6, 0.8, 1)
    p.inputs["Emission Strength"].default_value = 0.25
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        m.blend_method = "BLEND"
    return m


def meio_disco(nome, centro, r, esp, mat, pai, segs=20, rot=(0, 0, 0), bevel=0.006):
    """Meia-lua de pé no plano XZ (o arco para cima), com espessura em Y."""
    bm = bmesh.new()
    frente, tras = [], []
    for k in range(segs + 1):
        a = math.pi * k / segs
        frente.append(bm.verts.new((math.cos(a) * r, -esp * 0.5, math.sin(a) * r)))
        tras.append(bm.verts.new((math.cos(a) * r, esp * 0.5, math.sin(a) * r)))
    bm.faces.new(frente)
    bm.faces.new(list(reversed(tras)))
    for k in range(segs):
        bm.faces.new((frente[k], frente[k + 1], tras[k + 1], tras[k]))
    bm.faces.new((frente[segs], frente[0], tras[0], tras[segs]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    m = Matrix.Translation(centro) @ Matrix.Rotation(R(rot[2]), 4, "Z") @ Matrix.Rotation(R(rot[1]), 4, "Y") \
        @ Matrix.Rotation(R(rot[0]), 4, "X")
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    return malha(nome, bm, mat, pai, bevel, 1)


def entre(nome, a, b, r, mat, pai, segs=10, r2=None):
    a, b = Vector(a), Vector(b)
    d = b - a
    bm = bmesh.new()
    q = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r if r2 is None else r2, depth=d.length,
                          matrix=Matrix.Translation((a + b) * 0.5) @ q)
    return malha(nome, bm, mat, pai, 0, 1)


def estrela(nome, centro, r, esp, mat, pai, rot=(90, 0, 0)):
    bm = bmesh.new()
    pts = []
    for k in range(10):
        a = math.pi * 0.5 + k * math.pi / 5
        rr = r if k % 2 == 0 else r * 0.45
        pts.append((math.cos(a) * rr, math.sin(a) * rr))
    f0 = [bm.verts.new((x, y, -esp * 0.5)) for x, y in pts]
    f1 = [bm.verts.new((x, y, esp * 0.5)) for x, y in pts]
    bm.faces.new(list(reversed(f0)))
    bm.faces.new(f1)
    for k in range(10):
        bm.faces.new((f0[k], f0[(k + 1) % 10], f1[(k + 1) % 10], f1[k]))
    m = Matrix.Translation(centro) @ Matrix.Rotation(R(rot[2]), 4, "Z") @ Matrix.Rotation(R(rot[1]), 4, "Y") \
        @ Matrix.Rotation(R(rot[0]), 4, "X")
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    return malha(nome, bm, mat, pai, 0, 1)


def listras_tronco(mat, zs, alt=0.022):
    # faixas em volta do tronco, seguindo o afinamento dele (base 0,66 x 0,82 em z 0,48, topo 1 em z 0,67)
    for z in zs:
        f = (z - 0.48) / 0.19
        larg = 0.27 * (0.66 + 0.34 * f) + 0.012
        fund = 0.20 * (0.82 + 0.18 * f) + 0.012
        caixa("listra", (0, 0, z), (larg, fund, alt), mat, tronco, bevel=0.03, segs=2)


# ---------- materiais comuns dos objetos ----------
MADEIRA = mat_pbr("madeira", (0.30, 0.17, 0.08), 0.0, 0.8)
MADEIRA_CLARA = mat_pbr("madeira_clara", (0.50, 0.33, 0.16), 0.0, 0.75)
FERRO = mat_pbr("ferro", (0.10, 0.10, 0.11), 0.7, 0.45)
LATAO = mat_pbr("latao", (0.72, 0.50, 0.16), 0.85, 0.3)
NEVE = mat_pbr("neve", (0.85, 0.88, 0.92), 0.0, 0.6)
GELO = vidro_gelo("gelo", (0.55, 0.78, 0.92), 0.42)
AGUA = vidro_gelo("agua", (0.10, 0.35, 0.45), 0.75)
TERRA = mat_pbr("terra", (0.16, 0.10, 0.06), 0.0, 0.95)
FOLHA = mat_pbr("folha", (0.16, 0.42, 0.10), 0.0, 0.6)
FOGO = mat_luz("fogo", (1.0, 0.45, 0.10), 9.0)
BRASA = mat_luz("brasa", (1.0, 0.25, 0.04), 3.0)
PEDRA = mat_pbr("pedra", (0.32, 0.31, 0.29), 0.0, 0.9)
NOTA = mat_luz("nota", (1.0, 0.85, 0.3), 3.0)
GOTA = mat_luz("gota", (0.4, 0.8, 1.0), 1.5)
BRANCO = mat_pbr("branco", (0.80, 0.80, 0.78), 0.0, 0.5)
VERMELHO = mat_pbr("vermelho", (0.62, 0.05, 0.04), 0.0, 0.5)
PRETO_M = mat_pbr("preto", (0.03, 0.03, 0.035), 0.0, 0.5)

FICHA = {}

# ---------- cada amigo: cores, roupa e o objeto ----------
if VARIANTE == "foguista":
    tingir(BRANCA, (0.40, 0.07, 0.04))
    tingir(AZUL, (0.045, 0.045, 0.05))
    tingir(LARANJA, (0.72, 0.50, 0.16), 0.8, 0.3)
    brilho(OLHOS, (1.0, 0.72, 0.30))
    BONE = mat_pbr("bone", (0.06, 0.12, 0.30), 0.0, 0.7)
    # o boné de maquinista, listrado, com os óculos de proteção na frente
    cil("bone_copa", (0, 0.015, 1.12), 0.17, 0.19, 0.1, BONE, cabeca, segs=24, bevel=0.02)
    esfera("bone_topo", (0, 0.015, 1.17), (0.19, 0.19, 0.045), BONE, cabeca, 24, 10)
    for k in range(8):
        a = k * math.tau / 8 + math.pi / 8
        caixa("bone_listra", (math.sin(a) * 0.183, 0.015 - math.cos(a) * 0.183, 1.125), (0.014, 0.006, 0.09), BRANCO, cabeca,
              rot=(0, 0, math.degrees(a)), bevel=0.002)
    cil("bone_aba", (0, -0.175, 1.075), 0.11, 0.11, 0.014, BONE, cabeca, rot=(-10, 0, 0), segs=20, bevel=0.005)
    cil("oculos_tira", (0, 0.015, 1.1), 0.176, 0.178, 0.022, PRETO_M, cabeca, segs=24, bevel=0.003)
    for s in (1, -1):
        cil("oculos_aro", (s * 0.048, -0.17, 1.14), 0.036, 0.036, 0.03, LATAO, cabeca, rot=(80, 0, 0), segs=16, bevel=0.005)
        cil("oculos_vidro", (s * 0.048, -0.186, 1.143), 0.027, 0.027, 0.004, VIDRO, cabeca, rot=(80, 0, 0), segs=16, bevel=0)
    # o lenço no pescoço e a pá de carvão nas costas
    LENCO = mat_pbr("lenco", (0.20, 0.42, 0.72), 0.0, 0.7)
    caixa("lenco", (0, -0.112, 0.632), (0.2, 0.018, 0.1), LENCO, tronco, base=(0.12, 1), rot=(-12, 0, 0), bevel=0.006)
    cil("lenco_volta", (0, 0, 0.69), 0.07, 0.07, 0.03, LENCO, tronco, segs=14, bevel=0.008)
    entre("pa_cabo", (-0.1, 0.235, 0.36), (0.16, 0.235, 0.86), 0.015, MADEIRA_CLARA, costas)
    entre("pa_pega", (0.13, 0.235, 0.88), (0.21, 0.235, 0.84), 0.016, MADEIRA, costas)
    caixa("pa_lamina", (-0.15, 0.24, 0.27), (0.14, 0.022, 0.16), FERRO, costas, base=(1, 0.8), topo=(0.8, 1), rot=(0, -27, 0), bevel=0.008)
    FICHA = {"titulo": "O foguista do Comboio da Neve", "cor": (0.40, 0.07, 0.04)}
elif VARIANTE == "marujo":
    tingir(BRANCA, (0.74, 0.75, 0.73))
    tingir(AZUL, (0.02, 0.05, 0.20))
    tingir(LARANJA, (0.62, 0.05, 0.04))
    listras_tronco(AZUL, (0.52, 0.575, 0.63))
    # o quepe: topo branco largo, faixa azul, pala preta e a âncora dourada
    cil("quepe_faixa", (0, 0.01, 1.115), 0.18, 0.185, 0.07, AZUL, cabeca, segs=24, bevel=0.01)
    cil("quepe_topo", (0, 0.025, 1.17), 0.225, 0.215, 0.05, BRANCO, cabeca, rot=(6, 0, 0), segs=26, bevel=0.02)
    cil("quepe_pala", (0, -0.19, 1.085), 0.13, 0.13, 0.014, PRETO_M, cabeca, rot=(-14, 0, 0), segs=20, bevel=0.005)
    caixa("ancora", (0, -0.192, 1.12), (0.014, 0.008, 0.05), LATAO, cabeca, bevel=0.002)
    caixa("ancora_braco", (0, -0.192, 1.103), (0.045, 0.008, 0.012), LATAO, cabeca, bevel=0.002)
    cil("ancora_aro", (0, -0.192, 1.15), 0.012, 0.012, 0.008, LATAO, cabeca, rot=(90, 0, 0), segs=10, bevel=0)
    # o cachecol vermelho e a vara de pesca nas costas
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=18, radius1=0.105, radius2=0.1, depth=0.05,
                          matrix=Matrix.Translation((0, 0, 0.695)))
    cachecol = malha("cachecol", bm, LARANJA, tronco, 0, 1)
    md = cachecol.modifiers.new("grossura", "SOLIDIFY")
    md.thickness = 0.03
    caixa("cachecol_ponta", (0.07, -0.11, 0.62), (0.05, 0.02, 0.13), LARANJA, tronco, rot=(-10, 0, -8), bevel=0.008)
    entre("vara", (0.16, 0.235, 0.36), (-0.28, 0.25, 1.45), 0.011, MADEIRA_CLARA, costas, r2=0.005)
    cil("carretel", (0.105, 0.26, 0.5), 0.03, 0.03, 0.025, LATAO, costas, rot=(0, 90, 0), segs=12, bevel=0.003)
    FICHA = {"titulo": "O marujo do navio encalhado", "cor": (0.02, 0.05, 0.20)}
elif VARIANTE == "jardineiro":
    tingir(BRANCA, (0.20, 0.32, 0.11))
    tingir(AZUL, (0.50, 0.21, 0.08))
    tingir(LARANJA, (0.85, 0.65, 0.10))
    brilho(OLHOS, (0.65, 1.0, 0.35))
    PALHA = mat_pbr("palha", (0.78, 0.60, 0.28), 0.0, 0.85)
    BORRACHA = mat_pbr("borracha", (0.85, 0.62, 0.05), 0.0, 0.4)
    LONA = mat_pbr("lona", (0.62, 0.50, 0.34), 0.0, 0.9)
    trocar(("bota", "pe", "bico"), BORRACHA)
    # o chapéu de palha com a fita e uma flor
    cil("chapeu_aba", (0, 0.01, 1.085), 0.33, 0.32, 0.018, PALHA, cabeca, segs=32, bevel=0.006)
    cil("chapeu_copa", (0, 0.01, 1.15), 0.175, 0.15, 0.12, PALHA, cabeca, segs=26, bevel=0.02)
    cil("chapeu_fita", (0, 0.01, 1.112), 0.178, 0.175, 0.03, AZUL, cabeca, segs=26, bevel=0.004)
    for k in range(5):
        a = k * math.tau / 5
        esfera("petala", (0.13 + math.cos(a) * 0.022, -0.115, 1.115 + math.sin(a) * 0.022), (0.018, 0.008, 0.018), BRANCO, cabeca, 12, 8)
    esfera("miolo", (0.13, -0.122, 1.115), (0.012, 0.008, 0.012), LARANJA, cabeca, 10, 6)
    # o avental com o bolso e a pazinha
    caixa("avental", (0, -0.112, 0.5), (0.22, 0.016, 0.3), LONA, tronco, base=(1.1, 1), rot=(-4, 0, 0), bevel=0.01)
    caixa("bolso", (0.0, -0.125, 0.43), (0.12, 0.012, 0.07), LONA, tronco, bevel=0.006)
    entre("pazinha", (0.03, -0.128, 0.44), (0.05, -0.128, 0.53), 0.008, MADEIRA_CLARA, tronco)
    for s in (1, -1):
        entre("alca", (s * 0.08, -0.115, 0.645), (s * 0.08, 0.1, 0.665), 0.008, LONA, tronco)
    FICHA = {"titulo": "O jardineiro da Boca do Degelo", "cor": (0.20, 0.32, 0.11)}
elif VARIANTE == "sanfoneiro":
    tingir(BRANCA, (0.24, 0.10, 0.33))
    tingir(AZUL, (0.75, 0.52, 0.06))
    tingir(LARANJA, (0.80, 0.76, 0.66))
    brilho(OLHOS, (1.0, 0.55, 0.75))
    COURO = mat_pbr("couro", (0.36, 0.20, 0.09), 0.0, 0.7)
    COURO_CLARO = mat_pbr("couro_claro", (0.72, 0.52, 0.26), 0.0, 0.7)
    # o chapéu de couro de meia-lua, com as estrelinhas na frente
    esfera("chapeu_copa", (0, 0.02, 1.1), (0.19, 0.2, 0.12), COURO, cabeca, 24, 12)
    aba = cil("chapeu_aba", (0, 0.02, 1.05), 0.25, 0.25, 0.018, COURO, cabeca, segs=32, bevel=0.005)
    aba.scale = (1.08, 1.0, 1.0)
    meio_disco("chapeu_meia_lua", (0, -0.21, 1.05), 0.27, 0.025, COURO, cabeca, rot=(-12, 0, 0))
    meio_disco("chapeu_meia_lua_tras", (0, 0.25, 1.05), 0.2, 0.025, COURO, cabeca, rot=(12, 0, 0))
    meio_disco("chapeu_borda", (0, -0.224, 1.05), 0.255, 0.006, COURO_CLARO, cabeca, rot=(-12, 0, 0), bevel=0)
    meio_disco("chapeu_miolo", (0, -0.228, 1.05), 0.235, 0.006, COURO, cabeca, rot=(-12, 0, 0), bevel=0)
    for k, (x, z, r) in enumerate(((0, 1.25, 0.03), (-0.12, 1.2, 0.022), (0.12, 1.2, 0.022), (-0.19, 1.11, 0.018), (0.19, 1.11, 0.018))):
        estrela("estrela", (x, -0.236 + (z - 1.05) * 0.208, z - 0.01), r, 0.008, COURO_CLARO, cabeca, rot=(78, 0, 0))
    caixa("lenco", (0, -0.112, 0.632), (0.2, 0.018, 0.1), VERMELHO, tronco, base=(0.12, 1), rot=(-12, 0, 0), bevel=0.006)
    cil("lenco_volta", (0, 0, 0.69), 0.07, 0.07, 0.03, VERMELHO, tronco, segs=14, bevel=0.008)
    FICHA = {"titulo": "O sanfoneiro do vilarejo", "cor": (0.24, 0.10, 0.33)}


# ---------- a sanfona (o sanfoneiro) ----------
SANF_VERM = mat_pbr("sanfona", (0.62, 0.06, 0.06), 0.1, 0.35)
SANF_PERO = mat_pbr("sanfona_perola", (0.85, 0.82, 0.74), 0.1, 0.3)


def sanfona(pe, pd, pai, abre=1.0, frente=Vector((0, -1, 0))):
    """A sanfona entre dois pontos (as duas mãos): o teclado do lado direito do sanfoneiro, os baixos do esquerdo,
    o fole no meio fazendo um leque para a frente."""
    pe, pd = Vector(pe), Vector(pd)
    eixo = (pe - pd).normalized()
    meio = (pe + pd) * 0.5
    objs = []
    for nome, p, sinal in (("teclado", pd, 1.0), ("baixos", pe, -1.0)):
        c = p + eixo * sinal * 0.0
        objs.append(caixa("sanfona_" + nome, c, (0.07, 0.09, 0.22), SANF_VERM, pai, bevel=0.012))
        if nome == "teclado":
            for k in range(7):
                objs.append(caixa("tecla", c + Vector((0, 0, -0.08 + k * 0.026)) - eixo * 0.0 + frente * 0.048, (0.06, 0.006, 0.02), SANF_PERO, pai, bevel=0.002))
        else:
            for k in range(4):
                for j in range(2):
                    objs.append(cil("botao", c + Vector((-0.012 + j * 0.024, 0, -0.06 + k * 0.04)) + frente * 0.048, 0.008, 0.008, 0.008, SANF_PERO, pai, rot=(90, 0, 0), segs=8, bevel=0))
    n = 7
    for k in range(n):
        f = (k + 0.5) / n
        p = pd.lerp(pe, f) + frente * math.sin(f * math.pi) * 0.05 * abre
        mat = PRETO_M if k % 2 == 0 else BRANCO
        lar = 0.036 if k % 2 == 0 else 0.012
        ang = math.degrees(math.atan2(eixo.y, eixo.x))
        objs.append(caixa("fole", p, (lar * (0.6 + abre * 0.6), 0.085, 0.2), mat, pai, rot=(0, 0, ang), bevel=0.004))
    return objs


SANF_PE = []
if VARIANTE == "sanfoneiro":
    # em pé, a sanfona fechada na frente da barriga, presa pela correia nos ombros
    SANF_PE = sanfona((0.13, -0.17, 0.5), (-0.13, -0.17, 0.5), tronco, abre=0.15)
    for s in (1, -1):
        SANF_PE.append(entre("correia", (s * 0.11, -0.13, 0.6), (s * 0.1, -0.06, 0.69), 0.012, PRETO_M, tronco))
        SANF_PE.append(entre("correia", (s * 0.1, -0.06, 0.69), (s * 0.1, 0.12, 0.67), 0.012, PRETO_M, tronco))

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
    return o


luz("chave", "AREA", (-3.0, -3.5, 3.8), (0, 0, 0.6), 520, 2.5, (1.0, 0.95, 0.88))
luz("preenche", "AREA", (3.5, -2.5, 1.8), (0, 0, 0.6), 220, 3.0, (0.85, 0.9, 1.0))
luz("recorte", "AREA", (0.5, 4.0, 3.5), (0, 0, 0.8), 520, 2.0)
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
CHAO_M = mat_pbr("chao", (0.22, 0.25, 0.18), 0.0, 0.95)
chao = cil("chao", (0, 0, -0.012), 3.5, 3.5, 0.024, CHAO_M, raiz, segs=48, bevel=0)
chao.parent = None
chao.matrix_world = Matrix.Translation((0, 0, -0.012))
FIXOS = {ob.name for ob in bpy.data.objects}


def mirar(loc, alvo, lente=55):
    cam.location = loc
    cam.rotation_euler = (Vector(alvo) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    cam_d.type = "PERSP"
    cam_d.lens = lente


TODAS = [raiz, tronco, cabeca, costas] + list(J.values())


def pose(nome):
    for e in TODAS:
        e.rotation_euler = (0, 0, 0)
    raiz.location = (0, 0, 0.42)
    for ch in CHAMAS:
        ch.hide_render = True
    for l in LAMINAS:
        l.hide_render = True
    if nome == "pe":
        for s, lado in LADOS:
            J["cotovelo" + lado].rotation_euler = (R(-12), 0, 0)
            J["luva" + lado].rotation_euler = (0, 0, R(s * 90))
            J["ombro" + lado].rotation_euler = (0, R(-s * 6), 0)
    elif nome == "sentado_chao":
        raiz.location = (0, 0, 0.14)
        tronco.rotation_euler = (R(14), 0, 0)
        cabeca.rotation_euler = (R(30), 0, R(8))
        for s, lado in LADOS:
            J["quadril" + lado].rotation_euler = (R(-84), R(-s * 6), 0)
            J["joelho" + lado].rotation_euler = (R(8), 0, 0)
            J["ombro" + lado].rotation_euler = (R(-28), R(-s * 8), 0)
            J["cotovelo" + lado].rotation_euler = (R(-34), 0, 0)
            J["luva" + lado].rotation_euler = (0, 0, R(s * 90))
    elif nome == "banco":
        raiz.location = (0, 0, 0.27)
        for s, lado in LADOS:
            J["quadril" + lado].rotation_euler = (R(-90), R(-s * 4), 0)
            J["joelho" + lado].rotation_euler = (R(88), 0, 0)
            J["luva" + lado].rotation_euler = (0, 0, R(s * 90))
    atualizar()


def esconder(*nomes):
    for ob in bpy.data.objects:
        if ob.name.split(".")[0] in nomes:
            ob.hide_render = True


def apoio(ob):
    """Junta de referência no mundo (para colocar os objetos de cada painel)."""
    return ob.matrix_world.translation.copy()


def pega(lado):
    """O ponto da mão onde um cabo passa (entre o punho e os nós dos dedos)."""
    return apoio(J["punho" + lado]).lerp(apoio(J["dedos" + lado]), 0.6)


def render(nome):
    caminho = os.path.join(PASTA, "%s_%s.png" % (VARIANTE, nome))
    scene.render.filepath = caminho
    bpy.ops.render.render(write_still=True)
    print("painel", caminho)


def limpar():
    for ob in list(bpy.data.objects):
        if ob.name not in FIXOS and ob.type in ("MESH", "EMPTY", "LIGHT"):
            bpy.data.objects.remove(ob)


def fogueira(c, chama=True):
    c = Vector(c)
    for k in range(6):
        a = k * math.tau / 6
        entre("tora", c + Vector((math.cos(a) * 0.28, math.sin(a) * 0.28, 0.03)), c + Vector((math.cos(a) * 0.05, math.sin(a) * 0.05, 0.2)), 0.035, MADEIRA, raiz)
    for k in range(10):
        a = k * math.tau / 10
        esfera("pedra", c + Vector((math.cos(a) * 0.36, math.sin(a) * 0.36, 0.03)), (0.07, 0.06, 0.05), PEDRA, raiz, 10, 6)
    if chama:
        cil("chama", c + Vector((0, 0, 0.3)), 0.13, 0.0, 0.42, FOGO, raiz, segs=10, bevel=0)
        cil("chama", c + Vector((0.06, 0.03, 0.24)), 0.07, 0.0, 0.3, FOGO, raiz, segs=8, bevel=0)
        esfera("brasa", c + Vector((0, 0, 0.06)), (0.16, 0.16, 0.05), BRASA, raiz, 12, 6)
        d = bpy.data.lights.new("luz_fogo", "POINT")
        d.energy = 120
        d.color = (1.0, 0.55, 0.2)
        o = bpy.data.objects.new("luz_fogo", d)
        o.location = c + Vector((0, 0, 0.5))
        col.objects.link(o)


def pa_na_mao(lado, ponta_para):
    g = pega(lado)
    d = (Vector(ponta_para) - g).normalized()
    entre("pa_cabo", g - d * 0.25, g + d * 0.55, 0.016, MADEIRA_CLARA, raiz)
    ang = math.degrees(math.atan2(d.x, -d.y))
    caixa("pa_lamina", g + d * 0.65, (0.15, 0.2, 0.025), FERRO, raiz, base=(0.8, 1), rot=(math.degrees(math.asin(max(-1, min(1, d.z)))), 0, ang), bevel=0.008)


def caixote(c, tam, rot=(0, 0, 0)):
    caixa("caixote", c, tam, MADEIRA_CLARA, raiz, rot=rot, bevel=0.01)
    for dz in (-0.33, 0.33):
        caixa("ripa", Vector(c) + Vector((0, 0, dz * tam[2])), (tam[0] + 0.01, tam[1] + 0.01, 0.03), MADEIRA, raiz, rot=rot, bevel=0.004)


def nota(c, esc=1.0):
    c = Vector(c)
    esfera("nota", c, (0.03 * esc, 0.02 * esc, 0.022 * esc), NOTA, raiz, 12, 8)
    caixa("nota_haste", c + Vector((0.026, 0, 0.06)) * esc, (0.008 * esc, 0.008 * esc, 0.12 * esc), NOTA, raiz, bevel=0)
    caixa("nota_bandeira", c + Vector((0.045, 0, 0.11)) * esc, (0.04 * esc, 0.008 * esc, 0.02 * esc), NOTA, raiz, rot=(0, -30, 0), bevel=0)


# ---------- exportar (EXPORTAR=arquivo.glb, POSE=pe|festa) ----------
def _do_robo(ob):
    while ob.parent is not None:
        ob = ob.parent
    return ob == raiz


EXPORTAR = os.environ.get("EXPORTAR")
if EXPORTAR:
    POSE = os.environ.get("POSE", "pe")
    if POSE == "jogo":
        pose("pe")
        mao = J["punhoD"]
        g = pega("D")
        if VARIANTE == "foguista":
            # a pá de mexer o fogo: o cabo passa pela mão e a lâmina vai para a frente
            d = Vector((0.0, -1.0, -0.1)).normalized()
            entre("mao_pa_cabo", g - d * 0.22, g + d * 0.56, 0.016, MADEIRA_CLARA, mao)
            caixa("mao_pa_lamina", g + d * 0.66, (0.15, 0.2, 0.025), FERRO, mao, base=(0.8, 1),
                  rot=(math.degrees(math.asin(d.z)), 0, math.degrees(math.atan2(d.x, -d.y))), bevel=0.008)
        elif VARIANTE == "marujo":
            # a vara de pesca, para a frente e para cima, com a ponta marcada (a linha sai dali)
            d = Vector((0.0, -0.5, 0.866)).normalized()
            entre("mao_vara", g - d * 0.14, g + d * 1.15, 0.011, MADEIRA_CLARA, mao, r2=0.005)
            cil("mao_carretel", g + d * 0.06 + Vector((0.035, 0, 0)), 0.03, 0.03, 0.025, LATAO, mao, rot=(0, 90, 0), segs=12, bevel=0.003)
            junta("ponta_vara", tuple(g + d * 1.15), mao)
        elif VARIANTE == "jardineiro":
            # o regador: a alça passa pela mão, o corpo pende embaixo e o bico vai para a frente
            REGADOR = mat_pbr("regador", (0.24, 0.42, 0.50), 0.5, 0.35)
            c = g + Vector((0, -0.02, -0.15))
            cil("mao_regador", c, 0.075, 0.068, 0.15, REGADOR, mao, segs=18, bevel=0.01)
            entre("mao_regador_alca", g + Vector((0, 0.07, -0.07)), g + Vector((0, 0.06, 0.0)), 0.01, REGADOR, mao)
            entre("mao_regador_alca", g + Vector((0, 0.06, 0.0)), g + Vector((0, -0.09, 0.0)), 0.01, REGADOR, mao)
            entre("mao_regador_alca", g + Vector((0, -0.09, 0.0)), g + Vector((0, -0.09, -0.07)), 0.01, REGADOR, mao)
            b0 = c + Vector((0, -0.06, -0.03))
            b1 = c + Vector((0, -0.25, 0.08))
            entre("mao_regador_bico", b0, b1, 0.014, REGADOR, mao, r2=0.009)
            cil("mao_regador_crivo", b1 + Vector((0, -0.01, 0.006)), 0.024, 0.02, 0.014, REGADOR, mao, rot=(60, 0, 0), segs=14, bevel=0.002)
            junta("bico_regador", tuple(b1 + Vector((0, -0.02, 0.012))), mao)
        atualizar()
    elif POSE == "pe":
        pose("pe")
    elif VARIANTE == "foguista":
        esconder("pa_cabo", "pa_pega", "pa_lamina")
        for ob in bpy.data.objects:
            if ob.name.split(".")[0] in ("pa_cabo", "pa_pega", "pa_lamina"):
                ob.parent = None
        pose("pe")
        J["ombroD"].rotation_euler = (R(-48), 0, R(-10))
        J["cotoveloD"].rotation_euler = (R(-30), 0, 0)
        tronco.rotation_euler = (R(12), 0, 0)
        cabeca.rotation_euler = (R(18), 0, 0)
        atualizar()
        pa_na_mao("D", (0.0, -0.95, 0.12))
    elif VARIANTE in ("marujo", "jardineiro"):
        pose("pe")
        lado_up = "E" if VARIANTE == "marujo" else "D"
        s_up = 1 if lado_up == "E" else -1
        J["ombro" + lado_up].rotation_euler = (R(-20), 0, R(s_up * 150))
        J["cotovelo" + lado_up].rotation_euler = (R(-35), 0, 0)
        outro = "D" if lado_up == "E" else "E"
        J["ombro" + outro].rotation_euler = (R(-10), 0, R(-s_up * 40))
        J["cotovelo" + outro].rotation_euler = (R(-80), 0, 0)
        tronco.rotation_euler = (0, R(s_up * 10), R(s_up * 8))
        cabeca.rotation_euler = (R(-8), R(-s_up * 12), 0)
        J["quadril" + outro].rotation_euler = (R(-50), 0, 0)
        J["joelho" + outro].rotation_euler = (R(70), 0, 0)
        raiz.location = (0, 0, 0.42)
        atualizar()
    elif VARIANTE == "sanfoneiro":
        for ob in SANF_PE:
            ob.parent = None
        pose("banco")
        for s_, lado in LADOS:
            J["ombro" + lado].rotation_euler = (R(-46), 0, R(-s_ * 30))
            J["cotovelo" + lado].rotation_euler = (R(-62), 0, R(s_ * 20))
            J["luva" + lado].rotation_euler = (0, 0, R(s_ * 90))
        cabeca.rotation_euler = (R(-8), 0, R(-12))
        atualizar()
        cil("toco", (0, 0.03, 0.12), 0.2, 0.22, 0.24, MADEIRA, raiz, segs=18, bevel=0.01)
        sanfona(pega("E") + Vector((0.03, -0.04, 0.02)), pega("D") + Vector((-0.03, -0.04, 0.02)), raiz, abre=1.0)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in scene.objects:
        if ob.type in ("MESH", "EMPTY") and _do_robo(ob):
            ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=EXPORTAR, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_lights=False, export_cameras=False)
    print("exportado", EXPORTAR)
    os._exit(0)

# ---------- os painéis ----------
pose("pe")
mirar((-1.45, -3.1, 1.05), (0, 0, 0.6), 52)
render("frente")
mirar((3.4, -0.25, 0.85), (0, 0, 0.6), 52)
render("lado")
mirar((1.5, 3.1, 1.2), (0, 0, 0.62), 52)
render("costas")

if VARIANTE == "foguista":
    # achado: sentado e congelado na cabine da locomotiva, ao lado da fornalha apagada
    tingir(CHAO_M, (0.78, 0.82, 0.88))
    pose("zero")
    for p, r, pai in (((0, 0.015, 1.215), (0.15, 0.15, 0.035), cabeca), ((0.24, 0.0, 0.705), (0.07, 0.07, 0.03), J["ombroE"]),
                      ((-0.24, 0.0, 0.705), (0.07, 0.07, 0.03), J["ombroD"])):
        esfera("neve", p, r, NEVE, pai, 16, 8)
    for k in range(5):
        cil("pingente", (-0.06 + k * 0.03, -0.205, 0.80), 0.01, 0.0, 0.06, GELO, cabeca, rot=(180, 0, 0), segs=6, bevel=0)
    pose("sentado_chao")
    cil("caldeira", (0.0, 0.85, 0.55), 0.42, 0.42, 1.2, FERRO, raiz, rot=(0, 90, 0), segs=24, bevel=0.02)
    caixa("fornalha", (0.0, 0.42, 0.42), (0.7, 0.1, 0.62), FERRO, raiz, bevel=0.02)
    cil("porta_fornalha", (0.0, 0.36, 0.42), 0.13, 0.13, 0.03, PRETO_M, raiz, rot=(90, 0, 0), segs=20, bevel=0.004)
    cil("porta_aberta", (0.19, 0.25, 0.42), 0.13, 0.13, 0.02, FERRO, raiz, rot=(90, 0, 60), segs=20, bevel=0.004)
    esfera("neve", (0.0, 0.85, 0.96), (0.4, 0.3, 0.05), NEVE, raiz, 16, 8)
    mirar((-1.7, -2.4, 1.2), (0, 0.15, 0.5), 45)
    render("achado")
    limpar()
    # na base: cuida da fogueira com a pá
    tingir(CHAO_M, (0.22, 0.25, 0.18))
    esconder("pa_cabo", "pa_pega", "pa_lamina")
    pose("pe")
    J["ombroD"].rotation_euler = (R(-48), 0, R(-10))
    J["cotoveloD"].rotation_euler = (R(-30), 0, 0)
    tronco.rotation_euler = (R(12), 0, 0)
    cabeca.rotation_euler = (R(18), 0, 0)
    atualizar()
    fogueira((0.0, -0.95, 0.0))
    pa_na_mao("D", (0.0, -0.95, 0.12))
    mirar((-1.9, -2.3, 1.15), (0, -0.45, 0.45), 42)
    render("base")
elif VARIANTE == "marujo":
    # achado: no porão do navio, caído embaixo dos caixotes, acenando
    tingir(CHAO_M, (0.62, 0.55, 0.40))
    pose("sentado_chao")
    tronco.rotation_euler = (R(-26), 0, 0)
    cabeca.rotation_euler = (R(-10), 0, R(-14))
    J["ombroE"].rotation_euler = (R(-150), 0, R(40))
    J["cotoveloE"].rotation_euler = (R(-30), 0, 0)
    J["luvaE"].rotation_euler = (0, 0, R(60))
    atualizar()
    caixote((0.0, -0.35, 0.2), (0.6, 0.45, 0.4), rot=(0, 0, 8))
    caixote((-0.32, -0.2, 0.58), (0.42, 0.38, 0.36), rot=(0, 14, -14))
    caixote((-0.45, 0.15, 0.25), (0.5, 0.5, 0.5), rot=(0, 0, 30))
    caixote((0.55, 0.35, 0.22), (0.44, 0.44, 0.44), rot=(0, 0, -20))
    mirar((1.7, -2.5, 1.2), (0, 0, 0.6), 45)
    render("achado")
    limpar()
    # na base: pescando sentado na beira do riacho, com o balde do lado
    tingir(CHAO_M, (0.22, 0.25, 0.18))
    esconder("vara", "carretel")
    pose("banco")
    J["ombroD"].rotation_euler = (R(-62), 0, 0)
    J["cotoveloD"].rotation_euler = (R(-30), 0, 0)
    J["ombroE"].rotation_euler = (R(-50), 0, R(-14))
    J["cotoveloE"].rotation_euler = (R(-50), 0, 0)
    atualizar()
    caixa("barranco", (0, 0.4, 0.11), (2.4, 1.1, 0.22), TERRA, raiz, bevel=0.03)
    caixa("agua", (0, -1.0, 0.012), (3.6, 2.2, 0.02), mat_pbr("agua_rio", (0.04, 0.18, 0.26), 0.0, 0.08), raiz, bevel=0)
    for k in range(4):
        cil("onda", (-0.6 + k * 0.4, -0.9 - (k % 2) * 0.4, 0.024), 0.12, 0.12, 0.004, mat_pbr("onda", (0.3, 0.5, 0.6), 0.0, 0.2), raiz, segs=20, bevel=0)
    cil("roda_boia", (0.05, -1.25, 0.024), 0.09, 0.09, 0.004, mat_pbr("roda", (0.35, 0.55, 0.65), 0.0, 0.2), raiz, segs=20, bevel=0)
    g = pega("D")
    ponta = g + Vector((0.0, -1.1, 0.75))
    entre("vara", g + Vector((0, 0.25, -0.15)), ponta, 0.012, MADEIRA_CLARA, raiz, r2=0.005)
    entre("linha", ponta, Vector((0.05, -1.25, 0.03)), 0.0025, BRANCO, raiz)
    esfera("boia", (0.05, -1.25, 0.04), (0.035, 0.035, 0.035), VERMELHO, raiz, 12, 8)
    cil("balde", (0.45, 0.25, 0.32), 0.09, 0.11, 0.2, FERRO, raiz, segs=16, bevel=0.006)
    esfera("peixe", (0.45, 0.25, 0.44), (0.025, 0.08, 0.03), LATAO, raiz, 12, 8)
    mirar((-1.6, -2.2, 0.9), (0, -0.5, 0.35), 40)
    render("base")
elif VARIANTE == "jardineiro":
    # achado: preso num bloco de gelo no salão da gruta, segurando um vasinho com a única flor de lá
    tingir(CHAO_M, (0.62, 0.74, 0.82))
    pose("pe")
    for s, lado in LADOS:
        J["ombro" + lado].rotation_euler = (R(-40), 0, R(-s * 22))
        J["cotovelo" + lado].rotation_euler = (R(-70), 0, 0)
    cabeca.rotation_euler = (R(22), 0, 0)
    atualizar()
    meio = (pega("E") + pega("D")) * 0.5
    cil("vaso", meio + Vector((0, -0.02, 0.0)), 0.06, 0.045, 0.08, AZUL, raiz, segs=14, bevel=0.005)
    cil("caule", meio + Vector((0, -0.02, 0.08)), 0.006, 0.006, 0.1, FOLHA, raiz, segs=6, bevel=0)
    for k in range(5):
        a = k * math.tau / 5
        esfera("petala", meio + Vector((math.cos(a) * 0.03, -0.02, 0.14 + math.sin(a) * 0.03)), (0.025, 0.01, 0.025), mat_luz("flor", (0.4, 0.7, 1.0), 1.2), raiz, 12, 8)
    caixa("bloco_gelo", (0, -0.02, 0.62), (0.8, 0.7, 1.34), GELO, raiz, rot=(0, 0, 6), bevel=0.06, segs=3)
    for k in range(6):
        cil("pingente", (-0.3 + k * 0.12, -0.38, 1.22), 0.03, 0.0, 0.18, GELO, raiz, rot=(180, 0, 0), segs=6, bevel=0)
    mirar((-1.5, -2.9, 1.1), (0, 0, 0.6), 50)
    render("achado")
    limpar()
    # na base: regando a horta
    tingir(CHAO_M, (0.22, 0.25, 0.18))
    pose("pe")
    J["ombroD"].rotation_euler = (R(-70), 0, R(-6))
    J["cotoveloD"].rotation_euler = (R(-20), 0, 0)
    tronco.rotation_euler = (R(8), 0, 0)
    cabeca.rotation_euler = (R(20), 0, 0)
    atualizar()
    caixa("canteiro", (0.0, -0.95, 0.12), (1.3, 0.55, 0.24), MADEIRA, raiz, bevel=0.02)
    caixa("terra", (0.0, -0.95, 0.245), (1.2, 0.47, 0.02), TERRA, raiz, bevel=0)
    for k in range(5):
        x = -0.48 + k * 0.24
        for j in range(3):
            esfera("muda", (x + math.cos(j * 2.1) * 0.04, -0.95 + math.sin(j * 2.1) * 0.04, 0.3 + j * 0.02), (0.06, 0.03, 0.05), FOLHA, raiz, 10, 6)
        if k % 2 == 0:
            esfera("flor", (x, -0.95, 0.4), (0.035, 0.035, 0.03), mat_luz("flor%d" % k, ((1.0, 0.5, 0.3), (1.0, 0.85, 0.2), (0.9, 0.4, 0.8))[k // 2], 0.6), raiz, 10, 6)
    g = pega("D")
    cil("regador", g + Vector((0, -0.05, -0.06)), 0.07, 0.07, 0.16, mat_pbr("regador", (0.12, 0.40, 0.42), 0.6, 0.35), raiz, rot=(0, 0, 0), segs=16, bevel=0.006)
    bico = g + Vector((0, -0.32, -0.12))
    entre("bico_regador", g + Vector((0, -0.1, -0.08)), bico, 0.014, FERRO, raiz, r2=0.02)
    for k in range(7):
        esfera("gota", bico + Vector(((k % 3 - 1) * 0.02, -0.03 * k, -0.05 - 0.06 * k)), (0.01, 0.01, 0.018), GOTA, raiz, 8, 6)
    mirar((-1.9, -2.2, 1.2), (0, -0.5, 0.45), 42)
    render("base")
elif VARIANTE == "sanfoneiro":
    # achado: sentado no banco da praça, dormindo com a sanfona fechada no colo e folhas secas em cima
    tingir(CHAO_M, (0.45, 0.42, 0.36))
    pose("zero")
    for p, pai in (((0.1, -0.05, 1.2), cabeca), ((-0.08, 0.06, 1.17), cabeca), ((0.23, 0.0, 0.7), J["ombroE"])):
        esfera("folha_seca", p, (0.04, 0.025, 0.006), mat_pbr("folha_seca2", (0.55, 0.30, 0.08), 0.0, 0.8), pai, 8, 4)
    pose("banco")
    tronco.rotation_euler = (R(16), 0, 0)
    cabeca.rotation_euler = (R(32), 0, R(10))
    for s, lado in LADOS:
        J["ombro" + lado].rotation_euler = (R(-24), 0, R(-s * 6))
        J["cotovelo" + lado].rotation_euler = (R(-40), 0, 0)
    atualizar()
    caixa("banco", (0, 0.05, 0.2), (1.2, 0.42, 0.06), MADEIRA_CLARA, raiz, bevel=0.01)
    caixa("encosto", (0, 0.27, 0.48), (1.2, 0.05, 0.3), MADEIRA_CLARA, raiz, rot=(-8, 0, 0), bevel=0.01)
    for x in (-0.5, 0.5):
        caixa("pe_banco", (x, 0.05, 0.09), (0.06, 0.4, 0.18), FERRO, raiz, bevel=0.005)
    FOLHA_SECA = mat_pbr("folha_seca", (0.55, 0.30, 0.08), 0.0, 0.8)
    for k, p in enumerate(((0.35, 0.1, 0.24), (-0.45, -0.2, 0.01), (0.5, -0.4, 0.01), (0.0, -0.5, 0.01))):
        esfera("folha_seca", p, (0.04, 0.025, 0.006), FOLHA_SECA, raiz, 8, 4)
    for ob in SANF_PE:
        ob.hide_render = True
    colo = (pega("E") + pega("D")) * 0.5 + Vector((0, 0.02, 0.05))
    sanfona(colo + Vector((0.1, 0, 0)), colo + Vector((-0.1, 0, 0)), raiz, abre=0.1)
    mirar((-1.6, -2.6, 1.1), (0, 0, 0.5), 45)
    render("achado")
    limpar()
    # na base: tocando na roda da fogueira, sentado num toco
    tingir(CHAO_M, (0.22, 0.25, 0.18))
    pose("banco")
    for s, lado in LADOS:
        J["ombro" + lado].rotation_euler = (R(-46), 0, R(-s * 30))
        J["cotovelo" + lado].rotation_euler = (R(-62), 0, R(s * 20))
        J["luva" + lado].rotation_euler = (0, 0, R(s * 90))
    cabeca.rotation_euler = (R(-8), 0, R(-12))
    atualizar()
    cil("toco", (0, 0.03, 0.12), 0.2, 0.22, 0.24, MADEIRA, raiz, segs=18, bevel=0.01)
    sanfona(pega("E") + Vector((0.03, -0.04, 0.02)), pega("D") + Vector((-0.03, -0.04, 0.02)), raiz, abre=1.0)
    fogueira((0.55, -1.0, 0.0))
    for k, p in enumerate(((-0.35, -0.3, 1.05), (-0.48, -0.2, 1.28), (0.3, -0.25, 1.18))):
        nota(p, 1.0 - k * 0.15)
    mirar((-1.9, -2.3, 1.05), (0.1, -0.35, 0.5), 42)
    render("base")
print("pronto", VARIANTE)
os._exit(0)
