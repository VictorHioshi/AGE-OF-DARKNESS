class_name AoDCameraRig extends Node3D
## Calibrated perspective. The zoom signal keeps the painted plate and the
## entire interactive 8x8 plane in exactly the same projection.
signal zoom_changed(factor: float)
const PREP_ZOOM := 1.36
const COMBAT_ZOOM := 1.34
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
	# Fit the 8 x 8 world plane to the reference's trapezoid in the 1920 x 1080 viewport.
	var far_width := 512.0 * 1920.0 / 1672.0
	var near_width := 810.0 * 1920.0 / 1672.0
	var far_y := 259.0 * 1080.0 / 941.0
	var near_y := 650.0 * 1080.0 / 941.0
	far_y = 540.0 + (far_y - 540.0) * AoDBoardView.ART_Y_SCALE
	near_y = 540.0 + (near_y - 540.0) * AoDBoardView.ART_Y_SCALE
	var sine := ((near_y - 540.0) / near_width - (far_y - 540.0) / far_width) / AoDBoardView.Z_SPACING
	var cosine := sqrt(1.0 - sine * sine)
	var focal := cosine * AoDBoardView.Z_SPACING / (1.0 / far_width - 1.0 / near_width)
	var depth := focal * 8.0 / near_width
	var view_y := (540.0 - near_y) * 8.0 / near_width
	position.y = -cosine * view_y + sine * depth
	position.z = AoDBoardView.world_z(7.5) + sine * view_y + cosine * depth
	rotation.x = -asin(sine)
	_focal = focal
	camera.current = true
	get_viewport().size_changed.connect(_apply_zoom)
	_apply_zoom()

func _apply_zoom() -> void:
	var area := get_viewport().get_visible_rect().size
	zoom_factor = maxf(_requested_zoom, area.x / 1920.0)
	camera.fov = rad_to_deg(2.0 * atan(540.0 / (_focal * zoom_factor)))
	zoom_changed.emit(zoom_factor)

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
