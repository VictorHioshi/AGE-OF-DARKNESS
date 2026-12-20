class_name AoDBoardView extends Node3D
## El Atrio de la Luna Rota: suelo de obsidiana azul con juntas de latón,
## luna de porcelana partida, estandartes, ruinas animadas y fragmentos del
## eclipse que se alinean sobre los equipos al empezar el combate.

const TILE := 1.0

var tiles: Dictionary = {}
var highlights: Dictionary = {}
var bench_slots: Array = []
var moon: Node3D
var moon_light: MeshInstance3D
var eclipse_nodes: Array = []
var banners: Array = []
var link_arc: Node3D
var link_active := false
var combat_active := false
var _time := 0.0
var _highlight_mesh: BoxMesh
var _highlight_materials: Dictionary = {}


func _ready() -> void:
	_highlight_mesh = BoxMesh.new()
	_highlight_mesh.size = Vector3(0.94, 0.02, 0.94)
	_build_floor()
	_build_bench()
	_build_moon()
	_build_periphery()
	_build_eclipse()
	link_arc = Node3D.new()
	link_arc.name = "ArcoVinculo"
	add_child(link_arc)
	link_arc.visible = false


# Geometry is decorative only: no colliders or altered gameplay coordinates.
var _stone := AoDMaterials.flat(Color("#30354d"), 0.04, 0.10, 0.88)
var _dark := AoDMaterials.flat(Color("#141827"), 0.07, 0.12, 0.87)
var _edge := AoDMaterials.flat(Color("#a98a55"), 0.13, 0.53, 0.48)
var _silver := AoDMaterials.flat(Color("#626c91"), 0.10, 0.20, 0.70)
var _violet := AoDMaterials.flat(Color("#866bcf"), 0.65, 0.18, 0.48)
var _blue := AoDMaterials.flat(Color("#7fd6ed"), 0.65, 0.10, 0.45)

