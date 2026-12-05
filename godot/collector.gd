# Collector: a Forma theme for a retro collection, kept as a collector keeps one.
#
# Every page is built like a game's: a label on top, bays under it, each named (▸ CASE…), a
# dossier of sections on the right, dark and brass.
# - Home: the collection's label, then a card for each kind of system (consoles, handhelds,
#   computers…): the best sellers of its best-selling systems heaped as arranged once
#   (art/piles/, made by scripts/build-piles.mjs: the same whoever's library), and what the
#   player has of it. The one selected is ringed in brass, its pile dim behind everything.
# - A system: its label, its best sellers where a game's case is, the machine where its footage
#   is, what it was under it, and its dossier (hardware, life, figures, a fact), from the
#   pictures and facts of each system Cyber keeps (packed with the theme).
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
const BRASS := Color("#e0b866")
const AMBER := Color("#e6a24c")
const NEON := BRASS
## The games' view's slabs: dark, a little see-through, a thin brass edge.
const SLAB := Color(0.075, 0.058, 0.044, 0.9)

## Forma's kinds (Batocera's hardware words, and virtual and educational consoles): what each
## one's card says under its name.
const KINDS := {
	"console": "Plugged into the living-room TV",
	"portable": "Batteries included",
	"computer": "Keyboards, tapes and floppies",
	"arcade": "Insert coin",
	"virtual": "Consoles that never needed a factory",
	"educational": "Learning machines",
	"port": "Classics rebuilt to run natively",
	"library": "Runtimes for the games made with them",
	"system": "Settings and helpers",
}

## The games' view's places (shelf.gd): the label on top, the bays under it.
const LABEL := Rect2(60, 58, 1800, 124)
const TOP := 201.0
const BOTTOM := 1000.0
## A kind's card, three in sight in the home's bay; its pile in it.
const PILE := Vector2(586, 768)
const PILE_GAP := 21.0
const PILES := Vector2(60, TOP + 31)
const HEAP := Rect2(23, 18, 540, 560)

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
var _ambient: Control
var _home_label: Control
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
	# The selected kind's pile, dim behind everything, as a game's fan art.
	_ambient = Control.new()
	_ambient.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.add_child(_ambient)
	_home_label = Control.new()
	_home.add_child(_home_label)
	# The cards' row, cut at the bay's edges (room left for the selected one's glow).
	var bay := Control.new()
	bay.clip_contents = true
	bay.position = Vector2(PILES.x - 30, PILES.y - 30)
	bay.size = Vector2(1800 + 60, PILE.y + 60)
	bay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.add_child(bay)
	_row = Control.new()
	bay.add_child(_row)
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
	_fog.visible = which != ""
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
	for old in _home_label.get_children():
		old.queue_free()
	if group_by == "system":
		return
	var keys := items.map(func(item: Dictionary) -> String: return str(item.get("key", "")) if group_by == "hardware" else "")
	_fill_home_label(items, keys)
	_home_label.add_child(_shelf._bay("Collection", Rect2(60, TOP, 1800, BOTTOM - TOP)))
	for i in items.size():
		var pile := _pile(items[i], keys[i])
		pile.position = Vector2(i * (PILE.x + PILE_GAP), 0)
		_row.add_child(pile)
		_piles.append(pile)
	_row.position = Vector2(30, 30)
	await _decode_piles(keys)
	for i in mini(_piles.size(), keys.size()):
		if is_instance_valid(_piles[i]) and _pile_pictures.get(keys[i]) != null:
			(_piles[i].get_node("Heap") as TextureRect).texture = ImageTexture.create_from_image(_pile_pictures[keys[i]])
	_ambient_for(_selected, false)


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
	if before != index or not animate:
		_ambient_for(index, animate)
	# Three piles show; the table moves only when the selection would leave them.
	if index < _first:
		_first = index
	elif index > _first + 2:
		_first = index - 2
	var x := 30.0 - _first * (PILE.x + PILE_GAP)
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
	_hints.font = _sans
	_hints.font_size = 20
	_hints.words = MUTED
	_hints.key_words = FG
	_hints.key_fill = Color("#2a2018")
	_hints.lit = BRASS
	_hints.show_hints(hints)
	return true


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
	crumb.fill = Color("#3a2a17") if current else Color("#16120e")
	crumb.first = first
	var label := _label(_mono_wide, 17, BRASS if current else MUTED)
	label.text = text.to_upper()
	label.position = Vector2(20 if first else 30, 6)
	crumb.add_child(label)
	var width := _mono_wide.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	crumb.custom_minimum_size = Vector2(width + (46 if first else 56), 36)
	return crumb


