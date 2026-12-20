class_name AoDHud extends CanvasLayer
## Interfaz en español del Duelo del Eclipse: franja superior, sinergias
## plegables, reserva, tienda de cinco ofertas, avisos, ficha de unidad y
## resultado de ronda. Los controles proponen comandos; nunca guardan saldos.

signal buy_requested(offer_id: int)
signal sell_requested(uid: int, confirmed: bool)
signal place_requested(uid: int, target: String, x: int, y: int, bench_index: int)
signal reroll_requested
signal lock_requested
signal xp_requested
signal seal_requested(uid: int, partner_uid: int)
signal ready_requested
signal training_scenario_requested(diagonal: bool)
signal training_repeat_requested
signal range_toggled(enabled: bool)
signal unit_selected(uid: int)
signal continue_requested
signal restart_requested
signal menu_requested
signal settings_requested

var root: Control
var top_bar: PanelContainer
var hp_bar_player: ProgressBar
var hp_bar_enemy: ProgressBar
var hp_label_player: Label
var hp_label_enemy: Label
var round_label: Label
var phase_label: Label
var timer_label: Label
var gold_label: Label
var level_label: Label
var xp_bar: ProgressBar
var xp_label: Label
var synergy_panel: PanelContainer
var synergy_list: VBoxContainer
var synergy_button: Button
var shop_panel: PanelContainer
var shop_cards: Array = []
var bench_panel: PanelContainer
var bench_slots: Array = []
var button_reroll: Button
var button_xp: Button
var button_lock: Button
var button_ready: Button
var hints_panel: PanelContainer
var hints_label: Label
var result_panel: PanelContainer
var result_title: Label
var result_stats: Label
var result_buttons: HBoxContainer
var training_panel: PanelContainer
var training_log: Label
var seed_edit: LineEdit
var range_check: CheckBox
var toast_label: Label
var combat_bar: PanelContainer
var combat_stats: Label
var unit_panel: PanelContainer
var unit_portrait: TextureRect
var unit_title: Label
var unit_info: Label
var unit_actions: HBoxContainer
var confirm_panel: PanelContainer
var confirm_label: Label
var _toast_tween: Tween
var _selected_uid := -1
var _pending_sell_uid := -1
var _match_ref: AoDMatch
var synergy_collapsed := false
var range_enabled := false
var _training_layout := false


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.name = "HudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = AoDTheme.build()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_top_bar()
	_build_synergy_panel()
	_build_shop()
	_build_bench()
	_build_hints()
	_build_combat_bar()
	_build_unit_panel()
	_build_result_panel()
	_build_training_panel()
	_build_toast()
	_build_confirm_panel()
	_apply_language()
	root.resized.connect(_fit_layout)
	_fit_layout.call_deferred()


func _fit_layout() -> void:
	var extra := root.size - Vector2(1920, 1080)
	shop_panel.position = Vector2(12, root.size.y - 175)
	shop_panel.size.x = root.size.x - 24
	bench_panel.position = Vector2(482 + extra.x * 0.5, root.size.y - 278)
	combat_bar.position = Vector2(500 + extra.x * 0.5, root.size.y - 132)
	training_panel.position.x = 1500 + extra.x
	unit_panel.position.x = 14 if _training_layout else 1500 + extra.x
	hints_panel.position.y = 630 + extra.y * 0.5
	result_panel.position = Vector2(700, 330) + extra * 0.5
	confirm_panel.position = Vector2(750, 380) + extra * 0.5
	toast_label.position = Vector2(560, 780) + extra * 0.5

func _apply_language() -> void:
	# Textos fijos en español.
	button_reroll.text = "Actualizar (2)"
	button_xp.text = "Comprar XP (4)"
	button_lock.text = "Bloquear"
	button_ready.text = "Listo"
	range_check.text = "Ver alcance"


# ---------------------------------------------------------------- construcción

