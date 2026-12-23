extends RefCounted
## A single request owns a fresh book and birth index until the thread is joined.
## No Node, scene-tree, UI, profile or persistence access belongs here.
const Catalog=preload("res://runtime/local_catalog.gd")
const Book=preload("res://rules/rule_book.gd")
const Births=preload("res://game/pet_birth_stats.gd")
var _lock:=Mutex.new()
var _cancelled:=false
var _stage:="等待读取"
var _fraction:=0.0
func cancel()->void:
	_lock.lock();_cancelled=true;_lock.unlock()
func cancelled()->bool:
	_lock.lock();var v=_cancelled;_lock.unlock();return v
func progress()->Dictionary:
	_lock.lock();var r={"stage":_stage,"fraction":_fraction,"cancelled":_cancelled};_lock.unlock();return r
func _step(stage:String,fraction:float)->bool:
	_lock.lock();_stage=stage;_fraction=fraction;var stop=_cancelled;_lock.unlock();return not stop
func _stop(generation:int,path:String)->Dictionary:return {"cancelled":true,"generation":generation,"source":path}
func run(path:String,generation:int,rule_values:Dictionary,prepare_rules:bool,codex_path:String)->Dictionary:
	if not _step("索引目录",.03):return _stop(generation,path)
	var r=Catalog.scan(path,cancelled)
	if not _step("独立规则",.30):return _stop(generation,path)
	var result={"generation":generation,"source":path,"scan":r}
	if not prepare_rules:return result
	# Only the detached copy of validated public rule scalars crosses into the worker.
	var next=Book.new();var configured=next.setup(rule_values)
	if not configured.ok:return {"generation":generation,"source":path,"failure":"独立玩法规则未通过："+str(configured.get("errors",[]))}
	var root=path if r.get("ok",false) else ""
	if not _step("人物配点表",.35):return _stop(generation,path)
	var pts=next.hero_training.prepare(root,int(next.values.hero_initial_level))
	r["experience_curve_source"]=next.experience_source.open(root)
	r["player_growth"]={"ok":bool(pts.get("ok",false)),"templates":int(pts.get("count",0)),"message":str(pts.get("message",""))}
	if not _step("饰品和防具",.46):return _stop(generation,path)
	var accessories:Dictionary=next.load_accessories(root)
	if cancelled():return _stop(generation,path)
	r["equipment_quality"]=next.load_quality(root)
	r["equipment_addition"]=next.load_additions(root)
	r["equipment_socket"]=next.load_sockets(root)
	r["equipment_durability"]=next.load_durability(root)
	if cancelled():return _stop(generation,path)
	next.armor.load_local(root)
	r["wearable_accessories"]={"ok":bool(accessories.get("ok",false)),"count":int(accessories.get("count",0)),"message":str(accessories.get("message",""))}
	if not _step("原生幻兽与技能",.62):return _stop(generation,path)
	var traits:Dictionary=next.load_native_traits(root)
	r["native_pet_traits"]={"ok":bool(traits.get("ok",false)),"message":str(traits.get("message",""))}
	if not _step("幻兽出生范围",.73):return _stop(generation,path)
	var births=Births.new();var birth=births.open(root,codex_path)
	next.vital_effects.load_source(root,births)
	r["vital_draughts"]={"verified":next.vital_effects.items.size(),"message":next.vital_effects.why}
	r["pet_birth_ranges"]={"ok":bool(birth.get("ok",false)),"rows":int(birth.get("rows",0)),"bridges":int(birth.get("bridges",0)),"message":str(birth.get("message",""))}
	if not _step("本门修习资料",.84):return _stop(generation,path)
	var school:Dictionary=next.load_school_training(root,cancelled)
	r["school_training"]={"ok":bool(school.get("ok",false)),"message":str(school.get("message",""))}
	if not _step("准备交接",1.0):return _stop(generation,path)
	result.book=next;result.births=births;result.codex_path=codex_path
	return result
