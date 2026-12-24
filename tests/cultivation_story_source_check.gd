extends SceneTree
## Actual user's full resource root may be checked without opening a slot,
## changing configuration or moving the player. Return 2 for missing map
## or disabled/unavailable route, 1 for missing source, 0 only all checks.
const S=preload("res://quests/cultivation_story/source.gd")
func _initialize():call_deferred("run")
func run():
	var a={}
	for x in OS.get_cmdline_user_args():a[x.get_slice("=",0)]=x.get_slice("=",1)
	if not a.has("--source"):quit(2);return
	var p=S.new()
	var ok=p.prepare(a["--source"],a.get("--supplement",""))
	print("CULTIVATION_STORY_SOURCE ",JSON.stringify(p.review()))
	quit(0 if ok else (2 if p.source_ok else 1))
