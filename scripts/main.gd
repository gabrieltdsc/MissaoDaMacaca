extends Node2D
## Controla a partida: fases, inimigos, cartas, loja, cutscenes, música, câmera e fundo de cada fase.

const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const BossScript := preload("res://scripts/boss.gd")
const BulletScript := preload("res://scripts/bullet.gd")
const EnemyBulletScript := preload("res://scripts/enemy_bullet.gd")
const PickupScript := preload("res://scripts/pickup.gd")
const UIScript := preload("res://scripts/ui.gd")
const FxScript := preload("res://scripts/fx.gd")
const CutsceneScript := preload("res://scripts/cutscene.gd")
const GameOverScript := preload("res://scripts/gameover.gd")
const AmbientScript := preload("res://scripts/ambient.gd")
const Gfx := preload("res://scripts/gfx.gd")
const POST_SHADER := preload("res://shaders/hd2d.gdshader")

## Visual HD-2D de cada fase: luz ambiente (CanvasModulate) e tom do pós-processamento.
const PHASE_LOOK := [
	{"ambiente": Color(0.9, 0.87, 0.82), "tom": Vector3(1.04, 1.0, 0.94), "bloom": Vector2(0.9, 0.25)},
	{"ambiente": Color(0.6, 0.62, 0.8), "tom": Vector3(0.95, 1.0, 1.08), "bloom": Vector2(0.55, 0.6)},
	{"ambiente": Color(0.85, 0.62, 0.52), "tom": Vector3(1.08, 0.98, 0.9), "bloom": Vector2(0.62, 0.5)},
	{"ambiente": Color(0.5, 0.45, 0.65), "tom": Vector3(1.0, 0.94, 1.1), "bloom": Vector2(0.55, 0.6)},
]
const SUN_POS := Vector2(200, -105)   # relativo à câmera (o sol fica "longe", no canto)
const HOLE_POS := Vector2(-200, 100)
const CLOUD_SHADER := """
shader_type canvas_item;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 scale = vec2(3.0, 2.0);
uniform float strength = 0.2;
void fragment() {
	float n = texture(noise, UV * scale + TIME * vec2(0.012, 0.005)).r;
	COLOR = vec4(0.02, 0.03, 0.1, smoothstep(0.55, 0.8, n) * strength);
}
"""

## Área onde o MegaChad pode andar (limitada ao redor do centro).
const ARENA := Rect2(-320, -200, 640, 400)

const PHASES := [
	{"nome": "Terra", "cor": Color(0.22, 0.42, 0.22), "estilo": "chinelo"},
	{"nome": "Galáxia distante", "cor": Color(0.06, 0.04, 0.14), "estilo": "capivara"},
	{"nome": "Perto de um sol", "cor": Color(0.22, 0.07, 0.03), "estilo": "abacaxi"},
	{"nome": "Perto de um buraco negro", "cor": Color(0.03, 0.02, 0.05), "estilo": "bule"},
]
const BACKGROUNDS := [
	"res://assets/backgrounds/terra.png",
	"res://assets/backgrounds/espaco_azul.png",
	"res://assets/backgrounds/espaco_roxo.png",
	"res://assets/backgrounds/espaco_estrelas.png",
]
const MUSIC_MENU := "res://assets/music/menu.ogg"
const SOUND_DEATH := "res://assets/sounds/morte.mp3"   # toca quando o MegaChad morre (da fase 2 em diante)
const MUSIC_PHASES := [
	"res://assets/music/fase1_terra.ogg",
	"res://assets/music/fase2_galaxia.ogg",
	"res://assets/music/fase3_sol.ogg",
	"res://assets/music/fase4_macaca.ogg",
]

