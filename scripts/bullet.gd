extends Area2D
## Tiro do jogador. Pode quicar nas bordas da arena (buff Ricochete).

var velocity: Vector2 = Vector2.ZERO
var damage: float = 10.0
var bounces: int = 0
var arena: Rect2
var life: float = 2.5
var spent: bool = false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 2.5
	shape.shape = circle
	add_child(shape)
	area_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if not arena.has_point(position):
		if bounces > 0:
			bounces -= 1
			if position.x < arena.position.x or position.x > arena.end.x:
				velocity.x = -velocity.x
			if position.y < arena.position.y or position.y > arena.end.y:
				velocity.y = -velocity.y
			position = position.clamp(arena.position, arena.end)
		else:
			queue_free()


func _on_hit(a) -> void:
	if spent:
		return
	if a.is_in_group("enemy"):
		spent = true
		a.hit(damage)
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(-2, -2, 4, 4), Color(1.0, 0.95, 0.5))
	draw_rect(Rect2(-1, -1, 2, 2), Color.WHITE)
