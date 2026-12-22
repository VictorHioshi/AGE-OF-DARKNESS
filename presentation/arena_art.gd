class_name AoDArenaArt extends Control
## Static illustrated environment in a low canvas layer; independent of the HUD.
## Particles are a single lightweight 2D draw pass, not physical game objects.
const PLATE = preload("res://assets/arena/fortaleza.webp")
var flecks: Array[Vector4] = []
var elapsed := 0.0
var art: TextureRect
var zoom_factor := AoDCameraRig.PREP_ZOOM

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art = TextureRect.new()
	art.texture = PLATE
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/arena_grid.gdshader")
	art.material = material
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	resized.connect(_fit_plate)
	_fit_plate()
	var particles := Node2D.new()
	# Draw above the plate but below the 3D tactical pieces and UI.
	add_child(particles)
	particles.draw.connect(_draw_embers.bind(particles))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6043
	for i in 44:
		flecks.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(0.7, 2.4), rng.randf_range(0.03, 0.075)))
	set_process(true)

func set_zoom(factor: float) -> void:
	zoom_factor = factor
	_fit_plate()

func _fit_plate() -> void:
	if art == null:
		return
	# Exactly the same uniform crop as Camera3D (KEEP_HEIGHT).
	# Never stretch the illustration to enlarge the arena.
	var plate_size := AoDBoardView.PLATE_PIXELS * (size.y / AoDBoardView.PLATE_PIXELS.y) * zoom_factor
	art.size = plate_size
	art.position = (size - plate_size) * 0.5 + Vector2(0.0, AoDCameraRig.framing_drop(zoom_factor) * size.y / 1080.0)

func _process(delta: float) -> void:
	elapsed += delta
	get_child(1).queue_redraw()

func _draw_embers(canvas: Node2D) -> void:
	for i in flecks.size():
		var p := flecks[i]
		var location := Vector2(fposmod(p.x + sin(elapsed * 0.32 + i) * 0.027, 1.0), fposmod(p.y - elapsed * p.w, 1.0)) * size
		var alpha := 0.25 + 0.25 * (1 + sin(elapsed * 2.1 + i))
		var tint := Color(1.0, 0.44, 0.55, alpha) if i % 3 else Color(0.35, 0.8, 1.0, alpha)
		canvas.draw_circle(location, p.z * 3.0, Color(tint, alpha * 0.13))
		canvas.draw_circle(location, p.z, tint)
