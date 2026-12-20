class_name AoDYuraRig extends Node3D
## Original vertex-painted skinned character. Authoring coordinates are metres,
## +Z is the face. Mesh is cached by evolution; only the skeleton is per unit.
const TOON = preload("res://shaders/yura_toon.gdshader")
const BONES := [
	["hips",-1,Vector3(0,.87,0)],
	["spine",0,Vector3(0,.17,0)],
	["head",1,Vector3(0,.43,0)],
	["arm_r",1,Vector3(-.175,.294,0)],
	["forearm_r",3,Vector3(-.048,-.226,0)],
	["hand_r",4,Vector3(-.020,-.222,.015)],
	["arm_l",1,Vector3(.175,.294,0)],
	["forearm_l",6,Vector3(.048,-.226,0)],
	["hand_l",7,Vector3(.020,-.222,.015)],
	["thigh_r",0,Vector3(-.085,-.035,0)],
	["shin_r",9,Vector3(-.015,-.395,0)],
	["foot_r",10,Vector3(-.017,-.344,0)],
	["thigh_l",0,Vector3(.085,-.035,0)],
	["shin_l",12,Vector3(.015,-.395,0)],
	["foot_l",13,Vector3(.017,-.344,0)],
	["pony",2,Vector3(.055,.236,-.075)],
	["ponytip",15,Vector3(.115,-.20,-.13)],
	["cape",1,Vector3(0,.29,-.085)],
	["capetip",17,Vector3(0,-.43,-.12)],
]
const SKIN := Color("#efd1bc")
const SKIN_SHADE := Color("#c99082")
const RED := Color("#8c2338")
const RED_LIT := Color("#ba3e50")
const RED_DARK := Color("#48192a")
const DARK := Color("#292432")
const LEATHER := Color("#393044")
const METAL := Color("#99959f")
const SILVER := Color("#ddd3d0")
const GOLD := Color("#bfa17b")
const BLACK := Color("#16121d")
var skeleton: Skeleton3D
var mesh_instance: MeshInstance3D
var rank := 1
var eclipse := false
static var _meshes: Dictionary = {}
static var _material: ShaderMaterial
var _surface: SurfaceTool
var _bone := 0
var _color := Color.WHITE
var triangle_count := 0

func setup(star: int = 1, awakened: bool = false) -> void:
	rank = clampi(star,1,3)
	eclipse = awakened
	skeleton = Skeleton3D.new()
	skeleton.name = "YuraSkeleton"
	add_child(skeleton)
	for i in BONES.size():
		var b: Array = BONES[i]
		skeleton.add_bone(b[0])
		skeleton.set_bone_parent(i,b[1])
		skeleton.set_bone_rest(i,Transform3D(Basis.IDENTITY,b[2]))
	# Pose translations must be the rest translations, not zero.
	skeleton.reset_bone_poses()
	var skin := Skin.new()
	for i in BONES.size():
		skin.add_bind(i,skeleton.get_bone_global_rest(i).affine_inverse())
	var key := rank * 2 + int(eclipse)
	if not _meshes.has(key):
		_surface = SurfaceTool.new()
		_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_author()
		_meshes[key] = _surface.commit()
		_surface = null
	var mesh: ArrayMesh = _meshes[key]
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "YuraSkinnedMesh"
	mesh_instance.mesh = mesh
	mesh_instance.skin = skin
	mesh_instance.skeleton = NodePath("../YuraSkeleton")
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = TOON
	mesh_instance.material_override = _material
	# Painted floor still uses the existing contact shadow; no costly cascades
	# from this mesh onto an image with no physical receiver.
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)
	triangle_count = mesh.surface_get_array_len(0) / 3
	pose("idle",0.0,0.2,false,0.0)

func _part(bone: int, tint: Color) -> void:
	_bone = bone
	_color = tint

func _vertex(p: Vector3, n: Vector3) -> void:
	_surface.set_color(_color)
	_surface.set_normal(n.normalized())
	if _bone == 17:
		# Distributed skin through the cape hinge, preventing detached panels.
		var lower := smoothstep(.12, 1.15, 1.35 - p.y)
		_surface.set_bones(PackedInt32Array([17,18,0,0]))
		_surface.set_weights(PackedFloat32Array([1.0-lower,lower,0,0]))
	else:
		_surface.set_bones(PackedInt32Array([_bone,0,0,0]))
		_surface.set_weights(PackedFloat32Array([1,0,0,0]))
	_surface.add_vertex(p)

