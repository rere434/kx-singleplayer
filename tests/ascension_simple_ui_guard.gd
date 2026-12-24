extends SceneTree
## Genuinely earned archives are read-only inputs. Actual UI source models,
## current action signals and controlled candidate writes; no battles repeated.
const Formal=preload("res://app/disaster_ascension_page.gd")
const EarthPage=preload("res://app/advanced_immortal_page.gd")
const HeavenPage=preload("res://app/heaven_ascension_page.gd")
const LaterPage=preload("res://app/heaven_later_page.gd")
const GoldPage=preload("res://app/golden_ascension_page.gd")
const Earth=preload("res://game/local_immortal_progression.gd")
const Heaven=preload("res://game/heaven_ascension.gd")
const Later=preload("res://game/heaven_later_ascension.gd")
const Gold=preload("res://game/golden_ascension.gd")
const Rise=preload("res://game/local_ascension.gd")
const Rec=preload("res://game/heaven_ascension_record.gd")
const LaterRec=preload("res://game/heaven_progress_record.gd")
const GoldRec=preload("res://game/golden_progress_record.gd")
const EPoints=preload("res://game/immortal_points.gd")
const HPoints=preload("res://game/heaven_points.gd")
const GPoints=preload("res://game/golden_points.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Authority=preload("res://game/ascension_authority.gd")
var base=""
var args={}
var hashes={}
var checks=0
var failed=[]
var writes=[]
var allow=true
var start_signals=[]
func ck(v:bool,s:String)->bool:
	checks+=1
	if not v:failed.append(s);printerr("FAIL ",s)
	return v
func writer(p:Dictionary)->Dictionary:
	writes.append(p.duplicate(true));return {"ok":allow}
func _initialize():call_deferred("run")
func archive(key:String)->Dictionary:
	var f=str(args.get(key,""))
	if f.is_empty() or not FileAccess.file_exists(f):return {}
	hashes[f]=FileAccess.get_sha256(f)
	var d=JSON.parse_string(FileAccess.get_file_as_string(f))
	return d.profile.duplicate(true) if d is Dictionary and d.get("profile") is Dictionary else {}
func put(path:String,policy:Dictionary)->void:
	var cfg=policy.duplicate(true);cfg.erase("schema")
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(cfg));f.close()
func clear(path:String)->void:
	if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
func press(pg,name_:String)->bool:
	var b=pg.find_child(name_,true,false)
	if not b is Button or not b.visible or b.disabled:return false
	b.pressed.emit();return true
func text_press(pg,text_:String)->bool:
	for b in pg.find_children("*","Button",true,false):
		if b.text==text_ and b.is_visible_in_tree() and not b.disabled:b.pressed.emit();return true
	return false
func actual_formal():
	var p=archive("formal");var old=p.duplicate(true)
	if not ck(not p.is_empty() and not p.has(Rise.KEY),"genuine mortal original archived readiness"):return
	put(Rise.ASCEND_OVERRIDE,{"allow_substitute":true,"retry_on_defeat":false})
	var pg=Formal.new();root.add_child(pg);pg.setup(base,p);pg.start_requested.connect(func(mode):start_signals.append(mode))
	var report=pg.find_child("LocalAscensionSourceReport",true,false)
	ck(not report.visible and press(pg,"ToggleFormalAscensionDetails") and report.visible and report.text.contains("9 / 9") and press(pg,"ToggleFormalAscensionDetails") and not report.visible,"real original source report separate from action, no second prepare")
	var before=start_signals.size()
	if not ck(press(pg,"FormalReplacementAscension") and pg.confirmation.visible and pg.confirmation.dialog_text.contains("锁定") and start_signals.size()==before,"explicit first dangerous action uses actual policy warning"):pg.free();return
	pg.confirmation.get_cancel_button().pressed.emit()
	ck(pg.choice=="" and start_signals.size()==before and p==old,"cancel never starts")
	press(pg,"FormalReplacementAscension");p.gold+=1;pg.confirmation.get_ok_button().pressed.emit()
	ck(pg.choice=="" and start_signals.size()==before and pg.status.text.contains("未开战"),"changed visible state refuses stale dangerous start")
	pg.free()
	p=old.duplicate(true);pg=Formal.new();root.add_child(pg);pg.setup(base,p);pg.start_requested.connect(func(mode):start_signals.append(mode))
	if ck(press(pg,"FormalReplacementAscension") and pg.confirmation.visible,"same true source ready action"):pg.confirmation.get_ok_button().pressed.emit()
	ck(start_signals.size()==before+1 and start_signals.back()=="practice" and p==old and pg.choice=="","one explicit confirmation requests only exact actual mode; no battle in this harness")
	pg.free();clear(Rise.ASCEND_OVERRIDE)
