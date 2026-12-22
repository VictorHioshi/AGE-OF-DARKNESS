class_name AoDSpecialtyData
## Four existing visual/targeting roles are unchanged. These fourteen combat
## specialties compose with the hero's faction, active kit and existing rig.
## Stats at one star/cost 1: HP, ATQ, armor, range, interval (20 steps/s),
## crit probability %, crit multiplier %, life regen % max HP/s, mana/s.
const THRESHOLDS := [2,4]
const SPECIALTIES := {
	"guerrero":{"name":"Guerrero","stats":[800,70,29,1,19,10,150,.5,1.0],"color":"#d39b65","passive":"Cuarto básico confirmado: barrera de 30% ATQ durante 2 s (máximo 5 por ronda).","synergy":["armor",5.,10.]},
	"asesino":{"name":"Asesino","stats":[615,78,17,1,16,22,165,.0,.6],"color":"#a879d6","passive":"Busca la retaguardia por rutas libres (máximo 4 pasos extra). Cada cuarto básico, si la víctima queda por debajo de 35% vida, inflige 35% ATQ adicional (máximo 3 por ronda).","synergy":["crit",4.,8.]},
	"lancero":{"name":"Lancero","stats":[800,62,32,2,22,10,150,.5,.8],"color":"#d2b17b","passive":"Cada cuarto básico atraviesa a un enemigo directamente detrás de la víctima en línea recta libre por 45% ATQ (máximo 5 por ronda).","synergy":["attack",6.,12.]},
	"mago":{"name":"Mago","stats":[550,71,14,3,22,8,145,.0,2.5],"color":"#b58cef","passive":"Al lanzar una habilidad ofensiva, recupera 8 maná y hace estallar un eco de 25% ATQ sobre otro enemigo adyacente al objetivo; 3 veces por ronda.","synergy":["mana_regen",1.,2.]},
	"nigromante":{"name":"Nigromante","stats":[610,62,17,3,24,8,145,.8,2.0],"color":"#9271c9","passive":"Una baja propia directa deja un eco de ánima. Tras 1 s, golpea al enemigo cercano por 40% ATQ y cura 30% del daño quitado; 2 veces por ronda. No ocupa una casilla.","synergy":["lifesteal",3.,6.]},
	"defensor":{"name":"Defensor","stats":[1000,47,45,1,24,6,140,.3,1.0],"color":"#90c8e6","passive":"Intercepta básicos dirigidos al aliado adyacente (3 por ronda; recarga 3 s). Cada tercer básico protege al aliado más herido con barrera de 60% ATQ durante 3 s (máximo 5 por ronda).","synergy":["armor",10.,18.]},
	"robusto":{"name":"Robusto","stats":[1120,43,36,1,27,5,140,1.1,.7],"color":"#b6a278","passive":"La primera vez que cae a 50% vida o menos gana una barrera de 10% vida máxima durante 4 s.","synergy":["health",7.,13.]},
	"apoyo":{"name":"Apoyo","stats":[625,57,19,3,23,5,140,.4,2.5],"color":"#a2e8bd","passive":"Cada tercer básico cura al aliado más herido por 60% ATQ (máximo 5 por ronda).","synergy":["hp_regen",.35,.70]},
	"tirador":{"name":"Tirador","stats":[520,76,13,4,18,14,155,.0,.7],"color":"#c29b62","passive":"Cada cuarto básico alcanza a otro enemigo dentro de alcance por 45% ATQ (máximo 5 por ronda).","synergy":["crit_damage",5.,10.]},
	"duelista":{"name":"Duelista","stats":[715,69,22,1,16,12,155,.2,1.0],"color":"#d88197","passive":"Cada tercer básico confirmado adelanta la siguiente acción hasta 3 pasos (máximo 5 por ronda).","synergy":["speed",5.,9.]},
	"controlador":{"name":"Controlador","stats":[610,60,18,3,23,7,145,.3,1.8],"color":"#8ed5de","passive":"Una habilidad ofensiva aturde 0.4 s si el objetivo no está aturdido; enfriamiento 4 s, 2 veces por ronda.","synergy":["start_mana",8.,15.]},
	"invocador":{"name":"Invocador","stats":[590,59,16,3,24,7,145,.4,2.0],"color":"#bdd29a","passive":"Al usar una activa, invoca un eco centinela con dos golpes de 35% ATQ tras 1 y 2 s. Máximo dos invocaciones por ronda, una activa a la vez; no ocupa casilla.","synergy":["summon_power",8.,15.]},
	"alquimista":{"name":"Alquimista","stats":[600,63,18,3,21,8,150,.5,1.6],"color":"#a1df79","passive":"Cada tercer básico aplica corrosión: -7 armadura durante 3 s (máximo 5 por ronda).","synergy":["corrosion",3.,5.]},
	"mistico":{"name":"Místico","stats":[650,64,21,3,22,9,150,.6,2.0],"color":"#e8baf0","passive":"Cada habilidad transfiere 12 maná a otro aliado cercano a lanzar (máximo 4 por ronda).","synergy":["mana_transfer",5.,9.]}
}
const ORIGINAL := {
	"yura":"duelista","iori":"defensor","veyra":"tirador","kael":"nigromante",
	"sena":"apoyo","ruen":"tirador","airi":"guerrero","orien":"robusto",
	"nami":"tirador","sair":"lancero","rika":"asesino","eiden":"invocador"
}
# Curated exceptions diversify the actual 120-hero roster; every specialty
# has enough unique heroes to reach its four-piece bonus.
const ROSTER_OVERRIDES := {
	"morgath":"defensor","selene":"defensor","mortheus":"defensor","baharon":"defensor","kira":"defensor","neva":"defensor",
	"nivareth":"defensor","zerion":"defensor","leviathor":"robusto",
	"malzara":"guerrero","solaris":"guerrero","xelion":"guerrero","titania":"guerrero","azhard":"guerrero",
	"nex":"duelista","ignatia":"duelista",
	"lilith":"alquimista","zerynth":"alquimista","ember":"alquimista",
	"noctis":"controlador","shade":"controlador","thanarion":"mistico","orionis":"mistico",
	"teron":"invocador","ragnarok":"mago","cosmion":"mago","mizu":"apoyo","maridia":"apoyo",
	"drakos":"mistico","nythera":"mistico","nebula":"mistico","shyra":"mistico","aion":"apoyo"
}
const MYSTIC_BY_FACTION := {
	"abisal":"nigromante","celestial":"apoyo","espectral":"nigromante","draconico":"mago",
	"tecnomante":"alquimista","primordial":"invocador","glacial":"controlador","infernal":"mago",
	"tempestario":"mago","oceanico":"apoyo","astral":"invocador","sanguinario":"nigromante",
	"cronomante":"controlador","umbrio":"nigromante","arcano":"mistico","luz_lunar":"mistico","solar":"mago"
}
static var _assignment_cache: Dictionary = {}

