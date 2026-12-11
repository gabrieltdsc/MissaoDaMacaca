extends Area2D

const Gfx := preload("res://scripts/gfx.gd")
## Tiro inimigo (usado pela Macaca). Tira 10 de vida ao encostar no MegaChad.

var velocity: Vector2 = Vector2.ZERO
var arena: Rect2
var t: float = 0.0


func _ready() -> void:
	add_to_group("enemy_bullet")
	collision_layer = 8
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 3.0
	shape.shape = circle
	add_child(shape)
	material = Gfx.additive()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _physics_process(delta: float) -> void:
	t += delta
	position += velocity * delta
	if not arena.grow(20.0).has_point(position):
		queue_free()
	queue_redraw()


func _draw() -> void:
	var blink: bool = int(t * 12.0) % 2 == 0
	Gfx.halo(self, Vector2.ZERO, 10.0, Color(1.0, 0.3, 0.7, 0.6))
	draw_rect(Rect2(-4, -4, 8, 8), Color(1.0, 0.3, 0.7, 0.3))
	draw_rect(Rect2(-3, -2, 6, 4), Color(0.95, 0.3, 0.65))
	draw_rect(Rect2(-2, -3, 4, 6), Color(0.95, 0.3, 0.65))
	draw_rect(Rect2(-1, -1, 2, 2), Color.WHITE if blink else Color(1.0, 0.8, 0.9))
