class_name AoDYuraPreviews extends Node
## One shared transparent render per visible star tier, not one scene per slot.
var views: Dictionary = {}
var rigs: Dictionary = {}
var elapsed := 0.0
var enabled := true
var active_tiers: Dictionary = {}

func texture(star: int) -> Texture2D:
	if not enabled or DisplayServer.get_name() == "headless":
		return null
	if not views.has(star):
		var viewport := SubViewport.new()
		viewport.name = "YuraPreview%d" % star
		viewport.size = Vector2i(256,256)
		viewport.transparent_bg = true
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		viewport.msaa_3d = Viewport.MSAA_DISABLED
		add_child(viewport)
		var rig := AoDYuraRig.new()
		viewport.add_child(rig)
		rig.setup(star,false)
		var camera := Camera3D.new()
		viewport.add_child(camera)
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 1.91
		camera.position = Vector3(.05,1.31,3.9)
		camera.look_at(Vector3(-.08,.90,0),Vector3.UP)
		camera.current = true
		views[star]=viewport
		rigs[star]=rig
	return views[star].get_texture()

func set_active(tiers: Dictionary) -> void:
	active_tiers = tiers
	for star in views:
		views[star].render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if enabled and active_tiers.has(star) else SubViewport.UPDATE_DISABLED
	set_process(enabled and not active_tiers.is_empty())

func _process(delta: float) -> void:
	elapsed += delta
	for star in active_tiers:
		if rigs.has(star):
			rigs[star].pose("idle",0.0,elapsed,false,-.25)
