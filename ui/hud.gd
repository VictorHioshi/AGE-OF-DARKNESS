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
signal card_refresh_requested
signal card_pick_requested(id: String)
signal armory_pick_requested(id: String)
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
signal shop_visibility_changed(open: bool)

var root: Control
var top_bar: PanelContainer
var hp_bar_player: ProgressBar
var hp_bar_enemy: ProgressBar
var hp_label_player: Label
var hp_label_enemy: Label
var round_label: Label
var captain_crest: TextureRect
var card_draft: AoDCardDraft
var armory_draft: AoDArmoryDraft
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
var gear_target: OptionButton
var gear_uid := -1
var gear_keys: Array = []
var gear_page := 0
var gear_tabs: Array[Button] = []
var gear_summary: Label
var result_portrait: TextureRect
var combat_report_button: Button
var rival_preview: AoDRivalPreview
var _combat_report: Array = []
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
var yura_previews: AoDYuraPreviews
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
	yura_previews = AoDYuraPreviews.new()
	add_child(yura_previews)
	_build_top_bar()
	_build_synergy_panel()
	_build_shop()
	_build_bench()
	_build_hints()
	_build_combat_bar()
	_build_unit_panel()
	_build_result_panel()
	_build_training_panel()
	card_draft = AoDCardDraft.new()
	root.add_child(card_draft)
	card_draft.refresh_requested.connect(func(): card_refresh_requested.emit())
	card_draft.pick_requested.connect(func(id): card_pick_requested.emit(id))
	armory_draft = AoDArmoryDraft.new()
	root.add_child(armory_draft)
	armory_draft.pick_requested.connect(func(id): armory_pick_requested.emit(id))
	_build_toast()
	_build_confirm_panel()
	_build_side_panel()
	rival_preview = AoDRivalPreview.new()
	root.add_child(rival_preview)
	_apply_language()
	root.resized.connect(_fit_layout)
	shop_panel.minimum_size_changed.connect(_fit_layout.call_deferred)
	bench_panel.minimum_size_changed.connect(_fit_layout.call_deferred)
	_fit_layout.call_deferred()


func _fit_layout() -> void:
	var extra := root.size - Vector2(1920, 1080)
	# Five open-air display stands aligned to the central illustrated courtyard.
	shop_panel.size = Vector2(1400, 474)
	shop_panel.position = Vector2((root.size.x - shop_panel.size.x) * 0.5, root.size.y * 0.242)
	dock.size = Vector2(minf(root.size.x - 24, 1510), dock.get_combined_minimum_size().y)
	dock.position = Vector2((root.size.x - dock.size.x) * 0.5, root.size.y - dock.size.y - 10)
	bench_panel.size = Vector2(1400, bench_panel.get_combined_minimum_size().y)
	bench_panel.position = Vector2((root.size.x - bench_panel.size.x) * 0.5, dock.position.y - bench_panel.size.y - 8)
	combat_bar.position = Vector2(500 + extra.x * 0.5, root.size.y - 100)
	training_panel.position.x = root.size.x - maxf(398, training_panel.get_combined_minimum_size().x) - 12
	unit_panel.position.x = root.size.x - 560
	unit_panel.size = Vector2(548, unit_panel.get_combined_minimum_size().y)
	side_panel.position.x = root.size.x - 510
	side_panel.size = Vector2(498, side_panel.get_combined_minimum_size().y)
	result_panel.position = Vector2((root.size.x-720)*0.5, 180)
	confirm_panel.position = Vector2(750, 380) + extra * 0.5
	toast_label.position = Vector2(560, 755) + extra * 0.5


func set_shop_open(open: bool) -> void:
	var was_open := shop_panel.visible
	shop_panel.visible = open and _prep_controls
	shop_toggle.text = "Cerrar tienda" if shop_panel.visible else "Tienda de héroes"
	if shop_panel.visible:
		unit_panel.hide()
		side_panel.hide()
		training_panel.hide()
		_fold_synergies()
		_fit_layout()
	if was_open != shop_panel.visible:
		shop_visibility_changed.emit(shop_panel.visible)
	_update_yura_previews()


func _fold_synergies() -> void:
	synergy_collapsed = true
	synergy_list.hide()
	synergy_button.text = "+"
	synergy_panel.reset_size.call_deferred()


func close_for_board() -> void:
	if rival_preview != null: rival_preview.hide()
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


