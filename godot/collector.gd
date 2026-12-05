# Collector: a Forma theme for a retro collection, kept as a collector keeps one.
#
# - Home: a table, a pile on it for each kind of system (consoles, handhelds, computers…): the
#   best sellers of its best-selling systems (their cartridges, discs and tapes) heaped as
#   arranged once (art/piles/, made by scripts/build-piles.mjs: the same whoever's library), a
#   paper label beside it saying what it is and what the player has of it. The one selected is
#   under the lamp, the others in its shadow; left and right go along the table.
# - A system: a page of what it is (its logo, its life, its hardware, a photo, its best sellers,
#   a fact), with the pictures and facts of each system Cyber keeps (packed with the theme).
# - A system's games: the shelf of spines, then each game graded and catalogued (shelf.gd).
#
# Everything is drawn once and kept: the piles' pictures decoded on a worker the first time
# they show, then nothing moves but what the pad moves. No endless motion.
extends FormaTheme

const DIR := "res://themes/collector/"
const BG := Color("#0b0907")
const FG := Color("#efe6d2")
const MUTED := Color("#9a8c76")
const SOFT := Color("#c9bba3")
## The accent: a warm pastel peach (and a pastel coral for headings), on the dark pages.
const BRASS := Color("#f2bd92")
const AMBER := Color("#f3a7a0")
const NEON := BRASS

## Forma's kinds (Batocera's hardware words, and virtual and educational consoles): each one's
## label colour, a soft pastel, and what its label says under its name.
const KINDS := {
	"console": ["#bfe3d3", "Plugged into the living-room TV"],
	"portable": ["#f8c9a9", "Batteries included"],
	"computer": ["#f4e3a1", "Keyboards, tapes and floppies"],
	"arcade": ["#f3bacb", "Insert coin"],
	"virtual": ["#d3c4f3", "Consoles that never needed a factory"],
	"educational": ["#bddcf4", "Learning machines"],
	"port": ["#d4e6b9", "Classics rebuilt to run natively"],
	"library": ["#e3cfeb", "Runtimes for the games made with them"],
	"system": ["#eadccb", "Settings and helpers"],
}
const OTHER := ["#efe3d0", ""]

## The home's own light: a warm cream table, plum-brown ink.
const TABLE := Color("#f1e3cd")
const INK := Color("#4b3946")
const INK_SOFT := Color("#8b7581")

## A pile's place on the table, three in sight; the heap in it, its label under the heap.
const PILE := Vector2(580, 860)
const PILE_GAP := 20.0
const PILES_LEFT := 60.0
const PILES_TOP := 90.0
const HEAP := Rect2(20, 20, 540, 560)
const TAG := Rect2(110, 640, 360, 118)

const PANEL := Rect2(70, 68, 1780, 940)
const PHOTO := Rect2(640, 250, 660, 430)

const Shelf := preload("res://themes/collector/shelf.gd")

const REGIONS := { "JP": "Japan", "NA": "North America", "EU": "Europe", "UK": "UK",
	"DE": "Germany", "KR": "Korea", "TW": "Taiwan" }

## Cyber's own notes on the systems' pictures: `{ name: { logoDark, hues… } }`.
static var _art_info := {}
## The piles' pictures, decoded once: `{ kind: Image }` (null where there is none).
static var _pile_pictures := {}

var _mono: FontVariation
var _mono_wide: FontVariation
var _sans: Font
var _sans_bold: Font
## Inter: the dossier's values, set small.
var _inter: Font

var _screen := ""
## The trail and the hints last shown: drawn again in the home's light, or the pages' dark.
var _trail_labels: Array = []
var _hints_shown: Array = []
var _items: Array = []
var _group_by := ""
var _selected := 0
var _first := 0

var _backdrop: Control
var _trail: HBoxContainer
var _fog: Control
## Forma's hint bar in the theme's fonts and colours; null on a Forma without one.
var _hints: Control
var _home: Control
var _row: Control
var _piles: Array[Control] = []
var _system: Control
var _shelf: Shelf
var _baking: Array[int] = []


