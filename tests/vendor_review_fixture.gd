extends RefCounted
## Existing transaction guards that specifically verify a two-step cancel/
## reject path opt in to the supported ordinary-review preference. New fast
## merchant UI tests intentionally do NOT opt in. Never edit a real user home.
static func enable()->bool:
	var parent=ProjectSettings.globalize_path("user://").simplify_path()
	if not parent.begins_with("/tmp/kx-") or FileAccess.file_exists("user://interaction_policy.local.json"):return false
	var dir=DirAccess.open("user://")
	if dir==null or dir.is_link("interaction_policy.local.json") or dir.dir_exists("interaction_policy.local.json"):return false
	var f=FileAccess.open("user://interaction_policy.local.json",FileAccess.WRITE)
	if f==null:return false
	f.store_string('{"confirm_ordinary":true}');f.close();return true
