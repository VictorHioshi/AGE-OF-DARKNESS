class_name AoDHeroArtProfiles
## Art direction for the first sixteen faction-specific remodels.
## Motion and visual identity are authored per hero. Combat stats remain in
## the existing roster; these are presentation-only.
## [EX name, cast posture (pitch/turn/lean), attack follow-through, motif]
const PROFILES := {
	"selkara": ["Santuario de Selene",Vector3(-.33,.12,.03),Vector3(-.08,.18,.18),"crescent_guard"],
	"neir": ["Lanza del cuarto creciente",Vector3(.24,.43,-.16),Vector3(.20,-.25,.18),"lunar_lance"],
	"luneth": ["Lluvia de nácar",Vector3(-.12,-.34,.22),Vector3(.12,.32,-.10),"silver_volley"],
	"aelune": ["Danza del eclipse blanco",Vector3(.05,.62,-.24),Vector3(.15,.38,.24),"eclipse_cut"],
	"vespara": ["Espejos de la vigilia",Vector3(-.36,-.25,.16),Vector3(-.13,-.20,.13),"mirror_ward"],
	"lyrion": ["Réquiem de la marea",Vector3(.16,-.54,-.18),Vector3(-.18,.42,-.22),"tidal_blades"],
	"silvara": ["Ciudadela de luna llena",Vector3(.35,.06,.10),Vector3(.28,.15,.05),"moonshell"],
	"noctil": ["Flecha de medianoche",Vector3(-.18,.31,-.28),Vector3(.03,-.46,.12),"night_star"],
	"solkar": ["Muralla del mediodía",Vector3(.40,.18,-.04),Vector3(.27,.13,-.10),"sun_wall"],
	"rahel": ["Cacería de llamaradas",Vector3(.09,-.38,.30),Vector3(.09,-.27,.22),"flare_volley"],
	"ignara": ["Filo de la prominencia",Vector3(.20,.58,.17),Vector3(.13,.44,-.22),"solar_cleave"],
	"helior": ["Juicio del cenit",Vector3(-.40,.18,-.08),Vector3(.08,.17,.28),"zenith"],
	"valkyr": ["Ruptura de la corona",Vector3(.35,-.50,.15),Vector3(.28,-.37,.10),"crown_break"],
	"aurek": ["Bastión del sol eterno",Vector3(.23,.22,-.35),Vector3(.32,.08,-.19),"sun_bastion"],
	"suryan": ["Aguja de la aurora ígnea",Vector3(-.08,.44,.18),Vector3(-.13,.27,.32),"dawn_ray"],
	"pyraxis": ["Corazón de la supernova",Vector3(-.42,-.11,-.26),Vector3(-.10,-.25,.29),"supernova"]
}

# Hand-directed eye hues and skin undertones. Preserve the authored face
# texture, mouth, lashes and skin weights instead of replacing it with decals.
const PORTRAIT_TONES := {
	"selkara":["#a9d8ef","#f7e6dc"], "neir":["#8ae5cf","#dbc2b1"],
	"luneth":["#9df0f1","#f6e0d0"], "aelune":["#c1a3ef","#f8dbdb"],
	"vespara":["#e0a1f1","#e9cfda"], "lyrion":["#75bfd8","#e7c9b2"],
	"silvara":["#b1e8df","#f1dfc7"], "noctil":["#9685df","#e2d0cf"],
	"solkar":["#e2ac61","#d9b395"], "rahel":["#a7d4b5","#eacdb1"],
	"ignara":["#fa7753","#f6d3c1"], "helior":["#e7cb80","#f7e0c9"],
	"valkyr":["#c8dce7","#e8cab6"], "aurek":["#b58250","#d3ab90"],
	"suryan":["#e5ca75","#e2b89b"], "pyraxis":["#ed9b6d","#f5d0c0"]
}

static func portrait_tone(id:String,part:String)->Color:
	if not PORTRAIT_TONES.has(id):return Color.WHITE
	return Color(PORTRAIT_TONES[id][0 if part=="iris" else 1])

static func has_profile(id:String) -> bool:
	return PROFILES.has(id)

static func ex_name(id:String) -> String:
	return str(PROFILES[id][0]) if PROFILES.has(id) else ""

static func cast_shape(id:String,fallback:Vector3) -> Vector3:
	return PROFILES[id][1] if PROFILES.has(id) else fallback

static func attack_shape(id:String,fallback:Vector3) -> Vector3:
	return PROFILES[id][2] if PROFILES.has(id) else fallback

static func motif(id:String) -> String:
	return str(PROFILES[id][3]) if PROFILES.has(id) else ""
