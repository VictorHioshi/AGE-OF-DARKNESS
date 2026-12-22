class_name AoDSolarWardrobe extends RefCounted
## Original solar wardrobe geometry. Meshes are cached per identity/evolution
## and rigid-weighted to the imported animated skeleton via BoneAttachment3D.
## Existing skin, weapons, authored animation and game statistics remain intact.
const PALETTES := {
	"solkar":["#8e3727","#c57d3b","#edbe73","#f15d27","#361f23"],
	"rahel":["#9b6b37","#793d32","#e8bd6c","#fc9b3b","#403335"],
	"ignara":["#4a1a2a","#a34043","#ffc271","#ff4b26","#271b2c"],
	"helior":["#d6bb88","#8d432b","#ebc064","#ffd88d","#4a262d"],
	"valkyr":["#8f6c43","#57413c","#f4e2ba","#ffa947","#402d39"],
	"aurek":["#342629","#ad6d31","#f5c261","#ff713b","#231d27"],
	"suryan":["#723e2c","#41605b","#e5ba76","#ff8a38","#332b31"],
	"pyraxis":["#872c42","#cf7130","#ffe0a0","#ffb24f","#482a43"]
}
static var _cache: Dictionary={}
static var _mat: ShaderMaterial
static var _aurek_shield: ArrayMesh
var _parts: Dictionary={}
var _pal: Array[Color]=[]
var _stars:=1
var _head:=Vector3.ZERO
var _chest:=Vector3.ZERO
var _pelvis:=Vector3.ZERO
var _bones: Dictionary={}

static func apply(rig:AoDHeroRig) -> void:
	if rig.skeleton==null or not PALETTES.has(rig.identity) or rig.has_meta("solar_wardrobe_applied"): return
	rig.set_meta("solar_wardrobe_applied",true)
	var rank:=3 if rig.eclipse else clampi(rig.rank,1,3)
	var key:="%s:%d" % [rig.identity,rank]
	if not _cache.has(key):
		var builder:=AoDSolarWardrobe.new()
		_cache[key]=builder._assemble(rig,rank)
	for bone_name in _cache[key]:
		var index:=rig.skeleton.find_bone(bone_name)
		if index<0: continue
		var bind:=BoneAttachment3D.new()
		bind.name="Solar_%s" % bone_name
		rig.skeleton.add_child(bind)
		bind.bone_idx=index
		var part:=MeshInstance3D.new()
		part.name="FittedHeraldry"
		part.mesh=_cache[key][bone_name]
		bind.add_child(part)
		# Geometry was authored relative to the character's rest coordinates.
		# Convert precisely into the skeleton's actual joint local coordinates.
		part.transform=rig.skeleton.get_bone_global_rest(index).affine_inverse()
	# Intentional textile/metal color direction; never touch skin or eyes.
	for mi in rig.model.find_children("*","MeshInstance3D",true,false):
		var label:=str(mi.name).to_lower()
		if "fittedheraldry" in label: continue
		if rig.identity=="aurek" and "tower_shield" in label:
			_fit_aurek_shield(mi,rig)
		for i in range(mi.get_surface_override_material_count()):
			var m:=mi.get_surface_override_material(i) as StandardMaterial3D
			if m==null: continue
			var col:=Color(PALETTES[rig.identity][0])
			if "cape" in label or "coat" in label or "corset" in label or "traveller_body" in label or "ranger_body" in label:
				m.albedo_color=m.albedo_color.lerp(col,.54)
			elif "legs" in label or "feet" in label or "hood" in label:
				m.albedo_color=m.albedo_color.lerp(Color(PALETTES[rig.identity][4]),.52)
			elif "armor" in label:
				m.albedo_color=m.albedo_color.lerp(Color(PALETTES[rig.identity][1]),.45)
			elif "weapon" in label or "pauldron" in label or "bracer" in label or "gilded" in label:
				m.albedo_color=m.albedo_color.lerp(Color(PALETTES[rig.identity][2]),.24).darkened(.15)
				m.emission_energy_multiplier=minf(m.emission_energy_multiplier,.12)
			elif "hair" in label and not ("bow" in label):
				var hair_color:=Color("#f0c7a3" if rig.identity in ["rahel","helior","valkyr"] else "#7e482e" if rig.identity in ["solkar","suryan","aurek"] else "#c35a43")
				m.albedo_color=m.albedo_color.lerp(hair_color,.48)
	AoDLunarWardrobe.fit_solar_boots(rig,PALETTES[rig.identity])
	# Wardrobe meshes have independent material and do not alter flash/HP logic.

