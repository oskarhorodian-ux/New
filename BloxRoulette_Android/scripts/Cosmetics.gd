extends RefCounted
class_name Cosmetics

const GUN_SKINS := {
	"classic": {"name": "CLASSIC PUMP", "price": 0, "color": "#51483e", "accent": "#8c6840"},
	"rusty": {"name": "RUSTY OLD", "price": 150, "color": "#46301f", "accent": "#786044"},
	"bone": {"name": "BONE WHITE", "price": 300, "color": "#ded7c2", "accent": "#77736a"},
	"blood": {"name": "BLOOD STEEL", "price": 450, "color": "#780c12", "accent": "#d33b42"},
	"toxic": {"name": "TOXIC WASTE", "price": 600, "color": "#203d19", "accent": "#78ef50"},
	"frost": {"name": "FROSTBITE", "price": 800, "color": "#a8d7ef", "accent": "#d7f4ff"},
	"gold": {"name": "GOLD PLATED", "price": 900, "color": "#d8ae43", "accent": "#f8dc80"},
	"sakura": {"name": "SAKURA", "price": 1000, "color": "#e78eaf", "accent": "#ffd9e8"},
	"carbon": {"name": "CARBON FURY", "price": 1300, "color": "#171719", "accent": "#ff781e"},
	"void": {"name": "VOID", "price": 1500, "color": "#09090d", "accent": "#e01828"},
	"royal": {"name": "ROYAL VIOLET", "price": 1800, "color": "#54228c", "accent": "#d6b44d"},
	"lava": {"name": "LAVA CORE", "price": 2500, "color": "#24100a", "accent": "#ff5b12"}
}

const DEALER_ACCESSORIES := {
	"eyepatch": {"name": "EYEPATCH", "price": 150},
	"shades": {"name": "SHADES", "price": 250},
	"mustache": {"name": "MUSTACHE", "price": 200},
	"bowtie": {"name": "BOW TIE", "price": 250},
	"cigar": {"name": "BIG CIGAR", "price": 300},
	"tophat": {"name": "TOP HAT", "price": 350},
	"beanie": {"name": "BLACK BEANIE", "price": 350},
	"monocle": {"name": "GOLD MONOCLE", "price": 400},
	"partyhat": {"name": "PARTY HAT", "price": 500},
	"halo": {"name": "HALO", "price": 600},
	"cowboy": {"name": "COWBOY HAT", "price": 650},
	"horns": {"name": "DEVIL HORNS", "price": 700},
	"headphones": {"name": "DJ HEADPHONES", "price": 750},
	"chain": {"name": "GOLD CHAIN", "price": 800},
	"gasmask": {"name": "GAS MASK", "price": 950},
	"viking": {"name": "VIKING HELM", "price": 1100},
	"crown": {"name": "GOLDEN CROWN", "price": 1200},
	"visor": {"name": "NEON VISOR", "price": 1400}
}

static func get_item(category: String, item_id: String) -> Dictionary:
	if category == "gun":
		return GUN_SKINS.get(item_id, {})
	return DEALER_ACCESSORIES.get(item_id, {})