# Compact, translucent counters keep the arena visible on wide mobile screens.
func _top_section(parent: HBoxContainer, width: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#14121ee8")
	frame.border_color = Color("#b78e525a")
	frame.set_border_width_all(1)
	frame.border_width_bottom = 3
	frame.set_corner_radius_all(14)
	frame.content_margin_left = 13
	frame.content_margin_right = 13
	frame.content_margin_top = 7
	frame.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", frame)
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 3)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(content)
	return content


func _coin_icon() -> TextureRect:
	var icon := TextureRect.new()
	var image := Image.new()
	# Simple original coin: inset rim and an eclipse diamond.
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><circle cx="32" cy="32" r="27" fill="#c78e32" stroke="#fff0a1" stroke-width="3"/><circle cx="32" cy="32" r="20" fill="#f1b94b" stroke="#7e461b" stroke-width="2"/><path d="M32 14L43 32L32 50L21 32Z" fill="#80501c" stroke="#fff2a9" stroke-width="2"/><path d="M32 20L38 32L32 44L26 32Z" fill="#fff2a9"/></svg>')
	icon.texture = ImageTexture.create_from_image(image)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(49, 49)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.tooltip_text = "Oro disponible"
	return icon


func _top_health_row(parent: VBoxContainer, caption: Label, bar: ProgressBar) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	row.add_child(caption)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)


func _build_top_bar() -> void:
	top_bar = PanelContainer.new()
	top_bar.name = "FranjaSuperior"
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 12
	top_bar.offset_right = -12
	top_bar.offset_top = 8
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	root.add_child(top_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(row)

	# One glance: avatar, level, EXP fraction and a clear horizontal gauge.
	var left := _top_section(row, 475)
	var progression := HBoxContainer.new()
	progression.add_theme_constant_override("separation", 12)
	progression.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(progression)
	var crest := TextureRect.new()
	captain_crest = crest
	crest.texture = preload("res://assets/portraits/yura.webp")
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.custom_minimum_size = Vector2(66, 66)
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progression.add_child(crest)
	var track := VBoxContainer.new()
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.add_theme_constant_override("separation", 4)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progression.add_child(track)
	var level_line := HBoxContainer.new()
	level_line.add_theme_constant_override("separation", 12)
	level_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(level_line)
	level_label = _label("Nv. 2", 35, AoDTheme.GOLD)
	level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_line.add_child(level_label)
	xp_label = _label("0/4 EXP", 26, Color("#d8c8ff"))
	xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level_line.add_child(xp_label)
	xp_bar = _progress(Color("#a58af2"), 15)
	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color("#39334e")
	xp_bg.set_corner_radius_all(7)
	xp_bar.add_theme_stylebox_override("background", xp_bg)
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color("#aa84f5")
	xp_fill.set_corner_radius_all(7)
	xp_bar.add_theme_stylebox_override("fill", xp_fill)
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(xp_bar)
	hp_label_player = _label("Vida 100", 24, AoDTheme.ALLY)
	hp_bar_player = _progress(AoDTheme.ALLY, 10)
	_top_health_row(left, hp_label_player, hp_bar_player)

	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	var middle := _top_section(row, 330)
	phase_panel = middle.get_parent() as PanelContainer
	var phase_line := HBoxContainer.new()
	phase_line.alignment = BoxContainer.ALIGNMENT_CENTER
	phase_line.add_theme_constant_override("separation", 8)
	phase_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(phase_line)
	round_label = _label("R1", 27, AoDTheme.GOLD)
	phase_line.add_child(round_label)
	phase_label = _label("PREP.", 25)
	phase_line.add_child(phase_label)
	timer_label = _label("0:35", 32)
	phase_line.add_child(timer_label)
	var gap2 := Control.new()
	gap2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap2)

	# Separate gold and army counters, without a long explanatory caption.
	var right := _top_section(row, 448)
	var economy := HBoxContainer.new()
	economy.add_theme_constant_override("separation", 9)
	economy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(economy)
	economy.add_child(_coin_icon())
	var gold_stack := VBoxContainer.new()
	gold_stack.add_theme_constant_override("separation", -3)
	gold_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	economy.add_child(gold_stack)
	gold_stack.add_child(_label("ORO", 18, Color("#b5aa98")))
	gold_label = _label("6", 42, AoDTheme.GOLD)
	gold_stack.add_child(gold_label)
	var divider := VSeparator.new()
	divider.custom_minimum_size.x = 2
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	economy.add_child(divider)
	var army_stack := VBoxContainer.new()
	army_stack.add_theme_constant_override("separation", -3)
	army_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	army_stack.custom_minimum_size.x = 132
	economy.add_child(army_stack)
	army_stack.add_child(_label("EJÉRCITO", 18, Color("#b5aa98")))
	capacity_label = _label("0/2", 37)
	army_stack.add_child(capacity_label)
	hp_label_enemy = _label("Rival 100", 23, AoDTheme.ENEMY)
	hp_bar_enemy = _progress(AoDTheme.ENEMY, 10)
	_top_health_row(right, hp_label_enemy, hp_bar_enemy)

	# Controls remain separate and large enough to tap.
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 5)
	actions.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(actions)
	var upper_buttons := HBoxContainer.new()
	upper_buttons.add_theme_constant_override("separation", 6)
	upper_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_child(upper_buttons)
	for item in [["Rival", "rival"], ["Armería", "equipment"]]:
		var btn := Button.new()
		btn.text = item[0]
		btn.custom_minimum_size = Vector2(112, 52)
		btn.add_theme_font_size_override("font_size", 26)
		btn.pressed.connect(_toggle_side.bind(item[1]))
		upper_buttons.add_child(btn)
	var lower_buttons := HBoxContainer.new()
	lower_buttons.add_theme_constant_override("separation", 6)
	lower_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_child(lower_buttons)
	for item in ["Menú", "Ajustes"]:
		var btn := Button.new()
		btn.text = item
		btn.custom_minimum_size = Vector2(112, 52)
		btn.add_theme_font_size_override("font_size", 25)
		if item == "Menú":
			btn.pressed.connect(func(): menu_requested.emit())
		else:
			btn.pressed.connect(func(): settings_requested.emit())
		lower_buttons.add_child(btn)
	practice_button = Button.new()
	practice_button.text = "Práctica"
	practice_button.custom_minimum_size.y = 52
	practice_button.pressed.connect(func():
		var open := not training_panel.visible
		close_for_board()
		training_panel.visible = open)
	practice_button.hide()
	actions.add_child(practice_button)


