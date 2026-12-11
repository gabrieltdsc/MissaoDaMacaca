extends RefCounted
## Utilidades de desenho em pixel art: sprites (assets/sprites) e sombras no chão.
## Cada PNG tem os quadros lado a lado; a 2ª metade (de baixo) é a silhueta branca usada para piscar.

static var _cache: Dictionary = {}


static func tex(sprite_name: String) -> Texture2D:
	if not _cache.has(sprite_name):
		_cache[sprite_name] = load("res://assets/sprites/%s.png" % sprite_name)
	return _cache[sprite_name]


static func frame_size(sprite_name: String, frames: int) -> Vector2:
	var t: Texture2D = tex(sprite_name)
	if t == null:
		return Vector2.ZERO
	return Vector2(t.get_width() / frames, t.get_height() / 2)


## Desenha um quadro do sprite centrado em `pos`. flash = silhueta branca (dano).
static func sprite(ci: CanvasItem, sprite_name: String, frames: int, frame: int, pos: Vector2,
		flip: bool = false, flash: bool = false, tint: Color = Color.WHITE) -> void:
	var t: Texture2D = tex(sprite_name)
	if t == null:
		return
	var size: Vector2 = frame_size(sprite_name, frames)
	var src := Rect2(size.x * (frame % frames), size.y if flash else 0.0, size.x, size.y)
	var top_left := Vector2(-floorf(size.x / 2.0), -floorf(size.y / 2.0))
	ci.draw_set_transform(pos.round(), 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	if flip:
		top_left.x = -top_left.x - size.x
	ci.draw_texture_rect_region(t, Rect2(top_left, size), src, tint)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Sombra oval em pixels, achatada, embaixo dos personagens.
static func shadow(ci: CanvasItem, center: Vector2, width: int, alpha: float = 0.35) -> void:
	var w: float = float(width)
	var h: int = maxi(2, int(w / 3.0))
	var c := center.round()
	var col := Color(0.0, 0.0, 0.0, alpha)
	for row in h:
		var t: float = (row + 0.5) / h * 2.0 - 1.0
		var half: float = roundf(w / 2.0 * sqrt(maxf(0.0, 1.0 - t * t)))
		if half >= 1.0:
			ci.draw_rect(Rect2(c.x - half, c.y - int(h / 2.0) + row, half * 2.0, 1), col)


## Texto com sombra de 1 pixel (fica legível em qualquer fundo).
static func text(ci: CanvasItem, font: Font, pos: Vector2, s: String, size: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var p := pos.round()
	ci.draw_string(font, p + Vector2(1, 1), s, align, width, size, Color(0, 0, 0, 0.85 * color.a))
	ci.draw_string(font, p, s, align, width, size, color)


## Textura redonda e suave (luzes 2D e brilhos). Desenhe com filtro linear para ficar "HD".
static func soft_tex() -> Texture2D:
	if not _cache.has("_soft"):
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.5))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_cache["_soft"] = t
	return _cache["_soft"]


## Luz 2D pronta: raio em pixels do mundo.
static func make_light(color: Color, radius: float, energy: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = soft_tex()
	l.texture_scale = radius / 64.0
	l.color = color
	l.energy = energy
	return l


## Brilho suave (halo) desenhado num CanvasItem com material aditivo e filtro linear.
static func halo(ci: CanvasItem, pos: Vector2, radius: float, color: Color) -> void:
	ci.draw_texture_rect(soft_tex(), Rect2(pos - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


static var _add_mat: CanvasItemMaterial


## Material aditivo compartilhado (brilhos, tiros, partículas de ambiente).
static func additive() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat
