extends "res://tests/journey_ui.gd"
## Only a copy of a genuine earned prior Penglai role, not a fabricated level, funds or learned grade.
const SchoolUI=preload("res://tests/school_ui_actions.gd")
const GP=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Trial=preload("res://quests/bamboo_trial/trial.gd")
const Key=preload("res://game/school_training.gd").KEY
const ID="200640"
const RISK="200115"
var evidence={}
func finish()->void:
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_SIMPLE_ACTUAL_HOST ",JSON.stringify({"checks":passed,"failed":failures,"evidence":evidence,"home":OS.get_environment("HOME")}))
	quit(0 if failures.is_empty() else 1)
func choose(pg,id:String)->bool:
	var b=pg.tabs.get(id)
	if b==null or not b.is_visible_in_tree() or b.disabled:return false
	b.pressed.emit()
	return pg.pick==id
func run()->void:
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-school-simple-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated genuine prior save"):finish();return
	var old=disk().profile
	if not ck(int(old.created_role.school_id)==2 and int(old.wins)>0 and int(old.level)>=130 and not old[Key].known.has(ID) and not old[Key].known.has(RISK),"genuine old adventure, independent unlearned source courses"):finish();return
	evidence.initial={"gold":old.gold,"level":old.level,"wins":old.wins,"slot_sha":FileAccess.get_sha256(SLOT),"contribution":Credit.balance(Credit.ledger(old))}
	if not ck(await start_host() and click("本门修习"),"actual formal world shortcut and original source tree"):finish();return
	var pg=SchoolUI.page(ui)
	if not ck(pg!=null and choose(pg,ID) and SchoolUI.can_buy(ui) and pg.shown_quote.grade==1 and not pg.shown_quote.risk.confirm,"actual first-stage original quote without redundant popup"):finish();return
	var raw=FileAccess.get_file_as_bytes(SLOT);var q=pg.shown_quote.duplicate(true)
	if not ck(SchoolUI.inspect(ui) and FileAccess.get_file_as_bytes(SLOT)==raw,"current actual quote inspection no storage or payment"):finish();return
	pg.btn.pressed.emit()
	var p1=disk().profile
	if not ck(int(p1.gold)==int(old.gold)-int(q.fee) and int(p1[Key].known[ID])==1 and not SchoolUI.risk_open(ui) and pg.token==0,"I single actual prominent button/real funds"):finish();return
	evidence.first={"fee":q.fee,"gold":p1.gold,"sha":FileAccess.get_sha256(SLOT)}
	var q2=pg.shown_quote.duplicate(true);raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(q2.ok and q2.grade==2 and not q2.risk.confirm,"next true rank and price visible automatically"):finish();return
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(DirAccess.make_dir_absolute(lock)==OK,"isolated real save writer contention"):finish();return
	pg.btn.pressed.emit();DirAccess.remove_absolute(lock)
	if not ck(FileAccess.get_file_as_bytes(SLOT)==raw and Trial.same_data(ui.profile,p1) and pg.token==0,"actual failed write no changed rank, debit, or stale token"):finish();return
	pg.btn.pressed.emit()
	var p2=disk().profile
	if not ck(int(p2.gold)==int(p1.gold)-int(q2.fee) and int(p2[Key].known[ID])==2 and not SchoolUI.risk_open(ui) and pg.token==0,"II single actual button/real second payment"):finish();return
	evidence.second={"fee":q2.fee,"gold":p2.gold,"sha":FileAccess.get_sha256(SLOT)}
	# Contribution is a real scarce balance, not a UI-only test override.
	if not ck(choose(pg,RISK) and pg.shown_quote.ok and pg.shown_quote.contribution==180 and pg.shown_quote.risk.confirm,"real first immortal course, exact original contribution and risk required"):finish();return
	raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(SchoolUI.open_risk(ui) and FileAccess.get_file_as_bytes(SLOT)==raw and SchoolUI.cancel_risk(ui) and FileAccess.get_file_as_bytes(SLOT)==raw and Trial.same_data(ui.profile,p2),"one actual rare contribution confirmation, user cancellation preserves all balances"):finish();return
	evidence.risk={"fee":pg.shown_quote.fee,"contribution":pg.shown_quote.contribution,"contribution_balance":Credit.balance(Credit.ledger(p2)),"cancelled":true}
	var expected=p2.duplicate(true);var source_sha=FileAccess.get_sha256(SLOT)
	if not ck(click("返回探索") and await reload_host() and click("本门修习"),"independent real cold reload"):finish();return
	pg=SchoolUI.page(ui)
	if not ck(pg!=null and choose(pg,ID) and pg.shown_quote.current==2 and pg.shown_quote.grade==3 and Trial.same_data(disk().profile,expected) and FileAccess.get_sha256(SLOT)==source_sha,"cold persisted exact I/II; no free next stage or replay"):finish();return
	var unchanged=expected.duplicate(true);unchanged.erase("gold");unchanged.erase(Key)
	old.erase("gold");old.erase(Key)
	ck(Trial.same_data(unchanged,old),"no changed levels, experience, contributions, pets, equipment or other progression")
	evidence.final_sha=source_sha;finish()
