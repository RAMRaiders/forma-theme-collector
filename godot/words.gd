# What the Collector says of a game, shared by its views: regions and languages by name, dates,
# how much a game was played; and each system's case (its box's shape, the made-up box for games
# with none), read once.
extends RefCounted

const DIR := "res://themes/collector/"

const REGIONS := { "wor": "World", "us": "USA", "eu": "Europe", "jp": "Japan",
	"uk": "United Kingdom", "fr": "France", "de": "Germany", "es": "Spain", "it": "Italy",
	"nl": "Netherlands", "se": "Sweden", "br": "Brazil", "kr": "Korea", "cn": "China",
	"tw": "Taiwan", "au": "Australia", "ca": "Canada", "asi": "Asia" }
const LANGUAGES := { "en": "English", "fr": "French", "de": "German", "es": "Spanish",
	"it": "Italian", "pt": "Portuguese", "pt-br": "Portuguese (Brazil)", "nl": "Dutch",
	"sv": "Swedish", "da": "Danish", "fi": "Finnish", "no": "Norwegian", "pl": "Polish",
	"ru": "Russian", "ja": "Japanese", "ko": "Korean", "zh": "Chinese" }
## Systems whose games' descriptions are arcade histories.
const ARCADE := ["mame", "fbneo", "neogeo", "naomi", "naomi2", "atomiswave", "cps1", "cps2",
	"cps3", "model2", "model3", "daphne", "hikaru", "triforce", "chihiro", "lindbergh", "gaelco",
	"segastv", "namco2x6", "arcade"]

## Each system's case: `{ system: [width over height, depth over height] }`, `*` for others.
static var _cases := {}
## The made-up box, for games with none: front and back.
static var _made_up := {}


## A system's case: [width over height, depth over height].
static func case_of(system: String) -> Array:
	if _cases.is_empty():
		var read = JSON.parse_string(FileAccess.get_file_as_string(DIR + "cases.json"))
		_cases = read if read is Dictionary else { "*": [0.71, 0.074] }
	return _cases.get(system, _cases.get("*", [0.71, 0.074]))


## The made-up box's `front` or `back`.
static func made_up(side: String) -> Texture2D:
	if not _made_up.has(side):
		var image := Image.new()
		_made_up[side] = ImageTexture.create_from_image(image) if image.load_svg_from_string(FileAccess.get_file_as_string(DIR + "art/box-%s.svg" % side), 1.0) == OK else null
	return _made_up[side]


## `1985-09-13` → `13 Sep 1985`; `01-01` stands for the year only.
static func date(iso: String) -> String:
	var parts := iso.substr(0, 10).split("-")
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	if parts.size() < 2 or (parts[1] == "01" and (parts.size() < 3 or parts[2] == "01")):
		return parts[0]
	var month: String = months[clampi(int(parts[1]) - 1, 0, 11)]
	if parts.size() >= 3 and parts[2] != "01":
		return "%d %s %s" % [int(parts[2]), month, parts[0]]
	return "%s %s" % [month, parts[0]]


## `us,eu` → `USA, Europe`; unknown codes as they are, upper-case.
static func names(codes: String, table: Dictionary) -> String:
	var out: Array[String] = []
	for code in RegEx.create_from_string("[,;/ ]+").sub(codes, ",", true).split(",", false):
		out.append(table.get(code.to_lower(), code.to_upper()))
	return ", ".join(out)


## How long ago `iso` was: `today`, `4 days ago`, `2 years ago`.
static func ago(iso: String) -> String:
	var days := int((Time.get_unix_time_from_system() - Time.get_unix_time_from_datetime_string(iso)) / 86400.0)
	return "today" if days <= 0 else ("yesterday" if days == 1 else ("%d days ago" % days if days < 30 else ("%d months ago" % (days / 30) if days < 365 else "%d years ago" % (days / 365))))