static func _fit_aurek_shield(mi:MeshInstance3D,rig:AoDHeroRig)->void:
	# Original shield is skin-weighted to the left hand. Scale vertices
	# about the actual grip in rest-space instead of scaling the node/origin.
	# Keeps all skin indices/weights, material slots and authored grip intact.
	if _aurek_shield==null:
		var hand:=rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone("hand_l")).origin
		var new_mesh:=ArrayMesh.new()
		for i in mi.mesh.get_surface_count():
			var arrays:=mi.mesh.surface_get_arrays(i)
			var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			for k in verts.size():
				verts[k]=hand+(verts[k]-hand)*.70
			arrays[Mesh.ARRAY_VERTEX]=verts
			new_mesh.add_surface_from_arrays(mi.mesh.surface_get_primitive_type(i),arrays)
			new_mesh.surface_set_material(i,mi.mesh.surface_get_material(i))
		_aurek_shield=new_mesh
	var override_mats:Array=[]
	for i in mi.mesh.get_surface_count():override_mats.append(mi.get_surface_override_material(i))
	mi.mesh=_aurek_shield
	for i in override_mats.size():mi.set_surface_override_material(i,override_mats[i])

func _assemble(rig:AoDHeroRig,rank:int)->Dictionary:
	_stars=rank
	for c in PALETTES[rig.identity]: _pal.append(Color(c))
	for bone_name in ["Head","spine_03","spine_02","pelvis","upperarm_l","upperarm_r","lowerarm_l","lowerarm_r","hand_l","hand_r","CapeSway","CapeHem"]:
		var i:=rig.skeleton.find_bone(bone_name)
		if i>=0: _bones[bone_name]=rig.skeleton.get_bone_global_rest(i).origin
	_head=_bones["Head"]
	_chest=_bones["spine_03"]
	_pelvis=_bones["pelvis"]
	# Every hero has a fitted armor motif and waist clasp shaped independently.
	match rig.identity:
		"solkar":
			_helm(.12,.19,1.0)
			_plate("Head",_head+Vector3(0,.22,-.035),[Vector2(-.045,0),Vector2(.04,0),Vector2(.045,.18),Vector2(-.015,.16)],.045,1)
			_breast(.15,.18)
			_shoulders(.14,.15,0.04)
			_tabard(.12,.32)
			_hand_badge("hand_r",.075)
		"rahel":
			_circlet(.13,.105,3)
			_plate("Head",_head+Vector3(-.12,.14,.008),[Vector2(-.10,-.02),Vector2(.03,.07),Vector2(.04,-.09),Vector2(-.04,-.10)],.045,0)
			_breast(.12,.145)
			_shoulder("upperarm_l",.13,.15,.04)
			# Fitted quiver, struts and arrow fletchings follow chest, not world.
			var q:=_chest+Vector3(.19,-.06,-.205)
			_rod("spine_03",q+Vector3(-.10,-.30,0),q+Vector3(.08,.16,0),.065,0,6)
			for k in 3:
				var t:=q+Vector3(.02+k*.032,.15+k*.023,0)
				_rod("spine_03",t,t+Vector3(.035,.14,0),.012,2,5)
				_plate("spine_03",t+Vector3(.035,.11,.0),[Vector2(-.035,-.06),Vector2(.04,0),Vector2(.03,.07),Vector2(-.015,.045)],.012,1)
			_tabard(.09,.23)
			_hand_badge("hand_l",.055)
		"ignara":
			_circlet(.13,.12,3)
			_horns(.19,.16)
			_breast(.13,.18)
			_shoulder("upperarm_r",.18,.18,.10)
			_shoulder("upperarm_l",.10,.11,0.)
			_flame_skirt(.19,.34,3)
			_hand_badge("hand_r",.075)
		"helior":
			_mitre(.115,.22)
			_breast(.12,.17)
			_sun("spine_03",_chest+Vector3(0,.13,-.185),.27,8,.04)
			_tabard(.16,.43)
			_book_clasp()
		"valkyr":
			_circlet(.13,.10,5)
			_wings("Head",_head+Vector3(0,.13,-.03),.19,.20)
			_breast(.13,.15)
			_wings("spine_03",_chest+Vector3(0,.09,-.16),.38,.21)
			_flame_skirt(.17,.24,2)
			_hand_badge("hand_r",.055)
			_hand_badge("hand_l",.055)
		"aurek":
			_helm(.155,.21,1.4)
			_horns(.20,.105)
			_breast(.185,.21)
			_shoulders(.21,.21,.12)
			_tabard(.18,.35)
			_shield_boss()
		"suryan":
			_circlet(.13,.08,1)
			# Metal-lined scarf at collar, deliberately below the eyes.
			_plate("Head",_head+Vector3(0,-.008,.115),[Vector2(-.10,.035),Vector2(.10,.035),Vector2(.095,-.04),Vector2(0,-.065),Vector2(-.095,-.04)],.022,1)
			_breast(.11,.13)
			_shoulder("upperarm_l",.10,.12,.015)
			_tabard(.085,.26)
			_plate("CapeSway",_chest+Vector3(.17,-.24,-.25),[Vector2(-.08,.25),Vector2(.055,.22),Vector2(.19,-.25),Vector2(.06,-.35)],.015,1)
			_hand_badge("hand_r",.06)
		"pyraxis":
			_circlet(.14,.16,7)
			_sun("Head",_head+Vector3(0,.20,-.13),.255,9,.05)
			_breast(.14,.18)
			_wings("spine_03",_chest+Vector3(0,.08,-.20),.46,.25)
			_flame_skirt(.24,.42,4)
			_fan_boss()
	if rank>=2:
		# Star 2: wider gold bracer cuffs and symbolic belt plates.
		for name in ["lowerarm_l","lowerarm_r"]:
			var p:Vector3=_bones[name]
			var hand:Vector3=_bones["hand_l" if name.ends_with("_l") else "hand_r"]
			_rod(name,p.lerp(hand,.66),p.lerp(hand,.91),.072,2,8)
		_sun("pelvis",_pelvis+Vector3(0,.025,.12),.08,6,.018)
	if rank>=3:
		# Star 3: halo relief and vivid ember crest, anchored to spine.
		_sun("spine_03",_chest+Vector3(0,.12,-.23),.31 if rig.identity in ["aurek","pyraxis"] else .24,12,.055)
		_wings("CapeSway",_chest+Vector3(0,-.08,-.25),.35,.18)
		_sun("Head",_head+Vector3(0,.24,.07),.06,5,.018)
	var out:Dictionary={}
	if _mat==null:
		_mat=ShaderMaterial.new()
		_mat.shader=preload("res://shaders/wardrobe_anime.gdshader")
	for name in _parts:
		var st:SurfaceTool=_parts[name]
		st.generate_normals()
		st.set_material(_mat)
		out[name]=st.commit()
	return out

