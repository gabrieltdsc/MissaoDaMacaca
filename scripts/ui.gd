extends CanvasLayer
## HUD e telas: menu, loja, cartas (estilo ARAM), fim de jogo.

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
	var theme := Theme.new()
	theme.default_font_size = 8
	root.theme = theme
	add_child(root)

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
	box.add_child(_label("MISSÃO DA MACACA", 20, Color(1.0, 0.85, 0.2)))
	box.add_child(_label("Moedas: %d" % GameState.coins, 8, Color.WHITE))
	box.add_child(_button("Iniciar jogo novo", Callable(main_ref, "start_run")))
	box.add_child(_button("Fechar", _quit))
	box.add_child(_label("WASD: mover   Mouse: mirar (tiro automático)   Esc: pausar", 8, Color(0.75, 0.75, 0.8)))
	box.add_child(_label("Música: Tomasz Kucza (CC BY 4.0)", 6, Color(0.55, 0.55, 0.6)))
	menu_panel.visible = true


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
	box.add_child(_label("LOJA", 14, Color(1.0, 0.85, 0.2)))
	box.add_child(_label("Moedas: %d" % GameState.coins, 8, Color(1.0, 0.85, 0.2)))
	if in_run:
		box.add_child(_label("Partida: vale até o fim desta partida   Permanente: vale em todas", 6, Color(0.8, 0.8, 0.85)))
	else:
		box.add_child(_label("Buffs permanentes valem em todas as próximas partidas", 6, Color(0.8, 0.8, 0.85)))
	var grid := GridContainer.new()
	grid.columns = 3 if in_run else 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 2)
	for id in GameState.BUFFS.keys():
		var info: Dictionary = GameState.BUFFS[id]
		var lvl: int = int(GameState.shop_levels.get(id, 0))
		var l := _label("%s [perm. %d] - %s" % [info["nome"], lvl, info["desc"]], 6, info["cor"])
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
	box.add_child(_label("Escolha uma carta (%d/2)" % number, 12, Color(1.0, 0.85, 0.2)))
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
	box.add_child(_button("Voltar para a tela inicial", Callable(main_ref, "back_to_menu")))
	end_panel.visible = true


# ---------------------------------------------------------------- HUD

func _draw_hud() -> void:
	var p = main_ref.player
	if p == null or not is_instance_valid(p):
		return
	var font: Font = ThemeDB.fallback_font
	var vw: float = hud.size.x
	var vh: float = hud.size.y

	# Canto superior esquerdo: vida e barra de poder
	var hp_ratio: float = float(p.health) / float(p.max_health)
	hud.draw_rect(Rect2(6, 6, 104, 10), Color(0, 0, 0, 0.6))
	hud.draw_rect(Rect2(8, 8, 100.0 * hp_ratio, 6), Color(0.85, 0.15, 0.2))
	hud.draw_string(font, Vector2(114, 15), "%d/%d" % [p.health, p.max_health], HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	hud.draw_rect(Rect2(6, 19, 104, 8), Color(0, 0, 0, 0.6))
	hud.draw_rect(Rect2(8, 21, float(main_ref.power), 4), Color(0.3, 0.7, 1.0))
	hud.draw_string(font, Vector2(114, 27), "PODER", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.6, 0.8, 1.0))

	# Topo: fase, progresso e moedas
	hud.draw_string(font, Vector2(0, 14), "FASE %d - %s" % [main_ref.phase + 1, main_ref.phase_name()], HORIZONTAL_ALIGNMENT_CENTER, vw, 8)
	var needed: int = main_ref.kills_needed()
	if needed > 0:
		hud.draw_string(font, Vector2(0, 24), "Abates: %d/%d" % [main_ref.kills_in_phase, needed], HORIZONTAL_ALIGNMENT_CENTER, vw, 8, Color(0.8, 0.8, 0.8))
	hud.draw_string(font, Vector2(vw - 86, 14), "Moedas: %d" % GameState.coins, HORIZONTAL_ALIGNMENT_RIGHT, 80, 8, Color(1.0, 0.85, 0.2))

	# Vida da Macaca
	var b = main_ref.boss
	if b != null and is_instance_valid(b):
		var w: float = 200.0
		var bx: float = (vw - w) / 2.0
		hud.draw_string(font, Vector2(0, 34), "MACACA", HORIZONTAL_ALIGNMENT_CENTER, vw, 8, Color(0.4, 1.0, 0.5))
		hud.draw_rect(Rect2(bx - 2, 37, w + 4, 8), Color(0, 0, 0, 0.7))
		hud.draw_rect(Rect2(bx, 39, w * maxf(b.hp, 0.0) / b.max_hp, 4), Color(0.3, 0.9, 0.4))

	# Barra inferior centralizada: ícones dos buffs (estilo Megabonk)
	var ids: Array = []
	for id in GameState.BUFFS.keys():
		if p.stat(id) > 0:
			ids.append(id)
	var icon: float = 16.0
	var gap: float = 4.0
	var total: float = ids.size() * icon + maxf(ids.size() - 1, 0) * gap
	var x: float = (vw - total) / 2.0
	var y: float = vh - icon - 8.0
	for id in ids:
		var info: Dictionary = GameState.BUFFS[id]
		var col: Color = info["cor"]
		hud.draw_rect(Rect2(x - 1, y - 1, icon + 2, icon + 2), Color(0, 0, 0, 0.75))
		hud.draw_rect(Rect2(x, y, icon, icon), col.darkened(0.25))
		hud.draw_string(font, Vector2(x, y + 11), info["letra"], HORIZONTAL_ALIGNMENT_CENTER, icon, 8)
		hud.draw_string(font, Vector2(x + icon - 4, y + 5), str(p.stat(id)), HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color.WHITE)
		var t: float = p.temp_time_left(id)
		if t > 0.0:
			hud.draw_rect(Rect2(x, y + icon + 1, icon * minf(t / p.temp_duration, 1.0), 2), col)
		x += icon + gap

	# Mensagem central
	if banner_time > 0.0:
		hud.draw_string(font, Vector2(1, vh * 0.38 + 1), banner_text, HORIZONTAL_ALIGNMENT_CENTER, vw, 16, Color.BLACK)
		hud.draw_string(font, Vector2(0, vh * 0.38), banner_text, HORIZONTAL_ALIGNMENT_CENTER, vw, 16, Color(1.0, 0.9, 0.3))



# ---------------------------------------------------------------- auxiliares

func _make_card(id: String) -> Button:
	var info: Dictionary = GameState.BUFFS[id]
	var b := Button.new()
	b.custom_minimum_size = Vector2(110, 130)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.18)
	sb.border_color = info["cor"]
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	b.add_theme_stylebox_override("normal", sb)
	var sb_hover: StyleBoxFlat = sb.duplicate()
	sb_hover.bg_color = Color(0.2, 0.2, 0.32)
	sb_hover.set_border_width_all(3)
	b.add_theme_stylebox_override("hover", sb_hover)
	b.add_theme_stylebox_override("pressed", sb_hover)
	b.pressed.connect(_on_card.bind(id))

	var l := Label.new()
	l.text = "%s\n\n%s" % [info["nome"], info["desc"]]
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", info["cor"])
	l.add_theme_font_size_override("font_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.offset_left = 6
	l.offset_right = -6
	b.add_child(l)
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
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	center.add_child(box)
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