## Falas das cutscenes.
const CUTSCENE_ABDUCAO := [
	{"quem": "heroi", "texto": "Ugh... minha cabeça... Onde eu estou? Quem são vocês?!"},
	{"quem": "macaca", "texto": "Silêncio, terráqueo. Nós viemos de outra galáxia... e vamos invadir a Terra."},
	{"quem": "macaca", "texto": "Mas antes, a nossa inteligência artificial precisa aprender como um humano se comporta quando está sendo caçado."},
	{"quem": "macaca", "texto": "E você foi escolhido para ser o alvo do treinamento. Corra, humano. Os nossos caçadores já estão a caminho."},
]
## O comandante Tuk Tuk Sahur só aparece no final: quando a Macaca cai...
const CUTSCENE_VITORIA := [
	{"quem": "comandante", "texto": "Impressionante, de fato."},
	{"quem": "comandante", "texto": "Você é um humano único, que tem muita aura."},
	{"quem": "comandante", "texto": "Você está liberado para seguir na Terra. E nós vamos recuar."},
]
## ...ou quando o MegaChad perde (da fase 2 em diante), antes da invasão.
const CUTSCENE_DERROTA := [
	{"quem": "comandante_sozinho", "texto": "Fim da linha, terráqueo."},
	{"quem": "comandante_sozinho", "texto": "O seu treinamento foi o suficiente. A nossa inteligência artificial já sabe como os humanos fogem."},
	{"quem": "comandante_sozinho", "texto": "Tropas, vocês estão liberadas. Invadam a Terra!"},
]
## Antes da fase do Sol: a Macaca provoca o MegaChad.
const CUTSCENE_DESAFIO := [
	{"quem": "macaca", "texto": "Então você sobreviveu até aqui, terráqueo... Que fofo."},
	{"quem": "macaca", "texto": "Eu duvido que você tenha a capacidade de me derrotar. Vamos ver do que você é capaz."},
]

## Abates para passar de fase (0 = a fase não termina por abates).
const KILLS_TO_ADVANCE := [0, 45, 60, 0]
const ENEMY_HP := [20.0, 30.0, 55.0, 80.0]
const ENEMY_SPEED := [38.0, 45.0, 55.0, 60.0]
const SPAWN_INTERVAL := [1.2, 0.85, 0.7, 1.1]
const BOSS_HP := 6000.0
const BOSS_COIN_DROPS := 40      # a Macaca solta 40 moedas...
const BOSS_COIN_VALUE := 10      # ...de 10 cada = 400 moedas
const RUN_BUFF_BASE_COST := 10   # buff da loja que vale só nesta partida
const PLAYER_BULLET_SPEED := 260.0
const ENEMY_BULLET_SPEED := 90.0
const POWER_PER_KILL := 4.0          # 25 abates enchem a barra do especial
const EXPLOSION_RADIUS := 26.0       # Bola de Fogo
const EXPLOSION_PUSH_CHANCE := 0.4

enum State { MENU, PLAYING, TRANSITION, CARDS, SHOP, CUTSCENE, GAME_OVER, VICTORY }

var state: State = State.MENU
var phase: int = 0
var kills_in_phase: int = 0
var spawn_timer: float = 0.0
var phase_time: float = 0.0
var power: float = 0.0   # barra de PODER: cheia, a tecla E solta o especial da arma
var card_picks_left: int = 0
var pending_phase: int = 0
var run_bought: Dictionary = {}
var player = null
var boss = null
var ui = null
var fx = null
var cutscene = null
var gameover = null
var camera: Camera2D
var world: Node2D
var music: AudioStreamPlayer
var sfx: AudioStreamPlayer
var bg_textures: Array = []
var shake_amount: float = 0.0
var time: float = 0.0
var stars: Array = []
var ambient = null
var canvas_mod: CanvasModulate
var post_mat: ShaderMaterial
var clouds: ColorRect
var sun_light: PointLight2D
var hole_light: PointLight2D


