extends Node

## Static catalog of all 16 toys (4 tabs; Grab Hand is a dedicated bottom-right button),
## 4 room themes, 8 outfits, and KO Level-Up unlock progression.

const LAYER_WALLS := 1
const LAYER_RAGDOLL := 2
const LAYER_TOYS := 4
const LAYER_ZONES := 8

const TOYS: Array[Dictionary] = [
	# Tab 0 — Slapstick & Fun (All 4 FREE from second 1!)
	{"id": "glove", "tab": 0, "name": "Punch", "hint": "Tap anywhere to PUNCH!", "icon": "res://assets/icons/toy_03.png", "cost": 0},
	{"id": "popgun", "tab": 0, "name": "Pop Gun", "hint": "Tap or hold to BLAST corks!", "icon": "res://assets/icons/toy_popgun.png", "cost": 0},
	{"id": "feather", "tab": 0, "name": "Tickle", "hint": "Rub Buddy to make him GIGGLE!", "icon": "res://assets/icons/toy_02.png", "cost": 0},
	{"id": "trampoline", "tab": 0, "name": "Bounce", "hint": "Tap to place a bouncy Trampoline!", "icon": "res://assets/icons/toy_04.png", "cost": 0},

	# Tab 1 — Splats & Zappers (All 4 FREE from second 1!)
	{"id": "paintball", "tab": 1, "name": "Paint", "hint": "Tap or hold to SPLAT paint!", "icon": "res://assets/icons/toy_05.png", "cost": 0},
	{"id": "pie", "tab": 1, "name": "Pie", "hint": "Tap anywhere to throw a Cream Pie!", "icon": "res://assets/icons/toy_06.png", "cost": 0},
	{"id": "balloon", "tab": 1, "name": "Water", "hint": "Tap to SPLASH & wash paint!", "icon": "res://assets/icons/toy_07.png", "cost": 0},
	{"id": "zapper", "tab": 1, "name": "Zapper", "hint": "Tap to ZAP Buddy with silly sparks!", "icon": "res://assets/icons/toy_zapper.png", "cost": 0},

	# Tab 2 — Big Guns & Boom (Unlock via KO Bar OR Coins!)
	{"id": "plunger", "tab": 2, "name": "Plunger", "hint": "Tap to shoot a giant Plunger!", "icon": "res://assets/icons/toy_plunger.png", "cost": 30},
	{"id": "bazooka", "tab": 2, "name": "Rocket", "hint": "Tap to launch a cartoon Rocket!", "icon": "res://assets/icons/toy_bazooka.png", "cost": 55},
	{"id": "bomb", "tab": 2, "name": "Bomb", "hint": "Tap to drop a ticking Popcorn Bomb!", "icon": "res://assets/icons/toy_15.png", "cost": 75},
	{"id": "anvil", "tab": 2, "name": "Anvil", "hint": "Tap to drop a heavy Plush Anvil!", "icon": "res://assets/icons/toy_16.png", "cost": 95},

	# Tab 3 — Funny Machines & Magic (Unlock via KO Bar OR Coins!)
	{"id": "chipper", "tab": 3, "name": "Chipper", "hint": "Tap to spawn Cartoon Chipper! Toss Buddy in!", "icon": "res://assets/icons/toy_chipper.png", "cost": 50},
	{"id": "mixer", "tab": 3, "name": "Spinner", "hint": "Tap to spawn Spin-Cycle Washer!", "icon": "res://assets/icons/toy_mixer.png", "cost": 70},
	{"id": "freeze", "tab": 3, "name": "Freeze", "hint": "Tap Buddy to freeze him in an Ice Cube!", "icon": "res://assets/icons/toy_13.png", "cost": 40},
	{"id": "balls", "tab": 3, "name": "Ducks", "hint": "Tap to toss squeaky Ducks & Balls!", "icon": "res://assets/icons/toy_09.png", "cost": 35},
]

# Order in which filling the KO Progress Bar automatically unlocks crazy new machines & guns!
const KO_UNLOCK_ORDER: Array[String] = [
	"chipper",
	"plunger",
	"bazooka",
	"mixer",
	"bomb",
	"freeze",
	"anvil",
	"balls",
]

const TAB_ICONS: Array[String] = [
	"res://assets/icons/tab_1.png",
	"res://assets/icons/tab_2.png",
	"res://assets/icons/tab_3.png",
	"res://assets/icons/tab_4.png",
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
	Color(1.0, 0.28, 0.46),
	Color(0.20, 0.78, 1.0),
	Color(1.0, 0.80, 0.16),
	Color(0.36, 0.88, 0.42),
	Color(0.72, 0.36, 1.0),
	Color(1.0, 0.50, 0.18),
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
