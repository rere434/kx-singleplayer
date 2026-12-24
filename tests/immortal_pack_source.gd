extends SceneTree
const M=preload("res://game/immortal_vessel.gd")
var failed=[]
func ck(y:bool,s:String):
	if not y:failed.append(s);printerr("IMMORTAL_PACK_FAIL ",s)
func _initialize():
	var source="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	var q=JSON.parse_string(FileAccess.get_file_as_string(seed)) if FileAccess.file_exists(seed) else {}
	var p=q.get("profile",{}) if q is Dictionary else {}
	var m=M.new()
	ck(m.prepare(source),"actual original M51 and 5/10 rows")
	if m.sig!="" and not p.is_empty():
		var t=M.Rest.now();var old=m.ledger(p,t)
		ck(m.pack_sig.length()==64 and m.catalog["2007985"].price==10 and m.catalog["2007998"].price==10,"exact two original package prices and source seal")
		ck(not old.is_empty() and not p.has(M.PACK_KEY) and M.purchased(p,source,"2007985")==0 and M.purchased(p,source,"2007998")==0,"old actual M51 wallet remains valid with zero extra packages")
		var c=p.duplicate(true);c.inventory["2007985"]=1
		ck(m.ledger(c,t).is_empty() and M.purchased(c,source,"2007985")==-1,"unpaid fake bag package invalidates local provenance")
		ck(not m.buy(p,t,"2007985").ok and not p.has(M.PACK_KEY),"without actual growth/consumer never sells")
		ck(m.ledger(p,t)==old,"failed preview never changes old wallet")
	else:ck(false,"actual source/seed unavailable")
	var dyn=load("res://game/immortal_vessel.gd")
	var stat=dyn.get_script_method_list().any(func(r):return r.get("name")=="config" and (int(r.get("flags",0)) & METHOD_FLAG_STATIC)!=0)
	ck(stat,"Godot detects declared static purchase consumer through method list")
	print("IMMORTAL_PACK_SOURCE ",JSON.stringify({"failed":failed,"pack_sig":m.pack_sig,"static_method_probe":stat,"original_prices":m.catalog.size()}));quit(0 if failed.is_empty() else 1)