func _ready() -> void:
	randomize()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for path in BACKGROUNDS:
		bg_textures.append(load(path))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90:
		stars.append({
			"p": Vector2(rng.randf_range(ARENA.position.x - 200, ARENA.end.x + 200),
				rng.randf_range(ARENA.position.y - 150, ARENA.end.y + 150)),
			"f": rng.randf_range(1.0, 4.0), "o": rng.randf() * TAU,
		})

	# sombras de nuvens passando pelo chão da Terra (dá sensação de profundidade)
	clouds = ColorRect.new()
	clouds.position = ARENA.position - Vector2(300, 300)
	clouds.size = ARENA.size + Vector2(600, 600)
	clouds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cmat := ShaderMaterial.new()
	var csh := Shader.new()
	csh.code = CLOUD_SHADER
	cmat.shader = csh
	var noise_tex := NoiseTexture2D.new()
	var fnl := FastNoiseLite.new()
	fnl.frequency = 0.012
	fnl.fractal_octaves = 3
	noise_tex.noise = fnl
	noise_tex.seamless = true
	noise_tex.width = 256
	noise_tex.height = 256
	cmat.set_shader_parameter("noise", noise_tex)
	cmat.set_shader_parameter("scale", clouds.size / 380.0)
	clouds.material = cmat
	add_child(clouds)

	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)

	# luzes do cenário (o sol e o brilho do buraco negro iluminam quem passa perto)
	sun_light = Gfx.make_light(Color(1.0, 0.65, 0.3), 420.0, 1.1)
	add_child(sun_light)
	hole_light = Gfx.make_light(Color(0.7, 0.35, 1.0), 300.0, 0.9)
	add_child(hole_light)
	canvas_mod = CanvasModulate.new()
	add_child(canvas_mod)

	ambient = AmbientScript.new()
	add_child(ambient)

	# pós-processamento HD-2D (desfoque de profundidade + bloom), abaixo do HUD
	var post_layer := CanvasLayer.new()
	post_layer.layer = 5
	add_child(post_layer)
	var post := ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = POST_SHADER
	post.material = post_mat
	post_layer.add_child(post)

	fx = FxScript.new()
	add_child(fx)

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

	sfx = AudioStreamPlayer.new()
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sfx)

	ui = UIScript.new()
	ui.main_ref = self
	add_child(ui)

	var cut_layer := CanvasLayer.new()
	cut_layer.layer = 15
	cut_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(cut_layer)
	cutscene = CutsceneScript.new()
	cut_layer.add_child(cutscene)
	gameover = GameOverScript.new()
	gameover.theme = ui._make_theme()   # mesmo visual pixelado dos outros menus
	cut_layer.add_child(gameover)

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


## Treme a câmera (dano, socos, pisões).
func shake(amount: float) -> void:
	shake_amount = maxf(shake_amount, amount)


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
	_apply_phase_look()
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
	var ids: Array = GameState.all_ids()
	ids.shuffle()
	ui.show_cards(ids.slice(0, 3), 3 - card_picks_left)


func on_card_picked(id: String) -> void:
	player.perm[id] = int(player.perm.get(id, 0)) + 1
	if id == "casca":
		player.add_max_health(25)
	card_picks_left -= 1
	_next_card_pick()


func back_to_menu() -> void:
	get_tree().paused = false
	_clear_world(true)
	state = State.MENU
	phase = 0
	camera.global_position = Vector2.ZERO
	queue_redraw()
	_apply_phase_look()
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
		if pending_phase == 2:
			# fim da fase 2: a Macaca aparece e lança o desafio
			_play_cutscene(CUTSCENE_DESAFIO, ["macaca_sozinha"], start_phase.bind(2))
		else:
			get_tree().paused = false
			start_phase(pending_phase)
	elif state == State.MENU:
		ui.show_menu()
	else:
		ui.show_end(state == State.VICTORY)


func _play_cutscene(lines: Array, cast: Array, done: Callable, beam: bool = false) -> void:
	state = State.CUTSCENE
	ui.hide_for_cutscene()
	_clear_enemies()
	cutscene.play(lines, cast, done, beam)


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

func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_E:
		if state == State.PLAYING and power >= 100.0 and player != null and is_instance_valid(player):
			if player.use_special():
				power = 0.0


