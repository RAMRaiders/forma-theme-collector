# Collector: a Forma theme for a retro collection, kept as a collector keeps one.
#
# - Home: a display cabinet, a compartment for each kind of system (consoles, handhelds,
#   computers…), its machines standing on its shelves and a brass plate saying what it holds.
#   The one selected is lit; left and right go along the cabinet.
# - A system: a page of what it is (its logo, its life, its hardware, a photo, its best sellers,
#   a fact), with the pictures and facts of each system Cyber keeps (packed with the theme).
# - A system's games: the shelf of spines, then each game graded and catalogued (shelf.gd).
#
# Everything is drawn once and kept: the cabinet's machines decoded on a worker the first time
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

## Batocera's hardware words: the compartment's name plate says what each holds.
const KINDS := {
	"console": "Plugged into the living-room TV",
	"portable": "Batteries included",
	"computer": "Keyboards, tapes and floppies",
	"arcade": "Insert coin",
	"port": "Classics rebuilt to run natively",
	"library": "Runtimes for the games made with them",
	"system": "Settings and helpers",
}

## A compartment of the cabinet, and where its shelves and plate are in it.
const BAY := Vector2(560, 840)
const BAY_GAP := 28.0
const BAYS_LEFT := 76.0
const BAYS_TOP := 112.0
const FRAME := 18.0
## Where machines stand inside a compartment (above its plate): up to three shelves, three
## machines a shelf, each as big as its shelf's room lets it.
const ROOM := Rect2(18, 18, 524, 686)
const SHELF_MAX := 3
const PER_SHELF := 3
const PLATE := Rect2(50, 716, 460, 94)
const WOOD := Color("#3b2516")
const WOOD_LIGHT := Color("#6e4a2c")
const FELT := Color("#17120e")

const PANEL := Rect2(70, 68, 1780, 940)
const PHOTO := Rect2(640, 250, 660, 430)

const Shelf := preload("res://themes/collector/shelf.gd")

const REGIONS := { "JP": "Japan", "NA": "North America", "EU": "Europe", "UK": "UK",
	"DE": "Germany", "KR": "Korea", "TW": "Taiwan" }

## Cyber's own notes on the systems' pictures: `{ name: { logoDark, hues… } }`.
static var _art_info := {}
## Each system's machine (its photo), decoded once, small: `{ name: Image }`.
static var _machines := {}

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
var _bays: Array[Control] = []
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
	# The wall behind the cabinet: warm light falling from above, dark at the floor.
	_home.add_child(_gradient_rect(Rect2(0, 0, 1920, 1080), [Color("#1c150f"), Color("#080605")], false))
	_home.add_child(_gradient_rect(Rect2(160, -500, 1600, 1100), [Color(1.0, 0.82, 0.55, 0.07), Color(1.0, 0.82, 0.55, 0.0)], true))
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
	var names := []
	for item: Dictionary in groups:
		for s: Dictionary in _machines_of(str(item.get("key", ""))):
			names.append(str(s.get("name", "")))
	await _decode_machines(names)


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
	for bay in _bays:
		bay.queue_free()
	_bays.clear()
	if group_by == "system":
		return
	var keys := items.map(func(item: Dictionary) -> String: return str(item.get("key", "")) if group_by == "hardware" else "")
	var names := []
	for i in items.size():
		var bay := _bay(items[i], keys[i])
		bay.position = Vector2(i * (BAY.x + BAY_GAP), 0)
		_row.add_child(bay)
		_bays.append(bay)
		for s: Dictionary in _machines_of(keys[i]):
			names.append(str(s.get("name", "")))
	_row.position = Vector2(BAYS_LEFT, BAYS_TOP)
	await _decode_machines(names)
	for i in mini(_bays.size(), keys.size()):
		if is_instance_valid(_bays[i]):
			_stand_machines(_bays[i], keys[i])


func select_group(index: int, animate: bool) -> void:
	var before := _selected
	_selected = index
	if _group_by == "system":
		_show_system(_items[index] if index < _items.size() else {}, animate)
		return
	if before < _bays.size() and before != index:
		_light(_bays[before], false, animate)
	if index < _bays.size():
		_light(_bays[index], true, animate)
	# Three compartments show; the cabinet moves only when the selection would leave them.
	if index < _first:
		_first = index
	elif index > _first + 2:
		_first = index - 2
	var x := BAYS_LEFT - _first * (BAY.x + BAY_GAP)
	if animate:
		create_tween().tween_property(_row, "position:x", x, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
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


# --- The cabinet: a compartment for each kind of system ----------------------------------------

## The systems of a kind with games, most games first.
func _machines_of(kind: String) -> Array:
	if kind == "":
		return []
	var out := systems_of_kind(kind).duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("games", 0)) > int(b.get("games", 0)))
	return out


