extends SceneTree
var ui
var checks=[]
var failed=[]
func _initialize():call_deferred("run")
func ck(v,msg):
	if v:checks.append(msg)
	else:failed.append(msg);printerr("FAILED: ",msg)
	return v
func button(txt):
	for n in ui.body.find_children("*","Button",true,false):
		if n.text==txt and n.is_visible_in_tree() and not n.disabled:return n
	return null
func click(txt):
	var b=button(txt)
	if b!=null:b.pressed.emit();return true
	return false
func hint()->String:return str(ui.body.find_child("FirstStepHint",true,false).text)
func filebox(path:String):
	if not ck(click("选择资源目录…") and ui.directory.visible,"resource picker opens for "+path.get_file()):return false
	# Headless: emulate the local chooser's confirmed path; not an OS mouse click.
	ui.directory.hide();ui.directory.dir_selected.emit(path)
	return await settled()
func settled():
	var t=Time.get_ticks_msec()+50000
	while ui.scanning!=null and Time.get_ticks_msec()<t:await process_frame
	return ck(ui.scanning==null and ui.screen=="home","scan finished on real home")
func audit():
	if not ck(click("检查本次开局素材"),"explicit optional verification button"):return ""
	for n in 160:
		var r=ui.body.find_child("FirstStepResult",true,false)
		if r!=null:return str(r.text)
		await process_frame
	return ""
func check_no_slot(k:String):
	return ck(not FileAccess.file_exists("user://slot-01.json") and not FileAccess.file_exists("user://slot-01.json.bak"),k)
func finish():
	print("FIRST_STEPS ",JSON.stringify({"passed":checks.size(),"failed":failed,"checks":checks}));quit(1 if not failed.is_empty() else 0)
func run():
	var folder=OS.get_environment("KX_FIRSTSTEP_FIXTURES");var real=OS.get_environment("KX_FIRSTSTEP_REAL")
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-first-steps-") and ProjectSettings.globalize_path("user://").simplify_path().begins_with(home+"/"),"isolated blank profile"):finish();return
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);root.size=Vector2i(900,570);await process_frame;await process_frame
	if not ck(hint().contains("第一次玩") and button("体验原创练习场（无原素材）")!=null,"empty install: pick root or original-free practice"):finish();return
	var primary=button("选择资源目录…");var hint_label=ui.body.find_child("FirstStepHint",true,false)
	var visible_rect=ui.get_viewport_rect()
	ck(primary!=null and visible_rect.encloses(primary.get_global_rect()) and visible_rect.encloses(hint_label.get_global_rect()),"main guidance and directory button inside 900×570 viewport without scrolling")
	if not ck(click("体验原创练习场（无原素材）") and ui.training and ui.screen=="world" and ui.world_view.state().map=="fixture" and click("资源台") and not ui.training and ui.screen=="home","empty start can practice, then return to normal resource selection"):finish();return
	check_no_slot("standalone practice did not create a real slot")
	if not await filebox(folder.path_join("套一层")):finish();return
	if not ck(hint().contains("多选了一层") and not ui.scan_result.ok and click("检查子目录：Client 中文"),"empty launcher data doesn't mask inner client; select one relative option"):finish();return
	if not await settled():finish();return
	if not ck(ui.source.ends_with("Client 中文") and hint().contains("没有接普通遭遇") and click("核验并游览这张原图"),"checks real nested root, tells that exhibition map has no ordinary encounters"):finish();return
	var pg=ui.body.get_child(0)
	if not ck(pg.selected=="demo-tour" and click("核验这张原图"),"preselect exact physical map using live tour verifier"):finish();return
	for n in 100:
		if pg.check!=null and pg.check.phase!="checking":break
		await process_frame
	if not ck(click("进入游览") and pg.viewer.state().tour and pg.viewer.state().external and not pg.viewer.has_local_encounter(),"original fixture tiles decoded, standalone tour entered and no ordinary battle"):finish();return
	click("返回地图目录");click("← 返回资源台");check_no_slot("independent tour changed no save")
	if not await filebox(folder.path_join("仅图表")):finish();return
	ck(hint().contains("没有 map/map/") and button("进入地图　→")==null and button("本机物品 / 技能图鉴")!=null,"catalog only: names missing maps, keeps read-only items")
	if not await filebox(folder.path_join("套一层/Client 中文/map")):finish();return
	ck(hint().contains("太深") and button("选择资源目录…")!=null,"picked a map folder: guides back one level")
	if not await filebox(folder.path_join("坏地面")):finish();return
	var detail=await audit()
	ck(detail.contains("原图未通过") and not detail.contains("已读取；不是显卡"),"bad image does not become playable from signature")
	if not await filebox(folder.path_join("竹林 缺战场")):finish();return
	ck(hint().contains("6000/1.c3") and hint().contains("不单独阻止"),"missing first battlefield component on first screen, no terminal")
	detail=await audit();ck(detail.contains("2 格连通") and detail.contains("ini/EudemonType.ini") and detail.contains("6000/1.c3"),"actual grid succeeds; missing monster tables and background reported independently")
	if not await filebox(folder.path_join("竹林 坏战场")):finish();return
	detail=await audit();ck(detail.contains("已找到，但模型或贴图未能解码") and not detail.contains("背景：6000 两组模型与贴图已读取"),"all four bogus headers fail actual arena reader")
	if real!="":
		if not await filebox(real):finish();return
		detail=await audit()
		ck(detail.contains("585 格连通") and detail.contains("60/120") and detail.contains("必需动作通过") and detail.contains("6000 两组模型与贴图已读取"),"real bamboo initial board, actors and 2 original battlefield parts")
		ck(button("创建人物 · 选择原生幻兽")!=null and button("本机原图游览 · 不改存档")!=null,"valid real account retains role-creation and independent exploration")
	check_no_slot("all source checks preserve blank role slot")
	finish()
