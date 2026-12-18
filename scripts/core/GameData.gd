extends Node

## Static catalog of all 20 toys across 5 tabs (including 4 SECRET "???" Super-Weapons),
## interactive Mission challenges, 4 room themes, and 8 Buddy outfits.

const LAYER_WALLS := 1
const LAYER_RAGDOLL := 2
const LAYER_TOYS := 4
const LAYER_ZONES := 8

# Global anti-clutter & auto-cleanup lifetimes (keeps screen calm & responsive for babies & kids!)
const DECAL_LIFETIME_SEC := 8.0
const MAX_WALL_DECALS := 16
const BODY_SPLAT_LIFETIME_SEC := 7.0
const MAX_BODY_SPLATS := 5
const PROP_LIFETIME_SEC := 7.0
const MAX_PROPS := 5
const TRAMPOLINE_LIFETIME_SEC := 8.0
const MACHINE_IDLE_LIFETIME_SEC := 8.0
const TORNADO_LIFETIME_SEC := 5.5
const TREASURE_LIFETIME_SEC := 10.0

const TOYS: Array[Dictionary] = [
	# Tab 0 — Slapstick & Fun (3 starter toys free + Bounce unlocked via Mission/Coins!)
	{"id": "glove", "tab": 0, "name": "Punch", "hint": "Tap anywhere to PUNCH Buddy!", "icon": "res://assets/icons/toy_03.png", "cost": 0, "secret": false},
	{"id": "popgun", "tab": 0, "name": "Pop Gun", "hint": "Tap or hold to rapid-fire corks!", "icon": "res://assets/icons/toy_popgun.png", "cost": 0, "secret": false},
	{"id": "feather", "tab": 0, "name": "Tickle", "hint": "Rub Buddy to make him giggle!", "icon": "res://assets/icons/toy_02.png", "cost": 0, "secret": false},
	{"id": "trampoline", "tab": 0, "name": "Bounce", "hint": "Place a MEGA Trampoline! Launches Buddy to the ceiling!", "icon": "res://assets/icons/toy_04.png", "cost": 30, "secret": false},

	# Tab 1 — Splats & Zappers (Unlock via Missions, KO Level-Ups, or Coins!)
	{"id": "pie", "tab": 1, "name": "Pie", "hint": "Slaps whipped cream right on Buddy's face!", "icon": "res://assets/icons/toy_06.png", "cost": 25, "secret": false},
	{"id": "paintball", "tab": 1, "name": "Paint", "hint": "Hold to cover Buddy & the wall in neon paint!", "icon": "res://assets/icons/toy_05.png", "cost": 35, "secret": false},
	{"id": "balloon", "tab": 1, "name": "Water", "hint": "Soaks Buddy dripping wet & washes paint/soot off!", "icon": "res://assets/icons/toy_07.png", "cost": 40, "secret": false},
	{"id": "zapper", "tab": 1, "name": "Zapper", "hint": "Zaps Buddy with flashing cartoon electric shock!", "icon": "res://assets/icons/toy_zapper.png", "cost": 55, "secret": false},

	# Tab 2 — Big Guns & Boom
	{"id": "bomb", "tab": 2, "name": "Mega Bomb", "hint": "Drops a huge ticking cartoon bomb — KABOOM!", "icon": "res://assets/icons/toy_15.png", "cost": 50, "secret": false},
	{"id": "plunger", "tab": 2, "name": "Plunger", "hint": "Fires giant suction plungers straight at your tap!", "icon": "res://assets/icons/toy_plunger.png", "cost": 65, "secret": false},
	{"id": "bazooka", "tab": 2, "name": "Rocket", "hint": "Launches a massive whistling cartoon rocket!", "icon": "res://assets/icons/toy_bazooka.png", "cost": 80, "secret": false},
	{"id": "anvil", "tab": 2, "name": "Anvil", "hint": "Drops a heavy squeaky plush anvil from above!", "icon": "res://assets/icons/toy_16.png", "cost": 95, "secret": false},

	# Tab 3 — Funny Machines & Magic
	{"id": "chipper", "tab": 3, "name": "Chipper", "hint": "Toss Buddy in to shred plush stuffing & re-poof!", "icon": "res://assets/icons/toy_chipper.png", "cost": 75, "secret": false},
	{"id": "mixer", "tab": 3, "name": "Washer", "hint": "Watch Buddy spin dizzy inside the soapy drum!", "icon": "res://assets/icons/toy_mixer.png", "cost": 90, "secret": false},
	{"id": "freeze", "tab": 3, "name": "Freeze", "hint": "Freezes Buddy into a shatterable sliding ice cube!", "icon": "res://assets/icons/toy_13.png", "cost": 60, "secret": false},
	{"id": "balls", "tab": 3, "name": "Ducks", "hint": "Toss squeaky ducks & bouncy balls (auto-clean)!", "icon": "res://assets/icons/toy_09.png", "cost": 45, "secret": false},

	# Tab 4 — SECRET "???" SUPER-WEAPONS (Unlocked ONLY via Interactive Missions!)
	{"id": "flame", "tab": 4, "name": "Flamer", "hint": "Hold to roast Buddy cartoon-toasty! Cool with Water!", "icon": "res://assets/icons/toy_flame.png", "cost": 0, "secret": true, "unlock_hint": "Complete Missions to reveal!"},
	{"id": "saw", "tab": 4, "name": "Buzzsaw", "hint": "Hold & drag the spinning saw to spray plush fluff!", "icon": "res://assets/icons/toy_saw.png", "cost": 0, "secret": true, "unlock_hint": "Complete Missions to reveal!"},
	{"id": "laser", "tab": 4, "name": "Mega Laser", "hint": "Calls a giant orbital sky beam straight down!", "icon": "res://assets/icons/toy_laser.png", "cost": 0, "secret": true, "unlock_hint": "Complete Missions to reveal!"},
	{"id": "tornado", "tab": 4, "name": "Tornado", "hint": "Spawns a roaring twister that hurls Buddy everywhere!", "icon": "res://assets/icons/toy_tornado.png", "cost": 0, "secret": true, "unlock_hint": "Complete Missions to reveal!"},
]