func _ready() -> void:
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mono = _font("DejaVuSansMono-Bold.ttf", 1)
	_mono_wide = _font("DejaVuSansMono-Bold.ttf", 4)
	_sans = _font("DejaVuSans.ttf", 0)
	_sans_bold = _font("DejaVuSans-Bold.ttf", 0)
	_inter = _font("Inter-Regular.ttf", 0)
	if _art_info.is_empty():
		var info = JSON.parse_string(FileAccess.get_file_as_string(DIR + "systems/art.json"))
		_art_info = info if info is Dictionary else {}
	_backdrop = _holed_backdrop()
	add_child(_backdrop)
	_home = Control.new()
	# The table, a warm cream, peachier towards its edges.
	_home.add_child(Table.new())
	_home.add_child(_gradient_rect(Rect2(-480, -300, 2880, 1680), [Color("#f6d9c4", 0.0), Color("#e9b9a3", 0.55)], true))
	_row = Control.new()
	_home.add_child(_row)
	_system = Control.new()
	_shelf = Shelf.new(self)
	for screen in [_home, _system, _shelf]:
		screen.visible = false
		screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(screen)
	# Fog behind the top and bottom bars: their words read over anything, what is behind shows.
	var fog := Color(0.03, 0.024, 0.02)
	_fog = Control.new()
	_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fog.add_child(_gradient_rect(Rect2(0, 0, 1920, 120), [Color(fog, 0.85), Color(fog, 0.0)], false))
	_fog.add_child(_gradient_rect(Rect2(0, 960, 1920, 120), [Color(fog, 0.0), Color(fog, 0.85)], false))
	add_child(_fog)
	if ResourceLoader.exists("res://shell/hints.gd"):
		_hints = load("res://shell/hints.gd").new()
		_hints.margin = Vector2(60, 22)
		add_child(_hints)
	_trail = HBoxContainer.new()
	_trail.position = Vector2(60, 18)
	_trail.add_theme_constant_override("separation", -4)
	add_child(_trail)
	show_trail([])


func _font(file: String, spacing: int) -> Font:
	var base := FontFile.new()
	base.load_dynamic_font(DIR + "fonts/" + file)
	if spacing == 0:
		return base
	var variation := FontVariation.new()
	variation.base_font = base
	variation.spacing_glyph = spacing
	return variation


