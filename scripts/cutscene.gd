extends Control
## Cutscenes de diálogo dentro da nave alienígena, numa visão 2.5D (piso em perspectiva e
## personagens ampliados em pixel art). Clique, Espaço ou Enter avançam; Esc pula tudo.
## No fim a tela escurece, `on_done` é chamado e o preto some revelando a próxima fase.

const Gfx := preload("res://scripts/gfx.gd")
const CommanderScript := preload("res://scripts/commander.gd")

const TYPE_SPEED := 38.0   # letras por segundo
const VANISH := Vector2(240, 58)
const FLOOR_Y := 150.0
const BOX := Rect2(12, 206, 456, 56)

## Personagens: sprite, quadros, posição dos pés na tela, escala, nome e cor do nome.
const CAST := {
	"heroi": {"sprite": "heroi", "frames": 2, "feet": Vector2(128, 200), "scale": 4.0,
		"nome": "MegaChad", "cor": Color(1.0, 0.85, 0.3)},
	"macaca": {"sprite": "macaca", "frames": 2, "feet": Vector2(338, 176), "scale": 3.0,
		"nome": "Macaca", "cor": Color(1.0, 0.5, 0.78)},
	"macaca_sozinha": {"sprite": "macaca", "frames": 2, "feet": Vector2(240, 200), "scale": 4.0,
		"nome": "Macaca", "cor": Color(1.0, 0.5, 0.78)},
	# o comandante usa a imagem assets/sprites/comandante.png, reduzida para "altura" pixels
	"comandante": {"arquivo": true, "altura": 150, "feet": Vector2(345, 192), "scale": 1.0,
		"nome": "Tuk Tuk Sahur, comandante Pro Max", "cor": Color(1.0, 0.8, 0.45)},
	"comandante_sozinho": {"arquivo": true, "altura": 165, "feet": Vector2(240, 200), "scale": 1.0,
		"nome": "Tuk Tuk Sahur, comandante Pro Max", "cor": Color(1.0, 0.8, 0.45)},
}

var lines: Array = []        # [{"quem": id do CAST, "texto": String}]
var cast: Array = []
var index: int = 0
var shown: float = 0.0
var t: float = 0.0
var beam: float = 0.0        # luz do raio trator (só na primeira cena)
var fade: float = 0.0        # 0 = cena visível, 1 = tela preta
var phase: String = "off"    # off, fade_in, talk, fade_out, hold, reveal
var on_done: Callable
var stars: Array = []
var post: ColorRect       # desfoque de profundidade da cena (parede ao fundo fica desfocada)
var overlay: Control      # caixa de diálogo e fade (desenhados por cima do desfoque)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 40:
		stars.append(Vector2(rng.randi_range(0, 479), rng.randi_range(0, 149)))
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/hd2d.gdshader")
	mat.set_shader_parameter("blur_top", 0.58)
	mat.set_shader_parameter("blur_bottom", 0.0)
	mat.set_shader_parameter("blur_radius", 2.6)
	mat.set_shader_parameter("tint", Vector3(1.0, 0.97, 1.06))
	post.material = mat
	add_child(post)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)


func play(p_lines: Array, p_cast: Array, done: Callable, with_beam: bool = false) -> void:
	lines = p_lines
	cast = p_cast
	on_done = done
	index = 0
	shown = 0.0
	t = 0.0
	beam = 1.0 if with_beam else 0.0
	fade = 1.0
	phase = "fade_in"
	visible = true
	get_tree().paused = true


func is_playing() -> bool:
	return phase != "off"


func _process(delta: float) -> void:
	if phase == "off":
		return
	t += delta
	beam = maxf(beam - delta * 0.5, 0.0)
	match phase:
		"fade_in":
			fade = maxf(fade - delta * 1.5, 0.0)
			if fade <= 0.0:
				phase = "talk"
		"talk":
			shown = minf(shown + delta * TYPE_SPEED, _current_text().length())
		"fade_out":
			fade = minf(fade + delta * 1.4, 1.0)
			if fade >= 1.0:
				phase = "hold"
				t = 0.0
		"hold":
			if t > 0.5:
				phase = "reveal"
				lines = []
				get_tree().paused = false
				if on_done.is_valid():
					on_done.call()
		"reveal":
			fade = maxf(fade - delta * 1.2, 0.0)
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			if fade <= 0.0:
				phase = "off"
				visible = false
				mouse_filter = Control.MOUSE_FILTER_STOP
	post.visible = phase != "reveal" and phase != "off"
	queue_redraw()
	overlay.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		accept_event()


func _input(event: InputEvent) -> void:
	if phase != "talk" and phase != "fade_in":
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_SPACE or key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		_advance()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ESCAPE:
		phase = "fade_out"
		get_viewport().set_input_as_handled()


func _advance() -> void:
	if phase == "fade_in":
		fade = 0.0
		phase = "talk"
		return
	if phase != "talk":
		return
	if shown < _current_text().length():
		shown = _current_text().length()
		return
	index += 1
	shown = 0.0
	if index >= lines.size():
		index = lines.size() - 1
		shown = _current_text().length()
		phase = "fade_out"


