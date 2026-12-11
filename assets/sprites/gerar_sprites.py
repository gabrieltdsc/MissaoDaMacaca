"""Gera os sprites em pixel art do Missão da Macaca (PNG).

Cada sprite é desenhado como texto: cada letra é uma cor da paleta, '.' é transparente.
Sprites simétricos são escritos só pela metade esquerda e espelhados.
Saída: assets/sprites/<nome>.png  (quadros lado a lado; 2ª linha = silhueta branca p/ piscar)

Uso (precisa do Pillow: pip install pillow), de dentro desta pasta:
    python gerar_sprites.py .            gera os PNGs aqui
    python gerar_sprites.py . --previa   também salva previa_sprites.png ampliada
"""
import os, sys
from PIL import Image

PAL = {
    'o': (26, 18, 32), 'O': (60, 44, 70),
    's': (242, 190, 140), 'S': (255, 222, 186), 'z': (196, 132, 92), 'Z': (150, 92, 62),
    'y': (255, 214, 64), 'Y': (255, 244, 160), 'h': (200, 150, 30),
    'r': (216, 40, 47), 'R': (255, 110, 100), 'q': (140, 20, 32),
    'w': (236, 236, 244), 'W': (255, 255, 255), 'x': (170, 176, 196),
    'k': (16, 16, 24), 'K': (90, 120, 200),
    'b': (58, 90, 216), 'B': (110, 140, 255), 'n': (30, 46, 120),
    'g': (76, 166, 58), 'G': (150, 226, 100), 'd': (36, 100, 36), 'D': (20, 60, 24),
    'm': (138, 90, 50), 'M': (182, 128, 76), 'u': (90, 56, 30), 'U': (214, 170, 120),
    'a': (255, 150, 30), 'A': (255, 210, 90), 'f': (210, 70, 20), 'F': (255, 250, 200),
    'p': (128, 56, 196), 'P': (190, 120, 255), 'v': (66, 24, 110), 'V': (36, 12, 60),
    'c': (60, 230, 220), 'C': (190, 255, 250),
    'i': (255, 110, 170), 'I': (255, 190, 220), 'j': (180, 50, 110),
    'l': (130, 138, 160), 'L': (200, 208, 224), 'e': (76, 82, 104),
    't': (90, 255, 120), 'T': (210, 255, 210),
    'H': (54, 50, 64), 'N': (92, 86, 104), 'Q': (32, 28, 40), 'E': (118, 108, 118), 'X': (164, 150, 152),
}


def mirror(half, odd=False):
    """half: linhas da metade esquerda. odd=True: a última coluna é o centro (não duplica)."""
    out = []
    for row in half:
        right = row[::-1]
        if odd:
            right = right[1:]
        out.append(row + right)
    return out


def check(name, frames):
    w = len(frames[0][0]); h = len(frames[0])
    for f in frames:
        assert len(f) == h, (name, 'altura', len(f), h)
        for i, r in enumerate(f):
            assert len(r) == w, (name, 'linha', i, len(r), w, r)
            for ch in r:
                assert ch == '.' or ch in PAL, (name, ch)
    return w, h


def save(name, frames, outdir):
    w, h = check(name, frames)
    img = Image.new('RGBA', (w * len(frames), h * 2), (0, 0, 0, 0))
    for fi, f in enumerate(frames):
        for y, r in enumerate(f):
            for x, ch in enumerate(r):
                if ch != '.':
                    img.putpixel((fi * w + x, y), PAL[ch] + (255,))
                    img.putpixel((fi * w + x, h + y), (255, 255, 255, 255))
    img.save(os.path.join(outdir, name + '.png'))
    return img


# ------------------------------------------------------------------ herói (original)
# Fortão de faixa vermelha, cabelo loiro espetado, óculos escuros, regata branca,
# short vermelho e tênis. 14x22.
HERO_TOP = [
    "....o.o.",
    "...oYoYo",
    "...oyYyY",
    "..oyyhyy",
    "..ohyyhy",
    "..orrRRR",
    "..oqrrrr",
    "...osSSS",
    "...okkkk",
    "...okekk",
    "...ossss",
    "....oszz",
    ".....oss",
]
HERO_BODY_A = [
    ".oosSszw",
    "osSSszwW",
    "osSsozwW",
    "oszzowwx",
    "oszoowxw",
    "oSso.rrR",
    ".oo..rrq",
    "....orro",
    "....osso",
    "...owwWo",
    "...ooooo",
]
HERO_BODY_B = [
    ".oosSszw",
    "osSSszwW",
    "osSsozwW",
    "oszzowwx",
    "oszoowxw",
    "oSso.rrR",
    ".oo..rrq",
    "....orro",
    "...osso.",
    "..owwWo.",
    "..ooooo.",
]


