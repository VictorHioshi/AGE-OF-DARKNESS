class_name AoDFactionSelect extends Control
## Lobby plan: pin 0–6 factions, remaining slots filled by shared seeded draw.
signal pool_selected(preferred: Array)
signal close_requested
var selected: Array = []
var options: Dictionary = {}
var counter: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color("#11101af8")
	add_child(backdrop)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,85)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",20)
	margin.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "ESTRATEGIA DEL LOBBY"
	title.add_theme_color_override("font_color",AoDTheme.GOLD)
	title.add_theme_font_size_override("font_size",48)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(title)
	var back := Button.new()
	back.text = "Volver"
	back.custom_minimum_size = Vector2(170,58)
	back.pressed.connect(func(): hide(); close_requested.emit())
	header.add_child(back)
	var subtitle := Label.new()
	subtitle.text = "Elige hasta seis facciones. Las restantes se sortean. Los dos bandos comparten la misma rotación."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size",29)
	column.add_child(subtitle)
	counter = Label.new()
	counter.add_theme_font_size_override("font_size",32)
	counter.add_theme_color_override("font_color",AoDTheme.GOLD)
	column.add_child(counter)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",16)
	grid.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(grid)
	for name in AoDHeroData.EXPANSION_FACTIONS:
		var f: Array = AoDHeroData.EXPANSION_FACTIONS[name]
		var id := str(f[0])
		var button := Button.new()
		button.toggle_mode = true
		button.text = "Destructores\nSolares" if id=="solar" else name
		button.icon = AoDTheme.emblem(id)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width",64)
		button.add_theme_font_size_override("font_size",25)
		button.custom_minimum_size = Vector2(245,130)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.size_flags_vertical = SIZE_EXPAND_FILL
		button.tooltip_text = str(AoDHeroData.faction_data(id).get("bono",""))
		button.toggled.connect(func(pressed: bool): _toggle(id,pressed))
		grid.add_child(button)
		options[id] = button
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation",30)
	column.add_child(actions)
	var randomize := Button.new()
	randomize.text = "Sorteo completo"
	randomize.custom_minimum_size = Vector2(320,74)
	randomize.add_theme_font_size_override("font_size",30)
	randomize.pressed.connect(func(): open_pool([]))
	actions.add_child(randomize)
	var confirm := Button.new()
	confirm.text = "Continuar · Capitán"
	confirm.custom_minimum_size = Vector2(350,74)
	confirm.add_theme_font_size_override("font_size",30)
	confirm.pressed.connect(func(): hide();pool_selected.emit(selected.duplicate()))
	actions.add_child(confirm)
	hide()

func open_pool(preferred: Array) -> void:
	selected = AoDMatch.valid_preferences(preferred)
	for id in options:
		options[id].set_pressed_no_signal(id in selected)
	_update_counter()
	show()

func _toggle(id: String,pressed: bool) -> void:
	if pressed:
		if selected.size() < 6 and id not in selected:
			selected.append(id)
		else:
			options[id].set_pressed_no_signal(false)
	else:
		selected.erase(id)
	_update_counter()

func _update_counter() -> void:
	counter.text = "%d / 6 elegidas · %d aleatorias · 48 héroes disponibles" % [selected.size(),6-selected.size()]
