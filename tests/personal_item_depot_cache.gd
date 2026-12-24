extends SceneTree
const Depot=preload("res://game/personal_item_depot.gd")
var n=0;var errors=[]
func ck(b,name):n+=1;if not b:errors.append(name)
func _initialize():call_deferred("go")
func go():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var base=args[0];var fixture=args[1]
	if not fixture.get_base_dir().get_file().begins_with("kx-depot-source-cache-"):quit(3);return
	var a=Depot.new();var b=Depot.new()
	var t=Time.get_ticks_msec();ck(a.open(base) and not a.cache_hit and a.names.size() in [57,113],"first open verifies full real source");var cold_ms=Time.get_ticks_msec()-t
	t=Time.get_ticks_msec();ck(b.open(base) and b.cache_hit and b.names==a.names and b.max_wear==a.max_wear,"same root and all exact hashes; 57 original names/durabilities");var warm_ms=Time.get_ticks_msec()-t
	ck(b.current(true) and b.pending.is_empty() and b.who.is_empty(),"transaction deep verification retained; no player or pending quote shared")
	a.names.clear();a.records.clear();var c=Depot.new();ck(c.open(base) and c.cache_hit and c.current(true) and c.names.size()==b.names.size() and b.names.size() in [57,113],"no writable dictionary or proofs shared")
	var d=Depot.new();ck(d.open(fixture) and not d.cache_hit and d.names.size()==57,"same bytes in different resource root require fresh parse")
	var before=d.records["ini/Helptxt.ini"].duplicate();var cmd=OS.execute(OS.get_environment("KX_DEPOT_TEST_PY"),[ProjectSettings.globalize_path("res://tests/personal_item_depot_cache.py"),"--mutate-private",fixture])
	var file=d.source.locate("ini/Helptxt.ini");ck(cmd==0 and before[1]==FileAccess.get_size(file) and before[2]==FileAccess.get_modified_time(file) and before[3]!=FileAccess.get_sha256(file),"isolated sample changed, same filename/size/mtime")
	var e=Depot.new();ck(not e.open(fixture) and not e.cache_hit and e.names.is_empty() and not d.current(true),"stale warm facts refused both at re-open and at transaction")
	print("PERSONAL_DEPOT_CATALOG ",JSON.stringify({"checks":n,"failures":errors,"cold_ms":cold_ms,"warm_ms":warm_ms,"real_original_rows":b.names.size(),"hashes_rechecked":b.records.size()+Depot.OPTION_FILES.size(),"scope":"Linux Godot local data only, not full UI/Windows FPS"}));quit(0 if errors.is_empty() else 1)
