extends SceneTree
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
var n=0;var errors=[]
func ck(ok:bool,t:String):
	n+=1
	if not ok:errors.append(t);printerr("ARRAY_NATIVE_FX_FAIL ",t)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var s=Sim.new().setup(b);s.start(g.new_profile(),63)
	var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},s.snapshot());var fx=ar.sk_fx
	var refs=ar.native_array_refs
	ck(refs.size()==144 and refs["100001:1"]==["lineup2-leaflatent1","leafconcealed_persist1","leafconcealed_disappear1"] and refs["100001:12"]==["lineup2-leaflatent5","leafconcealed_persist5","leafconcealed_disappear5"],"all actual original 144 BattleArray rows; exact existing rank I and XII source phases")
	ck(refs["100705:1"]==["multicolorlevin_appear1","multicolorlevin_persist1","multicolorlevin_disappear1"] and refs["100706:1"]==["lineup2_lotusgrow1","lotusgrow_persist1","lotusgrow_destroy1"] and refs["100740:1"]==["wolftooth_appear1","wolftooth_cyc1","wolftooth_disappear1"] and refs["100741:1"]==["wushu_appear1","wushu_cyc1","wushu_disappear1"],"four other original raw phase rows discovered without enabling mechanics")
	ck(refs["100001:12"].all(func(k):return not fx.groups.get(k,{}).has("src")) and fx.groups.lineupchange.has("src"),"actual separate array phase art absent while real cast graphic present")
	var events=[{"kind":"cast","actor":"hero1","target":"hero1","skill":"100001","rank":12,"amount":1,"source_route":fx.describe("100001",12).duplicate(true)}]
	for k in ["hero1","hero2","pet1","pet2"]:events.append({"kind":"buff","actor":"hero1","target":k,"skill":"100001","amount":12})
	var old=fx.issued_fx;var snd=fx.issued_sounds;ar.play_events(events)
	ck(ar.toast.contains("12阶") and ar.toast.contains("原阵面3组缺") and fx.issued_fx==old+1 and fx.issued_sounds==snd+1 and fx.active.size()==1 and fx.active[0].source_group=="lineupchange","existing legitimate original cast remains real; independently missing array art not replaced by generic persist layer")
	ar.free();print("ARRAY_NATIVE_SOURCE ",JSON.stringify({"checks":n,"errors":errors,"original_rows":refs.size(),"scope":"original table direct source reference, no new mechanics or array placement authored"}));quit(0 if errors.is_empty() else 1)
