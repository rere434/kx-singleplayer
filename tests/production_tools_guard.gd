extends SceneTree
## Read-only source/real old-base tool slot + isolated in-memory candidate
## conversions; no claim of actual UI payment until separate host.
const T=preload("res://game/production_tools.gd")
const Raw=preload("res://game/raw_collection.gd")
var passed=0;var failed=[]
func _initialize():call_deferred("run")
func ck(v:bool,label:String)->bool:
	if v:passed+=1
	else:failed.append(label)
	return v
func done():
	print("PRODUCTION_TOOLS_GUARD ",JSON.stringify({"passed":passed,"failed":failed}));quit(0 if failed.is_empty() else 1)
func run():
	var source="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		elif a.begins_with("--before="):seed=a.trim_prefix("--before=")
	var g=Raw.new();var ok=g.prepare(source)
	if not ck(ok and g.production_ready and g.production.rows.size()==110,"exact original 110 production rows and old base source"):print(g.reason,g.production.error);done();return
	var m=g.production
	ck(m.rows["811014"].effect==169 and m.rows["812104"].effect==676 and m.rows["840010"].capacity==10000 and m.rows["840024"].capacity==25000,"exact official/raw endpoints")
	var edges=0
	for id in m.rows:
		for op in ["quality","level"]:
			if m.edge(id,op)!="":edges+=1
	ck(edges==183,"all 88 quality and 95 same-rank level edges")
	if not ck(FileAccess.file_exists(seed),"actual genuine old base tool seed"):done();return
	var sha=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(not g.ledger(p).is_empty() and not p.has(T.KEY) and T.hold(p,"811")=="811010" and T.hold(p,"840")=="840010" and g.capacity(p)==10000,"old raw source signed and old held tool remains usable"):done();return
	var now=int(Time.get_unix_time_from_system())
	var q=g.upgrade_quote(p,"811","level")
	if not ck(q.ok and q.to=="811020" and q.fee==2 and q.stone==0,"existing true iron tool + local fee correct"):print(q);done();return
	var r=g.upgrade(p,q,now)
	if not ck(r.ok,"candidate same-kind level transformation"):print(r);done();return
	var n=r.profile;var old=m.state(n);var uid=old.families["811"].uid
	ck(old.families["811"].origin=="legacy_base" and n.gold==p.gold-2 and not n.inventory.has("811010") and n.inventory["811020"]==1 and g.duration("121",n)<g.duration("121",p),"legacy base becomes exactly one real next tool with independent UID and faster collection")
	ck(not g.upgrade(n,q,now).ok,"old quote invalid")
	var next=g.upgrade_quote(n,"811","level");var r2=g.upgrade(n,next,now+1)
	ck(r2.ok and m.state(r2.profile).families["811"].uid==uid and r2.profile.inventory.has("811030"),"second candidate preserves first UID")
	# These are deliberately invalid in-memory clones, not written saves.
	var bad=n.duplicate(true);bad.inventory["811010"]=1
	ck(g.ledger(bad).is_empty(),"duplicate same-family ownership fails")
	bad=n.duplicate(true);bad[T.KEY].families["811"].steps[0].fee=0
	ck(g.ledger(bad).is_empty(),"tampered historical fee fails")
	bad=p.duplicate(true);bad.inventory.erase("840010");bad.inventory["840024"]=1
	ck(g.ledger(bad).is_empty(),"unpaid arbitrary advanced cart not accepted")
	bad=p.duplicate(true);bad[Raw.KEY].cargo={"121":1}
	ck(not g.upgrade_quote(bad,"840","level").ok and not g.upgrade_quote(bad,"811","level").ok,"unprocessed cart cannot change tool/vehicle")
	ck(not g.upgrade_quote(p,"811","quality").ok,"without genuine held white stone no quality change")
	ck(FileAccess.get_sha256(seed)==sha,"actual seed unchanged")
	done()
