import sys, random
from PIL import Image
src = sys.argv[1]; out = sys.argv[2]
tiles = Image.open(f"{src}/metro/MetroCIty/Tiles.png").convert("RGBA")
road = Image.open(f"{src}/metro2/MetroCity 2.0/Road.png").convert("RGBA")
trees = Image.open(f"{src}/metro/MetroCIty/Tree-Sheet.png").convert("RGBA")
W, H = 768, 528  # arena 640x400 + 64 de margem
img = Image.new("RGBA", (W, H))
g1 = tiles.crop((32, 80, 48, 96)); g2 = tiles.crop((64, 112, 80, 128))
random.seed(7)
for y in range(0, H, 16):
    for x in range(0, W, 16):
        img.alpha_composite(g1 if random.random() < 0.7 else g2, (x, y))
# flores pequenas do pacote
flowers = [tiles.crop((0, 288//2*0 + 144, 48, 216))]
# ruas: repete o cruzamento do pacote
for y in range(-96, H, 320):
    for x in range(-96, W, 320):
        img.alpha_composite(road, (x, y))
# árvores na borda (fora da área jogável)
tw = 32
tree_imgs = [trees.crop((i*tw, 0, (i+1)*tw, trees.height)) for i in range(trees.width // 32)]
for x in range(-8, W, 56):
    for y in (-30, H - 40):
        img.alpha_composite(random.choice(tree_imgs), (x, y))
for y in range(30, H - 60, 56):
    for x in (-24, W - 40):
        img.alpha_composite(random.choice(tree_imgs), (x, y))
img.save(out)
print(img.size)