func _build_side_panel() -> void:
	side_panel = PanelContainer.new()
	side_panel.name = "InformaciónLateral"
	side_panel.custom_minimum_size.x = 498
	side_panel.position.y = 170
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
	gear_target = OptionButton.new()
	gear_target.custom_minimum_size.y = 48
	gear_target.item_selected.connect(func(index): gear_uid = gear_target.get_item_id(index); _update_side())
	equipment_actions.add_child(gear_target)
	gear_summary = _label("",22)
	gear_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	equipment_actions.add_child(gear_summary)
	var tabs := HBoxContainer.new()
	equipment_actions.add_child(tabs)
	for i in 4:
		var tab := Button.new()
		tab.text = ["Base","Raros","Épicos","Reliquias"][i]
		tab.add_theme_font_size_override("font_size",20)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.y = 44
		tab.pressed.connect(func(): gear_page=i; _update_gear_page())
		tabs.add_child(tab)
		gear_tabs.append(tab)
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size.y = 304
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	equipment_actions.add_child(list_scroll)
	var stock := VBoxContainer.new()
	stock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(stock)
	for key in AoDEquipment.keys(true):
		var data := AoDEquipment.item(key)
		var btn := Button.new()
		btn.text = "%s · %d oro
%s · %s" % [data["name"],data["cost"],data["rarity"],data["desc"]]
		btn.icon = AoDTheme.emblem(AoDEquipment.icon(key))
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 42)
		btn.add_theme_font_size_override("font_size",22)
		var rarity_colors := {"Común":Color("#e7d9ca"),"Raro":Color("#92ccff"),"Épico":Color("#d5abff"),"Legendario":Color("#ffd77d"),"Mítico":Color("#ff9cae")}
		btn.add_theme_color_override("font_color",rarity_colors.get(str(data["rarity"]),AoDTheme.GOLD))
		btn.custom_minimum_size.y = 76
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.tooltip_text = data["desc"]
		btn.pressed.connect(func(): equip_requested.emit(gear_uid,key))
		stock.add_child(btn)
		equipment_buttons.append(btn)
		gear_keys.append(key)
	var sell_gear := Button.new()
	sell_gear.text = "Retirar equipo"
	sell_gear.custom_minimum_size.y = 44
	sell_gear.pressed.connect(func(): unequip_requested.emit(gear_uid))
	equipment_actions.add_child(sell_gear)
	equipment_buttons.append(sell_gear)
	_update_gear_page()
	equipment_actions.hide()
	var close := Button.new()
	close.text = "Cerrar"
	close.pressed.connect(func(): side_panel.hide(); side_mode = "")
	content.add_child(close)
	side_panel.hide()


