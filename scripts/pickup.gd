extends Area2D
## Item que cai dos inimigos: moeda ou buff temporário.

const Gfx := preload("res://scripts/gfx.gd")

var kind: String = "moeda"   # "moeda" ou o id de um buff
var value: int = 1
var player
var life: float = 12.0
var magnet_all: bool = false   # moedas da Macaca voam direto para o jogador
var t: float = 0.0


func _ready() -> void:
	add_to_group("pickup")
	collision_layer = 16
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	add_child(shape)
	t = randf() * 2.0


func _physics_process(delta: float) -> void:
	t += delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if player != null and is_instance_valid(player):
		var d: float = global_position.distance_to(player.global_position)
		if magnet_all:
			life = maxf(life, 3.5)
			global_position = global_position.move_toward(player.global_position, (120.0 + d) * delta)
		elif d < 40.0 * (1.0 + 1.5 * player.stat("ima")):
			global_position = global_position.move_toward(player.global_position, 140.0 * delta)
	queue_redraw()


func _draw() -> void:
	if life < 3.0 and int(life * 8.0) % 2 == 0:
		return
	var hover: float = roundf(sin(t * 4.0) * 1.5) - 2.0
	if kind == "moeda":
		Gfx.shadow(self, Vector2(0, 4), 6, 0.3)
		Gfx.sprite(self, "moeda", 4, int(t * 8.0) % 4, Vector2(0, hover))
		return
	var info: Dictionary = GameState.BUFFS[kind]
	var col: Color = info["cor"]
	var glow: float = 0.25 + 0.2 * sin(t * 6.0)
	Gfx.shadow(self, Vector2(0, 6), 10, 0.3)
	var y: float = hover - 1.0
	draw_rect(Rect2(-8, y - 8, 16, 16), Color(col.r, col.g, col.b, glow))
	draw_rect(Rect2(-6, y - 6, 12, 12), Color(0.04, 0.03, 0.07))
	draw_rect(Rect2(-5, y - 5, 10, 10), col.darkened(0.2))
	draw_rect(Rect2(-5, y - 5, 10, 2), col.lightened(0.3))
	Gfx.text(self, GameState.font, Vector2(-5, y + 3), info["letra"], 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 11)
