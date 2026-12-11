extends Control
## Cutscene de Game Over (quando o MegaChad perde da fase 2 em diante):
## os alienígenas invadem a Terra, correm atrás dos humanos e raios laser caem do céu explodindo
## carros e lixeiras. Depois a tela fica vermelha com IT'S OVER PRO BETA, escurece até sobrar só o texto
## e aparece o botão para voltar à tela inicial.

const Gfx := preload("res://scripts/gfx.gd")
const TERRA := "res://assets/backgrounds/terra.png"

const LASER_TIMES := [0.5, 0.95, 1.3, 1.7, 2.05, 2.4, 2.8, 3.1, 3.45, 3.8]
const CHAOS_END := 4.2      # fim das explosões
const RED_TIME := 0.5       # tela ficando vermelha
const RED_HOLD := 1.0
const BLACK_TIME := 1.4     # escurecendo até sobrar só o texto

var t: float = 0.0
var playing: bool = false
var on_back: Callable
var props: Array = []       # {sprite, p, hp(bool destruído), fire}
var runners: Array = []     # humanos e alienígenas: {sprite, frames, frame_base, p, v, flip}
var lasers: Array = []      # {x, y, life}
var particles: Array = []   # {p, v, life, max, col, size}
var next_laser: int = 0
var shake: float = 0.0
var post: ColorRect
var overlay: Control
var back_button: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/hd2d.gdshader")
	mat.set_shader_parameter("bloom_threshold", 0.6)
	mat.set_shader_parameter("tint", Vector3(1.1, 0.92, 0.85))
	post.material = mat
	add_child(post)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	back_button = Button.new()
	back_button.text = "Voltar para a tela inicial"
	back_button.custom_minimum_size = Vector2(130, 16)
	back_button.position = Vector2(175, 180)
	back_button.size = Vector2(130, 16)
	back_button.visible = false
	back_button.pressed.connect(_on_back)
	add_child(back_button)


func play(back: Callable) -> void:
	on_back = back
	t = 0.0
	next_laser = 0
	shake = 0.0
	playing = true
	visible = true
	back_button.visible = false
	particles.clear()
	lasers.clear()
	props = [
		{"sprite": "carro", "p": Vector2(90, 150), "destroyed": false},
		{"sprite": "lixeira", "p": Vector2(160, 118), "destroyed": false},
		{"sprite": "carro", "p": Vector2(250, 205), "destroyed": false},
		{"sprite": "lixeira", "p": Vector2(330, 140), "destroyed": false},
		{"sprite": "carro", "p": Vector2(395, 100), "destroyed": false},
		{"sprite": "lixeira", "p": Vector2(60, 220), "destroyed": false},
		{"sprite": "carro", "p": Vector2(200, 75), "destroyed": false},
		{"sprite": "lixeira", "p": Vector2(420, 210), "destroyed": false},
	]
	runners.clear()
	# humaninhos fugindo para a esquerda...
	for i in 7:
		var y: float = randf_range(70, 240)
		runners.append({"sprite": "humano", "frames": 4, "base": (i % 2) * 2, "anim": 2,
			"p": Vector2(randf_range(200, 470), y), "v": Vector2(-randf_range(55, 80), randf_range(-8, 8)), "flip": true})
	# ...e os alienígenas atrás deles
	var aliens: Array = ["capivara", "abacaxi", "bule", "capivara", "abacaxi", "bule"]
	for i in aliens.size():
		runners.append({"sprite": aliens[i], "frames": 2, "base": 0, "anim": 2,
			"p": Vector2(randf_range(420, 560), randf_range(70, 240)), "v": Vector2(-randf_range(60, 85), 0), "flip": true})
	get_tree().paused = true


func _on_back() -> void:
	playing = false
	visible = false
	back_button.visible = false
	get_tree().paused = false
	if on_back.is_valid():
		on_back.call()


