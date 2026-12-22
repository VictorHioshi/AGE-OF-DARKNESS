extends RefCounted
## Regresión de la selección táctil y con ratón: X,Z son el plano del tablero.
var suite_name := "Coordenadas de presentación"


func run() -> Dictionary:
	var view := AoDBoardView.new()
	var passed := 0
	var failed := 0
	var messages: Array = []
	for y in 8:
		for x in 8:
			var tile := Vector2i(x, y)
			if view.world_to_tile(view.tile_world(tile)) == tile:
				passed += 1
			else:
				failed += 1
				messages.append("Casilla inválida: %s" % str(tile))
	for i in 8:
		if view.world_to_bench(view.bench_world(i)) == i and view.world_to_tile(view.bench_world(i)) == Vector2i(-1, -1):
			passed += 1
		else:
			failed += 1
			messages.append("Reserva inválida: %d" % i)
	for world in [Vector3(AoDBoardView.world_x(-1), 0, 0), Vector3(AoDBoardView.world_x(8), 0, 4), Vector3(4, 0, AoDBoardView.world_z(-1)), Vector3(4, 0, AoDBoardView.world_z(9))]:
		if view.world_to_tile(world) == Vector2i(-1, -1):
			passed += 1
		else:
			failed += 1
			messages.append("Punto exterior aceptado: %s" % str(world))
	view.free()
	return {"passed": passed, "failed": failed, "messages": messages}
