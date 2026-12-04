# Packs the theme into a Forma theme add-on: <out>/collector/theme.pck and addon.json. Run with
# Godot from this repository's root, after scripts/fetch-systems.sh:
#   godot --headless --path scripts/godot-pack -s ../godot-pack.gd -- <out>
# The pack holds res://themes/collector/: the theme (godot/) and the pictures and facts of each
# system Cyber keeps (systems/<id>/: info.json, logo.webp, logo-small.webp, photo.webp, its best
# sellers' boxes; art.json).
extends SceneTree

const ID := "collector"
const ROOT := "res://themes/collector/"
const SYSTEM_FILES := ["info.json", "logo.webp", "logo-small.webp", "photo.webp"]


func _init() -> void:
	var repo := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if not args.is_empty() else repo.path_join("dist")
	var systems := repo.path_join("systems")
	if not DirAccess.dir_exists_absolute(systems):
		printerr("pack: no systems/; run scripts/fetch-systems.sh first")
		quit(1)
		return
	var theme = JSON.parse_string(FileAccess.get_file_as_string(repo.path_join("godot/theme.json")))
	var folder := out.path_join(ID)
	DirAccess.make_dir_recursive_absolute(folder)
	var packer := PCKPacker.new()
	packer.pck_start(folder.path_join("theme.pck"))
	var count := _add_tree(packer, repo.path_join("godot"), ROOT)
	packer.add_file(ROOT + "systems/art.json", systems.path_join("art.json"))
	for id in DirAccess.get_directories_at(systems):
		for file: String in SYSTEM_FILES:
			var source := systems.path_join(id).path_join(file)
			if FileAccess.file_exists(source):
				packer.add_file(ROOT + "systems/%s/%s" % [id, file], source)
				count += 1
		var sellers := systems.path_join(id).path_join("bestsellers")
		if DirAccess.dir_exists_absolute(sellers):
			for file in DirAccess.get_files_at(sellers):
				if file.ends_with(".webp"):
					packer.add_file(ROOT + "systems/%s/bestsellers/%s" % [id, file], sellers.path_join(file))
					count += 1
	packer.flush()
	FileAccess.open(folder.path_join("addon.json"), FileAccess.WRITE).store_string(JSON.stringify({
		"id": ID, "name": theme.name, "version": theme.version, "author": theme.author,
		"description": theme.description, "category": "theme",
		"theme": { "pack": "theme.pck", "contract": 1 } }, "  "))
	print("packed %d files into %s" % [count + 1, folder])
	quit()


func _add_tree(packer: PCKPacker, dir: String, at: String) -> int:
	var count := 0
	for file in DirAccess.get_files_at(dir):
		packer.add_file(at + file, dir.path_join(file))
		count += 1
	for sub in DirAccess.get_directories_at(dir):
		count += _add_tree(packer, dir.path_join(sub), at + sub + "/")
	return count