func _process(delta: float) -> void:
	if not playing:
		return
	t += delta
	shake = maxf(shake - delta * 25.0, 0.0)

	# raios laser vindo do céu
	while next_laser < LASER_TIMES.size() and t >= LASER_TIMES[next_laser]:
		_fire_laser(next_laser)
		next_laser += 1
	for i in range(lasers.size() - 1, -1, -1):
		lasers[i]["life"] -= delta
		if lasers[i]["life"] <= 0.0:
			lasers.remove_at(i)

	# gente correndo (dá a volta na tela)
	for r in runners:
		r["p"] += r["v"] * delta
		if r["p"].x < -20:
			r["p"].x = 500.0 + randf() * 40.0

	# fogo e fumaça dos destroços
	if t < CHAOS_END + RED_TIME + RED_HOLD:
		for pr in props:
			if pr["destroyed"] and randf() < 0.6:
				var base: Vector2 = pr["p"] + Vector2(randf_range(-8, 8), -4)
				_spawn(base, Vector2(randf_range(-6, 6), randf_range(-35, -20)), 0.5,
					Color(1.0, randf_range(0.4, 0.8), 0.1), 2)
				if randf() < 0.4:
					_spawn(base + Vector2(0, -8), Vector2(randf_range(-5, 5), -18), 1.4, Color(0.25, 0.22, 0.24, 0.7), 3)
	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]
		pt["life"] -= delta
		if pt["life"] <= 0.0:
			particles.remove_at(i)
			continue
		pt["p"] += pt["v"] * delta
		pt["v"] *= 0.97

	var black_start: float = CHAOS_END + RED_TIME + RED_HOLD
	if t > black_start + BLACK_TIME + 0.3 and not back_button.visible:
		back_button.visible = true
		back_button.reset_size()
		back_button.position = Vector2(roundf((480.0 - back_button.size.x) / 2.0), 175)
		back_button.grab_focus()
	post.visible = t < black_start + BLACK_TIME
	queue_redraw()
	overlay.queue_redraw()


func _fire_laser(i: int) -> void:
	var target: Vector2
	if i < props.size():
		var pr: Dictionary = props[i]
		target = pr["p"]
		pr["destroyed"] = true
	else:
		target = Vector2(randf_range(40, 440), randf_range(80, 240))
	lasers.append({"x": target.x, "y": target.y, "life": 0.3})
	shake = 6.0
	for k in 26:
		var dir := Vector2.RIGHT.rotated(randf() * TAU)
		var col := Color(1.0, randf_range(0.5, 0.95), randf_range(0.1, 0.4))
		_spawn(target, dir * randf_range(30, 130), randf_range(0.3, 0.7), col, 1 + randi() % 2)
	for k in 8:
		_spawn(target, Vector2(randf_range(-20, 20), randf_range(-40, -10)), 1.2, Color(0.3, 0.27, 0.3, 0.8), 3)


func _spawn(p: Vector2, v: Vector2, life: float, col: Color, size: int) -> void:
	particles.append({"p": p, "v": v, "life": life, "max": life, "col": col, "size": size})