func _tri(a: Vector3,b: Vector3,c: Vector3,na: Vector3 = Vector3.ZERO,nb: Vector3 = Vector3.ZERO,nc: Vector3 = Vector3.ZERO) -> void:
	var normal := (b-a).cross(c-a).normalized()
	_vertex(a,normal if na == Vector3.ZERO else na)
	_vertex(c,normal if nc == Vector3.ZERO else nc)
	_vertex(b,normal if nb == Vector3.ZERO else nb)

# A hand-authored cross-section loft; sections are [height, halfwidth,
# halfdepth, center X, center Z]. Smooth normals, not separate primitive cubes.
func _loft(sections: Array, sides: int = 12) -> void:
	for j in range(sections.size()-1):
		var a: Array = sections[j]
		var b: Array = sections[j+1]
		for i in sides:
			var u := TAU*float(i)/sides
			var v := TAU*float(i+1)/sides
			var p := Vector3(a[3]+cos(u)*a[1],a[0],a[4]+sin(u)*a[2])
			var q := Vector3(a[3]+cos(v)*a[1],a[0],a[4]+sin(v)*a[2])
			var r := Vector3(b[3]+cos(v)*b[1],b[0],b[4]+sin(v)*b[2])
			var t := Vector3(b[3]+cos(u)*b[1],b[0],b[4]+sin(u)*b[2])
			var nu := Vector3(cos(u),0,sin(u))
			var nv := Vector3(cos(v),0,sin(v))
			_tri(p,t,r,nu,nu,nv)
			_tri(p,r,q,nu,nv,nv)

func _ellipsoid(center: Vector3,radius: Vector3,sides: int = 12,rings: int = 8) -> void:
	var sections := []
	for i in range(rings+1):
		var t := -PI*.5+PI*float(i)/rings
		sections.append([center.y+sin(t)*radius.y,maxf(.00015,cos(t)*radius.x),maxf(.00015,cos(t)*radius.z),center.x,center.z])
	_loft(sections,sides)

# Tapered sculpted locks, ornaments and weapons along a non-linear spine.
func _tube(points: Array,widths: Array,depth_ratio: float = .65,sides: int = 8,smooth: bool = false) -> void:
	var samples: Array = points
	var sizes: Array = widths
	if smooth and points.size() >= 3:
		samples = []
		sizes = []
		for j in range(points.size()-1):
			var p0: Vector3 = points[maxi(0,j-1)]
			var p1: Vector3 = points[j]
			var p2: Vector3 = points[j+1]
			var p3: Vector3 = points[mini(j+2,points.size()-1)]
			for k in 4:
				var t := float(k)/4.0
				samples.append(p1.cubic_interpolate(p2,p0,p3,t))
				sizes.append(lerpf(widths[j],widths[j+1],t))
		samples.append(points[-1])
		sizes.append(widths[-1])
	var frames: Array[Vector3] = []
	var depths: Array[Vector3] = []
	for j in samples.size():
		var dir: Vector3 = (samples[mini(j+1,samples.size()-1)]-samples[maxi(j-1,0)]).normalized()
		var cross := dir.cross(Vector3.BACK).normalized()
		if cross.length_squared() < .01:
			cross = Vector3.RIGHT
		frames.append(cross)
		depths.append(cross.cross(dir).normalized())
	for j in range(samples.size()-1):
		var p: Vector3 = samples[j]
		var q: Vector3 = samples[j+1]
		for i in sides:
			var u := TAU*float(i)/sides
			var v := TAU*float(i+1)/sides
			var n1 := (frames[j]*cos(u)+depths[j]*sin(u)).normalized()
			var n2 := (frames[j]*cos(v)+depths[j]*sin(v)).normalized()
			var n3 := (frames[j+1]*cos(u)+depths[j+1]*sin(u)).normalized()
			var n4 := (frames[j+1]*cos(v)+depths[j+1]*sin(v)).normalized()
			var a := frames[j]*cos(u)+depths[j]*sin(u)*depth_ratio
			var b := frames[j]*cos(v)+depths[j]*sin(v)*depth_ratio
			var c := frames[j+1]*cos(u)+depths[j+1]*sin(u)*depth_ratio
			var d := frames[j+1]*cos(v)+depths[j+1]*sin(v)*depth_ratio
			_tri(p+a*sizes[j],q+c*sizes[j+1],q+d*sizes[j+1],n1,n3,n4)
			_tri(p+a*sizes[j],q+d*sizes[j+1],p+b*sizes[j],n1,n4,n2)

