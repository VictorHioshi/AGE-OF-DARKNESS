class_name AoDLunarWardrobe
extends RefCounted
## Eight original lunar silhouettes fitted in the inherited skeleton's rest space.
## Every wardrobe mesh is bound to the actual articulated joint with BoneAttachment3D.
## No original GLB, facial topology, animation track or combat logic is changed.

static var _mesh_cache: Dictionary = {}

const IDS := ["selkara","neir","luneth","aelune","vespara","lyrion","silvara","noctil"]
# Midnight textile, enamel, polished metal, living gemstone, leather, hair, hair highlight.
const PALETTES := {
	"selkara":["#23335e","#727ed1","#c2dae9","#b1e9ff","#111b34","#cbd1f0","#f2edff"],
	"neir":["#1a384d","#396780","#d0e0df","#68dada","#0c222a","#223541","#7098a4"],
	"luneth":["#334e71","#7eacbd","#dce9e4","#91eafa","#1d2b41","#b5bbb7","#e8f7f0"],
	"aelune":["#342c68","#6053a6","#e5d7f0","#ab8fff","#17152e","#7465a1","#c5b9f1"],
	"vespara":["#34234c","#714f8d","#e1c7de","#d8b4ff","#1a132c","#362a4e","#8a6fad"],
	"lyrion":["#263b87","#537ebb","#dce9ef","#80c8ff","#182a43","#577ca0","#c6dcf2"],
	"silvara":["#3b5471","#88a5b7","#e7e6d7","#b7f4e4","#1c2831","#c2bcaa","#f6f2dc"],
	"noctil":["#19263e","#445987","#adc5ed","#858cff","#0e1628","#222b4c","#6978aa"]
}

static func supports(id: String) -> bool:
	return id in IDS

static func apply(rig) -> bool:
	if not supports(str(rig.identity)) or rig.skeleton == null:
		return false
	if rig.skeleton.has_meta("lunar_wardrobe_ready"):
		return true
	var key := "%s:%d:%d" % [str(rig.identity),int(rig.rank),int(bool(rig.eclipse))]
	# Hide only the inherited costume pieces being replaced. Underlayers, hands,
	# facial parts and footwear remain the fitted, skinned original.
	_hide_old(rig.model)
	_tone_base(rig.model,PALETTES[rig.identity])
	if _mesh_cache.has(key):
		_attach(rig.skeleton,_mesh_cache[key])
		rig.skeleton.set_meta("lunar_wardrobe_ready",str(rig.identity))
		return true
	var t := Tailor.new(rig.skeleton, PALETTES[rig.identity])
	var id := str(rig.identity)
	match id:
		"selkara": _selkara(t)
		"neir": _neir(t)
		"luneth": _luneth(t)
		"aelune": _aelune(t)
		"vespara": _vespara(t)
		"lyrion": _lyrion(t)
		"silvara": _silvara(t)
		"noctil": _noctil(t)
	_limb_armor(t,id)
	if int(rig.rank) >= 2 or bool(rig.eclipse):
		_evolve(t,id,2)
	if int(rig.rank) >= 3 or bool(rig.eclipse):
		_evolve(t,id,3)
	var meshes := t.finish()
	_mesh_cache[key]=meshes
	_attach(rig.skeleton,meshes)
	rig.skeleton.set_meta("lunar_wardrobe_ready",str(rig.identity))
	return true

static func _attach(skeleton: Skeleton3D, meshes: Dictionary) -> void:
	for bone in meshes:
		if skeleton.find_bone(bone) < 0:
			continue
		var attachment := BoneAttachment3D.new()
		attachment.name = "LunarWardrobe_"+str(bone)
		attachment.bone_name = str(bone)
		skeleton.add_child(attachment)
		var mi := MeshInstance3D.new()
		mi.name="Tailored_"+str(bone)
		mi.mesh=meshes[bone]
		attachment.add_child(mi)

static func _hide_old(node: Node) -> void:
	if node is MeshInstance3D:
		var n := str(node.name)
		if n.begins_with("Weapon") or n.begins_with("Hair") or n.begins_with("Ranger_Hood") or n.begins_with("Cape") or n.begins_with("Eclipse_Cape") or n.begins_with("Coat_") or n.begins_with("Armor_Lamellar") or n.begins_with("Evolution_Pauldron") or n.begins_with("Ranger_Pauldron") or n.begins_with("Yura_Shoulder") or n.begins_with("Yura_Embroidered") or n.begins_with("Yura_Filigree") or n.begins_with("Yura_Gilded_Boot"):
			(node as MeshInstance3D).visible = false
	for child in node.get_children():
		_hide_old(child)