func _build_top_bar() -> void:
	top_bar = PanelContainer.new()
	top_bar.name = "FranjaSuperior"
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 8
	top_bar.offset_right = -8
	top_bar.offset_top = 6
	top_bar.offset_bottom = 90
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	root.add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(hbox)

	# Vida del jugador.
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(405, 0)
	var left_panel := PanelContainer.new()
	left_panel.add_theme_stylebox_override("panel", AoDTheme.panel_style(Color("#171321ed"), AoDTheme.BRASS, 16))
	left_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hbox.add_child(left_panel)
	left_panel.add_child(left)
	var left_top := HBoxContainer.new()
	left.add_child(left_top)
	var profile := TextureRect.new()
	profile.texture = preload("res://assets/portraits/yura.webp")
	profile.custom_minimum_size = Vector2(66, 66)
	profile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	profile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left_top.add_child(profile)
	var name_p := Label.new()
	name_p.text = "TÚ"
	name_p.add_theme_color_override("font_color", AoDTheme.ALLY)
	name_p.add_theme_font_size_override("font_size", 18)
	left_top.add_child(name_p)
	hp_label_player = Label.new()
	hp_label_player.add_theme_font_size_override("font_size", 22)
	left_top.add_child(hp_label_player)
	hp_bar_player = ProgressBar.new()
	hp_bar_player.max_value = 100
	hp_bar_player.value = 100
	hp_bar_player.show_percentage = false
	hp_bar_player.custom_minimum_size = Vector2(340, 12)
	var ally_fill := StyleBoxFlat.new()
	ally_fill.bg_color = Color(0.25, 0.62, 0.95)
	ally_fill.set_corner_radius_all(3)
	hp_bar_player.add_theme_stylebox_override("fill", ally_fill)
	left.add_child(hp_bar_player)

	# Centro: ronda, fase y reloj.
	var center := VBoxContainer.new()
	center.custom_minimum_size = Vector2(330, 0)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	var gap_left := Control.new()
	gap_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(gap_left)
	var center_panel := PanelContainer.new()
	center_panel.add_theme_stylebox_override("panel", AoDTheme.panel_style(Color("#171321ed"), AoDTheme.BRASS, 16))
	center_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(center_panel)
	center_panel.add_child(center)
	var gap_right := Control.new()
	gap_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(gap_right)
	round_label = Label.new()
	round_label.text = "RONDA 1"
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_label.add_theme_font_size_override("font_size", 23)
	round_label.add_theme_color_override("font_color", AoDTheme.PORCELAIN)
	center.add_child(round_label)
	phase_label = Label.new()
	phase_label.text = "PREPARACIÓN"
	phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phase_label.add_theme_font_size_override("font_size", 20)
	phase_label.add_theme_color_override("font_color", AoDTheme.GOLD)
	center.add_child(phase_label)

	# Derecha: oro, nivel y vida del rival.
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(475, 0)
	var right_panel := PanelContainer.new()
	right_panel.add_theme_stylebox_override("panel", AoDTheme.panel_style(Color("#171321ed"), AoDTheme.BRASS, 16))
	right_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hbox.add_child(right_panel)
	right_panel.add_child(right)
	var right_top := HBoxContainer.new()
	right.add_child(right_top)
	var gold_icon := Label.new()
	gold_icon.text = "ORO"
	gold_icon.add_theme_color_override("font_color", AoDTheme.GOLD)
	gold_icon.add_theme_font_size_override("font_size", 15)
	right_top.add_child(gold_icon)
	gold_label = Label.new()
	gold_label.add_theme_font_size_override("font_size", 18)
	right_top.add_child(gold_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_top.add_child(spacer)
	level_label = Label.new()
	level_label.add_theme_font_size_override("font_size", 15)
	right_top.add_child(level_label)
	xp_label = Label.new()
	xp_label.add_theme_font_size_override("font_size", 13)
	xp_label.add_theme_color_override("font_color", AoDTheme.TEXT_DIM)
	right_top.add_child(xp_label)
	xp_bar = ProgressBar.new()
	xp_bar.max_value = 100
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size = Vector2(60, 6)
	right_top.add_child(xp_bar)
	var enemy_name := Label.new()
	enemy_name.text = "RIVAL"
	enemy_name.add_theme_color_override("font_color", AoDTheme.ENEMY)
	enemy_name.add_theme_font_size_override("font_size", 18)
	right_top.add_child(enemy_name)
	hp_label_enemy = Label.new()
	hp_label_enemy.add_theme_font_size_override("font_size", 22)
	right_top.add_child(hp_label_enemy)
	hp_bar_enemy = ProgressBar.new()
	hp_bar_enemy.max_value = 100
	hp_bar_enemy.value = 100
	hp_bar_enemy.show_percentage = false
	hp_bar_enemy.custom_minimum_size = Vector2(400, 12)
	var enemy_fill := ally_fill.duplicate() as StyleBoxFlat
	enemy_fill.bg_color = AoDTheme.ENEMY
	hp_bar_enemy.add_theme_stylebox_override("fill", enemy_fill)
	right.add_child(hp_bar_enemy)

	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 4)
	hbox.add_child(buttons)
	var menu_button := Button.new()
	menu_button.text = "Menú"
	menu_button.add_theme_font_size_override("font_size", 20)
	menu_button.custom_minimum_size = Vector2(94, 42)
	menu_button.pressed.connect(func(): menu_requested.emit())
	buttons.add_child(menu_button)
	var settings_button := Button.new()
	settings_button.text = "Ajustes"
	settings_button.add_theme_font_size_override("font_size", 20)
	settings_button.custom_minimum_size = Vector2(94, 42)
	settings_button.pressed.connect(func(): settings_requested.emit())
	buttons.add_child(settings_button)

	timer_label = Label.new()
	timer_label.text = "0:35"
	timer_label.add_theme_font_size_override("font_size", 30)
	timer_label.add_theme_color_override("font_color", AoDTheme.PORCELAIN)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(timer_label)