func _label(font: Font, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


# --- What Forma calls ------------------------------------------------------------------------

func warm_up(groups: Array, _games_sample: Array) -> void:
	await _decode_piles(groups.map(func(item: Dictionary) -> String: return str(item.get("key", ""))))


func show_screen(which: String) -> void:
	_screen = which
	_home.visible = which == "groups" and _group_by != "system"
	_system.visible = which == "groups" and _group_by == "system"
	_shelf.visible = which == "games"
	_trail.visible = which != ""
	_fog.visible = which != "" and not _on_home()
	_dress_chrome()
	if _hints:
		_hints.visible = which != ""
	_backdrop.visible = which != ""


func show_groups(items: Array, group_by: String) -> void:
	_items = items
	_group_by = group_by
	_selected = 0
	_first = 0
	for pile in _piles:
		pile.queue_free()
	_piles.clear()
	_fog.visible = _screen != "" and not _on_home()
	_dress_chrome()
	if group_by == "system":
		return
	var keys := items.map(func(item: Dictionary) -> String: return str(item.get("key", "")) if group_by == "hardware" else "")
	for i in items.size():
		var pile := _pile(items[i], keys[i])
		pile.position = Vector2(i * (PILE.x + PILE_GAP), 0)
		_row.add_child(pile)
		_piles.append(pile)
	_row.position = Vector2(PILES_LEFT, PILES_TOP)
	await _decode_piles(keys)
	for i in mini(_piles.size(), keys.size()):
		if is_instance_valid(_piles[i]) and _pile_pictures.get(keys[i]) != null:
			(_piles[i].get_node("Heap") as TextureRect).texture = ImageTexture.create_from_image(_pile_pictures[keys[i]])


func select_group(index: int, animate: bool) -> void:
	var before := _selected
	_selected = index
	if _group_by == "system":
		_show_system(_items[index] if index < _items.size() else {}, animate)
		return
	if before < _piles.size() and before != index:
		_light(_piles[before], false, animate)
	if index < _piles.size():
		_light(_piles[index], true, animate)
	# Three piles show; the table moves only when the selection would leave them.
	if index < _first:
		_first = index
	elif index > _first + 2:
		_first = index - 2
	var x := PILES_LEFT - _first * (PILE.x + PILE_GAP)
	if animate:
		create_tween().tween_property(_row, "position:x", x, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_row.position.x = x


func show_games(games: Array) -> void:
	_shelf.show_games(games)


func select_game(index: int, _animate: bool) -> void:
	_shelf.select(index)


func page_size() -> int:
	return 10


func video_area() -> Rect2:
	return _shelf.video_area() if _screen == "games" else Rect2()


## The video comes a moment after the shelf of spines goes.
func video_wait() -> float:
	return Shelf.VIDEO_AFTER


func turns() -> bool:
	return _screen == "games" and _shelf.turns()


func turn(direction: int) -> bool:
	return _shelf.turn(direction)


func pressed() -> void:
	_shelf.pressed()


func rest(on: bool) -> void:
	_shelf.rest(on)


func show_hints(hints: Array) -> bool:
	if _hints == null:
		return false
	_hints_shown = hints
	var home := _on_home()
	_hints.font = _sans
	_hints.font_size = 20
	_hints.words = INK_SOFT if home else MUTED
	_hints.key_words = INK if home else FG
	_hints.key_fill = Color(INK, 0.1) if home else Color("#2a2018")
	_hints.lit = Color("#e58a9b") if home else BRASS
	_hints.show_hints(hints)
	return true


## On the home (the table), where the light is.
func _on_home() -> bool:
	return _screen == "groups" and _group_by != "system"


## The trail and the hints drawn again in the light of the screen now showing.
func _dress_chrome() -> void:
	show_trail(_trail_labels)
	if _hints != null and not _hints_shown.is_empty():
		show_hints(_hints_shown)


func video_shown(on: bool) -> void:
	var area := video_area()
	_shelf.video_shown(on)
	_cut(_backdrop.get_meta("holed"), area)
	_backdrop.get_meta("whole").visible = not on
	_backdrop.get_meta("holed").visible = on


func show_message(text: String) -> void:
	if _screen == "games":
		_shelf.message(text)


func show_trail(labels: Array) -> void:
	_trail_labels = labels
	for crumb in _trail.get_children():
		crumb.queue_free()
	var steps := labels if not labels.is_empty() else ["Collection"]
	for i in steps.size():
		_trail.add_child(_crumb(str(steps[i]), i == steps.size() - 1, i == 0))


func suggested_view() -> String:
	return "kind-system"


func status_corner() -> Vector2:
	return Vector2(1860, 24)


# --- The backdrop ------------------------------------------------------------------------------

## The wall, whole; and the same with the video's area left open, shown while one plays.
func _holed_backdrop() -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var whole := ColorRect.new()
	whole.color = BG
	whole.size = Vector2(1920, 1080)
	whole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(whole)
	var holed := Control.new()
	holed.visible = false
	for i in 4:
		var part := ColorRect.new()
		part.color = BG
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holed.add_child(part)
	holder.add_child(holed)
	holder.set_meta("whole", whole)
	holder.set_meta("holed", holed)
	return holder


## The holed backdrop open at `hole` (screen pixels): four parts round it.
func _cut(holed: Control, hole: Rect2) -> void:
	var rects := [Rect2(0, 0, 1920, hole.position.y), Rect2(0, hole.end.y, 1920, 1080 - hole.end.y),
		Rect2(0, hole.position.y, hole.position.x, hole.size.y), Rect2(hole.end.x, hole.position.y, 1920 - hole.end.x, hole.size.y)]
	for i in 4:
		var part := holed.get_child(i) as ColorRect
		part.position = rects[i].position
		part.size = rects[i].size


# --- Breadcrumbs -------------------------------------------------------------------------------

class Crumb extends Control:
	var fill: Color
	var first: bool

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var tip := 12.0
		var points := PackedVector2Array([Vector2(0, 0), Vector2(w - tip, 0), Vector2(w, h / 2), Vector2(w - tip, h), Vector2(0, h)])
		if not first:
			points.append(Vector2(tip, h / 2))
		draw_colored_polygon(points, fill)


func _crumb(text: String, current: bool, first: bool) -> Control:
	var crumb := Crumb.new()
	var home := _on_home()
	if home:
		crumb.fill = Color("#f6c3ad") if current else Color("#ead9c3")
	else:
		crumb.fill = Color("#3a2a20") if current else Color("#16120e")
	crumb.first = first
	var label := _label(_mono_wide, 17, (INK if current else INK_SOFT) if home else (BRASS if current else MUTED))
	label.text = text.to_upper()
	label.position = Vector2(20 if first else 30, 6)
	crumb.add_child(label)
	var width := _mono_wide.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	crumb.custom_minimum_size = Vector2(width + (46 if first else 56), 36)
	return crumb


# --- The table: a pile for each kind of system -------------------------------------------------

## The tabletop: pale wood, its grain along it, drawn once.
class Table extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(1920, 1080)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), TABLE)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in 110:
			var y := rng.randf_range(0, size.y)
			var shade := Color("#e6d1b4") if i % 3 else Color("#fbf1e2")
			var points := PackedVector2Array()
			var wave := rng.randf_range(2, 9)
			var phase := rng.randf_range(0, TAU)
			for x in range(0, int(size.x) + 80, 80):
				points.append(Vector2(x, y + sin(x / 300.0 + phase) * wave))
			draw_polyline(points, Color(shade, rng.randf_range(0.35, 0.8)), rng.randf_range(1, 3))


