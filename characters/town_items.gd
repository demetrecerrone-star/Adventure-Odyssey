extends RefCounted

const STARTING_GOLD := 30
const EQUIPMENT := ["prismatic_armor", "prismatic_sword", "wisp_fox"]
const CATALOG := {
	"trail_bread": {"name": "Trail bread", "price": 3},
	"healing_potion": {"name": "Small healing potion", "price": 6},
	"mana_potion": {"name": "Small mana potion", "price": 8},
	"travel_rations": {"name": "Travel rations", "price": 5},
	"lantern_oil": {"name": "Lantern oil", "price": 7},
	"training_sword": {"name": "Training sword", "price": 9, "level": 1},
	"iron_sword": {"name": "Iron sword", "price": 24, "level": 5},
	"steel_sword": {"name": "Steel sword", "price": 45, "level": 10},
	"padded_vest": {"name": "Padded vest", "price": 8, "level": 1},
	"wooden_shield": {"name": "Wooden shield", "price": 10, "level": 1},
	"iron_mail": {"name": "Iron mail", "price": 26, "level": 5},
	"steel_plate": {"name": "Steel plate", "price": 48, "level": 10},
	"copper_charm": {"name": "Copper charm", "price": 6, "level": 1},
	"silver_ring": {"name": "Silver ring", "price": 18, "level": 5},
	"amber_amulet": {"name": "Amber amulet", "price": 32, "level": 10},
	"prismatic_armor": {"name": "Prismatic armor", "stat": "Defense", "base": 5, "per_level": 2},
	"prismatic_sword": {"name": "Prismatic sword", "stat": "Power", "base": 6, "per_level": 2},
	"wisp_fox": {"name": "Wisp fox"},
}


static func inventory_from_profile(profile: Dictionary) -> Dictionary:
	var gold := STARTING_GOLD
	var items := {}
	var inventory: Variant = profile.get("town_inventory")
	if inventory is Dictionary:
		var saved_gold: Variant = inventory.get("gold")
		if saved_gold is int and saved_gold >= 0:
			gold = saved_gold
		var saved_items: Variant = inventory.get("items")
		if saved_items is Dictionary:
			for key: Variant in saved_items:
				var quantity: Variant = saved_items[key]
				if key is String and quantity is int and quantity > 0:
					items[key] = quantity
	return {"gold": gold, "items": items}


static func scaling_detail(item: String, level: int) -> String:
	var details: Dictionary = CATALOG[item]
	var amount := int(details["base"]) + (level - 1) * int(details["per_level"])
	return "%s %d   ·   Scales with your level" % [details["stat"], amount]
