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
signal unit_inspect_requested(uid: int)
signal continue_requested
signal restart_requested
signal menu_requested
signal settings_requested
signal speed_changed(multiplier: float)
signal equip_requested(uid: int, part: String)
signal unequip_requested(uid: int)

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
var capacity_label: Label
var rival_detail: Label
var side_panel: PanelContainer
var side_title: Label
var side_mode := ""
var equipment_actions: VBoxContainer
var equipment_buttons: Array[Button] = []
var speed_button: Button
var speed_multiplier := 1.0
var phase_panel: PanelContainer
var synergy_panel: PanelContainer
var synergy_list: VBoxContainer
var synergy_button: Button
var shop_panel: PanelContainer
var dock: PanelContainer
var shop_toggle: Button
var practice_button: Button
var _prep_controls := false
var _bench_hold_index := -1
var _bench_hold_elapsed := 0.0
var _bench_hold_fired := false
var _inspect_remaining := 0.0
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
var unit_actions: VBoxContainer
var confirm_panel: PanelContainer
var confirm_label: Label
var _toast_tween: Tween
var _selected_uid := -1
var _pending_sell_uid := -1
var _match_ref: AoDMatch
var synergy_collapsed := true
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
	_build_side_panel()
	_apply_language()
	root.resized.connect(_fit_layout)
	shop_panel.minimum_size_changed.connect(_fit_layout.call_deferred)
	bench_panel.minimum_size_changed.connect(_fit_layout.call_deferred)
	_fit_layout.call_deferred()


func _fit_layout() -> void:
	var extra := root.size - Vector2(1920, 1080)
	# The shop is a modal row of full-body heroes, never a permanent wall.
	shop_panel.size = Vector2(minf(root.size.x - 180, 1640), maxf(560, shop_panel.get_combined_minimum_size().y))
	shop_panel.position = (root.size - shop_panel.size) * 0.5 + Vector2(0, -42)
	dock.size = Vector2(minf(root.size.x - 24, 1510), dock.get_combined_minimum_size().y)
	dock.position = Vector2((root.size.x - dock.size.x) * 0.5, root.size.y - dock.size.y - 10)
	bench_panel.size = Vector2(1260, bench_panel.get_combined_minimum_size().y)
	bench_panel.position = Vector2((root.size.x - bench_panel.size.x) * 0.5, dock.position.y - bench_panel.size.y - 8)
	combat_bar.position = Vector2(500 + extra.x * 0.5, root.size.y - 100)
	training_panel.position.x = root.size.x - maxf(398, training_panel.get_combined_minimum_size().x) - 12
	unit_panel.position.x = root.size.x - 560
	unit_panel.size = Vector2(548, unit_panel.get_combined_minimum_size().y)
	side_panel.position.x = root.size.x - 510
	side_panel.size = Vector2(498, side_panel.get_combined_minimum_size().y)
	result_panel.position = Vector2(700, 330) + extra * 0.5
	confirm_panel.position = Vector2(750, 380) + extra * 0.5
	toast_label.position = Vector2(560, 755) + extra * 0.5


func set_shop_open(open: bool) -> void:
	shop_panel.visible = open and _prep_controls
	shop_toggle.text = "Cerrar tienda" if shop_panel.visible else "Tienda de héroes"
	if shop_panel.visible:
		unit_panel.hide()
		side_panel.hide()
		training_panel.hide()
		_fold_synergies()
		_fit_layout()


func _fold_synergies() -> void:
	synergy_collapsed = true
	synergy_list.hide()
	synergy_button.text = "+"
	synergy_panel.reset_size.call_deferred()


func close_for_board() -> void:
	confirm_panel.hide()
	_pending_sell_uid = -1
	set_shop_open(false)
	unit_panel.hide()
	side_panel.hide()
	training_panel.hide()
	_fold_synergies()
	hints_panel.hide()


func bench_index_at(screen: Vector2) -> int:
	if not bench_panel.is_visible_in_tree():
		return -1
	for i in bench_slots.size():
		if bench_slots[i].get_global_rect().has_point(screen):
			return i
	return -1


