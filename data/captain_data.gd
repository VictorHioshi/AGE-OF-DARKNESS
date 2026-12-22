class_name AoDCaptainData
## Original non-deployed commanders. Each entry has one opening tactic and
## one deterministic EX order; never a shop unit, item, source of gold or rank.
## Effects: [target side, selection, maximum targets, operation, value, steps].
const EX_TRIGGER_STEP := 140 # 7 seconds at the battle's fixed 20Hz.
const FACTION_COLORS := {
	"abisal":"#cf4160","celestial":"#ffe6a1","espectral":"#a281ea","draconico":"#f08348",
	"tecnomante":"#60d7ed","primordial":"#83d69a","glacial":"#a4ecff","infernal":"#ff6d49",
	"tempestario":"#b8e77f","oceanico":"#67baff","astral":"#e6adff","sanguinario":"#e24773",
	"cronomante":"#9be1ca","umbrio":"#9173cc","arcano":"#ddbbff","luz_lunar":"#b8d8ff","solar":"#ffc466"
}
# Names/tactics are authored here. The selector executes only actual combat
# stat changes, and effects never add additional units or direct damage.
const CAPTAINS := [
	["vaelmar","Vaelmar, Custodio del Umbral","abisal","Ofensiva","Pacto de acero",[["ally","max_attack",1,"atk",6,0]],"Marea del juramento",[["ally","low_hp",2,"heal",10,0],["enemy","high_mana",1,"drain",12,0]],"eclipse_fangs"],
	["meirath","Meirath, Guardiana de la Rosa","sanguinario","Sanación","Aliento carmesí",[["ally","front",1,"health",6,0]],"Rosa de retorno",[["ally","low_hp",1,"heal",16,0],["ally","burning",1,"cleanse_burn",1,0]],"rose"],
	["ysendra","Ysendra, Faro de la Aurora","celestial","Protección","Gracia consagrada",[["ally","mistico",1,"mana",14,0]],"Santuario de auroras",[["ally","low_hp",2,"barrier",12,80],["ally","stunned",1,"cleanse_stun",1,0]],"sanctuary"],
	["orvem","Orvem, Archivero de Ecos","espectral","Control","Memoria de las sombras",[["ally","back",2,"mana",7,0]],"Velo quebrantado",[["enemy","max_attack",1,"armor_down",14,60],["enemy","high_mana",1,"drain",15,0]],"spectral_gate"],
	["kharven","Kharven, Vigía de Ceniza","draconico","Vanguardia","Escamas de hierro",[["ally","guardian",1,"armor",9,0]],"Marca del draco",[["enemy","front",2,"armor_down",10,60],["ally","max_attack",1,"mana",14,0]],"dragon_wings"],
	["viridia","Viridia, Raíz de las Eras","primordial","Protección","Brote resistente",[["ally","front",2,"health",4,0]],"Corazón del bosque",[["ally","burning",2,"cleanse_burn",1,0],["ally","low_hp",2,"barrier",10,80]],"roots"],
	["isverna","Isverna, Duquesa de Escarcha","glacial","Control","Manto glacial",[["ally","low_armor",2,"armor",5,0]],"Quietud polar",[["enemy","max_attack",1,"stun",8,0],["enemy","front",1,"atk_down",12,60]],"frost_crown"],
	["aexil","Aexil, Arquitecto de Circuitos","tecnomante","Control","Calibración óptica",[["ally","tirador",2,"atk",4,0]],"Núcleo en cortocircuito",[["enemy","high_mana",1,"drain",20,0],["ally","near_cast",1,"mana",16,0]],"circuit"],
	["velkhor","Velkhor, Mariscal de Brasas","infernal","Ofensiva","Mandato encendido",[["ally","duelista",1,"atk",7,0]],"Prisma del averno",[["enemy","max_attack",2,"atk_down",12,60],["enemy","front",1,"armor_down",9,60]],"inferno_prism"],
	["rirvel","Rirvel, Navegante de Vendavales","tempestario","Ritmo","Paso de alisio",[["ally","fast",2,"speed",5,0]],"Cometa del cenit",[["ally","wait",2,"advance",4,0],["ally","near_cast",2,"mana",8,0]],"cyclone"],
	["nerevia","Nerevia, Heraldo de Mareas","oceanico","Sanación","Aguas de resguardo",[["ally","back",2,"barrier",8,80]],"Marea de nácar",[["ally","low_hp",3,"heal",8,0]],"tidal_wave"],
	["kaoryn","Kaoryn, Cartógrafo del Firmamento","astral","Maná","Polvo del alba",[["ally","low_mana",2,"mana",9,0]],"Conjunción de luceros",[["ally","near_cast",2,"mana",19,0]],"constellation"],
	["celyr","Celyr, Guardián del Instante","cronomante","Ritmo","Reloj del acero",[["ally","max_attack",1,"speed",7,0]],"Meridiano roto",[["enemy","wait",2,"delay",5,0],["ally","wait",1,"advance",5,0]],"chronodial"],
	["umbrava","Umbrava, Tejedora de Penumbra","umbrio","Control","Filo velado",[["enemy","max_attack",1,"armor_down",6,60]],"Noche sin retorno",[["enemy","max_attack",1,"atk_down",17,60],["enemy","high_mana",1,"drain",16,0]],"dark_crescent"],
	["elthys","Elthys, Custodia de Runas","arcano","Maná","Sello de estudio",[["ally","mistico",2,"mana",9,0]],"Libro de siete sellos",[["ally","armor_debuff",2,"cleanse_armor",1,0],["ally","low_mana",2,"mana",13,0]],"rune_book"],
	["maelvar","Maelvar, Espada de la Fosa","abisal","Protección","Sello del escudero",[["ally","max_attack",1,"barrier",13,80]],"Bastión del eclipse",[["ally","front",2,"barrier",13,80],["ally","stunned",1,"cleanse_stun",1,0]],"eclipse_shield"],
	["seraviel","Seraviel, Cantor Solar","celestial","Sanación","Canto de vida",[["ally","low_armor",1,"health",6,0]],"Armonía del sol",[["ally","low_hp",2,"heal",12,0],["ally","atk_debuff",1,"cleanse_atk",1,0]],"solar_harp"],
	["vadris","Vadris, Pastor de Espectros","espectral","Maná","Vigilia silenciosa",[["ally","low_mana",1,"mana",17,0]],"Procesión de ecos",[["ally","near_cast",1,"mana",23,0],["enemy","front",1,"atk_down",12,60]],"ghost_lantern"],
	["drayven","Drayven, Lanza del Gran Horno","draconico","Ofensiva","Colmillo templado",[["ally","duelista",2,"atk",4,0]],"Hierro del dragón",[["enemy","max_attack",2,"armor_down",12,60],["ally","front",1,"barrier",12,60]],"draco_spiral"],
	["tanix","Tanix, Forjadora del Reloj","tecnomante","Ritmo","Engranajes afinados",[["ally","slow",2,"speed",5,0]],"Marcha de sobrecarga",[["ally","wait",2,"advance",5,0],["enemy","high_mana",1,"drain",12,0]],"clockwork"],
	["aeruna","Aeruna, Guardiana de la Semilla","primordial","Sanación","Savia de la vanguardia",[["ally","guardian",2,"health",4,0]],"Floración ancestral",[["ally","low_hp",1,"heal",14,0],["ally","low_armor",2,"barrier",8,70]],"blossom"],
	["kyrsil","Kyrsil, Portador del Invierno","glacial","Control","Muro helado",[["ally","front",2,"barrier",9,80]],"Obelisco polar",[["enemy","near_cast",1,"stun",11,0],["enemy","front",1,"armor_down",10,60]],"ice_obelisk"],
	["azherion","Azherion, Juez de la Pira","infernal","Control","Cenizas de sentencia",[["enemy","front",2,"atk_down",6,60]],"Corona de las brasas",[["enemy","front",2,"atk_down",14,50],["ally","max_attack",1,"mana",13,0]],"fire_crown"],
	["lyssor","Lyssor, Vigía de Horizonte","tempestario","Ofensiva","Viento de puntería",[["ally","tirador",1,"speed",7,0]],"Flechas de tormenta",[["enemy","high_mana",2,"drain",12,0],["ally","tirador",1,"advance",4,0]],"storm_arrows"],
	["talassa","Talassa, Navegante del Abismo","oceanico","Protección","Concha de plata",[["ally","low_armor",2,"barrier",8,80]],"Cúpula de la marea",[["ally","low_hp",3,"barrier",9,70],["ally","burning",1,"cleanse_burn",1,0]],"sea_dome"],
	["elyndar","Elyndar, Auriga de Luz Estelar","astral","Maná","Mapa de luceros",[["ally","back",1,"mana",17,0]],"Órbita de la estrella herida",[["ally","low_hp",1,"heal",12,0],["ally","near_cast",2,"mana",12,0]],"star_orbit"],
	["aevris","Aevris, Campanera del Tiempo","cronomante","Ritmo","Péndulo de combate",[["ally","fast",1,"speed",7,0]],"Ciclo de los ausentes",[["ally","stunned",2,"cleanse_stun",1,0],["ally","wait",2,"advance",4,0]],"pendulum"],
	["nocthiel","Nocthiel, Señor de la Bruma","umbrio","Control","Niebla de la retaguardia",[["enemy","back",1,"atk_down",8,80]],"Puerta de penumbra",[["enemy","back",2,"atk_down",13,60],["enemy","max_attack",1,"armor_down",8,60]],"night_gate"],
	["myrren","Myrren, Oráculo de la Amatista","arcano","Maná","Lectura perfecta",[["ally","max_attack",1,"mana",16,0]],"Fulgor de los arcanos",[["ally","low_mana",3,"mana",12,0],["ally","atk_debuff",1,"cleanse_atk",1,0]],"arcane_stars"],
	["sangriel","Sangriel, Caballero de Rubí","sanguinario","Sanación","Manto de rubí",[["ally","duelista",1,"health",7,0]],"Cáliz bermejo",[["ally","low_hp",2,"heal",11,0],["ally","max_attack",1,"barrier",8,60]],"ruby_chalice"],
	["morthena","Morthena, Guardiana Lunar","luz_lunar","Vanguardia","Guardia del crepúsculo",[["ally","guardian",2,"armor",5,0]],"Vigilia de la luna negra",[["ally","front",2,"barrier",11,80],["enemy","max_attack",1,"atk_down",12,60]],"black_moon"],
	["ilhara","Ilhara, Portadora del Alba","celestial","Sanación","Renuevo de porcelana",[["ally","mistico",1,"health",7,0]],"Círculo de restauración",[["ally","low_hp",2,"heal",11,0],["ally","armor_debuff",1,"cleanse_armor",1,0]],"restoration"],
	["kryven","Kryven, Custodio de Runas Frías","glacial","Protección","Runas de abrigo",[["ally","back",1,"armor",9,0]],"Catedral de cristal",[["ally","low_armor",2,"barrier",12,70],["enemy","front",1,"delay",6,0]],"crystal_cathedral"],
	["vexari","Vexari, Cronista del Arsenal","tecnomante","Ofensiva","Pulso de impacto",[["ally","max_attack",2,"atk",4,0]],"Disyuntor de hierro",[["enemy","front",3,"armor_down",8,50],["ally","near_cast",1,"mana",11,0]],"breaker"],
	["selavyn","Selavyn, Guardiana del Río Celeste","oceanico","Maná","Corriente de mana",[["ally","low_mana",1,"mana",18,0]],"Manantial de estrellas",[["ally","low_hp",3,"heal",7,0],["ally","low_mana",1,"mana",14,0]],"spring"],
	["solkair","Solkair, Almirante de la Supernova","solar","Ofensiva","Bendición de constelación",[["ally","front",1,"atk",6,0]],"Colapso luminoso",[["enemy","high_mana",2,"drain",12,0],["ally","near_cast",1,"mana",20,0]],"supernova"]
]