def hero_frames():
    top = mirror(HERO_TOP)
    # cabeça mais estreita que o corpo: centraliza a cabeça (16 de largura) no corpo (16)
    fa = mirror([r for r in HERO_BODY_A])
    fb = mirror([r for r in HERO_BODY_B])
    return [top + fa, top + fb]


# ------------------------------------------------------------------ inimigos (originais, estilo "brainrot")
# Fase 1 - Chinelão Raivoso: chinelo verde e amarelo com sobrancelha brava e perninhas.
CHINELO_A = [
    "...ooo",
    "..oggg",
    ".oggGy",
    ".oggyg",
    ".ogyGg",
    ".oyggg",
    ".ogoog",
    ".oggoo",
    ".ogWkW",
    ".oggkk",
    ".ogggg",
    ".ogoww",
    ".oggoo",
    ".oDggg",
    "..oDDD",
    "...ooo",
    "...o..",
    "..oo..",
]
CHINELO_B = CHINELO_A[:16] + ["..o...", ".oo..."]

# Fase 2 - Capivara Astronauta com capacete de melancia.
CAPIVARA = [
    "....ooo",
    "...ogDg",
    "..ogDgG",
    ".ogDgGg",
    ".oGGGGG",
    "orRrkrr",
    "oooooooo"[:7],
    "omMmmmm",
    "omMkWmm",
    "ommkkmm",
    "oummmuu",
    ".oumUUU",
    ".oumUoo",
    "..ouUUU",
    "...oooo",
]

# Fase 3 - Abacaxi Flamejante de óculos escuros (coroa de fogo).
ABACAXI_A = [
    "....of",
    "...ofa",
    "..ofaA",
    ".ofaAF",
    ".ofaAA",
    "..ogGg",
    ".oAyhy",
    "oyhyAy",
    "okkkkk",
    "okKkkk",
    "oyAyhy",
    "ohyAyh",
    "oyhyAo",
    ".ohyyw",
    ".oyhyy",
    "..oooo",
]
ABACAXI_B = [
    "...of.",
    "..ofa.",
    "..ofaA",
    ".ofaAF",
    ".oaAAA",
] + ABACAXI_A[5:]

# Fase 4 - Bule do Vazio: bule roxo com um olho ciano e tentáculos. 16 de largura (assimétrico).
BULE_A = [
    "......oo........",
    ".....oPPo.......",
    "....ooooooo.....",
    "...opPPPPPpo....",
    "..opPPppppppo.oo",
    ".opPpCCCppppoopo",
    "oopPCcWCppppppo.",
    "opopPCckCppppo..",
    "opopPCCCCpppvo..",
    ".oopPpppppppvo..",
    "...opppppppvvo..",
    "...ovpvvpvvpvo..",
    "...oiojoiojoio..",
    "..oi.oj.oi.oj.o.",
    "..o...o...o...o.",
]
BULE_B = BULE_A[:12] + [
    "...oiojoiojoio..",
    "...oio.ojo.oio..",
    "....o...o...o...",
]

# ------------------------------------------------------------------ Macaca (chefão) 44x46
MACACA_HALF = [
    "......................",
    "...oo.................",
    "..otTo................",
    "..ottoo...............",
    "...oo.to..............",
    "......to..............",
    ".......to...ooooooooooo"[:22],
    "........tooommmmmmmmmm",
    "..........ommMMMMMMMMM",
    ".........ommMMmmmmmmmm",
    "........ommMmmmmmmmmmm",
    "....oooommMmmmmmmmmmmm",
    "...ozzZommmmmmUUUUUUUU",
    "..ozssZommmmUUUUUUUUUU",
    "..ozsZommmmUUSSSUUUUUU",
    "..ozZZommmUUoooUUUUooo",
    "...oooommmUotTtoUUotTt",
    "......ommmUottkoUUottk",
    "......ommmUUoooUUUUooo",
    "......ommmUUUUUUUUUUUU",
    "......ommmUUUUUzUUUUUU",
    ".......ommmUUUUUUzzUUU",
    ".......ommmUUUoooooooo",
    "........ommmUUoqqqqqqq",
    "........ommmUUUoWoWoWo",
    ".........ommmmUUoooooo",
    "......ooooommmmmUUUUUU",
    "....oommmmmmmmmmmmmmmm",
    "...ommMMmmmmmmmMMmmmmm",
    "..ommMmmmmmmmmMUUUUUUU",
    "..ommmmmommmmMUUUUUUUU",
    ".ommmmmoommmmUUUUUUUUU",
    ".ommmmo.ommmmUUUUUUUUU",
    ".ommmmo.ommmmUUUzUUUUz",
    ".ommmo..ommmmUUUUUUUUU",
    ".ozzzo..ommmmmUUUUUUUU",
    ".ozzzzo.ommmmmmUUUUUUU",
    "..ooooo.ommmmmmmmmmmmm",
    "........ommmmmmmmmmmmm",
    "........ommmmmmmuummmm",
    "........ommmmmmuoummmm",
    ".......ozzzzzmuo.ummmm",
    ".......ozzzzzzo..ozzzz",
    "........oooooo...ooooo",
]