func _process(delta: float) -> void:
	if _inspect_remaining > 0.0:
		_inspect_remaining -= delta
		if _inspect_remaining <= 0.0:
			unit_panel.hide()
		elif unit_panel.visible:
			# Wrapped text updates its minimum height after the first container layout.
			unit_panel.size = Vector2(548, unit_panel.get_combined_minimum_size().y)
	if side_panel.visible:
		side_panel.size = Vector2(498, side_panel.get_combined_minimum_size().y)
	if _bench_hold_index >= 0 and not _bench_hold_fired and _match_ref != null:
		_bench_hold_elapsed += delta
		if _bench_hold_elapsed >= 0.45:
			var unit = _match_ref.players[0].bench[_bench_hold_index]
			if unit != null:
				_bench_hold_fired = true
				set_shop_open(false)
				unit_inspect_requested.emit(unit.uid)


func _apply_language() -> void:
	# Textos fijos en español.
	button_reroll.text = "Renovar · 2 oro"
	button_xp.text = "+4 XP · 4 oro"
	button_lock.text = "Bloquear"
	button_ready.text = "Listo"
	range_check.text = "Ver alcance"


# ---------------------------------------------------------------- construcción

func _label(value: String, size_px: int, tint: Color = AoDTheme.PORCELAIN) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", tint)
	return label


func _progress(tint: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = 100
	bar.show_percentage = false
	bar.custom_minimum_size.y = height
	var fill := StyleBoxFlat.new()
	fill.bg_color = tint
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _top_section(parent: HBoxContainer, width: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	panel.add_theme_stylebox_override("panel", AoDTheme.panel_style(Color("#171321f5"), AoDTheme.BRASS, 12))
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 3)
	panel.add_child(content)
	return content


func _build_top_bar() -> void:
	top_bar = PanelContainer.new()
	top_bar.name = "FranjaSuperior"
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 8
	top_bar.offset_right = -8
	top_bar.offset_top = 6
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	root.add_child(top_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(row)

	# Commander progression and health are separate from the opponent.
	var left := _top_section(row, 600)
	var line := HBoxContainer.new()
	left.add_child(line)
	var crest := TextureRect.new()
	crest.texture = preload("res://assets/portraits/yura.webp")
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.custom_minimum_size = Vector2(54, 54)
	crest.tooltip_text = "Emblema del jugador"
	line.add_child(crest)
	level_label = _label("Comandante · Nv. 2", 34, AoDTheme.GOLD)
	level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(level_label)
	hp_label_player = _label("Vida 100", 32, AoDTheme.ALLY)
	line.add_child(hp_label_player)
	hp_bar_player = _progress(AoDTheme.ALLY, 12)
	left.add_child(hp_bar_player)
	xp_label = _label("0/4 XP · Faltan 4", 32)
	left.add_child(xp_label)
	xp_bar = _progress(Color("#a58af2"), 15)
	left.add_child(xp_bar)

	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	var middle := _top_section(row, 430)
	phase_panel = middle.get_parent() as PanelContainer
	phase_panel.add_theme_stylebox_override("panel", AoDTheme.panel_style(Color("#171321ed"), AoDTheme.BRASS, 10))
	var phase_line := HBoxContainer.new()
	phase_line.alignment = BoxContainer.ALIGNMENT_CENTER
	phase_line.add_theme_constant_override("separation", 8)
	middle.add_child(phase_line)
	round_label = _label("R1", 27, AoDTheme.GOLD)
	phase_line.add_child(round_label)
	phase_label = _label("PREP.", 25)
	phase_line.add_child(phase_label)
	timer_label = _label("0:35", 30)
	phase_line.add_child(timer_label)
	var gap2 := Control.new()
	gap2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap2)

	var right := _top_section(row, 470)
	var economy := HBoxContainer.new()
	right.add_child(economy)
	gold_label = _label("Oro 6", 40, AoDTheme.GOLD)
	gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	economy.add_child(gold_label)
	capacity_label = _label("Ejército 0/2", 32)
	economy.add_child(capacity_label)
	hp_label_enemy = _label("Rival · Vida 100", 29, AoDTheme.ENEMY)
	right.add_child(hp_label_enemy)
	hp_bar_enemy = _progress(AoDTheme.ENEMY, 12)
	right.add_child(hp_bar_enemy)
	var actions := HBoxContainer.new()
	right.add_child(actions)
	for item in [["Rival", "rival"], ["Equipo", "equipment"]]:
		var btn := Button.new()
		btn.text = item[0]
		btn.custom_minimum_size.y = 44
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_toggle_side.bind(item[1]))
		actions.add_child(btn)
	practice_button = Button.new()
	practice_button.text = "Práctica"
	practice_button.custom_minimum_size.y = 44
	practice_button.pressed.connect(func():
		var open := not training_panel.visible
		close_for_board()
		training_panel.visible = open)
	practice_button.hide()
	right.add_child(practice_button)
	var buttons := VBoxContainer.new()
	row.add_child(buttons)
	for item in ["Menú", "Ajustes"]:
		var btn := Button.new()
		btn.text = item
		btn.custom_minimum_size = Vector2(120, 51)
		if item == "Menú":
			btn.pressed.connect(func(): menu_requested.emit())
		else:
			btn.pressed.connect(func(): settings_requested.emit())
		buttons.add_child(btn)


