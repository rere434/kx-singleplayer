extends SceneTree
const F=preload("res://game/equipment_forge.gd")
const D=preload("res://game/equipment_downgrade.gd")
const P=preload("res://game/converted_accessory_levels.gd")
const Local=preload("res://game/equipment_convert_policy.gd")
var passed=0;var errors=[]
func ok(v:bool,label:String):
	if v:passed+=1
	else:errors.append(label)
func _initialize():call_deferred("run")
func run():
	var h=OS.get_environment("HOME");var path=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):path=arg.trim_prefix("--asset-root=")
	if not h.get_file().begins_with("kx-converted-rules-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/") or not path.is_absolute_path() or FileAccess.file_exists(Local.OVER):quit(2);return
	var d=D.new()
	if not d.setup(path):errors.append("source: "+d.src.error+"/"+d.forge.error);report();return
	var f=d.forge;var real=f.grades.converted
	var expected={"141034":"141044","141044":"141054","141054":"141064","141064":"141074","151024":"151034","151034":"151044","151044":"151054","151054":"151064","151064":"151074"}
	for typ in ["141","151"]:
		for suffix in range(74,154,10):expected[typ+"%03d"%suffix]=typ+"%03d"%(suffix+10)
	ok(f.paired_levels==expected and f.paired_high.size()==24 and f.fee("151024")>0,"25 exact backed routes; only lowest ear asks real local silver fee")
	for id in expected:
		var new=expected[id]
		ok(d.routes.get(new)==id and f.target(id)==new and f.goods[id].quality_rank==4 and f.needs_stone(id)==(new!="151034"),"original direction agrees both ways "+id)
	ok(not f.goods.has("141030") and not f.goods.has("141033") and f.target("151154")=="" and d.routes.get("141034","")=="","no new shelf, intermediate grade, higher unsupported identity or first-tier descent")
	var w=FileAccess.open(Local.OVER,FileAccess.WRITE);w.store_string(JSON.stringify({"allow_native_ring_variant":false}));w.close()
	ok(f.target("141034")=="" and f.target("151024")=="151034" and f.target("140034")=="140044","disable new ring direction only; old ring remains wearable and convertible back elsewhere")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Local.OVER))
	var a=real["141044"];var dump=a.duplicate(true)
	for key in ["ucRequiredProfession","usRequiredLevel","uAmountLimit","unAttrValueAdd_7","uPrice"]:
		f.grades.converted["141044"]=dump.duplicate(true)
		f.grades.converted["141044"][key]="999" if key=="ucRequiredProfession" else "1"
		var tmp=f.goods.duplicate(true);var test=P.build(f.grades,tmp,f.graded_routes,f.advanced_routes)
		ok(not test.levels.has("141034"),"reject mismatched source stage: "+key)
	f.grades.converted["141044"]=dump
	var tmp=f.goods.duplicate(true);var reg=f.advanced_routes.duplicate();reg.erase("140034")
	var map=P.build(f.grades,tmp,f.graded_routes,reg)
	ok(not map.levels.has("141034") and map.levels.has("151024"),"cannot recover missing canonical proof from adjacent numeric IDs")
	var alias=dump.duplicate(true);f.grades.converted["141034X"]=alias
	var dd=P.build(f.grades,tmp,f.graded_routes,f.advanced_routes)
	ok(not dd.levels.has("141034") and not dd.levels.has("141044"),"duplicated canonical endpoint excluded rather than last-wins")
	f.grades.converted.erase("141034X")
	report()
func report():
	print("CONVERTED_LEVEL_RULES ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