def macaca_frames():
    full = mirror(MACACA_HALF)
    # olho do meio (3º olho alienígena) na testa
    rows = [list(r) for r in full]
    eye = ["ooooo", "otTto", "ottko", "ooooo"]
    cx = len(rows[0]) // 2 - 2
    for dy, er in enumerate(eye):
        for dx, ch in enumerate(er):
            rows[9 + dy][cx + dx] = ch
    f0 = [''.join(r) for r in rows]
    # quadro 2: antenas piscando (orbes mais claros)
    f1 = [r.replace('t', 'T', 0) for r in f0]
    f1 = [r for r in f0]
    for y in (2, 3):
        f1[y] = f1[y].replace('t', 'T')
    return [f0, f1]


GORILA_HALF = [
    "......................",
    "....oo................",
    "...otTo...............",
    "...ottoo..............",
    "....oo.to.............",
    ".........to...........",
    "..........to.....ooooo",
    "...........to..ooHHHHH",
    ".............ooHHNNNNN",
    "............oHHNNHHHHH",
    "............oHHHHHHHHH",
    "............oHQQQQQQQQ",
    "............oHEEotTEEE",
    "............oHEEottEEE",
    "............oHEEEEEEXX",
    "............oHEXXXXXXX",
    "............oHEXXoXXXX",
    "............oHEXXXXXXX",
    "....ooooo....oHXoqqqqq",
    "..ooHHHHHoo...oHXoWoWo",
    ".oHHNNNNHHHoo..oHXXXXX",
    "oHHNNNNHHHHHHooooooooo",
    "oHNNHHHHHHHHoojiiiiiii",
    "oHNHHHHHHHQHojiIiiiiii",
    "oHNHHHHHHQHojiIiiiiiii",
    "oHNHHHHHQHoojiIiiiiiii",
    "oHNHHHHHHo.ojiiiiiiiii",
    "oHNHHHHHHo.oIIIIIIIIII",
    "oHHHHHHHHo.ojiiiiiiiii",
    "oHHHHHHHQo.ojiiIiiiiii",
    ".oHHHHHHQo.ojiiIiiiiii",
    ".oHHHHHHo..ojiiiIiiiii",
    ".oEEEEEEo.ojiiiiIiiiii",
    "oEXEXEXEEo.ojiiiiIiiii",
    "oEEEEEEEEoojjiiiiiIiii",
    ".oooooooo.ojiijiijiiji",
    "..........oIjoIjoIjoIj",
    "..............oHHHHo..",
    "..............oHNHHo..",
    "..............oHHHHo..",
    ".............oEEEEEEo.",
    ".............oooooooo.",
]


def gorila_frames():
    rows = [list(r) for r in mirror(GORILA_HALF)]
    cx = len(rows[0]) // 2 - 2
    for dy, er in enumerate(["oTto", "otko"]):
        for dx, ch in enumerate(er):
            rows[9 + dy][cx + dx] = ch
    # lacinho rosa na cabeça
    for dy, br in enumerate([".oo.oo.", "oIioiIo", "oijojio", ".oo.oo."]):
        for dx, ch in enumerate(br):
            if ch != '.':
                rows[5 + dy][13 + dx] = ch
    f0 = [''.join(r) for r in rows]
    f1 = list(f0)
    for y in (2, 3):
        f1[y] = f1[y].replace('t', 'T')
    return [f0, f1]

# ------------------------------------------------------------------ itens e efeitos
MOEDA = [
    [".oooo.", "oyYYyo", "oYyyho", "oYyyho", "oyyhho", ".oooo."],
    ["..oo..", ".oYyo.", ".oYyo.", ".oYyo.", ".oyho.", "..oo.."],
    ["...o..", "...o..", "...o..", "...o..", "...o..", "...o.."],
]
MOEDA[2] = ["..oo..", "..oo..", "..oo..", "..oo..", "..oo..", "..oo.."]