func _pile(item: Dictionary, key: String) -> Control:
	var pile := Control.new()
	pile.size = PILE
	pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pile.pivot_offset = Vector2(PILE.x / 2, HEAP.end.y)
	var kind: Array = KINDS.get(key, OTHER)
	# Sunlight on the table where it lies, on when selected.
	var pool := _gradient_rect(Rect2(-120, -80, PILE.x + 240, PILE.y + 60), [Color(1, 0.98, 0.93, 0.75), Color(1, 0.98, 0.93, 0.0)], true)
	pool.name = "Pool"
	pile.add_child(pool)
	var heap := _picture(null, HEAP)
	heap.name = "Heap"
	heap.pivot_offset = HEAP.size / 2
	pile.add_child(heap)
	if key == "":
		# A group of games, not of systems (a genre, a year…): its count, large.
		var count := _label(_sans_bold, 110, Color(INK, 0.8))
		count.text = number(int(item.get("gameCount", 0)))
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		count.size = HEAP.size
		heap.add_child(count)
	# Its label: a pastel card taped beside the pile, a little askew; it hangs from its tape.
	var tag := Control.new()
	tag.name = "Tag"
	tag.position = TAG.position
	tag.size = TAG.size
	tag.pivot_offset = Vector2(TAG.size.x / 2, 0)
	tag.rotation_degrees = -2.5 + float(hash(key) % 5)
	tag.set_meta("rest", tag.rotation_degrees)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := Panel.new()
	card.size = TAG.size
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color(kind[0])
	sheet.set_corner_radius_all(12)
	sheet.shadow_color = Color(0.42, 0.26, 0.22, 0.22)
	sheet.shadow_size = 14
	sheet.shadow_offset = Vector2(2, 8)
	card.add_theme_stylebox_override("panel", sheet)
	tag.add_child(card)
	var tape := ColorRect.new()
	tape.color = Color(1, 1, 1, 0.55)
	tape.size = Vector2(96, 26)
	tape.position = Vector2((TAG.size.x - 96) / 2, -13)
	tape.pivot_offset = tape.size / 2
	tape.rotation_degrees = 3
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(tape)
	var title := _label(_spaced(_sans_bold, 3), 30, INK)
	title.text = item_name(item).to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(12, 14)
	title.size = Vector2(TAG.size.x - 24, 40)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tag.add_child(title)
	var rule := ColorRect.new()
	rule.color = Color(INK, 0.35)
	rule.position = Vector2(40, 60)
	rule.size = Vector2(TAG.size.x - 80, 1)
	tag.add_child(rule)
	var systems_here := systems_of_kind(key) if key != "" else []
	var counts: Array[String] = []
	if not systems_here.is_empty():
		counts.append("1 system" if systems_here.size() == 1 else "%d systems" % systems_here.size())
	var games := int(item.get("gameCount", 0))
	counts.append("1 game" if games == 1 else "%s games" % number(games))
	var held := _label(_sans, 19, Color(INK, 0.8))
	held.text = "  ·  ".join(counts)
	held.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	held.position = Vector2(12, 70)
	held.size = Vector2(TAG.size.x - 24, 30)
	tag.add_child(held)
	pile.add_child(tag)
	var tagline := _label(_sans, 19, INK_SOFT)
	tagline.name = "Tagline"
	tagline.text = kind[1]
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.position = Vector2(0, TAG.end.y + 26)
	tagline.size = Vector2(PILE.x, 28)
	pile.add_child(tagline)
	_light(pile, false, false)
	return pile