func _patch(points: Array,thickness: float = .004) -> void:
	# Thin but solid curved armor/cloth plaques with a closed perimeter.
	var c := Vector3.ZERO
	for p in points:
		c += p
	c /= points.size()
	var normal := Vector3.BACK
	for i in points.size():
		var a: Vector3 = points[i]
		var b: Vector3 = points[(i+1)%points.size()]
		_tri(c,a,b,normal,normal,normal)
		_tri(c-Vector3(0,0,thickness),b-Vector3(0,0,thickness),a-Vector3(0,0,thickness),-normal,-normal,-normal)
		_tri(a,b,b-Vector3(0,0,thickness))
		_tri(a,b-Vector3(0,0,thickness),a-Vector3(0,0,thickness))

func _line(points: Array,radius: float) -> void:
	var widths := []
	for i in points.size():
		widths.append(radius)
	_tube(points,widths,.8,6)

func _author() -> void:
	var accent := Color("#d74462") if eclipse else (Color("#b98bca") if rank == 3 else RED)
	var trim := Color("#f9d5a0") if rank >= 2 or eclipse else GOLD
	# Fitted dark bodice, anatomically tapered waist and hips.
	_part(0,DARK)
	_loft([[.755,.105,.065,0,0],[.81,.154,.091,0,0],[.89,.145,.088,0,0],[.97,.109,.074,0,0],[1.055,.103,.068,0,0]],16)
	_part(1,LEATHER)
	_loft([[1.015,.105,.075,0,0],[1.09,.115,.08,0,0],[1.20,.141,.093,0,.008],[1.29,.157,.094,0,.012],[1.36,.166,.071,0,0],[1.40,.066,.047,0,0]],16)
	_part(1,SKIN)
	_loft([[1.36,.098,.048,0,.015],[1.417,.050,.044,0,0],[1.49,.045,.042,0,0]],12)
	# Porcelain chest plates and pointed corset decorative seams.
	for side in [-1,1]:
		var x: float = side
		_part(1,SILVER)
		_patch([Vector3(x*.009,1.252,.105),Vector3(x*.051,1.308,.105),Vector3(x*.138,1.287,.077),Vector3(x*.135,1.224,.088),Vector3(x*.065,1.205,.112),Vector3(x*.009,1.23,.10)],.015)
		_part(1,trim)
		_line([Vector3(x*.011,1.25,.111),Vector3(x*.055,1.31,.113),Vector3(x*.14,1.289,.082)],.007)
		_line([Vector3(x*.12,1.206,.089),Vector3(x*.076,1.117,.086),Vector3(x*.083,1.04,.08)],.006)
		_part(0,trim)
		_line([Vector3(x*.078,1.038,.077),Vector3(x*.115,.957,.077),Vector3(x*.145,.89,.092)],.006)
	# Fine lacing and central diamond motif on the fitted cuirass.
	for i in 4:
		var h := 1.075 + i*.036
		_part(1,trim.darkened(.12))
		_line([Vector3(-.023,h,.087),Vector3(.023,h+.026,.089)],.0035)
		_line([Vector3(.023,h,.087),Vector3(-.023,h+.026,.089)],.0035)
	_part(1,trim)
	_patch([Vector3(0,1.258,.118),Vector3(.013,1.234,.119),Vector3(0,1.213,.121),Vector3(-.013,1.234,.119)],.003)
	_part(1,accent)
	_ellipsoid(Vector3(0,1.236,.124),Vector3(.007,.011,.004),8,5)
	# Choker, gold brooch and red belt.
	_part(1,BLACK)
	_loft([[1.433,.05,.048,0,0],[1.455,.052,.048,0,0],[1.478,.049,.047,0,0]],12)
	_part(1,trim)
	_ellipsoid(Vector3(0,1.443,.05),Vector3(.020,.023,.008),10,5)
	_part(0,RED_DARK)
	_loft([[.876,.151,.094,0,0],[.905,.158,.094,0,0],[.928,.141,.084,0,0]],16)
	_part(0,trim)
	_patch([Vector3(0,.939,.101),Vector3(.033,.915,.104),Vector3(0,.882,.102),Vector3(-.033,.915,.104)])
	_part(0,accent)
	_ellipsoid(Vector3(0,.911,.106),Vector3(.015,.02,.009),8,5)
	# Layered pointed tabards, embroidered side panels and split red lining.
	for side in [-1,1]:
		var x: float = side
		_part(0,RED_DARK)
		_patch([Vector3(x*.012,.89,.095),Vector3(x*.092,.88,.092),Vector3(x*.113,.64,.073),Vector3(x*.018,.39,.055),Vector3(x*.037,.70,.098)],.012)
		_part(0,accent)
		_patch([Vector3(x*.007,.887,.105),Vector3(x*.048,.865,.104),Vector3(x*.057,.61,.086),Vector3(x*.012,.45,.065)],.008)
		_part(0,DARK)
		_patch([Vector3(x*.103,.91,.075),Vector3(x*.154,.86,.059),Vector3(x*.20,.68,-.01),Vector3(x*.17,.43,-.035),Vector3(x*.10,.69,.044)],.018)
		_part(0,trim)
		_line([Vector3(x*.15,.86,.07),Vector3(x*.204,.68,.001),Vector3(x*.17,.43,-.026)],.006)
	# Adult-proportioned limbs, thigh-high stockings, segmented engraved boots.
	for side in [-1,1]:
		var x: float = side
		var thigh := 9 if side == -1 else 12
		var shin := thigh+1
		var foot := thigh+2
		_part(thigh,SKIN)
		_loft([[.655,.061,.056,x*.095,0],[.74,.078,.072,x*.088,0],[.835,.074,.067,x*.085,0],[.86,.05,.05,x*.085,0]],14)
		_part(thigh,LEATHER)
		_loft([[.426,.047,.046,x*.10,0],[.52,.055,.052,x*.098,0],[.64,.065,.058,x*.094,0],[.69,.067,.061,x*.092,0]],14)
		_part(thigh,BLACK)
		_loft([[.663,.068,.063,x*.093,0],[.695,.067,.062,x*.092,0]],14)
		_part(shin,DARK)
		_loft([[.093,.043,.042,x*.117,-.005],[.18,.057,.051,x*.114,-.003],[.28,.060,.052,x*.107,0],[.4,.047,.047,x*.10,0],[.45,.045,.044,x*.10,0]],14)
		_part(shin,METAL)
		_patch([Vector3(x*.1,.442,.052),Vector3(x*.143,.385,.051),Vector3(x*.136,.24,.059),Vector3(x*.116,.13,.055),Vector3(x*.077,.244,.059),Vector3(x*.06,.385,.051)],.009)
		_part(shin,trim)
		_line([Vector3(x*.06,.38,.056),Vector3(x*.1,.33,.062),Vector3(x*.145,.38,.054)],.007)
		_line([Vector3(x*.08,.24,.064),Vector3(x*.119,.15,.06),Vector3(x*.14,.24,.063)],.006)
		_part(foot,BLACK)
		_loft([[.015,.057,.098,x*.118,.048],[.048,.059,.10,x*.118,.047],[.085,.049,.07,x*.118,.022],[.125,.041,.044,x*.117,0]],12)
		_part(foot,trim)
		_patch([Vector3(x*.07,.06,.12),Vector3(x*.117,.12,.071),Vector3(x*.166,.06,.12),Vector3(x*.117,.042,.153)],.008)
		# Gloves and articulated arm armor.
		var arm := 3 if side == -1 else 6
		var fore := arm+1
		var hand := arm+2
		_part(arm,SKIN)
		_loft([[1.115,.035,.035,x*.222,0],[1.205,.048,.044,x*.20,0],[1.29,.057,.051,x*.181,0],[1.365,.043,.043,x*.176,0]],12)
		_part(arm,DARK)
		_ellipsoid(Vector3(x*.187,1.312,-.006),Vector3(.073,.072,.066),12,7)
		_part(arm,METAL)
		_patch([Vector3(x*.148,1.353,.045),Vector3(x*.205,1.386,.026),Vector3(x*.264,1.317,.032),Vector3(x*.227,1.256,.053),Vector3(x*.174,1.295,.06)],.012)
		_part(arm,trim)
		_line([Vector3(x*.15,1.353,.05),Vector3(x*.207,1.393,.032),Vector3(x*.26,1.32,.039)],.006)
		_part(fore,LEATHER)
		_loft([[.895,.028,.030,x*.243,.013],[.965,.043,.040,x*.237,.005],[1.055,.043,.041,x*.225,0],[1.12,.035,.035,x*.222,0]],12)
		_part(fore,METAL)
		_patch([Vector3(x*.196,1.085,.04),Vector3(x*.255,1.105,.04),Vector3(x*.277,.982,.042),Vector3(x*.241,.915,.04),Vector3(x*.206,.982,.043)])
		_part(fore,trim)
		_line([Vector3(x*.197,1.08,.048),Vector3(x*.237,1.02,.049),Vector3(x*.274,.985,.045)],.006)
		_part(hand,BLACK)
		_ellipsoid(Vector3(x*.245,.87,.023),Vector3(.034,.054,.028),12,6)
		_part(hand,trim)
		_ellipsoid(Vector3(x*.245,.88,.047),Vector3(.024,.025,.009),8,5)
	# A continuous floor-length mantle, with a red lining and weighted folds.
	# No isolated stiff triangular plaques or gaps between cape bones.
	_build_cape(trim, accent)
	# Face, jaw sculpt and actual eyes/brows, not an untextured sphere.
	_part(2,SKIN)
	_loft([[1.476,.023,.031,0,.021],[1.501,.054,.055,0,.014],[1.55,.076,.069,0,.004],[1.61,.090,.078,0,0],[1.675,.087,.076,0,-.002],[1.72,.060,.064,0,-.007],[1.749,.002,.002,0,-.007]],20)
	for side in [-1,1]:
		var x: float = side
		_part(2,SKIN_SHADE)
		_ellipsoid(Vector3(x*.084,1.571,-.006),Vector3(.018,.03,.014),10,6)
		_part(2,trim)
		_ellipsoid(Vector3(x*.09,1.544,.006),Vector3(.008,.012,.007),8,5)
		var eye_y := 1.612
		_part(2,BLACK)
		_patch([Vector3(x*.009,eye_y,.08),Vector3(x*.033,eye_y+.018,.079),Vector3(x*.068,eye_y+.015,.061),Vector3(x*.075,eye_y,.056),Vector3(x*.055,eye_y-.012,.071),Vector3(x*.025,eye_y-.012,.083)],.001)
		_part(2,Color("#f3e4e8"))
		_patch([Vector3(x*.017,eye_y,.082),Vector3(x*.035,eye_y+.011,.083),Vector3(x*.067,eye_y+.009,.064),Vector3(x*.054,eye_y-.007,.074),Vector3(x*.026,eye_y-.007,.085)],.001)
		_part(2,Color("#9b2346"))
		_ellipsoid(Vector3(x*.043,eye_y+.001,.079),Vector3(.011,.014,.006),10,5)
		_part(2,BLACK)
		_ellipsoid(Vector3(x*.043,eye_y+.002,.084),Vector3(.004,.009,.002),8,5)
		_part(2,Color.WHITE)
		_ellipsoid(Vector3(x*.040,eye_y+.007,.086),Vector3(.004,.004,.002),8,4)
		_part(2,RED_DARK)
		_line([Vector3(x*.019,1.639,.079),Vector3(x*.043,1.644,.075),Vector3(x*.067,1.641,.061)],.004)
	_part(2,SKIN)
	_ellipsoid(Vector3(0,1.58,.079),Vector3(.012,.024,.014),10,5)
	_part(2,Color("#ab6570"))
	_line([Vector3(-.015,1.534,.071),Vector3(0,1.532,.075),Vector3(.015,1.534,.071)],.0025)
	# Hair mass and sculpted separate swept locks; asymmetric ivory fringe.
	_part(2,RED_DARK)
	_loft([[1.545,.076,.064,0,-.041],[1.61,.099,.083,0,-.022],[1.68,.10,.095,0,-.012],[1.733,.079,.075,0,-.013],[1.763,.035,.039,.015,-.018],[1.775,.001,.001,.015,-.018]],18)
	for i in 7:
		var x := -.083+i*.026
		var end := 1.665 - .064*pow(absf(x)/.09,2.2)
		_part(2,Color("#e1d9da") if i<2 else (RED_LIT if i%2==0 else RED))
		_tube([Vector3(x*.46+.012,1.745,-.006),Vector3(x*.8,1.71,.063),Vector3(x,1.681,.09),Vector3(x-.012,end,.088)],[.022,.026,.017,.001],.55,8,true)
	# Long side locks and ponytail tied with a gold clasp.
	for side in [-1,1]:
		var x: float = side
		_part(2,RED if side==1 else RED_DARK)
		_tube([Vector3(x*.078,1.70,.015),Vector3(x*.105,1.62,.028),Vector3(x*.102,1.52,.03),Vector3(x*.077,1.45,.049)],[.030,.027,.02,.001],.66,8,true)
	_part(15,trim)
	_ellipsoid(Vector3(.06,1.72,-.083),Vector3(.05,.036,.053),12,6)
	for i in 5:
		var f := (i-2.0)*.022
		_part(15,RED_LIT if i%2==0 else RED)
		_tube([Vector3(.05+f,1.735,-.095),Vector3(.11+f,1.81,-.145),Vector3(.21+f,1.72,-.22),Vector3(.17+f,1.52,-.257)],[.031,.044,.043,.034],.7,8,true)
		_part(16,RED if i%2==0 else RED_DARK)
		_tube([Vector3(.17+f,1.52,-.257),Vector3(.24+f,1.32,-.26),Vector3(.32+f,1.20,-.19),Vector3(.28+f,1.105,-.12)],[.034,.036,.024,.001],.66,8,true)
	# Curved lunar sword: guard, hand-grip, ridge and red fuller.
	var hand_pos := Vector3(-.245,.866,.025)
	_part(5,BLACK)
	_tube([hand_pos+Vector3(.022,.085,0),hand_pos-Vector3(.029,.09,0)],[.020,.020],1,10)
	_part(5,trim)
	_tube([hand_pos+Vector3(-.105,-.047,0),hand_pos+Vector3(-.078,-.107,0),hand_pos+Vector3(.02,-.117,0),hand_pos+Vector3(.061,-.063,0)],[.012,.015,.015,.012],.9,8)
	var length := 1.12 if eclipse else (1.0 if rank==3 else .88)
	var a := hand_pos+Vector3(-.043,-.12,0)
	var b := a+Vector3(-.23,-.34,0)*length
	var c := a+Vector3(-.48,-.62,0)*length
	var d := a+Vector3(-.66,-.71,.015)*length
	_part(5,SILVER.lightened(.1) if eclipse else SILVER)
	_tube([a,b,c,d],[.037,.043,.024,.0007],.25,4)
	_part(5,accent.lightened(.20))
	_tube([a+Vector3(0,0,.007),b+Vector3(0,0,.009),c+Vector3(0,0,.005),d],[.018,.022,.011,.0004],.23,4)
	# Actual added armor on evolution, not just a recolor.
	if rank >= 2 or eclipse:
		for side in [-1,1]:
			var x: float = side
			_part(3 if side==-1 else 6,trim)
			_patch([Vector3(x*.16,1.33,.065),Vector3(x*.208,1.425,.018),Vector3(x*.279,1.35,.029),Vector3(x*.241,1.315,.067)])
			_part(0,trim)
			_patch([Vector3(x*.12,.90,.09),Vector3(x*.185,.83,.055),Vector3(x*.20,.75,.022),Vector3(x*.14,.79,.084)])
	if rank==3 or eclipse:
		_part(2,trim)
		_tube([Vector3(-.078,1.685,.06),Vector3(-.041,1.711,.087),Vector3(0,1.686,.102),Vector3(.046,1.715,.08),Vector3(.084,1.69,.058)],[.008,.012,.008,.011,.007],.7,6)
		_part(2,accent.lightened(.30))
		_ellipsoid(Vector3(0,1.69,.104),Vector3(.016,.022,.008),10,5)
	if eclipse:
		# Eclipse mantle: ruby crystal spikes on the pauldrons, longer blade.
		for side in [-1,1]:
			var x: float=side
			_part(3 if side==-1 else 6,Color("#e85c82"))
			_tube([Vector3(x*.218,1.36,-.006),Vector3(x*.295,1.43,-.01),Vector3(x*.31,1.51,-.026)],[.036,.026,.001],.65,5)