func _mesh_at(mesh: Mesh, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	if parent == null:
		add_child(mi)
	else:
		parent.add_child(mi)
	return mi


func _box(pos: Vector3, size: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh_at(mesh, pos, mat, parent)


func _column(pos: Vector3, radius: float, height: float, mat: Material, top: float = -1.0, parent: Node3D = null) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 1
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0 else top
	mesh.height = height
	return _mesh_at(mesh, pos, mat, parent)


func _beam(a: Vector3, b: Vector3, width: float, mat: Material, parent: Node3D = null) -> void:
	var mi := _box((a + b) * 0.5, Vector3(width, a.distance_to(b), width), mat, parent)
	mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())


func _ring(pos: Vector3, radius: float, width: float, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - width
	mesh.outer_radius = radius
	mesh.rings = 28
	mesh.ring_segments = 8
	return _mesh_at(mesh, pos, mat, parent)


func _build_floor() -> void:
	# Stacked floating cathedral foundation; center of each tile stays exactly x/z.
	_box(Vector3(3.5, -0.86, 4.05), Vector3(9.25, 0.9, 10.35), _dark)
	_box(Vector3(3.5, -0.38, 4.05), Vector3(9.05, 0.14, 10.1), _edge)
	_box(Vector3(3.5, -0.21, 4.05), Vector3(8.95, 0.28, 10.0), _stone)
	_box(Vector3(3.5, -0.055, 3.5), Vector3(8.22, 0.12, 8.22), _dark)
	var tile_mat: Array[Material] = []
	for col in [Color("#28233c"), Color("#332c46"), Color("#25354b"), Color("#2d4055")]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/atrium_stone.gdshader")
		mat.set_shader_parameter("stone_color", col)
		tile_mat.append(mat)
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(0.972, 0.075, 0.972)
	for z in AoDDefs.BOARD_SIZE:
		for x in AoDDefs.BOARD_SIZE:
			var index := (2 if z >= 4 else 0) + (x + z) % 2
			var mi := _mesh_at(tile_mesh, Vector3(x, 0, z), tile_mat[index])
			tiles[Vector2i(x, z)] = mi
	# Thin brass perimeter and central treaty line. No raised geometry on tiles.
	for x in [-0.60, 7.60]:
		_box(Vector3(x, 0.019, 3.5), Vector3(0.11, 0.045, 8.34), _edge)
	for z in [-0.60, 7.60]:
		_box(Vector3(3.5, 0.019, z), Vector3(8.34, 0.045, 0.11), _edge)
	_box(Vector3(3.5, 0.041, 3.5), Vector3(8.0, 0.012, 0.034), _silver)
	# Engraved diamonds down both outer walkways.
	for x in [-0.87, 7.87]:
		for z in range(8):
			var gem := _box(Vector3(x, -0.022, z), Vector3(0.14, 0.025, 0.14), _edge)
			gem.rotation.y = PI / 4.0
	# Recessed buttresses along the platform sides.
	for x in [-1.0, 8.0]:
		for z in [0.0, 2.0, 4.0, 6.0, 8.0]:
			_box(Vector3(x, -0.77, z), Vector3(0.38, 0.72, 0.45), _stone)


func _build_bench() -> void:
	_box(Vector3(3.5, -0.035, 8.45), Vector3(8.32, 0.11, 1.18), _edge)
	for i in AoDDefs.BENCH_SIZE:
		var slot := BoxMesh.new()
		slot.size = Vector3(0.91, 0.065, 0.91)
		var mi := _mesh_at(slot, Vector3(i, 0.015, 8.45), AoDMaterials.flat(Color("#172b42"), 0.14, 0.2, 0.67))
		bench_slots.append(mi)
		_ring(Vector3(i, 0.054, 8.45), 0.33, 0.012, _silver)
		_box(Vector3(i, 0.05, 8.96), Vector3(0.20, 0.025, 0.035), _blue)


func _build_moon() -> void:
	moon = Node3D.new()
	moon.name = "LunaRota"
	moon.position = Vector3(-3.95, 2.1, 2.25)
	moon.rotation.x = -0.55
	add_child(moon)
	var moon_mat := AoDMaterials.unshaded(Color("#d8d8ef"))
	var shard_mat := AoDMaterials.unshaded(Color("#8b91c2"))
	# A split disc built as two independent curved polygons with a faceted fracture.
	var crack := [Vector2(-0.10, 1.25), Vector2(0.23, 0.65), Vector2(-0.14, 0.30), Vector2(0.12, -0.17), Vector2(-0.25, -0.73), Vector2(0.10, -1.25)]
	for side in 2:
		var pts := PackedVector2Array()
		for i in range(33):
			var angle := PI * 0.5 + (PI if side == 0 else -PI) * float(i) / 32.0
			pts.append(Vector2(cos(angle), sin(angle)) * 1.25)
		for i in range(crack.size() - 2, 0, -1):
			pts.append(crack[i])
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var indices := Geometry2D.triangulate_polygon(pts)
		for i in indices:
			var pt := pts[i]
			surface.add_vertex(Vector3(pt.x, pt.y, 0.0))
		surface.generate_normals()
		var mat := (moon_mat if side == 0 else shard_mat).duplicate() as StandardMaterial3D
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var half := _mesh_at(surface.commit(), Vector3(-0.085 if side == 0 else 0.12, 0, 0), mat, moon)
		if side == 0:
			moon_light = half
	var halo := _ring(Vector3.ZERO, 1.55, 0.023, AoDMaterials.unshaded(Color("#8a7aad")), moon)
	halo.rotation.x = PI / 2.0
	var halo2 := _ring(Vector3.ZERO, 1.71, 0.012, AoDMaterials.unshaded(Color("#525078")), moon)
	halo2.rotation.x = PI / 2.0
	for i in range(5):
		var shard := _box(Vector3(0.18 + 0.06 * i, 1.43 - i * 0.69, 0.03), Vector3(0.10, 0.13, 0.035), _violet, moon)
		shard.rotation.z = 0.6 + i


func _pillar(x: float, z: float, height: float, color: Material) -> void:
	_box(Vector3(x, -0.38, z), Vector3(0.84, 0.26, 0.84), _dark)
	_box(Vector3(x, -0.12, z), Vector3(0.65, 0.20, 0.65), _edge)
	_column(Vector3(x, height * 0.45, z), 0.26, height * 0.9, _stone, 0.20)
	for y in [0.05, height * 0.78]:
		_column(Vector3(x, y, z), 0.31, 0.12, _silver)
	_column(Vector3(x, height * 0.93, z), 0.39, 0.20, _dark)
	_column(Vector3(x, height + 0.34, z), 0.27, 0.65, _stone, 0.025)
	_column(Vector3(x, height + 0.77, z), 0.105, 0.27, color, 0.0)


func _arch(center: float, z: float) -> void:
	# Pointed gothic ribs behind the arena, not in the playable space.
	var foot := 1.26
	var top := 3.35
	for side in [-1.0, 1.0]:
		var last := Vector3(center + side * foot, 1.10, z)
		for i in range(1, 9):
			var t := float(i) / 8.0
			var pos := Vector3(center + side * foot * (1.0 - t * t), lerpf(1.10, top, t), z)
			_beam(last, pos, 0.19, _stone)
			_beam(last + Vector3(0, 0, 0.105), pos + Vector3(0, 0, 0.105), 0.045, _edge)
			last = pos


func _build_periphery() -> void:
	# Distant silhouette platform and star fragments under a cold moon.
	_box(Vector3(3.5, -2.0, 0.0), Vector3(31.0, 0.18, 27.0), AoDMaterials.unshaded(Color("#14192d")))
	for x in [-2.35, 0.4, 3.5, 6.6, 9.35]:
		_pillar(x, -1.55, 2.15, _silver)
	for x in [-0.975, 1.95, 5.05, 7.975]:
		_arch(x, -1.55)
	# Four short lantern plinths frame the sides without blocking input.
	for x in [-1.58, 8.58]:
		for z in [1.1, 6.55]:
			var crystal: Material = _blue if z > 4 else _violet
			_pillar(x, z, 0.55, crystal)
			_column(Vector3(x, 0.92, z), 0.14, 0.38, crystal, 0.0)
			_ring(Vector3(x, 0.85, z), 0.27, 0.035, _edge)
	# Layered broken architecture off the board; small count, compatible with WebGL.
	for i in range(13):
		var x := -5.0 + float(i) * 1.45
		var z := -5.35 - float(i % 3) * 1.1
		var h := 1.4 + float((i * 7) % 5) * 0.55
		_column(Vector3(x, h * 0.5 - 1.0, z), 0.58, h, _dark, 0.40)
		_column(Vector3(x, h - 0.10, z), 0.47, 1.65, _dark, 0.025)
	# Slate paths and low ruined walls outside the playable grid.
	for side in [-1.0, 1.0]:
		var x: float = 3.5 + float(side) * 7.2
		_box(Vector3(x, -1.82, 3.0), Vector3(2.35, 0.10, 12.0), _dark)
		for i in range(7):
			_box(Vector3(x, -1.75, -2.3 + i * 1.65), Vector3(2.18, 0.07, 1.48), _stone)
		for i in range(5):
			var z := -1.0 + i * 2.1
			_box(Vector3(x + side * 1.52, -1.32, z), Vector3(0.42, 0.95, 0.64), _dark)
			_box(Vector3(x + side * 1.52, -0.84, z), Vector3(0.52, 0.10, 0.76), _silver)
	# Etched decorative circles on the side pavements.
	for x in [-3.75, 10.75]:
		_ring(Vector3(x, -1.89, 3.7), 1.24, 0.035, _silver)
		_ring(Vector3(x, -1.86, 3.7), 0.97, 0.018, _edge)


func _build_eclipse() -> void:
	for side in 2:
		var node := Node3D.new()
		node.name = "FragmentoEclipse%d" % side
		var disc := MeshInstance3D.new()
		var disc_mesh := SphereMesh.new()
		disc_mesh.radius = 0.32
		disc_mesh.height = 0.64
		disc_mesh.radial_segments = 20
		disc_mesh.rings = 10
		disc.mesh = disc_mesh
		disc.material_override = AoDMaterials.additive(Color(0.45, 0.36, 0.82), 0.35)
		disc.scale = Vector3(1, 0.18, 1)
		node.add_child(disc)
		var rim := MeshInstance3D.new()
		var rim_mesh := TorusMesh.new()
		rim_mesh.inner_radius = 0.31
		rim_mesh.outer_radius = 0.34
		rim.mesh = rim_mesh
		rim.material_override = AoDMaterials.additive(Color(0.85, 0.78, 1.0), 0.65)
		rim.rotation.x = 1.5708
		node.add_child(rim)
		var target_x := -1.9 if side == 0 else 9.9
		node.position = Vector3(target_x, 0.3, 5.8)
		node.set_meta("target", Vector3(target_x, 2.3, 3.8))
		add_child(node)
		eclipse_nodes.append(node)


func _process(delta: float) -> void:
	_time += delta
	if moon != null:
		moon.rotation.y = sin(_time * 0.08) * 0.3
		moon.position.y = 2.1 + sin(_time * 0.35) * 0.10
	for i in banners.size():
		var b: MeshInstance3D = banners[i]
		b.rotation.z = sin(_time * 1.3 + i) * 0.06
	for i in eclipse_nodes.size():
		var node: Node3D = eclipse_nodes[i]
		var target: Vector3 = node.get_meta("target")
		var speed := 0.8 if combat_active else 0.3
		node.position = node.position.lerp(target if combat_active else target + Vector3(0, -1.0, 3.2), minf(1.0, delta * speed))
		node.rotation.y += delta * 0.5
	if link_active and link_arc != null:
		for i in link_arc.get_child_count():
			var orb := link_arc.get_child(i) as MeshInstance3D
			orb.scale = Vector3.ONE * (0.7 + sin(_time * 4.0 + i * 0.7) * 0.25)


# ---------------------------------------------------------------- API

func tile_world(pos: Vector2i) -> Vector3:
	return Vector3(float(pos.x), 0.04, float(pos.y))


func bench_world(index: int) -> Vector3:
	return Vector3(float(index), 0.04, 8.45)


func world_to_tile(world: Vector3) -> Vector2i:
	var x := int(roundf(world.x))
	var y := int(roundf(world.z))
	return Vector2i(x, y) if AoDDefs.in_board(Vector2i(x, y)) else Vector2i(-1, -1)


func world_to_bench(world: Vector3) -> int:
	if world.z < 7.9 or world.z > 9.0:
		return -1
	var index := int(roundf(world.x))
	return index if index >= 0 and index < AoDDefs.BENCH_SIZE else -1


func _highlight_material(color: Color) -> ShaderMaterial:
	var key := color.to_html()
	if not _highlight_materials.has(key):
		_highlight_materials[key] = AoDMaterials.additive(color, 1.0)
	return _highlight_materials[key]


func clear_highlights() -> void:
	for pos in highlights:
		var node: Node3D = highlights[pos]
		if is_instance_valid(node):
			node.queue_free()
	highlights.clear()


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
	link_active = true
	for child in link_arc.get_children():
		child.queue_free()
	var a := tile_world(from_pos) + Vector3(0, 0.10, 0)
	var b := tile_world(to_pos) + Vector3(0, 0.10, 0)
	var count := 14
	for i in count:
		var t := float(i) / float(count - 1)
		var p := a.lerp(b, t)
		p.y += sin(t * PI) * 0.55
		var orb := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.035
		mesh.height = 0.07
		mesh.radial_segments = 8
		mesh.rings = 4
		orb.mesh = mesh
		var energy := clampf(charge / 100.0, 0.15, 1.0)
		orb.material_override = AoDMaterials.additive(Color(1.0, 0.75 + 0.25 * energy, 0.35), 0.6 + energy * 1.6)
		orb.position = p
		link_arc.add_child(orb)
	link_arc.visible = true


func hide_link() -> void:
	link_active = false
	link_arc.visible = false


func set_combat(active: bool) -> void:
	combat_active = active


func set_bench_highlight(index: int, color: Color) -> void:
	if index >= 0 and index < bench_slots.size():
		bench_slots[index].material_override = AoDMaterials.flat(color, 1.2, 0.0, 0.4)


func reset_bench_highlights() -> void:
	for i in bench_slots.size():
		bench_slots[i].material_override = AoDMaterials.flat(Color("#172b42"), 0.14, 0.2, 0.67)