HAVAIANA = [
    ".ooooo.",
    "orRRrro",
    "orrwrro",
    "orwrwro",
    "owrrrwo",
    "orrrrro",
    "orrrrro",
    ".orrro.",
    ".orrro.",
    "orrrrro",
    "orRrrro",
    "orrrrqo",
    ".ooooo.",
]
ICON_PISTOLA = [
    "............",
    "............",
    ".ooooooooooo",
    ".oLLLLLLLLLo",
    ".olllllllleo",
    ".ooooolleooo",
    ".....olleo..",
    "....oolleo..",
    "....omMmo...",
    "....oMmmo...",
    "....ooooo...",
    "............",
]
ICON_FOGO = [
    "............",
    ".....oo.....",
    "....ofao....",
    "...ofaAo.o..",
    "..ofaAFAofo.",
    ".ofaAFFFAao.",
    ".ofaAFFFAao.",
    ".ofaaAFAaao.",
    "..ofaaAaafo.",
    "...offaaffo.",
    "....oooooo..",
    "............",
]
ICON_TASER = [
    "..c.....c...",
    "...c...c....",
    "..oo.c.oo...",
    "..oLo.oLo...",
    "..oLoooLo...",
    ".oyyyyyyyo..",
    ".oykkkkkyo..",
    ".oyyyyyyyo..",
    ".okkkkkkko..",
    ".okyyyyyko..",
    ".okkkkkkko..",
    "..ooooooo...",
]


# ------------------------------------------------------------------ cenário da Terra (cutscene de Game Over)
CARRO = [
    "......oooooooooo........",
    ".....oCCCCboCCCCo.......",
    "....oCCCCCboCCCCCo......",
    ".oooobbbbbbbbbbbbboooo..",
    "oybBBBBBBBBBBBBBBBBbbro.",
    "obbbbbbbbbbbbbbbbbbbbbo.",
    "onnnnnnnnnnnnnnnnnnnnno.",
    ".ookkoooooooooookkoo....",
    "..okLko.........okLko...",
    "...kkk...........kkk....",
]
LIXEIRA = [
    "..oooooo..",
    ".oLLLLLLo.",
    "oeeeeeeeeo",
    ".ollllllo.",
    ".olLlllLo.",
    ".olLlllLo.",
    ".olLlllLo.",
    ".olLlllLo.",
    ".olLlllLo.",
    ".ollllllo.",
    ".oeeeeeeo.",
    "..oooooo..",
]
HUMANO_A = [
    "..oo..",
    ".ouuo.",
    ".osso.",
    "..ss..",
    ".obbo.",
    "obbbbo",
    "s.bb.s",
    ".onno.",
    ".n..n.",
    "kk..kk",
]
HUMANO_B = HUMANO_A[:8] + ["..nn..", "..kk.."]

def main(outdir):
    os.makedirs(outdir, exist_ok=True)
    sheets = {
        'heroi': hero_frames(),
        'chinelo': [mirror(CHINELO_A), mirror(CHINELO_B)],
        'capivara': [mirror(CAPIVARA, odd=False), mirror(CAPIVARA[:13] + ["..oUo.o", "...o..."][:0] + CAPIVARA[13:])],
        'abacaxi': [mirror(ABACAXI_A), mirror(ABACAXI_B)],
        'bule': [BULE_A, BULE_B],
        'macaca': gorila_frames(),
        'moeda': [MOEDA[0], MOEDA[1], MOEDA[2], MOEDA[1]],
        'havaiana': [HAVAIANA],
        'carro': [CARRO],
        'lixeira': [LIXEIRA],
        'humano': [HUMANO_A, HUMANO_B,
                   [r.replace('b', 'i').replace('u', 'y') for r in HUMANO_A],
                   [r.replace('b', 'i').replace('u', 'y') for r in HUMANO_B]],
        'armas': [ICON_PISTOLA, ICON_FOGO, ICON_TASER, [r.ljust(12, '.') for r in [''] * 0] or ["............"] + [ ('..' + r + '...') for r in HAVAIANA[:11]]],
    }
    imgs = {}
    for n, fr in sheets.items():
        imgs[n] = save(n, fr, outdir)
    return imgs


if __name__ == '__main__':
    imgs = main(sys.argv[1])
    if '--previa' not in sys.argv:
        sys.exit(0)
    # prévia ampliada
    W = sum(i.width for i in imgs.values()) + 10 * len(imgs)
    H = max(i.height for i in imgs.values())
    prev = Image.new('RGBA', (W, H), (40, 70, 40, 255))
    x = 0
    for i in imgs.values():
        prev.alpha_composite(i, (x, 0)); x += i.width + 10
    prev.resize((W * 5, H * 5), Image.NEAREST).save(os.path.join(sys.argv[1], 'previa_sprites.png'))