static func class_ids() -> Array:
	return SPECIALTIES.keys()

static func id_for(hero_id:String) -> String:
	if ORIGINAL.has(hero_id): return str(ORIGINAL[hero_id])
	if ROSTER_OVERRIDES.has(hero_id): return str(ROSTER_OVERRIDES[hero_id])
	if _assignment_cache.has(hero_id): return str(_assignment_cache[hero_id])
	var hero := AoDHeroData.hero(hero_id)
	if hero.is_empty(): return ""
	var role := str(hero.get("clase",""))
	var faction := str(hero.get("faccion",""))
	var weapon := str(hero.get("visual",{}).get("arma",""))
	var id := "guerrero"
	match role:
		"guardian":
			if weapon == "lanza": id="lancero"
			elif weapon == "maza" or faction in ["primordial","glacial","draconico","solar"]: id="robusto"
			else: id="defensor"
		"duelista":
			if weapon == "dagas" or faction in ["umbrio","espectral"]: id="asesino"
			elif faction in ["draconico","infernal","primordial","solar"] or weapon == "sable" and faction in ["tecnomante","sanguinario"]: id="guerrero"
			else: id="duelista"
		"tirador":
			if faction in ["tecnomante","arcano"]: id="alquimista"
			elif faction in ["glacial","cronomante","luz_lunar"]: id="controlador"
			else: id="tirador"
		"mistico":
			id = str(MYSTIC_BY_FACTION.get(faction,"mistico"))
	_assignment_cache[hero_id]=id
	return id

static func get_specialty(id:String) -> Dictionary:
	if not SPECIALTIES.has(id): return {}
	return SPECIALTIES[id].duplicate(true)

