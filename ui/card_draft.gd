class_name AoDCardDraft extends Control
## Full-screen modal draft view. It never applies rewards; the domain owns them.
signal refresh_requested
signal pick_requested(card_id: String)

var _content: HBoxContainer
var _counter: Label
var _stage_title: Label
var _refresh: Button

func _ready() -> void:
	name = "CardDraft"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 60
	theme = AoDTheme.build()
	var backdrop := ColorRect.new()
	backdrop.color = Color("#0b0b17de")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1540, 0)
	panel.add_theme_stylebox_override("panel",AoDTheme.panel_style(Color("#191526f5"),Color("#c59a59"),20))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",18)
	panel.add_child(column)
	_stage_title = _label("BENDICIONES DEL ECLIPSE",42,AoDTheme.GOLD)
	column.add_child(_stage_title)
	var hint := _label("Elige una carta. Tu elección termina esta ronda de draft.",27,Color("#d2c9e2"))
	column.add_child(hint)
	_content = HBoxContainer.new()
	_content.add_theme_constant_override("separation",18)
	column.add_child(_content)
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation",20)
	column.add_child(controls)
	_counter = _label("Renovaciones: 4/4",28,Color("#d2c9e2"))
	controls.add_child(_counter)
	_refresh = Button.new()
	_refresh.text = "Renovar cartas"
	_refresh.custom_minimum_size = Vector2(290,72)
	_refresh.add_theme_font_size_override("font_size",31)
	_refresh.pressed.connect(func():refresh_requested.emit())
	controls.add_child(_refresh)
	hide()

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	return label

func render_draft(draft: Dictionary) -> void:
	if not is_node_ready():
		await ready
	if not AoDCardSystem.pending(draft):
		hide()
		return
	_stage_title.text = "BENDICIONES DEL ECLIPSE  ·  ETAPA %d-1" % int(draft["stage"])
	var used := int(draft.get("refreshes",0))
	var remaining := maxi(0,AoDCardSystem.MAX_REFRESHES-used)
	_counter.text = "Renovaciones disponibles: %d/%d" % [remaining,AoDCardSystem.MAX_REFRESHES]
	_refresh.disabled = remaining <= 0
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	for offer in draft["offers"]:
		_content.add_child(_make_card(offer))
	show()

func _make_card(offer: Dictionary) -> PanelContainer:
	var rarity := str(offer["rarity"])
	var accent := AoDCardData.rarity_color(rarity)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(352,420)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := AoDTheme.panel_style(Color("#242036"),accent,16)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 16
	style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",14)
	panel.add_child(column)
	column.add_child(_label(rarity.to_upper(),30,accent))
	var icon := TextureRect.new()
	var kind := str(offer["kind"])
	var emblem := "gem" if kind in ["gold","xp","bundle","shop"] else ("plate" if kind in ["heal","equip","upgrade"] else str(AoDHeroData.faction_of(str(offer.get("hero_id","yura")))))
	icon.texture = AoDTheme.emblem(emblem)
	icon.custom_minimum_size = Vector2(64,64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(icon)
	var title := _label(str(offer["title"]),31,Color("#fff5df"))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.y = 76
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(title)
	var marker := ColorRect.new()
	marker.color = accent
	marker.custom_minimum_size.y = 3
	column.add_child(marker)
	var desc := _label(str(offer["description"]),26,Color("#e3ddef"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(desc)
	var choose := Button.new()
	choose.text = "Elegir"
	choose.custom_minimum_size.y = 72
	choose.add_theme_font_size_override("font_size",31)
	choose.add_theme_stylebox_override("normal",AoDTheme.panel_style(accent.darkened(0.67),accent,12))
	var id := str(offer["id"])
	choose.pressed.connect(func():pick_requested.emit(id))
	column.add_child(choose)
	return panel