func _build_side_panel() -> void:
	side_panel = PanelContainer.new()
	side_panel.name = "InformaciónLateral"
	side_panel.custom_minimum_size.x = 498
	side_panel.position.y = 176
	root.add_child(side_panel)
	var content := VBoxContainer.new()
	side_panel.add_child(content)
	side_title = _label("", 29, AoDTheme.GOLD)
	content.add_child(side_title)
	rival_detail = _label("", 24)
	rival_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(rival_detail)
	equipment_actions = VBoxContainer.new()
	content.add_child(equipment_actions)
	for key in AoDEquipment.PARTS:
		var btn := Button.new()
		btn.text = "%s · 2 oro\n%s" % [AoDEquipment.PARTS[key]["name"], AoDEquipment.PARTS[key]["desc"]]
		btn.custom_minimum_size.y = 72
		btn.pressed.connect(func(): equip_requested.emit(_selected_uid, key))
		equipment_actions.add_child(btn)
		equipment_buttons.append(btn)
	var sell_gear := Button.new()
	sell_gear.text = "Retirar equipo (1 oro/pieza)"
	sell_gear.custom_minimum_size.y = 50
	sell_gear.pressed.connect(func(): unequip_requested.emit(_selected_uid))
	equipment_actions.add_child(sell_gear)
	equipment_buttons.append(sell_gear)
	equipment_actions.hide()
	var close := Button.new()
	close.text = "Cerrar"
	close.pressed.connect(func(): side_panel.hide(); side_mode = "")
	content.add_child(close)
	side_panel.hide()


func _toggle_side(mode: String) -> void:
	if side_panel.visible and side_mode == mode:
		side_panel.hide()
		side_mode = ""
		return
	close_for_board()
	side_mode = mode
	unit_panel.hide()
	_update_side()
	side_panel.show()


func _update_side() -> void:
	equipment_actions.visible = side_mode == "equipment"
	if side_mode == "equipment":
		side_title.text = "Forja del Eclipse"
		var unit: AoDUnit = null
		if _match_ref != null:
			for u in _match_ref.players[0].all_units():
				if u.uid == _selected_uid:
					unit = u
					break
		if unit == null:
			rival_detail.text = "Selecciona un héroe del tablero o reserva y abre Equipo."
			equipment_actions.hide()
		else:
			rival_detail.text = "%s · %d/2\n%s\nDos componentes forman una reliquia." % [unit.display_name(), unit.equipment.size(), AoDEquipment.describe(unit.equipment)]
			for i in equipment_buttons.size():
				equipment_buttons[i].disabled = not _prep_controls or (unit.equipment.is_empty() if i == equipment_buttons.size() - 1 else (unit.equipment.size() >= 2 or _match_ref.players[0].gold < AoDEquipment.COST))
	elif side_mode == "rival" and _match_ref != null:
		var rival: AoDPlayerState = _match_ref.players[1]
		side_title.text = "Rival"
		rival_detail.text = "Vida: %d/100\nNivel: %d\nEjército: %d/%d\nDuelo 1 contra 1" % [rival.hp, rival.level, rival.board.size(), rival.level]
	side_panel.reset_size.call_deferred()