func _current_text() -> String:
	if lines.is_empty():
		return ""
	return lines[clampi(index, 0, lines.size() - 1)]["texto"]


func _speaker() -> String:
	if lines.is_empty():
		return ""
	return lines[clampi(index, 0, lines.size() - 1)]["quem"]


# ---------------------------------------------------------------- desenho

func _draw() -> void:
	if phase == "off" or phase == "reveal":
		return
	_draw_room()
	for id in cast:
		_draw_actor(id)


func _draw_overlay() -> void:
	if phase == "off":
		return
	if phase != "reveal":
		_draw_box()
	overlay.draw_rect(Rect2(0, 0, 480, 270), Color(0, 0, 0, fade))


func _draw_room() -> void:
	# parede do fundo da nave
	draw_rect(Rect2(0, 0, 480, FLOOR_Y), Color(0.09, 0.06, 0.16))
	for y in range(0, int(FLOOR_Y), 6):
		draw_rect(Rect2(0, y, 480, 1), Color(0.12, 0.08, 0.2))
	# painéis com rebites
	for x in range(8, 480, 80):
		draw_rect(Rect2(x, 26, 64, 92), Color(0.13, 0.09, 0.22))
		draw_rect(Rect2(x, 26, 64, 1), Color(0.22, 0.16, 0.34))
		draw_rect(Rect2(x, 117, 64, 1), Color(0.05, 0.03, 0.09))
		for r in [Vector2(x + 3, 29), Vector2(x + 59, 29), Vector2(x + 3, 113), Vector2(x + 59, 113)]:
			draw_rect(Rect2(r, Vector2(2, 2)), Color(0.3, 0.24, 0.42))
	# janelas com estrelas
	for wx in [72, 312]:
		var win := Rect2(wx, 40, 96, 44)
		draw_rect(win.grow(2), Color(0.04, 0.02, 0.07))
		draw_rect(win, Color(0.02, 0.02, 0.08))
		for s in stars:
			var p: Vector2 = s
			if win.has_point(Vector2(wx + fposmod(p.x, 96.0), 40 + fposmod(p.y, 44.0))):
				var tw: float = 0.5 + 0.5 * sin(t * 3.0 + p.x)
				draw_rect(Rect2(wx + fposmod(p.x, 96.0), 40 + fposmod(p.y, 44.0), 1, 1), Color(1, 1, 1, 0.4 + 0.6 * tw))
		draw_rect(Rect2(win.position.x, win.position.y, win.size.x, 2), Color(0.6, 0.9, 1.0, 0.25))
	# luz azulada das janelas e do teto espalhando pela sala (suave, "HD")
	for wx in [120, 360]:
		Gfx.halo(self, Vector2(wx, 62), 90.0, Color(0.45, 0.6, 1.0, 0.18))
	Gfx.halo(self, Vector2(240, 8), 160.0, Color(0.3, 1.0, 0.5, 0.12))
	# faixa de luz no teto
	var glow: float = 0.7 + 0.3 * sin(t * 2.0)
	draw_rect(Rect2(0, 6, 480, 4), Color(0.25, 1.0, 0.5, 0.35 * glow))
	draw_rect(Rect2(0, 7, 480, 2), Color(0.6, 1.0, 0.7, 0.6 * glow))
	draw_rect(Rect2(0, 132, 480, 2), Color(0.25, 1.0, 0.5, 0.25 * glow))

	# piso em perspectiva (o "2.5D")
	draw_rect(Rect2(0, FLOOR_Y, 480, 270 - FLOOR_Y), Color(0.07, 0.05, 0.12))
	var k: float = (FLOOR_Y - VANISH.y) / (270.0 - VANISH.y)
	for bx in range(-480, 961, 48):
		var top := Vector2(VANISH.x + (bx - VANISH.x) * k, FLOOR_Y)
		draw_line(top, Vector2(bx, 270), Color(0.4, 0.25, 0.7, 0.45), 1.0)
	for i in 9:
		var f: float = float(i) / 8.0
		var y: float = roundf(FLOOR_Y + (270.0 - FLOOR_Y) * f * f)
		draw_rect(Rect2(0, y, 480, 1), Color(0.4, 0.25, 0.7, 0.3 + 0.3 * f))
	draw_rect(Rect2(0, FLOOR_Y, 480, 1), Color(0.6, 0.4, 1.0, 0.6))

	# raio trator (o MegaChad acabou de ser puxado para dentro)
	if beam > 0.0 and cast.has("heroi"):
		var feet: Vector2 = CAST["heroi"]["feet"]
		var poly := PackedVector2Array([Vector2(feet.x - 14, 0), Vector2(feet.x + 14, 0),
			Vector2(feet.x + 52, feet.y), Vector2(feet.x - 52, feet.y)])
		draw_colored_polygon(poly, Color(0.5, 1.0, 0.6, 0.35 * beam))


