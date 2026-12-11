extends CanvasLayer
## HUD e telas: menu, loja, cartas (estilo ARAM), fim de jogo.
## Texto com a fonte pixelada Tiny5 sem suavização, sempre em tamanho 8, 16 ou 24 (múltiplos exatos).

const Gfx := preload("res://scripts/gfx.gd")
const VIGNETTE_SHADER := """
shader_type canvas_item;
void fragment() {
	float d = length(UV - vec2(0.5)) * 1.45;
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.55, 1.0, d) * 0.55);
}
"""

var main_ref
var root: Control
var hud: Control
var menu_panel: Control
var shop_panel: Control
var cards_panel: Control
var end_panel: Control
var banner_text: String = ""
var banner_time: float = 0.0
var pause_panel: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10

	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	add_child(root)

	# vinheta escura nas bordas da tela
	var vignette := ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = VIGNETTE_SHADER
	mat.shader = sh
	vignette.material = mat
	root.add_child(vignette)

	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	root.add_child(hud)

	menu_panel = _make_panel()
	shop_panel = _make_panel()
	cards_panel = _make_panel()
	end_panel = _make_panel()
	pause_panel = _make_panel()


func _process(delta: float) -> void:
	banner_time = maxf(banner_time - delta, 0.0)
	hud.queue_redraw()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		if pause_panel.visible:
			_resume()
		elif main_ref.can_pause():
			show_pause()


# ---------------------------------------------------------------- telas

func show_menu() -> void:
	_hide_all()
	hud.visible = false
	var box := _reset(menu_panel, false)
	box.add_child(_label("MISSÃO DA MACACA", 24, Color(1.0, 0.85, 0.2)))
	box.add_child(_label("Moedas: %d" % GameState.coins, 8, Color.WHITE))
	box.add_child(_button("Iniciar jogo novo", Callable(main_ref, "start_run")))
	box.add_child(_button("Armas (%s)" % GameState.WEAPONS[GameState.weapon]["nome"], show_weapons))
	box.add_child(_button("Loja", Callable(main_ref, "open_end_shop")))
	box.add_child(_button("Sobre", show_about))
	box.add_child(_button("Fechar", _quit))
	box.add_child(_label("WASD: mover   Mouse: mirar (tiro automático)   E: especial   Esc: pausar", 8, Color(0.75, 0.75, 0.8)))
	box.add_child(_label("Música: Tomasz Kucza (CC BY 4.0)   Fonte: Tiny5 (OFL)", 8, Color(0.55, 0.55, 0.6)))
	menu_panel.visible = true


## Tela "Sobre": integrantes do grupo.
func show_about() -> void:
	_hide_all()
	var box := _reset(menu_panel, false)
	box.add_child(_label("SOBRE", 16, Color(1.0, 0.85, 0.2)))
	box.add_child(_label("Missão da Macaca", 8, Color(1.0, 0.5, 0.78)))
	box.add_child(_label("Integrantes:", 8, Color(0.75, 0.75, 0.85)))
	for nome in ["Gabriel Ayres Tedesco", "Ryan Machado Witt", "Diego Rodrigeri", "Guilherme Sutille"]:
		box.add_child(_label(nome, 8, Color.WHITE))
	var info := _label("Trabalho final de Desenvolvimento de Jogos\nUniversidade Comunitária da Região de Chapecó - UNOChapecó", 8, Color(0.75, 0.75, 0.85))
	box.add_child(info)
	box.add_child(_button("Voltar", show_menu))
	menu_panel.visible = true