func _build_synergy_panel() -> void:
	synergy_panel = PanelContainer.new()
	synergy_panel.name = "Sinergias"
	synergy_panel.position = Vector2(12, 176)
	synergy_panel.custom_minimum_size = Vector2(230, 0)
	root.add_child(synergy_panel)
	var vbox := VBoxContainer.new()
	synergy_panel.add_child(vbox)
	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "SINERGIAS"
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", AoDTheme.GOLD)
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	synergy_button = Button.new()
	synergy_button.text = "+"
	synergy_button.add_theme_font_size_override("font_size", 23)
	synergy_button.pressed.connect(func():
		synergy_collapsed = not synergy_collapsed
		synergy_list.visible = not synergy_collapsed
		synergy_button.text = "+" if synergy_collapsed else "–"
		synergy_panel.reset_size.call_deferred()
		if not synergy_collapsed:
			set_shop_open(false)
			unit_panel.hide()
			side_panel.hide()
			training_panel.hide())
	header.add_child(synergy_button)
	synergy_list = VBoxContainer.new()
	synergy_list.add_theme_constant_override("separation", 2)
	vbox.add_child(synergy_list)
	synergy_list.hide()


func _build_shop() -> void:
	shop_panel = PanelContainer.new()
	shop_panel.name = "Tienda"
	shop_panel.add_theme_stylebox_override("panel", AoDTheme.panel_style(Color("#140f1ef8"), Color("#bc965e"), 16))
	root.add_child(shop_panel)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 12)
	shop_panel.add_child(main)
	var heading := HBoxContainer.new()
	main.add_child(heading)
	var title := _label("TIENDA DE HÉROES", 44, AoDTheme.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var close := Button.new()
	close.text = "Cerrar ×"
	close.custom_minimum_size = Vector2(190, 64)
	close.pressed.connect(func(): set_shop_open(false))
	heading.add_child(close)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	main.add_child(row)
	for i in AoDDefs.SHOP_SIZE:
		var card := Button.new()
		card.custom_minimum_size = Vector2(280, 440)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed.connect(_on_shop_card_pressed.bind(i))
		row.add_child(card)
		shop_cards.append(card)

	# Persistent controls sit BELOW the reserve, outside the tactical plane.
	dock = PanelContainer.new()
	dock.name = "Acciones"
	root.add_child(dock)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	dock.add_child(actions)
	button_xp = Button.new()
	button_xp.pressed.connect(func(): xp_requested.emit())
	actions.add_child(button_xp)
	button_reroll = Button.new()
	button_reroll.pressed.connect(func(): reroll_requested.emit(); set_shop_open(true))
	actions.add_child(button_reroll)
	shop_toggle = Button.new()
	shop_toggle.text = "Tienda de héroes"
	shop_toggle.pressed.connect(func(): set_shop_open(not shop_panel.visible))
	shop_toggle.add_theme_stylebox_override("normal", AoDTheme.panel_style(Color("#65442c"), AoDTheme.GOLD, 8))
	actions.add_child(shop_toggle)
	button_lock = Button.new()
	button_lock.pressed.connect(func(): lock_requested.emit())
	actions.add_child(button_lock)
	button_ready = Button.new()
	button_ready.add_theme_stylebox_override("normal", AoDTheme.panel_style(Color("#79501c"), AoDTheme.GOLD, 8))
	button_ready.pressed.connect(func(): ready_requested.emit())
	actions.add_child(button_ready)
	for button in [button_xp, button_reroll, shop_toggle, button_lock, button_ready]:
		button.custom_minimum_size = Vector2(200, 74)
		button.add_theme_font_size_override("font_size", 32)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_panel.hide()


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
	bench_panel.custom_minimum_size = Vector2(1260, 0)
	root.add_child(bench_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	bench_panel.add_child(vbox)
	var title := Label.new()
	title.text = "RESERVA"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", AoDTheme.TEXT_DIM)
	vbox.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)
	for i in AoDDefs.BENCH_SIZE:
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(142, 62)
		slot.add_theme_font_size_override("font_size", 30)
		slot.button_down.connect(_bench_down.bind(i))
		slot.button_up.connect(func(): _bench_hold_index = -1)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.pressed.connect(_on_bench_pressed.bind(i))
		row.add_child(slot)
		bench_slots.append(slot)


func _bench_down(index: int) -> void:
	_bench_hold_index = index
	_bench_hold_elapsed = 0.0
	_bench_hold_fired = false


func _on_bench_pressed(index: int) -> void:
	if _bench_hold_fired:
		_bench_hold_fired = false
		return
	close_for_board()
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
	hints_panel.custom_minimum_size = Vector2(286, 0)
	hints_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hints_panel)
	hints_label = Label.new()
	hints_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hints_label.add_theme_font_size_override("font_size", 27)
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
	combat_stats.add_theme_font_size_override("font_size", 26)
	combat_stats.add_theme_color_override("font_color", AoDTheme.PORCELAIN)
	var line := HBoxContainer.new()
	combat_bar.add_child(line)
	combat_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(combat_stats)
	speed_button = Button.new()
	speed_button.text = "×1"
	speed_button.custom_minimum_size = Vector2(112, 48)
	speed_button.pressed.connect(func():
		speed_multiplier = 2.0 if speed_multiplier == 1.0 else 1.0
		speed_button.text = "×%d" % int(speed_multiplier)
		speed_changed.emit(speed_multiplier))
	line.add_child(speed_button)
	combat_bar.visible = false


