extends SceneTree
## Actual original source models and real UI buttons. Genuine prior owner archive
## read-only. Ball candidates use its existing money; dose stocks are expressly
## authored memory fixtures because no unused archive inventory was available.
const BallPage=preload("res://app/body_expball_window.gd")
const Ball=preload("res://game/body_expball.gd")
const XPPage=preload("res://app/experience_draughts_window.gd")
const XP=preload("res://game/experience_draughts.gd")
const PermPage=preload("res://app/permanent_draughts_window.gd")
const Perm=preload("res://game/permanent_draughts.gd")
const Hero=preload("res://game/hero_growth.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Pg=preload("res://app/school_training_page.gd")
const Martial=preload("res://app/martial_training_page.gd")
const Policy=preload("res://app/interaction_policy.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var checks=0
var failed=[]
var writes=[]
var allow=true
var base=""
var paths={}
var old_sha={}
func ck(v:bool,s:String)->bool:
	checks+=1
	if not v:failed.append(s);printerr("FAIL ",s)
	return v
func writer(c:Dictionary)->Dictionary:
	writes.append(c.duplicate(true));return {"ok":allow}
func _initialize():call_deferred("run")
func archive(key:String)->Dictionary:
	var f=str(paths.get(key,""));var d=JSON.parse_string(FileAccess.get_file_as_string(f))
	if not d is Dictionary or not d.get("profile") is Dictionary:return {}
	old_sha[f]=FileAccess.get_sha256(f);return d.profile.duplicate(true)
func pick(o:OptionButton,id:String)->bool:
	for i in o.item_count:
		if str(o.get_item_metadata(i))==id:
			o.select(i);o.item_selected.emit(i);return true
	return false
func body():
	var p=archive("profile")
	if not ck(not p.is_empty() and Yuan.status(p).get("exists",false) and p.gold>100 and int(p.inventory.get(Ball.ITEM,0))==0,"genuine old owner, held no ball; memory-only actual buy candidates"):return
	var w=BallPage.new();root.add_child(w);w.open(p,base,{"level_xp":100},writer)
	var initial=p.duplicate(true);var total=writes.size()
	if not ck(w.model.current() and w.model.price()==18 and w.shown_plans.buy.q.ok and w.buy.text.contains("18银") and w.use.disabled and not w.approve.visible,"actual source normal price stock/target before any click"):w.free();return
	w.yuan_tab.pressed.emit();w.hero_tab.pressed.emit()
	ck(p==initial and writes.size()==total and w.pending.is_empty(),"target selection only reads")
	var expected=w.model.check(p,"person","buy").after
	w.buy.pressed.emit()
	ck(Compare.same_data(p,expected) and p.gold==initial.gold-18 and int(p.inventory[Ball.ITEM])==1 and writes.size()==total+1 and not w.approve.visible,"one ordinary current price action exact candidate")
	total=writes.size();var before=p.duplicate(true)
	allow=false;w.use.pressed.emit();allow=true
	ck(Compare.same_data(p,before) and writes.size()==total+1 and w.warning.text.contains("保存失败"),"actual ordinary use writer refusal no stock/body/day mutation")
	var q=w.model.check(p,"person","use");w.use.pressed.emit()
	if not ck(q.ok and Compare.same_data(p,q.after) and int(p[Ball.KEY].human)==1 and int(p[Ball.KEY].yuan)==0 and not p.inventory.has(Ball.ITEM) and not w.approve.visible,"one ordinary ball actual human+1 count, no Yuan or pet transfer"):w.free();return
	w.yuan_tab.pressed.emit();before=p.duplicate(true);total=writes.size()
	# Stale displayed ordinary purchase cannot take funds.
	p.gold+=1;w.buy.pressed.emit()
	ck(writes.size()==total and p.gold==before.gold+1 and w.warning.text.contains("未操作"),"stale displayed price refuses")
	p.gold=before.gold;w.refresh()
	w.buy.pressed.emit();q=w.model.check(p,"yuan","use");w.use.pressed.emit()
	ck(q.ok and Compare.same_data(p,q.after) and int(p[Ball.KEY].yuan)==1 and int(p[Ball.KEY].human)==1 and p.level==before.level and p.pets==before.pets and writes.size()==total+2,"actual independent Yuan ball one action and independent daily ledger")
	# Higher configured confirmation threshold, no fictional price or bulk buy.
	var f=FileAccess.open(Policy.LOCAL_FILE,FileAccess.WRITE);f.store_string('{"thresholds":{"silver":0}}');f.close();w.refresh()
	before=p.duplicate(true);total=writes.size()
	w.buy.pressed.emit()
	ck(w.approve.visible and not w.pending.is_empty() and p==before and writes.size()==total,"actual ordinary user price threshold triggers one risk review before buying")
	w.cancel.pressed.emit()
	ck(w.pending.is_empty() and not w.approve.visible and p==before and writes.size()==total,"risk cancel preserves stock")
	DirAccess.remove_absolute(Policy.LOCAL_FILE);w.close();await process_frame
func experience():
	var p=archive("profile");p.inventory["1100077"]=2;p.inventory["1100078"]=1;p.inventory["1100080"]=1
	var model=XP.new();model.clock=func():return 1798080000
	if not ck(model.load_source(base) and model.items.size()==4,"actual original all four XP dose source rows; explicitly synthesized memory stocks"):return
	var w=XPPage.new();root.add_child(w);w.open(p,model,writer,"1100077")
	pick(w.target_picker,"hero");pick(w.item_picker,"1100077")
	var old=p.duplicate(true);var total=writes.size()
	if not ck(w.shown_quote.ok and int(w.shown_quote.pct)==5 and not w.shown_risk.confirm and not w.approve.visible and w.info.text.contains("+5%"),"ordinary displayed exact source rate and actual body"):w.free();return
	w.request.pressed.emit()
	var who=model.target(p,"hero");var active=model.active_record(p,"hero",model.now())
	ck(active.item=="1100077" and active.pct==5 and p.inventory["1100077"]==1 and p.level==old.level and p.xp==old.xp and p.gold==old.gold and p[Yuan.KEY]==old[Yuan.KEY] and writes.size()==total+1 and w.token==0 and not w.approve.visible,"one ordinary dose applies real timed effect only, no direct XP")
	ck(w.request.disabled and not w.shown_quote.ok,"equal same body dose locked")
	pick(w.item_picker,"1100078")
	ck(w.shown_quote.ok and not w.shown_risk.confirm and w.info.text.contains("替换当前 +5%") and w.info.text.contains("+10%"),"stronger ordinary replacement displays old and new actual effects")
	old=p.duplicate(true);total=writes.size();allow=false;w.request.pressed.emit();allow=true
	ck(p==old and writes.size()==total+1 and w.status.text.contains("保存失败"),"same ordinary button failure preserves prior timed effect and stock")
	w.request.pressed.emit();active=model.active_record(p,"hero",model.now())
	ck(active.item=="1100078" and active.pct==10 and not p.inventory.has("1100078") and not w.approve.visible,"one explicit ordinary new potion replaces old, no stacking")
	pick(w.item_picker,"1100080");old=p.duplicate(true);total=writes.size()
	if not ck(w.shown_quote.ok and w.shown_risk.confirm and w.info.text.contains("高阶连锁丹方"),"high chained source recipe gets explicit cautious policy"):w.free();return
	w.request.pressed.emit()
	ck(w.approve.visible and w.token>0 and p==old and writes.size()==total,"higher actual dose waits for one real review")
	w.cancel_btn.pressed.emit()
	ck(w.token==0 and p==old and writes.size()==total,"higher cancel preserves")
	w.request.pressed.emit();w.approve.pressed.emit();active=model.active_record(p,"hero",model.now())
	ck(w.token==0 and active.item=="1100080" and int(active.pct)==20 and writes.size()==total+1 and not p.inventory.has("1100080"),"exact high dose after one explicit confirmation")
	w.close();await process_frame
func permanent():
	var p=archive("profile");p.inventory["1100102"]=2
	var h=Hero.new();var m=Perm.new()
	if not ck(h.prepare(base,13).ok and m.load_source(base,h) and m.items.size()==9,"actual nine original lifetime source rows; authored memory dose stock"):return
	var w=PermPage.new();root.add_child(w);w.open(p,m,writer,"1100102")
	pick(w.target_picker,"yuan");pick(w.item_picker,"1100102")
	ck(w.request.disabled and not w.shown_quote.ok,"actual low-level human-only potion cannot grant Yuan point")
	pick(w.target_picker,"hero");var old=p.duplicate(true);var total=writes.size();var st=m.target(p,"hero")
	if not ck(w.shown_quote.ok and w.info.text.contains("永久") and w.info.text.contains("不能撤销"),"actual exact irreversible point and body visible"):w.free();return
	w.request.pressed.emit()
	ck(w.token>0 and w.approve.visible and p==old and writes.size()==total,"permanent one real irreversible review")
	w.cancel_btn.pressed.emit()
	ck(w.token==0 and p==old and writes.size()==total,"permanent cancel intact")
	w.request.pressed.emit();allow=false;w.approve.pressed.emit();allow=true
	ck(p==old and writes.size()==total+1 and w.status.text.contains("保存失败"),"permanent rejected writer no added free point")
	w.request.pressed.emit();w.approve.pressed.emit()
	ck(int(m.target(p,"hero").free)==int(st.free)+1 and int(p.inventory["1100102"])==1 and w.request.disabled and not w.approve.visible and writes.size()==total+2,"one explicitly confirmed one-time +1; duplicate unused stock blocked")
	w.close();await process_frame
func filter_case(key_:String,view)->void:
	var p=archive(key_);var old=p.duplicate(true);var w=view.new();root.add_child(w);w.persist_profile=writer
	if not ck(w.setup(p,base).ok and w.fallback.size()>1,"actual native source long fallback list "+key_):w.free();return
	var serial=w.model.serial;var selected=w.pick;var total=writes.size();var known=w.model.read(p).known
	var ids=w.fallback.keys();var id=str(ids[0])
	w.course_search.text=id;w.course_search.text_changed.emit(id)
	var correct=true
	for k in w.fallback:correct=correct and w.fallback[k].visible==(str(k).contains(id) or str(w.model.rows[k].name).contains(id))
	ck(correct and w.fallback[id].visible and w.pick==selected and w.filter_info.text.contains("不代表可学"),"actual auxiliary ID filter without selecting/eligibility scan "+key_)
	var nm=str(w.model.rows[id].name);w.course_search.text=nm;w.course_search.text_changed.emit(nm)
	ck(w.fallback[id].visible and w.pick==selected,"name filter read-only "+key_)
	w.course_search.text="";w.course_search.text_changed.emit("");w.course_filter.select(1);w.course_filter.item_selected.emit(1)
	correct=true
	for k in w.fallback:correct=correct and w.fallback[k].visible==known.has(k)
	ck(correct,"actual learned fallback filter "+key_)
	w.course_filter.select(2);w.course_filter.item_selected.emit(2);correct=true
	for k in w.fallback:correct=correct and w.fallback[k].visible==not known.has(k)
	ck(correct and w.model.serial==serial and w.model.pending.is_empty() and w.token==0 and p==old and writes.size()==total and w.pick==selected,"unlearned filter only actual read, no quote or write "+key_);w.free()
func run():
	for a in OS.get_cmdline_user_args():
		var q=a.trim_prefix("--").split("=",true,1)
		if q.size()==2:paths[q[0]]=q[1]
	base=str(paths.get("asset-root",""))
	if not ck(OS.get_environment("XDG_DATA_HOME").contains("/kx-consumable-simple-") and not FileAccess.file_exists(Policy.LOCAL_FILE) and not base.is_empty(),"isolated source-only UI candidates"):finish();return
	await body();await experience();await permanent()
	filter_case("profile",Pg);filter_case("martial-profile",Martial)
	finish()
func finish():
	for f in old_sha:ck(FileAccess.get_sha256(f)==old_sha[f],"actual prior archive SHA unchanged "+f.get_file())
	print("CONSUMABLE_SIMPLE_UI_GUARD ",JSON.stringify({"checks":checks,"failed":failed,"writer_requests":writes.size(),"controlled":true,"dose_stocks_authored":true,"old_archives":old_sha.size()}))
	quit(0 if failed.is_empty() else 1)