func _bay(item: Dictionary, key: String) -> Control:
	var bay := Control.new()
	bay.size = BAY
	bay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The frame: dark wood, lighter at its inner edge.
	var frame := Panel.new()
	frame.size = BAY
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wood := StyleBoxFlat.new()
	wood.bg_color = FELT
	wood.border_color = WOOD
	wood.set_border_width_all(int(FRAME))
	wood.set_corner_radius_all(8)
	wood.shadow_color = Color(0, 0, 0, 0.6)
	wood.shadow_size = 18
	wood.shadow_offset = Vector2(0, 10)
	frame.add_theme_stylebox_override("panel", wood)
	bay.add_child(frame)
	var inside := Rect2(FRAME, FRAME, BAY.x - FRAME * 2, BAY.y - FRAME * 2)
	bay.add_child(_gradient_rect(inside, [Color("#251c15"), Color("#0e0b09")], false))
	var rim := Panel.new()
	rim.position = inside.position
	rim.size = inside.size
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge := StyleBoxFlat.new()
	edge.draw_center = false
	edge.border_color = WOOD_LIGHT
	edge.set_border_width_all(2)
	rim.add_theme_stylebox_override("panel", edge)
	bay.add_child(rim)
	# The light inside, from the top: on when it is selected.
	var lamp := _gradient_rect(Rect2(inside.position.x - 60, inside.position.y - 260, inside.size.x + 120, 760),
		[Color(1.0, 0.85, 0.6, 0.3), Color(1.0, 0.85, 0.6, 0.0)], true)
	lamp.name = "Lamp"
	bay.add_child(lamp)
	var machines := Control.new()
	machines.name = "Machines"
	machines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bay.add_child(machines)
	var systems_here := _machines_of(key)
	for top in _shelf_tops(systems_here.size()):
		bay.add_child(_plank(Rect2(inside.position.x, top, inside.size.x, 14)))
	if systems_here.is_empty():
		# A group of games, not of machines (a genre, a year…): its count, large.
		var count := _label(_sans_bold, 96, Color(FG, 0.85))
		count.text = number(int(item.get("gameCount", 0)))
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.position = Vector2(0, 300)
		count.size = Vector2(BAY.x, 120)
		bay.add_child(count)
	# The brass plate: what the compartment holds.
	var plate := Panel.new()
	plate.position = PLATE.position
	plate.size = PLATE.size
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var brass := StyleBoxFlat.new()
	brass.bg_color = Color("#c79d52")
	brass.border_color = Color("#f2d38f")
	brass.set_border_width_all(2)
	brass.set_corner_radius_all(4)
	brass.shadow_color = Color(0, 0, 0, 0.5)
	brass.shadow_size = 6
	brass.shadow_offset = Vector2(0, 3)
	plate.add_theme_stylebox_override("panel", brass)
	plate.add_child(_gradient_rect(Rect2(2, 2, PLATE.size.x - 4, PLATE.size.y - 4), [Color(1, 1, 1, 0.22), Color(0, 0, 0, 0.12)], false))
	for corner in [Vector2(12, 12), Vector2(PLATE.size.x - 12, 12), Vector2(12, PLATE.size.y - 12), Vector2(PLATE.size.x - 12, PLATE.size.y - 12)]:
		var screw := _gradient_rect(Rect2(corner - Vector2(5, 5), Vector2(10, 10)), [Color("#8a6a33"), Color("#5a431e")], true)
		plate.add_child(screw)
	var ink := Color("#2b1d0c")
	var title := _label(_spaced(_sans_bold, 3), 30, ink)
	title.text = item_name(item).to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(20, 10)
	title.size = Vector2(PLATE.size.x - 40, 40)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	plate.add_child(title)
	var counts: Array[String] = []
	if not systems_here.is_empty():
		counts.append("1 system" if systems_here.size() == 1 else "%d systems" % systems_here.size())
	var games := int(item.get("gameCount", 0))
	counts.append("1 game" if games == 1 else "%s games" % number(games))
	var held := _label(_sans, 19, Color(ink, 0.85))
	held.text = "  ·  ".join(counts)
	held.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	held.position = Vector2(20, 52)
	held.size = Vector2(PLATE.size.x - 40, 28)
	plate.add_child(held)
	bay.add_child(plate)
	var tagline := _label(_sans, 19, SOFT)
	tagline.name = "Tagline"
	tagline.text = KINDS.get(key, "")
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.position = Vector2(0, BAY.y + 14)
	tagline.size = Vector2(BAY.x, 28)
	bay.add_child(tagline)
	# Glass over it, a sheen across.
	var glass := Polygon2D.new()
	glass.polygon = PackedVector2Array([Vector2(inside.position.x + 40, inside.position.y), Vector2(inside.position.x + 170, inside.position.y),
		Vector2(inside.position.x + 30, inside.end.y), Vector2(inside.position.x - 100, inside.end.y)])
	glass.color = Color(1, 1, 1, 0.035)
	var clip := Control.new()
	clip.position = Vector2.ZERO
	clip.size = BAY
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(glass)
	bay.add_child(clip)
	_light(bay, false, false)
	return bay