# Interactive sequential Missions that keep kids hooked & unlock exciting toys + Secret Super-Weapons!
const MISSIONS: Array[Dictionary] = [
	{"id": "m_hit", "event": "hit", "goal": 5, "text": "Punch or Shoot Buddy 5x", "unlock": "pie"},
	{"id": "m_ceiling", "event": "ceiling", "goal": 1, "text": "Fling Buddy into the CEILING!", "unlock": "trampoline"},
	{"id": "m_splat", "event": "splat", "goal": 4, "text": "Splat Buddy with 4 Pies/Paint", "unlock": "bomb"},
	{"id": "m_blast", "event": "blast", "goal": 2, "text": "Blast Buddy with 2 Mega Bombs!", "unlock": "bazooka"},
	{"id": "m_rocket", "event": "zap_or_rocket", "goal": 3, "text": "Hit Buddy with 3 Rockets/Zaps", "unlock": "chipper"},
	{"id": "m_chipper", "event": "chipper_run", "goal": 1, "text": "Put Buddy in the Wood Chipper!", "unlock": "mixer"},
	{"id": "m_washer", "event": "mixer_run", "goal": 1, "text": "Spin Buddy in the Washer!", "unlock": "flame"},
	{"id": "m_flame", "event": "fire_hit", "goal": 3, "text": "Toast Buddy with the Flamer 3x!", "unlock": "saw"},
	{"id": "m_saw", "event": "saw_hit", "goal": 3, "text": "Spray fluff with Buzzsaw 3x!", "unlock": "laser"},
	{"id": "m_laser", "event": "laser_hit", "goal": 2, "text": "Blast Buddy with Mega Laser 2x!", "unlock": "tornado"},
]

