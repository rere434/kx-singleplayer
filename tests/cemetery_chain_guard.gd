extends SceneTree
## One continuous actual engine traversal of real 5670 task records, on
## explicitly AUTHOR checker terrain only; high-level genuine historic role
## file read-only. All task candidates are accepted/rejected IN MEMORY.
## No actual user's original map, completed record or currency is invented.
const C=preload("res://quests/bulk_native/catalog.gd")
const K=preload("res://quests/bulk_native/contract.gd")
const R=preload("res://quests/bulk_native/reviewed_cemetery.gd")
const H=preload("res://game/school_heart_ledger.gd")
const W=preload("res://world/kx_world.gd")
const Disk=preload("res://app/persistence.gd")
const UI=preload("res://quests/bulk_native/panel.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
class App extends Node:
	var world_view
	var source=""
	var supplement=""
	var profile={}
	var SLOT="user://no-real-player-write.json"
	var screen="world"
	var training=false
	var block_save=false
	var journey
	var notice=""
	func _init():journey=self
	func can_enter(id):return world_view._available.has(id)
	func select_world_map(id):return world_view.switch_map(id)
	func tell(t):notice=t
	func _wild_slot_current():return true # Controlled author candidate writer only
class Journal extends Node:
	var world
	var skin=preload("res://app/quest_journal_skin.gd").new()
	var story_level_step=100
	var depot_writer:Callable
var a
var w
var j
var ui
var count=0
var errors=[]
var calls=0
var failed_calls=0
var allow=true
var old={}
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	count+=1;print("CEMETERY_CHAIN_",("OK " if ok else "FAIL "),msg)
	if not ok:errors.append(msg)
	return ok
func writer(_c:Dictionary)->Dictionary:
	calls+=1
	if not allow:failed_calls+=1
	return {"ok":allow}
func done():
	if is_instance_valid(a):a.free()
	print("CEMETERY_CHAIN_GUARD ",JSON.stringify({"checks":count,"errors":errors,"candidate_calls":calls,"candidate_refusals":failed_calls,"genuine_player_writes":0,"terrain":"AUTHOR checker, not original 2120"}))
	quit(0 if errors.is_empty() else 1)
func wait_read()->bool:
	var end=Time.get_ticks_msec()+90000
	while ui.busy!="" and Time.get_ticks_msec()<end:await process_frame
	return ui.busy=="" and ui.catalog!=null and ui.catalog.ready
func select_(id:String)->bool:
	ui.search.text=id;ui.populate()
	for i in ui.list.item_count:
		if str(ui.list.get_item_metadata(i))==id:
			ui.list.select(i);ui.choose(i);return ui.selected==id
	return false
func verify(id:String)->bool:
	if not select_(id):return false
	ui.prepare_btn.pressed.emit()
	return await wait_read() and ui.rules.verified_rows.has(id)
func walk()->bool:
	for i in 16000:
		if w.state().steps_left==0:return true
		w._process(.085)
	return false
func npc()->bool:
	ui.refresh();if ui.go.disabled:return false
	ui.go.pressed.emit()
	if ui.routed=="" or not walk() or not w.request_source_quest():return false
	return ui.win.visible and not ui.act.disabled
func field()->bool:
	ui.refresh();if ui.go.disabled:return false
	ui.go.pressed.emit()
	if not walk():return false
	ui.open();ui.refresh()
	return ui.win.visible and not ui.act.disabled and ui.rules.status(a.profile,ui.selected).action=="field"
func current(id:String)->Dictionary:return K.ledger(a.profile).get("records",{}).get(id,{})
func mixed_wallet_test():
	# Deliberately authored *structure-only* old school phase/pack receipt.
	# Not a claimed historical user transaction. Proves algebra with the same
	# two actual in-memory story award UIDs + existing legacy wallet shape.
	var c=a.profile.duplicate(true);var d=H.blank(c);var school=H.school(c);var id=H.FIRST[school]
	d.uid="a".repeat(64);d.map_stamp="b".repeat(64);d.phase=2
	d.grants[id]={"quest":id,"uid":H.receipt_uid(d,id),"original_xp":300,"xp_divisor":100,"xp":3,"opened":true};c[H.KEY]=d
	H.set_count(c,H.HEART,7)
	ck(not H.inspect(c).is_empty() and H.inspect(c).hearts==7 and H.inspect(c).record.phase==2,"STRUCTURE fixture legacy 5 opened hearts + 2 story claims =7; school own record kept")
	var box="2001235";var v=H.BOXES[box]
	d.phase=3;d.trades["1"]={"uid":H.trade_uid(d,1,box),"box":box,"egg":v.egg,"cost":2,"price_basis":"local_minimum_configured","binding":"c".repeat(64),"opened":false,"hatch_serial":0,"hatch_uid":""}
	H.set_count(c,box,1);H.set_count(c,H.HEART,5)
	ck(not H.inspect(c).is_empty() and H.inspect(c).hearts==5 and not H.next_box(c,box).is_empty(),"STRUCTURE fixture legacy exact trade consumes actual shared count algebra, remains own UID")
	var bad=c.duplicate(true);bad.inventory[H.HEART]=6
	ck(H.inspect(bad).is_empty(),"unreceipted mixed extra heart rejects")
func run():
	var x=OS.get_cmdline_user_args()
	if x.size()!=3 or not OS.get_environment("HOME").get_file().begins_with("kx-bulk-proof-"):quit(3);return
	var hash_=FileAccess.get_sha256(x[2]);var slot=Disk.read_json(x[2]);old=Disk.unpack_slot(slot.value).profile
	var actual=C.new()
	if not ck(actual.prepare(x[0]) and actual.summary.source_rows==2995 and actual.summary.exact_literal==169 and actual.summary.metadata_ready==26 and actual.summary.reviewed_rows==12 and actual.summary.reviewed_ready==0,"current true source strict defaults keep both reviewed regions explicitly locked"):print(actual.why,actual.summary);done();return
	if not ck(Disk.write_json(C.LOCAL,{"allow_auto16_manual":true,"allow_closed_root_manual":true,"local_task_satchel":true}).ok,"isolated previous three option config"):done();return
	var old_three=C.new()
	ck(old_three.prepare(x[0]) and old_three.summary.metadata_ready==110 and old_three.summary.reviewed_ready==0,"prior M105 three options preserve exactly 110; no surprise new reward")
	a=App.new();root.add_child(a);a.source=x[1];a.profile=old.duplicate(true)
	w=W.new();w.size=Vector2(900,570);w.set_avatar_enabled(false);a.add_child(w);a.world_view=w
	if not ck(w.setup(x[1],"cemetery"),"actual world on explicitly AUTHOR cemetery checker, genuine historical role"):done();return
	var st=w.state();if not ck(w._install_map("cemetery",Vector2i(st.cell[0],st.cell[1]),"2120"),"controlled setup at correct logical domain; M106 route separately proven"):done();return
	j=Journal.new();j.world=w;j.depot_writer=writer;w.add_child(j)
	ui=UI.new();j.add_child(ui);ui.setup(j,a)
	w.source_quest_requested.connect(func(d,n,c):ui.from_here(d,n,c))
	ui.open()
	if not await wait_read():done();return
	ui.enable_btn.pressed.emit()
	if not ck(await wait_read() and ui.catalog.summary.metadata_ready==122 and ui.catalog.summary.reviewed_ready==12 and ui.catalog.policy.reviewed_cemetery,"explicit existing UI one-click enables both reviewed regions; 122 candidates total"):print(ui.catalog.summary);done();return
	var c=C.new();c.prepare(x[0]);var m=K.new();m.setup(c,100)
	ck(not m.prepare_row("6601").ok and not m.prepare_row("6605").ok,"cloud still lacks actual original cemetery; no actual game completion implication")
	ck(R.CHAIN.all(func(id):return c.rows.has(id) and c.rows[id].blocked.is_empty()),"all 18 original chain source rows independently qualify")
	ck(not c.rows.has("6617") or not c.rows["6617"].blocked.is_empty(),"unbound actual monster drop 6617 stays unsupported")
	ck(not c.rows.has("6619") or not c.rows["6619"].blocked.is_empty(),"conflicting 6619 stays unsupported")
	if not ck(await verify("6601") and ui.rules.status(a.profile,"6601").blocked.contains("6600") and not H.inspect(a.profile).is_empty() and not a.profile.has(H.KEY),"actual old profile cannot bypass 6600, own school state unchanged"):done();return
	var claimed=0;var previous="";var fields=0
	for id in R.CHAIN:
		if not await verify(id):ck(false,"verify "+id);done();return
		if not npc():ck(false,"actual start walk/F "+id);done();return
		var pre=K.ledger(a.profile).records.get(previous,{})
		var start_calls=calls;ui.act.pressed.emit();var r=current(id)
		if not ck(calls==start_calls+1 and r.get("phase")==1 and (previous=="" or r.prior_proof==pre.receipt),"actual accept #"+id+" and strict predecessor receipt"):print(ui.message);done();return
		if id=="6602":
			# Configuration changes after receipt accepted; must keep the
			# already frozen quantity and source stamp; later restore 1.
			var config=C.config();config.erase("schema");config.heart_units=2
			if not Disk.write_json(C.LOCAL,config).ok:ck(false,"test changed quantity config");done();return
			ui.read_();if not await wait_read() or not await verify(id):done();return
			ck(current(id).extra.heart_units==1 and ui.catalog.policy.heart_units==2,"pending #6602 froze original configured 1 even after user config changed to2")
		if id in R.FIELD_IDS:
			if id=="6601":ck(r.bag=={R.TOOL:1},"actual accepted shovel only; no premature three goal tokens")
			else:ck(r.bag.is_empty(),"actual accepted search has no premature item "+id)
			for n in ui.catalog.rows[id].reviewed.goals:
				var before=a.profile.duplicate(true);var n_calls=calls
				if not ck(not ui.rules.contact_field(a.profile,w,id) or ui.rules.here_field(w,n),"no remote point action "+n.item):done();return
				if not field():ck(false,"actual walk to exact map point "+n.item);done();return
				if n.item=="2011333":
					allow=false;ui.act.pressed.emit()
					ck(calls==n_calls+1 and Compare.same_data(a.profile,before),"controlled rejected first excavation retains actual shovel, no goal item; same point retry")
					allow=true;n_calls=calls
				ui.act.pressed.emit();r=current(id)
				if not ck(calls==n_calls+1 and r.extra.done.has(n.item) and int(r.bag.get(n.item,0))==1,"actual on-foot explicit point action "+n.item+" gives one isolated token"):print(ui.message,w.state());done();return
				fields+=1
				var once=calls;ui.act.pressed.emit()
				ck(calls==once,"point action cannot repeat "+n.item)
				ck(not K.ledger(JSON.parse_string(JSON.stringify(a.profile))).is_empty(),"point receipt cold numeric valid "+n.item)
			ck(ui.rules.status(a.profile,id).action=="finish","all exact physical points required before original NPC finish "+id)
		if not npc():ck(false,"actual end walk/F "+id);done();return
		var pre_finish=a.profile.duplicate(true);start_calls=calls
		if id=="6612":
			allow=false;ui.act.pressed.emit()
			ck(calls==start_calls+1 and Compare.same_data(a.profile,pre_finish),"controllable heart award CAS rejects all currency/XP/item simultaneously")
			allow=true;start_calls=calls
		ui.act.pressed.emit();r=current(id)
		if not ck(calls==start_calls+1 and r.get("phase")==2 and r.bag.is_empty() and K.ledger(a.profile).records[id].receipt==K.receipt(r),"actual one finish receipt #"+id):print(ui.message);done();return
		if id in R.HEART_IDS:
			claimed+=1
			if not ck(H.inspect(a.profile).hearts==claimed and K.heart_earned(a.profile).claims[id].uid==r.uid and not a.profile.has(H.KEY),"exact original heart item with own actual source receipt, doesn't invent school phase "+id):done();return
		if id=="6602":
			var config=C.config();config.erase("schema");config.heart_units=1
			ck(Disk.write_json(C.LOCAL,config).ok,"restore actual configured1 for next independent award")
			ui.read_();if not await wait_read():done();return
		var once=calls;ui.act.pressed.emit();ck(calls==once,"completed ID no repeated settlement #"+id)
		previous=id
	var final=K.ledger(a.profile);var cold=JSON.parse_string(JSON.stringify(a.profile));var inv=old.inventory.duplicate(true);H.set_count({"inventory":inv},H.HEART,2)
	ck(final.records.size()==18 and fields==6 and final.records.values().all(func(z):return z.phase==2) and H.inspect(cold).hearts==2 and K.heart_earned(cold).claims.size()==2,"complete 18 receipts + six distinct physical actions + two original heart sources; cold valid")
	ck(Compare.same_data(inv,cold.inventory) and cold.gold==old.gold+18*300 and not cold.has(H.KEY),"ordinary inventory changes only two earned hearts; numeric gold once, no school phase or raw tool")
	var bad=cold.duplicate(true);bad[H.KEY]={};ck(H.inspect(bad).is_empty(),"invalid fabricated school wallet not accepted")
	bad=cold.duplicate(true);bad[K.KEY].records["6601"].extra.done.erase("2011334");ck(K.ledger(bad).is_empty(),"invalid three-point receipt rejected")
	bad=cold.duplicate(true);bad[K.KEY].records["6602"].extra.heart_units=2;ck(K.ledger(bad).is_empty() and H.inspect(bad).is_empty(),"altered finished heart qty invalidates original receipt")
	mixed_wallet_test()
	ck(FileAccess.get_sha256(x[2])==hash_ and not FileAccess.file_exists(a.SLOT),"actual genuine old role untouched; only controlled in-memory candidate receipts")
	done()
