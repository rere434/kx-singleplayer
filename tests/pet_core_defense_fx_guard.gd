extends "res://tests/pet_core_defense_guard.gd"
const Arena=preload("res://app/arena.gd")
class TraceSim extends "res://game/battle_sim.gd":
	var receipts:Array=[]
	func act(id:String,target:String)->Dictionary:
		var prior=snapshot() if id in ["6197191","6197196"] else {}
		var r=super.act(id,target)
		if r.ok and not prior.is_empty():receipts.append({"prior":prior,"after":snapshot(),"events":r.events.duplicate(true),"consumed":false})
		return r
	func _advance(events:Array):
		var prior=snapshot() if not units.is_empty() else {};var begin=events.size()
		super._advance(events)
		if not prior.is_empty() and events.size()>begin:
			var added=events.slice(begin)
			if added.any(func(e):return e.get("phase") in ["core_regen","core_auto_revive"]):receipts.append({"prior":prior,"after":snapshot(),"events":added.duplicate(true),"consumed":false})
var traces:Array=[]
func field(b,p):
	var s=TraceSim.new().setup(b);s.start(p,11);traces.append(s);return s
func harm(s,v:Dictionary,amount:int,seed_:int,by:String="attack",n_:int=1)->Array:
	var prior=s.snapshot();var e=super.harm(s,v,amount,seed_,by,n_)
	s.receipts.append({"prior":prior,"after":s.snapshot(),"events":e.duplicate(true),"consumed":false})
	return e
func ck(ok:bool,msg:String)->bool:
	var good=super.ck(ok,msg)
	if not good:return false
	var wanted={"one source extra dodge rejects entire actual segmented damage action":"evade","same original body immediately revives to cap once; lethal segmented batch stops; temporary states only clear":"core_auto_revive","lower raw 40% roll succeeds and recovers 30% max":"core_auto_revive","actual personal turn capped original 20% recovery, no mana cost":"core_regen","lethal real bleed advances without duplicate turn healing, native same-body revival":"core_auto_revive","1500 MP same actual corpse, 80% local maximum formula, raw empty group":"core_active_revive","source 1000MP cleanse removes actual implemented negative states, retains gear and exact source routes":"core_cleanse","legal no-negative cleanse emits zero and still costs true MP":"core_cleanse"}
	if not wanted.has(msg):return true
	var mode=wanted[msg];var hit={};var record={}
	# Most recent actual receipt, including a true _advance bleed/regen event.
	for s in range(traces.size()-1,-1,-1):
		for k in range(traces[s].receipts.size()-1,-1,-1):
			var item=traces[s].receipts[k]
			if item.consumed:continue
			var found=item.events.filter(func(e):return e.get("kind")=="evade" if mode=="evade" else e.get("phase")==mode)
			if found.size()==1:hit=found[0];record=item;break
		if not record.is_empty():break
	if not super.ck(not record.is_empty(),"actual underlying simulation event found "+msg):return false
	record.consumed=true
	var source="";var cache=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--fx-cache="):cache=arg.trim_prefix("--fx-cache=")
	var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",cache);ar.setup(source,{},record.prior)
	var fx=ar.sk_fx;var target=str(hit.target);var old=ar.actors[target];var native=old.unit_id;var pos=old.position;var gen=ar._seat_generation[target]
	ar.play_events(record.events);ar.update_state(record.after)
	var active=mode in ["core_active_revive","core_cleanse"];var number=int(hit.amount);var labels=[]
	var label=""
	if active:
		var source_pet=ar.actors.pet2;var q=fx._queue.filter(func(e):return str(e.id)==str(hit.skill) and e.ph=="hit")
		super.ck(source_pet.action=="source:901" and source_pet.info().path.ends_with("/monster/101/901.c3") and q.size()==1 and is_equal_approx(q[0].time,1.8) and q[0].impact.contacts.map(func(c):return c.id)==[target],"actual active source pet own 901 and true selected contact "+mode)
		if mode=="core_active_revive":super.ck(ar.actors[target]==old and old.unit_id==native and old.position==pos and old.action=="idle" and ar._seat_generation[target]==gen+1 and not ar.flags[target].has("ko") and ar.toast.contains("原表无命中组"),"actual core active same corpse restores true original idle, known original NULL group")
		else:super.ck(ar.toast.contains("缺2组原演出") and not ar.toast.contains("缺原音"),"actual original cleanser source gaps, silent route")
		label="复生 +%d"%number if mode=="core_active_revive" else ("解除%d项不良状态"%number if number>0 else "无不良状态")
		fx._process(1.81);for tr in get_processed_tweens():tr.custom_step(1.81)
	else:
		label={"evade":"闪避","core_regen":"内丹回复 +%d"%number,"core_auto_revive":"自动复活 +%d"%number}[mode]
		fx._process(.55);for tr in get_processed_tweens():tr.custom_step(.55)
		if mode=="core_auto_revive":super.ck(ar.actors[target]==old and old.unit_id==native and old.position==pos and not ar.flags[target].has("ko") and ar._seat_generation[target]==gen,"actual same-action original body was revived; no invented corpse or actor change")
	labels=ar.tips.filter(func(t):return t.id==target).map(func(t):return t.text)
	var verified=super.ck(labels.count(label)==1 and fx.issued_fx==0 and fx.issued_sounds==0,"actual outcome appears exactly once with no false native sound or FX "+mode)
	print("CORE_DEFENSE_ACTUAL_FX ",JSON.stringify({"mode":mode,"skill":hit.skill,"actual_target":target,"actual_amount":number,"label":label,"same_body":ar.actors[target]==old,"source_null_or_missing":true,"source_silent":true,"scope":"actual simulation with isolated source comparator levels and seeded outcomes"}))
	ar.free();return good and verified