func earth_ready():
	var p=archive("earth-ready");var old=p.duplicate(true)
	if not ck(p.get(Earth.KEY,{}).get("phase")=="ready","genuine already consumed Earth token"):return
	put(Earth.OVER,p[Earth.KEY].policy)
	var m=Earth.new()
	if not ck(m.prepare(base).ok and m.state(p,m.eligibility(p)).data.phase=="ready","real Earth source and stored state"):return
	var pg=EarthPage.new();root.add_child(pg);pg.setup(m,p,writer);pg.fight_requested.connect(func(kind):start_signals.append(kind))
	var n=start_signals.size();var w=writes.size()
	if ck(press(pg,"AdvancedImmortalPhaseAction") and pg.confirm.visible and pg.status.text.contains("已消费") and start_signals.size()==n,"actual Earth dangerous trial initially requires one confirm"):pg.confirm.get_cancel_button().pressed.emit()
	ck(pg.pending.is_empty() and start_signals.size()==n and writes.size()==w and p==old,"cancel no trial or token use")
	press(pg,"AdvancedImmortalPhaseAction");pg.confirm.get_ok_button().pressed.emit()
	ck(start_signals.size()==n+1 and start_signals.back()=="trial" and writes.size()==w and p==old,"one actual request of true ready trial, no duplicate signal/consumption")
	pg.free();clear(Earth.OVER)
func points_case(which:String,model,view,pc)->void:
	var p=archive(which);var old=p.duplicate(true);var st=pc.status(p,base)
	if not ck(st.get("ok",false) and st.remaining>1,which+" genuine unused original point allowance"):return
	if not ck(model.prepare(base).ok,which+" real source preparation"):return
	var pg=view.new();root.add_child(pg);pg.setup(model,p,writer)
	var draft=pg.find_child("AscensionPointDraft",true,false)
	if not ck(draft!=null and draft.confirm.visible and draft.confirm.disabled and draft.availability==st.remaining and pg.controls.size()==5,which+" actual shared capped draft"):pg.free();return
	var w=writes.size();draft.fill_buttons.hp.pressed.emit()
	ck(draft.total()==st.remaining and draft.controls.atk.max_value==0 and draft.summary.text.contains("0 次") and writes.size()==w and p==old,which+" all-add exact share and no write")
	draft.clear.pressed.emit()
	ck(draft.total()==0 and draft.confirm.disabled and p==old,which+" clear editable draft")
	draft.controls.atk.value=1;draft.controls.hp.value=1
	var q=pc.preview(p,base,draft.draft())
	if not ck(q.ok and draft.total()==2 and not draft.confirm.disabled and not pg.confirm.visible,which+" exact independent actual candidate shown before submission"):pg.free();return
	allow=false;draft.confirm.pressed.emit();allow=true
	ck(writes.size()==w+1 and p==old and not pg.confirm.visible,which+" single button writer refusal, no hidden popup")
	draft.confirm.pressed.emit()
	ck(writes.size()==w+2 and Compare.same_data(p,q.profile) and not pg.confirm.visible and pc.status(p,base).remaining==st.remaining-2,which+" one actual explicit point approval, same model candidate")
	draft.confirm.pressed.emit()
	ck(writes.size()==w+2,which+" stale prior draft cannot replay")
	pg.free()
func heaven_token():
	var p=archive("heaven-token");var old=p.duplicate(true);var rec=p.get(Rec.KEY,{})
	if not ck(rec.get("phase")=="token","actual paid Heaven original unique token"):return
	put(Rec.OVER,rec.policy);var m=Heaven.new()
	if not ck(m.prepare(base).ok,"real Heaven source"):return
	var pg=HeavenPage.new();root.add_child(pg);pg.setup(m,p,writer)
	var w=writes.size()
	if not ck(press(pg,"HeavenUse") and pg.confirm.visible and pg.status.text.contains("尚未晋升"),"actual next consumption clear and one review"):pg.free();return
	pg.confirm.get_cancel_button().pressed.emit();ck(pg.pending.is_empty() and p==old and writes.size()==w,"cancel preserves paid original token")
	press(pg,"HeavenUse");pg.confirm.get_ok_button().pressed.emit()
	ck(writes.size()==w+1 and p[Rec.KEY].phase=="ready" and p[Rec.KEY].consumed and int(p.inventory.get(Rec.TOKEN,0))==int(old.inventory.get(Rec.TOKEN,0))-1 and Authority.effective_status(p,base).rank==19,"one actual old paid token consumption candidate; no later rank/battle")
	pg.free();clear(Rec.OVER)
