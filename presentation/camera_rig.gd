class_name AoDCameraRig extends Node3D
## Calibrated perspective. The zoom signal keeps the painted plate and the
## entire interactive 8x8 plane in exactly the same projection.
signal zoom_changed(factor: float)
const PREP_ZOOM := 1.54
const COMBAT_ZOOM := 1.64
const PREP_DROP := 36.0
const COMBAT_DROP := 48.0
var _focal := 0.0
var _requested_zoom := PREP_ZOOM
var _zoom_tween: Tween
var zoom_factor := PREP_ZOOM
var camera: Camera3D

func _ready() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = 34.0
	camera.near = 0.1
	camera.far = 100.0
	add_child(camera)
	position = Vector3(AoDBoardView.X_CENTER, 0.0, 0.0)
	# Solve the perspective from the painted terrace itself. Preserve the
	# plate's native aspect ratio; use its 4 corners to match cell projection.
	var plate_fit := 1080.0 / AoDBoardView.PLATE_PIXELS.y
	var far_width := 512.0 * plate_fit
	var near_width := 810.0 * plate_fit
	var far_y := 259.0 * plate_fit
	var near_y := 650.0 * plate_fit
	var board_width := 8.0 * AoDBoardView.X_SPACING
	var board_depth := 8.0 * AoDBoardView.Z_SPACING
	var sine := ((near_y - 540.0) / near_width - (far_y - 540.0) / far_width) * board_width / board_depth
	var cosine := sqrt(1.0 - sine * sine)
	var focal := cosine * board_depth / (board_width * (1.0 / far_width - 1.0 / near_width))
	var depth := focal * board_width / near_width
	var view_y := (540.0 - near_y) * board_width / near_width
	position.y = -cosine * view_y + sine * depth
	position.z = AoDBoardView.world_z(7.5) + sine * view_y + cosine * depth
	rotation.x = -asin(sine)
	_focal = focal
	camera.current = true
	get_viewport().size_changed.connect(_apply_zoom)
	_apply_zoom()

func _apply_zoom() -> void:
	var area := get_viewport().get_visible_rect().size
	if area.x <= 0.0 or area.y <= 0.0:
		return
	zoom_factor = maxf(_requested_zoom, (area.x / area.y) / (AoDBoardView.PLATE_PIXELS.x / AoDBoardView.PLATE_PIXELS.y))
	# Off-center frustum moves the plate and tactics together, without tilting
	# or stretching the artwork. This gives far-row fighters room below the HUD.
	var height := 1080.0 * camera.near / (_focal * zoom_factor)
	camera.set_frustum(height, Vector2(0.0, framing_drop(zoom_factor) / 1080.0 * height), camera.near, camera.far)
	zoom_changed.emit(zoom_factor)

static func framing_drop(factor: float) -> float:
	return lerpf(PREP_DROP, COMBAT_DROP, clampf(inverse_lerp(PREP_ZOOM, COMBAT_ZOOM, factor), 0.0, 1.0))

# Godot 4.3's project_ray_normal does not fully invert an offset frustum.
# Inverting the actual render projection keeps touch and mouse on the same tile.
func pick_ray(screen: Vector2) -> Vector3:
	var area := get_viewport().get_visible_rect().size
	var ndc := Vector4(screen.x / area.x * 2.0 - 1.0, 1.0 - screen.y / area.y * 2.0, -1.0, 1.0)
	var point := camera.get_camera_projection().inverse() * ndc
	return (camera.global_basis * Vector3(point.x, point.y, point.z)).normalized()

func set_combat_zoom(active: bool, animate: bool = true) -> void:
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	var target := COMBAT_ZOOM if active else PREP_ZOOM
	if not animate:
		_requested_zoom = target
		_apply_zoom()
		return
	_zoom_tween = create_tween()
	_zoom_tween.tween_method(_set_requested_zoom, _requested_zoom, target, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _set_requested_zoom(value: float) -> void:
	_requested_zoom = value
	_apply_zoom()

func shake(_strength: float = 0.12) -> void:
	pass

func focus_awaken(_world_pos: Vector3) -> void:
	pass

func reset_zoom() -> void:
	set_combat_zoom(false)
