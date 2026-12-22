class_name AoDBoardView extends Node3D
## Fortaleza de la Luna Roja: cuadrícula y selección sobre la ilustración.
## La lógica de casillas, reserva y vínculo conserva sus coordenadas.

const TILE := 1.0
const X_SPACING := 1.20
const Z_SPACING := 1.20
const Z_CENTER := 3.5
const PLATE_PIXELS := Vector2(1672.0, 941.0)
const X_CENTER := 3.46

var tiles: Dictionary = {}
var highlights: Dictionary = {}
var bench_slots: Array = []
var link_arc: Node3D
var link_active := false
var combat_active := false
var tactical_grid: MeshInstance3D
var direction_arrow: MeshInstance3D
var _time := 0.0
var _highlight_mesh: BoxMesh
var _highlight_materials: Dictionary = {}


func _ready() -> void:
	_highlight_mesh = BoxMesh.new()
	_highlight_mesh.size = Vector3(0.94 * X_SPACING, 0.02, 0.94 * Z_SPACING)
	_build_tactical_grid()
	_build_bench()
	link_arc = Node3D.new()
	link_arc.name = "ArcoVinculo"
	add_child(link_arc)
	link_arc.visible = false


# The floor is painted in the environment plate. These meshes are only the
# selectable tactical grid and highlights, never architecture or placeholder art.
func _build_tactical_grid() -> void:
	var grid := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.76, 0.83, 0.95, 0.66)
	mat.no_depth_test = false
	grid.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for i in range(9):
		var x := float(i) - 0.5
		grid.surface_add_vertex(Vector3(world_x(x), 0.015, world_z(-0.5)))
		grid.surface_add_vertex(Vector3(world_x(x), 0.015, world_z(7.5)))
		grid.surface_add_vertex(Vector3(world_x(-0.5), 0.015, world_z(x)))
		grid.surface_add_vertex(Vector3(world_x(7.5), 0.015, world_z(x)))
	grid.surface_end()
	tactical_grid = MeshInstance3D.new()
	tactical_grid.mesh = grid
	tactical_grid.hide()
	add_child(tactical_grid)

func set_tactical_grid(active: bool) -> void:
	if is_instance_valid(tactical_grid):
		tactical_grid.visible = active and not combat_active

func _build_bench() -> void:
	for i in AoDDefs.BENCH_SIZE:
		var slot := MeshInstance3D.new()
		slot.mesh = _highlight_mesh
		slot.position = bench_world(i)
		slot.material_override = _highlight_material(Color(0, 0, 0, 0))
		slot.hide()
		add_child(slot)
		bench_slots.append(slot)

func _process(delta: float) -> void:
	_time += delta
	if link_active and link_arc != null:
		for i in link_arc.get_child_count():
			var orb := link_arc.get_child(i) as MeshInstance3D
			orb.scale = Vector3.ONE * (0.7 + sin(_time * 4.0 + i * 0.7) * 0.25)


# ---------------------------------------------------------------- API

static func world_x(x: float) -> float:
	return X_CENTER + (x - X_CENTER) * X_SPACING


static func logical_x(x: float) -> float:
	return X_CENTER + (x - X_CENTER) / X_SPACING


static func world_z(z: float) -> float:
	return Z_CENTER + (z - Z_CENTER) * Z_SPACING

static func logical_z(z: float) -> float:
	return Z_CENTER + (z - Z_CENTER) / Z_SPACING

func tile_world(pos: Vector2i) -> Vector3:
	return Vector3(world_x(float(pos.x)), 0.04, world_z(float(pos.y)))


func bench_world(index: int) -> Vector3:
	return Vector3(world_x(float(index)), 0.04, world_z(8.45))


func world_to_tile(world: Vector3) -> Vector2i:
	var x := int(roundf(logical_x(world.x)))
	var y := int(roundf(logical_z(world.z)))
	return Vector2i(x, y) if AoDDefs.in_board(Vector2i(x, y)) else Vector2i(-1, -1)