func _build_synergy_panel() -> void:
	synergy_panel = PanelContainer.new()
	synergy_panel.name = "Sinergias"
	synergy_panel.position = Vector2(14, 120)
	synergy_panel.custom_minimum_size = Vector2(252, 0)
	root.add_child(synergy_panel)
	var vbox := VBoxContainer.new()
	synergy_panel.add_child(vbox)
	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "SINERGIAS"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", AoDTheme.GOLD)
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	synergy_button = Button.new()
	synergy_button.text = "Plegar"
	synergy_button.add_theme_font_size_override("font_size", 17)
	synergy_button.pressed.connect(func():
		synergy_collapsed = not synergy_collapsed
		synergy_list.visible = not synergy_collapsed
		synergy_button.text = "Desplegar" if synergy_collapsed else "Plegar")
	header.add_child(synergy_button)
	synergy_list = VBoxContainer.new()
	synergy_list.add_theme_constant_override("separation", 2)
	vbox.add_child(synergy_list)


func _build_shop() -> void:
	shop_panel = PanelContainer.new()
	shop_panel.name = "Tienda"
	shop_panel.position = Vector2(12, 899)
	shop_panel.custom_minimum_size = Vector2(1896, 0)
	root.add_child(shop_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	shop_panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "TIENDA"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", AoDTheme.GOLD)
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	button_reroll = Button.new()
	button_reroll.pressed.connect(func(): reroll_requested.emit())
	header.add_child(button_reroll)
	button_xp = Button.new()
	button_xp.pressed.connect(func(): xp_requested.emit())
	header.add_child(button_xp)
	button_lock = Button.new()
	button_lock.pressed.connect(func(): lock_requested.emit())
	header.add_child(button_lock)
	for action in [button_reroll, button_xp, button_lock]:
		action.add_theme_font_size_override("font_size", 22)
		action.custom_minimum_size.y = 34
	button_ready = Button.new()
	button_ready.add_theme_stylebox_override("normal", AoDTheme.panel_style(Color("#79501c"), AoDTheme.GOLD, 18))
	button_ready.pressed.connect(func(): ready_requested.emit())
	button_ready.custom_minimum_size = Vector2(164, 104)
	button_ready.add_theme_font_size_override("font_size", 34)

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 10)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(cards)
	for i in AoDDefs.SHOP_SIZE:
		var card := Button.new()
		card.custom_minimum_size = Vector2(290, 104)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed.connect(_on_shop_card_pressed.bind(i))
		cards.add_child(card)
		shop_cards.append(card)
	cards.add_child(button_ready)


func _on_shop_card_pressed(index: int) -> void:
	if _match_ref == null:
		return
	var player: AoDPlayerState = _match_ref.players[0]
	if index >= player.shop.size():
		return
	var offer: AoDShopOffer = player.shop[index]
	if offer.sold:
		return
	buy_requested.emit(offer.offer_id)


