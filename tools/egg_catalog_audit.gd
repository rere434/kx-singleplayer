extends SceneTree
## Read-only inventory for the user's actual local directory. No sample counts assumed.
const Index=preload("res://game/egg_catalog.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Hatch=preload("res://game/egg_hatch.gd")
func _initialize():call_deferred("run")
func run():
	var root_path="";var codex="user://kx_codex/catalog.json";var deep=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):root_path=arg.trim_prefix("--asset-root=")
		elif arg.begins_with("--codex="):codex=arg.trim_prefix("--codex=")
		elif arg=="--verify-all":deep=true
		else:print(JSON.stringify({"ok":false,"error":"unknown argument: "+arg}));quit(2);return
	var birth=Birth.new();var loaded=birth.open(root_path,codex);var i=Index.new();var options=Hatch.rules()
	if not loaded.ok or not i.begin(root_path,birth,Hatch.allowed_ids(options),false,Hatch.auto_policy(options)):print(JSON.stringify({"ok":false,"error":i.error if loaded.ok else loaded.message}));quit(1);return
	var started=Time.get_ticks_msec()
	while i.phase=="index":i.step();await process_frame
	if deep:
		i.verify_available()
		while i.pool.phase=="verify":i.step();await process_frame
	var out={"ok":i.phase=="ready","summary":i.summary(),"allowed_policy_valid":not options.is_empty(),"model_scan":"all explicit candidates with local files" if deep else "metadata only; models not yet verified","elapsed_ms":Time.get_ticks_msec()-started,"rows":i.list_rows()}
	print(JSON.stringify(out));quit(0 if out.ok else 1)