# The imported underclothes remain skin-weighted. Match the unique costume
# family instead of leaving white generic boots, old gold belts or red fabrics.
# Face, skin and all facial textures are explicitly untouched.
static func _tone_base(node: Node, palette: Array) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var part := str(mi.name).to_lower()
		if mi.mesh != null and mi.visible and not ("face" in part or "skin" in part):
			for i in range(mi.mesh.get_surface_count()):
				var original := mi.get_active_material(i) as StandardMaterial3D
				if original==null:
					continue
				var name:=str(original.resource_name).to_lower()
				if "skin" in name or "face" in name or "eye" in name:
					continue
				var m:=original.duplicate() as StandardMaterial3D
				var tone:=Color(palette[0]).lightened(.09)
				if "bracer" in part or "feet" in part or "armor" in part or "forged" in name:
					tone=Color(palette[1]).darkened(.24)
				if "belt" in part or "edge" in name or "embroidery" in name or "gold" in name:
					tone=Color(palette[2]).darkened(.35)
				if "lining" in name:
					tone=Color(palette[1]).darkened(.19)
				if m.albedo_texture==null:
					m.albedo_color=tone
				else:
					# Preserve painted fabric detail on the source Yura underlayer.
					m.albedo_color=Color("#b8cde8").lerp(tone,.32)
				m.emission_enabled=false
				mi.set_surface_override_material(i,m)
	for child in node.get_children():
		_tone_base(child,palette)

