extends Area2D
## MegaChad: anda com WASD e atira sozinho na direção do mouse.

signal died
signal health_changed(value: int, max_value: int)

const Gfx := preload("res://scripts/gfx.gd")

const BASE_SPEED := 90.0
const BASE_FIRE_INTERVAL := 0.4
const BASE_DAMAGE := 10.0
const BULLET_SPREAD_DEG := 10.0
const TEMP_BUFF_DURATION := 10.0
const CONTACT_DAMAGE := 10
const INVULN_TIME := 0.6
const LASER_INTERVAL := 2.0
const LASER_LENGTH := 900.0
const CHAIN_INTERVAL := 1.4      # Raio em Corrente: a cada quantos segundos dispara
const CHAIN_FIRST_RANGE := 170.0 # alcance até o primeiro inimigo
const CHAIN_JUMP_RANGE := 90.0   # alcance de cada pulo
const KNOCKBACK_FRICTION := 1100.0
const TASER_RANGE := 80.0
## Especiais (tecla E com a barra de PODER cheia). Na Macaca sempre tiram 10% da vida máxima.
const SPECIAL_BOSS_FRACTION := 0.10
const SPECIAL_BEAM_WIDTH := 16.0        # Pistola: tiro gigante em linha reta, mata tudo menos chefes
const SPECIAL_FIRE_RADIUS := 90.0       # Bola de Fogo: explosão grande no cursor (80% da vida)
const SPECIAL_FIRE_REACH := 200.0       # distância máxima do cursor
const SPECIAL_TASER_RADIUS := 130.0     # Taser: pulso que atordoa todo mundo em volta
const SPECIAL_TASER_STUN := 2.5
const SPECIAL_CHINELO_RADIUS := 110.0   # Havaiana: chinelada (90% da vida) que arremessa longe
const SPECIAL_CHINELO_PUSH := 650.0
const TASER_SLOW := 0.25

var temp_duration: float = TEMP_BUFF_DURATION
var max_health: int = 100
var health: int = 100
var perm: Dictionary = {}   # buffs permanentes (loja + cartas): id -> nível
var temp: Array = []        # buffs temporários: [{"id": String, "t": float}]
var arena: Rect2
var main_ref
var fire_timer: float = 0.0
var laser_timer: float = 0.0
var chain_timer: float = 0.5
var invuln: float = 0.0
var aim_dir: Vector2 = Vector2.RIGHT
var alive: bool = true
var laser_flash: float = 0.0
var laser_to: Vector2 = Vector2.ZERO
var knockback: Vector2 = Vector2.ZERO
var moving: bool = false
var anim: float = 0.0
var muzzle: float = 0.0
var last_chances_used: int = 0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 2 | 8 | 16  # inimigos, tiros inimigos, itens
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	add_child(shape)
	area_entered.connect(_on_area_entered)
	add_child(Gfx.make_light(Color(1.0, 0.92, 0.75), 95.0, 0.55))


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
	return BASE_DAMAGE * (1.0 + 0.3 * stat("dano")) * (1.0 + 0.15 * stat("bala_gigante"))


func temp_time_left(id: String) -> float:
	var best: float = 0.0
	for b in temp:
		if b["id"] == id:
			best = maxf(best, b["t"])
	return best


func _physics_process(delta: float) -> void:
	anim += delta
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
		moving = dir != Vector2.ZERO
		position += dir.normalized() * speed() * delta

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

		if stat("corrente") > 0:
			chain_timer -= delta
			if chain_timer <= 0.0:
				if fire_chain():
					chain_timer = CHAIN_INTERVAL
				else:
					chain_timer = 0.2   # ninguém por perto: tenta de novo logo

	# empurrão (soco e pisão da Macaca)
	position += knockback * delta
	knockback = knockback.move_toward(Vector2.ZERO, KNOCKBACK_FRICTION * delta)
	position = position.clamp(arena.position + Vector2(8, 8), arena.end - Vector2(8, 8))

	for i in range(temp.size() - 1, -1, -1):
		temp[i]["t"] -= delta
		if temp[i]["t"] <= 0.0:
			temp.remove_at(i)

	invuln = maxf(invuln - delta, 0.0)
	laser_flash = maxf(laser_flash - delta, 0.0)
	muzzle = maxf(muzzle - delta, 0.0)

	if alive and invuln <= 0.0:
		for a in get_overlapping_areas():
			if a.is_in_group("enemy"):
				take_damage(CONTACT_DAMAGE)
				if stat("espinhos") > 0:
					a.hit(30.0 * stat("espinhos"))
				break

	queue_redraw()