func _draw() -> void:
	if not playing:
		return
	var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)).round() * ceilf(shake * 0.5)
	draw_set_transform(off, 0.0, Vector2.ONE)
	# chão da Terra (o mesmo da fase 1), escurecido e avermelhado pela invasão
	var tex: Texture2D = load(TERRA)
	if tex != null:
		draw_texture(tex, (Vector2(240, 135) - tex.get_size() / 2.0).round(), Color(0.75, 0.6, 0.58))
	else:
		draw_rect(Rect2(0, 0, 480, 270), Color(0.25, 0.3, 0.22))
	draw_rect(Rect2(0, 0, 480, 270), Color(0.5, 0.05, 0.0, 0.18 + 0.05 * sin(t * 6.0)))

	# objetos do cenário (ordenados pela altura, para dar profundidade)
	var drawables: Array = []
	for pr in props:
		drawables.append({"y": pr["p"].y, "prop": pr})
	for r in runners:
		drawables.append({"y": r["p"].y, "runner": r})
	drawables.sort_custom(func(a, b): return a["y"] < b["y"])
	for d in drawables:
		if d.has("prop"):
			var pr: Dictionary = d["prop"]
			var sz: Vector2 = Gfx.frame_size(pr["sprite"], 1)
			Gfx.shadow(self, pr["p"] + Vector2(0, sz.y / 2.0), int(sz.x), 0.4)
			var tint := Color(0.22, 0.16, 0.14) if pr["destroyed"] else Color.WHITE
			Gfx.sprite(self, pr["sprite"], 1, 0, pr["p"], false, false, tint)
			if pr["destroyed"]:
				_draw_fire(pr["p"] + Vector2(0, -sz.y / 2.0 + 2.0), sz.x)
		else:
			var r: Dictionary = d["runner"]
			var frame: int = r["base"] + int(t * 10.0 + r["p"].x) % r["anim"]
			Gfx.shadow(self, r["p"] + Vector2(0, 6), 8, 0.35)
			Gfx.sprite(self, r["sprite"], r["frames"], frame, r["p"], r["flip"])

	# raios laser
	for l in lasers:
		var a: float = clampf(l["life"] / 0.3, 0.0, 1.0)
		var top := Vector2(l["x"], -10)
		var bottom := Vector2(l["x"], l["y"])
		draw_line(top, bottom, Color(1.0, 0.1, 0.25, 0.35 * a), 14.0)
		draw_line(top, bottom, Color(1.0, 0.25, 0.4, 0.8 * a), 6.0)
		draw_line(top, bottom, Color(1.0, 0.9, 0.95, a), 2.0)
		Gfx.halo(self, bottom, 40.0, Color(1.0, 0.6, 0.3, 0.6 * a))

	for pt in particles:
		var col: Color = pt["col"]
		col.a *= clampf(pt["life"] / pt["max"] * 1.5, 0.0, 1.0)
		var s: float = pt["size"]
		draw_rect(Rect2((pt["p"] as Vector2).round(), Vector2(s, s)), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_fire(base: Vector2, width: float) -> void:
	Gfx.halo(self, base, width, Color(1.0, 0.45, 0.1, 0.35))
	for i in 6:
		var x: float = base.x + randf_range(-width / 2.5, width / 2.5)
		var h: float = randf_range(3, 9)
		draw_rect(Rect2(roundf(x), roundf(base.y - h), 2, h), Color(1.0, 0.45, 0.08))
		draw_rect(Rect2(roundf(x), roundf(base.y - h * 0.5), 2, h * 0.5), Color(1.0, 0.85, 0.3))


func _draw_overlay() -> void:
	if not playing:
		return
	var font: Font = GameState.font
	# entrada: vem do preto
	if t < 0.5:
		overlay.draw_rect(Rect2(0, 0, 480, 270), Color(0, 0, 0, 1.0 - t / 0.5))
	var red_start: float = CHAOS_END
	var black_start: float = CHAOS_END + RED_TIME + RED_HOLD
	if t >= red_start:
		var red_a: float = clampf((t - red_start) / RED_TIME, 0.0, 1.0)
		overlay.draw_rect(Rect2(0, 0, 480, 270), Color(0.6, 0.0, 0.02, 0.85 * red_a))
		var black_a: float = clampf((t - black_start) / BLACK_TIME, 0.0, 1.0)
		overlay.draw_rect(Rect2(0, 0, 480, 270), Color(0, 0, 0, black_a))
		var text_col := Color.WHITE.lerp(Color(0.95, 0.1, 0.1), black_a)
		text_col.a = red_a
		Gfx.text(overlay, font, Vector2(0, 128), "IT'S OVER PRO BETA", 24, text_col, HORIZONTAL_ALIGNMENT_CENTER, 480)
		if black_a >= 1.0:
			Gfx.text(overlay, font, Vector2(0, 150), "Os alienígenas invadiram a Terra...", 8,
				Color(0.7, 0.7, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 480)
