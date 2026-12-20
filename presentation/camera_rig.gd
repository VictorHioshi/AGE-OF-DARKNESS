class_name AoDCameraRig extends Node3D
## Fixed perspective camera calibrated against the painted arena's four corners.
## Camera motion would break plate alignment, so battle feedback stays in VFX.
var camera: Camera3D

func _ready() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = 34.0
	camera.near = 0.1
	camera.far = 100.0
	add_child(camera)
	position = Vector3(3.43, 0.0, 0.0)
	# Fit the 8 x 8 world plane to the reference's trapezoid in the 1920 x 1080 viewport.
	var far_width := 512.0 * 1920.0 / 1672.0
	var near_width := 744.0 * 1920.0 / 1672.0
	var far_y := 259.0 * 1080.0 / 941.0
	var near_y := 581.0 * 1080.0 / 941.0
	var sine := (near_y - 540.0) / near_width - (far_y - 540.0) / far_width
	var cosine := sqrt(1.0 - sine * sine)
	var focal := cosine / (1.0 / far_width - 1.0 / near_width)
	var depth := focal * 8.0 / near_width
	var view_y := (540.0 - near_y) * 8.0 / near_width
	position.y = -cosine * view_y + sine * depth
	position.z = 7.5 + sine * view_y + cosine * depth
	rotation.x = -asin(sine)
	camera.fov = rad_to_deg(2.0 * atan(540.0 / focal))
	camera.current = true

func shake(_strength: float = 0.12) -> void:
	pass

func focus_awaken(_world_pos: Vector3) -> void:
	pass

func reset_zoom() -> void:
	pass