## The tops of the shelves `count` machines stand on, spread down the compartment's room.
static func _shelf_tops(count: int) -> Array:
	var shelves := mini(SHELF_MAX, ceili(count / float(PER_SHELF)))
	var tops := []
	var step := ROOM.size.y / maxf(1, shelves)
	for n in shelves:
		tops.append(ROOM.position.y + step * (n + 1) - 24)
	return tops


## How big a machine stands, `count` of them in the compartment: bigger when it holds few.
static func _slot(count: int) -> Vector2:
	var shelves := maxi(1, mini(SHELF_MAX, ceili(count / float(PER_SHELF))))
	var across := clampi(count, 1, PER_SHELF)
	return Vector2(minf(ROOM.size.x / across - 16, 380), minf(ROOM.size.y / shelves - 60, 250))


## A shelf across the compartment at `rect`: a wooden board, its front edge lit, a shadow under.
func _plank(rect: Rect2) -> Control:
	var plank := Control.new()
	plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plank.position = rect.position
	plank.add_child(_gradient_rect(Rect2(0, 0, rect.size.x, rect.size.y), [WOOD_LIGHT, WOOD], false))
	plank.add_child(_gradient_rect(Rect2(0, rect.size.y, rect.size.x, 22), [Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0)], false))
	return plank


## A compartment lit (selected) or not: its light on, the rest of it bright; dimmed behind glass.
func _light(bay: Control, on: bool, animate: bool) -> void:
	var lamp := bay.get_node("Lamp") as CanvasItem
	var shade := Color.WHITE if on else Color(0.5, 0.48, 0.46)
	if animate:
		var tween := create_tween().set_parallel()
		tween.tween_property(bay, "modulate", shade, 0.18)
		tween.tween_property(lamp, "modulate:a", 1.0 if on else 0.0, 0.18)
	else:
		bay.modulate = shade
		lamp.modulate.a = 1.0 if on else 0.0
	(bay.get_node("Tagline") as CanvasItem).visible = on


## The machines decoded for `names` not decoded yet, on a worker: pictures are slow on a Pi.
func _decode_machines(names: Array) -> void:
	var wanted := []
	for name in names:
		if not _machines.has(name) and not name in wanted:
			wanted.append(name)
	if wanted.is_empty():
		return
	var made := {}
	var work := func() -> void:
		for name: String in wanted:
			made[name] = _read_machine(name)
	var task := WorkerThreadPool.add_task(work)
	_baking.append(task)
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_baking.erase(task)
	_machines.merge(made)


## On a worker: a system's photo, made as small as a shelf shows it; null where there is none.
static func _read_machine(name: String) -> Image:
	var path := DIR + "systems/%s/photo.webp" % name
	if not FileAccess.file_exists(path):
		return null
	var image := Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return null
	var scale := minf(1.0, minf(440.0 / image.get_width(), 300.0 / image.get_height()))
	if scale < 1.0:
		image.resize(maxi(1, int(image.get_width() * scale)), maxi(1, int(image.get_height() * scale)), Image.INTERPOLATE_LANCZOS)
	return image


## A compartment's machines on its shelves, most games first, three a shelf, each standing on
## its shelf; its logo where there is no photo.
func _stand_machines(bay: Control, key: String) -> void:
	var machines := bay.get_node("Machines") as Control
	for old in machines.get_children():
		old.queue_free()
	var systems_here := _machines_of(key)
	var tops := _shelf_tops(systems_here.size())
	var slot := _slot(systems_here.size())
	var most := SHELF_MAX * PER_SHELF
	for n in mini(systems_here.size(), most):
		var s: Dictionary = systems_here[n]
		var name := str(s.get("name", ""))
		var shelf := n / PER_SHELF
		var on_shelf := mini(PER_SHELF, systems_here.size() - shelf * PER_SHELF)
		var slot_x := ROOM.position.x + (ROOM.size.x - on_shelf * slot.x) / 2.0 + (n % PER_SHELF) * slot.x
		var floor_y: float = tops[shelf]
		var image: Image = _machines.get(name)
		var texture: Texture2D = ImageTexture.create_from_image(image) if image != null else _system_image(name, "logo-small.webp", true)
		if texture == null:
			continue
		var fit := minf((slot.x - 14) / texture.get_width(), (slot.y - 20) / texture.get_height())
		var shown := Vector2(texture.get_width(), texture.get_height()) * fit
		if image == null:
			# A logo stands smaller, as a card on the shelf.
			shown *= 0.7
		machines.add_child(_picture(texture, Rect2(Vector2(slot_x + (slot.x - shown.x) / 2.0, floor_y - shown.y + 2), shown)))
	if systems_here.size() > most:
		var more := _label(_mono_wide, 14, SOFT)
		more.text = "+ %d MORE" % (systems_here.size() - most)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		more.position = Vector2(ROOM.position.x, tops[-1] + 20)
		more.size = Vector2(ROOM.size.x - 16, 20)
		machines.add_child(more)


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
