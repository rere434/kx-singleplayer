extends SceneTree
## Real source and actual six school UI; controlled in-memory test profiles, not actual earned money.
const Book=preload("res://rules/rule_book.gd")
const Role=preload("res://game/role_creation.gd")
const Growth=preload("res://game/progression.gd")
const Base=preload("res://app/school_training_page.gd")
const Martial=preload("res://app/martial_training_page.gd")
const Policy=preload("res://app/interaction_policy.gd")
var checks=0
var failures=[]
var source=""
var writes:Array=[]
var allow=true
func ck(v:bool,msg:String)->bool:
	checks+=1
	if not v:failures.append(msg);printerr("FAIL ",msg)
	return v
func writer(p:Dictionary)->Dictionary:
	writes.append(p.duplicate(true));return {"ok":allow}
func _initialize():call_deferred("run")
func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	if not ck(OS.get_environment("XDG_DATA_HOME").contains("/kx-school-simple-") and not FileAccess.file_exists(Policy.LOCAL_FILE),"isolated authored fixture, no user settings"):finish();return
	var b=Book.new();var growth=Growth.new().setup(b);var role=Role.new();b.setup()
	if not ck(role.load_local(source).ok,"original role identities"):finish();return
	for sid in range(1,7):
		var p=role.candidate(growth,sid,1,"测试界面").profile
		p.gold=500;p.level=125
		var pg=Base.new() if sid==2 else Martial.new()
		root.add_child(pg);pg.persist_profile=writer
		var init=pg.setup(p,source)
		if not ck(init.ok,"real source UI school "+str(sid)):pg.free();continue
		var candidates=pg.model.visible_ids().filter(func(x):return pg.model.check(p,x).ok)
		if not ck(not candidates.is_empty(),"actual legal first course "+str(sid)):pg.free();continue
		var id=candidates[0];var old=p.duplicate(true);var total=writes.size()
		pg.tabs[id].pressed.emit()
		var q=pg.shown_quote.duplicate(true)
		var payload=pg.tabs[id].detail_snapshot()
		ck(q.ok and q.grade==1 and q.fee>=0 and q.risk.valid and not q.risk.confirm and pg.btn.text.contains(str(q.fee)+"银") and writes.size()==total and old==p and pg.token==0,"visible exact first fee and read-only selection "+str(sid))
		var tip=pg.tabs[id]._make_custom_tooltip(pg.tabs[id].tooltip_text)
		ck(not payload.is_empty() and tip is Control and old==p and writes.size()==total and pg.token==0,"cached hover has no writes or quote "+str(sid));tip.free()
		pg.btn.pressed.emit()
		ck(int(p.gold)==int(old.gold)-int(q.fee) and pg.model.read(p).known.get(id,0)==1 and not pg.confirmation.visible and writes.size()==total+1 and pg.token==0,"one actual control, exact one candidate "+str(sid))
		pg.commit()
		ck(writes.size()==total+1,"no repeated consumed quote "+str(sid))
		# New explicit higher tier if original model admits it, otherwise another eligible actual course.
		var nextid=id
		if not pg.shown_quote.ok:
			var nxt=pg.model.visible_ids().filter(func(x):return pg.model.check(p,x).ok)
			if nxt.is_empty():pg.free();continue
			nextid=nxt[0]
			pg.tabs[nextid].pressed.emit()
		old=p.duplicate(true);total=writes.size()
		p.gold+=1
		pg.btn.pressed.emit()
		ck(writes.size()==total and p.gold==old.gold+1 and pg.status.text.contains("未扣费"),"stale visible offer refuses unrelated change "+str(sid))
		old=p.duplicate(true);allow=false;pg.btn.pressed.emit();allow=true
		ck(writes.size()==total+1 and p==old and pg.token==0,"failed writer exact rollback "+str(sid))
		# Request high-price confirmation via the real user setting, preserving actual cost and source.
		var f=FileAccess.open(Policy.LOCAL_FILE,FileAccess.WRITE);f.store_string('{"thresholds":{"silver":0}}');f.close()
		pg.tabs[nextid].pressed.emit()
		q=pg.shown_quote.duplicate(true);total=writes.size()
		ck(q.ok and q.risk.confirm,"explicit risk policy "+str(sid))
		pg.btn.pressed.emit()
		ck(pg.confirmation.visible and pg.token>0 and old==p and writes.size()==total,"actual one modal and no early debit "+str(sid))
		pg.confirmation.get_cancel_button().pressed.emit()
		ck(pg.token==0 and p==old and writes.size()==total,"explicit risk cancel, no write "+str(sid))
		pg.btn.pressed.emit();var token_before=pg.token
		pg.confirmation.get_ok_button().pressed.emit()
		ck(token_before>0 and pg.token==0 and int(p.gold)==int(old.gold)-int(q.fee) and pg.model.read(p).known.get(nextid,0)==q.grade and writes.size()==total+1,"risk confirmation actual exact price/grade "+str(sid))
		DirAccess.remove_absolute(Policy.LOCAL_FILE);pg.free()
	finish()
func finish():
	print("SCHOOL_SIMPLE_UI_GUARD ",JSON.stringify({"checks":checks,"failed":failures,"controlled_writer_requests":writes.size(),"authored_profiles":true}))
	quit(0 if failures.is_empty() else 1)
