extends SceneTree
## Real prior earned archive read-only, actual original-backed panel; controlled memory writer, no player disk mutations.
const Yuan=preload("res://game/yuan_ying.gd")
const Dev=preload("res://game/yuanying_growth.gd")
const Page=preload("res://app/yuanying_page.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var checks=0
var failed=[]
var writes:Array=[]
var allow=true
var source=""
var seed=""
var original_sha=""
var opens=0
func ck(v:bool,s:String)->bool:
	checks+=1
	if not v:failed.append(s);printerr("FAIL ",s)
	return v
func writer(c:Dictionary)->Dictionary:
	writes.append(c.duplicate(true));return {"ok":allow}
func _initialize():call_deferred("run")
func select(pg,slot:String,id:String)->bool:
	pg.slots[slot].pressed.emit()
	if not pg.gear_choice.visible:return false
	for i in pg.gear_picker.item_count:
		if pg.gear_picker.get_item_metadata(i)==id:
			pg.gear_picker.select(i);pg.gear_picker.item_selected.emit(i)
			return pg.gear_offer.get("ok",false) and not pg.gear_choice.get_ok_button().disabled
	return false
func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
		elif a.begins_with("--profile="):seed=a.trim_prefix("--profile=")
	original_sha=FileAccess.get_sha256(seed)
	var file=JSON.parse_string(FileAccess.get_file_as_string(seed))
	if not ck(file is Dictionary and file.get("profile") is Dictionary and OS.get_environment("XDG_DATA_HOME").contains("/kx-yuan-simple-"),"isolated read-only archive input"):finish();return
	var p=file.profile.duplicate(true);var old=p.duplicate(true);var state=Yuan.status(p)
	if not ck(state.ok and state.exists and Dev.view(state.data).remaining>=3 and int(p.inventory.get("110010",0))>0,"real previous earned Yuan points and ordinary accessory"):finish();return
	var pg=Page.new();root.add_child(pg);pg.setup(p,source,writer);pg.ascension_requested.connect(func():opens+=1)
	ck(pg.native_skin and pg.find_child("OpenFormalAscension",true,false).icon!=null and pg.find_child("OpenDisasterPreparation",true,false)!=null,"native skin and distinct primary/diagnostic entry")
	pg.find_child("OpenFormalAscension",true,false).pressed.emit()
	ck(opens==1 and pg.get_node_or_null("DisasterReadinessReport")==null and writes.is_empty() and p==old,"direct qualification route, no duplicate report scan and no write")
	pg.find_child("OpenDisasterPreparation",true,false).pressed.emit()
	var d=pg.get_node_or_null("DisasterReadinessReport")
	if not ck(d!=null and d.visible and d.result.is_empty() and p==old,"optional real readiness details remain unloaded until requested"):pg.free();finish();return
	d.get_ok_button().pressed.emit()
	pg.fills[1].pressed.emit()
	ck(Dev.sum(pg.points)==Dev.view(state.data).remaining and pg.point_offer.ok and p==old and writes.is_empty() and pg.remain.text.contains("0 点"),"one full draft not saved")
	pg.clear_draft.pressed.emit()
	ck(Dev.sum(pg.points)==0 and pg.pay_points.disabled and writes.is_empty() and p==old,"draft cancelled without point use")
	for i in [0,2,1]:pg.increments[i].pressed.emit()
	var q=pg.point_offer.duplicate(true)
	if not ck(Dev.sum(pg.points)==3 and q.ok and pg.pay_points.text.contains("3点") and not pg.confirm.visible,"immediate exact three-point preview before confirm"):pg.free();finish();return
	p.gold+=1;pg.pay_points.pressed.emit()
	ck(p.gold==old.gold+1 and p[Yuan.KEY]==old[Yuan.KEY] and writes.is_empty() and pg.detail.text.contains("未写档"),"stale draft refusal")
	var altered=p.duplicate(true);allow=false;pg.pay_points.pressed.emit();allow=true
	ck(p==altered and writes.size()==1 and not pg.confirm.visible,"one writer refusal, old points and other fields preserved")
	pg.pay_points.pressed.emit()
	var new_=Yuan.status(p).data
	ck(writes.size()==2 and new_[Dev.KEY].points.hp==int(state.data[Dev.KEY].points.hp)+1 and new_[Dev.KEY].points.mp==int(state.data[Dev.KEY].points.mp)+1 and new_[Dev.KEY].points.atk==int(state.data[Dev.KEY].points.atk)+1 and pg.pay_points.disabled and not pg.confirm.visible,"one explicit real draft button commits exact three independent points")
	if not ck(select(pg,"charm","110010") and pg.gear_choice.ok_button_text=="确认转移" and not pg.confirm.visible,"ordinary accessory selection already shows actual transfer quote"):pg.free();finish();return
	var pre=p.duplicate(true);var total=writes.size()
	pg.gear_choice.get_cancel_button().pressed.emit()
	ck(p==pre and writes.size()==total,"ordinary selection cancellation no item movement")
	select(pg,"charm","110010");allow=false;pg.gear_choice.get_ok_button().pressed.emit();allow=true
	ck(p==pre and writes.size()==total+1,"actual single transfer control writer failure preserves bag")
	select(pg,"charm","110010");var offer=pg.gear_offer.duplicate(true);pg.gear_choice.get_ok_button().pressed.emit()
	ck(writes.size()==total+2 and int(p.inventory["110010"])==int(pre.inventory["110010"])-1 and Yuan.status(p).data[Dev.KEY].slots.charm=="110010" and not pg.confirm.visible,"one ordinary physical transfer, no second popup")
	ck(not Yuan.development_commit(p,source,offer,writer).ok and writes.size()==total+2,"same stale original quote cannot replay")
	if not ck(select(pg,"charm",""),"actual independent slot return"):pg.free();finish();return
	pg.gear_choice.get_ok_button().pressed.emit()
	var differing=[]
	for k in pre:
		if not Compare.same_data(pre[k],p.get(k)):differing.append(k)
	if not differing.is_empty():printerr("RETURN_DIFF ",differing)
	ck(Compare.same_data(p,pre) and int(p.inventory["110010"])==int(pre.inventory["110010"]) and Yuan.status(p).data[Dev.KEY].slots=={} and writes.size()==total+3 and not pg.confirm.visible,"exact item returned, all unrelated ledgers/attributes same")
	pg.free();finish()
func finish():
	ck(original_sha!="" and FileAccess.get_sha256(seed)==original_sha,"original true archive bytes unchanged")
	print("YUAN_SIMPLE_UI_GUARD ",JSON.stringify({"checks":checks,"failed":failed,"writer_requests":writes.size(),"source_sha":original_sha,"controlled":true}))
	quit(0 if failed.is_empty() else 1)