func _update_gear_page() -> void:
	var expanded := _match_ref != null and AoDDefs.expanded(_match_ref.mode)
	var inventory: Array = _match_ref.players[0].armory if expanded else []
	for i in gear_keys.size():
		var key: String = gear_keys[i]
		var rarity := str(AoDEquipment.item(key)["rarity"])
		var category := 0 if rarity=="Común" else (1 if rarity=="Raro" else (2 if rarity=="Épico" else 3))
		if expanded:
			category = ["Defensa","Ofensiva","Apoyo"].find(AoDArmoryData.role(key))
			equipment_buttons[i].visible = key in inventory and (gear_page == 3 or gear_page == category)
		else:
			equipment_buttons[i].visible = category == gear_page and AoDEquipment.available(key,expanded)
	for i in gear_tabs.size():
		gear_tabs[i].text = ["Defensa","Ataque","Apoyo","Todos"][i] if expanded else ["Base","Raros","Épicos","Reliquias"][i]
		gear_tabs[i].disabled = i == gear_page
	side_panel.reset_size.call_deferred()

func _toggle_side(mode: String) -> void:
	if mode == "rival" and _match_ref != null:
		close_for_board()
		rival_preview.show_rival(_match_ref.players[1])
		return
	if side_panel.visible and side_mode == mode:
		side_panel.hide()
		side_mode = ""
		return
	close_for_board()
	side_mode = mode
	if mode == "equipment": gear_uid = _selected_uid
	unit_panel.hide()
	_update_side()
	side_panel.show()


