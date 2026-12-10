extends Node2D
## Controla a partida: fases, inimigos, cartas, loja, música, câmera e fundo de cada fase.

const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const BossScript := preload("res://scripts/boss.gd")
const BulletScript := preload("res://scripts/bullet.gd")
const EnemyBulletScript := preload("res://scripts/enemy_bullet.gd")
const PickupScript := preload("res://scripts/pickup.gd")
const UIScript := preload("res://scripts/ui.gd")

## Área onde o MegaChad pode andar (limitada ao redor do centro).
const ARENA := Rect2(-320, -200, 640, 400)

const PHASES := [
	{"nome": "Terra", "cor": Color(0.22, 0.42, 0.22), "estilo": "terra"},
	{"nome": "Galáxia distante", "cor": Color(0.06, 0.04, 0.14), "estilo": "alien"},
	{"nome": "Perto de um sol", "cor": Color(0.22, 0.07, 0.03), "estilo": "alien"},
	{"nome": "Perto de um buraco negro", "cor": Color(0.03, 0.02, 0.05), "estilo": "alien"},
]
const BACKGROUNDS := [
	"res://assets/backgrounds/terra.png",
	"res://assets/backgrounds/espaco_azul.png",
	"res://assets/backgrounds/espaco_roxo.png",
	"res://assets/backgrounds/espaco_estrelas.png",
]
const MUSIC_MENU := "res://assets/music/menu.ogg"
const MUSIC_PHASES := [
	"res://assets/music/fase1_terra.ogg",
	"res://assets/music/fase2_galaxia.ogg",
	"res://assets/music/fase3_sol.ogg",
	"res://assets/music/fase4_macaca.ogg",
]

## Abates para passar de fase (0 = a fase não termina por abates).
const KILLS_TO_ADVANCE := [0, 30, 45, 0]
const ENEMY_HP := [20.0, 30.0, 55.0, 80.0]
const ENEMY_SPEED := [38.0, 45.0, 55.0, 60.0]
const SPAWN_INTERVAL := [1.2, 0.85, 0.7, 1.1]
const BOSS_HP := 2500.0
const BOSS_COIN_DROPS := 40      # a Macaca solta 40 moedas...
const BOSS_COIN_VALUE := 10      # ...de 10 cada = 400 moedas
const RUN_BUFF_BASE_COST := 10   # buff da loja que vale só nesta partida
const PLAYER_BULLET_SPEED := 260.0
const ENEMY_BULLET_SPEED := 90.0

enum State { MENU, PLAYING, TRANSITION, CARDS, SHOP, GAME_OVER, VICTORY }

var state: State = State.MENU
var phase: int = 0
var kills_in_phase: int = 0
var spawn_timer: float = 0.0
var phase_time: float = 0.0
var power: float = 0.0   # barra de poder (função ainda a definir no GDD)
var card_picks_left: int = 0
var pending_phase: int = 0
var run_bought: Dictionary = {}
var player = null
var boss = null
var ui = null
var camera: Camera2D
var world: Node2D
var music: AudioStreamPlayer
var bg_textures: Array = []


func _ready() -> void:
	randomize()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for path in BACKGROUNDS:
		bg_textures.append(load(path))

	world = Node2D.new()
	add_child(world)

	camera = Camera2D.new()
	camera.limit_left = int(ARENA.position.x) - 60
	camera.limit_top = int(ARENA.position.y) - 60
	camera.limit_right = int(ARENA.end.x) + 60
	camera.limit_bottom = int(ARENA.end.y) + 60
	add_child(camera)
	camera.make_current()

	music = AudioStreamPlayer.new()
	music.volume_db = -6.0
	music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music)

	ui = UIScript.new()
	ui.main_ref = self
	add_child(ui)
	back_to_menu()


func play_music(path: String) -> void:
	var stream = load(path)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	if music.stream == stream and music.playing:
		return
	music.stream = stream
	music.play()


# ---------------------------------------------------------------- partida

func start_run() -> void:
	get_tree().paused = false
	_clear_world(true)
	player = PlayerScript.new()
	player.arena = ARENA
	player.main_ref = self
	player.perm = GameState.shop_levels.duplicate()
	world.add_child(player)
	player.died.connect(_on_player_died)
	power = 0.0
	run_bought = {}
	camera.global_position = Vector2.ZERO
	ui.show_hud()
	start_phase(0)


func start_phase(p: int) -> void:
	phase = p
	kills_in_phase = 0
	phase_time = 0.0
	spawn_timer = 1.5
	boss = null
	_clear_world(false)
	player.position = Vector2.ZERO
	player.invuln = 1.0
	queue_redraw()
	play_music(MUSIC_PHASES[p])
	ui.show_hud()
	ui.show_banner("FASE %d - %s" % [p + 1, phase_name()], 2.5)
	if p == 3:
		_spawn_boss()
	if p >= 2:
		# Fases 3 e 4 começam com a escolha de 2 cartas (estilo ARAM)
		card_picks_left = 2
		_next_card_pick()
	else:
		state = State.PLAYING


