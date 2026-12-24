extends SceneTree
## Actual original 48 ordinary grade rows + independently controlled
## receipt fixtures, not real learned/obtained player progress.
const F=preload("res://fx/immortal_array_presentation.gd")
const G=preload("res://fx/guard_formation_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const FX=preload("res://fx/skill_fx.gd")
const A=preload("res://app/arena.gd")
var n=0;var errors=[];var routes={};var arrays={};var snap={};var looks={}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("IMMORTAL_ARRAY_SOURCE_FAIL ",msg)
func _initialize():run.call_deferred()
func fixture(id:String,g:int,mode:String)->Array:
	looks={"hero1":"player_0001","hero2":"player_0003","pet1":"monster_537","pet2":"monster_443","enemy1":"monster_400"}
	var units=[]
	for who in looks:
		var u={"id":who,"side":"enemy" if who=="enemy1" else "ally","source_appearance":looks[who],"source_type":"hero" if who=="hero1" else "unit","hp":1500,"mp":500,"spd":200,"formation":0,"formation_state":{},"school_support_status":{}}
		if who=="hero1":u.merge({"god_rank":F.gate(id,mode),"god_power":1000,"max_god_power":2000,"local_pet_office":{"parts":[{"role":"111","type":"402700","uid":"fixture_guard","key":"fixture_pet","stars":21,"formation_break_resist_bp":1000}]}})
		units.append(u)
	snap={"units":units,"yuanying":{"active":"hero"}}
	var picks=["hero1","hero2","pet1","pet2"];var need=int(F.STARS[id])>0
	var c={"kind":"cast","skill":id,"amount":F.MP[id],"actor":"hero1","source_id":"hero1","source_body":looks.hero1,"source_appearance":looks.hero1,"source_pet_uid":"","source_pet_key":"","target":"hero1","target_body":looks.hero1,"rank":g,"formation_id":id,"formation_serial":2,"formation_source":"shushan_battle_array","source_route":routes[id+":"+str(g)],"mp_before":500,"mp_after":500-F.MP[id],"mp_cost":F.MP[id],"gp_before":1000,"gp_after":1000-F.GP[id],"gp_cost":F.GP[id],"array_targets":picks,"target_count":picks.size(),"office_uid":"fixture_guard" if need else "","office_type":"402700" if need else "","office_stars":21 if need else 0,"office_required":need,"stars_required":F.STARS[id],"learned_immortal":true,"source_needgod":F.NEED[id],"source_original_god_rank":10+int(F.NEED[id]),"required_god_rank":F.gate(id,mode),"source_mode":mode,"source_status_group":"noconfirm074","source_event_group":"NULL","battle_array_groups":F.slots(id,g),"first_turn_remaining":[]}
	var es=[c]
	for who in picks:
		var r=F.rates(id,g,who)
		var e={"kind":"buff","skill":id,"rank":g,"serial":2,"formation_serial":2,"formation_id":id,"actor":"hero1","source_id":"hero1","source_body":looks.hero1,"source_appearance":looks.hero1,"source_pet_uid":"","source_pet_key":"","target":who,"target_body":looks[who],"target_seat":who,"stat":"formation","turns":3,"amount":3,"source_mode":mode,"learned_immortal":true,"source_status_group":"noconfirm074","source_event_group":"NULL","office_required":need,"office_uid":c.office_uid,"before_speed":200,"after_speed":200+2*int(r.speed_pct),"previous_id":""}
		e.merge(r);es.append(e)
	return es
func plan(e:Array)->Dictionary:return F.plan(snap,looks,e,0)
func wrong(e:Array,i:int,k:String,v)->bool:
	var q=e.duplicate(true);q[i][k]=v;return plan(q).is_empty()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2:quit(2);return
	routes=N.routes_from_source(a[0],F.NAMES);arrays=S.direct_array_refs(a[0]);var states=S._match_status_rows(a[0],F.source_status_specs())
	ck(routes.size()==50 and routes.has("100022:92") and routes.has("100025:92"),"48 real ordinary plus 2 independent zero-GP special rows")
	ck(states.size()==48,"48 exact original status rows noconfirm074/NULL/0")
	ck(not F.original("100022",92,routes["100022:92"]) and not F.original("100025",92,routes["100025:92"]),"special 92 never ordinary")
	ck(F.gate("100023","strict")==0,"Lingxiao original qualification conflict strict locked")
	var distinct={}
	for id in F.NAMES:
		for g in range(1,13):
			var key=id+":"+str(g)
			var sl=F.slots(id,g).map(func(x):return str(x).to_lower())
			for x in sl:distinct[x]=true
			ck(F.original(id,g,routes[key]) and routes[key]==routes[id+":1"] and S.requires_exact_grade(id),"actual exact native 902/null group/audio ordinary grade "+key)
			ck(arrays.get(key)==sl and states.get(key)==[id+"%02d"%g,"noconfirm074","NULL","0"],"actual independent slots and 0-state source only "+key)
			for mode in (["actual_5670","historical_guide"] if id=="100023" else ["source_agree"]):
				var tag=key+" "+mode;var e=fixture(id,g,mode);var p=plan(e)
				ck(not p.is_empty() and p.labels.size()==4 and p.motions==[{"code":902,"at":0.}] and p.pulses==[{"contacts":[]}],"single original own activation, true state recipients "+tag)
				ck(not F.plan(JSON.parse_string(JSON.stringify(snap)),looks,JSON.parse_string(JSON.stringify(e)),0).is_empty(),"JSON semantic exact numeric receipt "+tag)
				ck(wrong(e,0,"source_mode","strict") and wrong(e,0,"required_god_rank",0) and wrong(e,0,"source_needgod",99),"actual explicit qualification source mode "+tag)
				ck(wrong(e,0,"gp_cost",0) and wrong(e,0,"gp_before",1001) and wrong(e,0,"gp_after",999) and wrong(e,0,"mp_after",499),"actual own MP/GP debit "+tag)
				ck(wrong(e,0,"source_body","other") and wrong(e,0,"first_turn_remaining",["hero1"]) and wrong(e,0,"battle_array_groups",["lineupchange","lineupchange","lineupchange"]),"no original ordinary array borrow or forced turn "+tag)
				ck(wrong(e,1,"target_body","other") and wrong(e,1,"rank",89) and wrong(e,1,"serial",1) and wrong(e,1,"source_mode","strict"),"real result identity and exact current serial "+tag)
				ck(wrong(e,1,"source_status_group","lineupchange") and wrong(e,1,"source_event_group","fake") and wrong(e,1,"out_pct",99) and wrong(e,1,"in_pct",99) and wrong(e,1,"speed_pct",99),"no fabricated source media/values "+tag)
				ck(wrong(e,1,"before_speed",198) and wrong(e,1,"kind","damage"),"actual pre-speed and no hit "+tag)
				var q=e.duplicate(true);q.append(q[1].duplicate());ck(plan(q).is_empty(),"duplicate actor result rejected "+tag)
				q=e.duplicate(true);q[0].array_targets=["hero1","hero2","pet1"];q[0].target_count=3;q.pop_back();ck(plan(q).is_empty(),"real living allied target list complete "+tag)
				snap.units[0].god_rank=F.gate(id,mode)-1;ck(plan(e).is_empty(),"true deity gate "+tag);snap.units[0].god_rank=F.gate(id,mode)
				snap.yuanying.active="yuan";ck(plan(e).is_empty(),"not Yuan borrowed skill "+tag);snap.yuanying.active="hero"
				if id=="100022":
					ck(wrong(e,0,"office_uid","fixture_guard") and wrong(e,0,"office_required",true),"original no added guard or fake appointment "+tag)
				else:
					ck(wrong(e,0,"office_uid","other") and wrong(e,0,"office_required",false) and wrong(e,0,"office_stars",F.STARS[id]-1),"actual distinct guard UID/stars required "+tag)
				var body=snap.units[0];body.formation=1
				body.formation_state=e[1].duplicate(true);body.formation_state.turns=1
				ck(not F.state(body).is_empty() and not F.state_label(body).is_empty() and S.support_status(body).has(F.state_label(body)),"real remaining state text, placeholder NOT original FX "+tag)
				body.formation_state.target_body="other";ck(F.state_label(body).is_empty(),"wrong body no ongoing state "+tag)
				body.formation_state={"skill":"100740","serial":1,"target_seat":"hero1","target_body":looks.hero1}
				ck(plan(e).is_empty(),"old active array must give previous id "+tag)
				e[1].previous_id="100740";ck(not plan(e).is_empty(),"actual ordinary array replaced "+tag)
				body.formation_state={"skill":"100025","serial":1,"target_seat":"hero1","target_body":looks.hero1};e[1].previous_id="100025"
				ck(not plan(e).is_empty(),"actual immortal array replaced "+tag)
				body.formation_state.serial=2;ck(plan(e).is_empty(),"old same serial cannot replay "+tag)
	ck(distinct.size()==60,"60 unique actual independent slots (not cast effects)")
	var fx=FX.new();root.add_child(fx);ck(fx.setup(a[0],a[1]),"actual original source/cache")
	N.install(fx,a[0],F.NAMES)
	for id in F.NAMES:
		var seen=[];var before=[fx.issued_fx,fx.issued_sounds]
		var cb=func(s,ph,code):seen.append([s,ph,code])
		fx.action_cue.connect(cb);fx.play_phase(id,"intone",Vector2(85,90),Vector2(85,90),12);fx._process(.4)
		ck(seen==[[id,"intone",902]] and fx.issued_fx==before[0] and fx.issued_sounds==before[1],"real native 902 only; all MagicType source media NULL, no ordinary array borrowing "+id)
		fx.action_cue.disconnect(cb);fx.retire_turn_fx()
	fx.audio.shutdown();fx.free()
	var es=fixture("100025",12,"source_agree")
	es.append({"kind":"god_power_gain","skill":"","actor":"hero1","target":"hero1","source_body":looks.hero1,"god_rank":16,"max_god_power":2000,"gp_before":700,"gp_after":730,"amount":30})
	ck(F.gain_label(snap,looks,es,es.size()-1)=="神力 +30","true postcost GP recovery")
	es[-1].gp_before=1000;ck(F.gain_label(snap,looks,es,es.size()-1)=="","invalid recovery rejected")
	print("IMMORTAL_ARRAY_SOURCE ",JSON.stringify({"checks":n,"errors":errors,"scope":"actual 48 native MagicType/SkillStatus/BattleArray rows, 60 independent slot names; controlled source modes and 902 only, not earned player actions"}))
	quit(0 if errors.is_empty() else 1)