func later_ready():
	var p=archive("later-ready");var old=p.duplicate(true);var rec=p.get(LaterRec.CURRENT,{})
	if not ck(rec.get("phase")=="ready","actual prior Later token consumed"):return
	put(LaterRec.OVER,rec.policy);var m=Later.new()
	if not ck(m.prepare(base).ok,"actual Later source"):return
	var pg=LaterPage.new();root.add_child(pg);pg.setup(m,p,writer);pg.start_requested.connect(func():start_signals.append("later"))
	var n=start_signals.size();var w=writes.size()
	if ck(press(pg,"HeavenLaterStart") and pg.confirm.visible and pg.status.text.contains("已消费") and start_signals.size()==n,"actual Later begin next action clear with original failure policy"):pg.confirm.get_cancel_button().pressed.emit()
	ck(pg.pending.is_empty() and writes.size()==w and p==old and start_signals.size()==n,"cancel keeps exact ready token")
	press(pg,"HeavenLaterStart");pg.confirm.get_ok_button().pressed.emit()
	ck(start_signals.size()==n+1 and start_signals.back()=="later" and p==old and writes.size()==w,"one approved actual next-stage request, no consumption/extra battle here")
	pg.free();clear(LaterRec.OVER)
func gold_pending():
	var p=archive("gold-pending");var old=p.duplicate(true);var rec=p.get(GoldRec.CURRENT,{})
	if not ck(rec.get("phase")=="pending" and rec.waves.size()==9,"actual Gold prior nine unique victories already saved"):return
	put(GoldRec.OVER,rec.policy);var m=Gold.new()
	if not ck(m.prepare(base).ok,"actual Gold original source"):return
	var pg=GoldPage.new();root.add_child(pg);pg.setup(m,p,writer)
	var w=writes.size();var q=m.ascend(p)
	if not ck(q.ok and text_press(pg,"确认本轮金仙晋升") and pg.confirm.visible and pg.status.text.contains("九场"),"true saved rank pending only now offers final confirmation"):pg.free();return
	pg.confirm.get_cancel_button().pressed.emit();ck(pg.pending.is_empty() and p==old and writes.size()==w,"cancel never takes final rank")
	allow=false;text_press(pg,"确认本轮金仙晋升");pg.confirm.get_ok_button().pressed.emit();allow=true
	ck(p==old and writes.size()==w+1,"real pending candidate rejected by controlled writer; no rank change")
	text_press(pg,"确认本轮金仙晋升");pg.confirm.get_ok_button().pressed.emit()
	ck(writes.size()==w+2 and Compare.same_data(p,q.profile) and Authority.effective_status(p,base).rank==int(rec.target),"one actual final confirmation candidate from true old wins, not a battle rerun")
	pg.free();clear(GoldRec.OVER)
func run():
	for a in OS.get_cmdline_user_args():
		var q=a.trim_prefix("--").split("=",true,1)
		if q.size()==2:args[q[0]]=q[1]
	base=str(args.get("asset-root",""))
	if not ck(OS.get_environment("XDG_DATA_HOME").contains("/kx-ascension-simple-") and not base.is_empty(),"isolated source-only UI test"):finish();return
	actual_formal()
	earth_ready()
	points_case("earth-points",Earth.new(),EarthPage,EPoints)
	heaven_token()
	points_case("heaven-points",Heaven.new(),HeavenPage,HPoints)
	later_ready()
	gold_pending()
	points_case("gold-points",Gold.new(),GoldPage,GPoints)
	finish()
func finish():
	for f in hashes:ck(FileAccess.get_sha256(f)==hashes[f],"genuine prior archive SHA unchanged "+f.get_file())
	print("ASCENSION_SIMPLE_UI_GUARD ",JSON.stringify({"checks":checks,"failed":failed,"controlled":true,"writes":writes.size(),"start_requests":start_signals,"genuine_archives":hashes.size()}))
	quit(0 if failed.is_empty() else 1)