func _build_unit_panel() -> void:
	unit_panel = PanelContainer.new()
	unit_panel.name = "FichaUnidad"
	unit_panel.position = Vector2(1518, 145)
	unit_panel.custom_minimum_size = Vector2(548, 0)
	unit_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(unit_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	unit_panel.add_child(vbox)
	unit_title = Label.new()
	unit_title.add_theme_font_size_override("font_size", 36)
	unit_title.add_theme_color_override("font_color", AoDTheme.GOLD)
	var heading := HBoxContainer.new()
	vbox.add_child(heading)
	unit_portrait = TextureRect.new()
	unit_portrait.custom_minimum_size = Vector2(82, 82)
	unit_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	unit_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading.add_child(unit_portrait)
	heading.add_child(unit_title)
	unit_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dismiss := Button.new()
	dismiss.text = "×"
	dismiss.custom_minimum_size = Vector2(44, 44)
	dismiss.pressed.connect(func(): unit_panel.hide())
	heading.add_child(dismiss)
	unit_info = Label.new()
	unit_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unit_info.add_theme_font_size_override("font_size", 29)
	vbox.add_child(unit_info)
	unit_actions = VBoxContainer.new()
	unit_actions.add_theme_constant_override("separation", 8)
	vbox.add_child(unit_actions)
	_ignore_mouse(vbox)
	dismiss.mouse_filter = Control.MOUSE_FILTER_STOP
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
	result_stats.add_theme_font_size_override("font_size", 22)
	vbox.add_child(result_stats)
	result_buttons = HBoxContainer.new()
	result_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	result_buttons.add_theme_constant_override("separation", 12)
	vbox.add_child(result_buttons)
	result_panel.visible = false


func _build_training_panel() -> void:
	training_panel = PanelContainer.new()
	training_panel.name = "Entrenamiento"
	training_panel.position = Vector2(1500, 176)
	training_panel.custom_minimum_size = Vector2(398, 0)
	root.add_child(training_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	training_panel.add_child(vbox)

	var title := Label.new()
	title.text = "ENTRENAMIENTO"
	title.add_theme_font_size_override("font_size", 20)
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
	diagonal.text = "Iori diagonal (sin vínculo)"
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
	training_log.add_theme_font_size_override("font_size", 20)
	training_log.add_theme_color_override("font_color", AoDTheme.TEXT_DIM)
	training_log.custom_minimum_size = Vector2(365, 100)
	vbox.add_child(training_log)
	training_panel.visible = false


func _build_toast() -> void:
	toast_label = Label.new()
	toast_label.position = Vector2(560, 780)
	toast_label.custom_minimum_size = Vector2(800, 0)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.add_theme_font_size_override("font_size", 24)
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
	row.add_theme_constant_override("separation", 6)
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
	side_panel.hide()
	side_mode = ""
	result_panel.visible = false
	training_panel.visible = false
	practice_button.visible = training
	_training_layout = training
	unit_panel.position.y = 176
	_fit_layout()
	hints_panel.hide()
	synergy_panel.show()
	_fold_synergies()
	unit_panel.visible = false
	set_combat(false)
	update_all(match)
	set_shop_open(not training)


func set_combat(active: bool) -> void:
	_bench_hold_index = -1
	_bench_hold_fired = false
	_prep_controls = not active
	close_for_board()
	dock.visible = not active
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
	hp_label_player.text = "Vida %d" % p0.hp
	hp_label_enemy.text = "Rival · Vida %d" % p1.hp
	round_label.text = "R%d" % match.round_number
	phase_label.text = _phase_name(match.phase)
	gold_label.text = "Oro %d" % p0.gold
	level_label.text = "Comandante · Nv. %d" % p0.level
	capacity_label.text = "Ejército %d/%d" % [p0.board.size(), p0.level]
	var required := 2 * p0.level
	var at_max := p0.level >= AoDDefs.MAX_LEVEL
	xp_label.text = "Nivel máximo" if at_max else "%d/%d XP · Faltan %d" % [p0.xp, required, maxi(0, required - p0.xp)]
	xp_bar.max_value = required
	xp_bar.value = required if at_max else p0.xp
	button_xp.disabled = at_max or p0.gold < AoDDefs.XP_COST_GOLD
	_update_side()
	button_lock.text = "Liberar" if p0.shop_locked else "Bloquear"
	button_reroll.disabled = p0.gold < AoDDefs.REROLL_COST
	button_ready.disabled = match.phase != AoDDefs.Phase.PREP


func _phase_name(phase: int) -> String:
	match phase:
		AoDDefs.Phase.PREP: return "PREP."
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
	var marker := ColorRect.new()
	marker.color = tint
	marker.custom_minimum_size = Vector2(8, 24)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(marker)
	var name_label := Label.new()
	name_label.text = label_text
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 26)
	name_label.add_theme_color_override("font_color", AoDTheme.PORCELAIN if count > 0 else AoDTheme.TEXT_DIM)
	line.add_child(name_label)
	var value := Label.new()
	value.text = "%d/%d%s" % [count, target, " ★" if tier > 0 else ""]
	value.add_theme_font_size_override("font_size", 24)
	value.add_theme_color_override("font_color", AoDTheme.GOLD if tier > 0 else AoDTheme.TEXT_DIM)
	line.add_child(value)
	var detail := Button.new()
	detail.text = "i"
	detail.add_theme_font_size_override("font_size", 20)
	detail.custom_minimum_size = Vector2(30, 34)
	detail.pressed.connect(func(): toast(description))
	line.add_child(detail)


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
			sold.add_theme_font_size_override("font_size", 36)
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


func _hero_art(hero_id: String) -> Texture2D:
	if hero_id == "yura":
		var atlas := AtlasTexture.new()
		atlas.atlas = preload("res://assets/sprites/yura_atlas.webp")
		atlas.region = Rect2(0, 0, 320, 320)
		atlas.filter_clip = true
		return atlas
	return load("res://assets/sprites/%s.webp" % hero_id) as Texture2D


func _fill_card(card: Button, hero_id: String, player: AoDPlayerState) -> void:
	var data: Dictionary = AoDHeroData.hero(hero_id)
	var fac: Dictionary = AoDHeroData.FACTIONS[data["faccion"]]
	var cls: Dictionary = AoDHeroData.CLASSES[data["clase"]]
	var rarity: Color = [Color("#8f9abd"), Color("#83b7aa"), Color("#8aaaf6"), Color("#c3a1ef"), AoDTheme.GOLD][clampi(int(data["coste"]) - 1, 0, 4)]
	var frame := AoDTheme.panel_style(Color("#251d31"), rarity, 10)
	frame.border_width_bottom = 4
	card.add_theme_stylebox_override("normal", frame)
	var hover := frame.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#3b2c48")
	hover.border_color = AoDTheme.GOLD
	card.add_theme_stylebox_override("hover", hover)
	card.clip_contents = true
	var content := VBoxContainer.new()
	card.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 8
	content.offset_right = -8
	content.offset_top = 8
	content.offset_bottom = -8
	content.add_theme_constant_override("separation", 2)
	var header := HBoxContainer.new()
	content.add_child(header)
	var name_label := _label(str(data["nombre"]), 40)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)
	var cost := _label("%d" % int(data["coste"]), 42, AoDTheme.GOLD)
	header.add_child(cost)
	var art := TextureRect.new()
	art.texture = _hero_art(hero_id)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(200, 272)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(art)
	var class_label := _label(str(cls["nombre"]), 32, AoDTheme.PORCELAIN)
	class_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(class_label)
	var faction := _label(str(fac["nombre"]), 30, (fac["color"] as Color).lightened(0.40))
	faction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(faction)
	var copies := 0
	for u in player.all_units():
		if u.hero_id == hero_id and u.star == 1:
			copies += 1
	if copies > 0:
		var count := _label("Fusión lista" if copies == 2 else "Tienes %d" % copies, 24, Color("#8ce8b7"))
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(count)
	_ignore_mouse(content)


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
			slot.modulate = Color.WHITE
			slot.disabled = _selected_uid == -1
			continue
		slot.disabled = false
		slot.text = ""
		slot.modulate = Color("#f5d08b") if unit.uid == _selected_uid else Color.WHITE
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
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(info)
		var stars := Label.new()
		stars.text = "%d★" % unit.star
		stars.add_theme_font_size_override("font_size", 19)
		stars.add_theme_color_override("font_color", AoDTheme.GOLD)
		info.add_child(stars)
		var unit_name := AoDTheme.chip(str(AoDHeroData.hero(unit.hero_id)["nombre"]), AoDTheme.PORCELAIN)
		unit_name.add_theme_font_size_override("font_size", 20)
		unit_name.clip_text = true
		info.add_child(unit_name)
		_ignore_mouse(box)


