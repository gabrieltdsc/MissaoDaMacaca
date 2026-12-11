extends Area2D
## Inimigo comum: vai atrás do MegaChad. Cada fase tem o seu bicho (sprites em assets/sprites):
## Terra = Chinelão Raivoso, Galáxia = Capivara Astronauta, Sol = Abacaxi Flamejante, Buraco negro = Bule do Vazio.

signal killed(enemy)

const Gfx := preload("res://scripts/gfx.gd")

## estilo -> [arquivo do sprite, nº de quadros, largura da sombra, cor dos estilhaços]
const STYLES := {
	"chinelo": ["chinelo", 2, 12, Color(0.35, 0.75, 0.3)],
	"capivara": ["capivara", 2, 14, Color(0.6, 0.4, 0.22)],
	"abacaxi": ["abacaxi", 2, 12, Color(1.0, 0.8, 0.25)],
	"bule": ["bule", 2, 14, Color(0.6, 0.3, 0.85)],
	"boss": ["macaca", 2, 36, Color(1.0, 0.45, 0.7)],
}

var hp: float = 20.0
var max_hp: float = 20.0
var speed: float = 40.0
var radius: float = 7.0
var style: String = "chinelo"
var target
var flash: float = 0.0
var dead: bool = false
var wobble: float = 0.0
var anim: float = 0.0
var facing_left: bool = false
var slow_t: float = 0.0          # Taser: tempo restante de lentidão
var push: Vector2 = Vector2.ZERO # Bola de Fogo / Havaiana: empurrão
var stun_t: float = 0.0          # especial do Taser: atordoado (parado)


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
	anim = randf()


func _physics_process(delta: float) -> void:
	anim += delta
	if stun_t <= 0.0 and target != null and is_instance_valid(target):
		var to_target: Vector2 = target.global_position - global_position
		if to_target.length() > 1.0:
			wobble += delta * 4.0
			var dir: Vector2 = to_target.normalized().rotated(sin(wobble) * 0.35)
			position += dir * speed * (0.35 if slow_t > 0.0 else 1.0) * delta
			if absf(dir.x) > 0.2:
				facing_left = dir.x < 0.0
	position += push * delta
	push = push.move_toward(Vector2.ZERO, 500.0 * delta)
	slow_t = maxf(slow_t - delta, 0.0)
	stun_t = maxf(stun_t - delta, 0.0)
	flash = maxf(flash - delta, 0.0)
	queue_redraw()


func apply_slow(t: float) -> void:
	slow_t = maxf(slow_t, t)


func apply_stun(t: float) -> void:
	stun_t = maxf(stun_t, t)


func apply_push(v: Vector2) -> void:
	push += v


func hit(dmg: float) -> void:
	if dead:
		return
	hp -= dmg
	flash = 0.08
	if hp <= 0.0:
		dead = true
		killed.emit(self)
		queue_free()


func debris_color() -> Color:
	return STYLES.get(style, STYLES["chinelo"])[3]


func _draw() -> void:
	var info: Array = STYLES.get(style, STYLES["chinelo"])
	Gfx.shadow(self, Vector2(0, 8), info[2])
	var frame: int = int(anim * 6.0) % 2
	var bob: float = -1.0 if frame == 0 else 0.0
	var tint := Color(0.6, 0.85, 1.0) if slow_t > 0.0 else Color.WHITE
	Gfx.sprite(self, info[0], info[1], frame, Vector2(0, -1 + bob), facing_left, flash > 0.0, tint)
	if slow_t > 0.0 and int(anim * 20.0) % 2 == 0:
		draw_rect(Rect2(randi_range(-6, 5), randi_range(-8, 4), 1, 1), Color(0.7, 1.0, 1.0))
	if stun_t > 0.0:
		_draw_stun_stars(Vector2(0, -radius - 4))
	if hp < max_hp:
		var w: float = 12.0
		var y: float = -radius - 7.0
		draw_rect(Rect2(-w / 2 - 1, y - 1, w + 2, 4), Color(0.05, 0.03, 0.08, 0.85))
		draw_rect(Rect2(-w / 2, y, w * clampf(hp / max_hp, 0.0, 1.0), 2), Color(0.95, 0.25, 0.25))


## Estrelinhas girando em cima da cabeça (atordoado).
func _draw_stun_stars(center: Vector2) -> void:
	for i in 3:
		var a: float = anim * 6.0 + TAU * i / 3.0
		var p: Vector2 = (center + Vector2(cos(a) * 7.0, sin(a) * 2.0)).round()
		draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 1)), Color(1.0, 0.95, 0.4))
		draw_rect(Rect2(p - Vector2(0, 1), Vector2(1, 3)), Color(1.0, 0.95, 0.4))