static func ids() -> Array:
	var out := []
	for row in CAPTAINS: out.append(str(row[0]))
	return out

static func get_captain(id: String) -> Dictionary:
	for i in CAPTAINS.size():
		var row: Array = CAPTAINS[i]
		if str(row[0]) == id:
			return {"id":id,"name":row[1],"faction":row[2],"role":row[3],"color":FACTION_COLORS[row[2]],
				"passive_name":row[4],"passive":row[5].duplicate(true),"passive_desc":describe(row[5]),
				"ex_name":row[6],"ex":row[7].duplicate(true),"ex_desc":describe(row[7]),"fx":row[8],"fx_index":i}
	return {}

static func pick(seed: int,exclude_id: String = "") -> String:
	var options := ids()
	options.erase(exclude_id)
	return str(options[posmod(hash("captain:%d" % seed),options.size())])

static func describe(effects: Array) -> String:
	var result := []
	for op in effects:
		var amount := int(op[4])
		var seconds := float(op[5])/20.0
		var text := ""
		match str(op[3]):
			"atk": text = "+%d%% ATQ" % amount
			"health": text = "+%d%% vida máxima" % amount
			"armor": text = "+%d armadura" % amount
			"speed": text = "-%d%% intervalo de ataque" % amount
			"mana": text = "+%d maná (máx. 100)" % amount
			"barrier": text = "Barrera de %d%% vida máxima durante %.1f s" % [amount,seconds]
			"heal": text = "Cura %d%% vida máxima" % amount
			"cleanse_burn": text = "Elimina quemaduras"
			"cleanse_stun": text = "Disipa aturdimiento"
			"cleanse_armor": text = "Anula reducción de armadura"
			"cleanse_atk": text = "Anula reducción de ATQ"
			"drain": text = "-%d maná" % amount
			"armor_down": text = "-%d armadura durante %.1f s" % [amount,seconds]
			"atk_down": text = "-%d%% ATQ durante %.1f s" % [amount,seconds]
			"stun": text = "Aturde %.2f s" % (float(amount)/20.0)
			"advance": text = "Adelanta la próxima acción hasta %.2f s" % (float(amount)/20.0)
			"delay": text = "Retrasa la próxima acción no iniciada %.2f s" % (float(amount)/20.0)
		var selection: String = {"front":"vanguardia","back":"retaguardia","max_attack":"mayor ATQ","low_hp":"menor porcentaje de vida","low_armor":"menor armadura","high_mana":"mayor maná","low_mana":"menor maná","near_cast":"más cerca de lanzar una habilidad","fast":"ataque más rápido","slow":"ataque más lento","guardian":"guardianes","duelista":"duelistas","tirador":"tiradores","mistico":"místicos","burning":"en llamas","stunned":"aturdidos","atk_debuff":"con ATQ reducido","armor_debuff":"con armadura reducida","wait":"sin acción pendiente"}.get(str(op[1]),"")
		result.append("%s: hasta %d %s (%s)" % [text,int(op[2]),"aliado(s)" if op[0]=="ally" else "enemigo(s)",selection])
	return "\n".join(result)
