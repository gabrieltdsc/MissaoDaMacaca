extends "res://scripts/enemy.gd"
## A Macaca: macaco gigante com detalhes extraterrestres. Chefão da fase 4.

var main_ref
var shot_timer: float = 2.5


func _init() -> void:
	radius = 22.0


func _physics_process(delta: float) -> void:
	super(delta)
	shot_timer -= delta
	if shot_timer <= 0.0:
		shot_timer = 2.2
		var n: int = 14
		var offset: float = randf() * TAU
		for i in n:
			var d: Vector2 = Vector2.RIGHT.rotated(offset + TAU * i / n)
			main_ref.spawn_enemy_bullet(global_position + d * radius, d)


func _draw() -> void:
	var r: float = radius
	var fur := Color(0.42, 0.26, 0.14)
	var face := Color(0.78, 0.58, 0.42)
	if flash > 0.0:
		fur = Color.WHITE
		face = Color.WHITE
	# antenas alienígenas
	draw_line(Vector2(-r * 0.5, -r * 1.1), Vector2(-r * 0.8, -r * 1.7), Color(0.25, 1.0, 0.45), 2.0)
	draw_line(Vector2(r * 0.5, -r * 1.1), Vector2(r * 0.8, -r * 1.7), Color(0.25, 1.0, 0.45), 2.0)
	draw_circle(Vector2(-r * 0.8, -r * 1.7), 3.0, Color(0.25, 1.0, 0.45))
	draw_circle(Vector2(r * 0.8, -r * 1.7), 3.0, Color(0.25, 1.0, 0.45))
	# corpo, braços e cabeça
	draw_circle(Vector2(0, r * 0.3), r, fur)
	draw_circle(Vector2(-r * 1.0, r * 0.5), r * 0.4, fur)
	draw_circle(Vector2(r * 1.0, r * 0.5), r * 0.4, fur)
	draw_circle(Vector2(0, -r * 0.6), r * 0.7, fur)
	draw_circle(Vector2(0, -r * 0.45), r * 0.48, face)
	# três olhos verdes
	for x in [-r * 0.25, 0.0, r * 0.25]:
		draw_circle(Vector2(x, -r * 0.6), 2.5, Color(0.25, 1.0, 0.45))
	draw_rect(Rect2(-r * 0.25, -r * 0.3, r * 0.5, 2), Color(0.2, 0.1, 0.05))