## Menu "Armas": escolher a arma do começo da partida.
func show_weapons() -> void:
	_hide_all()
	var box := _reset(menu_panel, true)
	box.add_child(_label("ARMAS", 16, Color(1.0, 0.85, 0.2)))
	box.add_child(_label("Todas têm o mesmo dano base. O que muda é a habilidade e o especial (tecla E).", 8, Color(0.8, 0.8, 0.85)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for id in GameState.WEAPONS.keys():
		row.add_child(_make_weapon_card(id))
	box.add_child(row)
	box.add_child(_button("Voltar", show_menu))
	menu_panel.visible = true


const SPECIALS := {
	"pistola": "Especial: tiro gigante em linha reta.",
	"fogo": "Especial: explosão enorme no cursor.",
	"taser": "Especial: pulso de choque que atordoa todos em volta.",
	"havaiana": "Especial: CHINELADA! Arremessa todos longe.",
}


func _make_weapon_card(id: String) -> Button:
	var info: Dictionary = GameState.WEAPONS[id]
	var selected: bool = GameState.weapon == id
	var b := Button.new()
	b.custom_minimum_size = Vector2(98, 150)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.12, 0.26) if selected else Color(0.08, 0.06, 0.14)
	sb.border_color = Color(1.0, 0.85, 0.3) if selected else Color(0.4, 0.33, 0.6)
	sb.set_border_width_all(2 if selected else 1)
	b.add_theme_stylebox_override("normal", sb)
	var sb_hover: StyleBoxFlat = sb.duplicate()
	sb_hover.bg_color = Color(0.2, 0.15, 0.32)
	sb_hover.border_color = Color(1.0, 0.85, 0.3)
	b.add_theme_stylebox_override("hover", sb_hover)
	b.add_theme_stylebox_override("pressed", sb_hover)
	b.pressed.connect(func() -> void:
		GameState.weapon = id
		GameState.save_game()
		show_weapons())

	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 5
	v.offset_right = -5
	v.offset_top = 6
	v.offset_bottom = -4
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(0, 26)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func() -> void:
		var cx: float = floorf(icon.size.x / 2.0)
		var t: Texture2D = Gfx.tex("armas")
		if t != null:
			icon.draw_set_transform(Vector2(cx - 12, 1), 0.0, Vector2(2, 2))
			icon.draw_texture_rect_region(t, Rect2(0, 0, 12, 12), Rect2(12 * info["icone"], 0, 12, 12))
			icon.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	v.add_child(icon)
	for item in [[info["nome"], Color(1.0, 0.85, 0.3) if selected else Color.WHITE],
			[info["desc"], Color(0.8, 0.8, 0.88)], [SPECIALS[id], Color(0.6, 0.85, 1.0)]]:
		var l := _label(item[0], 8, item[1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	if selected:
		v.add_child(_label("EQUIPADA", 8, Color(0.4, 1.0, 0.5)))
	return b


func show_pause() -> void:
	main_ref.set_paused(true)
	_hide_all()
	var box := _reset(pause_panel, true)
	box.add_child(_label("PAUSADO", 16, Color(1.0, 0.85, 0.2)))
	box.add_child(_button("Continuar", _resume))
	box.add_child(_button("Voltar para a tela inicial", Callable(main_ref, "back_to_menu")))
	pause_panel.visible = true


func _resume() -> void:
	pause_panel.visible = false
	main_ref.set_paused(false)


## in_run = true: loja entre as fases (buffs da partida + permanentes).
## in_run = false: loja depois da vitória/derrota (só permanentes).
func show_shop(in_run: bool) -> void:
	_hide_all()
	var box := _reset(shop_panel, true)
	box.add_child(_label("LOJA", 16, Color(1.0, 0.85, 0.2)))
	box.add_child(_label("Moedas: %d" % GameState.coins, 8, Color(1.0, 0.85, 0.2)))
	if in_run:
		box.add_child(_label("Partida: vale até o fim desta partida   Permanente: vale em todas", 8, Color(0.8, 0.8, 0.85)))
	else:
		box.add_child(_label("Buffs permanentes valem em todas as próximas partidas", 8, Color(0.8, 0.8, 0.85)))
	var grid := GridContainer.new()
	grid.columns = 3 if in_run else 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 2)
	for id in GameState.BUFFS.keys():
		var info: Dictionary = GameState.BUFFS[id]
		var lvl: int = int(GameState.shop_levels.get(id, 0))
		var l := _label("%s [perm. %d] - %s" % [info["nome"], lvl, info["desc"]], 8, info["cor"])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(l)
		if in_run:
			var rc: int = main_ref.run_cost(id)
			var rb := _button("Partida (%d)" % rc, _on_buy_run.bind(id, in_run))
			rb.custom_minimum_size = Vector2(64, 13)
			rb.disabled = GameState.coins < rc
			grid.add_child(rb)
		var pc: int = GameState.perm_cost(id)
		var pb := _button("Permanente (%d)" % pc, _on_buy_perm.bind(id, in_run))
		pb.custom_minimum_size = Vector2(76, 13)
		pb.disabled = GameState.coins < pc
		grid.add_child(pb)
	box.add_child(grid)
	box.add_child(_button("Próxima fase" if in_run else "Voltar", Callable(main_ref, "close_shop")))
	shop_panel.visible = true


func show_cards(options: Array, number: int) -> void:
	_hide_all()
	var box := _reset(cards_panel, true)
	box.add_child(_label("Escolha uma carta (%d/2)" % number, 16, Color(1.0, 0.85, 0.2)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for id in options:
		row.add_child(_make_card(id))
	box.add_child(row)
	cards_panel.visible = true


func show_hud() -> void:
	_hide_all()
	hud.visible = true


func hide_for_cutscene() -> void:
	_hide_all()
	hud.visible = false
	banner_time = 0.0


func show_banner(text: String, duration: float) -> void:
	banner_text = text
	banner_time = duration


func show_end(won: bool) -> void:
	_hide_all()
	var box := _reset(end_panel, true)
	if won:
		box.add_child(_label("VOCÊ DERROTOU A MACACA!", 16, Color(0.4, 1.0, 0.5)))
		box.add_child(_label("Missão cumprida. A Terra está a salvo... por enquanto.", 8, Color.WHITE))
	else:
		box.add_child(_label("FIM DE JOGO", 16, Color(1.0, 0.3, 0.3)))
		box.add_child(_label("A IA alienígena aprendeu mais um pouco com você.", 8, Color.WHITE))
	box.add_child(_label("Moedas: %d" % GameState.coins, 8, Color(1.0, 0.85, 0.2)))
	box.add_child(_button("Loja", Callable(main_ref, "open_end_shop")))
	box.add_child(_button("Sobre", show_about))
	box.add_child(_button("Voltar para a tela inicial", Callable(main_ref, "back_to_menu")))
	end_panel.visible = true


# ---------------------------------------------------------------- HUD

func _draw_hud() -> void:
	var p = main_ref.player
	if p == null or not is_instance_valid(p):
		return
	var font: Font = GameState.font
	var vw: float = hud.size.x
	var vh: float = hud.size.y

	# Canto superior esquerdo: vida e barra de poder
	var hp_ratio: float = clampf(float(p.health) / float(p.max_health), 0.0, 1.0)
	_bar(Rect2(6, 6, 104, 10), hp_ratio, Color(0.85, 0.15, 0.2), Color(1.0, 0.45, 0.45))
	Gfx.text(hud, font, Vector2(114, 14), "%d/%d" % [p.health, p.max_health], 8, Color.WHITE)
	_bar(Rect2(6, 19, 104, 8), float(main_ref.power) / 100.0, Color(0.25, 0.6, 1.0), Color(0.6, 0.85, 1.0))
	if main_ref.power >= 100.0:
		var blink: bool = int(Time.get_ticks_msec() / 250) % 2 == 0
		Gfx.text(hud, font, Vector2(114, 26), "[E] ESPECIAL!", 8, Color(1.0, 0.9, 0.3) if blink else Color(1.0, 1.0, 1.0))
	else:
		Gfx.text(hud, font, Vector2(114, 26), "PODER", 8, Color(0.6, 0.8, 1.0))
	Gfx.text(hud, font, Vector2(6, vh - 10), "Arma: %s" % GameState.WEAPONS[GameState.weapon]["nome"], 8, Color(0.8, 0.8, 0.9))

	# Topo: fase, progresso e moedas
	Gfx.text(hud, font, Vector2(0, 13), "FASE %d - %s" % [main_ref.phase + 1, main_ref.phase_name()], 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, vw)
	var needed: int = main_ref.kills_needed()
	if needed > 0:
		var abates: String = "Abates: %d/%d" % [mini(main_ref.kills_in_phase, needed), needed]
		Gfx.text(hud, font, Vector2(0, 23), abates, 8, Color(0.8, 0.8, 0.85), HORIZONTAL_ALIGNMENT_CENTER, vw)
	Gfx.sprite(hud, "moeda", 4, int(Time.get_ticks_msec() / 120) % 4, Vector2(vw - 70, 10))
	Gfx.text(hud, font, Vector2(vw - 86, 13), "%d" % GameState.coins, 8, Color(1.0, 0.85, 0.2), HORIZONTAL_ALIGNMENT_RIGHT, 80)

	# Vida da Macaca
	var b = main_ref.boss
	if b != null and is_instance_valid(b):
		var w: float = 220.0
		var bx: float = floorf((vw - w) / 2.0)
		var nome: String = "MACACA - FURIOSA!" if b.raged else "MACACA"
		Gfx.text(hud, font, Vector2(0, 35), nome, 8, Color(1.0, 0.5, 0.78), HORIZONTAL_ALIGNMENT_CENTER, vw)
		_bar(Rect2(bx, 38, w, 8), maxf(b.hp, 0.0) / b.max_hp, Color(0.9, 0.3, 0.6), Color(1.0, 0.7, 0.85))

	# Barra inferior centralizada: ícones dos buffs e cartas (estilo Megabonk)
	var ids: Array = []
	for id in GameState.all_ids():
		if p.stat(id) > 0:
			ids.append(id)
	var icon: float = 16.0
	var gap: float = 4.0
	var total: float = ids.size() * icon + maxf(ids.size() - 1, 0) * gap
	var x: float = floorf((vw - total) / 2.0)
	var y: float = vh - icon - 8.0
	for id in ids:
		var info: Dictionary = GameState.info(id)
		var col: Color = info["cor"]
		hud.draw_rect(Rect2(x - 1, y - 1, icon + 2, icon + 2), Color(0.03, 0.02, 0.06, 0.9))
		hud.draw_rect(Rect2(x, y, icon, icon), col.darkened(0.35))
		hud.draw_rect(Rect2(x, y, icon, 2), col.lightened(0.2))
		hud.draw_rect(Rect2(x, y + icon - 2, icon, 2), col.darkened(0.6))
		Gfx.text(hud, font, Vector2(x, y + 11), info["letra"], 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, icon)
		Gfx.text(hud, font, Vector2(x + icon - 4, y - 2), str(p.stat(id)), 8, Color(1.0, 0.95, 0.6))
		var t: float = p.temp_time_left(id)
		if t > 0.0:
			hud.draw_rect(Rect2(x, y + icon + 1, roundf(icon * minf(t / p.temp_duration, 1.0)), 2), col)
		x += icon + gap

	# Mensagem central
	if banner_time > 0.0:
		Gfx.text(hud, font, Vector2(0, roundf(vh * 0.38)), banner_text, 16, Color(1.0, 0.9, 0.3), HORIZONTAL_ALIGNMENT_CENTER, vw)


## Barra em pixel art com moldura, brilho em cima e sombra embaixo.
func _bar(r: Rect2, ratio: float, col: Color, light: Color) -> void:
	hud.draw_rect(r, Color(0.03, 0.02, 0.06, 0.85))
	var inner := r.grow(-2)
	hud.draw_rect(inner, col.darkened(0.7))
	var fill := Rect2(inner.position, Vector2(roundf(inner.size.x * clampf(ratio, 0.0, 1.0)), inner.size.y))
	if fill.size.x > 0:
		hud.draw_rect(fill, col)
		hud.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 1)), light)
		hud.draw_rect(Rect2(fill.position.x, fill.end.y - 1, fill.size.x, 1), col.darkened(0.35))


# ---------------------------------------------------------------- auxiliares

func _make_card(id: String) -> Button:
	var info: Dictionary = GameState.info(id)
	var col: Color = info["cor"]
	var b := Button.new()
	b.custom_minimum_size = Vector2(112, 132)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.14)
	sb.border_color = col.darkened(0.2)
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_offset = Vector2(2, 2)
	sb.shadow_size = 1
	b.add_theme_stylebox_override("normal", sb)
	var sb_hover: StyleBoxFlat = sb.duplicate()
	sb_hover.bg_color = Color(0.16, 0.12, 0.26)
	sb_hover.border_color = col.lightened(0.3)
	b.add_theme_stylebox_override("hover", sb_hover)
	b.add_theme_stylebox_override("pressed", sb_hover)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_on_card.bind(id))

	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 8
	v.offset_bottom = -6
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)

	# ícone grande com a letra
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(0, 28)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func() -> void:
		var cx: float = floorf(icon.size.x / 2.0)
		icon.draw_rect(Rect2(cx - 14, 0, 28, 28), Color(0.02, 0.01, 0.04))
		icon.draw_rect(Rect2(cx - 13, 1, 26, 26), col.darkened(0.35))
		icon.draw_rect(Rect2(cx - 13, 1, 26, 3), col.lightened(0.25))
		icon.draw_rect(Rect2(cx - 13, 24, 26, 3), col.darkened(0.6))
		Gfx.text(icon, GameState.font, Vector2(cx - 13, 20), info["letra"], 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 26))
	v.add_child(icon)

	var tipo := _label("CARTA" if GameState.CARDS.has(id) else "BUFF", 8, Color(0.6, 0.6, 0.7))
	tipo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tipo)
	var nome := _label(info["nome"], 8, col)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nome)
	var desc := _label(info["desc"], 8, Color(0.9, 0.9, 0.95))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(desc)
	return b