func _tri(bone:String,a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	if not _parts.has(bone):
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[bone]=tool
	var st:SurfaceTool=_parts[bone]
	for v in [a,b,c]:
		st.set_color(col)
		st.add_vertex(v)

# A solid beveled plate, not a flat decal. Input order may be either winding.
func _plate(bone:String,center:Vector3,points:Array,depth:float,col:int,axis:Basis=Basis.IDENTITY)->void:
	var outer:Array[Vector3]=[]
	var inner:Array[Vector3]=[]
	var back:Array[Vector3]=[]
	for p:Vector2 in points:
		outer.append(center+axis*Vector3(p.x,p.y,0.))
		inner.append(center+axis*Vector3(p.x*.78,p.y*.78,depth*.46))
		back.append(center+axis*Vector3(p.x,p.y,-depth*.52))
	var front:=center+axis*Vector3(0,0,depth*.56)
	var base:Color=_pal[col].darkened(.14)
	for i in points.size():
		var j:=(i+1)%points.size()
		_tri(bone,front,inner[i],inner[j],base.lightened(.11 if i%2==0 else .02))
		_tri(bone,inner[i],outer[i],outer[j],_pal[2].darkened(.26))
		_tri(bone,inner[i],outer[j],inner[j],_pal[2].darkened(.18))
		_tri(bone,outer[i],back[i],back[j],base.darkened(.25))
		_tri(bone,outer[i],back[j],outer[j],base.darkened(.19))
		_tri(bone,center-axis*Vector3(0,0,depth*.52),back[j],back[i],base.darkened(.30))

func _rod(bone:String,a:Vector3,b:Vector3,r:float,col:int,n:int)->void:
	var dir:Vector3=(b-a).normalized()
	if dir.length_squared()<.0001:return
	var v:=dir.cross(Vector3.FORWARD)
	if v.length_squared()<.01:v=dir.cross(Vector3.UP)
	v=v.normalized()*r
	var w:=dir.cross(v)
	for i in n:
		var an:=TAU*i/n
		var bn:=TAU*(i+1)/n
		var p:=v*cos(an)+w*sin(an)
		var q:=v*cos(bn)+w*sin(bn)
		var color:=_pal[col].darkened(.12 if i%2 else 0.)
		_tri(bone,a+p,b+p,b+q,color)
		_tri(bone,a+p,b+q,a+q,color)
		_tri(bone,a,a+q,a+p,color)
		_tri(bone,b,b+p,b+q,color)

func _sun(bone:String,c:Vector3,r:float,n:int,d:float,axis:Basis=Basis.IDENTITY)->void:
	var pts:Array=[]
	for i in range(n*2):
		var a:=PI*.5+TAU*i/(n*2)
		var radius:=r if i%2==0 else r*.63
		pts.append(Vector2(cos(a),sin(a))*radius)
	_plate(bone,c,pts,d,1,axis)
	var disc:Array=[]
	for i in 10: disc.append(Vector2(cos(TAU*i/10),sin(TAU*i/10))*r*.40)
	_plate(bone,c+axis*Vector3(0,0,d*.65),disc,d*.42,3,axis)

func _circlet(w:float,height:float,n:int)->void:
	# Forehead fillet and prongs, leaving original facial features visible.
	_plate("Head",_head+Vector3(0,.15,.115),[Vector2(-w,-.03),Vector2(-w,.025),Vector2(0,.052),Vector2(w,.025),Vector2(w,-.03),Vector2(0,-.04)],.035,1)
	for i in n:
		var u:float=0 if n==1 else float(i)/(n-1)*2.-1.
		var ht:=height*(1.-absf(u)*.40)
		_plate("Head",_head+Vector3(u*w*.88,.17+ht*.38,.092-absf(u)*.045),[Vector2(-.025,-ht*.38),Vector2(0,ht*.62),Vector2(.025,-ht*.38)],.03,3)

func _helm(w:float,h:float,weight:float)->void:
	for side in [-1,1]:
		var p:=_head+Vector3(w*side,.11,-.01)
		_plate("Head",p,[Vector2(-.04,-.09),Vector2(.04,-.07),Vector2(.07,.10),Vector2(.025,.15),Vector2(-.05,.09)],.075,0,Basis(Vector3.UP,side*PI/2.8))
	_circlet(w,h*.5,3)
	_plate("Head",_head+Vector3(0,.23,-.015),[Vector2(-w*.70,0),Vector2(0,h*weight),Vector2(w*.70,0),Vector2(0,-.045)],.07,1)

func _mitre(w:float,h:float)->void:
	_plate("Head",_head+Vector3(0,.15,.012),[Vector2(-w,-.055),Vector2(-w*.82,h*.74),Vector2(0,h),Vector2(w*.82,h*.74),Vector2(w,-.055)],.17,0)
	_sun("Head",_head+Vector3(0,.26,.116),.065,6,.03)
	for side in [-1,1]:
		_plate("Head",_head+Vector3(side*w,.145,-.012),[Vector2(-.035,-.055),Vector2(.035,-.055),Vector2(.045,.055),Vector2(-.045,.055)],.10,1,Basis(Vector3.UP,side*PI*.5))

func _horns(w:float,h:float)->void:
	for side in [-1,1]:
		var p:=_head+Vector3(side*w*.65,.20,-.028)
		_plate("Head",p,[Vector2(-.04,-.02),Vector2(side*w*.95,h*.95),Vector2(side*w*.57,h*.30),Vector2(.04,-.025)],.07,1)

func _breast(w:float,h:float)->void:
	var c:=_chest+Vector3(0,-.018,.125)
	_plate("spine_03",c,[Vector2(-w,.045),Vector2(-w*.60,h*.62),Vector2(0,h*.52),Vector2(w*.60,h*.62),Vector2(w,.045),Vector2(w*.70,-h*.45),Vector2(0,-h*.62),Vector2(-w*.70,-h*.45)],.075,0)
	_sun("spine_03",c+Vector3(0,.035,.060),w*.30,5,.018)
	# Raised curled gold engravings converge on the sun-heart, following each
	# chest's curvature: decorative relief, not extra glowing particles.
	for side in [-1,1]:
		var f:=float(side)
		var previous:=c+Vector3(f*w*.80,.028,.037)
		for k in range(1,10):
			var u:=float(k)/9.
			var p:=c+Vector3(f*w*(.80-.54*u),.028-.080*sin(PI*u)+.010*u,.038+.019*sin(PI*u))
			_rod("spine_03",previous,p,.0045,2,5)
			previous=p

func _shoulder(name:String,w:float,h:float,spike:float)->void:
	var side:=1. if name.ends_with("_l") else -1.
	var p:Vector3=_bones[name]+Vector3(side*w*.28,.045,.01)
	_plate(name,p,[Vector2(-w*.55,-h*.18),Vector2(-w*.40,h*.46),Vector2(side*spike,h*.84+spike*.4),Vector2(w*.80,h*.26),Vector2(w*.88,-h*.46),Vector2(0,-h*.62)],.13,1)
	_plate(name,p+Vector3(side*w*.20,-h*.35,.03),[Vector2(-w*.52,0),Vector2(w*.64,h*.18),Vector2(w*.58,-h*.45),Vector2(-w*.40,-h*.38)],.10,0)
func _shoulders(w:float,h:float,spike:float)->void:
	_shoulder("upperarm_l",w,h,spike)
	_shoulder("upperarm_r",w,h,spike)

func _tabard(w:float,h:float)->void:
	var c:=_pelvis+Vector3(0,-h*.43,.12)
	_plate("pelvis",c,[Vector2(-w,h*.44),Vector2(w,h*.44),Vector2(w*.85,-h*.35),Vector2(0,-h*.55),Vector2(-w*.85,-h*.35)],.026,0)
	_plate("pelvis",c+Vector3(0,.01,.019),[Vector2(-w*.27,h*.32),Vector2(w*.27,h*.32),Vector2(w*.2,-h*.25),Vector2(0,-h*.40),Vector2(-w*.2,-h*.25)],.015,1)

func _flame_skirt(w:float,h:float,n:int)->void:
	for side in [-1,1]:
		for k in n:
			var f:=float(k)/maxi(1,n-1)
			var c:=_pelvis+Vector3(side*(.13+f*w*.72),-h*.35-f*.05,-.02-f*.06)
			_plate("pelvis",c,[Vector2(-.055,h*.30),Vector2(.05,h*.38),Vector2(side*w*.50,-h*.28),Vector2(side*w*.34,-h*.72),Vector2(-side*w*.18,-h*.25)],.023,0 if k%2==0 else 1)

func _wings(bone:String,c:Vector3,w:float,h:float)->void:
	for side in [-1,1]:
		for k in 3:
			var f:=float(k)/2.0
			var start:=c+Vector3(side*w*.22,-h*f*.36,-f*.025)
			_plate(bone,start,[Vector2(0,-h*.22),Vector2(side*w*(.86-f*.18),h*(.90-f*.3)),Vector2(side*w*(.65-f*.1),-h*.24),Vector2(0,-h*.45)],.04,2 if k==0 else 1)

func _hand_badge(name:String,r:float)->void:
	var p:Vector3=_bones[name]
	_sun(name,p+Vector3(0,-.007,.065),r,6,.022)

func _shield_boss()->void:
	# Tower shield lies in XZ in rest pose; relief sits on its upper face.
	var p:Vector3=_bones["hand_l"]
	_sun("hand_l",p+Vector3(0,.125,-.055),.168,8,.043,Basis(Vector3.RIGHT,-PI/2.))
func _book_clasp()->void:
	var p:Vector3=_bones["hand_l"]
	_sun("hand_l",p+Vector3(-.08,0,.018),.09,6,.025)
func _fan_boss()->void:
	var p:Vector3=_bones["hand_r"]
	_sun("hand_r",p+Vector3(.10,-.03,.038),.12,7,.025)
