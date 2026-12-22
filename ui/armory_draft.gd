class_name AoDArmoryDraft extends Control
signal pick_requested(item_id: String)
var cards: HBoxContainer
var title: Label
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 61
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#0b0b17e8")
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 1700
	panel.add_theme_stylebox_override("panel",AoDTheme.panel_style(Color("#1d1929"),AoDTheme.GOLD,18))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",18)
	panel.add_child(column)
	title = _label("",40,AoDTheme.GOLD)
	column.add_child(title)
	column.add_child(_label("Elige 1 de 5 · Gratis · Se guarda en tu armería",28,Color("#ddd3e6")))
	cards = HBoxContainer.new()
	cards.add_theme_constant_override("separation",14)
	column.add_child(cards)
	hide()

func _label(message: String, size_px: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",size_px)
	label.add_theme_color_override("font_color",tint)
	return label

func render_draft(draft: Dictionary) -> void:
	if not AoDArmorySystem.pending(draft):
		hide()
		return
	title.text = "ARMAMENTO · RONDA "+AoDDefs.stage_label(int(draft["round"]))
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	for offer in draft["offers"]:
		var id := str(offer["id"])
		var tint := AoDArmoryData.tint(id)
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(315,460)
		panel.size_flags_horizontal = SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel",AoDTheme.panel_style(Color("#28233a"),tint,14))
		cards.add_child(panel)
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation",12)
		panel.add_child(stack)
		stack.add_child(_label(str(offer["rarity"]).to_upper(),28,tint))
		var icon := TextureRect.new()
		icon.texture = AoDTheme.emblem(str(offer["icon"]))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size.y = 86
		stack.add_child(icon)
		var name := _label(str(offer["name"]),28,Color("#fff3dc"))
		name.custom_minimum_size.y = 76
		stack.add_child(name)
		stack.add_child(_label("Rol · "+str(offer["role"]),22,tint))
		var desc := _label(str(offer["desc"]),26,Color("#dcd7e6"))
		desc.size_flags_vertical = SIZE_EXPAND_FILL
		stack.add_child(desc)
		var button := Button.new()
		button.text = "Elegir"
		button.custom_minimum_size.y = 66
		button.add_theme_font_size_override("font_size",27)
		button.pressed.connect(func(): pick_requested.emit(id))
		stack.add_child(button)
	show()