func _next_card_pick() -> void:
	if card_picks_left <= 0:
		get_tree().paused = false
		state = State.PLAYING
		ui.show_hud()
		return
	state = State.CARDS
	get_tree().paused = true
	var ids: Array = GameState.BUFFS.keys()
	ids.shuffle()
	ui.show_cards(ids.slice(0, 3), 3 - card_picks_left)


func on_card_picked(id: String) -> void:
	player.perm[id] = int(player.perm.get(id, 0)) + 1
	card_picks_left -= 1
	_next_card_pick()


func back_to_menu() -> void:
	get_tree().paused = false
	_clear_world(true)
	state = State.MENU
	phase = 0
	camera.global_position = Vector2.ZERO
	queue_redraw()
	play_music(MUSIC_MENU)
	ui.show_menu()


func can_pause() -> bool:
	return state == State.PLAYING


func set_paused(value: bool) -> void:
	if state == State.PLAYING:
		get_tree().paused = value


func phase_name() -> String:
	return PHASES[phase]["nome"]


func kills_needed() -> int:
	return KILLS_TO_ADVANCE[phase]


# ---------------------------------------------------------------- loja

func _open_shop(next_phase: int) -> void:
	pending_phase = next_phase
	state = State.SHOP
	get_tree().paused = true
	ui.show_shop(true)


## Loja fora da partida (depois da vitória ou do fim de jogo): só buffs permanentes.
func open_end_shop() -> void:
	ui.show_shop(false)


func close_shop() -> void:
	if state == State.SHOP:
		get_tree().paused = false
		start_phase(pending_phase)
	else:
		ui.show_end(state == State.VICTORY)


func run_cost(id: String) -> int:
	return RUN_BUFF_BASE_COST * (int(run_bought.get(id, 0)) + 1)


func buy_run(id: String) -> void:
	if player == null or not GameState.spend(run_cost(id)):
		return
	run_bought[id] = int(run_bought.get(id, 0)) + 1
	player.perm[id] = int(player.perm.get(id, 0)) + 1


func buy_perm(id: String) -> void:
	if GameState.buy_perm(id) and player != null and is_instance_valid(player):
		player.perm[id] = int(player.perm.get(id, 0)) + 1


# ---------------------------------------------------------------- laço

func _process(delta: float) -> void:
	if player != null and is_instance_valid(player):
		# Câmera estilo Enter the Gungeon: segue o jogador e puxa um pouco para a mira.
		var mouse: Vector2 = get_global_mouse_position()
		var target: Vector2 = player.global_position + (mouse - player.global_position) * 0.2
		camera.global_position = camera.global_position.lerp(target, minf(1.0, delta * 10.0))

	if state != State.PLAYING:
		return

	phase_time += delta
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		var interval: float = SPAWN_INTERVAL[phase]
		var group: int = 1
		if phase == 0:
			# Na Terra os bonecos vêm cada vez mais rápido até derrubar o MegaChad.
			interval = maxf(0.12, 1.2 - phase_time * 0.025)
			group = 1 + int(phase_time / 12.0)
		spawn_timer = interval
		for i in group:
			_spawn_enemy()


# ---------------------------------------------------------------- spawns

func _spawn_enemy() -> void:
	var e = EnemyScript.new()
	var pos := Vector2.ZERO
	match randi() % 4:
		0:
			pos = Vector2(randf_range(ARENA.position.x, ARENA.end.x), ARENA.position.y)
		1:
			pos = Vector2(randf_range(ARENA.position.x, ARENA.end.x), ARENA.end.y)
		2:
			pos = Vector2(ARENA.position.x, randf_range(ARENA.position.y, ARENA.end.y))
		_:
			pos = Vector2(ARENA.end.x, randf_range(ARENA.position.y, ARENA.end.y))
	e.position = pos
	var hp: float = ENEMY_HP[phase]
	var spd: float = ENEMY_SPEED[phase]
	if phase == 0:
		spd = minf(38.0 + phase_time * 0.4, 75.0)
	e.setup(hp, spd, PHASES[phase]["estilo"], player)
	e.killed.connect(_on_enemy_killed)
	world.add_child(e)


func _spawn_boss() -> void:
	var b = BossScript.new()
	b.position = Vector2(0, ARENA.position.y + 50.0)
	b.setup(BOSS_HP, 22.0, "boss", player)
	b.main_ref = self
	b.killed.connect(_on_enemy_killed)
	world.add_child(b)
	boss = b


