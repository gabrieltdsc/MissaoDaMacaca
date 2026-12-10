extends Area2D
## Item que cai dos inimigos: moeda ou buff temporário.

var kind: String = "moeda"   # "moeda" ou o id de um buff
var value: int = 1
var player
var life: float = 12.0
var magnet_all: bool = false   # moedas da Macaca voam direto para o jogador


func _ready() -> void:
	add_to_group("pickup")
	collision_layer = 16
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	add_child(shape)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if player != null and is_instance_valid(player):
		var d: float = global_position.distance_to(player.global_position)
		if magnet_all:
			life = maxf(life, 3.5)
			global_position = global_position.move_toward(player.global_position, (120.0 + d) * delta)
		elif d < 40.0:
			global_position = global_position.move_toward(player.global_position, 140.0 * delta)
	queue_redraw()


func _draw() -> void:
	if life < 3.0 and int(life * 8.0) % 2 == 0:
		return
	if kind == "moeda":
		draw_circle(Vector2.ZERO, 3.5, Color(1.0, 0.8, 0.15))
		draw_circle(Vector2.ZERO, 2.0, Color(1.0, 0.95, 0.55))
	else:
		var info: Dictionary = GameState.BUFFS[kind]
		draw_rect(Rect2(-6, -6, 12, 12), Color.BLACK)
		draw_rect(Rect2(-5, -5, 10, 10), info["cor"])
		draw_string(ThemeDB.fallback_font, Vector2(-5, 3), info["letra"], HORIZONTAL_ALIGNMENT_CENTER, 10, 8, Color.BLACK)
