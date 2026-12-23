extends SceneTree
const Summary=preload("res://runtime/source_admission.gd")
var n=0
var failures=[]
func _initialize():call_deferred("run")
func check(ok:bool,key:String):
	n+=1
	if not ok:failures.append(key)
func run():
	var path="";for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	if path=="" or not path.is_absolute_path() or FileAccess.file_exists("user://slot-01.json"):quit(2);return
	var app=load("res://app/main.tscn").instantiate();root.add_child(app);app.start_scan(path)
	for i in range(30000):
		if app.scanning==null:break
		await create_timer(.005).timeout
	check(app.scanning==null and app.scan_result.get("ok",false),"actual source scan")
	if app.scanning!=null or not app.scan_result.get("ok",false):app.free();quit(2);return
	var s=Summary.build(app.scan_result,app.book);var rows={}
	for r in s.rows:rows[r.label]=r
	check(s.state=="observed" and s.schema=="kx.source-admission/1" and s.version=="5670","actual source identity")
	check(rows["原资源目录"].observed>10000 and rows["原资源目录"].state=="indexed","paths are counted not claimed ready")
	check(s.maps.size()==5 and s.maps[0].indexed and not s.maps[4].indexed,"actual bamboo index, missing native city")
	check(s.bodies.size()==9 and s.bodies[0].indexed_c3_files==0 and s.bodies[6].indexed_c3_files>0,"source directory coverage stays separate")
	check(s.school_roots.size()==6 and rows["各门派当前源已核根技能"].observed>=32,"six real schools loaded")
	check(rows["原普通防具五品质"].observed==200 and rows["原普通主手可开孔"].observed==280 and rows["原普通主手五品质"].observed==280,"admitted actual equipment source")
	check(rows["内丹来源计划"].observed==122 and rows["内丹实接机制的原技能码"].observed>0,"core source coverage")
	check(rows["原蛋的可孵化身体准入"].state=="lazy","uninspected eggs not counted as missing")
	check(not JSON.stringify(s).contains(path),"compact report does not disclose absolute path")
	var empty=Summary.build({},app.book);check(empty.state=="unknown" and empty.rows.is_empty() and empty.maps.is_empty(),"failed rescan does not expose stale results")
	var btn:Button
	for b in app.body.find_children("*","Button",true,false):
		if b.text=="资源诊断":btn=b;break
	check(btn!=null and not btn.disabled,"actual visible entry")
	if btn!=null:btn.pressed.emit()
	var human=app.body.find_child("玩法来源摘要",true,false);var raw=app.body.find_child("目录原始报告",true,false)
	check(app.screen=="report" and human!=null and human.text.contains("内丹来源计划") and human.text.contains("仙隐城目标图") and human.text.contains("按需未查"),"actual diagnostic summary tab")
	check(raw!=null and not raw.editable and raw.text.contains("source_admission"),"old raw report retained")
	check(not FileAccess.file_exists("user://slot-01.json"),"no role or save created by diagnostics")
	print("SOURCE_ADMISSION_GUARD "+JSON.stringify({"checks":n,"errors":failures}));app.free();quit(0 if failures.is_empty() else 1)
