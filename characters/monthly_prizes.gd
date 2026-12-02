extends RefCounted

const TOTAL_WEIGHT := 100
const DUPLICATE_DIAMONDS := 10
const PRIZES := [
	{
		"name": "Gold pouch", "contents": "50 gold", "weight": 30,
		"color": Color("#ce914a"), "gold": 50,
	},
	{
		"name": "Potion bundle", "contents": "10 healing + 10 mana", "weight": 30,
		"color": Color("#9954ab"), "items": {"healing_potion": 10, "mana_potion": 10},
	},
	{
		"name": "Lantern oil", "contents": "50 bottles", "weight": 25,
		"color": Color("#3f9e9b"), "items": {"lantern_oil": 50},
	},
	{
		"name": "Prismatic armor", "contents": "Scales with your level", "weight": 5,
		"color": Color("#f19dca"), "items": {"prismatic_armor": 1}, "unique": "prismatic_armor",
	},
	{
		"name": "Prismatic sword", "contents": "Scales with your level", "weight": 5,
		"color": Color("#82deed"), "items": {"prismatic_sword": 1}, "unique": "prismatic_sword",
	},
	{
		"name": "Wisp fox", "contents": "Wheel-exclusive companion", "weight": 5,
		"color": Color("#e9d774"), "items": {"wisp_fox": 1}, "unique": "wisp_fox",
	},
]

const MONTHS := [
	"January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December",
]


static func current_month() -> int:
	return month_key(Time.get_date_dict_from_system())


static func month_key(date: Dictionary) -> int:
	return int(date["year"]) * 12 + int(date["month"]) - 1


static func first_day_of_month(month: int) -> String:
	@warning_ignore("integer_division")
	var year := month / 12
	return "%s 1, %d" % [MONTHS[month % 12], year]


static func prize_index(ticket: int) -> int:
	for index in PRIZES.size():
		ticket -= PRIZES[index]["weight"]
		if ticket <= 0:
			return index
	return PRIZES.size() - 1


static func grant(index: int, gold: int, items: Dictionary, already_owned: bool = false) -> Dictionary:
	var prize: Dictionary = PRIZES[index]
	var unique_item: String = prize.get("unique", "")
	var next_items := items.duplicate()
	var next_gold := gold
	var diamonds := 0
	var message := "You won %s." % prize["contents"]
	if prize.has("items") and unique_item.is_empty():
		message = "%s added to your bag." % prize["name"]
	if not unique_item.is_empty() and (already_owned or next_items.has(unique_item)):
		diamonds = DUPLICATE_DIAMONDS
		message = "%s already unlocked. You received %d diamonds." % [prize["name"], diamonds]
	else:
		next_gold += int(prize.get("gold", 0))
		var rewards: Dictionary = prize.get("items", {})
		for item: String in rewards:
			next_items[item] = int(next_items.get(item, 0)) + int(rewards[item])
		if not unique_item.is_empty():
			message = "%s unlocked. Open Bag to use it." % prize["name"]
	return {"gold": next_gold, "items": next_items, "diamonds": diamonds, "message": message}