func _process(delta: float) -> void:
	time += delta
	if player != null and is_instance_valid(player):
		# Câmera estilo Enter the Gungeon: segue o jogador e puxa um pouco para a mira.
		var mouse: Vector2 = get_global_mouse_position()
		var target: Vector2 = player.global_position + (mouse - player.global_position) * 0.2
		camera.global_position = camera.global_position.lerp(target, minf(1.0, delta * 10.0))

	# tremor de tela
	if shake_amount > 0.0:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)).round() * ceilf(shake_amount * 0.5)
		shake_amount = maxf(shake_amount - delta * 30.0, 0.0)
	else:
		camera.offset = Vector2.ZERO

	queue_redraw()   # parallax, estrelas piscando, sol pulsando
	var far: Vector2 = camera.get_screen_center_position() * 0.8
	sun_light.position = SUN_POS + far
	hole_light.position = HOLE_POS + far
	ambient.hole_pos = HOLE_POS + far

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

func _spawn_enemy(style: String = "", pos: Vector2 = Vector2.INF) -> void:
	var e = EnemyScript.new()
	if pos == Vector2.INF:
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
	e.setup(hp, spd, style if style != "" else PHASES[phase]["estilo"], player)
	e.killed.connect(_on_enemy_killed)
	world.add_child(e)
	fx.burst(pos, Color(0.7, 0.5, 1.0, 0.8), 6, 30.0)


## A Macaca chama ajudantes (na fúria).
func spawn_minions(center: Vector2, n: int, style: String = "bule") -> void:
	for i in n:
		var d := Vector2.RIGHT.rotated(TAU * i / n + randf() * 0.5)
		call_deferred("_spawn_enemy", style, center + d * 50.0)


func _spawn_boss() -> void:
	var b = BossScript.new()
	b.position = Vector2(0, ARENA.position.y + 60.0)
	b.setup(BOSS_HP, 22.0, "boss", player)
	b.main_ref = self
	b.killed.connect(_on_enemy_killed)
	world.add_child(b)
	boss = b


func on_boss_rage() -> void:
	ui.show_banner("A MACACA FICOU FURIOSA!", 2.0)
	shake(6.0)


func spawn_player_bullet(pos: Vector2, dir: Vector2, dmg: float, bounces: int, split: int = 0, big: int = 0,
		kind: String = "pistola", target = null, chain: int = 0) -> void:
	var b = BulletScript.new()
	b.kind = kind
	b.chain = chain
	b.homing_target = target
	b.position = pos
	var spd: float = PLAYER_BULLET_SPEED
	if kind == "fogo":
		spd = 200.0
	elif kind == "havaiana":
		spd = 175.0
	b.velocity = dir * spd
	b.damage = dmg
	b.bounces = bounces
	b.split = split
	b.big = big
	b.arena = ARENA
	b.main_ref = self
	world.add_child(b)


## Fragmentos: o tiro que acertou vira 1 + nível pedaços menores, abertos em leque.
func split_bullet(pos: Vector2, vel: Vector2, dmg: float, bounces: int, split: int, ignore) -> void:
	var n: int = 1 + split
	var spread: float = deg_to_rad(70.0)
	for i in n:
		var t: float = 0.5 if n == 1 else float(i) / (n - 1)
		var d: Vector2 = vel.normalized().rotated(lerpf(-spread / 2.0, spread / 2.0, t))
		var b = BulletScript.new()
		b.position = pos
		b.velocity = d * PLAYER_BULLET_SPEED * 0.9
		b.damage = dmg * 0.5
		b.bounces = bounces
		b.fragment = true
		b.ignore = ignore
		b.arena = ARENA
		b.main_ref = self
		world.add_child(b)


## Inimigo vivo mais perto de `pos` dentro do alcance, ignorando os da lista (usado pelo Tiro em Cadeia).
func nearest_enemy(pos: Vector2, reach: float, exclude: Array):
	var best = null
	var best_d: float = reach
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or exclude.has(e):
			continue
		var d: float = pos.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


