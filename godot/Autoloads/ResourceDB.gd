## Auto-loaded node that loads and gives access to all [Background] resources in the game.
extends Node

const NARRATOR_ID := "narrator"

## Fallback aliases when story JSON uses localized or legacy character IDs.
const CHARACTER_ALIASES := {
	"Марек": "marek",
	"Командир": "chief",
	"worker_1": "worker",
}

@onready var _characters := _load_resources("res://Characters/", "_is_character")
@onready var _backgrounds := _load_resources("res://Backgrounds/", "_is_background")


func get_character(character_id: String) -> Character:
	if _characters.has(character_id):
		return _characters[character_id]
	var alias_id: String = CHARACTER_ALIASES.get(character_id, "")
	if alias_id != "" and _characters.has(alias_id):
		return _characters[alias_id]
	return null


func get_narrator() -> Character:
	return _characters.get(NARRATOR_ID)


func get_background(background_id: String) -> Background:
	if _backgrounds.has(background_id):
		return _backgrounds[background_id]
	
	# Fallback: check if it is a raw path to an image
	if background_id.begins_with("res://") or (background_id.find("/") > -1 and (background_id.ends_with(".png") or background_id.ends_with(".jpg") or background_id.ends_with(".jpeg") or background_id.ends_with(".webp"))):
		var path = background_id
		if not path.begins_with("res://"):
			if ResourceLoader.exists("res://" + path):
				path = "res://" + path
				
		if ResourceLoader.exists(path):
			var texture = load(path)
			if texture is Texture2D:
				var bg = Background.new()
				bg.id = "custom_" + path.get_file()
				bg.texture = texture
				return bg
				
	return null


## Finds and loads resources of a given type in `directory_path`.
## As we don't have generics in GDScript, we pass a function's name to do type checks.
## We call that function on each loaded resource with `call()`.
func _load_resources(directory_path: String, check_type_function: String) -> Dictionary:
	var directory := DirAccess.open(directory_path)
	if not directory:
		return {}

	var resources := {}
	var seen_files := {}

	directory.list_dir_begin()
	var filename = directory.get_next()
	while filename != "":
		if not directory.current_is_dir() and not filename.begins_with("."):
			var load_name = filename
			if load_name.ends_with(".remap"):
				load_name = load_name.trim_suffix(".remap")
			
			if load_name.ends_with(".tres") and not seen_files.has(load_name):
				seen_files[load_name] = true
				var resource: Resource = load(directory_path.path_join(load_name))

				if resource and call(check_type_function, resource):
					resources[resource.id] = resource
		filename = directory.get_next()
	directory.list_dir_end()

	return resources


func _is_character(resource: Resource) -> bool:
	return resource is Character


func _is_background(resource: Resource) -> bool:
	return resource is Background