func _draw_actor(id: String) -> void:
	var info: Dictionary = CAST[id]
	if info.has("arquivo"):
		_draw_file_actor(id, info)
		return
	# luz de contorno atrás do personagem
	var feet0: Vector2 = info["feet"]
	Gfx.halo(self, feet0 + Vector2(0, -40.0 * info["scale"] / 3.0), 60.0 * info["scale"] / 3.0, Color(info["cor"].r, info["cor"].g, info["cor"].b, 0.18))
	var sc: float = info["scale"]
	var tex: Texture2D = Gfx.tex(info["sprite"])
	if tex == null:
		return
	var size: Vector2 = Gfx.frame_size(info["sprite"], info["frames"])
	var feet: Vector2 = info["feet"]
	# sombra no piso, achatada pela perspectiva
	Gfx.shadow(self, feet + Vector2(0, -2), int(size.x * sc * 0.9), 0.45)
	var talking: bool = _speaker() == id or (_speaker() == "macaca" and id == "macaca_sozinha")
	var bob: float = 0.0
	if talking and phase == "talk" and shown < _current_text().length():
		bob = -sc if int(t * 8.0) % 2 == 0 else 0.0
	else:
		bob = -sc if int(t * 1.5) % 2 == 0 else 0.0
	var frame: int = int(t * 3.0) % info["frames"] if info["sprite"] == "macaca" else 0
	var src := Rect2(size.x * frame, 0, size.x, size.y)
	var origin := Vector2(roundf(feet.x - size.x * sc / 2.0), roundf(feet.y - size.y * sc + bob))
	var tint := Color.WHITE if talking or phase != "talk" else Color(0.7, 0.7, 0.8)
	draw_set_transform(origin, 0.0, Vector2(sc, sc))
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_box() -> void:
	if lines.is_empty():
		return
	var font: Font = GameState.font
	# caixa de diálogo em pixel art
	overlay.draw_rect(BOX.grow(2), Color(0.02, 0.01, 0.04))
	overlay.draw_rect(BOX.grow(1), Color(0.75, 0.6, 1.0))
	overlay.draw_rect(BOX, Color(0.08, 0.05, 0.15, 0.96))
	overlay.draw_rect(Rect2(BOX.position.x, BOX.position.y, BOX.size.x, 1), Color(0.25, 0.18, 0.4))
	var who: String = _speaker()
	if CAST.has(who):
		var nome: String = CAST[who]["nome"]
		var w: float = font.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 10
		var tag := Rect2(BOX.position.x + 6, BOX.position.y - 12, w, 11)
		overlay.draw_rect(tag.grow(1), Color(0.75, 0.6, 1.0))
		overlay.draw_rect(tag, Color(0.08, 0.05, 0.15))
		Gfx.text(overlay, font, tag.position + Vector2(5, 8), nome, 8, CAST[who]["cor"])
	var txt: String = _current_text().substr(0, int(shown))
	overlay.draw_multiline_string(font, BOX.position + Vector2(9, 15) + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_LEFT,
		BOX.size.x - 18, 8, 4, Color(0, 0, 0, 0.8))
	overlay.draw_multiline_string(font, BOX.position + Vector2(9, 15), txt, HORIZONTAL_ALIGNMENT_LEFT,
		BOX.size.x - 18, 8, 4, Color(0.95, 0.95, 1.0))
	if phase == "talk" and shown >= _current_text().length() and int(t * 3.0) % 2 == 0:
		var p := BOX.end - Vector2(12, 8)
		overlay.draw_colored_polygon(PackedVector2Array([p, p + Vector2(6, 0), p + Vector2(3, 3)]), Color(1.0, 0.85, 0.3))
	Gfx.text(overlay, font, Vector2(0, 12), "Clique / Espaço: avançar    Esc: pular", 8,
		Color(0.7, 0.7, 0.8, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 474)


## Personagem que vem de uma imagem do usuário (o comandante): desenhada já no tamanho certo.
func _draw_file_actor(id: String, info: Dictionary) -> void:
	var feet: Vector2 = info["feet"]
	var tex: Texture2D = CommanderScript.scaled_tex(info["altura"])
	var size := Vector2(60, info["altura"]) if tex == null else Vector2(tex.get_width(), tex.get_height())
	Gfx.halo(self, feet + Vector2(0, -size.y * 0.55), size.y * 0.45, Color(info["cor"].r, info["cor"].g, info["cor"].b, 0.18))
	Gfx.shadow(self, feet + Vector2(0, -2), int(size.x * 0.8), 0.45)
	var talking: bool = _speaker() == id
	var bob: float = 0.0
	if talking and phase == "talk" and shown < _current_text().length():
		bob = -3.0 if int(t * 8.0) % 2 == 0 else 0.0
	var tint := Color.WHITE if talking or phase != "talk" else Color(0.7, 0.7, 0.8)
	var origin := Vector2(roundf(feet.x - size.x / 2.0), roundf(feet.y - size.y + bob))
	if tex != null:
		draw_texture(tex, origin, tint)
	else:
		draw_rect(Rect2(origin, size), Color(0.6, 0.45, 0.3) * tint)