## Explosão da Bola de Fogo: fere quem estiver perto e tem chance de empurrar.
func explode(pos: Vector2, dmg: float, direct_hit) -> void:
	fx.ring(pos, EXPLOSION_RADIUS, Color(1.0, 0.55, 0.15))
	fx.flash_light(pos, Color(1.0, 0.6, 0.2), 70.0, 0.25)
	fx.burst(pos, Color(1.0, 0.6, 0.15), 12, 90.0)
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = pos.distance_to(e.global_position)
		if d > EXPLOSION_RADIUS + e.radius:
			continue
		if e != direct_hit:
			e.hit(dmg * 0.6)
		if randf() < EXPLOSION_PUSH_CHANCE:
			var away: Vector2 = (e.global_position - pos).normalized()
			if away == Vector2.ZERO:
				away = Vector2.RIGHT.rotated(randf() * TAU)
			e.apply_push(away * 170.0)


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
	var pos: Vector2 = e.global_position
	fx.burst(pos, e.debris_color(), 14, 80.0)
	if state != State.PLAYING:
		return
	kills_in_phase += 1
	power = minf(power + POWER_PER_KILL, 100.0)
	if player != null and is_instance_valid(player) and player.stat("vampirismo") > 0:
		player.heal(player.stat("vampirismo"))
	if e == boss:
		boss = null
		state = State.VICTORY
		shake(10.0)
		for i in 4:
			fx.burst(pos + Vector2(randf_range(-20, 20), randf_range(-20, 20)), Color(1.0, 0.45, 0.7), 20, 140.0)
		call_deferred("_win", pos)
		return
	var coin_chance: float = 0.5
	if player != null and is_instance_valid(player):
		coin_chance = minf(0.5 + 0.25 * player.stat("ganancia"), 1.0)
	if randf() < coin_chance:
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
		# Da fase 2 em diante, perder = os alienígenas invadem a Terra
		state = State.GAME_OVER
		GameState.save_game()
		music.stop()
		var death = load(SOUND_DEATH)
		if death != null:
			sfx.stream = death
			sfx.play()
		call_deferred("_game_over")


func _game_over() -> void:
	_clear_enemies()
	ui.show_banner("Você caiu...", 1.5)
	await get_tree().create_timer(1.5).timeout
	if state != State.GAME_OVER:
		return
	_play_cutscene(CUTSCENE_DERROTA, ["comandante_sozinho"], _start_invasion)


func _start_invasion() -> void:
	state = State.GAME_OVER
	ui.hide_for_cutscene()
	gameover.play(back_to_menu)


func _abduct() -> void:
	_clear_enemies()
	ui.show_banner("Você desmaiou... e foi abduzido!", 3.0)
	await get_tree().create_timer(3.0).timeout
	if state != State.TRANSITION:
		return
	_play_cutscene(CUTSCENE_ABDUCAO, ["heroi", "macaca"], _after_abduction, true)


func _after_abduction() -> void:
	player.revive()
	start_phase(1)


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
	# o comandante aparece, dá os parabéns e libera o MegaChad
	_play_cutscene(CUTSCENE_VITORIA, ["heroi", "comandante"], _after_victory)


func _after_victory() -> void:
	state = State.VICTORY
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
	fx.clear()


# ---------------------------------------------------------------- fundo

