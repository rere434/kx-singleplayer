extends SceneTree
const G=preload("res://game/grave_potions.gd")
class Fake:
	var units={}
	var result=""
	var battle_id="rules-not-a-real-save"
	var round_no=2
func _initialize():
	var passed=0;var fails=[]
	var s=Fake.new();var u={"id":"hero1","side":"ally","hp":0,"max_hp":1800,"source_type":"original_hero","source_appearance":"player_0003"};s.units={"hero1":u}
	var ok1=G.subject(s,"grave:hero1").is_empty()
	G.mark(s,u);var person_ok=is_same(G.subject(s,"grave:hero1"),u);var old=G.proof(s,u)
	u.hp=3;var live=G.subject(s,"grave:hero1").is_empty();u.hp=0;G.mark(s,u)
	var distinct=G.proof(s,u)!=old
	var y=u.duplicate(true);y.source_type="yuan";y.source_appearance="yuanying_face_92";s.units.hero1=y
	var alt_protected=G.subject(s,"grave:hero1").is_empty();G.mark(s,y);var real_yuan=is_same(G.subject(s,"grave:hero1"),y)
	s.battle_id="other";var other=G.subject(s,"grave:hero1").is_empty()
	var copy=y.duplicate(true);copy.erase(G.TAG);G.mark(s,copy)
	var values=[ok1,person_ok,live,distinct,alt_protected,real_yuan,other,not copy.has(G.TAG),not G.legal({"id":"pet1","side":"ally","source_type":"yuan","source_appearance":"yuanying_face_92"}),not G.legal({"id":"hero1","side":"enemy","source_type":"yuan","source_appearance":"yuanying_face_92"}),G.opts({"local_restore_pct":1}).get("local_restore_pct")==1,G.opts({"local_restore_pct":101}).is_empty(),G.opts({"extra":true}).is_empty(),G.opts({"enabled":1}).is_empty(),G.hotkey("[PACKAGE]\nKey=ALT,E\n[ITEM]\nKey=ALT,E"),not G.hotkey("[PACKAGE]\nKey=ALT,E"),not G.hotkey("[ITEM]\nKey=ALT,E\n[ITEM]\nKey=ALT,E")]
	for i in values.size():
		if values[i]:passed+=1
		else:fails.append(i)
	print("GRAVE_POTION_RULES ",JSON.stringify({"passed":passed,"failed":fails}));quit(0 if fails.is_empty() else 1)