# --- The table: a pile for each kind of system -------------------------------------------------

## The collection's label, as a game's: what it is, what it holds; its games, large, right.
func _fill_home_label(items: Array, keys: Array) -> void:
	var games := 0
	var systems_here := 0
	for i in items.size():
		games += int(items[i].get("gameCount", 0))
		if keys[i] != "":
			systems_here += systems_of_kind(keys[i]).size()
	var slab := _slab(LABEL)
	_home_label.add_child(slab)
	var name := _label(_spaced(_sans_bold, 2), 24, FG)
	name.text = "THE COLLECTION"
	name.position = Vector2(40, 12)
	slab.add_child(name)
	var held: Array[String] = ["1 kind" if items.size() == 1 else "%d kinds" % items.size()]
	if systems_here > 0:
		held.append("1 system" if systems_here == 1 else "%d systems" % systems_here)
	var line := _label(_sans, 17, SOFT)
	line.text = " · ".join(held)
	line.position = Vector2(40, 52)
	slab.add_child(line)
	var note := _label(_sans, 15, MUTED)
	note.text = "Kept as a collector keeps one: each kind on its pile, each game graded"
	note.position = Vector2(40, 80)
	slab.add_child(note)
	slab.add_child(_seal(number(games), "GAMES ON THE SHELVES"))


## A slab as the games' view's label: dark, see-through a little, its edge brass.
func _slab(rect: Rect2) -> Panel:
	var slab := Panel.new()
	slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slab.position = rect.position
	slab.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = SLAB
	style.border_color = Color(NEON, 0.25)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	slab.add_theme_stylebox_override("panel", style)
	return slab


## A label's figure, right: large in brass, a word under it (as a game's grade).
func _seal(figure: String, word: String) -> Control:
	var seal := VBoxContainer.new()
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.alignment = BoxContainer.ALIGNMENT_CENTER
	seal.add_theme_constant_override("separation", 2)
	seal.position = Vector2(LABEL.size.x - 420, 10)
	seal.size = Vector2(400, LABEL.size.y - 20)
	var big := _label(_mono, 44, NEON)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	big.text = figure
	seal.add_child(big)
	var small := _label(_mono_wide, 14, SOFT)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	small.text = word
	seal.add_child(small)
	return seal


## A kind's card: its pile, its name, what the player has of it; ringed in brass when selected.
func _pile(item: Dictionary, key: String) -> Control:
	var pile := _slab(Rect2(Vector2.ZERO, PILE))
	pile.pivot_offset = PILE / 2
	var heap := _picture(null, HEAP)
	heap.name = "Heap"
	heap.pivot_offset = HEAP.size / 2
	pile.add_child(heap)
	if key == "":
		# A group of games, not of systems (a genre, a year…): its count, large.
		var count := _label(_mono, 110, Color(NEON, 0.85))
		count.text = number(int(item.get("gameCount", 0)))
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		count.size = HEAP.size
		heap.add_child(count)
	var name := _label(_spaced(_sans_bold, 3), 26, FG)
	name.text = item_name(item).to_upper()
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.position = Vector2(20, HEAP.end.y + 22)
	name.size = Vector2(PILE.x - 40, 36)
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pile.add_child(name)
	var rule := ColorRect.new()
	rule.color = Color(NEON, 0.25)
	rule.position = Vector2(60, HEAP.end.y + 70)
	rule.size = Vector2(PILE.x - 120, 1)
	pile.add_child(rule)
	var systems_here := systems_of_kind(key) if key != "" else []
	var counts: Array[String] = []
	if not systems_here.is_empty():
		counts.append("1 SYSTEM" if systems_here.size() == 1 else "%d SYSTEMS" % systems_here.size())
	var games := int(item.get("gameCount", 0))
	counts.append("1 GAME" if games == 1 else "%s GAMES" % number(games))
	var held := _label(_mono_wide, 15, NEON)
	held.text = "  ·  ".join(counts)
	held.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	held.position = Vector2(20, HEAP.end.y + 84)
	held.size = Vector2(PILE.x - 40, 24)
	pile.add_child(held)
	var tagline := _label(_sans, 17, SOFT)
	tagline.text = KINDS.get(key, "")
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.position = Vector2(20, HEAP.end.y + 122)
	tagline.size = Vector2(PILE.x - 40, 26)
	pile.add_child(tagline)
	# The ring, as a selected spine's.
	var lit := Panel.new()
	lit.name = "Lit"
	lit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lit.size = PILE + Vector2(12, 12)
	lit.position = Vector2(-6, -6)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = NEON
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(8)
	ring.shadow_color = Color(NEON, 0.45)
	ring.shadow_size = 14
	lit.add_theme_stylebox_override("panel", ring)
	pile.add_child(lit)
	_light(pile, false, false)
	return pile


