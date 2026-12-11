extends Node2D
## Efeitos visuais simples em pixel art: estilhaços, faíscas e o raio em corrente.

const Gfx := preload("res://scripts/gfx.gd")

var particles: Array = []   # {p, v, life, max, col, size}
var bolts: Array = []       # {points: PackedVector2Array, life}
var popups: Array = []      # {p, text, col, life}
var rings: Array = []       # {p, r, max, col, life}
var beams: Array = []       # {a, b, w, col, life}
var stamps: Array = []      # chinelão do especial: {p, life}
var lights: Array = []      # luzes passageiras: {node, life, max, energy}


func _ready() -> void:
	z_index = 20


## Explosão de pedacinhos quadrados (morte de inimigo, impacto).
func burst(pos: Vector2, color: Color, amount: int = 10, speed: float = 70.0) -> void:
	for i in amount:
		var dir := Vector2.RIGHT.rotated(randf() * TAU)
		var life: float = randf_range(0.25, 0.55)
		var col := color
		if randf() < 0.3:
			col = color.lightened(0.5)
		particles.append({
			"p": pos, "v": dir * speed * randf_range(0.4, 1.0),
			"life": life, "max": life, "col": col, "size": 1 + randi() % 2,
		})


func spark(pos: Vector2, color: Color) -> void:
	burst(pos, color, 4, 45.0)


## Raio elétrico em zigue-zague passando pelos pontos (em coordenadas globais).
func lightning(points: Array) -> void:
	var jagged := PackedVector2Array()
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var steps: int = maxi(2, int(a.distance_to(b) / 8.0))
		var normal: Vector2 = (b - a).normalized().orthogonal()
		for s in steps:
			var t: float = float(s) / steps
			var off: float = 0.0 if s == 0 else randf_range(-4.0, 4.0)
			jagged.append((a.lerp(b, t) + normal * off).round())
	if points.size() > 0:
		jagged.append(points[points.size() - 1])
	bolts.append({"points": jagged, "life": 0.18})
	for p in points.slice(1):
		spark(p, Color(0.6, 1.0, 1.0))


## Texto de impacto que sobe e some (ex.: "PLAFT!").
func popup(pos: Vector2, text: String, color: Color) -> void:
	popups.append({"p": pos, "text": text, "col": color, "life": 0.6})


## Anel que se expande (explosões e ondas de choque).
func ring(pos: Vector2, radius: float, color: Color, duration: float = 0.25) -> void:
	rings.append({"p": pos, "r": 2.0, "max": radius, "col": color, "life": duration, "dur": duration})


## Clarão de luz que some rápido (explosões, especiais). No máximo 8 ao mesmo tempo.
func flash_light(pos: Vector2, color: Color, radius: float, duration: float) -> void:
	if lights.size() >= 8:
		var old: Dictionary = lights.pop_front()
		old["node"].queue_free()
	var l: PointLight2D = Gfx.make_light(color, radius, 1.4)
	l.position = pos
	add_child(l)
	lights.append({"node": l, "life": duration, "max": duration, "energy": 1.4})


