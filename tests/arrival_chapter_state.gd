extends SceneTree
## Synthetic UI contract; no real hero, original art, money or chapter reward.
const HUD=preload("res://world/exploration_hud.gd")
const Guide=preload("res://app/arrival_guide.gd")
class FieldStub extends Node:
	var st={"map":"bamboo","engaged":false,"steps_left":0}
	func state()->Dictionary:return st
class JournalStub extends Node:
	var q:Dictionary={"ok":true,"stage":0,"wins":1,"min_wins":7,"eligible":false}
	var opened:=0
	func guide_state()->Dictionary:return q.duplicate(true)
	func open()->void:opened+=1
var failed:Array=[]
var passes:=0
func check(ok:bool,label:String):
	if ok:passes+=1
	else:failed.append(label)
func _initialize():call_deferred("run")
func run():
	var w=FieldStub.new();root.add_child(w)
	var g=Guide.new();w.add_child(g);g.world=w;g.chapter=Button.new();g.chapter_note=Label.new();g.add_child(g.chapter);g.add_child(g.chapter_note)
	g._refresh_chapter();check(g.chapter.disabled,"missing board does not start a local chapter")
	var b=JournalStub.new();b.name="BambooTrialJournal";w.add_child(b)
	g._refresh_chapter();check(not g.chapter.disabled and g.chapter_note.text.contains("1/7"),"current policy threshold not baked into the guide")
	b.q.wins=8;b.q.eligible=true;g._refresh_chapter();check(g.chapter_note.text.contains("可挑战前阵"),"eligible but never autoclaimed")
	b.q.stage=1;g._refresh_chapter();check(g.chapter_note.text.contains("树妖"),"real second-stage receipt recognized")
	w.st.map="cave";g._refresh_chapter();check(g.chapter_note.text.contains("不会替你切图") and w.st.map=="cave","no fake teleport")
	w.st.steps_left=2;g._refresh_chapter();check(g.chapter.disabled,"close-or-open only after stopping")
	w.st.steps_left=0;b.q.stage=2;g._refresh_chapter();check(g.chapter_note.text.contains("不再发放"),"clear explicitly cannot grant again")
	b.q.stage=5;g._refresh_chapter();check(g.chapter.disabled,"unknown stage never becomes new")
	b.q={"ok":false,"message":"本机参数表无效"};g._refresh_chapter();check(g.chapter.disabled and g.chapter_note.text=="本机参数表无效","broken rule passed through")
	b.q={"ok":true};g._refresh_chapter();check(g.chapter.disabled,"incomplete receipt is not entitled")
	check(b.opened==0,"read-only status paint never opens or settles")
	check(HUD.arrival_line("竹林",120,120,0,0)=="来到竹林。","arrival notice uses a place name for a verified complete ground")
	var s=HUD.arrival_line("南门",117,207,9,12)
	check(s.contains("90/207") and s.contains("3 处"),"partial ground and scenery remain explicit")
	w.free();print("ARRIVAL_CHAPTER_STATE ",JSON.stringify({"passed":passes,"failed":failed}));quit(0 if failed.is_empty() else 1)
