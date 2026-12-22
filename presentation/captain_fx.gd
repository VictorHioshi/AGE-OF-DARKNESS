class_name AoDCaptainFX
## Thirty-six commander orders: unique hand-authored vector crests, six
## composable motion motifs and target trails. No dynamic lights or gameplay.
static var _paths_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}
static var _badge_cache: Dictionary = {}

static func _path(coords:Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in coords: out.append(Vector2(v[0],v[1]))
	return out

static func _poly(n:int,r:float,phase:float = 0.) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(n+1):
		var a := phase+TAU*float(i)/float(n)
		out.append(Vector2(cos(a),sin(a))*r)
	return out

static func _arc(r:float,start:float,span:float,count:int = 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(count+1):
		var a := start+span*float(i)/float(count)
		out.append(Vector2(cos(a),sin(a))*r)
	return out

static func _star(n:int,outer:float,inner:float,phase:float = -PI/2.) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(n*2+1):
		var a := phase+PI*float(i)/float(n)
		out.append(Vector2(cos(a),sin(a))*(outer if i%2==0 else inner))
	return out

static func _radials(n:int,r1:float,r2:float,phase:float=0.) -> Array:
	var out := []
	for i in n:
		var a := phase+TAU*float(i)/float(n)
		var d := Vector2(cos(a),sin(a))
		out.append(PackedVector2Array([d*r1,d*r2]))
	return out

static func _spiral(turns:float,r:float,phase:float=0.) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 30:
		var t := float(i)/29.
		var a := phase+TAU*turns*t
		out.append(Vector2(cos(a),sin(a))*r*(.2+.8*t))
	return out

static func _glyph(style:String) -> Array:
	if _paths_cache.has(style): return _paths_cache[style]
	var lines := []
	match style:
		"eclipse_fangs":
			lines = [_arc(.81,-2.5,4.5),_arc(.56,-2.1,3.9),_path([[-.70,.53],[-.36,.26],[0.,.81],[.36,.26],[.70,.53]])]
		"rose":
			for i in 5:
				var a:=TAU*float(i)/5.
				var d:=Vector2(cos(a),sin(a))
				lines.append(PackedVector2Array([d*.12,d.rotated(-.43)*.69,d*.89,d.rotated(.43)*.69,d*.12]))
			lines.append(_poly(5,.30))
		"sanctuary":
			lines = [_poly(6,.84,PI/6.),_path([[-.22,-.57],[.22,-.57],[.22,-.20],[.57,-.20],[.57,.20],[.22,.20],[.22,.57],[-.22,.57],[-.22,.20],[-.57,.20],[-.57,-.20],[-.22,-.20],[-.22,-.57]])]
		"spectral_gate":
			lines = [_arc(.78,PI,PI),_path([[-.78,0.],[-.78,.67],[.78,.67],[.78,0.]]),_arc(.44,PI,PI),_path([[-.44,0.],[-.44,.43],[.44,.43],[.44,0.]])]
		"dragon_wings":
			for sign in [-1.,1.]:
				lines.append(_path([[0.,-.46],[sign*.36,-.71],[sign*.91,-.58],[sign*.64,-.12],[sign*.40,-.25],[sign*.34,.17],[0.,.05]]))
			lines.append(_path([[0.,-.70],[-.16,-.25],[0.,.57],[.16,-.25],[0.,-.70]]))
		"roots":
			for i in 5:
				var a:=TAU*float(i)/5.
				var d:=Vector2(cos(a),sin(a))
				var side:=d.orthogonal()
				lines.append(PackedVector2Array([Vector2.ZERO,d*.44,d*.88]))
				lines.append(PackedVector2Array([d*.58+side*.25,d*.37,d*.58-side*.25]))
			lines.append(_poly(5,.31))
		"frost_crown":
			lines = [_path([[-.75,.48],[-.88,-.38],[-.38,-.18],[0.,-.86],[.38,-.18],[.88,-.38],[.75,.48],[-.75,.48]]),_poly(4,.33,0.),_path([[-.56,.29],[.56,.29]])]
		"circuit":
			lines = [_poly(4,.83,PI/4.),_poly(4,.44,PI/4.)]
			for i in 4:
				var d:=Vector2(cos(float(i)*PI/2.),sin(float(i)*PI/2.))
				var n:=d.orthogonal()
				lines.append(PackedVector2Array([d*.30,d*.64,d*.64+n*.28,d*.92+n*.28]))
		"inferno_prism":
			lines = [_poly(3,.91,-PI/2.),_poly(3,.58,PI/2.),_star(3,.49,.17,0.)]
		"cyclone":
			for i in 3: lines.append(_spiral(.53,.88,float(i)*TAU/3.))
			lines.append(_poly(3,.25))
		"tidal_wave":
			for i in 3:
				var line := PackedVector2Array()
				for j in 19:
					var x:=lerpf(-.84,.84,float(j)/18.)
					line.append(Vector2(x,(float(i)-1.)*.31+.15*sin((x+.84)*6.2)))
				lines.append(line)
		"constellation":
			lines = [_star(5,.88,.38),_poly(5,.72,-PI/2.),_path([[-.55,.13],[.05,-.51],[.48,.09],[.11,.41]])]
		"chronodial":
			lines = [_arc(.85,0.,TAU),_arc(.61,0.,TAU),_path([[.05,-.55],[0.,0.],[.44,.30]])]
			lines.append_array(_radials(12,.67,.80,-PI/2.))
		"dark_crescent":
			lines = [_arc(.86,-2.55,4.65),_arc(.53,-2.05,3.61),_path([[-.56,.56],[.55,-.55],[.31,-.21],[.17,-.13]])]
		"rune_book":
			lines = [_path([[-.88,-.53],[-.47,-.67],[0.,-.45],[.47,-.67],[.88,-.53],[.88,.55],[.47,.40],[0.,.65],[-.47,.40],[-.88,.55],[-.88,-.53]]),_path([[0.,-.45],[0.,.65]]),_path([[-.68,-.25],[-.18,-.08]]),_path([[.68,-.25],[.18,-.08]])]
		"eclipse_shield":
			lines = [_path([[-.7,-.68],[.7,-.68],[.65,.18],[0.,.85],[-.65,.18],[-.7,-.68]]),_arc(.40,-1.7,5.1),_arc(.28,-1.1,4.2)]
		"solar_harp":
			lines = [_arc(.80,-PI/2.,PI*1.3),_path([[0.,-.80],[.58,.64],[-.56,.64],[0.,-.80]])]
			for i in range(1,5): lines.append(_path([[-.48+float(i)*.18,.49],[-.40+float(i)*.12,-.26]]))
		"ghost_lantern":
			lines = [_poly(6,.62,PI/6.),_path([[-.35,-.62],[-.35,-.86],[.35,-.86],[.35,-.62]]),_path([[-.36,.51],[0.,.87],[.36,.51]]),_star(4,.38,.18)]
		"draco_spiral":
			lines = [_spiral(1.12,.87,0.),_spiral(-.8,.75,PI),_path([[.46,-.62],[.84,-.69],[.70,-.29],[.88,-.12]])]
		"clockwork":
			lines = [_star(8,.88,.66),_poly(8,.54,PI/8.),_star(4,.37,.19,PI/4.)]
		"blossom":
			lines = [_arc(.30,0.,TAU)]
			for i in 6:
				var a:=TAU*float(i)/6.
				var d:=Vector2(cos(a),sin(a))
				lines.append(PackedVector2Array([d*.21,d.rotated(-.35)*.63,d*.88,d.rotated(.35)*.63,d*.21]))
		"ice_obelisk":
			lines = [_path([[0.,-.90],[.44,-.27],[.37,.52],[0.,.88],[-.37,.52],[-.44,-.27],[0.,-.90]]),_path([[0.,-.90],[0.,.88]]),_path([[-.44,-.27],[0.,.22],[.44,-.27]]),_path([[-.37,.52],[0.,.22],[.37,.52]])]
		"fire_crown":
			lines = [_path([[-.86,.40],[-.63,-.35],[-.32,-.10],[-.05,-.91],[.30,-.19],[.72,-.55],[.84,.40],[-.86,.40]]),_path([[-.65,.58],[.65,.58]]),_star(3,.31,.12)]
		"storm_arrows":
			for i in 3:
				var x := float(i-1)*.43
				lines.append(_path([[x,.76],[x,-.61],[x-.19,-.31],[x,-.80],[x+.19,-.31],[x,-.61]]))
		"sea_dome":
			lines = [_arc(.86,PI,PI),_arc(.59,PI,PI),_path([[-.86,0.],[-.72,.31],[-.46,.45],[0.,.59],[.46,.45],[.72,.31],[.86,0.]]),_path([[-.64,.34],[-.28,.10],[.11,.34],[.42,.11],[.70,.27]])]
		"star_orbit":
			lines = [_star(4,.57,.19),_arc(.82,-.4,3.3),_arc(.71,2.3,3.5),_poly(4,.31,PI/4.)]
		"pendulum":
			lines = [_path([[-.56,-.72],[.56,-.72],[0.,-.35],[.44,.65],[-.44,.65],[0.,-.35]]),_arc(.31,.25,2.60),_radials(2,.61,.83,PI/4.)[0]]
		"night_gate":
			lines = [_poly(4,.89,PI/4.),_path([[-.52,.65],[-.52,-.38],[0.,-.83],[.52,-.38],[.52,.65]]),_arc(.28,-2.3,4.8)]
		"arcane_stars":
			lines = [_star(6,.88,.52),_poly(3,.55),_poly(3,.55,PI/3.),_star(3,.23,.10)]
		"ruby_chalice":
			lines = [_path([[-.82,-.57],[.82,-.57],[.63,.11],[0.,.39],[-.63,.11],[-.82,-.57]]),_path([[0.,.39],[0.,.80],[-.42,.80],[.42,.80]]),_poly(4,.28)]
		"black_moon":
			lines = [_arc(.87,0.,TAU),_arc(.55,-2.5,4.6),_arc(.38,-2.0,3.5),_path([[-.8,0.],[.8,0.]])]
		"restoration":
			for i in 4:
				var d:=Vector2(cos(float(i)*PI/2.),sin(float(i)*PI/2.))
				var n:=d.orthogonal()
				lines.append(PackedVector2Array([d*.18,d*.61+n*.26,d*.85,d*.61-n*.26,d*.18]))
			lines.append(_poly(4,.28,PI/4.))
		"crystal_cathedral":
			lines = [_path([[-.61,.80],[-.61,-.40],[0.,-.91],[.61,-.40],[.61,.80],[-.61,.80]]),_path([[-.32,.80],[-.32,-.18],[0.,-.53],[.32,-.18],[.32,.80]]),_poly(4,.28)]
		"breaker":
			lines = [_path([[-.75,-.69],[-.12,-.69],[-.35,-.12],[.28,-.12],[-.21,.84],[.78,.12],[.17,.12],[.44,-.69],[.75,-.69]]),_poly(4,.64,PI/4.)]
		"spring":
			lines = [_path([[-.84,.43],[-.41,.14],[0.,.42],[.41,.14],[.84,.43]]),_path([[-.70,.65],[-.35,.43],[0.,.66],[.35,.43],[.70,.65]]),_path([[0.,-.85],[.39,-.33],[0.,.16],[-.39,-.33],[0.,-.85]])]
		_:
			lines = [_star(8,.90,.37),_arc(.58,0.,TAU),_star(4,.30,.11,PI/4.)] # Supernova
	_paths_cache[style] = lines
	return lines

static func mesh(style:String) -> ImmediateMesh:
	if _mesh_cache.has(style): return _mesh_cache[style]
	var m := ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for line in _glyph(style):
		for i in range(1,line.size()):
			var a: Vector2 = line[i-1]
			var b: Vector2 = line[i]
			if a.distance_squared_to(b) < .00001: continue
			var d := (b-a).orthogonal().normalized()*.027
			for p in [a-d,b-d,b+d,a-d,b+d,a+d]: m.surface_add_vertex(Vector3(p.x,0.,p.y))
	m.surface_end()
	_mesh_cache[style] = m
	return m

static func badge(id:String) -> Texture2D:
	if _badge_cache.has(id): return _badge_cache[id]
	var data := AoDCaptainData.get_captain(id)
	if data.is_empty(): return AoDTheme.emblem("gem")
	var color := str(data["color"])
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96"><path d="M48 3 91 24V72L48 93 5 72V24Z" fill="#170f24" stroke="#d3ab78" stroke-width="3"/><path d="M48 10 84 28V68L48 86 12 68V28Z" fill="#30213e" stroke="'+color+'" stroke-width="2"/><g stroke="'+color+'" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round" fill="none">'
	for line in _glyph(str(data["fx"])):
		var d := ""
		for i in line.size():
			var p: Vector2 = line[i]
			d += ("M" if i==0 else "L")+"%.1f %.1f " % [48.+p.x*35.,48.+p.y*35.]
		svg += '<path d="'+d+'"/>'
	svg += '</g></svg>'
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK: return AoDTheme.emblem(str(data["faction"]))
	var tex := ImageTexture.create_from_image(image)
	_badge_cache[id] = tex
	return tex

static func play(vfx:AoDVFX,id:String,origin:Vector3,target_positions:Array,is_ex:bool) -> void:
	if not is_instance_valid(vfx) or vfx.get_child_count() >= 71: return
	var data := AoDCaptainData.get_captain(id)
	if data.is_empty(): return
	var style := str(data["fx"])
	var tint := Color(str(data["color"]))
	var idx := int(data["fx_index"])
	var count := mini(3,target_positions.size())
	var size := 1.32 if is_ex else .56
	var life := .93 if is_ex else .43
	# Persistent cached silhouette, animated once, never attached to heroes.
	var crest := MeshInstance3D.new()
	crest.mesh = mesh(style)
	crest.material_override = vfx._effect_material(tint.lightened(.28),1.35)
	crest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vfx.add_child(crest)
	crest.global_position = origin+Vector3.UP*.07
	crest.scale = Vector3.ONE*size*.28
	var spin := float((idx%5)-2)*.35
	var motion := idx%6
	var tween := vfx.create_tween().set_speed_scale(vfx.visual_speed)
	tween.tween_property(crest,"scale",Vector3.ONE*size,life*.32).set_ease(Tween.EASE_OUT)
	match motion:
		0: tween.parallel().tween_property(crest,"rotation:y",spin+PI*.28,life)
		1: tween.parallel().tween_property(crest,"position:y",crest.position.y+.34,life)
		2:
			tween.parallel().tween_property(crest,"rotation:y",-PI*.47+spin,life)
			tween.parallel().tween_property(crest,"rotation:x",.23,life*.8)
		3: tween.parallel().tween_property(crest,"rotation:y",PI*.60,life).set_trans(Tween.TRANS_CUBIC)
		4: tween.parallel().tween_property(crest,"position:y",crest.position.y+.21,life*.70)
		5:
			tween.parallel().tween_property(crest,"rotation:y",spin,life)
			tween.parallel().tween_property(crest,"rotation:z",-.20,life)
	tween.parallel().tween_property(crest,"transparency",1.,life).set_ease(Tween.EASE_IN)
	tween.tween_callback(crest.queue_free)
	if not is_ex: return
	# One distinct captain crest and a restrained, class-independent support
	# trail per affected position. Maximum 3 trails and 1 burst per EX.
	for i in count:
		if not target_positions[i] is Vector3: continue
		var target: Vector3 = target_positions[i]
		if target.distance_to(origin) < .08: continue
		match motion:
			0: vfx._energy_stream(origin+Vector3.UP*.5,target+Vector3.UP*.45,tint,.085,.28,.25,.52)
			1: vfx._energy_stream(origin+Vector3.UP*.86,target+Vector3.UP*.46,tint,.072,.60,.05,.58)
			2: vfx._energy_stream(origin+Vector3.UP*.44,target+Vector3.UP*.64,tint,.085,.12,-.24,.48)
			3: vfx._energy_stream(origin+Vector3.UP*.5,target+Vector3.UP*.45,tint,.070,.0,.0,.43)
			4: vfx._energy_stream(origin+Vector3.UP*.32,target+Vector3.UP*.65,tint,.10,.29,.14,.58)
			_: vfx._energy_stream(origin+Vector3.UP*.72,target+Vector3.UP*.50,tint,.080,.39,-.19,.53)
	vfx._spawn_burst(origin+Vector3.UP*.48,tint,8,2.0,.05,.48)
