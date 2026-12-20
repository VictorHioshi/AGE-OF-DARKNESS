class_name AoDMaterials
## Fábrica de materiales con caché. Los materiales de personaje usan el shader
## cel; el tablero usa PBR estilizado con emission apagado.

const CEL_SHADER := preload("res://shaders/cel.gdshader")
const OUTLINE_SHADER := preload("res://shaders/outline.gdshader")
const ADDITIVE_SHADER := preload("res://shaders/additive.gdshader")

static var _cache: Dictionary = {}


static func cel(color: Color, emission: float = 0.0, rim: float = 0.25) -> ShaderMaterial:
	var key := "cel_%s_%.2f_%.2f" % [color.to_html(), emission, rim]
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = CEL_SHADER
	mat.set_shader_parameter("albedo", color)
	mat.set_shader_parameter("shadow_tint", Color(0.42, 0.38, 0.58))
	mat.set_shader_parameter("shadow_threshold", 0.32)
	mat.set_shader_parameter("mid_threshold", 0.12)
	mat.set_shader_parameter("rim_strength", rim)
	mat.set_shader_parameter("rim_color", Color(1.0, 0.95, 0.9))
	mat.set_shader_parameter("emission_strength", emission)
	_cache[key] = mat
	return mat


static func outline(width: float = 0.012) -> ShaderMaterial:
	var key := "outline_%.3f" % width
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = OUTLINE_SHADER
	mat.set_shader_parameter("outline_color", Color(0.05, 0.04, 0.09, 1.0))
	mat.set_shader_parameter("outline_width", width)
	_cache[key] = mat
	return mat


static func additive(color: Color, intensity: float = 1.0) -> ShaderMaterial:
	var key := "add_%s_%.2f" % [color.to_html(), intensity]
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = ADDITIVE_SHADER
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("intensity", intensity)
	_cache[key] = mat
	return mat


static func flat(color: Color, emission: float = 0.0, metallic: float = 0.0, roughness: float = 0.6) -> StandardMaterial3D:
	var key := "flat_%s_%.2f_%.2f_%.2f" % [color.to_html(), emission, metallic, roughness]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	_cache[key] = mat
	return mat


static func unshaded(color: Color) -> StandardMaterial3D:
	var key := "unshaded_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache[key] = mat
	return mat


# --- Paleta del Atrio de la Luna Rota ---

static func obsidian() -> StandardMaterial3D:
	return flat(Color(0.055, 0.075, 0.14), 0.25, 0.35, 0.35)


static func obsidian_ally() -> StandardMaterial3D:
	return flat(Color(0.06, 0.09, 0.17), 0.35, 0.3, 0.32)


static func obsidian_enemy() -> StandardMaterial3D:
	return flat(Color(0.10, 0.06, 0.13), 0.35, 0.3, 0.32)


static func brass() -> StandardMaterial3D:
	return flat(Color(0.62, 0.47, 0.22), 0.15, 0.85, 0.35)


static func porcelain() -> StandardMaterial3D:
	return flat(Color(0.90, 0.88, 0.94), 0.22, 0.1, 0.3)


static func moon_dark() -> StandardMaterial3D:
	return flat(Color(0.10, 0.08, 0.16), 0.0, 0.2, 0.7)


static func banner(color: Color) -> StandardMaterial3D:
	return flat(color, 0.12, 0.0, 0.85)
