extends Node2D
## Partículas de ambiente (o "ar" da cena, típico do HD-2D): poeira na Terra, brilhos na galáxia,
## brasas subindo perto do sol e partículas sendo sugadas pelo buraco negro. Ficam na tela, seguindo a câmera.

const Gfx := preload("res://scripts/gfx.gd")
const COUNT := 70

var phase: int = 0
var motes: Array = []
var t: float = 0.0
var hole_pos: Vector2 = Vector2.ZERO   # posição do buraco negro (fase 4)


func _ready() -> void:
	z_index = 15
	material = Gfx.additive()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for i in COUNT:
		motes.append(_new_mote(true))


func set_phase(p: int) -> void:
	phase = p
	motes.clear()
	for i in COUNT:
		motes.append(_new_mote(true))


func _view_rect() -> Rect2:
	var cam := get_viewport().get_camera_2d()
	var c: Vector2 = cam.get_screen_center_position() if cam != null else Vector2.ZERO
	return Rect2(c - Vector2(260, 155), Vector2(520, 310))


func _new_mote(anywhere: bool) -> Dictionary:
	var r := _view_rect()
	var p := Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y))
	if not anywhere and phase == 2:
		p.y = r.end.y   # brasas nascem embaixo
	var v := Vector2(randf_range(-6, 6), randf_range(-4, 4))
	match phase:
		0:
			v = Vector2(randf_range(4, 12), randf_range(-2, 2))
		2:
			v = Vector2(randf_range(-6, 6), randf_range(-30, -12))
	return {"p": p, "v": v, "s": randf_range(0.6, 1.8), "o": randf() * TAU, "life": randf_range(3.0, 8.0)}


func _process(delta: float) -> void:
	t += delta
	var r := _view_rect().grow(20)
	for i in motes.size():
		var m: Dictionary = motes[i]
		m["life"] -= delta
		if phase == 3:
			var to_hole: Vector2 = hole_pos - m["p"]
			m["v"] = (m["v"] as Vector2).lerp(to_hole.normalized() * 40.0 + to_hole.orthogonal().normalized() * 25.0, delta)
			if to_hole.length() < 50.0:
				m["life"] = 0.0
		m["p"] += m["v"] * delta
		if m["life"] <= 0.0 or not r.has_point(m["p"]):
			motes[i] = _new_mote(false)
	queue_redraw()


func _draw() -> void:
	var col: Color
	match phase:
		0:
			col = Color(1.0, 0.95, 0.75, 0.35)
		1:
			col = Color(0.55, 0.85, 1.0, 0.55)
		2:
			col = Color(1.0, 0.55, 0.15, 0.7)
		_:
			col = Color(0.8, 0.5, 1.0, 0.6)
	for m in motes:
		var tw: float = 0.55 + 0.45 * sin(t * 2.5 + m["o"])
		var c := Color(col.r, col.g, col.b, col.a * tw * clampf(m["life"], 0.0, 1.0))
		var p: Vector2 = m["p"]
		Gfx.halo(self, p, 3.0 * m["s"], c)
		draw_rect(Rect2(p.round(), Vector2(1, 1)), c)