func _cape_point(u: float, t: float, inside: bool = false) -> Vector3:
	t = clampf(t,0.0,1.0)
	var flare := lerpf(.145, .37 if eclipse else .31, pow(t,.78))
	var hem := .10 + .12 * pow(absf(u),1.5)
	var y := lerpf(1.34,hem,t)
	var fold := sin(u*PI*3.4 + t*1.1)*(.009+.022*t)
	var z := -.083 - .30 * pow(t,.72) + .08*u*u + fold
	return Vector3(u*flare + .035*t, y, z+(.008 if inside else 0.0))

func _build_cape(trim: Color, accent: Color) -> void:
	var rows := 16
	var cols := 24
	for lining in [false,true]:
		for j in rows:
			var t0 := float(j)/rows
			var t1 := float(j+1)/rows
			for i in cols:
				var u0 := -1.0 + 2.0*float(i)/cols
				var u1 := -1.0 + 2.0*float(i+1)/cols
				var a := _cape_point(u0,t0,lining)
				var b := _cape_point(u1,t0,lining)
				var c := _cape_point(u1,t1,lining)
				var d := _cape_point(u0,t1,lining)
				var hem := i==0 or i==cols-1 or j==rows-1
				var fabric := accent.darkened(.22) if lining else Color("#321d34")
				_part(17,trim.darkened(.18) if hem else fabric)
				# Smooth neighboring folds; lining has the reverse normal.
				var sign_n := 1.0 if lining else -1.0
				var n0 := (_cape_point(u0+.012,t0,lining)-_cape_point(u0-.012,t0,lining)).cross(_cape_point(u0,t0+.005,lining)-_cape_point(u0,t0-.005,lining) if t0>.005 else _cape_point(u0,t0+.005,lining)-a).normalized()*sign_n
				var n1 := (_cape_point(u1+.012,t1,lining)-_cape_point(u1-.012,t1,lining)).cross(_cape_point(u1,t1+.005,lining)-_cape_point(u1,t1-.005,lining)).normalized()*sign_n
				_tri(a,b,c,n0,n0,n1)
				_tri(a,c,d,n0,n1,n1)

