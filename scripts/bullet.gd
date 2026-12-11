extends Area2D
## Projéteis do jogador:
## - "pistola": tiro reto.
## - "fogo": bola de fogo que explode ao acertar (dano em área e chance de empurrar).
## - "havaiana": chinelo vermelho girando, teleguiado com curva limitada. Se o alvo desviar muito, erra.
## Todos podem quicar nas bordas (Ricochete) e se partir ao acertar (Fragmentos).

const Gfx := preload("res://scripts/gfx.gd")
const HAVAIANA_TURN := 4.5     # quanto a havaiana consegue virar por segundo (radianos)
const HAVAIANA_SPIN := 22.0    # velocidade do giro

var kind: String = "pistola"
var velocity: Vector2 = Vector2.ZERO
var damage: float = 10.0
var bounces: int = 0
var split: int = 0            # nível de Fragmentos: ao acertar vira 1 + split pedaços
var fragment: bool = false    # pedaços não se partem de novo
var big: int = 0              # nível de Bala Gigante
var ignore = null             # inimigo que o pedaço deve ignorar (o que acabou de ser atingido)
var homing_target = null      # alvo da havaiana
var chain: int = 0            # Tiro em Cadeia: quantos inimigos a mais o tiro ainda pode acertar
var hit_list: Array = []      # inimigos já atingidos por este tiro
var arena: Rect2
var life: float = 2.5
var spent: bool = false
var spin: float = 0.0
var t: float = 0.0
var main_ref


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	if fragment:
		kind = "pistola"
		circle.radius = 1.5
		life = 0.7
	else:
		match kind:
			"fogo":
				circle.radius = 3.5 * (1.0 + 0.5 * big)
			"havaiana":
				circle.radius = 5.0 * (1.0 + 0.3 * big)
				life = 1.8
			_:
				circle.radius = 2.5 * (1.0 + 0.5 * big)
	shape.shape = circle
	add_child(shape)
	area_entered.connect(_on_hit)
	spin = randf() * TAU
	if kind != "havaiana":
		# brilho HD: tiro aditivo com halo suave (o núcleo continua em pixel)
		material = Gfx.additive()
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if kind == "fogo":
		add_child(Gfx.make_light(Color(1.0, 0.55, 0.15), 45.0, 0.9))


func _physics_process(delta: float) -> void:
	t += delta
	if kind == "havaiana":
		spin += HAVAIANA_SPIN * delta
		if homing_target != null and is_instance_valid(homing_target) and not homing_target.dead:
			# vira em direção ao alvo, mas com limite: se ele se mexer muito, a havaiana passa reto
			var want: float = (homing_target.global_position - global_position).angle()
			var cur: float = velocity.angle()
			velocity = Vector2.RIGHT.rotated(rotate_toward(cur, want, HAVAIANA_TURN * delta)) * velocity.length()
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
	if kind != "pistola":
		queue_redraw()


func _on_hit(a) -> void:
	if spent or a == ignore or hit_list.has(a):
		return
	if not a.is_in_group("enemy"):
		return
	hit_list.append(a)
	a.hit(damage)
	if main_ref != null:
		match kind:
			"fogo":
				main_ref.call_deferred("explode", global_position, damage, a)
			"havaiana":
				a.apply_push(velocity.normalized() * 90.0)
				main_ref.fx.popup(global_position + Vector2(0, -8), "PLAFT!", Color(1.0, 0.35, 0.3))
				main_ref.fx.burst(global_position, Color(0.9, 0.15, 0.15), 8, 60.0)
			_:
				main_ref.fx.spark(global_position, Color(1.0, 0.95, 0.6))
		if split > 0 and not fragment and hit_list.size() == 1:
			main_ref.call_deferred("split_bullet", global_position, velocity, damage, bounces, split, a)
		# Tiro em Cadeia: em vez de sumir, o tiro pula para o inimigo mais perto que ainda não acertou
		if chain > 0:
			var next = main_ref.nearest_enemy(global_position, 140.0, hit_list)
			if next != null:
				chain -= 1
				velocity = (next.global_position - global_position).normalized() * velocity.length()
				if kind == "havaiana":
					homing_target = next
				life = maxf(life, 1.0)
				main_ref.fx.spark(global_position, Color(0.95, 0.5, 1.0))
				return
	spent = true
	queue_free()


