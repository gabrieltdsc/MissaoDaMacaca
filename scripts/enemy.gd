extends Area2D
## Inimigo básico: vai atrás do MegaChad. Visual provisório (inimigos ainda a definir no GDD).

signal killed(enemy)

var hp: float = 20.0
var max_hp: float = 20.0
var speed: float = 40.0
var radius: float = 6.0
var style: String = "terra"   # "terra" (bonecos da fase 1) ou "alien"
var target
var flash: float = 0.0
var dead: bool = false
var wobble: float = 0.0


func setup(p_hp: float, p_speed: float, p_style: String, p_target) -> void:
	hp = p_hp
	max_hp = p_hp
	speed = p_speed
	style = p_style
	target = p_target


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 2
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)
	wobble = randf() * TAU


func _physics_process(delta: float) -> void:
	if target != null and is_instance_valid(target):
		var to_target: Vector2 = target.global_position - global_position
		if to_target.length() > 1.0:
			wobble += delta * 4.0
			var dir: Vector2 = to_target.normalized().rotated(sin(wobble) * 0.35)
			position += dir * speed * delta
	flash = maxf(flash - delta, 0.0)
	queue_redraw()


func hit(dmg: float) -> void:
	if dead:
		return
	hp -= dmg
	flash = 0.08
	if hp <= 0.0:
		dead = true
		killed.emit(self)
		queue_free()


func _draw() -> void:
	var r: float = radius
	var body: Color
	if style == "terra":
		body = Color(0.45, 0.65, 0.35)
	else:
		body = Color(0.6, 0.3, 0.8)
	if flash > 0.0:
		body = Color.WHITE
	if style == "terra":
		# "Boneco" da Terra
		draw_rect(Rect2(-r * 0.6, -r, r * 1.2, r * 0.9), body.lightened(0.2))
		draw_rect(Rect2(-r * 0.7, -r * 0.1, r * 1.4, r * 1.1), body)
		draw_rect(Rect2(-r * 0.35, -r * 0.7, r * 0.25, r * 0.25), Color(0.9, 0.1, 0.1))
		draw_rect(Rect2(r * 0.1, -r * 0.7, r * 0.25, r * 0.25), Color(0.9, 0.1, 0.1))
	else:
		# Criatura alienígena
		draw_circle(Vector2.ZERO, r, body)
		draw_circle(Vector2(0, -r * 0.15), r * 0.45, Color.WHITE)
		draw_circle(Vector2(0, -r * 0.15), r * 0.22, Color.BLACK)
	if hp < max_hp:
		draw_rect(Rect2(-r, -r - 4, r * 2.0, 2), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-r, -r - 4, r * 2.0 * (hp / max_hp), 2), Color(0.9, 0.2, 0.2))
