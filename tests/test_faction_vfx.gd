extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var cls = load("res://presentation/vfx.gd")
	if cls == null or not cls.can_instantiate():
		print("LOAD ERROR")
		quit(1)
		return
	var fx = cls.new()
	root.add_child(fx)
	fx.visual_speed = 20.0
	var kinds := ["blood","bloodstorm","light","nature","water","time","dragon","fire","star","ice","tech","wind","arcane","void","shadow","moon","solar"]
	var counts := {}
	for kind in kinds:
		var mesh = fx._sigil_mesh(kind)
		var verts = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		if verts.is_empty() or mesh != fx._sigil_mesh(kind):
			print("FAIL invalid mesh ",kind);quit(1);return
		var h = var_to_str(verts).sha256_text()
		if counts.has(h):print("FAIL duplicate shape ",kind);quit(1);return
		counts[h] = kind
		fx.kit_skill(Vector3.ZERO,Vector3.RIGHT,Color.PINK,kind,true,"yura")
		if not await _wait_for_cleanup(fx):
			print("FAIL lingering nodes ",fx.get_child_count());quit(1);return
	for id in ["yura","iori","ruen","sena","airi","rika","orien","sair","veyra","nami","kael","eiden","draven","gaia"]:
		fx.hero_windup(id,Vector3.ZERO,Vector3.LEFT,false)
		fx.hero_attack(id,Vector3.ZERO,Vector3.LEFT,false,3)
		fx.skill_charge(id,Vector3.ZERO,Color.SKY_BLUE,2)
		fx.hero_skill(id,Vector3.ZERO,Vector3.LEFT,Color.SKY_BLUE)
		fx.passive_effect(id,Vector3.ZERO,Vector3.LEFT,3)
		if not await _wait_for_cleanup(fx):
			print("FAIL lingering nodes ",fx.get_child_count());quit(1);return
	print("PASS unique sigil geometries ",counts.size(),"; 14 hero windups/attacks/actives/passives plus 17 EX themes invoked")
	fx.free()
	quit()


func _wait_for_cleanup(fx: Node) -> bool:
	# Timer granularity varies after a heavily loaded import or headless CI.
	# Require zero effects within a bounded two-second window, not one frame.
	for attempt in 10:
		await create_timer(.2).timeout
		await process_frame
		if fx.get_child_count() == 0:
			return true
	return false
