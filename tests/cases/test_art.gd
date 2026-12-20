extends RefCounted
var suite_name := "Recursos artísticos 0.6"

func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages: Array = []
	for id in AoDHeroData.HEROES:
		var sprite_path := "res://assets/sprites/yura_atlas.webp" if id == "yura" else "res://assets/sprites/%s.webp" % id
		var portrait_path := "res://assets/portraits/%s.webp" % id
		for path in [sprite_path, portrait_path]:
			var texture := load(path) as Texture2D
			if texture != null and texture.get_width() >= 192:
				passed += 1
			else:
				failed += 1
				messages.append("Textura no válida: " + path)
	var piece := AoDHeroView.new()
	piece.setup("yura", 1, 0)
	piece.play_state("death")
	piece._process(1.5)
	piece.reset_for_preparation()
	if not piece.dead and piece.anime_sprite.visible and piece.hp_bar_fill.visible and piece.anime_sprite.animation == "idle":
		passed += 1
	else:
		failed += 1
		messages.append("Yura no recuperó su vista al empezar otra ronda")
	piece.free()
	return {"passed": passed, "failed": failed, "messages": messages}
