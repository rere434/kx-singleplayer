extends SceneTree
const Labels=preload("res://game/refinery_top_grade.gd")
const Exchange=preload("res://game/equipment_convert_source.gd")
const DB=preload("res://runtime/content_db.gd")
var tests=0;var fails=[]
func check(ok:bool,what:String):
	tests+=1
	if not ok:fails.append(what)
func _initialize():call_deferred("run")
func run():
	var path=OS.get_cmdline_user_args()[0];var r=Exchange.new();check(r.grade_label()=="品质未核","no table")
	check(r.load_local(path) and r.requirement.Quality==4 and r.rows.size()==180 and r.grade_names_verified and r.grade_label()=="仙品（品质4）","actual 5670 conversion table and complete source names")
	var db=DB.new();db.root_path=path;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));var txt=db._decode(FileAccess.get_file_as_bytes(db._safe_file(["ini","StrRes.ini"])),false)
	var real=Labels.label_attestation(txt);check(real.size()==15 and real[4]=="10080=仙品" and real[9]=="160004=仙品" and real[14]=="200582=仙品","all three complete native sets; attestation digest inputs unchanged")
	check(Labels.label_attestation(txt.replace("200582=仙品","200582=极品")).is_empty(),"conflicting terminal rejected")
	check(Labels.label_attestation(txt.replace("160002=上品","")).is_empty(),"missing intermediate rejected")
	check(Labels.label_attestation(txt+"\n10076=凡品").is_empty(),"duplicate rejected, including identical duplicate")
	r.grade_names_verified=false;check(r.grade_label()=="品质4（名称未核）" and r.requirement.Quality==4 and r.rows.size()==180,"unknown name changes neither numeric eligibility nor source edges")
	check(not r.load_local("") and not r.grade_names_verified and r.grade_label()=="品质未核","changing source clears prior names")
	print("EQUIPMENT_GRADE_NAMES ",JSON.stringify({"checks":tests,"failures":fails}));quit(0 if fails.is_empty() else 1)