func _on_card(id: String) -> void:
	cards_panel.visible = false
	main_ref.on_card_picked(id)


func _on_buy_run(id: String, in_run: bool) -> void:
	main_ref.buy_run(id)
	show_shop(in_run)


func _on_buy_perm(id: String, in_run: bool) -> void:
	main_ref.buy_perm(id)
	show_shop(in_run)


func _quit() -> void:
	get_tree().quit()


func _make_panel() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.visible = false
	root.add_child(c)
	return c


func _hide_all() -> void:
	menu_panel.visible = false
	shop_panel.visible = false
	cards_panel.visible = false
	end_panel.visible = false
	pause_panel.visible = false


func _reset(panel: Control, dim: bool) -> VBoxContainer:
	for c in panel.get_children():
		c.queue_free()
	if dim:
		var bg := ColorRect.new()
		bg.color = Color(0, 0, 0, 0.65)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		panel.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	# moldura escura em pixel art atrás do texto (deixa tudo legível em qualquer fundo)
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.03, 0.1, 0.92)
	sb.border_color = Color(0.55, 0.45, 0.8)
	sb.set_border_width_all(1)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_offset = Vector2(2, 2)
	sb.shadow_size = 1
	sb.set_content_margin_all(10)
	frame.add_theme_stylebox_override("panel", sb)
	center.add_child(frame)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	frame.add_child(box)
	return box


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, 16)
	b.pressed.connect(callback)
	return b


## Tema pixelado: fonte Tiny5, botões retos com borda de 1 pixel e sombra no texto.
func _make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = GameState.font
	theme.default_font_size = 8
	var states := {
		"normal": [Color(0.12, 0.09, 0.2), Color(0.55, 0.45, 0.8)],
		"hover": [Color(0.22, 0.16, 0.36), Color(1.0, 0.85, 0.3)],
		"pressed": [Color(0.3, 0.22, 0.48), Color(1.0, 0.85, 0.3)],
		"disabled": [Color(0.08, 0.07, 0.1), Color(0.25, 0.23, 0.3)],
	}
	for st in states:
		var sb := StyleBoxFlat.new()
		sb.bg_color = states[st][0]
		sb.border_color = states[st][1]
		sb.set_border_width_all(1)
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		sb.shadow_color = Color(0, 0, 0, 0.5)
		sb.shadow_offset = Vector2(1, 1)
		sb.shadow_size = 1
		theme.set_stylebox(st, "Button", sb)
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", Color(0.95, 0.95, 1.0))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.9, 0.4))
	theme.set_color("font_pressed_color", "Button", Color(1.0, 0.9, 0.4))
	theme.set_color("font_disabled_color", "Button", Color(0.45, 0.43, 0.5))
	return theme