func shoot() -> void:
	var weapon: String = GameState.weapon
	if weapon == "taser":
		if not fire_taser():
			fire_timer = 0.05   # ninguém perto: fica pronto para dar o choque assim que alguém chegar
		return
	var count: int = 1 + stat("balas")
	var spread: float = deg_to_rad(BULLET_SPREAD_DEG if weapon != "havaiana" else 18.0)
	var start: float = -spread * (count - 1) / 2.0
	var taken: Array = []
	for i in count:
		var d: Vector2 = aim_dir.rotated(start + spread * i)
		var target = null
		if weapon == "havaiana":
			target = _havaiana_target(d, taken)
			if target != null:
				taken.append(target)
		main_ref.spawn_player_bullet(global_position + d * 10.0, d, _roll_damage(), stat("ricochete"),
			stat("fragmentos"), stat("bala_gigante"), weapon, target, stat("cadeia"))
	muzzle = 0.05


## Dano de um acerto, já com a chance de crítico.
func _roll_damage() -> float:
	var dmg: float = damage()
	if randf() < 0.15 * stat("critico"):
		dmg *= 2.0
	return dmg


## Havaiana: escolhe o inimigo mais alinhado com a mira (cone de 45°) que ainda não tem chinelo indo nele.
func _havaiana_target(dir: Vector2, taken: Array):
	var best = null
	var best_score: float = INF
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or taken.has(e):
			continue
		var to_e: Vector2 = e.global_position - global_position
		var dist: float = to_e.length()
		if dist > 320.0 or dist < 1.0:
			continue
		var ang: float = absf(dir.angle_to(to_e))
		if ang > deg_to_rad(45.0):
			continue
		var score: float = dist * (1.0 + ang * 2.0)
		if score < best_score:
			best_score = score
			best = e
	return best


## Taser: alcance curto. Dá choque em até 3 inimigos perto (+1 por Mais Balas) e deixa eles lentos por 0,25 s.
func fire_taser() -> bool:
	var near: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.dead and global_position.distance_to(e.global_position) <= TASER_RANGE + e.radius:
			near.append(e)
	if near.is_empty():
		return false
	near.sort_custom(func(a, b): return global_position.distance_to(a.global_position) < global_position.distance_to(b.global_position))
	var tip: Vector2 = global_position + aim_dir * 10.0
	for e in near.slice(0, 3 + stat("balas") + stat("cadeia")):
		main_ref.fx.lightning([tip, e.global_position])
		e.apply_slow(TASER_SLOW)
		e.hit(_roll_damage())
	muzzle = 0.08
	return true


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


## Raio em Corrente: acerta o inimigo mais perto e pula para os vizinhos (2 + nível alvos).
func fire_chain() -> bool:
	var targets: int = 2 + stat("corrente")
	var dmg: float = damage() * 1.5
	var hit_list: Array = []
	var points: Array = [global_position]
	var from: Vector2 = global_position
	var reach: float = CHAIN_FIRST_RANGE
	for n in targets:
		var best = null
		var best_d: float = reach
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.dead or hit_list.has(e):
				continue
			var d: float = from.distance_to(e.global_position)
			if d < best_d:
				best_d = d
				best = e
		if best == null:
			break
		hit_list.append(best)
		points.append(best.global_position)
		from = best.global_position
		reach = CHAIN_JUMP_RANGE
	if hit_list.is_empty():
		return false
	main_ref.fx.lightning(points)
	for e in hit_list:
		if is_instance_valid(e):
			e.hit(dmg)
	return true


