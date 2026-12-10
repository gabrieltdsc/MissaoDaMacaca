extends Area2D
## Tiro inimigo (usado pela Macaca). Tira 10 de vida ao encostar no MegaChad.

var velocity: Vector2 = Vector2.ZERO
var arena: Rect2


func _ready() -> void:
	add_to_group("enemy_bullet")
	collision_layer = 8
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 3.0
	shape.shape = circle
	add_child(shape)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	if not arena.grow(20.0).has_point(position):
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 3.5, Color(0.25, 0.9, 0.35))
	draw_circle(Vector2.ZERO, 1.5, Color(0.85, 1.0, 0.85))
