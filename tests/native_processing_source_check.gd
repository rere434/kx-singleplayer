extends SceneTree
## User-local read-only full resource check, no existing hero/tool/cargo required.
## Placing a test viewport at a real source coordinate in memory proves the
## source terrain/counter contract, not a played journey or actual transaction.
const N=preload("res://game/native_production_counter.gd")
const World=preload("res://world/kx_world.gd")
var findings=[]
var errors=[]
func _initialize():call_deferred("run")
func report(code:int):
	print("NATIVE_PROCESSING_SOURCE_CHECK ",JSON.stringify({"status":code,"source_real_city_required":true,"checks":findings,"errors":errors}));quit(code)
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not args.has("--source"):errors.append("missing --source");report(2);return
	var source=args["--source"];var extra=args.get("--supplement","");var p=N.new()
	if not p.prepare(source) or not p.fresh(true) or p.facts.size()!=2:errors.append(p.why);report(2);return
	if not p.parser.installed:errors.append("centercity03.DMap missing in actual main source; no original city acceptance");report(2);return
	var w=World.new();w.size=Vector2(900,600);w.set_avatar_enabled(false);w.set_supplement_root(extra);root.add_child(w)
	if not w.setup(source,p.physical) or w.state().map!=p.physical:errors.append("actual city open failed; no substitute");w.free();report(2);return
	for id in ["7316","7317"]:
		var row=p.facts[id]
		if not w.restore_state({"map":p.physical,"cell":row.cell,"logical_arrival":"1000","leader":0,"zoom":1.1}):
			errors.append("actual city source foothold unreachable: "+id);continue
		w.resume_world()
		var st=w.state();var proof=p.at(w,source,true)
		var ok=not proof.is_empty() and proof.id==id and proof.domain=="1000"
		findings.append({"id":id,"source_domain":"1000","original_cell":row.cell,"actual_map":st.map,"actual_cell":st.cell,"tiles_found":st.tile_present,"tile_references":st.tile_references,"service_proof":ok})
		if not ok:errors.append("actual city ground/domain/counter proof refused: "+id)
	w.free();report(0 if errors.is_empty() else 1)