func world_to_bench(world: Vector3) -> int:
	if logical_z(world.z) < 7.9 or logical_z(world.z) > 9.0:
		return -1
	var index := int(roundf(logical_x(world.x)))
	return index if index >= 0 and index < AoDDefs.BENCH_SIZE else -1


func _highlight_material(color: Color) -> ShaderMaterial:
	var key := color.to_html()
	if not _highlight_materials.has(key):
		_highlight_materials[key] = AoDMaterials.additive(color, 1.0)
	return _highlight_materials[key]


func clear_highlights() -> void:
	set_tactical_grid(false)
	if is_instance_valid(direction_arrow): direction_arrow.hide()
	for pos in highlights:
		var node: Node3D = highlights[pos]
		if is_instance_valid(node):
			node.hide()
			node.queue_free()
	highlights.clear()
	reset_bench_highlights()


func highlight_tile(pos: Vector2i, color: Color) -> void:
	if highlights.has(pos):
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _highlight_mesh
	mi.material_override = _highlight_material(color)
	mi.position = tile_world(pos) + Vector3(0, 0.04, 0)
	add_child(mi)
	highlights[pos] = mi


func show_range(pos: Vector2i, range: int, color: Color = Color(0.35, 0.8, 1.0)) -> void:
	for y in AoDDefs.BOARD_SIZE:
		for x in AoDDefs.BOARD_SIZE:
			var p := Vector2i(x, y)
			if AoDDefs.manhattan(p, pos) <= range and p != pos:
				highlight_tile(p, color)


func show_link(from_pos: Vector2i, to_pos: Vector2i, charge: float) -> void:
	move_link(tile_world(from_pos), tile_world(to_pos), charge)


func move_link(a: Vector3, b: Vector3, charge: float) -> void:
	link_active = true
	link_arc.visible = true
	var count := 14
	var energy := clampf(charge / 100.0, 0.15, 1.0)
	var tint := AoDMaterials.additive(Color(1.0, 0.75 + 0.25 * energy, 0.35), 0.6 + energy * 1.6)
	if link_arc.get_child_count() == 0:
		var mesh := SphereMesh.new()
		mesh.radius = 0.035
		mesh.height = 0.07
		mesh.radial_segments = 8
		mesh.rings = 4
		for i in count:
			var orb := MeshInstance3D.new()
			orb.mesh = mesh
			link_arc.add_child(orb)
	for i in count:
		var t := float(i) / float(count - 1)
		var orb := link_arc.get_child(i) as MeshInstance3D
		orb.position = a.lerp(b, t) + Vector3(0, 0.10 + sin(t * PI) * 0.55, 0)
		orb.material_override = tint


func hide_link() -> void:
	link_active = false
	link_arc.visible = false


func set_combat(active: bool) -> void:
	combat_active = active
	if active:
		clear_highlights()


func set_bench_highlight(index: int, color: Color) -> void:
	if index >= 0 and index < bench_slots.size():
		bench_slots[index].material_override = _highlight_material(color)
		bench_slots[index].show()


func reset_bench_highlights() -> void:
	for i in bench_slots.size():
		bench_slots[i].hide()


func show_direction(pos: Vector2i) -> void:
	if not is_instance_valid(direction_arrow):
		var mesh := ImmediateMesh.new()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(-.12,0,0),Vector3(.12,0,0),Vector3(0,0,-.35)]:
			mesh.surface_add_vertex(v)
		mesh.surface_end()
		direction_arrow = MeshInstance3D.new()
		direction_arrow.mesh = mesh
		direction_arrow.material_override = AoDMaterials.additive(Color("#ffdf8a"),1.2)
		add_child(direction_arrow)
	direction_arrow.position = tile_world(pos)+Vector3(0,.06,-.22)
	direction_arrow.show()
