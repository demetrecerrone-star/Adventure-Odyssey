extends RefCounted

const BODIES := ["Man", "Woman"]
const HAIR := [
	[
		"Buzz cut", "Crew cut", "Short crop", "French crop", "Side part",
		"Comb-over", "Undercut", "Swept fringe", "Quiff", "Pompadour",
		"Faux hawk", "Mohawk", "Spikes", "Tight curls", "Short locs",
		"Long locs", "Shag", "Mullet", "Slicked back", "Top knot",
	],
	[
		"Pixie cut", "Long pixie", "Blunt bob", "Side-part bob", "Lob",
		"Beach waves", "Loose curls", "Afro", "Coily bob", "Long straight",
		"Side braid", "Twin braids", "Crown braid", "Low ponytail", "High ponytail",
		"Curly ponytail", "Low bun", "High bun", "Half-up", "Curtain fringe",
	],
]
const OUTFITS := [
	[
		"Road tunic", "Scout vest", "Pilgrim mantle", "Merchant doublet", "Scholar's robe",
		"Farrier's apron", "Woodsman's wraps", "Court coat", "Dune wanderer", "Minstrel's garb",
	],
	[
		"Road tunic", "Woodland wrap", "Scout coat", "Market jacket", "Scribe's robe",
		"Village dress", "Alchemist's apron", "Court dress", "Desert wraps", "Festival dress",
	],
]
const DEFAULT_HAIR := [7, 6]
const EYE_STYLES := ["Almond", "Round", "Hooded", "Narrow", "Wide", "None"]
const BROW_STYLES := ["Soft", "Straight", "Arched", "Sharp", "None"]
const FACE_MARKS := ["None", "Brow scar", "Nose scar", "Cheek scar", "Jaw scar", "Freckles", "Beauty mark"]
const NAME_LIMIT := 24


static func defaults() -> Dictionary:
	return {
		"body": 0,
		"hair": DEFAULT_HAIR[0],
		"outfit": 0,
		"skin_color": Color("#cb8a5e"),
		"eye_color": Color("#76bd65"),
		"right_eye_color": Color("#76bd65"),
		"hair_color": Color("#9d6348"),
		"eye_style": 0,
		"brow_style": 0,
		"face_mark": 0,
	}


static func is_valid(profile: Variant) -> bool:
	if not profile is Dictionary:
		return false

	var character_name: Variant = profile.get("name")
	var body: Variant = profile.get("body")
	if not character_name is String or character_name.strip_edges().is_empty() or character_name.length() > NAME_LIMIT:
		return false
	if not _is_index(body, BODIES.size()):
		return false
	return (
		_is_index(profile.get("hair"), HAIR[body].size())
		and _is_index(profile.get("outfit"), OUTFITS[body].size())
		and profile.get("skin_color") is Color
		and profile.get("eye_color") is Color
		and profile.get("right_eye_color", profile["eye_color"]) is Color
		and profile.get("hair_color") is Color
		and _is_index(profile.get("eye_style", 0), EYE_STYLES.size())
		and _is_index(profile.get("brow_style", 0), BROW_STYLES.size())
		and _is_index(profile.get("face_mark", 0), FACE_MARKS.size())
	)


static func _is_index(value: Variant, count: int) -> bool:
	return value is int and value >= 0 and value < count