## Especial da arma atual. Retorna false se não deu para usar.
func use_special() -> bool:
	if not alive:
		return false
	var enemies: Array = get_tree().get_nodes_in_group("enemy")
	match GameState.weapon:
		"fogo":
			var to_mouse: Vector2 = get_global_mouse_position() - global_position
			var center: Vector2 = global_position + to_mouse.limit_length(SPECIAL_FIRE_REACH)
			for e in enemies:
				if not e.dead and center.distance_to(e.global_position) <= SPECIAL_FIRE_RADIUS + e.radius:
					_special_hit(e, 0.8)
					e.apply_push((e.global_position - center).normalized() * 200.0)
			main_ref.fx.ring(center, SPECIAL_FIRE_RADIUS, Color(1.0, 0.5, 0.1), 0.45)
			main_ref.fx.ring(center, SPECIAL_FIRE_RADIUS * 0.6, Color(1.0, 0.85, 0.3), 0.3)
			for i in 6:
				main_ref.fx.burst(center + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(0, 50), Color(1.0, 0.55, 0.1), 14, 140.0)
			main_ref.fx.popup(center + Vector2(0, -20), "KABUM!", Color(1.0, 0.7, 0.2))
			main_ref.fx.flash_light(center, Color(1.0, 0.55, 0.15), 200.0, 0.6)
			main_ref.shake(9.0)
		"taser":
			for e in enemies:
				if not e.dead and global_position.distance_to(e.global_position) <= SPECIAL_TASER_RADIUS + e.radius:
					e.apply_stun(SPECIAL_TASER_STUN)
					if e.is_in_group("chefe"):
						_special_hit(e, 0.0)
					else:
						e.hit(damage() * 2.0)
					main_ref.fx.lightning([global_position, e.global_position])
			main_ref.fx.ring(global_position, SPECIAL_TASER_RADIUS, Color(0.4, 1.0, 1.0), 0.4)
			main_ref.fx.ring(global_position, SPECIAL_TASER_RADIUS * 0.7, Color(0.9, 1.0, 1.0), 0.3)
			main_ref.fx.popup(global_position + Vector2(0, -22), "BZZZT!", Color(0.5, 1.0, 1.0))
			main_ref.fx.flash_light(global_position, Color(0.4, 1.0, 1.0), 180.0, 0.5)
			main_ref.shake(5.0)
		"havaiana":
			for e in enemies:
				if not e.dead and global_position.distance_to(e.global_position) <= SPECIAL_CHINELO_RADIUS + e.radius:
					var away: Vector2 = (e.global_position - global_position).normalized()
					if away == Vector2.ZERO:
						away = Vector2.RIGHT.rotated(randf() * TAU)
					e.apply_push(away * SPECIAL_CHINELO_PUSH)
					_special_hit(e, 0.9)
			main_ref.fx.stamp(global_position + Vector2(0, -6))
			main_ref.fx.ring(global_position, SPECIAL_CHINELO_RADIUS, Color(1.0, 0.3, 0.3), 0.45)
			main_ref.fx.burst(global_position, Color(0.9, 0.15, 0.15), 24, 160.0)
			main_ref.fx.popup(global_position + Vector2(0, -40), "CHINELADA!", Color(1.0, 0.35, 0.3))
			main_ref.fx.flash_light(global_position, Color(1.0, 0.35, 0.3), 170.0, 0.5)
			main_ref.shake(10.0)
		_:
			var from: Vector2 = global_position
			var to: Vector2 = from + aim_dir * LASER_LENGTH
			for e in enemies:
				if e.dead:
					continue
				var p: Vector2 = Geometry2D.get_closest_point_to_segment(e.global_position, from, to)
				if p.distance_to(e.global_position) <= e.radius + SPECIAL_BEAM_WIDTH / 2.0:
					_special_hit(e, 1.0)
			main_ref.fx.beam(from, to, SPECIAL_BEAM_WIDTH, Color(1.0, 0.85, 0.3))
			main_ref.fx.flash_light(global_position + aim_dir * 60.0, Color(1.0, 0.85, 0.4), 160.0, 0.4)
			main_ref.shake(8.0)
	return true


## Dano dos especiais: uma fração da vida máxima. Na Macaca é sempre 10%.
func _special_hit(e, fraction: float) -> void:
	if e.is_in_group("chefe"):
		e.hit(e.max_hp * SPECIAL_BOSS_FRACTION)
	elif fraction >= 1.0:
		e.hit(e.hp + 1.0)
	elif fraction > 0.0:
		e.hit(e.max_hp * fraction)


## knock: empurrão (só os golpes da Macaca empurram).
func take_damage(amount: int, knock: Vector2 = Vector2.ZERO) -> void:
	if invuln > 0.0 or not alive:
		return
	health = maxi(health - amount, 0)
	invuln = INVULN_TIME
	knockback += knock
	health_changed.emit(health, max_health)
	if main_ref != null:
		main_ref.shake(3.0 if knock == Vector2.ZERO else 6.0)
		main_ref.fx.burst(global_position, Color(1.0, 0.3, 0.3), 8, 60.0)
	if health <= 0 and last_chances_used < stat("ultima_chance"):
		# Última Chance: escapa com 1 de vida
		last_chances_used += 1
		health = 1
		invuln = 1.5
		health_changed.emit(health, max_health)
		if main_ref != null:
			main_ref.fx.burst(global_position, Color.WHITE, 20, 90.0)
			main_ref.ui.show_banner("ÚLTIMA CHANCE!", 1.5)
	if health <= 0:
		alive = false
		died.emit()


