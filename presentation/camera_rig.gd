class_name AoDCameraRig extends Node3D
## Cámara ortográfica elevada en tres cuartos. La fila propia queda abajo y las
## cuatro esquinas del tablero permanecen visibles en 16:9 y 20:9.

var camera: Camera3D
var _shake := 0.0
var _shake_time := 0.0
var _zoom_tween: Tween
var _base_size := 10.8
var _base_vertical_offset := 0.0


func _ready() -> void:
	if OS.has_feature("web"):
		# Mantener visibles las ocho filas por encima de la tienda.
		_base_size = 13.2
		_base_vertical_offset = -0.75
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = _base_size
	camera.near = 0.1
	camera.far = 100.0
	add_child(camera)
	position = Vector3(3.5, 10.6, 11.2)
	rotation.x = -0.98
	camera.v_offset = _base_vertical_offset
	camera.current = true


func _process(delta: float) -> void:
	if _shake_time > 0.0:
		_shake_time -= delta
		var amount := _shake * (_shake_time / 0.35)
		camera.h_offset = sin(_shake_time * 90.0) * amount
		camera.v_offset = _base_vertical_offset + cos(_shake_time * 70.0) * amount
	else:
		camera.h_offset = 0.0
		camera.v_offset = _base_vertical_offset


func shake(strength: float = 0.12) -> void:
	_shake = strength
	_shake_time = 0.35


func focus_awaken(world_pos: Vector3) -> void:
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	_zoom_tween.tween_property(camera, "size", 7.4, 0.28).set_trans(Tween.TRANS_SINE)
	_zoom_tween.tween_interval(0.55)
	_zoom_tween.tween_property(camera, "size", _base_size, 0.4).set_trans(Tween.TRANS_SINE)


func reset_zoom() -> void:
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	camera.size = _base_size