## Feixe grosso (especial da pistola).
func beam(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	beams.append({"a": a, "b": b, "w": width, "col": color, "life": 0.4})


## Chinelão gigante batendo no chão (especial da havaiana).
func stamp(pos: Vector2) -> void:
	stamps.append({"p": pos, "life": 0.5})


func _process(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]
		pt["life"] -= delta
		if pt["life"] <= 0.0:
			particles.remove_at(i)
			continue
		pt["p"] += pt["v"] * delta
		pt["v"] *= 0.9
	for i in range(popups.size() - 1, -1, -1):
		popups[i]["life"] -= delta
		popups[i]["p"] += Vector2(0, -30.0 * delta)
		if popups[i]["life"] <= 0.0:
			popups.remove_at(i)
	for i in range(rings.size() - 1, -1, -1):
		var rg: Dictionary = rings[i]
		rg["life"] -= delta
		rg["r"] = lerpf(rg["max"], 2.0, rg["life"] / rg["dur"])
		if rg["life"] <= 0.0:
			rings.remove_at(i)
	for i in range(lights.size() - 1, -1, -1):
		var lt: Dictionary = lights[i]
		lt["life"] -= delta
		if lt["life"] <= 0.0:
			lt["node"].queue_free()
			lights.remove_at(i)
		else:
			lt["node"].energy = lt["energy"] * lt["life"] / lt["max"]
	for arr in [beams, stamps]:
		for i in range(arr.size() - 1, -1, -1):
			arr[i]["life"] -= delta
			if arr[i]["life"] <= 0.0:
				arr.remove_at(i)
	for i in range(bolts.size() - 1, -1, -1):
		bolts[i]["life"] -= delta
		if bolts[i]["life"] <= 0.0:
			bolts.remove_at(i)
	queue_redraw()


func clear() -> void:
	particles.clear()
	bolts.clear()
	popups.clear()
	rings.clear()
	beams.clear()
	stamps.clear()
	for lt in lights:
		lt["node"].queue_free()
	lights.clear()


func _draw() -> void:
	for pt in particles:
		var col: Color = pt["col"]
		col.a = clampf(pt["life"] / pt["max"] * 1.5, 0.0, 1.0)
		var s: float = pt["size"]
		draw_rect(Rect2((pt["p"] as Vector2).round(), Vector2(s, s)), col)
	for bm in beams:
		var ba: float = clampf(bm["life"] / 0.4, 0.0, 1.0)
		var bc: Color = bm["col"]
		var w: float = bm["w"] * (0.4 + 0.6 * ba)
		draw_line(bm["a"], bm["b"], Color(bc.r, bc.g, bc.b, 0.35 * ba), w * 1.8)
		draw_line(bm["a"], bm["b"], Color(bc.r, bc.g, bc.b, ba), w)
		draw_line(bm["a"], bm["b"], Color(1, 1, 1, ba), maxf(2.0, w * 0.35))
	for st in stamps:
		var sa: float = clampf(st["life"] / 0.5, 0.0, 1.0)
		var tex: Texture2D = Gfx.tex("havaiana")
		if tex != null:
			var drop: float = maxf(0.0, (sa - 0.7) / 0.3) * 60.0   # cai do céu nos primeiros quadros
			var sc := 5.0
			var pos: Vector2 = (st["p"] as Vector2) + Vector2(-3.5 * sc, -6.5 * sc - drop)
			draw_set_transform(pos.round(), 0.0, Vector2(sc, sc))
			draw_texture_rect_region(tex, Rect2(0, 0, 7, 13), Rect2(0, 0, 7, 13), Color(1, 1, 1, minf(1.0, sa * 2.0)))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for rg in rings:
		var a: float = clampf(rg["life"] / rg["dur"], 0.0, 1.0)
		var c: Color = rg["col"]
		draw_circle(rg["p"], rg["r"], Color(c.r, c.g, c.b, 0.25 * a))
		draw_arc(rg["p"], rg["r"], 0.0, TAU, 24, Color(c.r, c.g, c.b, a), 2.0)
	for pp in popups:
		var c2: Color = pp["col"]
		c2.a = clampf(pp["life"] / 0.3, 0.0, 1.0)
		var pos: Vector2 = (pp["p"] as Vector2).round() - Vector2(60, 0)
		draw_string(GameState.font, pos + Vector2(1, 1), pp["text"], HORIZONTAL_ALIGNMENT_CENTER, 120, 8, Color(0, 0, 0, c2.a))
		draw_string(GameState.font, pos, pp["text"], HORIZONTAL_ALIGNMENT_CENTER, 120, 8, c2)
	for b in bolts:
		var a: float = clampf(b["life"] / 0.18, 0.0, 1.0)
		var pts: PackedVector2Array = b["points"]
		if pts.size() >= 2:
			draw_polyline(pts, Color(0.3, 0.9, 1.0, 0.5 * a), 3.0)
			draw_polyline(pts, Color(0.9, 1.0, 1.0, a), 1.0)