# KO Level-Up auto-unlock order (standard toys only — Secret Tab 5 stays Mission-exclusive!)
const KO_UNLOCK_ORDER: Array[String] = [
	"paintball",
	"balloon",
	"zapper",
	"plunger",
	"freeze",
	"balls",
	"anvil",
	"pie",
	"trampoline",
	"bomb",
	"bazooka",
	"chipper",
	"mixer",
]

const TAB_ICONS: Array[String] = [
	"res://assets/icons/tab_1.png",
	"res://assets/icons/tab_2.png",
	"res://assets/icons/tab_3.png",
	"res://assets/icons/tab_4.png",
	"res://assets/icons/tab_5.png",
]

const ROOMS: Array[Dictionary] = [
	{
		"id": "playroom",
		"name": "Sunny Playroom",
		"bg": "res://assets/sprites/rooms/room_playroom.png",
		"gravity_scale": 1.0,
		"floor_friction": 0.55,
		"floor_bounce": 0.35,
	},
	{
		"id": "space",
		"name": "Space Station",
		"bg": "res://assets/sprites/rooms/room_space.png",
		"gravity_scale": 0.58,
		"floor_friction": 0.45,
		"floor_bounce": 0.48,
	},
	{
		"id": "park",
		"name": "Backyard Park",
		"bg": "res://assets/sprites/rooms/room_park.png",
		"gravity_scale": 1.0,
		"floor_friction": 0.62,
		"floor_bounce": 0.52,
	},
	{
		"id": "candy",
		"name": "Candy Ice Castle",
		"bg": "res://assets/sprites/rooms/room_candy.png",
		"gravity_scale": 1.0,
		"floor_friction": 0.08,
		"floor_bounce": 0.42,
	},
]

const OUTFITS: Array[Dictionary] = [
	{"id": "default", "name": "Cozy Buddy", "icon": "res://assets/sprites/buddy/head_laughing.png", "cost": 0},
	{"id": "pirate", "name": "Pirate Hat", "icon": "res://assets/sprites/outfits/pirate_hat.png", "cost": 0},
	{"id": "crown", "name": "Royal Crown", "icon": "res://assets/sprites/outfits/crown.png", "cost": 0},
	{"id": "astronaut", "name": "Astronaut", "icon": "res://assets/sprites/outfits/astronaut_helmet.png", "cost": 40},
	{"id": "superhero", "name": "Superhero", "icon": "res://assets/sprites/outfits/superhero_mask.png", "cost": 55},
	{"id": "dino", "name": "Dino Hoodie", "icon": "res://assets/sprites/outfits/dino_hoodie.png", "cost": 70},
	{"id": "clown", "name": "Silly Clown", "icon": "res://assets/sprites/outfits/clown_wig.png", "cost": 85},
	{"id": "beanie", "name": "Cozy Beanie", "icon": "res://assets/sprites/outfits/winter_beanie.png", "cost": 45},
]

const PAINT_COLORS: Array[Color] = [
	Color(1.0, 0.24, 0.46),
	Color(0.16, 0.78, 1.0),
	Color(1.0, 0.80, 0.14),
	Color(0.30, 0.90, 0.40),
	Color(0.74, 0.34, 1.0),
	Color(1.0, 0.48, 0.14),
]


func get_toy(toy_id: String) -> Dictionary:
	for t in TOYS:
		if t["id"] == toy_id:
			return t
	return TOYS[0]


func get_toys_for_tab(tab_idx: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in TOYS:
		if int(t["tab"]) == tab_idx:
			out.append(t)
	return out


func get_room(room_id: String) -> Dictionary:
	for r in ROOMS:
		if r["id"] == room_id:
			return r
	return ROOMS[0]


func get_outfit(outfit_id: String) -> Dictionary:
	for o in OUTFITS:
		if o["id"] == outfit_id:
			return o
	return OUTFITS[0]