static func stats(hero_id:String,stars:int = 1) -> Dictionary:
	var sid := id_for(hero_id)
	if sid.is_empty(): return {}
	var row: Array = SPECIALTIES[sid]["stats"]
	var rarity := clampi(AoDHeroData.cost_of(hero_id,true),1,5)
	var factor := 1.0+.065*float(rarity-1)
	var hp := roundi(float(row[0])*factor)
	var atk := roundi(float(row[1])*factor)
	var evolution := clampi(stars-1,0,2)
	# Tanks gain armor at each star; offense gets faster without double
	# applying the core STAR_MULT to HP or ATQ.
	var armor_growth := int({"defensor":5,"robusto":4,"lancero":3,"guerrero":2,"apoyo":2,"mistico":2}.get(sid,1))
	var armor := int(row[2])+2*(rarity-1)+armor_growth*evolution
	var rng := int(row[3])
	var attack_growth := float({"asesino":.055,"duelista":.055,"tirador":.05,"guerrero":.03,"lancero":.025,"mago":.02,"nigromante":.02,"invocador":.02,"alquimista":.025}.get(sid,0.))
	var interval := maxi(1,roundi(float(row[4])*(1.-attack_growth*evolution)))
	return {"specialty":sid,"name":SPECIALTIES[sid]["name"],"base_role":AoDHeroData.class_of(hero_id),
		"hp":hp,"atk":atk,"armor":armor,"range":rng,"interval":interval,
		"vida":hp,"atq":atk,"armadura":armor,"alcance":rng,"intervalo":interval,
		"attack_speed":20.0/float(interval),"crit_chance":int(row[5])+evolution*2,"crit_damage":int(row[6])+evolution*5,
		"hp_regen":float(row[7])+evolution*.15,"mana_regen":float(row[8])+evolution*.25,
		"passive":SPECIALTIES[sid]["passive"],"color":SPECIALTIES[sid]["color"]}

static func combat_stats(hero_id:String,stars:int = 1) -> Dictionary:
	# UI display: rarity is already included, stars are applied once here.
	var out := stats(hero_id,stars)
	if out.is_empty(): return out
	var mult:float = AoDDefs.STAR_MULT[clampi(stars-1,0,2)]
	out["hp"] = AoDDefs.round_half_up(float(out["hp"])*mult)
	out["atk"] = AoDDefs.round_half_up(float(out["atk"])*mult)
	out["vida"] = out["hp"]
	out["atq"] = out["atk"]
	return out

static func count_for_heroes(hero_ids:Array) -> Dictionary:
	var sets := {}
	for id in hero_ids:
		var sid := id_for(str(id))
		if sid.is_empty(): continue
		if not sets.has(sid): sets[sid]={}
		sets[sid][str(id)]=true
	var counts := {}
	for sid in sets: counts[sid]=sets[sid].size()
	return counts

static func tier_for_count(count:int) -> int:
	return 2 if count>=THRESHOLDS[1] else (1 if count>=THRESHOLDS[0] else 0)

static func synergies() -> Dictionary:
	var out := {}
	for sid in class_ids():
		out[sid]={"name":SPECIALTIES[sid]["name"],"color":SPECIALTIES[sid]["color"],"thresholds":THRESHOLDS.duplicate(),
			"tier1":synergy_description(str(sid),1),"tier2":synergy_description(str(sid),2)}
	return out

static func synergy_description(id:String,tier:int) -> String:
	if not SPECIALTIES.has(id) or tier<1 or tier>2: return ""
	var bonus: Array = SPECIALTIES[id]["synergy"]
	var n: float = float(bonus[tier])
	match str(bonus[0]):
		"armor": return "+%d armadura" % int(n)
		"crit": return "+%d puntos de probabilidad crítica" % int(n)
		"attack": return "+%d%% ATQ" % int(n)
		"mana_regen": return "+%.1f maná/s" % n
		"lifesteal": return "+%d%% robo de vida" % int(n)
		"health": return "+%d%% vida máxima" % int(n)
		"hp_regen": return "+%.2f%% vida máxima/s" % n
		"crit_damage": return "+%d puntos de daño crítico" % int(n)
		"speed": return "-%d%% intervalo de ataque" % int(n)
		"start_mana": return "+%d maná al iniciar" % int(n)
		"summon_power": return "+%d%% ATQ por golpe del eco centinela" % int(n)
		"corrosion": return "-%d armadura adicional en corrosión" % int(n)
		"mana_transfer": return "+%d maná en la transferencia mística" % int(n)
	return ""
