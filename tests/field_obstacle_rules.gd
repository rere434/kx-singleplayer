extends SceneTree
const O=preload("res://game/field_obstacle.gd")
const G=preload("res://game/trap_grid.gd")
const Sim=preload("res://game/battle_sim.gd")
var good=0;var bad=[]
func ck(v:bool,label:String)->bool:
	if v:good+=1
	else:bad.append(label);push_error(label)
	return v
class Drill extends RefCounted:
	var actor="hero1";var field_obstacle={};var result="";var pos=0;var round_no=1;var units={};var taken=0
	func _err(note):return {"ok":false,"message":note}
	func finish_ground_action(e,_u,m):taken+=1;pos+=1;return {"ok":true,"events":e,"message":m}
func _initialize():
	var root_path=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):root_path=arg.trim_prefix("--asset-root=")
	var audit=O.inspect(root_path);var cfg=O.options({});var r=O.selected(audit,cfg)
	if not ck(audit.get("rows",{}).size()>=6 and not r.is_empty(),"actual loose original table loaded without external executable"):done();return
	ck(r.name=="树桩" and r.source_type_id=="998" and r.obj=="001" and r.source_max==99999 and r.hp==180 and r.defend==10,"actual source row vs explicit local starting HP")
	ck(audit.look_pairs.has(["0","998"]) and not audit.appearance_verified,"raw look pair retained, appearance not invented")
	ck(audit.rows.get("989",{}).get("Name")=="海贼羊栅栏" and audit.rows.get("990",{}).get("Name")=="木桩","original decoded names distinct")
	ck(O.selected(audit,O.options({"source_type_id":989,"local_start_hp":10000})).is_empty(),"reject starting value over selected original max")
	ck(O.selected(audit,O.options({"source_type_id":99997})).is_empty(),"missing local ID rejected")
	ck(O.selected(audit,O.options({"enabled":false})).is_empty(),"explicitly disabled")
	ck(O.options({"local_start_hp":0}).is_empty() and O.options({"source_type_id":1.5}).is_empty() and O.options({"bad":1}).is_empty(),"bad overrides fail closed")
	ck(O.inspect(root_path+"/NO_SUCH_SOURCE").is_empty(),"no original table no obstacle")
	var d=Drill.new()
	for id in ["hero1","hero2","pet1","pet2","enemy1","enemy2"]:
		d.units[id]={"id":id,"side":"enemy" if id.begins_with("enemy") else "ally","hp":600,"atk":90,"name":id}
	d.units.hero1[O.Counter.MELEE]=true
	d.field_obstacle=O.place(d,root_path,cfg);var obs=d.field_obstacle
	if not ck(not obs.is_empty(),"valid true 1x1 source on legal free current physical route"):done();return
	var dest=obs.protected_at_start;var coords=G.occupied(d.units);var loc=G.coords(obs.cell)
	ck(O.obstructs(d.units,obs,"hero1",dest) and loc not in coords.values(),"actual melee route blocked with endpoints excluded")
	var forward=O.corridor(coords.hero1,coords[dest]);var back=O.corridor(coords[dest],coords.hero1);back.reverse()
	ck(forward==back and not coords.hero1 in forward and not coords[dest] in forward,"bidirectionally consistent intermediate corridor")
	d.units.hero1.erase(O.Counter.MELEE);ck(not O.obstructs(d.units,obs,"hero1",dest) and not O.can_strike(d),"ranged or unclassified unchanged")
	d.units.hero1[O.Counter.MELEE]=true
	d.units.hero1.physical_slot="pet1";d.units.pet1.physical_slot="hero1"
	ck(O.obstructs(d.units,obs,"hero1",dest)==(loc in O.corridor(G.occupied(d.units).hero1,coords[dest])),"current switched physical seat, no fixed hero diagonal")
	d.units.hero1.erase("physical_slot");d.units.pet1.erase("physical_slot")
	var sim=Sim.new();sim.units=d.units.duplicate(true);sim.actor="hero1";sim.field_obstacle={}
	var ordinary=sim.targets("attack");sim.field_obstacle=obs
	ck(dest in ordinary and not dest in sim.targets("attack"),"actual BattleSim normal vs optional target set")
	var reject=sim.act("attack",dest)
	ck(not reject.ok and sim.field_obstacle.hp==180 and sim.units[dest].hp==600,"blocked melee rejects before damage, payment or proc")
	sim.units.hero1.erase(O.Counter.MELEE)
	ck(dest in sim.targets("attack"),"actual BattleSim ranged basic still legal across same cell")
	var before=d.units.duplicate(true);var nonce=O.token(d);var hit=O.strike(d,nonce)
	ck(hit.ok and d.taken==1 and obs.hp==100 and hit.events.size()==1 and hit.events[0].kind=="local_obstacle_strike" and hit.events[0].amount==80,"actual source def against chosen local attack, one action")
	ck(not O.strike(d,nonce).ok and d.taken==1 and obs.hp==100,"stale click cannot double strike")
	O.strike(d,O.token(d));var last=O.strike(d,O.token(d))
	ck(last.ok and last.events[0].amount==20 and last.events[0].broken and obs.hp==0 and d.taken==3,"break caps at remaining HP, no fake enemy defeat")
	ck(d.units==before and not O.can_strike(d) and not O.obstructs(d.units,obs,"hero1",dest),"all body HP, ID, and count unchanged; route opens after break")
	print("FIELD_OBSTACLE_SOURCE ",JSON.stringify({"row":r,"cell":obs.cell,"from":obs.from_at_start,"to":dest,"last":obs.last}))
	done()
func done():
	print("FIELD_OBSTACLE_RULES ",good,"/",good+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