## A card picked (selected): ringed, bright, its pile hopping as it lands; the others dim.
func _light(pile: Control, on: bool, animate: bool) -> void:
	var ring := pile.get_node("Lit") as CanvasItem
	var shade := Color.WHITE if on else Color(0.5, 0.48, 0.45)
	var size := Vector2.ONE * (1.0 if on else 0.96)
	if not animate:
		pile.modulate = shade
		pile.scale = size
		ring.modulate.a = 1.0 if on else 0.0
		return
	var fade := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	fade.tween_property(pile, "modulate", shade, 0.25)
	fade.tween_property(ring, "modulate:a", 1.0 if on else 0.0, 0.25)
	fade.tween_property(pile, "scale", size, 0.35).set_trans(Tween.TRANS_BACK if on else Tween.TRANS_CUBIC)
	if not on:
		return
	var heap := pile.get_node("Heap") as Control
	var hop := create_tween()
	hop.tween_property(heap, "position:y", HEAP.position.y - 22, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(heap, "position:y", HEAP.position.y, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var wobble := create_tween()
	wobble.tween_property(heap, "rotation_degrees", -3.0, 0.12).set_trans(Tween.TRANS_QUAD)
	wobble.tween_property(heap, "rotation_degrees", 0.0, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## The selected kind's pile behind everything, large and dark (a game's fan art), crossfading.
func _ambient_for(index: int, animate: bool) -> void:
	for old in _ambient.get_children():
		if animate:
			var out := create_tween()
			out.tween_property(old, "modulate:a", 0.0, 0.5)
			out.tween_callback(old.queue_free)
		else:
			old.queue_free()
	if index >= _piles.size():
		return
	var texture := (_piles[index].get_node("Heap") as TextureRect).texture
	if texture == null:
		return
	var layer := _picture(texture, Rect2(-160, -420, 2240, 2240))
	layer.modulate = Color(0.26, 0.24, 0.22, 0.0 if animate else 1.0)
	_ambient.add_child(layer)
	if animate:
		create_tween().tween_property(layer, "modulate:a", 1.0, 0.5)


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

## A system's own colour, from its pictures (brass when it has none): its page's glow.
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
	var system: Dictionary = systems.get(name, {})
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Its colour, dim behind everything (as a game's fan art).
	page.add_child(_gradient_rect(Rect2(-300, -200, 2520, 1480), [Color(_hue(name), 0.16), Color(_hue(name), 0.0)], true))
	var games := number(int(item.get("gameCount", system.get("games", 0))))
	var title := str(system.get("fullname", info.get("name", name)))

	# Its label: its mark, its name, its maker and years; its games, large, right.
	var slab := _slab(LABEL)
	page.add_child(slab)
	var small_logo := _system_image(name, "logo-small.webp", true)
	if small_logo == null:
		small_logo = _system_image(name, "logo.webp", true)
	if small_logo != null:
		slab.add_child(_picture(small_logo, Rect2(22, 22, 124, 80)))
	var named := _label(_spaced(_sans_bold, 2), 24, FG)
	named.text = title.to_upper()
	named.position = Vector2(166, 12)
	named.size = Vector2(1200, 40)
	named.clip_text = true
	named.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	slab.add_child(named)
	var maker := _label(_sans, 17, SOFT)
	maker.text = str(system.get("manufacturer", specs.get("maker", "")))
	maker.position = Vector2(166, 52)
	slab.add_child(maker)
	var line_bits: Array[String] = []
	for bit in [specs.get("lifetime"), specs.get("generation"), specs.get("media")]:
		if bit is String and bit != "":
			line_bits.append(bit)
	var line := _label(_sans, 15, SOFT)
	line.text = " · ".join(line_bits)
	line.position = Vector2(166, 76)
	slab.add_child(line)
	var serial := _label(_mono, 13, MUTED)
	serial.text = "SYSTEM-%s" % name.to_upper()
	serial.position = Vector2(166, 98)
	slab.add_child(serial)
	slab.add_child(_seal(games, "GAMES ON THE SHELF"))

	# Its best sellers, where a game's case is.
	page.add_child(_shelf._bay("Best sellers", Shelf.CASE))
	_add_best_sellers(page, name, info)

	# The machine, where a game's footage is; what it was, under it.
	page.add_child(_shelf._bay("Machine", Shelf.FOOTAGE))
	var photo := _system_image(name, "photo.webp", false)
	if photo != null:
		var at := Shelf.FOOTAGE.grow(-30)
		page.add_child(_picture(photo, Rect2(at.position + Vector2(0, 20), at.size - Vector2(0, 20))))
	page.add_child(_shelf._bay("Story", Shelf.STORY))
	var about := _label(_sans, 17, SOFT)
	about.text = str(info.get("description", ""))
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.position = Shelf.STORY.position + Vector2(24, 30)
	about.size = Vector2(Shelf.STORY.size.x - 48, Shelf.STORY.size.y - 34)
	about.max_lines_visible = 5
	about.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	page.add_child(about)

	# Its dossier: its logo, then its hardware, its life, its figures, a fact.
	var dossier := VBoxContainer.new()
	dossier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dossier.position = Shelf.DOSSIER.position
	dossier.size = Shelf.DOSSIER.size
	dossier.clip_contents = true
	dossier.add_theme_constant_override("separation", 18)
	var logo := _system_image(name, "logo.webp", true)
	if logo != null:
		var mark := _picture(logo, Rect2(0, 0, Shelf.DOSSIER.size.x, 110))
		mark.custom_minimum_size = Vector2(0, 110)
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		dossier.add_child(mark)
	var hardware := []
	for key: String in ["cpu", "memory", "graphics", "sound", "media"]:
		hardware.append([key, specs.get(key, "") if specs.get(key) is String else ""])
	dossier.add_child(_shelf._section("Hardware", hardware))
	var life := _life(specs)
	if not life.is_empty():
		dossier.add_child(_shelf._section("Life", life))
	dossier.add_child(_shelf._section("Figures", [["Generation", specs.get("generation", "") if specs.get("generation") is String else ""],
		["Sold", str(specs.get("unitsSold", "")).replace("~", "")], ["Games", games]]))
	var facts = info.get("curiosities", [])
	if facts is Array and not facts.is_empty():
		var fact := _shelf._section("Did you know", [])
		var said := _label(_inter, 15, FG)
		said.text = str(facts[0])
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.custom_minimum_size = Vector2(Shelf.DOSSIER.size.x - 6, 0)
		said.max_lines_visible = 4
		fact.add_child(said)
		dossier.add_child(fact)
	page.add_child(dossier)
	return page


## Its best sellers in the case's bay, staggered, as many as Cyber has pictures of (three at most).
func _add_best_sellers(page: Control, name: String, info: Dictionary) -> void:
	var titles = info.get("bestsellers", [])
	if not titles is Array:
		return
	var bay := Shelf.CASE
	var places := [bay.position + Vector2(24, 36), bay.position + Vector2(bay.size.x - 234, 280), bay.position + Vector2(24, 524)]
	var shown := 0
	for n in titles.size():
		if shown == places.size():
			break
		var box := _system_image(name, "bestsellers/%d.webp" % (n + 1), false)
		if box == null:
			continue
		var at: Vector2 = places[shown]
		page.add_child(_picture(box, Rect2(at, Vector2(210, 190))))
		# Games sold as a pair are named `Pokémon Ruby|Pokémon Sapphire`.
		var caption := _label(_sans, 15, SOFT)
		caption.text = str(titles[n]).replace("|", " / ")
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.max_lines_visible = 2
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.position = at + Vector2(-10, 196)
		caption.size = Vector2(230, 40)
		page.add_child(caption)
		shown += 1


## Its life, as dossier rows: launched where and when, then when it was last made.
func _life(specs: Dictionary) -> Array:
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
	var rows := []
	for n in events.size():
		var e: Dictionary = events[n]
		var where := ", ".join(e.regions.map(func(r: String) -> String: return REGIONS.get(r, r)))
		rows.append(["Launch" if n == 0 else "Then", str(e.year) + ("  " + where if where != "" else "")])
	var end := RegEx.create_from_string("\\d{4}\\s*[–-]\\s*(\\d{4})").search(str(specs.get("lifetime", "")))
	if end != null and not events.is_empty() and int(end.get_string(1)) > events[-1].year:
		rows.append(["Last made", end.get_string(1)])
	return rows


func _exit_tree() -> void:
	for task in _baking:
		WorkerThreadPool.wait_for_task_completion(task)
	_baking.clear()
	super._exit_tree()