func _build_bench() -> void:
	bench_panel = PanelContainer.new()
	bench_panel.name = "Reserva"
	bench_panel.position = Vector2(482, 777)
	bench_panel.custom_minimum_size = Vector2(956, 0)
	root.add_child(bench_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	bench_panel.add_child(vbox)
	var title := Label.new()
	title.text = "RESERVA · 8 ESPACIOS"
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", AoDTheme.TEXT_DIM)
	vbox.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)
	for i in AoDDefs.BENCH_SIZE:
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(106, 52)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.pressed.connect(_on_bench_pressed.bind(i))
		row.add_child(slot)
		bench_slots.append(slot)


func _on_bench_pressed(index: int) -> void:
	if _match_ref == null:
		return
	var player: AoDPlayerState = _match_ref.players[0]
	var unit = player.bench[index] if index < player.bench.size() else null
	if unit != null:
		unit_selected.emit(unit.uid)
	elif _selected_uid != -1:
		place_requested.emit(_selected_uid, "bench", -1, -1, index)


func _build_hints() -> void:
	hints_panel = PanelContainer.new()
	hints_panel.name = "Pistas"
	hints_panel.position = Vector2(14, 630)
	hints_panel.custom_minimum_size = Vector2(380, 0)
	hints_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hints_panel)
	hints_label = Label.new()
	hints_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hints_label.add_theme_font_size_override("font_size", 14)
	hints_label.add_theme_color_override("font_color", AoDTheme.PORCELAIN)
	hints_panel.add_child(hints_label)
	hints_panel.visible = false


func _build_combat_bar() -> void:
	combat_bar = PanelContainer.new()
	combat_bar.name = "BarraCombate"
	combat_bar.position = Vector2(500, 948)
	combat_bar.custom_minimum_size = Vector2(920, 0)
	root.add_child(combat_bar)
	combat_stats = Label.new()
	combat_stats.add_theme_font_size_override("font_size", 15)
	combat_stats.add_theme_color_override("font_color", AoDTheme.PORCELAIN)
	combat_bar.add_child(combat_stats)
	combat_bar.visible = false


