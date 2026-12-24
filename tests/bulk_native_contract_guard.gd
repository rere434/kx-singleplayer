extends SceneTree
## Source is genuine 5670 tables; surfaces AUTHOR checker only. Both old
## characters are true prior real earned slots, never opened for write.
## Candidate writer is controlled memory only; actual world/native F/controls.
const C=preload("res://quests/bulk_native/catalog.gd")
const K=preload("res://quests/bulk_native/contract.gd")
const W=preload("res://world/kx_world.gd")
const Disk=preload("res://app/persistence.gd")
const UI=preload("res://quests/bulk_native/panel.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const XP=preload("res://game/experience_progression.gd")
class App extends Node:
	var world_view
	var source=""
	var supplement=""
	var profile={}
	var SLOT="user://does-not-write.json"
	var screen="world"
	var training=false
	var block_save=false
	var journey
	var notice=""
	func _init():journey=self
	func can_enter(id):return world_view._available.has(id)
	func select_world_map(id):return world_view.switch_map(id)
	func tell(t):notice=t
class Journal extends Node:
	var world
	var skin=preload("res://app/quest_journal_skin.gd").new()
	var story_level_step=100
	var depot_writer:Callable
var a
var w
var j
var ui
var source=""
var errors=[]
var checks=0
var calls=0
var allow=false
var before1=""
var before2=""
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	checks+=1;print("BULK_CONTRACT_",("OK " if ok else "FAIL "),msg)
	if not ok:errors.append(msg)
	return ok
func done():
	if is_instance_valid(a):a.free()
	print("BULK_NATIVE_CONTRACT_GUARD ",JSON.stringify({"checks":checks,"errors":errors,"controlled_candidate_writer_calls":calls,"real_player_writes":0,"authored_surfaces":["newdesert","cemetery"]}))
	quit(0 if errors.is_empty() else 1)
func writer(_p:Dictionary)->Dictionary:calls+=1;return {"ok":allow}
func wait_read()->bool:
	var end=Time.get_ticks_msec()+90000
	while ui.busy!="" and Time.get_ticks_msec()<end:await process_frame
	return ui.busy=="" and ui.catalog!=null and ui.catalog.ready
func open_case(slot:String,map_:String,domain:String)->bool:
	if is_instance_valid(a):a.free()
	a=App.new();root.add_child(a);a.source=source;a.profile=Disk.unpack_slot(Disk.read_json(slot).value).profile
	w=W.new();w.size=Vector2(900,570);w.set_avatar_enabled(false);a.add_child(w);a.world_view=w
	if not w.setup(source,map_):return false
	var st=w.state();if not w._install_map(map_,Vector2i(st.cell[0],st.cell[1]),domain):return false
	j=Journal.new();w.add_child(j);j.world=w;j.depot_writer=writer
	ui=UI.new();j.add_child(ui);ui.setup(j,a)
	w.source_quest_requested.connect(func(d,n,c):ui.from_here(d,n,c))
	ui.open()
	return await wait_read()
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
	for i in 15000:
		if w.state().steps_left==0:break
		w._process(.085)
	return w.state().steps_left==0
func onsite()->bool:
	ui.refresh()
	if ui.go.disabled:return false
	ui.go.pressed.emit()
	if ui.routed=="" or not walk() or not w.request_source_quest():return false
	return ui.win.visible and not ui.act.disabled
func run():
	var x=OS.get_cmdline_user_args()
	if x.size()!=4 or not OS.get_environment("HOME").get_file().begins_with("kx-bulk-proof-"):quit(3);return
	# Cloud actual source (NOT fixture) always lacks new terrain. Strict
	# defaults cannot offer a new root. Existing owner IDs remain blocked.
	var actual=C.new()
	if not ck(actual.prepare(x[0]) and actual.summary.source_rows==2995 and actual.summary.types==64 and actual.summary.exact_literal==169 and actual.summary.reserved==18 and actual.summary.metadata_ready==26,"real source strict catalog: 169 exact/18 existing/26 conditionally ready"):done();return
	var blocked_ids=["3548","3549","3550","3553","3600","3603"]
	ck(blocked_ids.all(func(id):return actual.reserved.has(id) and not actual.rows[id].blocked.is_empty()),"actual original cave identifiers reserved; no duplicate task")
	ck(not K.ledger({"native_bulk_quest_v1":{"bad":1}}).size(),"bad independent receipt lock")
	source=x[1];before1=FileAccess.get_sha256(x[2]);before2=FileAccess.get_sha256(x[3])
	if not ck(await open_case(x[2],"newdesert","2080"),"genuine prior Lv60–80 character on AUTHORED newdesert; actual source table/read UI"):done();return
	var old=a.profile.duplicate(true)
	ck(ui.catalog.summary.metadata_ready==26 and not ui.catalog.policy.allow_auto16_manual,"strict UI initially disabled local substitutions")
	ui.enable_btn.pressed.emit()
	if not ck(await wait_read() and ui.catalog.summary.metadata_ready==122 and ui.catalog.policy.local_task_satchel and ui.catalog.policy.allow_closed_root_manual,"actual one-button config writes only isolated rules, opens 122 metadata rows (including explicit cemetery and Dragon Gate extensions)"):done();return
	# Check real cloud lack after explicit opt-in, no author source accidental attribution.
	var real=C.new();real.prepare(x[0]);var rc=K.new();rc.setup(real,100)
	ck(not rc.prepare_row("6547").ok and not rc.prepare_row("6597").ok,"actual cloud missing the two ORIGINAL maps; no true gameplay claim")
	if not ck(await verify("6547"),"actual authored checker ground positions and two exact original NPC points"):done();return
	var sc=w.state().cell
	ck(w._install_map("newdesert",Vector2i(sc[0],sc[1]),"11321"),"same physical fixture with WRONG logical domain control")
	ui.refresh();ck(ui.go.disabled and not ui.rules.route(a.profile,w,"6547"),"shared 11321 cannot be assigned 2080 authority from label")
	w._install_map("newdesert",Vector2i(sc[0],sc[1]),"2080")
	ui.show_();ui.refresh()
	if not ck(onsite() and calls==0,"real F from actual fixture walking to exact original root NPC; no automatic accept"):done();return
	ui.act.pressed.emit()
	ck(calls==1 and Compare.same_data(a.profile,old) and not a.profile.has(K.KEY),"controlled CAS refusal preserves real old account")
	allow=true;ui.act.pressed.emit()
	ck(calls==2 and K.ledger(a.profile).records["6547"].phase==1 and K.ledger(a.profile).records["6547"].bag.is_empty(),"actual default one click accepts free dialogue exactly once")
	ui.act.pressed.emit();ck(calls==2,"duplicate old witness cannot repeat")
	if not ck(onsite(),"actual walk second original NPC then F, not a fake arrival"):done();return
	ui.act.pressed.emit()
	var d=K.ledger(a.profile)
	ck(calls==3 and d.records["6547"].phase==2 and d.records["6547"].silver==65 and a.profile.gold==old.gold+65,"one fixed-number candidate reward; accepted hero via actual progression model; no yuan")
	ck(not K.ledger(JSON.parse_string(JSON.stringify(a.profile))).is_empty(),"cold integer/receipt checksum valid")
	ui.act.pressed.emit();ck(calls==3,"completed source ID never reissues")
	ck(FileAccess.get_sha256(x[2])==before1,"actual original first player slot byte-identical")
	if not ck(await open_case(x[3],"cemetery","2120"),"genuine high-level old character on independently AUTHOR cemetery"):done();return
	var orig=a.profile.duplicate(true);var inv=orig.inventory.duplicate(true)
	if not ck(await verify("6598") and ui.rules.status(a.profile,"6598").blocked.contains("6597"),"actual next source contract cannot bypass unpaid root"):done();return
	if not ck(await verify("6597") and onsite(),"valid original task object identity and actual two-author-map point checks; F at original root"):done();return
	ui.act.pressed.emit()
	var t=K.ledger(a.profile)
	if not ck(calls==4 and t.records["6597"].bag=={"2011330":1} and Compare.same_data(a.profile.inventory,inv),"independent one token from explicitly enabled local substitute only; actual normal inventory untouched"):done();return
	# Restoring strict must suspend the in-flight token, not remove or reset.
	var captured=a.profile.duplicate(true);ui.strict_btn.pressed.emit()
	if not ck(await wait_read() and Compare.same_data(a.profile,captured) and ui.rules.status(a.profile,"6597",false).blocked!="","restore strict holds existing accepted material and no new receipt"):done();return
	ui.enable_btn.pressed.emit();if not ck(await wait_read() and await verify("6597") and onsite(),"re-enable same source stamp and same received material; actual end F"):done();return
	ui.act.pressed.emit()
	var got=K.ledger(a.profile)
	ck(calls==5 and got.records["6597"].phase==2 and got.records["6597"].bag.is_empty() and got.records["6597"].silver==300 and Compare.same_data(a.profile.inventory,inv),"one candidate reward consumes that exact task-only token, ordinary inventory unchanged")
	if not ck(await verify("6598") and onsite(),"actual stored first receipt enables next exact original predecessor chain"):done();return
	ui.act.pressed.emit()
	ck(calls==6 and K.ledger(a.profile).records["6598"].phase==1 and K.ledger(a.profile).records["6598"].prior_proof==got.records["6597"].receipt,"real prior receipt linked, next task independent UID")
	ck(FileAccess.get_sha256(x[3])==before2 and not FileAccess.file_exists(a.SLOT),"both genuine old player files untouched; no durable reward claim in author QA")
	done()
