extends "res://scripts/enemy.gd"
## A Macaca: gorila fortão de vestido rosa, com antenas e terceiro olho alienígenas. Chefão da fase 4.
##
## Ataques (escolhe um diferente do anterior a cada vez):
## - Anel: rajadas de tiros em círculo.
## - Espiral: metralha tiros girando por uns segundos.
## - Soco Brutal: mira, avisa com uma seta vermelha e avança. Se acertar, arremessa o jogador longe.
## - Pisão: pula e cai, soltando uma onda de choque que empurra quem estiver nela.
## Com menos da metade da vida entra em FÚRIA: ataca mais rápido, mais tiros e chama ajudantes.

const PUNCH_DAMAGE := 25
const PUNCH_KNOCKBACK := 520.0
const PUNCH_SPEED := 400.0
const SLAM_DAMAGE := 15
const SLAM_KNOCKBACK := 320.0
const SLAM_MAX_RADIUS := 170.0
const WAVE_SPEED := 260.0

var main_ref
var state: String = "andar"
var state_time: float = 0.0
var attack_cd: float = 2.5
var last_attack: String = ""
var punch_dir: Vector2 = Vector2.DOWN
var punch_hit: bool = false
var spiral_angle: float = 0.0
var shot_timer: float = 0.0
var rings_left: int = 0
var wave_r: float = -1.0
var wave_hit: bool = false
var hop: float = 0.0
var raged: bool = false


func _init() -> void:
	radius = 20.0


func _ready() -> void:
	super()
	add_to_group("chefe")
	add_child(Gfx.make_light(Color(1.0, 0.5, 0.8), 130.0, 0.6))


## A Macaca é pesada demais para ser empurrada ou ficar lenta.
func apply_push(_v: Vector2) -> void:
	pass


func apply_slow(_t: float) -> void:
	pass


## O choque do Taser só atordoa a Macaca por um instante.
func apply_stun(t: float) -> void:
	stun_t = maxf(stun_t, minf(t, 0.8))


func _physics_process(delta: float) -> void:
	anim += delta
	flash = maxf(flash - delta, 0.0)
	if not raged and hp < max_hp * 0.5:
		raged = true
		attack_cd = 0.5
		main_ref.on_boss_rage()

	var has_target: bool = target != null and is_instance_valid(target)
	if stun_t > 0.0:
		stun_t = maxf(stun_t - delta, 0.0)
		_update_wave(delta, has_target)
		queue_redraw()
		return
	match state:
		"andar":
			if has_target:
				var to_t: Vector2 = target.global_position - global_position
				if to_t.length() > 40.0:
					position += to_t.normalized() * speed * (1.5 if raged else 1.0) * delta
				facing_left = to_t.x < 0.0
			attack_cd -= delta
			if attack_cd <= 0.0:
				_choose_attack()
		"anel":
			shot_timer -= delta
			if shot_timer <= 0.0:
				_fire_ring(18 if raged else 14)
				rings_left -= 1
				shot_timer = 0.45
				if rings_left <= 0:
					_end_attack()
		"espiral":
			state_time -= delta
			shot_timer -= delta
			while shot_timer <= 0.0:
				shot_timer += 0.06 if raged else 0.085
				var arms: int = 3 if raged else 2
				for i in arms:
					var d := Vector2.RIGHT.rotated(spiral_angle + TAU * i / arms)
					main_ref.spawn_enemy_bullet(global_position + d * radius, d)
				spiral_angle += 0.32
			if state_time <= 0.0:
				_end_attack()
		"preparar_soco":
			state_time -= delta
			# segue o jogador com a mira até pouco antes de socar
			if has_target and state_time > 0.2:
				punch_dir = (target.global_position - global_position).normalized()
			facing_left = punch_dir.x < 0.0
			if state_time <= 0.0:
				state = "soco"
				state_time = 0.45
				punch_hit = false
		"soco":
			state_time -= delta
			position += punch_dir * PUNCH_SPEED * delta
			position = position.clamp(main_ref.ARENA.position + Vector2(20, 20), main_ref.ARENA.end - Vector2(20, 20))
			if has_target and not punch_hit and target.alive \
					and global_position.distance_to(target.global_position) < radius + 12.0:
				punch_hit = true
				target.take_damage(PUNCH_DAMAGE, punch_dir * PUNCH_KNOCKBACK)
				main_ref.shake(8.0)
				main_ref.fx.burst(target.global_position, Color(1.0, 0.9, 0.5), 16, 110.0)
			if state_time <= 0.0:
				_end_attack()
		"preparar_pisao":
			state_time -= delta
			var t: float = 1.0 - state_time / 0.9
			hop = sin(clampf(t, 0.0, 1.0) * PI) * 22.0
			if state_time <= 0.0:
				hop = 0.0
				wave_r = radius
				wave_hit = false
				main_ref.shake(7.0)
				main_ref.fx.burst(global_position + Vector2(0, 14), Color(0.8, 0.7, 0.9), 20, 90.0)
				main_ref.fx.flash_light(global_position, Color(1.0, 0.5, 0.8), 180.0, 0.4)
				state = "pisao"
				state_time = 0.5
		"pisao":
			state_time -= delta
			if state_time <= 0.0:
				_end_attack()

	_update_wave(delta, has_target)
	queue_redraw()