func _rot(i: int,x: float=0.0,y: float=0.0,z: float=0.0) -> void:
	skeleton.set_bone_pose_rotation(i,Quaternion.from_euler(Vector3(x,y,z)))

func pose(state: String,state_time: float,clock: float,moving: bool,facing: float) -> void:
	if skeleton == null:
		return
	rotation.y = facing
	rotation.z = 0
	position = Vector3.ZERO
	var walk := sin(clock*10.0) if moving else 0.0
	var step := cos(clock*10.0) if moving else 0.0
	var breath := sin(clock*2.5)
	var attack := sin(clampf(state_time/.42,0,1)*PI) if state=="attack" else 0.0
	var cast := sin(clampf(state_time/.60,0,1)*PI) if state=="cast" else 0.0
	var awaken := sin(clampf(state_time/.95,0,1)*PI) if state=="awaken" else 0.0
	var hurt := sin(clampf(state_time/.24,0,1)*PI) if state=="hurt" else 0.0
	_rot(0,.025*walk,0,.018*breath)
	_rot(1,.06*walk-.15*hurt,.10*walk-.48*attack,.025*breath+.20*attack)
	_rot(2,-.035*breath,.13*attack,-.04*hurt)
	_rot(3,-.18*walk-1.15*attack-.78*cast,-.35*attack,-.12-.95*attack-.33*cast-.6*awaken)
	_rot(4,-.06-.8*attack-.6*cast,0,-.06-.27*attack)
	_rot(5,0,.25*attack,-.30*attack)
	_rot(6,.18*walk-.55*cast,0,.09+.50*cast+.65*awaken)
	_rot(7,-.12-.40*cast,0,.08)
	_rot(8)
	_rot(9,.50*walk,0,-.065)
	_rot(10,maxf(0.0,-step)*.42,0)
	_rot(11,-.18*walk)
	_rot(12,-.50*walk,0,.065)
	_rot(13,maxf(0.0,step)*.42,0)
	_rot(14,.18*walk)
	_rot(15,.10*breath+.10*walk,.12*sin(clock*3.1),.08*walk+.08*attack)
	_rot(16,.16*sin(clock*3.0),.12*walk,.12*breath)
	_rot(17,-.08-.20*absf(walk)-.19*attack,.025*breath,.035*breath)
	_rot(18,-.16*absf(walk)-.07*cast,.08*walk,.075*sin(clock*3.2))
	position.y = .025*absf(walk)+.033*cast+.03*awaken
	if state == "death":
		var t := clampf(state_time/.72,0,1)
		rotation.z = -.5*PI*t
		position.y = .04*t
		_rot(3,-.4*t,0,-.3*t)
		_rot(6,.2*t,0,.3*t)