func heal(amount: int) -> void:
	if not alive:
		return
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)


func add_max_health(amount: int) -> void:
	max_health += amount
	health += amount
	health_changed.emit(health, max_health)


func revive() -> void:
	health = max_health
	alive = true
	invuln = 1.5
	knockback = Vector2.ZERO
	health_changed.emit(health, max_health)


func _on_area_entered(a) -> void:
	if a.is_in_group("enemy_bullet"):
		take_damage(CONTACT_DAMAGE)
		a.queue_free()
	elif a.is_in_group("pickup"):
		if a.kind == "moeda":
			GameState.add_coins(a.value)
			main_ref.fx.spark(a.global_position, Color(1.0, 0.85, 0.3))
		else:
			temp.append({"id": a.kind, "t": temp_duration})
			main_ref.fx.burst(a.global_position, GameState.BUFFS[a.kind]["cor"], 10, 50.0)
		a.queue_free()


func _draw() -> void:
	if laser_flash > 0.0:
		var alpha: float = laser_flash / 0.15
		draw_line(Vector2.ZERO, to_local(laser_to), Color(0.85, 0.5, 1.0, alpha * 0.6), 6.0)
		draw_line(Vector2.ZERO, to_local(laser_to), Color(0.95, 0.7, 1.0, alpha), 3.0)
		draw_line(Vector2.ZERO, to_local(laser_to), Color(1, 1, 1, alpha), 1.0)
	Gfx.shadow(self, Vector2(0, 8), 13)
	if alive and GameState.weapon == "taser":
		draw_arc(Vector2.ZERO, TASER_RANGE, 0.0, TAU, 48, Color(0.5, 1.0, 1.0, 0.12), 1.0)
	if not alive:
		# Caído no chão (sprite deitado)
		draw_set_transform(Vector2(0, 3), PI / 2.0, Vector2.ONE)
		var t: Texture2D = Gfx.tex("heroi")
		if t != null:
			draw_texture_rect_region(t, Rect2(-8, -12, 16, 24), Rect2(0, 0, 16, 24))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if invuln > 0.0 and int(invuln * 20.0) % 2 == 0:
		return
	var frame: int = int(anim * 8.0) % 2 if moving else 0
	var bob: float = -1.0 if moving and frame == 1 else 0.0
	var gun_behind: bool = aim_dir.y < -0.3
	if gun_behind:
		_draw_gun()
	Gfx.sprite(self, "heroi", 2, frame, Vector2(0, -4 + bob), aim_dir.x < 0.0)
	if not gun_behind:
		_draw_gun()


func _draw_gun() -> void:
	var base := Vector2(0, 0)
	var tip: Vector2 = base + aim_dir * 11.0
	match GameState.weapon:
		"fogo":
			draw_line(base, tip, Color(0.1, 0.05, 0.05), 5.0)
			draw_line(base, tip, Color(0.75, 0.3, 0.1), 3.0)
			draw_rect(Rect2((tip - Vector2(1, 1)).round(), Vector2(2, 2)), Color(1.0, 0.7, 0.2))
		"taser":
			draw_line(base, tip, Color(0.1, 0.1, 0.05), 4.0)
			draw_line(base, tip, Color(1.0, 0.85, 0.2), 2.0)
			if int(anim * 15.0) % 2 == 0:
				draw_rect(Rect2((tip - Vector2(1, 1)).round(), Vector2(2, 2)), Color(0.6, 1.0, 1.0))
		"havaiana":
			# o próximo chinelo na mão
			var hand: Vector2 = (base + aim_dir * 7.0).round()
			draw_rect(Rect2(hand - Vector2(2, 3), Vector2(5, 7)), Color(0.1, 0.05, 0.08))
			draw_rect(Rect2(hand - Vector2(1, 2), Vector2(3, 5)), Color(0.85, 0.15, 0.18))
			draw_rect(Rect2(hand + Vector2(0, -1), Vector2(1, 1)), Color.WHITE)
			return
		_:
			draw_line(base, tip, Color(0.1, 0.1, 0.14), 4.0)
			draw_line(base, tip, Color(0.45, 0.47, 0.55), 2.0)
	if muzzle > 0.0:
		draw_rect(Rect2((tip - Vector2(2, 2)).round(), Vector2(4, 4)), Color(1.0, 0.95, 0.6))
