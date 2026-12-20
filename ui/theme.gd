class_name AoDTheme
## Tema visual de la interfaz: paneles de obsidiana, bordes de latón y acentos
## carmesí. Construido en código para que sea fácil de ajustar desde GitHub.

const INK := Color("#141222eb")
const INK_LIGHT := Color("#282039ee")
const BRASS := Color(0.72, 0.56, 0.28)
const BRASS_DIM := Color("#ae8951")
const CRIMSON := Color(0.70, 0.16, 0.24)
const PORCELAIN := Color(0.99, 0.98, 1.0)
const TEXT := Color(0.98, 0.97, 0.99)
const TEXT_DIM := Color("#b1b9cb")
const ALLY := Color(0.25, 0.65, 0.95)
const ENEMY := Color(0.85, 0.25, 0.35)
const GOLD := Color(0.95, 0.80, 0.35)


static func build() -> Theme:
	var theme := Theme.new()
	var heavy := FontVariation.new()
	heavy.base_font = preload("res://assets/fonts/AtriumSans.ttf")
	heavy.variation_embolden = 0.65
	theme.default_font = heavy
	theme.default_font_size = 30
	for type in ["Label", "Button"]:
		theme.set_constant("outline_size", type, 2)
		theme.set_color("font_outline_color", type, Color("#100b19"))

	var panel := StyleBoxFlat.new()
	panel.bg_color = INK
	panel.border_color = BRASS_DIM
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(8)
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = 4
	panel.content_margin_left = 12
	panel.content_margin_right = 12
	panel.content_margin_top = 10
	panel.content_margin_bottom = 10
	theme.set_stylebox("panel", "PanelContainer", panel)

	var button := StyleBoxFlat.new()
	button.bg_color = Color("#20273bea")
	button.border_color = BRASS_DIM
	button.set_border_width_all(2)
	button.set_corner_radius_all(8)
	button.content_margin_left = 14
	button.content_margin_right = 14
	button.content_margin_top = 5
	button.content_margin_bottom = 5
	theme.set_stylebox("normal", "Button", button)

	var hover := button.duplicate()
	hover.bg_color = Color(0.16, 0.12, 0.18, 0.98)
	hover.border_color = BRASS
	theme.set_stylebox("hover", "Button", hover)

	var pressed := button.duplicate()
	pressed.bg_color = Color(0.22, 0.10, 0.14, 0.98)
	pressed.border_color = CRIMSON
	theme.set_stylebox("pressed", "Button", pressed)

	var disabled := button.duplicate()
	disabled.bg_color = Color(0.07, 0.07, 0.10, 0.9)
	disabled.border_color = Color(0.25, 0.23, 0.28)
	theme.set_stylebox("disabled", "Button", disabled)

	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", PORCELAIN)
	theme.set_color("font_pressed_color", "Button", Color(1, 0.85, 0.9))
	theme.set_color("font_disabled_color", "Button", TEXT_DIM)

	var progress_bg := StyleBoxFlat.new()
	progress_bg.bg_color = Color(0.06, 0.06, 0.10, 0.95)
	progress_bg.border_color = BRASS_DIM
	progress_bg.set_border_width_all(2)
	progress_bg.set_corner_radius_all(3)
	theme.set_stylebox("background", "ProgressBar", progress_bg)

	var progress_fill := StyleBoxFlat.new()
	progress_fill.bg_color = CRIMSON
	progress_fill.set_corner_radius_all(3)
	theme.set_stylebox("fill", "ProgressBar", progress_fill)

	var line_edit := StyleBoxFlat.new()
	line_edit.bg_color = Color(0.07, 0.07, 0.11, 0.95)
	line_edit.border_color = BRASS_DIM
	line_edit.set_border_width_all(2)
	line_edit.set_corner_radius_all(8)
	line_edit.content_margin_left = 8
	line_edit.content_margin_right = 8
	line_edit.content_margin_top = 6
	line_edit.content_margin_bottom = 6
	theme.set_stylebox("normal", "LineEdit", line_edit)
	theme.set_color("font_color", "LineEdit", TEXT)

	theme.set_color("font_color", "Label", TEXT)
	return theme


static func panel_style(bg: Color = INK, border: Color = BRASS_DIM, radius: int = 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


static func chip(text: String, color: Color = TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 22)
	return label
