extends Area2D
## MegaChad: anda com WASD e atira sozinho na direção do mouse.

signal died
signal health_changed(value: int, max_value: int)

const BASE_SPEED := 90.0
const BASE_FIRE_INTERVAL := 0.4
const BASE_DAMAGE := 10.0
const BULLET_SPREAD_DEG := 10.0
const TEMP_BUFF_DURATION := 10.0
const CONTACT_DAMAGE := 10
const INVULN_TIME := 0.6
const LASER_INTERVAL := 2.0
const LASER_LENGTH := 900.0

var temp_duration: float = TEMP_BUFF_DURATION
var max_health: int = 100
var health: int = 100
var perm: Dictionary = {}   # buffs permanentes (loja + cartas): id -> nível
var temp: Array = []        # buffs temporários: [{"id": String, "t": float}]
var arena: Rect2
var main_ref
var fire_timer: float = 0.0
var laser_timer: float = 0.0
var invuln: float = 0.0
var aim_dir: Vector2 = Vector2.RIGHT
var alive: bool = true
var laser_flash: float = 0.0
var laser_to: Vector2 = Vector2.ZERO


func _ready() -> void:
	collision_layer = 1
	collision_mask = 2 | 8 | 16  # inimigos, tiros inimigos, itens
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	add_child(shape)
	area_entered.connect(_on_area_entered)


## Nível total de um buff: permanente + temporários ativos (são cumulativos).
func stat(id: String) -> int:
	var n: int = int(perm.get(id, 0))
	for b in temp:
		if b["id"] == id:
			n += 1
	return n


func speed() -> float:
	return BASE_SPEED * (1.0 + 0.12 * stat("velocidade"))


func fire_interval() -> float:
	return BASE_FIRE_INTERVAL / (1.0 + 0.25 * stat("cadencia"))


func damage() -> float:
	return BASE_DAMAGE * (1.0 + 0.3 * stat("dano"))


func temp_time_left(id: String) -> float:
	var best: float = 0.0
	for b in temp:
		if b["id"] == id:
			best = maxf(best, b["t"])
	return best


func _physics_process(delta: float) -> void:
	if alive:
		var dir := Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_W):
			dir.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S):
			dir.y += 1.0
		if Input.is_physical_key_pressed(KEY_A):
			dir.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			dir.x += 1.0
		position += dir.normalized() * speed() * delta
		position = position.clamp(arena.position + Vector2(8, 8), arena.end - Vector2(8, 8))

		var to_mouse: Vector2 = get_global_mouse_position() - global_position
		if to_mouse.length() > 1.0:
			aim_dir = to_mouse.normalized()

		fire_timer -= delta
		if fire_timer <= 0.0:
			fire_timer = fire_interval()
			shoot()

		if stat("raio") > 0:
			laser_timer -= delta
			if laser_timer <= 0.0:
				laser_timer = LASER_INTERVAL
				fire_laser()

	for i in range(temp.size() - 1, -1, -1):
		temp[i]["t"] -= delta
		if temp[i]["t"] <= 0.0:
			temp.remove_at(i)

	invuln = maxf(invuln - delta, 0.0)
	laser_flash = maxf(laser_flash - delta, 0.0)

	if alive and invuln <= 0.0:
		for a in get_overlapping_areas():
			if a.is_in_group("enemy"):
				take_damage(CONTACT_DAMAGE)
				break

	queue_redraw()


func shoot() -> void:
	var count: int = 1 + stat("balas")
	var spread: float = deg_to_rad(BULLET_SPREAD_DEG)
	var start: float = -spread * (count - 1) / 2.0
	for i in count:
		var d: Vector2 = aim_dir.rotated(start + spread * i)
		main_ref.spawn_player_bullet(global_position + d * 8.0, d, damage(), stat("ricochete"))


## Raio: atinge todos os inimigos numa linha reta. Quem tiver menos vida que o dano morre.
func fire_laser() -> void:
	var dmg: float = damage() * (1.0 + stat("raio"))
	var from: Vector2 = global_position
	var to: Vector2 = from + aim_dir * LASER_LENGTH
	var enemies: Array = get_tree().get_nodes_in_group("enemy")
	for e in enemies:
		var p: Vector2 = Geometry2D.get_closest_point_to_segment(e.global_position, from, to)
		if p.distance_to(e.global_position) <= e.radius + 3.0:
			e.hit(dmg)
	laser_flash = 0.15
	laser_to = to


func take_damage(amount: int) -> void:
	if invuln > 0.0 or not alive:
		return
	health = maxi(health - amount, 0)
	invuln = INVULN_TIME
	health_changed.emit(health, max_health)
	if health <= 0:
		alive = false
		died.emit()


func revive() -> void:
	health = max_health
	alive = true
	invuln = 1.5
	health_changed.emit(health, max_health)


func _on_area_entered(a) -> void:
	if a.is_in_group("enemy_bullet"):
		take_damage(CONTACT_DAMAGE)
		a.queue_free()
	elif a.is_in_group("pickup"):
		if a.kind == "moeda":
			GameState.add_coins(a.value)
		else:
			temp.append({"id": a.kind, "t": temp_duration})
		a.queue_free()


func _draw() -> void:
	if laser_flash > 0.0:
		var alpha: float = laser_flash / 0.15
		draw_line(Vector2.ZERO, to_local(laser_to), Color(0.85, 0.5, 1.0, alpha), 4.0)
		draw_line(Vector2.ZERO, to_local(laser_to), Color(1, 1, 1, alpha), 1.0)
	if not alive:
		# Caído no chão
		draw_rect(Rect2(-10, -3, 20, 6), Color(0.2, 0.35, 0.9))
		draw_rect(Rect2(-16, -4, 7, 7), Color(0.96, 0.78, 0.6))
		return
	if invuln > 0.0 and int(invuln * 20.0) % 2 == 0:
		return
	# MegaChad provisório em pixel art (trocar pelo sprite final)
	var skin := Color(0.96, 0.78, 0.6)
	draw_rect(Rect2(-4, 7, 3, 3), Color(0.15, 0.15, 0.2))     # perna esq.
	draw_rect(Rect2(1, 7, 3, 3), Color(0.15, 0.15, 0.2))      # perna dir.
	draw_rect(Rect2(-6, -2, 12, 9), Color(0.2, 0.35, 0.9))    # camiseta / ombros largos
	draw_rect(Rect2(-5, -12, 10, 9), skin)                    # cabeça
	draw_rect(Rect2(-6, -6, 12, 4), skin)                     # queixo quadrado
	draw_rect(Rect2(-5, -13, 10, 3), Color(0.25, 0.15, 0.1))  # cabelo
	draw_rect(Rect2(-3, -9, 2, 1), Color.BLACK)               # olhos
	draw_rect(Rect2(1, -9, 2, 1), Color.BLACK)
	draw_rect(Rect2(-2, -4, 4, 1), Color(0.6, 0.35, 0.3))     # boca
	draw_line(Vector2(0, 2), Vector2(0, 2) + aim_dir * 10.0, Color(0.35, 0.35, 0.4), 3.0)  # arma