func _draw() -> void:
	if fragment:
		Gfx.halo(self, Vector2.ZERO, 5.0, Color(1.0, 0.4, 0.7, 0.5))
		var back_f: Vector2 = -velocity.normalized() * 3.0
		draw_line(Vector2.ZERO, back_f, Color(1.0, 0.45, 0.75, 0.5), 1.0)
		draw_rect(Rect2(-1, -1, 2, 2), Color(1.0, 0.75, 0.9))
		return
	var s: float = roundf(2.0 * (1.0 + 0.5 * big))
	match kind:
		"fogo":
			_draw_fireball(s)
		"havaiana":
			_draw_havaiana()
		_:
			Gfx.halo(self, Vector2.ZERO, 8.0 + s * 2.0, Color(1.0, 0.75, 0.3, 0.55))
			var back: Vector2 = -velocity.normalized() * 5.0
			draw_line(Vector2.ZERO, back * (s / 2.0), Color(1.0, 0.8, 0.3, 0.45), s)
			draw_rect(Rect2(-s - 1, -s - 1, s * 2 + 2, s * 2 + 2), Color(1.0, 0.9, 0.4, 0.25))
			draw_rect(Rect2(-s, -s, s * 2, s * 2), Color(1.0, 0.85, 0.3))
			draw_rect(Rect2(-s / 2, -s / 2, s, s), Color.WHITE)


func _draw_fireball(s: float) -> void:
	var dir: Vector2 = velocity.normalized()
	Gfx.halo(self, Vector2.ZERO, 10.0 + s * 2.0, Color(1.0, 0.45, 0.1, 0.4))
	# rastro de fogo
	for i in 4:
		var p: Vector2 = (-dir * (3.0 + i * 3.0) + Vector2(randf_range(-1, 1), randf_range(-1, 1))).round()
		var c := Color(1.0, 0.55 - i * 0.1, 0.1, 0.7 - i * 0.15)
		draw_rect(Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), c)
	var flick: float = 1.0 if int(t * 20.0) % 2 == 0 else 0.0
	var r: float = s + 1.0
	draw_rect(Rect2(-r - 1 - flick, -r - 1 - flick, (r + 1 + flick) * 2, (r + 1 + flick) * 2), Color(1.0, 0.4, 0.05, 0.3))
	draw_rect(Rect2(-r, -r, r * 2, r * 2), Color(1.0, 0.45, 0.08))
	draw_rect(Rect2(-r + 1, -r + 1, r * 2 - 2, r * 2 - 2), Color(1.0, 0.75, 0.2))
	draw_rect(Rect2(-1, -1, 2, 2), Color(1.0, 1.0, 0.8))


func _draw_havaiana() -> void:
	var tex: Texture2D = Gfx.tex("havaiana")
	if tex == null:
		return
	# rastro de "vento"
	var dir: Vector2 = velocity.normalized()
	for i in 3:
		var p: Vector2 = (-dir * (5.0 + i * 4.0)).round()
		draw_rect(Rect2(p, Vector2(1, 1)), Color(1, 1, 1, 0.5 - i * 0.15))
	# gira em passos de 45 graus para continuar com cara de pixel art
	var ang: float = snappedf(spin, PI / 4.0)
	var sc: float = 1.0 + 0.3 * big
	draw_set_transform(Vector2.ZERO, ang, Vector2(sc, sc))
	draw_texture_rect_region(tex, Rect2(-3, -6, 7, 13), Rect2(0, 0, 7, 13))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
