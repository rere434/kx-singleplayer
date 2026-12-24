extends SceneTree
const M=preload("res://game/mineral_refining.gd")
const Raw=preload("res://game/raw_collection.gd")
var errors=[];var n=0
func ck(ok:bool,msg:String):
	n+=1;if not ok:errors.append(msg);printerr("MINERAL_FAIL ",msg)
func _initialize():call_deferred("run")
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not args.has("--source") or not args.has("--slot"):quit(2);return
	var source=args["--source"];var slot=args["--slot"];var sha=FileAccess.get_sha256(slot)
	var original=JSON.parse_string(FileAccess.get_file_as_string(slot)).profile
	var raw=Raw.new();ck(raw.prepare(source),"original raw/production tool source")
	var config=M.config();ck(not config.is_empty() and not config.enabled,"default off")
	var now=int(Time.get_unix_time_from_system());var pre=raw.ledger(original)
	ck(not pre.is_empty() and raw.cargo_total(pre)==15000 and int(pre.cargo.get("121",0))==10000 and int(pre.cargo.get("200",0))==5000,"real loaded prior 15,000 cargo (10,000 brass +5,000 cedar) with upgraded UID cart")
	var legacy=raw.process_cargo(original,now)
	ck(legacy.ok and not legacy.profile.has(M.KEY) and int(legacy.profile.inventory.get("4112100",0))==int(original.inventory.get("4112100",0))+10000 and int(legacy.profile.inventory.get("4120000",0))==int(original.inventory.get("4120000",0))+5000,"default legacy process unchanged, no optional credit")
	var f=FileAccess.open(M.OVER,FileAccess.WRITE);f.store_string('{"enabled":true}');f.close()
	var m=M.new();ck(m.setup(source) and m.rows.size()==18,"3 source base +15 exact original q5–9; no gold family")
	ck(M.target("100",9)=="" and M.target("121",10)=="" and M.grade_of("1040039")==0 and M.grade_of("4110090")==0,"both gold variants isolated")
	ck(M.credit(legacy.profile,"121")==0 and not m.check(legacy.profile,"121",5,1).ok,"old actual scalar inventory not backfilled")
	var newp=raw.process_cargo(original,now)
	if not newp.ok:printerr(newp.message)
	ck(newp.ok and M.credit(newp.profile,"121")==10000 and raw.cargo_total(raw.ledger(newp.profile))==0,"candidate probe actual old loaded cargo, optional new process credit")
	var p=newp.profile
	var old=p.duplicate(true);var q=m.quote(p,"121",5,1)
	ck(q.ok and q.unit==100 and q.fee==5,"config actual cost and eligible true raw amount")
	ck(not m.commit(p,q.token,func(_x):return {"ok":false}).ok and old==p,"writer denial unchanged")
	q=m.quote(p,"121",5,1);m.cancel()
	ck(not m.commit(p,q.token,func(_x):return {"ok":true}).ok and old==p,"cancel unchanged")
	q=m.quote(p,"121",5,1)
	ck(m.commit(p,q.token,func(_x):return {"ok":true}).ok and not m.commit(p,q.token,func(_x):return {"ok":true}).ok,"candidate only one confirmation")
	ck(M.owned(p,"4112140")==1 and int(p.inventory["4112140"])==1 and int(p.inventory["4112100"])==int(old.inventory["4112100"])-100 and int(p.gold)==int(old.gold)-5 and M.credit(p,"121")==9900,"exact distinct raw input, output, fee and credit")
	ck(not m.check(p,"120",5,1).ok and not m.check(p,"110",5,1).ok,"wrong mineral family never substituted")
	var bad=p.duplicate(true);bad[M.KEY].events[1][4]=50000
	ck(M.inspect(bad).is_empty() and M.credit(bad,"121")==0,"malformed transaction fails closed")
	bad=p.duplicate(true);bad.inventory.erase("4112100")
	ck(M.credit(bad,"121")==0 and not m.check(bad,"121",5,1).ok,"stored outside actual bag doesn't pay")
	ck(sha==FileAccess.get_sha256(slot),"prior real save unmodified; all new candidate checks in memory only")
	print("MINERAL_REFINING_GUARD ",JSON.stringify({"checks":n,"errors":errors,"source_rows":m.rows.size()}));quit(0 if errors.is_empty() else 1)
