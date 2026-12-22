class_name AoDRivalPreview extends Control
## Read-only scout and post-round report. Neither view changes match state.

var panel: PanelContainer
var body: VBoxContainer
var content: VBoxContainer
var title: Label
var subtitle: Label
var report_side := 0
var report_rows: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color("#080611bd")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(panel)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	panel.add_child(body)
	var head := HBoxContainer.new()
	body.add_child(head)
	title = _label("", 36, AoDTheme.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "Cerrar"
	close.custom_minimum_size = Vector2(140, 58)
	close.pressed.connect(hide)
	head.add_child(close)
	subtitle = _label("", 26, AoDTheme.TEXT_DIM)
	body.add_child(subtitle)
	content = VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(content)
	resized.connect(_fit)
	_fit()
	hide()

func _fit() -> void:
	if panel == null: return
	panel.size = Vector2(minf(1540, size.x - 64), minf(820, size.y - 64))
	panel.position = (size - panel.size) * .5

func _label(value: String, font_size: int = 28, tint: Color = AoDTheme.TEXT) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", tint)
	return l

func _clear() -> void:
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()

func _portrait(id: String) -> TextureRect:
	var icon := TextureRect.new()
	var path := "res://assets/portraits/%s.webp" % id
	icon.texture = load(path) if ResourceLoader.exists(path) else AoDTheme.emblem(AoDHeroData.faction_of(id))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(60,60)
	return icon

func _scroll(parent: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	return list

func show_rival(rival: AoDPlayerState) -> void:
	_clear()
	title.text = "Explorar rival"
	subtitle.text = "Vida %d/100   ·   Nivel %d   ·   Ejército %d/%d" % [rival.hp,rival.level,rival.board.size(),rival.level]
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation",24)
	content.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 720
	columns.add_child(left)
	left.add_child(_label("FORMACIÓN · vista desde tu lado",28,AoDTheme.GOLD))
	left.add_child(_label("Retaguardia",23,AoDTheme.TEXT_DIM))
	var grid := GridContainer.new()
	grid.columns = AoDDefs.BOARD_SIZE
	grid.add_theme_constant_override("h_separation",5)
	grid.add_theme_constant_override("v_separation",5)
	left.add_child(grid)
	for y in AoDDefs.ENEMY_ROWS:
		for x in AoDDefs.BOARD_SIZE:
			var u: AoDUnit = rival.board.get(Vector2i(x,y))
			var cell := PanelContainer.new()
			cell.custom_minimum_size = Vector2(83,86)
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#211a2d")
			style.border_color = Color("#66546d") if u == null else Color(AoDHeroData.faction_data(AoDHeroData.faction_of(u.hero_id)).get("color",AoDTheme.GOLD))
			style.set_border_width_all(2)
			style.set_corner_radius_all(5)
			cell.add_theme_stylebox_override("panel",style)
			grid.add_child(cell)
			if u != null:
				var stack := VBoxContainer.new()
				stack.add_theme_constant_override("separation",0)
				cell.add_child(stack)
				var icon := _portrait(u.hero_id)
				icon.custom_minimum_size = Vector2(0,56)
				stack.add_child(icon)
				var name_label := _label("%s %d★" % [str(AoDHeroData.hero(u.hero_id).get("nombre",u.hero_id)).left(5),u.star],15)
				name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				stack.add_child(name_label)
			else:
				var tile := _label("%s%d" % [char(65+x), y+1],18,Color("#8d849d"))
				tile.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				tile.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				cell.add_child(tile)
	left.add_child(_label("Vanguardia · frente a tus unidades",23,AoDTheme.TEXT_DIM))
	left.add_child(_label("FACCIONES",28,AoDTheme.GOLD))
	var faction_summary: Array[String] = []
	var syn := AoDSynergy.compute(rival.deployed_units())
	for f in syn["factions"]:
		var entry: Dictionary = syn["factions"][f]
		if entry["count"] > 0:
			faction_summary.append("%s %d%s" % [AoDHeroData.faction_data(f).get("nombre",f),entry["count"]," · N%d"%entry["tier"] if entry["tier"] > 0 else ""])
	var factions := _label("  /  ".join(faction_summary) if not faction_summary.is_empty() else "Sin facciones activas",24)
	factions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(factions)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	right.add_child(_label("HÉROES Y EQUIPO",28,AoDTheme.GOLD))
	var list := _scroll(right)
	for u in rival.deployed_units():
		var row := HBoxContainer.new()
		list.add_child(row)
		row.add_child(_portrait(u.hero_id))
		var stack := VBoxContainer.new()
		stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(stack)
		stack.add_child(_label("%s  ·  %s%d" % [u.display_name(),char(65+u.board_pos.x),u.board_pos.y+1],27))
		var gear: Array[String] = []
		for item in u.equipment:
			gear.append(str(AoDEquipment.item(item).get("name", item)))
		var eq := _label(" · ".join(gear) if not gear.is_empty() else "Sin equipo",23,AoDTheme.TEXT_DIM)
		eq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(eq)
	if rival.board.is_empty():
		list.add_child(_label("No hay héroes desplegados.",26))
	show()
	_fit.call_deferred()

func show_report(rows: Array) -> void:
	report_rows = rows.duplicate(true)
	report_side = 0
	_render_report()

func _render_report() -> void:
	_clear()
	title.text = "Informe de combate"
	subtitle.text = "Contribución real por héroe · última ronda"
	var tabs := HBoxContainer.new()
	content.add_child(tabs)
	for side in 2:
		var tab := Button.new()
		tab.text = "Tu ejército" if side == 0 else "Rival"
		tab.custom_minimum_size = Vector2(220,58)
		tab.disabled = side == report_side
		tab.pressed.connect(func(): report_side = side; _render_report())
		tabs.add_child(tab)
	var data: Array = report_rows.filter(func(r): return int(r.get("side",0)) == report_side)
	data.sort_custom(func(a,b): return float(a.get("damage",0)) > float(b.get("damage",0)))
	var headings := HBoxContainer.new()
	content.add_child(headings)
	var fields := ["Héroe","Daño","Curación","Escudo absorb.","Aturd. (s)","Recibido"]
	var widths := [380,190,190,190,210,190]
	for i in fields.size():
		var h := _label(fields[i],25,AoDTheme.GOLD)
		h.custom_minimum_size.x = widths[i]
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_CENTER
		headings.add_child(h)
	var list := _scroll(content)
	for r in data:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 74
		list.add_child(row)
		var hero := HBoxContainer.new()
		hero.custom_minimum_size.x = widths[0]
		row.add_child(hero)
		var id := str(r.get("hero_id",""))
		if not AoDHeroData.hero(id).is_empty(): hero.add_child(_portrait(id))
		hero.add_child(_label("%s %d★" % [AoDHeroData.hero(id).get("nombre",id),int(r.get("star",1))],28))
		for i in 5:
			var key: String = ["damage","healing","shield","control","received"][i]
			var amount := float(r.get(key,0))
			var l := _label("%.1f" % amount if key == "control" else str(roundi(amount)),28, [Color("#f2a391"),Color("#83dfaa"),Color("#a9ccff"),Color("#d6aff5"),AoDTheme.TEXT][i])
			l.custom_minimum_size.x = widths[i+1]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			row.add_child(l)
	if data.is_empty(): list.add_child(_label("Sin datos de este ejército.",26,AoDTheme.TEXT_DIM))
	show()
	_fit.call_deferred()
