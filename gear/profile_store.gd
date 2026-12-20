class_name GearProfileStore
extends RefCounted
## Versioned local save. Commit a complete candidate profile with an atomic rename.

var path: String
var writable: bool = true

func _init(save_path: String) -> void:
	path = save_path

func load_or_new(catalog: GearCatalog) -> GearProfile:
	if path.is_empty() or not FileAccess.file_exists(path):
		return GearProfile.starting(catalog)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		writable = false
		push_warning("Unable to read gear profile; preserving existing file.")
		return GearProfile.starting(catalog)
	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	var profile: GearProfile = GearProfile.from_data(catalog, data)
	if profile != null:
		return profile
	# Keep invalid or unsupported local data before allowing a fresh profile.
	var backup: String = path + ".invalid-" + str(Time.get_unix_time_from_system()).replace(".", "-")
	writable = DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(backup)) == OK
	push_warning("Invalid gear profile. Recovery copy: " + backup if writable else "Invalid gear profile; save disabled to preserve the file.")
	return GearProfile.starting(catalog)

func save(profile: GearProfile) -> bool:
	if path.is_empty():
		return true
	if not writable or profile == null:
		return false
	var temporary: String = path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(profile.to_data(), "  "))
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if error != OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path)) == OK
