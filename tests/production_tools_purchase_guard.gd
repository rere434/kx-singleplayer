extends SceneTree
## Genuine earlier player slot without tools; in-memory new purchase
## candidate verifies the separate UID path. Read-only, no new payment.
const Raw=preload("res://game/raw_collection.gd")
const T=preload("res://game/production_tools.gd")
var ok=0;var failures=[]
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	if v:ok+=1
	else:failures.append(s)
	return v
func done():
	print("PRODUCTION_TOOL_NEW_PURCHASE ",JSON.stringify({"passed":ok,"failed":failures}));quit(0 if failures.is_empty() else 1)
func run():
	var src="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):src=a.trim_prefix("--source=")
		elif a.begins_with("--before="):seed=a.trim_prefix("--before=")
	if not ck(FileAccess.file_exists(seed),"verified genuine previous role slot"):done();return
	var sha=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(not p.has(T.KEY) and T.hold(p,"811")=="" and p.gold>=20,"real earned funds and no production tools"):done();return
	var m=Raw.new()
	if not ck(m.prepare(src) and m.production_ready,"true native 110-source table"):done();return
	var buy=m.buy(p,"811010")
	if not ck(buy.ok,"actual-source buy *candidate*, not persisted payment"):print(buy);done();return
	var n=buy.profile;var record=m.production.state(n)
	if not ck(record.families.has("811") and record.families["811"].origin=="actual_purchase" and record.families["811"].steps[0].op=="base" and n.gold==p.gold-5 and T.hold(n,"811")=="811010","new unique UID and base cost in same candidate"):done();return
	var uid=record.families["811"].uid;var q=m.upgrade_quote(n,"811","level");var next=m.upgrade(n,q,int(Time.get_unix_time_from_system()))
	ck(next.ok and m.production.state(next.profile).families["811"].uid==uid and not m.buy(next.profile,"811010").ok,"same new UID preserved, no replacement base buy when upgraded")
	ck(not m.buy(p,"811011").ok,"cannot bypass quality by buying advanced raw row directly")
	ck(FileAccess.get_sha256(seed)==sha,"source actual previous slot byte identical")
	done()
