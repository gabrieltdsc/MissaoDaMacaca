extends RefCounted
## Tuk Tuk Sahur, comandante Pro Max: não luta, só aparece nas cutscenes do final
## (quando a Macaca cai e quando o MegaChad perde).
##
## O visual vem do arquivo assets/sprites/comandante.png, que o jogo reduz sozinho para o tamanho da cena.
## Use um PNG só com o desenho de frente e com fundo transparente.

const SPRITE_PATH := "res://assets/sprites/comandante.png"

static var _scaled: Dictionary = {}   # altura -> textura reduzida


## Carrega o PNG do comandante reduzido para a altura pedida (com boa qualidade). Fica guardado.
## Retorna null se o arquivo não existir.
static func scaled_tex(height: int) -> Texture2D:
	if not _scaled.has(height):
		_scaled[height] = null
		if ResourceLoader.exists(SPRITE_PATH):
			var t: Texture2D = load(SPRITE_PATH)
			if t != null:
				var img: Image = t.get_image()
				if img != null:
					if img.is_compressed():
						img.decompress()
					var w: int = maxi(1, int(round(float(img.get_width()) * height / img.get_height())))
					img.resize(w, height, Image.INTERPOLATE_LANCZOS)
					_scaled[height] = ImageTexture.create_from_image(img)
	return _scaled[height]