func set_timer(seconds: float) -> void:
	var total := maxi(0, int(ceilf(seconds)))
	timer_label.text = "%d:%02d" % [total / 60, total % 60]
	timer_label.add_theme_color_override("font_color", AoDTheme.PORCELAIN if total > 10 else AoDTheme.CRIMSON)


func set_combat_stats(text: String) -> void:
	combat_stats.text = text


func show_hints(lines: Array) -> void:
	var next := str(lines[0]) if not lines.is_empty() else ""
	if next != hints_label.text and not next.is_empty() and not _training_layout and not shop_panel.visible:
		toast(next)
	hints_label.text = next
	hints_panel.hide()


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
	var gear := AoDEquipment.bonuses(unit.equipment)
	var location := "Tablero (%d,%d)" % [unit.board_pos.x, unit.board_pos.y] if unit.is_deployed() else "Reserva"
	unit_info.text = "%s · %s\n%s\nVida %d · ATQ %d\nArmadura %d · Alcance %d\n%s" % [
		str(data["titulo"]), fac["nombre"], location,
		AoDDefs.round_half_up(float(cls["vida"]) * AoDDefs.STAR_MULT[unit.star - 1]) + int(gear["hp"]),
		AoDDefs.round_half_up(float(cls["atq"]) * AoDDefs.STAR_MULT[unit.star - 1]) + int(gear["atk"]),
		int(cls["armadura"]) + int(gear["armor"]), int(cls["alcance"]),
		str(data["habilidad"]["desc"]),
	]
	if not unit.equipment.is_empty():
		unit_info.text += "\n" + AoDEquipment.describe(unit.equipment)
	for child in unit_actions.get_children():
		unit_actions.remove_child(child)
		child.queue_free()
	var player: AoDPlayerState = match.players[0]
	var seal_button := Button.new()
	seal_button.text = "Quitar sello" if player.seal_uid == unit.uid else "Marcar sello"
	seal_button.disabled = not unit.is_deployed()
	seal_button.pressed.connect(func(): seal_requested.emit(unit.uid, -1))
	unit_actions.add_child(seal_button)
	var gear_button := Button.new()
	gear_button.text = "Forja · %d/2" % unit.equipment.size()
	gear_button.pressed.connect(func(): _toggle_side("equipment"))
	unit_actions.add_child(gear_button)
	var sell_button := Button.new()
	sell_button.text = "Vender (%d)" % unit.sell_value()
	sell_button.pressed.connect(func(): _request_sell(unit))
	unit_actions.add_child(sell_button)
	if unit.is_deployed():
		var bench_button := Button.new()
		bench_button.text = "A reserva"
		bench_button.pressed.connect(func(): place_requested.emit(unit.uid, "bench", 0, 0, -1))
		unit_actions.add_child(bench_button)
	side_panel.hide()
	_inspect_remaining = 7.0
	unit_panel.visible = true
	_fit_layout()
	unit_panel.reset_size.call_deferred()
	_fit_layout.call_deferred()


func _request_sell(unit: AoDUnit) -> void:
	if unit.star > 1:
		_pending_sell_uid = unit.uid
		confirm_label.text = "Vas a vender %s %d★ por %d de oro. Las piezas evolucionadas piden confirmación." % [unit.hero_id, unit.star, unit.sell_value()]
		confirm_panel.visible = true
	else:
		sell_requested.emit(unit.uid, true)


func hide_unit_panel() -> void:
	_inspect_remaining = 0.0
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
	button_lock.text = "Liberar" if locked else "Bloquear"


func show_training_log(text: String) -> void:
	training_log.text = text
