extends SceneTree
## Controlled windows, genuine prior earned identities and actual private source.
## Mock writer only, no real payments, no battle or original archive mutation.
const Family=preload("res://game/family_incubator.gd")
const FamUI=preload("res://app/family_hatch_window.gd")
const A=preload("res://game/hatch_appraisal.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Altar=preload("res://app/fusion_altar.gd")
const Policy=preload("res://app/interaction_policy.gd")
var n=0;var bad=[];var writes=0;var allowed=false
class AltarProbeHost extends Node:
	var training=true;var source="";var book;var growth;var profile={};var screen="pets";var attempted=0
	func equipment_page():pass
	func enter_world():pass
	func tell(_s):pass
	func pet_page():pass
	func _commit_mode_candidate(_c,_s,_r):attempted+=1;return {"ok":false}
func _initialize():call_deferred("run")
func ck(ok:bool,s:String)->bool:
	n+=1
	if not ok:bad.append(s);printerr("PET_APPRAISAL_FAST_UI_FAIL ",s)
	return ok
func persist(_p:Dictionary)->Dictionary:
	writes+=1;return {"ok":allowed}
func wipe():
	if FileAccess.file_exists(Policy.LOCAL_FILE):DirAccess.remove_absolute(Policy.LOCAL_FILE)
func high():
	var f=FileAccess.open(Policy.LOCAL_FILE,FileAccess.WRITE);f.store_string('{"thresholds":{"silver":100}}');f.close()
func done():
	wipe();print("PET_APPRAISAL_FAST_UI_RULES ",n-bad.size(),"/",n," ",bad);quit(0 if bad.is_empty() else 1)
func button(n_:Node,t:String):
	if n_ is Button and n_.text==t:return n_
	for c in n_.get_children():
		var r=button(c,t);if r!=null:return r
	return null
func run():
	var src="";var seed="";var home=OS.get_environment("HOME")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--hatch-seed="):seed=arg.trim_prefix("--hatch-seed=")
	if not ck(home.get_file().begins_with("kx-appraisal-fast-rules-") and ProjectSettings.globalize_path("user://").begins_with(home+"/") and not FileAccess.file_exists(Policy.LOCAL_FILE) and FileAccess.file_exists(seed),"isolated temporary policy and genuine earned private hatch source"):quit(2);return
	var raw=FileAccess.get_file_as_bytes(seed);var original=JSON.parse_string(raw.get_string_from_utf8()).profile;var p=original.duplicate(true);var l=Birth.new();l.open(src)
	var w=FamUI.new();root.add_child(w);w.open(p,src,l,persist);w.fusion_values=JSON.parse_string(FileAccess.get_file_as_string("res://rules/defaults.json"));await process_frame
	w.show_family("海洋系");w.pick_cell(0)
	var mature=p[Family.KEY].slots["海洋系:0"];var uid=mature.pet.birth6.uid;var ref=p.pets.hatched_17.birth6.uid
	if not ck(mature.pet.name=="红刀" and p.pets.hatched_17.type_id==mature.pet.type_id and w.selected_mature_uid()==uid and not p.has(A.KEY) and p.gold==720,"true earlier red knife, real mature exact cell and own same species; unpaid"):w.free();done();return
	var binding=w.selected_binding.duplicate(true);w.selected_binding.uid="wrong"
	ck(w.selected_mature_uid()=="" and p==original and writes==0,"obsolete selected slot does not preselect a replacement")
	w.selected_binding=binding;w.open_mature_appraiser();await process_frame;var m=w.mature_appraiser
	if not ck(m!=null and m.selection.uid==uid and m.fee.text.contains("100银") and not m.commit.visible and m.result.text.begins_with("尚未鉴定") and p==original,"exact mature selection prefilled, visible actual local price, raw attributes not leaked or paid"):w.free();done();return
	p.gold=0;m.rebuild(uid)
	ck(m.fee.disabled and m.result.text.begins_with("尚未鉴定") and not m.result.text.contains("初始生命"),"no balance cannot leak unpaid birth")
	p.gold=original.gold;m.rebuild(uid)
	high();m.fee.pressed.emit()
	ck(m.offer.get("fee")==100 and m.commit.visible and writes==0 and p==original,"exact threshold forces once-confirm, without payment")
	m.cancel.pressed.emit();wipe();ck(not m.commit.visible and writes==0 and p==original,"cancel high/legacy preview is read-only")
	p.gold=719;m.fee.pressed.emit()
	ck(writes==0 and not p.has(A.KEY) and p.gold==719 and m.price.text.contains("变化"),"actual displayed quote changes even with enough funds, fresh explicit restart")
	p.gold=original.gold;m.rebuild(uid)
	allowed=false;m.fee.pressed.emit()
	ck(writes==1 and p==original and m.offer.is_empty() and not m.commit.visible and m.result.text.begins_with("尚未鉴定"),"ordinary direct rejected write; no stats disclosure or stale confirmation")
	allowed=true;m.fee.pressed.emit()
	var rec=m.service.record(p)
	if not ck(writes==2 and p.gold==620 and rec.receipts.size()==1 and rec.receipts.has(uid) and m.result.text.begins_with("已鉴定") and not m.commit.visible and p[Family.KEY]==original[Family.KEY] and p.pets==original.pets,"one explicitly priced exact same mature UID, no reroll or new payment source"):w.free();done();return
	var first=p.duplicate(true);m.commit.pressed.emit();m.fee.pressed.emit()
	ck(p==first and writes==2,"old confirmation and known mature no second fee")
	m.queue_free();await process_frame;await process_frame
	w.open_appraisal();await process_frame;var pair=w.appraisal_window
	if not ck(pair!=null and pair.chosen==ref and pair.cell_id==uid and pair.fee_btn.text.contains("100银") and pair.result.text=="" and p==first,"same actual selected mature and true same-species reference preselected; no cost before explicit action"):w.free();done();return
	pair.compare_btn.pressed.emit()
	ck(pair.result.text=="" and p==first,"unappraised reference cannot expose values")
	high();pair.fee_btn.pressed.emit()
	ck(pair.quote.get("fee")==100 and pair.ok_btn.visible and p==first and writes==2,"high threshold retains original pair confirmation")
	# The already-paid mature peer does not participate in this charge; even
	# so, changing its viewed-position identity must fail before paying.
	pair.compare_scope[uid][1]="wrong-cell"
	pair.ok_btn.pressed.emit();ck(p==first and writes==2 and pair.notice.text.contains("变化"),"stale already-appraised peer blocks paid pair action")
	wipe();pair.fee_btn.pressed.emit()
	var full=pair.service.record(p);var r=pair.service.compare(p,ref,uid,w.fusion_values)
	if not ck(writes==3 and p.gold==520 and full.receipts.size()==2 and full.receipts.has(ref) and r.ok and r.absorption.ok and pair.result.text.split("\n").size()==6 and pair.forecast.text.contains("75.0%") and pair.notice.text.contains("100") and not pair.ok_btn.visible,"one explicit low-fee appraisal-and-compare, real six paid details and configured forecast automatically rendered"):w.free();done();return
	var exact=first.duplicate(true);exact[A.KEY]=p[A.KEY];exact.gold=520
	ck(p==exact and p.pets==original.pets and p[Family.KEY]==original[Family.KEY],"only appraisal fee/receipt, not fusion or rerolled birth")
	pair.ok_btn.pressed.emit();pair.compare_btn.pressed.emit();ck(p==exact and writes==3,"comparison and old pay read-only")
	pair.pin_btn.pressed.emit();await process_frame;await process_frame
	ck(w.pinned.uid==ref and p==exact,"pinned exact paid reference no new fee")
	w.open_appraisal();await process_frame
	pair=w.appraisal_window
	ck(pair.chosen==ref and pair.cell_id==uid and pair.fee_btn.disabled and p==exact and writes==3,"reopen selected pair/pinned alive exact, no repeat fee")
	w.free()
	ck(FileAccess.get_file_as_bytes(seed)==raw,"actual original seed unchanged; all test payment candidates memory only")
	await altar_run(src)
	done()
func altar_run(src:String):
	root.size=Vector2i(1000,610)
	var h=AltarProbeHost.new();root.add_child(h);h.source=src;h.book=Book.new();h.book.setup();h.growth=Growth.new();h.growth.setup(h.book);h.growth.load_birth_source(src);h.profile=h.growth.new_profile()
	# A clearly authored disposable tutorial strip only tests scroll. The
	# portrait is the actual original 101 C3 from owner's private sample.
	for i in range(14):
		var x=h.profile.pets.feed1.duplicate(true);x.name="控制测试候补 "+str(i+1);h.profile.pets["test_feed_"+str(i)]=x
	var before=h.profile.duplicate(true);var f=Altar.new();h.add_child(f);f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);f.setup(h)
	for i in 4:await process_frame
	if not ck(is_instance_valid(f.stage_art) and f.stage_art.unit_id=="monster_101" and f.stage_art.action=="idle" and is_instance_valid(f.portrait),"actual original main C3 and existing idle, not substitute (disposable tutorial host)"):h.free();return
	var model=f.stage_art;var portrait=f.portrait;var elapsed=model._elapsed
	var max_=int(f.aux_scroll.get_h_scroll_bar().max_value-f.aux_scroll.get_h_scroll_bar().page)
	var wanted=mini(180,max_);f.aux_scroll.scroll_horizontal=wanted;var want_v=mini(80,maxi(0,int(f.main_scroll.get_v_scroll_bar().max_value-f.main_scroll.get_v_scroll_bar().page)));f.main_scroll.scroll_vertical=want_v
	if not ck(wanted>0 and button(f,"选择 火云老道·副宠")!=null,"authored large strip actually scrollable and visible original selected action"):h.free();return
	# Original action selection exactly one click, no write; same original
	# model and elapsed idle survive the price/selection redraw.
	button(f,"选择 火云老道·副宠").pressed.emit()
	for i in 4:await process_frame
	ck(f.stage_art==model and f.portrait==portrait and not model.is_queued_for_deletion() and model._elapsed>=elapsed and f.aux_scroll.scroll_horizontal==wanted and f.main_scroll.scroll_vertical==want_v and h.profile==before and h.attempted==0,"same live portrait and animation, scroll retained through selection and no spending")
	var btn=button(f,"幻化")
	if not ck(btn!=null and not btn.disabled,"original fusion still has explicit first preview action"):h.free();return
	btn.pressed.emit()
	for i in 3:await process_frame
	ck(f.stage_art==model and f.armed and is_instance_valid(f.confirmation) and h.profile==before and h.attempted==0,"irreversible actual auxiliary consumption still requires subsequent explicit confirm")
	var cancel=button(f,"取消");if cancel!=null:cancel.pressed.emit()
	for i in 3:await process_frame
	ck(f.stage_art==model and not f.armed and h.profile==before and h.attempted==0,"cancel keeps old main, donor, price and native avatar")
	f.focus="pet2";f.chosen=[];f.rebuild()
	for i in 3:await process_frame
	ck(f.portrait!=portrait and f.stage_art!=model and h.profile==before,"changing actual main does not reuse the former portrait or identity")
	h.free()