# All positions below are authored around the rig's global REST bones. The
# Tailor converts them to joint local space before creating each ArrayMesh.
class Tailor:
	var skeleton: Skeleton3D
	var mats: Array[StandardMaterial3D] = []
	var colors: Array[Color] = []
	var builders: Dictionary = {}
	var rests: Dictionary = {}
	func _init(sk: Skeleton3D, palette: Array) -> void:
		skeleton = sk
		for i in range(palette.size()):
			var color:=Color(palette[i])
			# Toon lights multiply pale colors. Keep silver and magic accents
			# controlled instead of flat blown-out white in GL Compatibility.
			colors.append(color.darkened(.20 if i in [2,3,6] else .075))
		# Two surfaces per joint at most: solid vertex-colored tailoring and
		# emissive gemstones. Identical hero/rank meshes are shared across units.
		for i in range(2):
			var m := StandardMaterial3D.new()
			m.albedo_color = Color.WHITE
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = .80
			if i == 1:
				m.emission_enabled = true
				m.emission = colors[3]
				m.emission_energy_multiplier = .22
			mats.append(m)
	func rest(bone: String) -> Vector3:
		return _rest(bone).origin
	func _rest(bone: String) -> Transform3D:
		if not rests.has(bone):
			var i := skeleton.find_bone(bone)
			rests[bone] = skeleton.get_bone_global_rest(i) if i >= 0 else Transform3D.IDENTITY
		return rests[bone]
	func tri(bone: String, color: int, a: Vector3, b: Vector3, c: Vector3) -> void:
		var inverse := _rest(bone).affine_inverse()
		var pa := inverse * a
		var pb := inverse * b
		var pc := inverse * c
		var norm := (pb-pa).cross(pc-pa)
		if norm.length_squared() < 0.000000000001:
			return
		norm = norm.normalized()
		if not builders.has(bone):
			builders[bone] = {}
		var by_color: Dictionary = builders[bone]
		var group := 1 if color == 3 else 0
		if not by_color.has(group):
			var new_tool := SurfaceTool.new()
			new_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			new_tool.set_material(mats[group])
			by_color[group] = new_tool
		var tool: SurfaceTool = by_color[group]
		# Clockwise winding in Godot, explicit outward normals.
		for p in [pa,pc,pb]:
			tool.set_normal(norm)
			tool.set_color(colors[color])
			tool.add_vertex(p)
	func quad(bone: String, color: int, a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
		tri(bone,color,a,b,c)
		tri(bone,color,a,c,d)
	func plate(bone: String, center: Vector3, outline: Array, sx: Vector3, sy: Vector3, thickness: float, enamel: int = 1, edge: int = 2, lip: float = .82) -> void:
		# Beveled breastplates, shields, gemstones, and book covers. Concave
		# star outlines are intentionally radial around their origin.
		var normal := sx.cross(sy).normalized()
		if outline.size() < 3:
			return
		var outer: Array[Vector3] = []
		var inner: Array[Vector3] = []
		var back: Array[Vector3] = []
		for p in outline:
			var v: Vector3 = sx*float(p.x)+sy*float(p.y)
			outer.append(center+v)
			inner.append(center+v*lip+normal*thickness*.66)
			back.append(center+v-normal*thickness*.7)
		for i in range(outline.size()):
			var j := (i+1)%outline.size()
			tri(bone,enamel,center+normal*thickness,inner[i],inner[j])
			quad(bone,edge,outer[i],outer[j],inner[j],inner[i])
			quad(bone,enamel,back[j],back[i],outer[i],outer[j])
			tri(bone,enamel,center-normal*thickness*.7,back[j],back[i])
	func tube(bone: String, points: Array, radii: Array, color: int, flatten: float = 1.0, segments: int = 8, axis_hint: Vector3 = Vector3.FORWARD) -> void:
		var rings: Array = []
		for i in range(points.size()):
			var p: Vector3 = points[i]
			var direction: Vector3 = (points[mini(i+1,points.size()-1)] as Vector3)-(points[maxi(i-1,0)] as Vector3)
			if direction.length_squared() < .000001:
				direction=Vector3.UP
			direction=direction.normalized()
			var side := direction.cross(axis_hint)
			if side.length_squared() < .001:
				side=direction.cross(Vector3.UP)
			if side.length_squared() < .001:
				side=Vector3.RIGHT
			side=side.normalized()
			var depth := direction.cross(side).normalized()
			var ring: Array[Vector3] = []
			for j in range(segments):
				var a := TAU*float(j)/segments
				ring.append(p + float(radii[i])*(side*cos(a)+depth*sin(a)*flatten))
			rings.append(ring)
		for i in range(rings.size()-1):
			for j in range(segments):
				var n := (j+1)%segments
				quad(bone,color,rings[i][j],rings[i][n],rings[i+1][n],rings[i+1][j])
		for j in range(segments):
			var n := (j+1)%segments
			tri(bone,color,points[0],rings[0][n],rings[0][j])
			tri(bone,color,points[-1],rings[-1][j],rings[-1][n])
	func jewel(bone: String, center: Vector3, size: Vector2, sx: Vector3=Vector3.RIGHT, sy: Vector3=Vector3.UP) -> void:
		plate(bone,center,[Vector2(0,-size.y),Vector2(size.x,0),Vector2(0,size.y),Vector2(-size.x,0)],sx,sy,.014,3,2,.76)
	func crescent(bone: String, center: Vector3, radius: float, sx: Vector3, sy: Vector3, color: int=2, start: float=-2.36, sweep: float=4.72, width: float=.34) -> void:
		# A tapered, solid bevel crescent, not a halo decal.
		var norm := sx.cross(sy).normalized()
		var last_out := Vector3.ZERO
		var last_in := Vector3.ZERO
		for i in range(15):
			var t := float(i)/14
			var a := start+sweep*t
			var rad := sx*cos(a)+sy*sin(a)
			var outer := center + rad*radius
			var inner := center + rad*radius*(1.-width*pow(sin(PI*t), .75))
			if i>0:
				quad(bone,color,last_out+norm*.006,outer+norm*.006,inner+norm*.006,last_in+norm*.006)
				quad(bone,color,last_in-norm*.006,inner-norm*.006,outer-norm*.006,last_out-norm*.006)
				quad(bone,1,last_out-norm*.006,outer-norm*.006,outer+norm*.006,last_out+norm*.006)
				quad(bone,1,last_in+norm*.006,inner+norm*.006,inner-norm*.006,last_in-norm*.006)
			last_out=outer
			last_in=inner
	func finish() -> Dictionary:
		var meshes: Dictionary = {}
		for bone in builders:
			if skeleton.find_bone(bone) < 0:
				continue
			var mesh := ArrayMesh.new()
			for c in builders[bone]:
				var tool: SurfaceTool = builders[bone][c]
				tool.commit(mesh)
			meshes[bone]=mesh
		return meshes

static func _chest(t: Tailor, outline: Array, width: float, enamel: int=1) -> void:
	var h := t.rest("spine_03")
	var scaled := []
	for p in outline:
		scaled.append(Vector2(p.x*width,p.y))
	var c := Vector3(0,h.y+.014,.095)
	t.plate("spine_03",c,scaled,Vector3.RIGHT,Vector3.UP,.05,enamel,2)
	t.jewel("spine_03",c+Vector3(0,.047,.051),Vector2(.024,.038))
	# Clasp around collar, rest-fit above the plate.
	t.tube("spine_03",[Vector3(-width*.58,h.y+.16,.065),Vector3(-.04,h.y+.151,.104),Vector3(.04,h.y+.151,.104),Vector3(width*.58,h.y+.16,.065)],[.009,.011,.011,.009],2)
static func _shoulder(t: Tailor, side: int, broad: float, layers: int, style: int=0) -> void:
	var bone := "upperarm_l" if side>0 else "upperarm_r"
	var h := t.rest(bone)
	for i in range(layers):
		var q := float(i)
		var c := h+Vector3(side*(.055+.045*q),.042-.033*q,-.006)
		var sh := broad*(1.-q*.13)
		var shape := [Vector2(-.08,-.048),Vector2(-.067,.07),Vector2(.004,.115+float(style)*.024),Vector2(sh,.045),Vector2(sh*.82,-.051),Vector2(.015,-.07)]
		if style==1:
			shape=[Vector2(-.065,-.046),Vector2(-.045,.077),Vector2(sh,.125),Vector2(sh*.84,-.01),Vector2(sh*.44,-.076)]
		t.plate(bone,c,shape,Vector3.RIGHT*side,Vector3.UP,.034,1 if i==0 else 0,2)
static func _faulds(t: Tailor, length: float, span: float, petals: int=2, split: bool=true) -> void:
	for side in [-1,1]:
		var bone := "thigh_l" if side>0 else "thigh_r"
		var h:=t.rest(bone)
		var c:=Vector3(h.x+side*.02,h.y-.11,.07)
		for i in range(petals):
			var s:=float(side)
			var p:=float(i)
			var shift:=Vector3(s*p*.034,-p*.038,-p*.014)
			var shape: Array = [Vector2(-span*.53,.15),Vector2(span*.64,.13),Vector2(span*.89,-length*.43),Vector2(span*.34,-length),Vector2(-span*.34,-length*.59)]
			if split and i==0:
				shape=[Vector2(-span*.55,.16),Vector2(span*.66,.13),Vector2(span*.8,-length*.58),Vector2(.015,-length),Vector2(-span*.25,-length*.64)]
			t.plate(bone,c+shift,shape,Vector3.RIGHT*s,Vector3.UP,.019,0 if i==0 else 1,2,.9)
static func _mantle(t: Tailor, side: int, length: float, fan: float, tails: int=2) -> void:
	# Segments are anchored to CapeHem; overlapping collar and top panel make a
	# continuous cloth silhouette when the existing cape bones sway.
	var c := t.rest("CapeSway")
	for i in range(tails):
		var s := float(side)
		var f := float(i)
		var top:=c+Vector3(s*(.09+.055*f),.02,-.03-.014*f)
		var mid:=top+Vector3(s*fan*(.55+.08*f),-.31,-.075)
		var end:=t.rest("CapeHem")+Vector3(s*(.16+fan*(.52+.12*f)),-length*.47,-.075-.025*f)
		var w:=.15+.02*f
		t.plate("CapeSway",(top+mid)*.5,[Vector2(-w*.66,.17),Vector2(w*.45,.17),Vector2(w,-.13),Vector2(-w*.74,-.17)],Vector3.RIGHT,Vector3.UP,.012,0,2,.91)
		t.plate("CapeHem",(mid+end)*.5,[Vector2(-w,.22),Vector2(w*.65,.24),Vector2(w*1.03,-length*.40),Vector2(.015,-length*.60),Vector2(-w*.72,-length*.45)],Vector3.RIGHT,Vector3.UP,.014,0 if i%2==0 else 1,2,.91)
static func _cap(t: Tailor, style: int, long: bool=false) -> void:
	# Hair shell follows the actual head; temples/front remain clear of eye line.
	var h:=t.rest("Head")
	var c:=h+Vector3(0,.087,-.014)
	var rings: Array = []
	var radius:=Vector3(.123,.135,.124)
	for i in range(8):
		var ring: Array[Vector3] = []
		for j in range(20):
			var a:=TAU*float(j)/20
			var front:=cos(a)
			var limit:=lerpf(2.1,1.12,maxf(front,0.0))
			var p:=limit*float(i)/7
			ring.append(c+Vector3(radius.x*sin(p)*sin(a),radius.y*cos(p),radius.z*sin(p)*cos(a)))
		rings.append(ring)
	for i in range(7):
		for j in range(20):
			var n:=(j+1)%20
			t.quad("Head",5,rings[i][j],rings[i][n],rings[i+1][n],rings[i+1][j])
	# Sculpted strands, wide roots and tapered points; selected styles define
	# the side profile and fringe direction, without repainting the inherited head.
	var flip:=1. if style%2==0 else -1.
	for i in range(5):
		var x:=-.092+float(i)*.039
		var bend:=flip*(.027+float(i)*.004)
		var p0:=h+Vector3(x,.18,.067)
		var p1:=h+Vector3(x+bend*.4,.137,.112)
		var p2:=h+Vector3(x+bend,.074+(absf(x)*.13),.105)
		var p3:=h+Vector3(x+bend*1.35,.038+absf(x)*.22,.078)
		# Offset fringe so it never lays across the eyes; keep center higher.
		if absf(x)<.033:
			p3.y+=.045
		t.tube("Head",[p0,p1,p2,p3],[.026,.031,.022,.002],6 if i==1 and style in [0,3,5] else 5,.38,7)
	for side in [-1,1]:
		var s:=float(side)
		var d:=.15 if long else .07
		t.tube("Head",[h+Vector3(s*.08,.142,.035),h+Vector3(s*.125,.08,.018),h+Vector3(s*.122,-d*.45,.026),h+Vector3(s*(.105+.02*float(style%3)),-d,.033)],[.036,.042,.028,.002],5,.55,8)
	if long:
		var back:=t.rest("HairSway")
		for i in range(5):
			var f:=float(i)-2.
			var d:=.38+.055*float(style%3)+.024*absf(f)
			t.tube("HairSway",[back+Vector3(.02*f,-.03,-.09),back+Vector3(.045*f,-.11,-.145),back+Vector3(.06*f,-d*.63,-.22),back+Vector3(.077*f+.035*flip,-d,-.20+.018*absf(f))],[.043,.051,.038,.003],6 if i==0 else 5,.75,8)
static func _headpiece(t: Tailor, silhouette: int) -> void:
	var h:=t.rest("Head")
	var band: Array = []
	for i in range(11):
		var a:=lerpf(-1.48,1.48,float(i)/10)
		band.append(h+Vector3(sin(a)*.127,.151+.015*cos(a),.121*cos(a)-.014))
	t.tube("Head",band,[.008,.009,.009,.009,.009,.01,.009,.009,.009,.009,.008],2,.7,6)
	match silhouette:
		0: # Selkara: silver crescent centered above crown.
			t.crescent("Head",h+Vector3(0,.211,.096),.083,Vector3.RIGHT,Vector3.UP,2, .40,4.1,.36)
			t.jewel("Head",h+Vector3(0,.171,.124),Vector2(.022,.031))
		1: # Neir: swept guard horns.
			for side in [-1,1]:
				var s:=float(side)
				t.tube("Head",[h+Vector3(s*.09,.12,.057),h+Vector3(s*.14,.16,.011),h+Vector3(s*.175,.225,-.033),h+Vector3(s*.16,.255,-.056)],[.026,.026,.016,.001],2,.5,8)
		2: # Luneth: side crest and a small falling star.
			t.plate("Head",h+Vector3(.107,.18,.064),[Vector2(-.025,-.044),Vector2(.06,.01),Vector2(.105,.092),Vector2(.025,.052),Vector2(-.025,.022)],Vector3.RIGHT,Vector3.UP,.014,1,2)
			t.jewel("Head",h+Vector3(-.045,.151,.116),Vector2(.014,.022))
		3: # Aelune: asymmetric petal tiara.
			for i in range(3):
				var k:=float(i)
				t.plate("Head",h+Vector3(-.054+k*.045,.171+k*.012,.105),[Vector2(-.026,-.024),Vector2(-.016,.012),Vector2(.019,.07+k*.012),Vector2(.029,.008),Vector2(.016,-.027)],Vector3.RIGHT,Vector3.UP,.013,1,2)
		4: # Vespara: tall pointed crown, crescent veil supports.
			t.plate("Head",h+Vector3(0,.194,.07),[Vector2(-.092,-.032),Vector2(-.077,.087),Vector2(-.022,.045),Vector2(0,.128),Vector2(.023,.045),Vector2(.077,.087),Vector2(.092,-.032)],Vector3.RIGHT,Vector3.UP,.019,1,2)
			t.jewel("Head",h+Vector3(0,.217,.10),Vector2(.023,.037))
		5: # Lyrion: single long silver aerodynamic feather.
			t.plate("Head",h+Vector3(-.107,.162,.025),[Vector2(-.022,-.035),Vector2(-.095,.082),Vector2(-.076,.139),Vector2(.014,.047),Vector2(.032,.006)],Vector3.RIGHT,Vector3.UP,.016,1,2)
		6: # Silvara: guardian's three plate coronet.
			for j in [-1,0,1]:
				var f:=float(j)
				t.plate("Head",h+Vector3(f*.070,.172,.092),[Vector2(-.034,-.035),Vector2(-.038,.035),Vector2(0,.092-absf(f)*.015),Vector2(.038,.035),Vector2(.034,-.035)],Vector3.RIGHT,Vector3.UP,.021,1,2)
			t.jewel("Head",h+Vector3(0,.181,.124),Vector2(.021,.032))
		7: # Noctil: low brow crest and flanking mask fins (eyes free).
			for side in [-1,1]:
				var s:=float(side)
				t.plate("Head",h+Vector3(s*.112,.064,.041),[Vector2(-.025,-.04),Vector2(-.018,.067),Vector2(.064,.108),Vector2(.046,.016),Vector2(.035,-.04)],Vector3.RIGHT*s,Vector3.UP,.016,1,2)
			t.jewel("Head",h+Vector3(0,.166,.124),Vector2(.016,.020))
static func _grip(t: Tailor,bone: String,center: Vector3,dir: Vector3, length: float=.16) -> void:
	t.tube(bone,[center-dir*length*.5,center,center+dir*length*.5],[.022,.026,.022],4,1.,8)
	t.tube(bone,[center-dir*length*.53,center-dir*length*.37],[.028,.028],2,1.,8)
	t.tube(bone,[center+dir*length*.37,center+dir*length*.53],[.028,.028],2,1.,8)
static func _staff(t: Tailor) -> void:
	var bone:="hand_r"
	var r:=t.rest(bone)+Vector3(-.048,0,0)
	t.tube(bone,[r+Vector3(-.49,0,0),r,r+Vector3(1.02,0,0)],[.025,.027,.021],4)
	_grip(t,bone,r,Vector3.RIGHT,.15)
	var c:=r+Vector3(1.02,0,0)
	t.crescent(bone,c,.245,Vector3.UP,Vector3.RIGHT,2,-2.45,4.90,.40)
	t.crescent(bone,c,.19,Vector3.UP,Vector3.RIGHT,1,-2.25,4.5,.21)
	t.tube(bone,[c+Vector3(-.17,0,0),c+Vector3(-.08,0,0),c],[.022,.014,.014],2)
	t.jewel(bone,c,Vector2(.057,.076),Vector3.RIGHT,Vector3.UP)
static func _javelin(t: Tailor) -> void:
	var bone:="hand_r"
	var r:=t.rest(bone)+Vector3(-.05,0,0)
	t.tube(bone,[r+Vector3(-.32,0,0),r,r+Vector3(.82,0,0)],[.018,.024,.018],4)
	_grip(t,bone,r,Vector3.RIGHT,.15)
	var c:=r+Vector3(.91,0,0)
	t.plate(bone,c,[Vector2(-.14,-.055),Vector2(-.07,-.074),Vector2(.28,0),Vector2(-.07,.074),Vector2(-.14,.055)],Vector3.RIGHT,Vector3.UP,.02,1,2,.68)
	t.jewel(bone,c+Vector3(.01,0,.022),Vector2(.035,.045))
static func _bow(t: Tailor) -> void:
	var bone:="hand_l"
	var r:=t.rest(bone)+Vector3(.06,0,0)
	_grip(t,bone,r,Vector3.RIGHT,.14)
	t.tube(bone,[r+Vector3(-.56,.128,0),r+Vector3(-.38,.21,0),r+Vector3(-.20,.075,0),r,r+Vector3(.20,.075,0),r+Vector3(.38,.21,0),r+Vector3(.56,.128,0)],[.008,.036,.033,.04,.033,.036,.008],2,.55,8)
	t.tube(bone,[r+Vector3(-.55,.128,0),r+Vector3(.55,.128,0)],[.004,.004],3,1.,5)
	for side in [-1,1]:
		var s:=float(side)
		t.plate(bone,r+Vector3(s*.33,.16,.016),[Vector2(-.065,-.019),Vector2(.04,-.035),Vector2(.16,.035),Vector2(.05,.075)],Vector3.RIGHT*s,Vector3.UP,.016,1,2)
	t.jewel(bone,r+Vector3(0,.045,.027),Vector2(.035,.05))
static func _saber(t: Tailor, bone: String, side: float, short: bool=false, angular: bool=false) -> void:
	var r:=t.rest(bone)+Vector3(side*.052,-.013,0)
	_grip(t,bone,r,Vector3(0,0,-1),.14)
	var l:=.44 if short else .78
	var c:=r+Vector3(0,0,-.10-l*.47)
	var sx:=Vector3.RIGHT*side
	var sy:=Vector3(0,0,-1)
	var shape: Array=[Vector2(-.041,-l*.49),Vector2(.063,-l*.49),Vector2(.104,-l*.15),Vector2(.159,l*.37),Vector2(.099,l*.59),Vector2(.016,l*.20),Vector2(-.032,-l*.12)]
	if angular:
		shape=[Vector2(-.043,-l*.49),Vector2(.071,-l*.49),Vector2(.078,l*.28),Vector2(.018,l*.60),Vector2(-.018,l*.34)]
	t.plate(bone,c,shape,sx,sy,.022,1,2,.64)
	t.tube(bone,[r+Vector3(-.095,.003,-.105),r+Vector3(0,.008,-.105),r+Vector3(.095,.003,-.105)],[.014,.023,.014],2)
	t.jewel(bone,r+Vector3(0,.03,-.14),Vector2(.025,.034),Vector3.RIGHT,Vector3(0,0,-1))
static func _book(t: Tailor) -> void:
	var bone:="hand_l"
	var c:=t.rest(bone)+Vector3(-.073,0,-.031)
	var outline: Array=[Vector2(-.155,-.186),Vector2(.109,-.186),Vector2(.149,-.139),Vector2(.149,.171),Vector2(-.121,.19),Vector2(-.155,.155)]
	t.plate(bone,c,outline,Vector3.RIGHT,Vector3.UP,.039,0,2,.88)
	t.plate(bone,c+Vector3(0,0,.042),[Vector2(-.095,-.133),Vector2(.082,-.133),Vector2(.097,.123),Vector2(-.095,.133)],Vector3.RIGHT,Vector3.UP,.009,1,2)
	t.crescent(bone,c+Vector3(0,0,.056),.093,Vector3.RIGHT,Vector3.UP,2,-2.25,4.7,.41)
	t.jewel(bone,c+Vector3(.01,.002,.066),Vector2(.025,.045))
static func _shield(t: Tailor) -> void:
	var bone:="hand_l"
	var h:=t.rest(bone)
	var c:=h+Vector3(0,.135,-.22)
	var outline: Array=[Vector2(-.28,-.27),Vector2(-.225,-.43),Vector2(0,-.50),Vector2(.225,-.43),Vector2(.28,-.27),Vector2(.255,.20),Vector2(.18,.39),Vector2(0,.49),Vector2(-.18,.39),Vector2(-.255,.20)]
	var sy:=Vector3(0,0,-1)
	for i in range(outline.size()):
		outline[i]*=.67
	t.plate(bone,c,outline,Vector3.RIGHT,sy,.075,1,2,.88)
	t.plate(bone,c+Vector3(0,.076,0),[Vector2(-.097,-.16),Vector2(.097,-.16),Vector2(.127,.060),Vector2(0,.20),Vector2(-.127,.060)],Vector3.RIGHT,sy,.015,0,2,.89)
	t.crescent(bone,c+Vector3(0,.094,0),.108,Vector3.RIGHT,sy,2,-2.3,4.6,.42)
	t.jewel(bone,c+Vector3(0,.109,.015),Vector2(.031,.052),Vector3.RIGHT,sy)
	# Real hand grip and connected cross-braces to the lowered shield.
	_grip(t,bone,h+Vector3(.044,.01,-.012),Vector3.RIGHT,.14)
	for side in [-1,1]:
		var f:=float(side)
		t.tube(bone,[h+Vector3(.05+f*.053,.01,-.012),h+Vector3(.05+f*.073,.056,-.045),h+Vector3(f*.078,.089,-.14)],[.014,.015,.017],2,.85,7)

# Each character has a different authored silhouette, asymmetric choices and
# weapon architecture. Same class clips only supply articulation.
static func _selkara(t: Tailor) -> void:
	_cap(t,0,true)
	_headpiece(t,0)
	_chest(t,[Vector2(-.82,.105),Vector2(.82,.105),Vector2(.66,-.109),Vector2(0,-.22),Vector2(-.66,-.109)],.17,0)
	_mantle(t,-1,.69,.32,2)
	_faulds(t,.36,.12,2)
	_staff(t)
static func _neir(t: Tailor) -> void:
	_cap(t,1,false)
	_headpiece(t,1)
	_chest(t,[Vector2(-1.,.13),Vector2(0,.155),Vector2(1.,.13),Vector2(.87,-.085),Vector2(0,-.21),Vector2(-.87,-.085)],.19)
	_shoulder(t,-1,.23,3,1)
	_shoulder(t,1,.19,2,1)
	_faulds(t,.24,.14,2,false)
	_javelin(t)
static func _luneth(t: Tailor) -> void:
	_cap(t,2,true)
	_headpiece(t,2)
	_chest(t,[Vector2(-.93,.105),Vector2(.83,.13),Vector2(.62,-.105),Vector2(-.05,-.205),Vector2(-.72,-.07)],.162)
	_shoulder(t,1,.18,2,1)
	_mantle(t,-1,.38,.18,1)
	_faulds(t,.28,.095,1)
	_bow(t)
static func _aelune(t: Tailor) -> void:
	_cap(t,3,false)
	_headpiece(t,3)
	_chest(t,[Vector2(-.87,.074),Vector2(-.38,.15),Vector2(0,.11),Vector2(.38,.15),Vector2(.87,.074),Vector2(.53,-.16),Vector2(0,-.22),Vector2(-.53,-.16)],.148)
	_shoulder(t,-1,.17,1,1)
	_faulds(t,.30,.12,2)
	_saber(t,"hand_r",-1.)
static func _vespara(t: Tailor) -> void:
	_cap(t,4,true)
	_headpiece(t,4)
	_chest(t,[Vector2(-.72,.14),Vector2(0,.17),Vector2(.72,.14),Vector2(.91,-.065),Vector2(0,-.225),Vector2(-.91,-.065)],.172,0)
	_mantle(t,-1,.75,.30,2)
	_mantle(t,1,.75,.30,2)
	_faulds(t,.42,.12,2,false)
	_book(t)
static func _lyrion(t: Tailor) -> void:
	_cap(t,5,false)
	_headpiece(t,5)
	_chest(t,[Vector2(-.83,.12),Vector2(.83,.12),Vector2(.81,-.05),Vector2(0,-.235),Vector2(-.81,-.05)],.162)
	_shoulder(t,1,.21,2,1)
	_shoulder(t,-1,.12,1,0)
	_faulds(t,.24,.11,2)
	_saber(t,"hand_l",1.,false,true)
	_saber(t,"hand_r",-1.,false,true)
static func _silvara(t: Tailor) -> void:
	_cap(t,6,true)
	_headpiece(t,6)
	_chest(t,[Vector2(-1.,.13),Vector2(-.4,.15),Vector2(0,.10),Vector2(.4,.15),Vector2(1.,.13),Vector2(.75,-.16),Vector2(0,-.23),Vector2(-.75,-.16)],.197)
	_shoulder(t,-1,.22,3,0)
	_shoulder(t,1,.24,3,0)
	_faulds(t,.29,.145,3,false)
	_shield(t)
static func _noctil(t: Tailor) -> void:
	_cap(t,7,false)
	_headpiece(t,7)
	_chest(t,[Vector2(-.82,.135),Vector2(.82,.135),Vector2(.71,-.09),Vector2(0,-.225),Vector2(-.71,-.09)],.15,0)
	_shoulder(t,-1,.13,2,1)
	_mantle(t,-1,.50,.21,1)
	_mantle(t,1,.50,.21,1)
	_faulds(t,.22,.09,1)
	_saber(t,"hand_r",-1.,true,false)
	var r:=t.rest("hand_r")+Vector3(-.052,.01,-.21)
	t.crescent("hand_r",r,.118,Vector3.RIGHT,Vector3(0,0,-1),2,-1.5,3.5,.30)

static func _limb_armor(t: Tailor,id: String) -> void:
	# Slim, tapered lunar vambraces and pointed greaves. Distinct guardian
	# plates are broader; soft caster robes retain a slender profile.
	var guardian:=id in ["neir","silvara"]
	var mystic:=id in ["selkara","vespara"]
	for side in [-1,1]:
		var s:=float(side)
		var arm:="lowerarm_l" if side>0 else "lowerarm_r"
		var leg:="calf_l" if side>0 else "calf_r"
		var ar:=t.rest(arm)+Vector3(s*.085,0,.015)
		var lr:=t.rest(leg)+Vector3(0,-.14,.042)
		var width:=.07 if guardian else .047
		t.plate(arm,ar,[Vector2(-.105,-width*.48),Vector2(-.055,width*.83),Vector2(.13,width*.49),Vector2(.147,-width*.35),Vector2(-.018,-width*.77)],Vector3.RIGHT*s,Vector3.UP,.015,0 if mystic else 1,2,.85)
		t.plate(leg,lr,[Vector2(-width*.90,.16),Vector2(0,.198),Vector2(width*.90,.16),Vector2(width*.64,-.14),Vector2(0,-.175),Vector2(-width*.64,-.14)],Vector3.RIGHT,Vector3.UP,.026,1,2,.87)
		if guardian:
			t.jewel(leg,lr+Vector3(0,.115,.033),Vector2(.016,.031))

static func _evolve(t: Tailor,id: String, rank: int) -> void:
	var h:=t.rest("Head")
	var c:=t.rest("spine_03")
	if rank==2:
		# Secondary attached stones become brighter in rank 2.
		for side in [-1,1]:
			t.jewel("Head",h+Vector3(float(side)*.103,.17,.086),Vector2(.017,.029))
		t.jewel("spine_03",Vector3(0,c.y-.075,.151),Vector2(.03,.054))
		# Decorative sleeve plate (not an aura floating off the shoulder).
		_shoulder(t,1,.16 if id in ["selkara","vespara"] else .205,1,1)
	else:
		t.crescent("Head",h+Vector3(0,.195,-.075),.154,Vector3.RIGHT,Vector3.UP,2,-.14,3.42,.26)
		# A crown crest stays attached to its socket through every animation.
		t.tube("Head",[h+Vector3(0,.16,-.088),h+Vector3(0,.26,-.091),h+Vector3(0,.34,-.075)],[.014,.016,.003],2,.6,6)
		t.jewel("Head",h+Vector3(0,.285,-.060),Vector2(.029,.051))
