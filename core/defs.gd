class_name AoDDefs
## Constantes y reglas globales de Age of Darkness: Auto Chess.
## Todos los valores de balance viven aquí o en AoDHeroData para poder editarlos sin tocar lógica.

const RULES_VERSION := 3
const EXPANSION_RULES_VERSION := 5
const GAME_TITLE := "Age of Darkness"
const GAME_SUBTITLE := "Auto Chess"

# --- Tablero ---
const BOARD_SIZE := 8
const PLAYER_ROWS := [4, 5, 6, 7]
const ENEMY_ROWS := [0, 1, 2, 3]
const BENCH_SIZE := 8
const SHOP_SIZE := 5

# --- Economía ---
const START_GOLD := 6
const START_LEVEL := 2
const START_HP := 100
const MAX_LEVEL := 8
const EXPANSION_MAX_LEVEL := 12
const EXPANSION_STAGE_ROUNDS := 6
const EXPANSION_MAX_ROUNDS := 24
const EXPANSION_XP := {2:4,3:6,4:8,5:12,6:16,7:22,8:28,9:34,10:42,11:50}
const REROLL_COST := 2
const XP_COST_GOLD := 4
const XP_AMOUNT := 4
const BASE_INCOME := 5
const WIN_BONUS := 1
const MAX_INTEREST := 5
const ROUND_XP := 2

# --- Fases ---
const PREP_TIME := 35.0
const COMBAT_TIME := 45.0
const STEPS_PER_SECOND := 20
const MAX_COMBAT_STEPS := 900
const MAX_ROUNDS := 15

# --- Combate ---
const MOVE_COOLDOWN := 5
const BASIC_IMPACT_DELAY := 4
const ABILITY_IMPACT_DELAY := 6
const BASIC_MANA := 20
const DEFENDER_MANA := 10
const MANA_MAX := 100
const STUN_1S := 20
const MIN_DAMAGE := 1

# --- Pacto del Eclipse ---
const PACT_CHARGE_PER_HIT := 20
const PACT_MAX_CHARGE := 100

# --- Estrellas ---
const STAR_MULT := [1.0, 1.6, 2.5]
const STAR_COPIES := [1, 3, 9]

# --- Probabilidades de tienda por coste (1, 2, 3) según nivel ---
const SHOP_ODDS := {
        2: [65, 30, 5],
        3: [65, 30, 5],
        4: [45, 40, 15],
        5: [45, 40, 15],
        6: [25, 45, 30],
        7: [25, 45, 30],
        8: [25, 45, 30],
}

# Five-rarity test rotation; the classic table remains untouched.
const EXPANSION_SHOP_ODDS := {
	2:[75,25,0,0,0],3:[60,35,5,0,0],4:[45,40,15,0,0],
	5:[35,35,22,8,0],6:[25,30,27,15,3],7:[18,25,28,22,7],8:[12,21,28,26,13],
	9:[8,18,27,29,18],10:[6,14,26,30,24],11:[4,11,22,33,30],12:[3,8,19,34,36]
}

# --- Daño de resolución ---
const BASE_ROUND_DAMAGE := 4
const DRAW_ROUND_DAMAGE := 3
const SURVIVOR_DAMAGE := 2

enum Phase { PREP, LOCK, COMBAT, RESOLUTION, ENDED }
enum Side { PLAYER = 0, ENEMY = 1 }
enum Mode { NORMAL, TRAINING, EXPANSION, EXPANSION_PRACTICE }
enum UnitLocation { BENCH, BOARD }


## Redondeo al entero más cercano con mitad hacia arriba (regla del prompt).
static func round_half_up(value: float) -> int:
        return int(floor(value + 0.5))


## Porcentaje entero con floor (proporciones enteras).
static func pct(base: int, percent: int) -> int:
        return int(base * percent / 100)


## Distancia ortogonal (Manhattan). Una casilla = un paso.
static func manhattan(a: Vector2i, b: Vector2i) -> int:
        return abs(a.x - b.x) + abs(a.y - b.y)


## Vecinos ortogonales en orden fijo para determinismo.
static func neighbors(pos: Vector2i) -> Array:
        return [
                pos + Vector2i(0, -1),
                pos + Vector2i(0, 1),
                pos + Vector2i(-1, 0),
                pos + Vector2i(1, 0),
        ]


static func in_board(pos: Vector2i) -> bool:
        return pos.x >= 0 and pos.x < BOARD_SIZE and pos.y >= 0 and pos.y < BOARD_SIZE


## Filas válidas para un bando.
static func row_for_side(side: int, row: int) -> bool:
        if side == Side.PLAYER:
                return row >= 4 and row <= 7
        return row >= 0 and row <= 3


static func expanded(mode: int) -> bool:
        return mode in [Mode.EXPANSION,Mode.EXPANSION_PRACTICE]

static func level_cap(mode: int) -> int:
        return EXPANSION_MAX_LEVEL if expanded(mode) else MAX_LEVEL

static func xp_needed(level: int,mode: int) -> int:
        return int(EXPANSION_XP.get(level,0)) if expanded(mode) else 2*level

static func stage(round: int) -> int:
        return 1 + int((maxi(1,round)-1)/EXPANSION_STAGE_ROUNDS)

static func wave(round: int) -> int:
        return 1 + (maxi(1,round)-1)%EXPANSION_STAGE_ROUNDS

static func stage_label(round: int) -> String:
        return "%d-%d" % [stage(round),wave(round)]

static func expansion_round_xp(round: int) -> int:
        return mini(5,stage(round)+1)

static func expansion_income(round: int,bank: int,won: bool,streak: int) -> int:
        var act := stage(round)
        var base := mini(8,4+act)
        var interest := mini(mini(5,2+act),int(maxi(0,bank)/10))
        return base + interest + (1 if won else 0) + mini(2,int(maxi(0,streak)/3))

static func expansion_damage(round: int,survivors: int) -> int:
        return 2 + 2*stage(round) + mini(10,maxi(0,survivors))
