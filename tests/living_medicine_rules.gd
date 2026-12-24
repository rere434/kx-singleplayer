extends SceneTree
const L=preload("res://game/living_medicine_targets.gd")
class Fake:
	var actor="hero1";var result="";var battle_id="fixture-not-real";var units={};var round_no=2;var pos=3
class Service:
	var items={}
	func available(r,normal):return r=="fixture" and normal
	func _valid(p):return p is Dictionary and p.has("inventory")
	func _ledger(_p):return {"version":1,"kit":false,"last_turn":""}
	func turn_key(s):return "%s/%d/%d/%s"%[s.battle_id,s.round_no,s.pos,s.actor]
	func err(t):return {"ok":false,"message":t}
func _initialize():
	var m=L.new();var s=Fake.new();var srv=Service.new();var cd={};var owner={}
	for key in ["hero1","hero2"]:
		s.units[key]={"id":key,"side":"ally","source_appearance":"player_0001" if key=="hero1" else "player_0003","source_type":"local_hero","hp":50,"max_hp":150,"mp":2,"max_mp":200,"name":key}
	var inv={}
	for id in L.IDS:
		srv.items[id]={"id":id,"name":id,"stat":L.IDS[id][0],"amount":L.IDS[id][1]};inv[id]=1
	var p={"inventory":inv};var sel=m.arm(srv,p,s);var tok=srv.turn_key(s);var flags=[sel.size()==1 and sel[0].slot=="hero2"]
	for id in L.IDS:
		var a=m.offer(srv,p,s,id,"ally:hero2",tok,"fixture",true)
		flags.append(a.ok and a.to==s.units.hero2["max_"+L.IDS[id][0]] and a.nominal==L.IDS[id][1] and a.actor=="hero1" and a.target=="hero2")
	flags.append(not m.offer(srv,p,s,"1000000","grave:hero2",tok,"fixture",true).ok)
	flags.append(not m.offer(srv,p,s,"1100000","ally:hero2",tok,"fixture",true).ok)
	flags.append(not m.offer(srv,p,s,"1001010","ally:hero1",tok,"fixture",true).ok)
	var body=s.units.hero2;s.units.hero2=body.duplicate(true)
	flags.append(not m.offer(srv,p,s,"1000010","ally:hero2",tok,"fixture",true).ok)
	s.units.hero2=body;body.hp=0;flags.append(not m.unchanged(s,p,"hero2",tok))
	body.hp=50;body.hp=body.max_hp;flags.append(not m.offer(srv,p,s,"1000010","ally:hero2",tok,"fixture",true).ok)
	body.hp=50;inv["1000010"]=0;flags.append(not m.offer(srv,p,s,"1000010","ally:hero2",tok,"fixture",true).ok)
	s.units.hero2.source_type="yuan";s.units.hero2.source_appearance="yuanying_face_92";flags.append(not m.unchanged(s,p,"hero2",tok))
	flags.append(L.options({"local_ally_recovery_pct":50}).get("local_ally_recovery_pct")==50);flags.append(L.options({"local_ally_recovery_pct":0}).is_empty());flags.append(L.options({"local_ally_recovery_pct":101}).is_empty());flags.append(L.options({"enabled":1}).is_empty())
	var errors=[]
	for i in flags.size():
		if not flags[i]:errors.append(i)
	print("LIVING_MEDICINE_RULES ",JSON.stringify({"passed":flags.size()-errors.size(),"failed":errors}));quit(0 if errors.is_empty() else 1)
