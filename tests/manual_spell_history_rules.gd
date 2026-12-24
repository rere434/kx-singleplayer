extends SceneTree
const H=preload("res://game/manual_spell_history.gd")
class Fake:
	extends RefCounted
	var battle_id="battle-real-key-A";var result="";var actor="hero1";var round_no=1;var pos=2;var units={};var enabled=true;var legal=["enemy1","enemy2"]
	func actions():return [{"id":"6100003","name":"彗星乱舞","enabled":enabled,"target_kind":"enemy","cost":150,"description":"样例帮助"},{"id":"501224","name":"陷阱","enabled":true,"target_kind":"ground"},{"id":"200032","name":"招魂","enabled":true,"target_kind":"dead_ally"},{"id":"attack","name":"普攻","enabled":true,"target_kind":"enemy"},{"id":"200002","name":"另一法术","enabled":true,"target_kind":"enemy","cost":7}]
	func targets(k):return legal if k=="6100003" or k=="200002" else []
func _initialize():
	var f=Fake.new();var h=H.new();var c=[]
	for k in ["hero1","pet1","enemy1","enemy2"]:f.units[k]={"id":k,"side":"ally" if k in ["hero1","pet1"] else "enemy","hp":100,"source_type":k,"source_appearance":"body:"+k,"name":k}
	var ok={"ok":true,"events":[{"kind":"cast","actor":"hero1","skill":"6100003","target":"enemy1"}]}
	var q=h.candidate(f,"6100003","enemy1");c.append(not q.is_empty() and h.offer(f,"6100003").is_empty())
	h.remember(q,{"ok":false,"events":ok.events});c.append(h.entries(f).is_empty())
	h.remember(q,{"ok":true,"events":[]});c.append(h.entries(f).is_empty())
	h.remember(q,{"ok":true,"events":[{"kind":"cast","actor":"hero1","skill":"6100003","target":"enemy2"}]});c.append(h.entries(f).is_empty())
	h.remember(q,ok);var x=h.offer(f,"6100003");c.append(x.ok and x.target=="enemy1" and x.cost==150)
	var old=f.units.enemy1;f.units.enemy1=old.duplicate(true);c.append(not h.offer(f,"6100003").ok);f.units.enemy1=old
	f.units.enemy1.hp=0;c.append(not h.offer(f,"6100003").ok);f.units.enemy1.hp=100
	f.enabled=false;c.append(not h.offer(f,"6100003").ok and not h.offer(f,"6100003").can_select);f.enabled=true
	f.legal=["enemy2"];c.append(not h.offer(f,"6100003").ok);f.legal=["enemy1","enemy2"]
	f.actor="pet1";c.append(h.entries(f).is_empty());f.actor="hero1"
	f.units.hero1.source_type="yuan";c.append(h.entries(f).is_empty());f.units.hero1.source_type="hero1"
	c.append(h.candidate(f,"attack","enemy1").is_empty() and h.candidate(f,"501224","enemy1").is_empty() and h.candidate(f,"200032","enemy1").is_empty())
	h.observe(f,[{"kind":"defeat","target":"enemy1"}]);c.append(not h.offer(f,"6100003").ok)
	q=h.candidate(f,"6100003","enemy2");h.remember(q,{"ok":true,"events":[{"kind":"cast","actor":"hero1","skill":"6100003","target":"enemy2"}]});var y=h.offer(f,"6100003")
	c.append(y.ok and y.target=="enemy2" and y.serial!=x.serial and h.offer(f,"6100003",int(x.serial)).is_empty())
	h.config.per_actor=1;h.remember(h.candidate(f,"200002","enemy1"),{"ok":true,"events":[{"kind":"cast","actor":"hero1","skill":"200002","target":"enemy1"}]});c.append(h.entries(f).size()==1 and h.offer(f,"6100003").is_empty())
	h.observe(f,[{"kind":"defeat","target":"hero1"}]);c.append(h.entries(f).is_empty())
	h.remember(h.candidate(f,"6100003","enemy1"),ok);f.battle_id="battle-B";h.observe(f,[]);c.append(h.entries(f).is_empty())
	h.config.enabled=false;c.append(h.candidate(f,"6100003","enemy1").is_empty())
	c.append(H.options({"per_actor":0}).is_empty() and H.options({"x":true}).is_empty());c.append(H.options({"per_actor":2}).get("per_actor")==2)
	var err=[]
	for i in c.size():
		if not c[i]:err.append(i)
	print("MANUAL_SPELL_HISTORY_RULES ",JSON.stringify({"passed":c.size()-err.size(),"failed":err}));quit(0 if err.is_empty() else 1)