func _build_unit_panel() -> void:
	unit_panel = PanelContainer.new()
	unit_panel.name = "FichaUnidad"
	unit_panel.position = Vector2(1518, 145)
	unit_panel.custom_minimum_size = Vector2(390, 0)
	root.add_child(unit_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	unit_panel.add_child(vbox)
	unit_title = Label.new()
	unit_title.add_theme_font_size_override("font_size", 19)
	unit_title.add_theme_color_override("font_color", AoDTheme.GOLD)
	var heading := HBoxContainer.new()
	vbox.add_child(heading)
	unit_portrait = TextureRect.new()
	unit_portrait.custom_minimum_size = Vector2(82, 82)
	unit_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	unit_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading.add_child(unit_portrait)
	heading.add_child(unit_title)
	unit_info = Label.new()
	unit_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unit_info.add_theme_font_size_override("font_size", 17)
	vbox.add_child(unit_info)
	unit_actions = HBoxContainer.new()
	unit_actions.add_theme_constant_override("separation", 8)
	vbox.add_child(unit_actions)
	unit_panel.visible = false


func _build_result_panel() -> void:
	result_panel = PanelContainer.new()
	result_panel.name = "Resultado"
	result_panel.position = Vector2(700, 330)
	result_panel.custom_minimum_size = Vector2(520, 0)
	root.add_child(result_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	result_panel.add_child(vbox)
	result_title = Label.new()
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 34)
	vbox.add_child(result_title)
	result_stats = Label.new()
	result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_stats.add_theme_font_size_override("font_size", 16)
	vbox.add_child(result_stats)
	result_buttons = HBoxContainer.new()
	result_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	result_buttons.add_theme_constant_override("separation", 12)
	vbox.add_child(result_buttons)
	result_panel.visible = false


func _build_training_panel() -> void:
	training_panel = PanelContainer.new()
	training_panel.name = "Entrenamiento"
	training_panel.position = Vector2(1500, 122)
	training_panel.custom_minimum_size = Vector2(410, 0)
	root.add_child(training_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	training_panel.add_child(vbox)

	var title := Label.new()
	title.text = "ENTRENAMIENTO"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", AoDTheme.GOLD)
	vbox.add_child(title)

	var seed_row := HBoxContainer.new()
	vbox.add_child(seed_row)
	seed_row.add_child(AoDTheme.chip("Semilla", AoDTheme.TEXT_DIM))
	seed_edit = LineEdit.new()
	seed_edit.text = "808"
	seed_edit.custom_minimum_size = Vector2(106, 0)
	seed_row.add_child(seed_edit)
	var apply_seed := Button.new()
	apply_seed.text = "Aplicar"
	apply_seed.pressed.connect(func():
		training_repeat_requested.emit())
	seed_row.add_child(apply_seed)

	var scenario := Button.new()
	scenario.text = "Dos hojas bajo la luna"
	scenario.pressed.connect(func(): training_scenario_requested.emit(false))
	vbox.add_child(scenario)
	var diagonal := Button.new()
	diagonal.text = "Iori en diagonal (sin vínculo)"
	diagonal.pressed.connect(func(): training_scenario_requested.emit(true))
	vbox.add_child(diagonal)
	var repeat := Button.new()
	repeat.text = "Repetir pelea"
	repeat.pressed.connect(func(): training_repeat_requested.emit())
	vbox.add_child(repeat)

	range_check = CheckBox.new()
	range_check.toggled.connect(func(on): range_toggled.emit(on))
	vbox.add_child(range_check)

	training_log = Label.new()
	training_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	training_log.add_theme_font_size_override("font_size", 15)
	training_log.add_theme_color_override("font_color", AoDTheme.TEXT_DIM)
	training_log.custom_minimum_size = Vector2(380, 120)
	vbox.add_child(training_log)
	training_panel.visible = false


func _build_toast() -> void:
	toast_label = Label.new()
	toast_label.position = Vector2(560, 780)
	toast_label.custom_minimum_size = Vector2(800, 0)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.add_theme_font_size_override("font_size", 18)
	toast_label.add_theme_color_override("font_color", AoDTheme.PORCELAIN)
	toast_label.modulate.a = 0.0
	root.add_child(toast_label)


func _build_confirm_panel() -> void:
	confirm_panel = PanelContainer.new()
	confirm_panel.name = "Confirmacion"
	confirm_panel.position = Vector2(750, 380)
	confirm_panel.custom_minimum_size = Vector2(420, 0)
	root.add_child(confirm_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	confirm_panel.add_child(vbox)
	confirm_label = Label.new()
	confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(confirm_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vbox.add_child(row)
	var cancel := Button.new()
	cancel.text = "Cancelar"
	cancel.pressed.connect(func():
		confirm_panel.visible = false
		_pending_sell_uid = -1)
	row.add_child(cancel)
	var ok := Button.new()
	ok.text = "Confirmar venta"
	ok.pressed.connect(func():
		confirm_panel.visible = false
		if _pending_sell_uid != -1:
			sell_requested.emit(_pending_sell_uid, true)
			_pending_sell_uid = -1)
	row.add_child(ok)
	confirm_panel.visible = false


# ---------------------------------------------------------------- estado

func show_menu() -> void:
	root.visible = false


func show_game(match: AoDMatch, training: bool) -> void:
	_match_ref = match
	root.visible = true
	result_panel.visible = false
	training_panel.visible = training
	_training_layout = training
	unit_panel.position.y = 122
	_fit_layout()
	hints_panel.visible = not training
	synergy_panel.visible = not training
	unit_panel.visible = false
	set_combat(false)
	update_all(match)


func set_combat(active: bool) -> void:
	shop_panel.visible = not active
	bench_panel.visible = not active
	combat_bar.visible = active
	hints_panel.visible = false


func update_all(match: AoDMatch) -> void:
	_match_ref = match
	update_top(match)
	update_synergies(match)
	update_shop(match)
	update_bench(match)


func update_top(match: AoDMatch) -> void:
	var p0: AoDPlayerState = match.players[0]
	var p1: AoDPlayerState = match.players[1]
	hp_bar_player.value = p0.hp
	hp_bar_enemy.value = p1.hp
	hp_label_player.text = "%d" % p0.hp
	hp_label_enemy.text = "%d" % p1.hp
	round_label.text = "RONDA %d" % match.round_number
	phase_label.text = _phase_name(match.phase)
	gold_label.text = "%d" % p0.gold
	level_label.text = "NV %d" % p0.level
	xp_label.text = "%d/%d" % [p0.xp, 2 * p0.level]
	xp_bar.value = 0 if p0.level >= 8 else float(p0.xp) / float(2 * p0.level) * 100.0
	button_xp.disabled = p0.level >= AoDDefs.MAX_LEVEL
	button_lock.text = "Desbloquear" if p0.shop_locked else "Bloquear"
	button_reroll.disabled = p0.gold < AoDDefs.REROLL_COST
	button_ready.disabled = match.phase != AoDDefs.Phase.PREP


func _phase_name(phase: int) -> String:
	match phase:
		AoDDefs.Phase.PREP: return "PREPARACIÓN"
		AoDDefs.Phase.LOCK: return "BLOQUEO"
		AoDDefs.Phase.COMBAT: return "COMBATE"
		AoDDefs.Phase.RESOLUTION: return "RESOLUCIÓN"
		_: return "FIN"


func update_synergies(match: AoDMatch) -> void:
	for child in synergy_list.get_children():
		synergy_list.remove_child(child)
		child.queue_free()
	var player: AoDPlayerState = match.players[0]
	var syn := AoDSynergy.compute(player.deployed_units())
	for fac in AoDHeroData.FACTIONS:
		var data: Dictionary = AoDHeroData.FACTIONS[fac]
		_add_synergy_row(data["nombre"], syn["factions"][fac], AoDHeroData.FACTION_THRESHOLDS, data["color"], data["bono"])
	for cls in AoDHeroData.CLASSES:
		var data: Dictionary = AoDHeroData.CLASS_SYNERGY[cls]
		var colors := {"guardian": Color("#a9b5ca"), "duelista": Color("#ef9ea6"), "tirador": Color("#b4d98e"), "mistico": Color("#c6a0f3")}
		_add_synergy_row(data["nombre"], syn["classes"][cls], AoDHeroData.CLASS_THRESHOLDS, colors[cls], data["desc"])


func _add_synergy_row(label_text: String, entry: Dictionary, thresholds: Array, tint: Color, description: String) -> void:
	var count := int(entry["count"])
	var tier := int(entry["tier"])
	var target := int(thresholds[mini(tier, thresholds.size() - 1)])
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", AoDTheme.panel_style(Color("#252036cc") if count > 0 else Color("#181522a8"), tint.darkened(0.4), 7))
	row.tooltip_text = description
	synergy_list.add_child(row)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 7)
	row.add_child(line)
	var marker := Label.new()
	marker.text = "◆"
	marker.add_theme_color_override("font_color", tint)
	marker.add_theme_font_size_override("font_size", 18)
	line.add_child(marker)
	var name_label := Label.new()
	name_label.text = label_text
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", AoDTheme.PORCELAIN if count > 0 else AoDTheme.TEXT_DIM)
	line.add_child(name_label)
	var value := Label.new()
	value.text = "%d/%d%s" % [count, target, " ★" if tier > 0 else ""]
	value.add_theme_font_size_override("font_size", 18)
	value.add_theme_color_override("font_color", AoDTheme.GOLD if tier > 0 else AoDTheme.TEXT_DIM)
	line.add_child(value)
	if tier > 0:
		var desc := Label.new()
		desc.text = description
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size.x = 250
		desc.add_theme_font_size_override("font_size", 17)
		desc.add_theme_color_override("font_color", AoDTheme.TEXT_DIM)
		synergy_list.add_child(desc)


func _tier_marks(tier: int) -> String:
	return "★".repeat(tier) if tier > 0 else ""


func update_shop(match: AoDMatch) -> void:
	var player: AoDPlayerState = match.players[0]
	for i in shop_cards.size():
		var card: Button = shop_cards[i]
		for child in card.get_children():
			card.remove_child(child)
			child.queue_free()
		if i >= player.shop.size():
			continue
		var offer: AoDShopOffer = player.shop[i]
		if offer.sold:
			card.disabled = true
			var sold := Label.new()
			sold.text = "VENDIDA"
			sold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sold.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			sold.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sold.add_theme_color_override("font_color", AoDTheme.TEXT_DIM)
			card.add_child(sold)
			sold.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			continue
		card.disabled = false
		_fill_card(card, offer.hero_id, player)


func _ignore_mouse(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			_ignore_mouse(child)


func _fill_card(card: Button, hero_id: String, player: AoDPlayerState) -> void:
	var data: Dictionary = AoDHeroData.hero(hero_id)
	var fac: Dictionary = AoDHeroData.FACTIONS[data["faccion"]]
	var cls: Dictionary = AoDHeroData.CLASSES[data["clase"]]
	var rarity: Color = [Color("#8f9abd"), Color("#83b7aa"), Color("#8aaaf6"), Color("#c3a1ef"), AoDTheme.GOLD][clampi(int(data["coste"]) - 1, 0, 4)]
	var frame := AoDTheme.panel_style(Color("#20283b"), rarity.darkened(0.30), 4)
	frame.border_width_bottom = 3
	card.add_theme_stylebox_override("normal", frame)
	var hover := frame.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#35415a")
	hover.border_color = rarity
	card.add_theme_stylebox_override("hover", hover)
	var row := HBoxContainer.new()
	card.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -8
	row.offset_top = 6
	row.offset_bottom = -6
	row.add_theme_constant_override("separation", 12)
	var portrait := TextureRect.new()
	portrait.texture = load("res://assets/portraits/%s.webp" % hero_id)
	portrait.custom_minimum_size = Vector2(104, 104)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(portrait)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_theme_constant_override("separation", 1)
	row.add_child(details)
	var name_label := AoDTheme.chip(str(data["nombre"]), AoDTheme.PORCELAIN)
	name_label.add_theme_font_size_override("font_size", 25)
	name_label.clip_text = true
	details.add_child(name_label)
	var class_label := AoDTheme.chip("%s · %s" % [cls["nombre"], fac["nombre"]], (fac["color"] as Color).lightened(0.36))
	class_label.add_theme_font_size_override("font_size", 18)
	class_label.clip_text = true
	details.add_child(class_label)
	var copies := 0
	for u in player.all_units():
		if u.hero_id == hero_id and u.star == 1:
			copies += 1
	var status := AoDTheme.chip("Fusión lista" if copies == 2 else ("%d copia" % copies if copies == 1 else ""), Color("#8ce8b7") if copies == 2 else AoDTheme.TEXT_DIM)
	status.add_theme_font_size_override("font_size", 17)
	details.add_child(status)
	var cost := AoDTheme.chip("%d" % int(data["coste"]), AoDTheme.GOLD)
	cost.add_theme_font_size_override("font_size", 25)
	cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(cost)
	_ignore_mouse(row)


func update_bench(match: AoDMatch) -> void:
	var player: AoDPlayerState = match.players[0]
	for i in bench_slots.size():
		var slot: Button = bench_slots[i]
		for child in slot.get_children():
			slot.remove_child(child)
			child.queue_free()
		var unit = player.bench[i] if i < player.bench.size() else null
		if unit == null:
			slot.text = "%02d" % (i + 1)
			slot.disabled = _selected_uid == -1
			continue
		slot.disabled = false
		slot.text = ""
		var box := HBoxContainer.new()
		slot.add_child(box)
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 4
		box.offset_right = -4
		var portrait := TextureRect.new()
		portrait.texture = load("res://assets/portraits/%s.webp" % unit.hero_id)
		portrait.custom_minimum_size = Vector2(48, 48)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		box.add_child(portrait)
		var info := VBoxContainer.new()
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(info)
		var stars := Label.new()
		stars.text = "%d★" % unit.star
		stars.add_theme_font_size_override("font_size", 14)
		stars.add_theme_color_override("font_color", AoDTheme.GOLD)
		info.add_child(stars)
		var unit_name := AoDTheme.chip(str(AoDHeroData.hero(unit.hero_id)["nombre"]), AoDTheme.PORCELAIN)
		unit_name.add_theme_font_size_override("font_size", 15)
		info.add_child(unit_name)
		_ignore_mouse(box)


func set_timer(seconds: float) -> void:
	var total := maxi(0, int(ceilf(seconds)))
	timer_label.text = "%d:%02d" % [total / 60, total % 60]
	timer_label.add_theme_color_override("font_color", AoDTheme.PORCELAIN if total > 10 else AoDTheme.CRIMSON)


func set_combat_stats(text: String) -> void:
	combat_stats.text = text


func show_hints(lines: Array) -> void:
	hints_label.text = "\n".join(lines)
	hints_panel.visible = not lines.is_empty() and not training_panel.visible


func hide_hint(index: int) -> void:
	pass


func toast(text: String) -> void:
	toast_label.text = text
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.4)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)


func show_unit_panel(unit: AoDUnit, match: AoDMatch) -> void:
	if _selected_uid != unit.uid:
		set_selected(unit.uid)
	var data: Dictionary = AoDHeroData.hero(unit.hero_id)
	var cls: Dictionary = AoDHeroData.CLASSES[data["clase"]]
	var fac: Dictionary = AoDHeroData.FACTIONS[data["faccion"]]
	unit_portrait.texture = load("res://assets/portraits/%s.webp" % unit.hero_id)
	unit_title.text = "%s %d★" % [data["nombre"], unit.star]
	var location := "Tablero (%d,%d)" % [unit.board_pos.x, unit.board_pos.y] if unit.is_deployed() else "Reserva"
	unit_info.text = "%s · %s\n%s\nVida %d · ATQ %d · Armadura %d · Alcance %d\n%s" % [
		str(data["titulo"]), fac["nombre"], location,
		AoDDefs.round_half_up(float(cls["vida"]) * AoDDefs.STAR_MULT[unit.star - 1]),
		AoDDefs.round_half_up(float(cls["atq"]) * AoDDefs.STAR_MULT[unit.star - 1]),
		int(cls["armadura"]), int(cls["alcance"]),
		str(data["habilidad"]["desc"]),
	]
	for child in unit_actions.get_children():
		child.queue_free()
	var player: AoDPlayerState = match.players[0]
	var seal_button := Button.new()
	seal_button.text = "Quitar sello" if player.seal_uid == unit.uid else "Marcar sello"
	seal_button.disabled = not unit.is_deployed()
	seal_button.pressed.connect(func(): seal_requested.emit(unit.uid, -1))
	unit_actions.add_child(seal_button)
	var sell_button := Button.new()
	sell_button.text = "Vender (%d)" % unit.sell_value()
	sell_button.pressed.connect(func(): _request_sell(unit))
	unit_actions.add_child(sell_button)
	if unit.is_deployed():
		var bench_button := Button.new()
		bench_button.text = "A reserva"
		bench_button.pressed.connect(func(): place_requested.emit(unit.uid, "bench", 0, 0, -1))
		unit_actions.add_child(bench_button)
	unit_panel.visible = true


func _request_sell(unit: AoDUnit) -> void:
	if unit.star > 1:
		_pending_sell_uid = unit.uid
		confirm_label.text = "Vas a vender %s %d★ por %d de oro. Las piezas evolucionadas piden confirmación." % [unit.hero_id, unit.star, unit.sell_value()]
		confirm_panel.visible = true
	else:
		sell_requested.emit(unit.uid, true)


func hide_unit_panel() -> void:
	set_selected(-1)
	unit_panel.visible = false


func selected_uid() -> int:
	return _selected_uid


func set_selected(uid: int) -> void:
	_selected_uid = uid
	if _match_ref != null:
		update_bench(_match_ref)


func show_result(title: String, lines: Array, buttons: Array) -> void:
	result_title.text = title
	result_title.add_theme_color_override("font_color", AoDTheme.GOLD if title == "VICTORIA" else (AoDTheme.ENEMY if title == "DERROTA" else AoDTheme.PORCELAIN))
	result_stats.text = "\n".join(lines)
	for child in result_buttons.get_children():
		child.queue_free()
	for entry in buttons:
		var button := Button.new()
		button.text = str(entry["text"])
		button.pressed.connect(entry["callback"])
		result_buttons.add_child(button)
	result_panel.visible = true


func hide_result() -> void:
	result_panel.visible = false


func log_training(text: String) -> void:
	training_log.text = text


func set_lock_state(locked: bool) -> void:
	button_lock.text = "Desbloquear" if locked else "Bloquear"


func show_training_log(text: String) -> void:
	training_log.text = text
