extends SceneTree
## Actual 48 native source routes with controlled authentic-shape receipts.
## No claimed owned officer, obtained stars, learned skill or actual battle.
const F=preload("res://fx/guard_formation_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const A=preload("res://app/arena.gd")
var n=0;var errors=[];var routes={};var arrays={};var snap={};var looks={}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("GUARD_FORMATION_RECEIPT_FAIL ",msg)
func _initialize():run.call_deferred()
func fixture(id:String,grade:int)->Array:
	looks={"hero1":"player_0001","hero2":"player_0003","pet1":"monster_537","pet2":"monster_443","enemy1":"monster_400"}
	var units=[]
	for key in looks:
		var u={"id":key,"side":"enemy" if key=="enemy1" else "ally","source_appearance":looks[key],"hp":1200,"mp":500,"spd":200,"formation":0,"formation_state":{}}
		if key=="hero1":u.local_pet_office={"parts":[{"role":"111","type":"402700","uid":"fixture_guard_uid","key":"starter","stars":F.STARS[id],"formation_break_resist_bp":1000}]}
		units.append(u)
	snap={"units":units}
	var targets=["hero1","hero2","pet1","pet2"];var cost=F.MP[id][grade-1]
	var cast={"kind":"cast","skill":id,"amount":cost,"actor":"hero1","source_id":"hero1","source_body":"player_0001","source_appearance":"player_0001","target":"hero1","target_body":"player_0001","rank":grade,"formation_id":id,"formation_serial":2,"formation_source":"shushan_battle_array","source_route":routes[id+":"+str(grade)],"mp_before":500,"mp_after":500-cost,"mp_cost":cost,"array_targets":targets,"target_count":targets.size(),"office_uid":"fixture_guard_uid","office_type":"402700","office_stars":F.STARS[id],"battle_array_groups":arrays[id+":"+str(grade)]}
	var e=[cast]
	for target in targets:
		var row=("front" if target in ["hero1","pet1"] else "rear") if id=="100741" else "all"
		var r=F.expected_rates(id,grade,row)
		e.append({"kind":"buff","skill":id,"actor":"hero1","source_id":"hero1","source_body":"player_0001","source_appearance":"player_0001","target":target,"target_body":looks[target],"target_seat":target,"stat":"formation","rank":grade,"turns":3,"amount":3,"source_status_group":"noconfirm074","source_event_group":"NULL","office_uid":"fixture_guard_uid","out_pct":r[0],"in_pct":r[1],"speed_pct":r[2],"before_speed":200,"after_speed":200+2*r[2],"row_role":row,"formation_id":id,"formation_serial":2,"previous_id":""})
	return e
func plan(e:Array)->Dictionary:return F.plan(snap,looks,e,0)
func wrong(e:Array,i:int,k:String,v)->bool:
	var q=e.duplicate(true);q[i][k]=v;return plan(q).is_empty()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=1:quit(2);return
	routes=N.routes_from_source(a[0],F.NAMES);arrays=S.direct_array_refs(a[0])
	for id in F.NAMES:
		for grade in range(1,13):
			var key=id+":"+str(grade);var e=fixture(id,grade);var p=plan(e)
			var original_slots=arrays[key];var casing=e[0].duplicate(true);casing.battle_array_groups=original_slots.map(func(g):return str(g).to_upper())
			ck(F.match_array_groups(casing,original_slots) and not F.match_array_groups(casing,["a","b","c"]),"exact original three-slot order and source filename casefold "+key)
			ck(not p.is_empty() and p.labels.size()==4 and p.motions==[{"code":901,"at":0.}] and p.pulses==[{"contacts":[]}],"one activation only for actual receipt list "+key)
			ck(not plan(JSON.parse_string(JSON.stringify(e))).is_empty(),"actual numeric equality after JSON cold read "+key)
			ck(wrong(e,0,"office_uid","other_uid") and wrong(e,0,"office_stars",F.STARS[id]-1) and wrong(e,0,"office_type","other"),"wrong exact guard officer or threshold "+key)
			ck(wrong(e,0,"mp_after",499) and wrong(e,0,"mp_cost",0) and wrong(e,0,"source_body","player_0003"),"wrong real MP or caster body "+key)
			ck(wrong(e,1,"row_role","wrong") and wrong(e,1,"source_body","another") and wrong(e,1,"formation_serial",9),"wrong local row, identity and active formation serial "+key)
			ck(wrong(e,1,"out_pct",99) and wrong(e,1,"in_pct",99) and wrong(e,1,"speed_pct",99),"wrong exact original percent "+key)
			ck(wrong(e,1,"before_speed",22) and wrong(e,1,"target_seat","enemy1") and wrong(e,1,"kind","damage"),"fake speed/receiver/hit denied "+key)
			var q=e.duplicate(true);q.append(q[1]);ck(plan(q).is_empty(),"no repeated actor buff/activation "+key)
			q=e.duplicate(true);q[0].array_targets[2]="enemy1";ck(plan(q).is_empty(),"no enemy borrowed "+key)
			var hero=snap.units[0];hero.local_pet_office.parts.append(hero.local_pet_office.parts[0].duplicate())
			ck(plan(e).is_empty(),"ambiguous actual guard office denied "+key)
			hero.local_pet_office.parts.pop_back()
			hero.formation=2;hero.formation_state={"skill":"100740","serial":1,"target_seat":"hero1","target_body":looks.hero1}
			ck(plan(e).is_empty(),"actual replacement prior formation ID required "+key)
			e[1].previous_id="100740";ck(not plan(e).is_empty(),"explicit actual replacement receipt accepted "+key)
			hero.formation_state.serial=2
			ck(plan(e).is_empty(),"stale serial cannot activate again "+key)
	print("GUARD_FORMATION_RECEIPTS ",JSON.stringify({"checks":n,"errors":errors,"scope":"controlled true-shaped receipt test; not real owned guard/formation"}))
	quit(0 if errors.is_empty() else 1)