func _apply_phase_look() -> void:
	var look: Dictionary = PHASE_LOOK[phase]
	canvas_mod.color = look["ambiente"]
	post_mat.set_shader_parameter("tint", look["tom"])
	post_mat.set_shader_parameter("bloom_threshold", look["bloom"].x)
	post_mat.set_shader_parameter("bloom_strength", look["bloom"].y)
	clouds.visible = phase == 0
	sun_light.visible = phase == 2
	hole_light.visible = phase == 3
	ambient.set_phase(phase)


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
		# Espaço em camadas (parallax): o fundo anda mais devagar que o jogo, as estrelas um pouco mais rápido
		var cam: Vector2 = camera.get_screen_center_position()
		if tex != null:
			var off: Vector2 = cam * 0.6
			draw_texture_rect(tex, Rect2(ARENA.grow(420.0).position + off, ARENA.grow(420.0).size), true)
		else:
			draw_rect(ARENA, col)
		for s in stars:
			var tw: float = 0.5 + 0.5 * sin(time * s["f"] + s["o"])
			var p: Vector2 = ((s["p"] as Vector2) + cam * 0.35).round()
			draw_rect(Rect2(p, Vector2(1, 1)), Color(1, 1, 1, 0.25 + 0.75 * tw))
			if tw > 0.92:
				draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), Color(1, 1, 1, 0.35))
				draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 3)), Color(1, 1, 1, 0.35))
		if phase == 2:
			var sun: Vector2 = SUN_POS + cam * 0.8
			var pulse: float = 4.0 * sin(time * 1.5)
			_pixel_disc(sun, 120.0 + pulse, Color(1.0, 0.45, 0.1, 0.18))
			_pixel_disc(sun, 100.0 + pulse, Color(1.0, 0.5, 0.12, 0.3))
			_pixel_disc(sun, 80.0, Color(1.0, 0.6, 0.15))
			_pixel_disc(sun, 62.0, Color(1.0, 0.78, 0.3))
			_pixel_disc(sun, 44.0, Color(1.0, 0.92, 0.55))
		elif phase == 3:
			var hole: Vector2 = HOLE_POS + cam * 0.8
			for i in 3:
				var a: float = time * 0.6 + i * TAU / 3.0
				draw_arc(hole, 82.0 + i * 6.0, a, a + 2.2, 32, Color(0.75, 0.4, 1.0, 0.35), 3.0)
			_pixel_disc(hole, 95.0, Color(0.45, 0.1, 0.6, 0.3))
			_pixel_disc(hole, 70.0, Color(0.6, 0.25, 0.85))
			_pixel_disc(hole, 62.0, Color(0.9, 0.6, 1.0))
			_pixel_disc(hole, 58.0, Color.BLACK)

	_draw_arena_border()


## Círculo "serrilhado" em pixels (combina mais com o estilo que um círculo liso).
func _pixel_disc(center: Vector2, r: float, color: Color) -> void:
	var c := center.round()
	var step: float = 2.0
	var y: float = -r
	while y < r:
		var half: float = floorf(sqrt(maxf(0.0, r * r - (y + step / 2.0) * (y + step / 2.0))) / step) * step
		if half > 0.0:
			draw_rect(Rect2(c.x - half, c.y + y, half * 2.0, step), color)
		y += step


func _draw_arena_border() -> void:
	var r := ARENA
	var dark := Color(0, 0, 0, 0.35)
	draw_rect(r.grow(2.0), dark, false, 2.0)
	# borda tracejada que "anda"
	var dash: float = 8.0
	var gap: float = 6.0
	var period: float = dash + gap
	var off: float = fmod(time * 12.0, period)
	var col := Color(1, 1, 1, 0.4)
	var x: float = r.position.x - off
	while x < r.end.x:
		var x0: float = maxf(x, r.position.x)
		var x1: float = minf(x + dash, r.end.x)
		if x1 > x0:
			draw_rect(Rect2(x0, r.position.y, x1 - x0, 1), col)
			draw_rect(Rect2(x0, r.end.y - 1, x1 - x0, 1), col)
		x += period
	var y: float = r.position.y - off
	while y < r.end.y:
		var y0: float = maxf(y, r.position.y)
		var y1: float = minf(y + dash, r.end.y)
		if y1 > y0:
			draw_rect(Rect2(r.position.x, y0, 1, y1 - y0), col)
			draw_rect(Rect2(r.end.x - 1, y0, 1, y1 - y0), col)
		y += period
	# cantos destacados
	var c := Color(1.0, 0.85, 0.3, 0.9)
	for corner in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var sx: float = 1.0 if corner.x == r.position.x else -1.0
		var sy: float = 1.0 if corner.y == r.position.y else -1.0
		draw_rect(Rect2(corner.x - (12.0 if sx < 0 else 0.0), corner.y - (2.0 if sy < 0 else 0.0), 12, 2), c)
		draw_rect(Rect2(corner.x - (2.0 if sx < 0 else 0.0), corner.y - (12.0 if sy < 0 else 0.0), 2, 12), c)
