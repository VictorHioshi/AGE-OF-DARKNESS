class_name AoDHeroExFX
## Readable, identity-specific EX choreography. Pure presentation. Effects stay
## on the resolved caster/target and reuse the engine's shared low-poly VFX.
## No new lights, physics nodes or gameplay damage; bounded by existing FX caps.
static func play(fx:AoDVFX,hero:String,origin:Vector3,target:Vector3,tint:Color) -> bool:
	var motif:=AoDHeroArtProfiles.motif(hero)
	if motif.is_empty(): return false
	if fx.get_child_count() >= 70: return true
	var o:=origin+Vector3.UP*.66
	var t:=target+Vector3.UP*.66
	var moon:=AoDHeroData.faction_of(hero)=="luz_lunar"
	var light:=Color("#e2f3ff" if moon else "#fff0b8")
	var edge:=Color("#87baff" if moon else "#ff8e31")
	var sigil:="moon" if moon else "solar"
	fx._sigil(target,edge,sigil,1.0,.85,PI*.36)
	match motif:
		"crescent_guard":
			fx._sweep(t,light,.86,.40,-.2)
			fx._sweep(t,edge,.83,-.38,PI,.09)
			fx._energy_stream(o+Vector3.UP*.45,t,light,.075,.48,0.,.56)
			fx.barrier_effect(target)
		"lunar_lance":
			fx._energy_stream(o,t,edge,.19,.02,0.,.58)
			fx._energy_stream(o,t,light,.05,.02,0.,.52)
			fx._sweep(t,light,.90,.88,PI/2.,.10)
			fx._sigil(origin,edge,sigil,.6,.65,-.25)
		"silver_volley":
			for i in 3:
				var a:=float(i-1)
				fx._energy_stream(o+Vector3(a*.32,.78,0),t+Vector3(a*.28,.06,0),light,.065,.32,a*.13,.62)
			fx._crystal_burst(target,edge)
		"eclipse_cut":
			fx._sweep(t,edge,1.16,-.7,PI)
			fx._sweep(t,light,1.05,.72,0.,.13)
			fx._energy_stream(o,t,light,.07,.11,.19,.44)
		"mirror_ward":
			fx._sigil(origin,light,"arcane",.65,.78,-.5)
			for sign_value in [-1.,1.]:
				fx._woven(PackedVector3Array([target+Vector3(sign_value*.68,0,0),t+Vector3(sign_value*.55,.36,0),t+Vector3(sign_value*.38,.78,0)]),light,.13,.7,.05)
			fx.heal_effect(target)
		"tidal_blades":
			fx._spiral(target,edge,1.25,.65,1.05,.13,0.)
			fx._sweep(t,light,.96,.14,0.,.1)
			fx._sweep(t+Vector3.UP*.3,edge,.78,-.46,PI,.15)
		"moonshell":
			fx._sigil(origin,light,"moon",.91,.85,-.5)
			fx.barrier_effect(target)
			fx._spiral(target,edge,-.85,.67,1.22,.105,PI)
			fx._sweep(t,light,1.0,-.13,PI*.5,.11)
		"night_star":
			fx._energy_stream(o+Vector3.UP*.36,t,edge,.105,.06,.04,.52)
			fx._energy_stream(t+Vector3.UP*1.4,t,light,.065,.03,0.,.58)
			fx._sigil(target,light,"star",.77,.7,-.4)
		"sun_wall":
			fx._sigil(origin,edge,"solar",.80,.8,.32)
			fx._sweep(o,light,1.12,.15,PI/2.)
			fx._energy_stream(o,t,edge,.14,.25,.0,.55)
			fx.barrier_effect(origin)
		"flare_volley":
			for i in 3:
				var a:=float(i-1)
				fx._energy_stream(o+Vector3(a*.24,.19,0),t+Vector3(a*.22,0,0),edge,.115,.21,a*.23,.56)
			fx._sweep(t,light,.91,.40,.4)
		"solar_cleave":
			fx._sweep(t,edge,1.15,-.85,PI)
			fx._sweep(t,light,.99,-.72,PI*.87,.09)
			fx._spiral(target,edge,.82,.55,.92,.12,0.)
		"zenith":
			fx._energy_stream(t+Vector3.UP*1.90,t,edge,.23,.0,.0,.56)
			fx._energy_stream(t+Vector3.UP*1.90,t,light,.08,.0,.0,.5)
			fx._sigil(target,light,"solar",1.1,.73,-.38)
		"crown_break":
			fx._sweep(t,edge,1.08,.72,-.4)
			fx._sweep(t,light,.90,-.62,PI*.62,.09)
			fx._crystal_burst(target,edge,true)
		"sun_bastion":
			fx._sigil(origin,light,"solar",1.05,.75,-.36)
			for i in 3:
				fx._sweep(o+Vector3.UP*float(i)*.15,edge,.77+float(i)*.13,.18,float(i)*TAU/3.,float(i)*.06)
			fx.barrier_effect(origin)
		"dawn_ray":
			fx._energy_stream(o,t,edge,.25,.14,0.,.60)
			fx._energy_stream(o,t,light,.07,.14,0.,.56)
			fx._sigil(target,light,"star",.72,.65,.5)
		"supernova":
			fx._spiral(target,edge,1.65,.68,1.45,.14,0.)
			fx._spiral(target,light,-1.10,.50,1.18,.08,PI,.10)
			fx._energy_stream(t+Vector3.UP*1.8,t,light,.16,.0,0.,.58)
			fx._sweep(t,edge,1.2,.22,0.,.15)
		_: return false
	fx._spawn_burst(t,tint.lightened(.3),8,2.1,.045,.48)
	return true
