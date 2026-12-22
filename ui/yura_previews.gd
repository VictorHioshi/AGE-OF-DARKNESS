class_name AoDYuraPreviews extends Node
## Shared real 3D preview for each visible hero/tier. Hidden previews are freed.
var views: Dictionary = {}
var rigs: Dictionary = {}
var elapsed := 0.0
var enabled := true
var active_tiers: Dictionary = {}
# One large collection model can be sharper than the small shop thumbnails.
var preview_size := 192

func texture(id: String, star: int) -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	var key := "%s:%d" % [id,star]
	if not views.has(key):
		var viewport := SubViewport.new()
		viewport.size = Vector2i(preview_size,preview_size)
		viewport.transparent_bg = true
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		viewport.msaa_3d = Viewport.MSAA_DISABLED
		add_child(viewport)
		var rig := AoDHeroRig.new()
		viewport.add_child(rig)
		rig.setup(id,star,false)
		var light := DirectionalLight3D.new()
		viewport.add_child(light)
		light.rotation_degrees = Vector3(-35,-25,0)
		light.light_energy = .92 if AoDHeroArtProfiles.has_profile(id) else 1.35
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color("#e7e0f6")
		env.environment.ambient_light_energy = .42 if AoDHeroArtProfiles.has_profile(id) else .6
		viewport.add_child(env)
		var camera := Camera3D.new()
		viewport.add_child(camera)
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		var wardrobe := AoDHeroArtProfiles.has_profile(id)
		camera.size = 2.35 if wardrobe else 2.05
		camera.position = Vector3(.12,1.52 if wardrobe else 1.33,3.9)
		camera.look_at(Vector3(0,1.12 if wardrobe else .93,0),Vector3.UP)
		camera.current = true
		views[key]=viewport
		rigs[key]=rig
	return views[key].get_texture()

func set_active(tiers: Dictionary) -> void:
	active_tiers = tiers
	for key in views.keys():
		if not tiers.has(key):
			views[key].queue_free()
			views.erase(key)
			rigs.erase(key)
	set_process(not active_tiers.is_empty())

func _process(delta: float) -> void:
	elapsed += delta
	for key in active_tiers:
		if rigs.has(key):
			rigs[key].pose("idle",0.0,elapsed,false,-.25)
