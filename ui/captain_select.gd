class_name AoDCaptainSelect extends Control
## All 36 commander orders available before the match. Selecting one never
## deploys a unit or reserves/fills a hero slot. Parent persists the ID.
signal captain_selected(captain_id:String)
signal close_requested
var selected_id := ""
var ids_in_list: Array = []
var roster_list: ItemList
var caption: Label
var icon: TextureRect
var details: RichTextLabel
var details_scroll: ScrollContainer
var choose_button: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color("#151020fa")
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,72 if side=="left" or side=="right" else 34)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",14)
	margin.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var title := Label.new()
	title.text = "CAPITANES · 36"
	title.add_theme_font_size_override("font_size",46)
	title.add_theme_color_override("font_color",AoDTheme.GOLD)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(title)
	var close := Button.new()
	close.text = "Volver"
	close.custom_minimum_size = Vector2(174,52)
	close.add_theme_font_size_override("font_size",27)
	close.pressed.connect(func(): dismiss(); close_requested.emit())
	top.add_child(close)
	var help := Label.new()
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size",24)
	help.text = "Da una orden al iniciar la ronda y un EX automático a los 7 s si ambos ejércitos siguen en combate. No ocupa una casilla."
	col.add_child(help)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",28)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	col.add_child(body)
	roster_list = ItemList.new()
	roster_list.size_flags_horizontal = SIZE_EXPAND_FILL
	roster_list.size_flags_vertical = SIZE_EXPAND_FILL
	roster_list.size_flags_stretch_ratio = .85
	roster_list.custom_minimum_size = Vector2(450,300)
	roster_list.add_theme_font_size_override("font_size",26)
	roster_list.add_theme_constant_override("v_separation",10)
	roster_list.fixed_icon_size = Vector2i(48,48)
	body.add_child(roster_list)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.3
	right.add_theme_constant_override("separation",12)
	body.add_child(right)
	var heading := HBoxContainer.new()
	right.add_child(heading)
	icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(118,118)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading.add_child(icon)
	caption = Label.new()
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.custom_minimum_size.y = 80
	caption.add_theme_font_size_override("font_size",35)
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	heading.add_child(caption)
	details = RichTextLabel.new()
	details.bbcode_enabled = true
	details.scroll_active = true
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	details.size_flags_vertical = SIZE_EXPAND_FILL
	details.add_theme_font_size_override("normal_font_size",28)
	details.add_theme_font_size_override("bold_font_size",33)
	right.add_child(details)
	choose_button = Button.new()
	choose_button.text = "Elegir capitán"
	choose_button.custom_minimum_size.y = 65
	choose_button.add_theme_font_size_override("font_size",30)
	choose_button.pressed.connect(func():
		if not selected_id.is_empty():
			var id := selected_id
			dismiss()
			captain_selected.emit(id))
	right.add_child(choose_button)
	roster_list.item_selected.connect(_select_index)
	_populate()
	hide()

func _populate() -> void:
	ids_in_list = AoDCaptainData.ids()
	roster_list.clear()
	for id in ids_in_list:
		var data := AoDCaptainData.get_captain(str(id))
		roster_list.add_item(str(data["name"]),AoDCaptainFX.badge(str(id)))
		var index := roster_list.item_count-1
		roster_list.set_item_tooltip(index,str(data["role"]))

func show_selector(current_id:String = "") -> void:
	if roster_list == null: return
	show()
	var index := ids_in_list.find(current_id)
	if index < 0: index = 0
	roster_list.select(index)
	roster_list.ensure_current_is_visible()
	_select_index(index)

func dismiss() -> void:
	hide()

func _select_index(index:int) -> void:
	if index < 0 or index >= ids_in_list.size(): return
	selected_id = str(ids_in_list[index])
	var data := AoDCaptainData.get_captain(selected_id)
	icon.texture = AoDCaptainFX.badge(selected_id)
	caption.text = str(data["name"])
	caption.add_theme_color_override("font_color",Color(str(data["color"])))
	var faction: Dictionary = AoDHeroData.faction_data(str(data["faction"]))
	details.text = "[color=#cdb8e5]%s  ·  %s[/color]\n\n[b]Orden de apertura: %s[/b]\n%s\n\n[color=#ffd27e][b]EX: %s[/b][/color]\n%s\n\n[color=#aba0ba]Una sola vez cada ronda. Ambos bandos usan las mismas reglas.[/color]" % [
		str(faction.get("nombre",data["faction"])),str(data["role"]),str(data["passive_name"]),str(data["passive_desc"]),
		str(data["ex_name"]),str(data["ex_desc"])]
	details.scroll_to_line(0)
