extends SceneTree
var ui
var passed=0;var errors=[];var evidence={}
const Main=preload("res://app/main.tscn")
const Page=preload("res://app/codex_page.gd")
func ck(b:bool,s:String)->bool:
	if b:passed+=1
	else:errors.append(s)
	return b
func finish():
	if is_instance_valid(ui):ui.free();ui=null
	print("CODEX_EGG_ROUTE_HOST ",JSON.stringify({"passed":passed,"errors":errors,"actual":evidence}));quit(0 if errors.is_empty() else 1)
func _initialize():run.call_deferred()
func look(v,name_:String)->Dictionary:
	v.search.text=name_;v.search.text_changed.emit(name_);if v.filtered.size()!=1:return {}
	v.list.select(0);v.list.item_selected.emit(0);return v.route_service.describe(v.filtered[0])
func run():
	root.size=Vector2i(1280,840);var index="";var seed=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--codex-index="):index=arg.trim_prefix("--codex-index=")
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	var dest="user://slot-01.json";var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-codex-route-host-") and ProjectSettings.globalize_path(dest).begins_with(h+"/") and not FileAccess.file_exists(dest) and FileAccess.file_exists(index) and FileAccess.file_exists(seed),"private copy only"):finish();return
	var hash0=FileAccess.get_sha256(seed);var ch=FileAccess.get_sha256(index);var file=FileAccess.open(dest,FileAccess.WRITE);file.store_buffer(FileAccess.get_file_as_bytes(seed));file.close()
	ui=Main.instantiate();root.add_child(ui);var timeout=Time.get_ticks_msec()+240000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<timeout:await process_frame
	var button=null
	for b in ui.body.find_children("*","Button",true,false):
		if b.text=="幻兽宝典" and not b.disabled:button=b;break
	if not ck(button!=null and not ui.source.is_empty(),"actual start -> local atlas entry"):finish();return
	button.pressed.emit();await process_frame;var v=null
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if n is Page:v=n;break
	if not ck(v!=null and v.rows.size()==124 and not v.route_btn.disabled and v.route_service==null and v.route_stamp==ch,"real official imported catalog, no auto-start of expensive work"):finish();return
	var old=FileAccess.get_sha256(dest);v.route_btn.pressed.emit();var job=root.get_node_or_null("CodexAcquisitionWorker")
	if not ck(job!=null and job.job!=null and job.starts==1,"one real index job launched"):finish();return
	var back=null
	for b in ui.body.find_children("*","Button",true,false):
		if b.text=="返回资源台":back=b;break
	if not ck(back!=null,"normal atlas back control"):finish();return
	back.pressed.emit();await process_frame
	if not ck(ui.screen=="home" and job.job!=null and job.job.is_alive(),"returned to resource hub while same worker is still running, instead of blocking"):finish();return
	for b in ui.body.find_children("*","Button",true,false):
		if b.text=="幻兽宝典":button=b;break
	button.pressed.emit();await process_frame
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if n is Page:v=n;break
	if not ck(v!=null and v.route_service==null and not v.route_btn.disabled,"can browse new page while background scan runs"):finish();return
	if not ck(job.request(v.route_root,v.route_index,"different-snapshot")==ERR_BUSY and job.starts==1,"foreign root/snapshot cannot mix or start second scan"):finish();return
	v.route_btn.pressed.emit()
	if not ck(v.route_job==job and job.starts==1,"reentered same root reattaches to original in-flight scan"):finish();return
	var stop=Time.get_ticks_msec()+240000
	while v.route_job!=null and Time.get_ticks_msec()<stop:await process_frame
	if not ck(v.route_job==null and v.route_service!=null,"independent read-only native source worker "+v.route_status.text):finish();return
	var bubu=look(v,"卜卜");if not ck(bubu.get("state")=="verified" and bubu.egg=="10100300" and bubu.species=="100300" and bubu.direct==2 and bubu.family=="海洋系" and v.detail.text.contains("非普通灵石商店"),"PID41 Bubu points to real two-spirit route, without treating PID as model/species"):finish();return
	var fire=look(v,"火云老道");if not ck(fire.get("state")=="verified" and fire.pack_count>0 and v.detail.text.contains("50仙元") and v.detail.text.contains("30枚") and v.detail.text.contains("专用购蛋价"),"two distinct channels: actual dedicated shop per egg and official-egg pack currency and count"):finish();return
	var lamp=look(v,"魔灯");if not ck(lamp.get("state")=="unverified" and not lamp.has("egg") and not lamp.text.contains(" / 枚") and v.detail.text.contains("未齐"),"known same name / original bounds conflict not a positive bridge"):finish();return
	var rare=look(v,"幻彩麒麟");if not ck(rare.get("state")=="unverified" and not rare.has("direct") and v.detail.text.contains("幻彩麒麟"),"PID113 remains visible without any invented acquisition or binding"):finish();return
	var one=v.rows.filter(func(x):return x.name=="卜卜")[0].duplicate(true);one.pid=15
	if not ck(v.route_service.describe(one).state=="unverified","cannot ask for different PID with identical name"):finish();return
	one=v.rows.filter(func(x):return x.name=="卜卜")[0].duplicate(true);one.initial.hp.max+=1
	if not ck(v.route_service.describe(one).state=="unverified","one altered stat bound stops route association"):finish();return
	var yes=0;for r in v.rows:
		if v.route_service.describe(r).state=="verified":yes+=1
	if not ck(yes==30 and FileAccess.get_sha256(seed)==hash0 and FileAccess.get_sha256(dest)==old and FileAccess.get_sha256(index)==ch,"124 reviewed: 30 positive associations; save and original catalog untouched"):finish();return
	evidence={"catalog":124,"verified":yes,"unverified":124-yes,"bubu":bubu,"fire":fire,"lamp":lamp};finish()