func _update_wave(delta: float, has_target: bool) -> void:
	if wave_r < 0.0:
		return
	wave_r += WAVE_SPEED * delta
	if has_target and not wave_hit and target.alive:
		var d: float = global_position.distance_to(target.global_position)
		if absf(d - wave_r) < 8.0:
			wave_hit = true
			var away: Vector2 = (target.global_position - global_position).normalized()
			target.take_damage(SLAM_DAMAGE, away * SLAM_KNOCKBACK)
	if wave_r > SLAM_MAX_RADIUS:
		wave_r = -1.0


func _choose_attack() -> void:
	var options: Array = ["anel", "espiral", "soco", "pisao"]
	options.erase(last_attack)
	var pick: String = options[randi() % options.size()]
	last_attack = pick
	if raged and randf() < 0.35:
		main_ref.spawn_minions(global_position, 4)
	match pick:
		"anel":
			state = "anel"
			rings_left = 3 if raged else 2
			shot_timer = 0.0
		"espiral":
			state = "espiral"
			state_time = 2.4
			shot_timer = 0.0
			spiral_angle = randf() * TAU
		"soco":
			state = "preparar_soco"
			state_time = 0.6 if raged else 0.85
		"pisao":
			state = "preparar_pisao"
			state_time = 0.9


func _end_attack() -> void:
	state = "andar"
	attack_cd = randf_range(1.0, 1.8) * (0.55 if raged else 1.0)


func _fire_ring(n: int) -> void:
	var offset: float = randf() * TAU
	for i in n:
		var d: Vector2 = Vector2.RIGHT.rotated(offset + TAU * i / n)
		main_ref.spawn_enemy_bullet(global_position + d * radius, d)


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(anim * 18.0)
	# avisos dos ataques (desenhados embaixo do gorila)
	if state == "preparar_soco":
		var tip: Vector2 = punch_dir * 150.0
		draw_line(Vector2.ZERO, tip, Color(1.0, 0.15, 0.15, 0.25 + 0.3 * pulse), 9.0)
		draw_line(Vector2.ZERO, tip, Color(1.0, 0.5, 0.5, 0.4 + 0.4 * pulse), 1.0)
		var side: Vector2 = punch_dir.orthogonal() * 8.0
		draw_colored_polygon(PackedVector2Array([tip + punch_dir * 10.0, tip + side, tip - side]),
			Color(1.0, 0.2, 0.2, 0.5 + 0.4 * pulse))
	elif state == "preparar_pisao":
		var t: float = 1.0 - state_time / 0.9
		draw_circle(Vector2(0, 12), SLAM_MAX_RADIUS * t, Color(1.0, 0.2, 0.3, 0.07))
		draw_arc(Vector2(0, 12), SLAM_MAX_RADIUS, 0.0, TAU, 64, Color(1.0, 0.3, 0.3, 0.3 + 0.3 * pulse), 1.0)
	if wave_r >= 0.0:
		var a: float = 1.0 - wave_r / SLAM_MAX_RADIUS
		draw_arc(Vector2(0, 12), wave_r, 0.0, TAU, 64, Color(1.0, 0.5, 0.8, a), 5.0)
		draw_arc(Vector2(0, 12), wave_r, 0.0, TAU, 64, Color(1.0, 1.0, 1.0, a), 1.0)

	Gfx.shadow(self, Vector2(0, 16), int(38.0 - hop * 0.6), 0.4)
	var pos := Vector2(0, -6 - hop)
	if state == "preparar_soco" or state == "preparar_pisao":
		pos.x += 1.0 if int(anim * 30.0) % 2 == 0 else -1.0
	if state == "soco":
		# rastro do avanço
		Gfx.sprite(self, "macaca", 2, 0, pos - punch_dir * 16.0, facing_left, true, Color(1.0, 0.4, 0.75, 0.25))
		Gfx.sprite(self, "macaca", 2, 0, pos - punch_dir * 8.0, facing_left, true, Color(1.0, 0.4, 0.75, 0.45))
	var tint := Color.WHITE
	if raged:
		tint = Color(1.0, 0.75 + 0.25 * pulse, 0.75 + 0.25 * pulse)
	Gfx.sprite(self, "macaca", 2, int(anim * 4.0) % 2, pos, facing_left, flash > 0.0, tint)
	if stun_t > 0.0:
		_draw_stun_stars(Vector2(0, pos.y - 26))
	if state == "preparar_soco" or state == "preparar_pisao":
		var font: Font = GameState.font
		Gfx.text(self, font, Vector2(-20, pos.y - 26), "!", 16, Color(1.0, 0.3, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 40)
