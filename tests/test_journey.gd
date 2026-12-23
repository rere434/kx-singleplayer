extends SceneTree
const J=preload("res://game/journey.gd")
const World=preload("res://world/kx_world.gd")
const Rules=preload("res://rules/rule_book.gd")
const Prog=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const Disk=preload("res://app/persistence.gd")
var checks:=0
var failed:Array=[]
var stages:Array=[]
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failed.append(label);push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var opts:=OS.get_cmdline_user_args()
	var source:String=opts[0] if not opts.is_empty() else ""
	var j=J.new()
	var rules=Rules.new();ck(rules.setup().ok,"M1 battle rules")
	var g=Prog.new().setup(rules)
	var p:Dictionary=g.new_profile()
	p.gold=17;p.inventory["111010"]=2;p["saved_custom"]="untouched"
	var prior=p.duplicate(true)
	ck(j.attach_profile(p).changed,"M1 migrated")
	var cp=p.duplicate(true);cp.erase("journey")
	ck(cp==prior and p.saved_custom=="untouched","old keys unchanged")
	ck(j.start().code=="maps_unknown","no silent assumption")
	j.set_available(["fixture"]);ck(j.start().code=="missing_map" and j.can_enter("fixture") and j.summary().missing_map,"missing real resources distinct")
	var ids=["bamboo","southgate","hou-pk01","5topure05-01"]
	var w=World.new();w.set_avatar_enabled(false);root.add_child(w)
	if source!="":
		ck(w.setup(source,"bamboo"),"actual resource root");j.set_available(w.list_maps())
	else:j.set_available(ids)
	ck(j.can_enter("5topure05-01"),"free roam before acceptance")
	var untouched=p.duplicate(true);var planned=j.stage_world_action("start")
	ck(planned.ok and planned.changed and planned.profile.journey.accepted and p==untouched and j.summary().status=="idle","candidate acceptance leaves live original untouched")
	ck(j.start().ok and j.summary().status=="seek","accept")
	ck(j.start().code=="already_started","no second acceptance")
	ck(j.entry_status("southgate").code=="story_locked" and j.can_enter("bamboo"),"gates")
	ck(not j.claim().ok and not j.on_arrive("fixture",[19,20]).ok and not j.on_arrive("bamboo",[-1,20]).ok and not j.on_arrive("bamboo",[19.7,20]).ok,"wrong flags and position rejected")
	var base:Dictionary=p.duplicate(true)
	var won_ids:Array=[]
	for i in ids.size():
		var before=j.summary()
		var m:String=before.current_map
		var target:Vector2i=Vector2i(before.target_cell[0],before.target_cell[1])
		ck(m==ids[i],"expected stage "+str(i))
		var reached=target
		if source!="":
			ck(w.switch_map(m),"real map "+m)
			ck(w.move_to_cell(target),"actual route "+m)
			for step in 160:
				w._process(.10)
				if w.state().steps_left==0:break
			var real:Dictionary=w.state()
			ck(real.cell==before.target_cell and real.external,"actually reached "+m)
			reached=Vector2i(real.cell[0],real.cell[1])
		var live_before_arrival=p.duplicate(true)
		var staged_arrival=j.stage_world_action("arrive",m,reached)
		ck(staged_arrival.ok and staged_arrival.profile.journey.arrived and p==live_before_arrival and j.summary().status=="seek","candidate actual arrival does not advance live state")
		ck(j.on_arrive(m,reached).ok,"arrive "+m)
		ck(not j.on_arrive(m,reached).changed,"arrive repeated "+m)
		if before.requires_battle:
			ck(j.summary().status=="battle" and not j.claim().ok,"travel alone not win")
			ck(not j.on_battle_result(m,{"result":"win","battle_id":"old"}).ok,"unregistered free battle denied")
			ck(not j.begin_battle("other",{"result":"","battle_id":"bad"}).ok,"wrong map binding")
			ck(j.begin_battle(m,{"result":"","battle_id":"flee"}).ok and j.abandon_battle().ok and not j.on_battle_result(m,{"result":"win","battle_id":"flee"}).ok,"escaped cannot submit")
			ck(j.begin_battle(m,{"result":"","battle_id":"loss"}).ok and j.on_battle_result(m,{"result":"lose","battle_id":"loss"}).code=="retry","loss keeps stage")
			ck(j.begin_battle(m,{"result":"","battle_id":"stale"}).ok and not j.attach_profile(p).changed and not j.on_battle_result(m,{"result":"win","battle_id":"stale"}).ok,"reload clears pending")
			if not won_ids.is_empty():ck(not j.begin_battle(m,{"result":"","battle_id":won_ids[0]}).ok,"prior stage receipt cannot count")
			var s=Sim.new().setup(rules)
			var snap:Dictionary=s.start(p,401+i)
			ck(j.begin_battle(m,snap).ok and j.on_battle_result(m,snap).code=="still_fighting","M1 start receives valid id")
			for turn in 500:
				if s.result!="":break
				s.auto_step()
			snap=s.snapshot()
			ck(snap.result=="win" and j.on_battle_result(m,snap).ok and not j.on_battle_result(m,snap).ok,"one result accepted")
			ck(g.claim_reward(p,snap).ok and not g.claim_reward(p,snap).ok,"M1 distinct payout")
			won_ids.append(snap.battle_id)
		ck(j.summary().status=="ready","station ready")
		var old_gold:int=p.gold
		var item=before.reward.get("item_id","")
		if item!="":
			var good=p.inventory.get(item,0);p.inventory[item]=-1
			ck(not j.claim().ok and p.gold==old_gold and j.summary().status=="ready","bad inventory rollback");p.inventory[item]=good
		var live_before_claim=p.duplicate(true);var staged_claim=j.stage_world_action("claim")
		ck(staged_claim.ok and int(staged_claim.profile.gold)-old_gold==int(before.reward.gold) and staged_claim.profile.journey.receipts.size()==i+1 and p==live_before_claim and j.summary().status=="ready","candidate reward does not pay before commit")
		var reward=j.claim()
		ck(reward.ok and p.gold-old_gold==int(before.reward.gold),"exact quest payout")
		var once:int=p.gold;ck(not j.claim().ok and once==p.gold,"no repeat")
		var unpacked=Disk.unpack_slot(JSON.parse_string(JSON.stringify(Disk.pack_slot(p,{}))))
		p=unpacked.profile;ck(j.attach_profile(p).ok,"real save JSON resumes")
		stages.append({"map":m,"cell":before.target_cell,"battle":before.requires_battle,"reward":before.reward})
		if i==0:
			j.set_available(["bamboo"]);ck(j.summary().missing_map and j.entry_status("southgate").code=="missing_map","removing next map pauses, not unlock problem")
			j.set_available(ids)
	ck(j.summary().status=="complete" and j.can_enter("bamboo") and j.can_enter("5topure05-01") and j.summary().unlocked.size()==4,"all maps remain available")
	ck(p.inventory["110010"]==base.inventory.get("110010",0)+1+2*int(rules.values.reward_item=="110010") and p.wins==2,"item payout and actual M1 wins")
	ck(int(p.gold)==int(base.gold)+235+2*int(rules.values.reward_gold),"independent rewards exact")
	ck(p.journey.receipts.size()==4 and p.journey.victories.size()==2,"four milestone / two distinct battle IDs")
	var corrupt=p.duplicate(true);corrupt.journey.version=9;var bad=corrupt.duplicate(true)
	ck(not j.attach_profile(corrupt).ok and corrupt==bad and not j.claim().ok,"future/corrupt save retained")
	corrupt=p.duplicate(true);corrupt.journey.receipts=["other"]
	ck(not j.attach_profile(corrupt).ok,"unknown checkpoint untouched")
	root.remove_child(w);w.free()
	print("JOURNEY_TEST "+JSON.stringify({"checks":checks,"failures":failed,"maps":stages,"source_maps_walked":4 if source!="" else 0,"battles_won":won_ids.size()}))
	quit(0 if failed.is_empty() else 1)