func spawn_player_bullet(pos: Vector2, dir: Vector2, dmg: float, bounces: int) -> void:
	var b = BulletScript.new()
	b.position = pos
	b.velocity = dir * PLAYER_BULLET_SPEED
	b.damage = dmg
	b.bounces = bounces
	b.arena = ARENA
	world.add_child(b)


func spawn_enemy_bullet(pos: Vector2, dir: Vector2) -> void:
	var b = EnemyBulletScript.new()
	b.position = pos
	b.velocity = dir * ENEMY_BULLET_SPEED
	b.arena = ARENA
	world.add_child(b)


func _spawn_pickup(pos: Vector2, kind: String, value: int = -1, magnet: bool = false) -> void:
	var p = PickupScript.new()
	p.position = pos
	p.kind = kind
	p.value = value if value > 0 else phase + 1
	p.magnet_all = magnet
	p.player = player
	world.add_child(p)


# ---------------------------------------------------------------- eventos

func _on_enemy_killed(e) -> void:
	if state != State.PLAYING:
		return
	kills_in_phase += 1
	power = minf(power + 2.0, 100.0)
	var pos: Vector2 = e.global_position
	if e == boss:
		boss = null
		state = State.VICTORY
		call_deferred("_win", pos)
		return
	if randf() < 0.5:
		call_deferred("_spawn_pickup", pos, "moeda")
	elif randf() < 0.12:
		var ids: Array = GameState.BUFFS.keys()
		call_deferred("_spawn_pickup", pos, ids[randi() % ids.size()])
	var needed: int = KILLS_TO_ADVANCE[phase]
	if needed > 0 and kills_in_phase >= needed:
		state = State.TRANSITION
		call_deferred("_advance_phase")


func _advance_phase() -> void:
	_clear_enemies()
	ui.show_banner("Fase concluída!", 1.5)
	await get_tree().create_timer(1.5).timeout
	if state == State.TRANSITION:
		_open_shop(phase + 1)


func _on_player_died() -> void:
	if phase == 0:
		# Na Terra não tem como vencer: o MegaChad desmaia e é abduzido.
		state = State.TRANSITION
		call_deferred("_abduct")
	else:
		state = State.GAME_OVER
		GameState.save_game()
		ui.show_end(false)


func _abduct() -> void:
	_clear_enemies()
	ui.show_banner("Você desmaiou... e foi abduzido!", 3.0)
	await get_tree().create_timer(3.0).timeout
	if state != State.TRANSITION:
		return
	player.revive()
	_open_shop(1)


## A Macaca cai e solta uma chuva de moedas que voa até o MegaChad.
func _win(pos: Vector2) -> void:
	_clear_enemies()
	ui.show_banner("A MACACA CAIU!", 3.0)
	for i in BOSS_COIN_DROPS:
		var offset := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(4.0, 40.0)
		_spawn_pickup(pos + offset, "moeda", BOSS_COIN_VALUE, true)
	await get_tree().create_timer(3.5).timeout
	if state != State.VICTORY:
		return
	GameState.save_game()
	ui.show_end(true)


func _clear_enemies() -> void:
	for n in get_tree().get_nodes_in_group("enemy"):
		n.queue_free()
	for n in get_tree().get_nodes_in_group("enemy_bullet"):
		n.queue_free()


func _clear_world(include_player: bool) -> void:
	for c in world.get_children():
		if include_player or c != player:
			c.queue_free()
	if include_player:
		player = null
	boss = null


# ---------------------------------------------------------------- fundo

func _draw() -> void:
	var col: Color = PHASES[phase]["cor"]
	draw_rect(ARENA.grow(300.0), col.darkened(0.5))
	var tex: Texture2D = bg_textures[phase]

	if phase == 0:
		# Terra vista de cima (chão montado com o MetroCity)
		if tex != null:
			draw_texture(tex, -tex.get_size() / 2.0)
		else:
			draw_rect(ARENA, col)
	else:
		# Espaço: fundo sem emenda repetido
		if tex != null:
			draw_texture_rect(tex, ARENA.grow(300.0), true)
		else:
			draw_rect(ARENA, col)
		if phase == 2:
			var sun := Vector2(ARENA.end.x - 30.0, ARENA.position.y + 30.0)
			draw_circle(sun, 110.0, Color(1.0, 0.45, 0.1, 0.3))
			draw_circle(sun, 80.0, Color(1.0, 0.6, 0.15))
			draw_circle(sun, 55.0, Color(1.0, 0.85, 0.35))
		elif phase == 3:
			var hole := Vector2(ARENA.position.x + 60.0, ARENA.end.y - 50.0)
			draw_circle(hole, 95.0, Color(0.45, 0.1, 0.6, 0.35))
			draw_circle(hole, 70.0, Color(0.6, 0.25, 0.85))
			draw_circle(hole, 58.0, Color.BLACK)

	draw_rect(ARENA, Color(1, 1, 1, 0.35), false, 2.0)
