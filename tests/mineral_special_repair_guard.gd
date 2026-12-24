extends SceneTree
## Uses a real prior broken gear save. New raw/ore quantities are explicitly isolated hypothetical
## candidates, never actual game-earned proof and never written to the real player save.
const M=preload("res://game/mineral_refining.gd")
const Smith=preload("res://game/durability_smith.gd")
const State=preload("res://game/addition_state.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String):
	n+=1;if not ok:errors.append(msg);printerr("MINERAL_REPAIR_FAIL ",msg)
func _initialize():call_deferred("run")
func policy(value:String):
	var f=FileAccess.open(M.OVER,FileAccess.WRITE);f.store_string(value);f.close()
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not args.has("--source") or not args.has("--slot"):quit(2);return
	var source=args["--source"];var slot=args["--slot"];var sha=FileAccess.get_sha256(slot);var old=JSON.parse_string(FileAccess.get_file_as_string(slot)).profile
	var smith=Smith.new();var marked=State.inspect(old).pieces["121071"]
	ck(smith.setup(source) and smith.facts.special_grade("121071").grade==1 and old.equipment_slots.wrist=="121071" and marked.uid==2 and int(marked.wear)==int(smith.facts.row("121071").max) and marked.wear==1350,"actual prior own broken good-grade wrist with UID2")
	ck(not smith.preview(old,"normal","121071").ok and not smith.preview(old,"special","121071",false,"4112140").ok,"ordinary zero-durability and disabled optional ore cannot repair")
	policy('{"enabled":true,"repair_q5_chance":100}')
	ck(smith.setup(source) and smith.mineral.rows.size()==18,"exact three original mine families and test-only probability100")
	var p=old.duplicate(true);p.inventory["4112100"]=500;p.inventory["4112000"]=500
	# Explicit guard fixture only: simulates a candidate after true processing to independently check all transaction functions.
	ck(M.record(old,p,{"121":500,"120":500},source).ok,"isolated candidate process receipt")
	var m=M.new();m.setup(source)
	for f in ["121","120"]:
		var x=m.quote(p,f,5,1)
		ck(x.ok and m.commit(p,x.token,func(_c):return {"ok":true}).ok,"isolated candidate exact refined "+f)
	ck(M.owned(p,"4112140")==1 and M.owned(p,"4112040")==1,"both held candidate ores")
	ck(not smith.preview(p,"special","121071",false,"4112040").ok and not smith.preview(p,"special","121071",false,"4111040").ok and not smith.preview(p,"special","121071",false,"4110090").ok and not smith.preview(p,"special","121071",false,"1040039").ok,"wrong families and separate old gold ID cannot masquerade")
	ck(smith.mineral_choices(p,"121071").size()==1 and smith.mineral_choices(p,"121071")[0].id=="4112140","actual grade1 only own processed brass")
	var other=p.duplicate(true);other.created_role.name="异档测试"
	ck(M.inspect(other).is_empty(),"owner-bound receipt not portable to different formal character")
	var before=p.duplicate(true)
	var x=smith.quote(p,"special","121071","4112140")
	ck(x.ok and x.mineral.chance==100 and x.ore_count==0 and x.message.contains("失败"),"explicit isolated chance and no old Q10 debit")
	smith.cancel()
	ck(not smith.commit(p,x.token,func(_c):return {"ok":true}).ok and p==before,"real quote cancellation no cost")
	x=smith.quote(p,"special","121071","4112140")
	ck(not smith.commit(p,x.token,func(_c):return {"ok":false}).ok and p==before,"disk failure no cost and no restoration")
	x=smith.quote(p,"special","121071","4112140");var saved=smith.commit(p,x.token,func(_c):return {"ok":true})
	var expect=marked.duplicate(true);expect.wear=0
	ck(saved.ok and saved.success and State.inspect(p).pieces["121071"]==expect and p.equipment_slots==old.equipment_slots and p.gold==before.gold-int(x.cost) and not p.inventory.has("4112140") and p.inventory["4112040"]==1,"isolated success only wear changes, same UID/+1/gems/nimbus and actual one correct material")
	ck(not smith.commit(p,x.token,func(_c):return {"ok":true}).ok and int(M.inspect(p).used.get("4112140",0))==1 and M.owned(p,"4112140")==0,"one actual candidate consume receipt, replay refused")
	policy('{"enabled":true,"repair_q5_chance":1}')
	ck(smith.setup(source),"explicit test probability1")
	p=before.duplicate(true)
	x=smith.quote(p,"special","121071","4112140")
	var failure=smith.commit(p,x.token,func(_c):return {"ok":true})
	ck(failure.ok and not failure.success and failure.roll>=1 and State.inspect(p).pieces["121071"]==marked and p.gold==before.gold-int(x.cost) and M.owned(p,"4112140")==0,"isolated known failure consumes once as explicitly quoted, retains gear")
	ck(smith.setup(source),"old route still source validated")
	var old_route=before.duplicate(true);var q=smith.quote(old_route,"buy")
	ck(q.ok and smith.commit(old_route,q.token,func(_c):return {"ok":true}).ok,"isolated old gold purchase remains exact separate ID")
	q=smith.quote(old_route,"special","121071")
	var r=smith.commit(old_route,q.token,func(_c):return {"ok":true})
	ck(r.ok and not q.has("mineral") and not old_route.inventory.has(State.GOLD_ORE) and M.owned(old_route,"4112140")==1 and State.inspect(old_route).pieces["121071"]==expect,"old Q10 guarantee and local mineral untouched")
	ck(FileAccess.get_sha256(slot)==sha,"prior actual broken slot not modified")
	print("MINERAL_SPECIAL_REPAIR_GUARD ",JSON.stringify({"checks":n,"errors":errors,"actual_target_uid":marked.uid,"failure_roll":failure.get("roll"),"source_rows":smith.mineral.rows.size()}));quit(0 if errors.is_empty() else 1)