func _update_side() -> void:
	equipment_actions.visible = side_mode == "equipment"
	if side_mode == "equipment":
		var free_gear := _match_ref != null and AoDDefs.expanded(_match_ref.mode)
		side_title.text = "Armería gratuita" if free_gear else "Tienda de objetos"
		var unit: AoDUnit = null
		gear_target.clear()
		var all_units: Array = [] if _match_ref == null else _match_ref.players[0].all_units()
		for u in all_units:
			gear_target.add_item("%s · %s" % [u.display_name(),"Arena" if u.is_deployed() else "Reserva"],u.uid)
			if u.uid == gear_uid: unit = u
		if unit == null and not all_units.is_empty():
			unit = all_units[0]
			gear_uid = unit.uid
		rival_detail.text = ("Objetos en reserva: %d · equipa hasta 3" % _match_ref.players[0].armory.size()) if free_gear else "Compra con oro · equipa hasta 3 objetos"
		if unit == null:
			rival_detail.text = "Selecciona un héroe: primero compra uno en la tienda."
			gear_summary.text = "Sin héroes disponibles"
		else:
			for i in gear_target.item_count:
				if gear_target.get_item_id(i) == gear_uid: gear_target.select(i); break
			gear_summary.text = "%d/3 · %s" % [unit.equipment.size(),AoDEquipment.describe(unit.equipment).replace("
"," · ")]
		for i in equipment_buttons.size():
			var last := i == equipment_buttons.size()-1
			var cannot_use := false
			if not last:
				var item_key: String = gear_keys[i]
				cannot_use = (item_key not in _match_ref.players[0].armory) if free_gear else _match_ref.players[0].gold < AoDEquipment.price(item_key)
				cannot_use = cannot_use or not AoDEquipment.available(item_key,free_gear)
				var data := AoDEquipment.item(item_key)
				if free_gear:
					equipment_buttons[i].text = "%s · ×%d\n%s · %s" % [data["name"],_match_ref.players[0].armory.count(item_key),AoDArmoryData.rarity(item_key),data["desc"]]
				else:
					equipment_buttons[i].text = "%s · %d oro\n%s · %s" % [data["name"],data["cost"],data["rarity"],data["desc"]]
			equipment_buttons[i].disabled = not _prep_controls or unit == null or (unit.equipment.is_empty() if last else (cannot_use or unit.equipment.size() >= 3))
			if last:
				equipment_buttons[i].text = "Devolver a la armería" if free_gear else "Retirar · +%d oro" % (AoDEquipment.refund(unit.equipment) if unit != null else 0)
		_update_gear_page()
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
	title.text = "SINERGIAS / LINKS"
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
	shop_panel.name = "Tienda al aire libre"
	shop_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	root.add_child(shop_panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	shop_panel.add_child(row)
	for i in AoDDefs.SHOP_SIZE:
		var card := AoDPedestal.new()
		card.preview_bank = yura_previews
		card.custom_minimum_size = Vector2(220, 474)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed.connect(_on_shop_card_pressed.bind(i))
		row.add_child(card)
		shop_cards.append(card)

	# Persistent controls sit BELOW the reserve, outside the tactical plane.
	dock = PanelContainer.new()
	dock.name = "Acciones"
	dock.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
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
	bench_panel.custom_minimum_size = Vector2(1260, 0)
	bench_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	bench_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bench_panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	bench_panel.add_child(row)
	for i in AoDDefs.BENCH_SIZE:
		var slot := AoDPedestal.new()
		slot.preview_bank = yura_previews
		slot.compact = true
		slot.custom_minimum_size = Vector2(142, 140)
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
	unit_info.add_theme_font_size_override("font_size", 24)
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
	result_panel.custom_minimum_size = Vector2(720, 0)
	root.add_child(result_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	result_panel.add_child(vbox)
	result_title = Label.new()
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 34)
	vbox.add_child(result_title)
	result_portrait = TextureRect.new()
	result_portrait.custom_minimum_size = Vector2(0,140)
	result_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(result_portrait)
	result_stats = Label.new()
	result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_stats.add_theme_font_size_override("font_size", 26)
	vbox.add_child(result_stats)
	result_buttons = HBoxContainer.new()
	result_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	result_buttons.add_theme_constant_override("separation", 12)
	vbox.add_child(result_buttons)
	combat_report_button = Button.new()
	combat_report_button.text = "Informe por héroe"
	combat_report_button.custom_minimum_size.y = 58
	combat_report_button.pressed.connect(func(): rival_preview.show_report(_combat_report))
	vbox.add_child(combat_report_button)
	combat_report_button.hide()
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
	_update_yura_previews()


func show_game(match: AoDMatch, training: bool) -> void:
	clear_combat_report()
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
	if active: clear_combat_report()
	_bench_hold_index = -1
	_bench_hold_fired = false
	_prep_controls = not active
	close_for_board()
	dock.visible = not active
	bench_panel.visible = not active
	_update_yura_previews()
	combat_bar.visible = active
	hints_panel.visible = false


func update_all(match: AoDMatch) -> void:
	_match_ref = match
	update_top(match)
	update_synergies(match)
	update_shop(match)
	update_bench(match)
	_update_yura_previews()
	if card_draft != null:
		card_draft.render_draft(match.card_drafts[0] if match.mode == AoDDefs.Mode.EXPANSION else {})
	if armory_draft != null:
		armory_draft.render_draft(match.armory_drafts[0] if match.mode == AoDDefs.Mode.EXPANSION else {})


func update_top(match: AoDMatch) -> void:
	var p0: AoDPlayerState = match.players[0]
	var p1: AoDPlayerState = match.players[1]
	if captain_crest != null and match.mode == AoDDefs.Mode.EXPANSION and not str(match.captain_ids[0]).is_empty():
		captain_crest.texture = AoDCaptainFX.badge(str(match.captain_ids[0]))
		captain_crest.tooltip_text = str(AoDCaptainData.get_captain(str(match.captain_ids[0]))["name"])
	elif captain_crest != null:
		captain_crest.texture = preload("res://assets/portraits/yura.webp")
	hp_bar_player.value = p0.hp
	hp_bar_enemy.value = p1.hp
	hp_label_player.text = "Vida %d" % p0.hp
	hp_label_enemy.text = "Rival %d" % p1.hp
	round_label.text = AoDDefs.stage_label(match.round_number) if match.mode == AoDDefs.Mode.EXPANSION else "R%d" % match.round_number
	phase_label.text = _phase_name(match.phase)
	gold_label.text = str(p0.gold)
	level_label.text = "Nv. %d" % p0.level
	capacity_label.text = "%d/%d" % [p0.board.size(), p0.level]
	var required := maxi(1,AoDDefs.xp_needed(p0.level,match.mode))
	var at_max := p0.level >= AoDDefs.level_cap(match.mode)
	xp_label.text = "EXP MAX" if at_max else "%d/%d EXP" % [p0.xp, required]
	xp_label.tooltip_text = "Nivel máximo" if at_max else "Faltan %d EXP" % maxi(0, required - p0.xp)
	xp_bar.max_value = required
	xp_bar.value = required if at_max else p0.xp
	button_xp.disabled = at_max or p0.gold < AoDDefs.XP_COST_GOLD
	_update_side()
	button_lock.text = "Liberar" if p0.shop_locked else "Bloquear"
	button_reroll.disabled = p0.gold < AoDDefs.REROLL_COST
	button_ready.disabled = match.phase != AoDDefs.Phase.PREP or match.pending_card(0) or match.pending_armory(0)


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
	var pool: Array = match.expansion_factions if match.mode == AoDDefs.Mode.EXPANSION else syn["factions"].keys()
	for fac in pool:
		var data: Dictionary = AoDHeroData.faction_data(fac)
		_add_synergy_row(fac, data["nombre"], syn["factions"].get(fac,{"count":0,"tier":0}), AoDHeroData.FACTION_THRESHOLDS, data["color"], data["bono"])
	if AoDDefs.expanded(match.mode):
		var ids: Array = player.deployed_units().map(func(u): return u.hero_id)
		var counts := AoDSpecialtyData.count_for_heroes(ids)
		for cls in counts:
			var data := AoDSpecialtyData.get_specialty(cls)
			var tier := AoDSpecialtyData.tier_for_count(int(counts[cls]))
			_add_synergy_row(cls,data["name"],{"count":counts[cls],"tier":tier},AoDSpecialtyData.THRESHOLDS,Color(data["color"]),AoDSpecialtyData.synergy_description(cls,maxi(1,tier)))
	else:
		for cls in AoDHeroData.CLASSES:
			var data: Dictionary = AoDHeroData.CLASS_SYNERGY[cls]
			var colors := {"guardian": Color("#a9b5ca"), "duelista": Color("#ef9ea6"), "tirador": Color("#b4d98e"), "mistico": Color("#c6a0f3")}
			_add_synergy_row(cls, data["nombre"], syn["classes"][cls], AoDHeroData.CLASS_THRESHOLDS, colors[cls], data["desc"])
	var pairs := AoDResonance.pairs_for(player.deployed_units())
	for pair in pairs:
		var recipe: Dictionary = AoDResonance.RECIPES[pair["key"]]
		var link := Button.new()
		link.text = recipe["name"]
		link.icon = AoDTheme.emblem(str(pair["key"]))
		link.add_theme_constant_override("icon_max_width",42)
		link.add_theme_font_size_override("font_size",20)
		link.add_theme_color_override("font_color",Color(recipe["color"]))
		link.pressed.connect(func(): toast(recipe["desc"]))
		synergy_list.add_child(link)


func _add_synergy_row(key: String, label_text: String, entry: Dictionary, thresholds: Array, tint: Color, description: String) -> void:
	var count := int(entry["count"])
	var tier := int(entry["tier"])
	var target := int(thresholds[mini(tier, thresholds.size() - 1)])
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", AoDTheme.panel_style(Color("#252036cc") if count > 0 else Color("#18152280"), tint.darkened(0.4), 14))
	row.tooltip_text = description
	synergy_list.add_child(row)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 7)
	row.add_child(line)
	var marker := TextureRect.new()
	marker.texture = AoDTheme.emblem(key)
	marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marker.custom_minimum_size = Vector2(42, 42)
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
		var card: AoDPedestal = shop_cards[i]
		if i >= player.shop.size() or player.shop[i].sold:
			card.disabled = true
			card.present("", "Vendido" if i < player.shop.size() else "", "", "", "", AoDTheme.TEXT_DIM, true)
			continue
		var offer: AoDShopOffer = player.shop[i]
		card.disabled = false
		_fill_card(card, offer.hero_id, player, offer.cost)


func _ignore_mouse(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			_ignore_mouse(child)


func _hero_art(hero_id: String) -> Texture2D:
	if AoDHeroData.is_new_hero(hero_id):
		return AoDTheme.emblem(AoDHeroData.faction_of(hero_id))
	if hero_id == "yura":
		var atlas := AtlasTexture.new()
		atlas.atlas = preload("res://assets/sprites/yura_atlas.webp")
		atlas.region = Rect2(0, 0, 320, 320)
		atlas.filter_clip = true
		return atlas
	return load("res://assets/sprites/%s.webp" % hero_id) as Texture2D


func _fill_card(card: AoDPedestal, hero_id: String, player: AoDPlayerState, offer_cost: int) -> void:
	var data: Dictionary = AoDHeroData.hero(hero_id)
	var fac: Dictionary = AoDHeroData.faction_data(data["faccion"])
	var cls: Dictionary = AoDHeroData.CLASSES[data["clase"]]
	var copies := 0
	for u in player.all_units():
		if u.hero_id == hero_id and u.star == 1:
			copies += 1
	var extra := AoDResonance.element(hero_id).capitalize() + (" · Fusión" if copies == 2 else (" · %d" % copies if copies > 0 else ""))
	var price := "%d oro" % offer_cost
	card.affordable = player.gold >= offer_cost
	card.present(hero_id, str(data["nombre"]), "%s · %s" % [AoDSpecialtyData.stats(hero_id)["name"] if _match_ref != null and AoDDefs.expanded(_match_ref.mode) else cls["nombre"], fac["nombre"]], extra, price, AoDPedestal.rarity(offer_cost))


func update_bench(match: AoDMatch) -> void:
	var player: AoDPlayerState = match.players[0]
	for i in bench_slots.size():
		var slot: AoDPedestal = bench_slots[i]
		var unit = player.bench[i] if i < player.bench.size() else null
		if unit == null:
			slot.disabled = _selected_uid == -1
			slot.present("", "%02d" % (i + 1), "", "", "", Color("#b59a72"))
			continue
		slot.disabled = false
		var data := AoDHeroData.hero(unit.hero_id)
		slot.display_star = unit.star
		slot.present(unit.hero_id, "%s %d★" % [data["nombre"], unit.star], "", "", "", AoDPedestal.rarity(unit.base_cost()), false, unit.uid == _selected_uid)

	_update_yura_previews()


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
	var expanded := AoDDefs.expanded(match.mode)
	var cls: Dictionary = AoDSpecialtyData.stats(unit.hero_id,unit.star) if expanded else AoDHeroData.stats(unit.hero_id)
	var fac: Dictionary = AoDHeroData.faction_data(data["faccion"])
	unit_portrait.texture = _portrait_for(unit.hero_id)
	unit_title.text = "%s %d★" % [data["nombre"], unit.star]
	var gear := AoDEquipment.bonuses(unit.equipment)
	var location := "Tablero (%d,%d)" % [unit.board_pos.x, unit.board_pos.y] if unit.is_deployed() else "Reserva"
	var ability_summary := str(data["habilidad"]["desc"])
	if match.mode in [AoDDefs.Mode.EXPANSION,AoDDefs.Mode.EXPANSION_PRACTICE]:
		var kit := AoDSkillKit.kit(unit.hero_id)
		ability_summary = "A1 · %s\nA2 · %s" % [str(kit["active"][0].get("nombre","")),str(kit["active"][1]["name"])]
	unit_info.text = "%s · %s\n%s\nVida %d · ATQ %d\nArmadura %d · Alcance %d\n%s" % [
		str(data["titulo"]), fac["nombre"], location,
		AoDDefs.round_half_up(float(cls["vida"]) * AoDDefs.STAR_MULT[unit.star - 1]) + int(gear["hp"]),
		AoDDefs.round_half_up(float(cls["atq"]) * AoDDefs.STAR_MULT[unit.star - 1]) + int(gear["atk"]),
		int(cls["armadura"]) + int(gear["armor"]), int(cls["alcance"]),
		ability_summary,
	]
	unit_info.text += "
Elemento: " + AoDResonance.element(unit.hero_id).capitalize()
	if expanded:
		var interval := maxi(1,AoDDefs.round_half_up(float(cls["interval"])*(100-int(gear["haste"]))/100.0))
		unit_info.text += "\n%s · Crítico %d%% / %d%%\nVel. %.2f/s · Reg. PV %.2f%%/s · PM %.2f/s" % [cls["name"],cls["crit_chance"],cls["crit_damage"],20.0/interval,cls["hp_regen"],cls["mana_regen"]]
	if AoDHeroArtProfiles.has_profile(unit.hero_id):
		unit_info.text += "\nRemodelación 3D"
	elif AoDHeroData.is_new_hero(unit.hero_id):
		unit_info.text += "\nModelo provisional"
	for pair in AoDResonance.pairs_for(match.players[0].deployed_units()):
		if unit.uid in [pair["a"],pair["b"]]:
			unit_info.text += "
Link: " + AoDResonance.RECIPES[pair["key"]]["name"]
	if not unit.equipment.is_empty():
		unit_info.text += "\n" + AoDEquipment.describe(unit.equipment)
	for child in unit_actions.get_children():
		unit_actions.remove_child(child)
		child.queue_free()
	var player: AoDPlayerState = match.players[0]
	if match.mode in [AoDDefs.Mode.EXPANSION,AoDDefs.Mode.EXPANSION_PRACTICE]:
		var skill_button := Button.new()
		skill_button.text = "Habilidades · 2A / 2P / EX"
		skill_button.pressed.connect(func(): _open_skill_kit(unit))
		unit_actions.add_child(skill_button)
	var seal_button := Button.new()
	seal_button.text = "Quitar sello" if player.seal_uid == unit.uid else "Marcar sello"
	seal_button.disabled = not unit.is_deployed()
	seal_button.pressed.connect(func(): seal_requested.emit(unit.uid, -1))
	unit_actions.add_child(seal_button)
	var gear_button := Button.new()
	gear_button.text = "Armería · %d/3" % unit.equipment.size()
	gear_button.pressed.connect(func(): _toggle_side("equipment"))
	unit_actions.add_child(gear_button)
	var sell_button := Button.new()
	sell_button.text = "Vender (%d)" % unit.sell_value(_match_ref != null and AoDDefs.expanded(_match_ref.mode))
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
		confirm_label.text = "Vas a vender %s %d★ por %d de oro. Las piezas evolucionadas piden confirmación." % [unit.hero_id, unit.star, unit.sell_value(_match_ref != null and AoDDefs.expanded(_match_ref.mode))]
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


func show_result(title: String, lines: Array, buttons: Array, mvp: String = "") -> void:
	result_portrait.texture = _portrait_for(mvp) if not mvp.is_empty() else null
	result_portrait.visible = result_portrait.texture != null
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
	result_panel.modulate.a = 0.0
	create_tween().tween_property(result_panel,"modulate:a",1.0,.28)


func show_combat_report(report: Array) -> void:
	_combat_report = report.duplicate(true)
	combat_report_button.visible = not _combat_report.is_empty()


func clear_combat_report() -> void:
	_combat_report.clear()
	combat_report_button.hide()
	if rival_preview != null: rival_preview.hide()


func hide_result() -> void:
	if rival_preview != null: rival_preview.hide()
	result_panel.visible = false


func log_training(text: String) -> void:
	training_log.text = text


func set_lock_state(locked: bool) -> void:
	button_lock.text = "Liberar" if locked else "Bloquear"


func show_training_log(text: String) -> void:
	training_log.text = text

func refresh_visual_mode() -> void:
	if yura_previews == null:
		return
	yura_previews.enabled = true
	_update_yura_previews()
	for slot in shop_cards + bench_slots:
		slot.queue_redraw()

func _update_yura_previews() -> void:
	if yura_previews == null:
		return
	var tiers := {}
	if yura_previews.enabled and root.visible:
		for slot in shop_cards + bench_slots:
			if slot.is_visible_in_tree() and not slot.hero_id.is_empty() and not slot.sold:
				tiers["%s:%d" % [slot.hero_id,slot.display_star]] = true
				yura_previews.texture(slot.hero_id,slot.display_star)
	yura_previews.set_active(tiers)


func pulse_bench(index: int) -> void:
	if index < 0 or index >= bench_slots.size(): return
	var slot: Control = bench_slots[index]
	slot.pivot_offset = slot.size*.5
	slot.modulate = Color(1.7,1.4,.75)
	var tween := create_tween()
	tween.tween_property(slot,"scale",Vector2(1.10,1.10),.16)
	tween.parallel().tween_property(slot,"modulate",Color.WHITE,.4)
	tween.tween_property(slot,"scale",Vector2.ONE,.22)

func _portrait_for(id: String) -> Texture2D:
	if AoDHeroData.is_new_hero(id):
		return AoDTheme.emblem(AoDHeroData.faction_of(id))
	return load("res://assets/portraits/%s.webp" % id) as Texture2D

func _open_skill_kit(unit: AoDUnit) -> void:
	var kit := AoDSkillKit.kit(unit.hero_id)
	var lines := []
	for i in 2:
		var a: Dictionary = kit["active"][i]
		lines.append("A%d · %s" % [i+1,str(a.get("name",a.get("nombre","")))])
		lines.append(str(a["desc"]))
	for i in 2:
		var p: Dictionary = kit["passive"][i]
		lines.append("P%d · %s" % [i+1,p["name"]])
		lines.append(str(p["desc"]))
	lines.append("EX · %s · %s" % [str(kit["ex"]["name"]),"Disponible" if unit.star >= 3 else "Requiere 3★"])
	lines.append(str(kit["ex"]["desc"]))
	var dialog := AcceptDialog.new()
	dialog.title = unit.display_name()+" · Habilidades"
	dialog.min_size = Vector2i(550,500)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(540,440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var contents := Label.new()
	contents.text = "\n".join(lines)
	contents.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contents.add_theme_font_size_override("font_size",24)
	scroll.add_child(contents)
	dialog.add_child(scroll)
	root.add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	_inspect_remaining = 0.0
	dialog.popup_centered_ratio(.78)