## A pile picked (selected): in the sun, full size, the others smaller and faded. Picked as the
## pad moves (`animate`), it hops and settles and its label swings on its tape.
func _light(pile: Control, on: bool, animate: bool) -> void:
	var pool := pile.get_node("Pool") as CanvasItem
	var shade := Color.WHITE if on else Color(1, 1, 1, 0.55)
	var size := Vector2.ONE * (1.0 if on else 0.88)
	(pile.get_node("Tagline") as CanvasItem).visible = on
	if not animate:
		pile.modulate = shade
		pile.scale = size
		pool.modulate.a = 1.0 if on else 0.0
		return
	var fade := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	fade.tween_property(pile, "modulate", shade, 0.25)
	fade.tween_property(pool, "modulate:a", 1.0 if on else 0.0, 0.3)
	if not on:
		fade.tween_property(pile, "scale", size, 0.3)
		return
	fade.tween_property(pile, "scale", size, 0.45).set_trans(Tween.TRANS_BACK)
	var heap := pile.get_node("Heap") as Control
	var hop := create_tween()
	hop.tween_property(heap, "position:y", HEAP.position.y - 28, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(heap, "position:y", HEAP.position.y, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var wobble := create_tween()
	wobble.tween_property(heap, "rotation_degrees", -4.0, 0.12).set_trans(Tween.TRANS_QUAD)
	wobble.tween_property(heap, "rotation_degrees", 0.0, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var tag := pile.get_node("Tag") as Control
	var rest: float = tag.get_meta("rest", 0.0)
	var swing := create_tween()
	swing.tween_property(tag, "rotation_degrees", rest + 9.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	swing.tween_property(tag, "rotation_degrees", rest, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## The piles' pictures of `kinds` not decoded yet, on a worker: pictures are slow on a Pi.
func _decode_piles(kinds: Array) -> void:
	var missing := []
	for kind in kinds:
		if kind != "" and not _pile_pictures.has(kind) and not kind in missing:
			missing.append(kind)
	if missing.is_empty():
		return
	var made := {}
	var work := func() -> void:
		for kind: String in missing:
			var image := Image.new()
			var bytes := FileAccess.get_file_as_bytes(DIR + "art/piles/%s.webp" % kind)
			made[kind] = image if not bytes.is_empty() and image.load_webp_from_buffer(bytes) == OK else null
	var task := WorkerThreadPool.add_task(work)
	_baking.append(task)
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_baking.erase(task)
	_pile_pictures.merge(made)


## A font with `spacing` between its letters.
func _spaced(font: Font, spacing: int) -> Font:
	var variation := FontVariation.new()
	variation.base_font = font
	variation.spacing_glyph = spacing
	return variation


## `texture` fitted into `rect`, its shape kept. (Godot keeps a size set before the stretch.)
func _picture(texture: Texture2D, rect: Rect2) -> TextureRect:
	var out := TextureRect.new()
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.texture = texture
	out.position = rect.position
	out.size = rect.size
	return out


## A gradient, linear top to bottom or round from the middle, over `rect`.
func _gradient_rect(rect: Rect2, colours: Array, radial: bool) -> TextureRect:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray(colours)
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	if radial:
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
	else:
		texture.fill_from = Vector2(0.5, 0.0)
		texture.fill_to = Vector2(0.5, 1.0)
	var out := TextureRect.new()
	# Its stretch set before its size: else it keeps the texture's size as its least.
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.stretch_mode = TextureRect.STRETCH_SCALE
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.texture = texture
	out.position = rect.position
	out.size = rect.size
	return out


## One of the pictures of a system Cyber keeps (`logo.webp`, `photo.webp`…); null when it has none. A
## logo drawn dark gets a white glow behind it (`light`) to read on the dark.
func _system_image(system: String, file: String, light: bool) -> Texture2D:
	var path := DIR + "systems/%s/%s" % [system, file]
	if system == "" or not FileAccess.file_exists(path):
		return null
	var image := Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return null
	if light and _art_info.get(system, {}).get("logoDark", false):
		image = _lit(image)
	return ImageTexture.create_from_image(image)


## A dark logo on a soft white glow of its own shape.
static func _lit(image: Image) -> Image:
	var glow := image.duplicate() as Image
	var w := image.get_width()
	var h := image.get_height()
	glow.resize(maxi(1, w / 6), maxi(1, h / 6), Image.INTERPOLATE_BILINEAR)
	for y in glow.get_height():
		for x in glow.get_width():
			glow.set_pixel(x, y, Color(1, 1, 1, minf(1.0, glow.get_pixel(x, y).a * 1.6) * 0.8))
	glow.resize(w, h, Image.INTERPOLATE_BILINEAR)
	glow.convert(Image.FORMAT_RGBA8)
	var out := glow
	out.blend_rect(image, Rect2i(0, 0, w, h), Vector2i.ZERO)
	return out


# --- A system's page ---------------------------------------------------------------------------

func _hue(system: String) -> Color:
	var hues = _art_info.get(system, {}).get("hues", [])
	if hues is Array and not hues.is_empty():
		return Color.from_hsv(float(hues[0]) / 360.0, 0.85, 1.0)
	return BRASS


func _info(system: String) -> Dictionary:
	var file := DIR + "systems/%s/info.json" % system
	if not FileAccess.file_exists(file):
		return {}
	var info = JSON.parse_string(FileAccess.get_file_as_string(file))
	return info if info is Dictionary else {}


func _show_system(item: Dictionary, animate: bool) -> void:
	var name := str(item.get("key", ""))
	var page := _system_page(name, item)
	for old in _system.get_children():
		if animate:
			var fade := create_tween()
			fade.tween_property(old, "modulate:a", 0.0, 0.12)
			fade.tween_callback(old.queue_free)
		else:
			old.queue_free()
	_system.add_child(page)
	if animate:
		page.modulate.a = 0.0
		create_tween().tween_property(page, "modulate:a", 1.0, 0.18)


func _system_page(name: String, item: Dictionary) -> Control:
	var info := _info(name)
	var specs: Dictionary = info.get("specs", {}) if info.get("specs") is Dictionary else {}
	var hue := _hue(name)
	var system: Dictionary = systems.get(name, {})
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := Panel.new()
	panel.position = PANEL.position
	panel.size = PANEL.size
	panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#15100c")
	box.set_corner_radius_all(22)
	panel.add_theme_stylebox_override("panel", box)
	page.add_child(panel)
	panel.add_child(_gradient_rect(Rect2(-200, -300, PANEL.size.x + 400, PANEL.size.y + 500), [Color(hue, 0.13), Color(hue, 0.0)], true))
	panel.add_child(_gradient_rect(Rect2(PHOTO.position.x - PANEL.position.x - 160, PHOTO.position.y - PANEL.position.y - 40, PHOTO.size.x + 320, PHOTO.size.y + 160),
		[Color(hue, 0.22), Color(hue, 0.0)], true))
	var edge := Panel.new()
	edge.size = PANEL.size
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = Color(hue, 0.35)
	line.set_border_width_all(1)
	line.set_corner_radius_all(22)
	edge.add_theme_stylebox_override("panel", line)

	# Its logo, top left; its name where it has none.
	var logo := _system_image(name, "logo.webp", true)
	if logo != null:
		var mark := _picture(logo, Rect2(120, 100, 420, 150))
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		page.add_child(mark)
	else:
		var title := _label(_sans_bold, 46, FG)
		title.text = str(system.get("fullname", info.get("name", name)))
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.position = Vector2(120, 120)
		title.size = Vector2(440, 130)
		page.add_child(title)

	_add_life(page, specs, hue)

	# Its hardware, down the left.
	var heading := _label(_mono_wide, 16, AMBER)
	heading.text = "HARDWARE"
	heading.position = Vector2(122, 300)
	page.add_child(heading)
	var rule := ColorRect.new()
	rule.color = Color(AMBER, 0.25)
	rule.position = Vector2(122, 330)
	rule.size = Vector2(430, 1)
	page.add_child(rule)
	var y := 350.0
	for key: String in ["cpu", "memory", "graphics", "sound", "media"]:
		var value = specs.get(key)
		if not value is String or value == "" or y > 720:
			continue
		var bar := ColorRect.new()
		bar.color = hue
		bar.position = Vector2(122, y + 4)
		bar.size = Vector2(3, 56)
		page.add_child(bar)
		var what := _label(_mono_wide, 13, MUTED)
		what.text = key.to_upper()
		what.position = Vector2(138, y)
		page.add_child(what)
		var said := _label(_sans, 19, FG)
		said.text = value
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.position = Vector2(138, y + 20)
		said.size = Vector2(414, 0)
		page.add_child(said)
		y += 44 + 26 * mini(2, ceili(_sans.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x / 414.0))

	# Generation, sold and games, at the bottom left.
	# Wrapping to a second line rather than into the description beside it.
	var stats := HFlowContainer.new()
	stats.position = Vector2(122, 770)
	stats.size = Vector2(470, 120)
	stats.add_theme_constant_override("h_separation", 40)
	stats.add_theme_constant_override("v_separation", 12)
	for pair: Array in [["GENERATION", specs.get("generation")], ["SOLD", str(specs.get("unitsSold", "")).replace("~", "")],
			["GAMES", number(int(item.get("gameCount", system.get("games", 0))))]]:
		if not pair[1] is String or pair[1] == "":
			continue
		var stat := VBoxContainer.new()
		var small := _label(_mono_wide, 13, MUTED)
		small.text = pair[0]
		var big := _label(_mono, 27, FG)
		big.text = pair[1]
		stat.add_child(small)
		stat.add_child(big)
		stats.add_child(stat)
	page.add_child(stats)

	# The machine itself, in the middle, and what it was under it.
	var photo := _system_image(name, "photo.webp", false)
	if photo != null:
		page.add_child(_picture(photo, PHOTO))
	var about := _label(_sans, 24, Color(FG, 0.88))
	about.text = str(info.get("description", ""))
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.position = Vector2(PHOTO.position.x - 20, 705)
	about.size = Vector2(PHOTO.size.x + 40, 190)
	about.max_lines_visible = 4
	about.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	page.add_child(about)

	_add_best_sellers(page, name, info)

	# A fact, along the bottom.
	var facts = info.get("curiosities", [])
	if facts is Array and not facts.is_empty():
		var strip := ColorRect.new()
		strip.color = Color(hue, 0.07)
		strip.position = Vector2(PANEL.position.x, 912)
		strip.size = Vector2(PANEL.size.x, PANEL.end.y - 912)
		page.add_child(strip)
		var ask := _label(_mono_wide, 17, AMBER)
		ask.text = "DID YOU KNOW?"
		ask.position = Vector2(122, 944)
		page.add_child(ask)
		var fact := _label(_sans, 21, FG)
		fact.text = str(facts[0])
		fact.position = Vector2(330, 942)
		fact.size = Vector2(1480, 30)
		fact.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		page.add_child(fact)
	page.add_child(edge)
	edge.position = PANEL.position
	return page


## Its best sellers down the right, their boxes staggered, as many as Cyber has pictures of.
func _add_best_sellers(page: Control, name: String, info: Dictionary) -> void:
	var titles = info.get("bestsellers", [])
	if not titles is Array:
		return
	var places := [Vector2(1390, 300), Vector2(1610, 450), Vector2(1390, 610)]
	var shown := 0
	for n in titles.size():
		if shown == places.size():
			break
		var box := _system_image(name, "bestsellers/%d.webp" % (n + 1), false)
		if box == null:
			continue
		if shown == 0:
			var heading := _label(_mono_wide, 16, AMBER)
			heading.text = "BEST SELLERS"
			heading.position = Vector2(1390, 258)
			page.add_child(heading)
			var rule := ColorRect.new()
			rule.color = Color(AMBER, 0.25)
			rule.position = Vector2(1390, 288)
			rule.size = Vector2(410, 1)
			page.add_child(rule)
		var at: Vector2 = places[shown]
		page.add_child(_picture(box, Rect2(at + Vector2(0, 12), Vector2(190, 200))))
		# Games sold as a pair are named `Pokémon Ruby|Pokémon Sapphire`.
		var caption := _label(_sans, 16, FG)
		caption.text = str(titles[n]).replace("|", " / ")
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.max_lines_visible = 2
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.position = at + Vector2(-5, 216)
		caption.size = Vector2(200, 44)
		page.add_child(caption)
		shown += 1


## Its life along the top: launched where and when, then when it was last made.
func _add_life(page: Control, specs: Dictionary, hue: Color) -> void:
	var events := []
	var found := RegEx.create_from_string("(\\d{4})\\s*(JP|NA|EU|UK|DE|KR|TW)?")
	for m in found.search_all(str(specs.get("released", ""))):
		var year := int(m.get_string(1))
		var region := m.get_string(2)
		var event = null
		for e: Dictionary in events:
			if e.year == year:
				event = e
		if event == null:
			event = { "year": year, "regions": [] }
			events.append(event)
		if region != "" and not region in event.regions:
			event.regions.append(region)
	events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.year < b.year)
	for n in events.size():
		var e: Dictionary = events[n]
		e.what = "Launch" if n == 0 else (REGIONS.get(e.regions[0], e.regions[0]) if e.regions.size() == 1 else ("Abroad" if e.regions.size() > 1 else "Release"))
	var end := RegEx.create_from_string("\\d{4}\\s*[–-]\\s*(\\d{4})").search(str(specs.get("lifetime", "")))
	if end != null and not events.is_empty() and int(end.get_string(1)) > events[-1].year:
		events.append({ "year": int(end.get_string(1)), "what": "Last made", "regions": [] })
	if events.size() < 2:
		return
	var left := 700.0
	var step := minf(172.0, 600.0 / (events.size() - 1))
	var line := ColorRect.new()
	line.color = Color(hue, 0.7)
	line.position = Vector2(left, 186)
	line.size = Vector2(step * (events.size() - 1), 2)
	page.add_child(line)
	for n in events.size():
		var x := left + n * step
		var dot := Panel.new()
		var disc := StyleBoxFlat.new()
		disc.bg_color = hue if n < events.size() - 1 else Color("#ffe347")
		disc.set_corner_radius_all(8)
		dot.add_theme_stylebox_override("panel", disc)
		dot.position = Vector2(x - 8, 179)
		dot.size = Vector2(16, 16)
		page.add_child(dot)
		var year := _label(_mono, 28, FG)
		year.text = str(events[n].year)
		year.position = Vector2(x - 80, 128)
		year.size = Vector2(160, 36)
		year.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		page.add_child(year)
		var what := _label(_sans, 19, SOFT)
		what.text = events[n].what
		what.position = Vector2(x - 90, 204)
		what.size = Vector2(180, 26)
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		page.add_child(what)


func _exit_tree() -> void:
	for task in _baking:
		WorkerThreadPool.wait_for_task_completion(task)
	_baking.clear()
	super._exit_tree()
