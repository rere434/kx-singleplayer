extends SceneTree
## Intentional integration-only joint guard. Requires the director's real Yuan and
## Breeder modules plus the post-split XP-gem reward hook, not mocked substitutes.
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const Socket=preload("res://game/socket_smith.gd")
const XP=preload("res://game/xp_gem_reward.gd")
var n=0;var errors=[];var source=""
var Y;var B;var book;var growth
func ck(b:bool,label:String)->bool:
	n+=1;if not b:errors.append(label);printerr("XP_ROUTE_FAIL ",label)
	return b
func _initialize():call_deferred("run")
func transact(s,p,op,id,gem="")->bool:
	var q=s.quote(p,op,id,gem);return q.ok and s.commit(p,q.token,func(_x):return {"ok":true}).ok
func profile()->Dictionary:
	var role=Role.new();role.load_local(source)
	var p=role.candidate(growth,3,1,"经验分流","adventure").profile;p.level=70;p.gold=10000;p.wins=10
	p.inventory["121000"]=1;p.equipment_slots={"wrist":"121000"}
	var s=Socket.new()
	if not s.setup(source) or not transact(s,p,"buy_drill","") or not transact(s,p,"open","121000") or not transact(s,p,"buy_gem","","8001012") or not transact(s,p,"inlay","121000","8001012"):return {}
	return p
func compare(actual:Dictionary,control:Dictionary,snap:Dictionary,bonus:int)->bool:
	var a=growth.claim_reward(actual,snap,true);var base=growth.claim_reward(control,snap,false)
	return a.ok and base.ok and a.get("socket_xp_bonus",-1)==bonus and base.get("socket_xp_bonus",-1)==0 and a.xp==base.xp+bonus and a.get("yuan_xp",-1)==base.get("yuan_xp",-1) and a.gold==base.gold and a.pet_xp_awarded==base.pet_xp_awarded and actual.pets==control.pets
func run():
	var h=OS.get_environment("HOME").simplify_path()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	if not h.get_file().begins_with("kx-xp-route-joint-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/") or not source.is_absolute_path():quit(2);return
	# The standalone equipment branch intentionally lacks these integrated features.
	if not ResourceLoader.exists("res://game/yuan_ying.gd") or not ResourceLoader.exists("res://game/breeder_policy.gd"):printerr("Run only on director's integrated Yuan/Breeder code + M42 hook.");quit(3);return
	Y=load("res://game/yuan_ying.gd");B=load("res://game/breeder_policy.gd")
	book=Book.new();var tune=book.setup({"reward_xp":100})
	if not tune.ok:printerr(tune);quit(3);return
	book.load_accessories(source);book.load_quality(source);book.load_sockets(source);book.load_durability(source);book.armor.load_local(source)
	growth=Growth.new().setup(book);var p=profile()
	if not ck_profile(p):finish();return
	var q=Y.quote(p,source)
	ck(q.ok and Y.commit(p,source,q,func(_x):return {"ok":true}).ok,"actual source Yuan formation at explicit threshold fixture")
	var s=Sim.new().setup(book);s.start(p,15)
	ck(s.enable_yuanying(p,source) and s.units.hero1[XP.KEY].raw_percent==10,"actual original hero copy retains its own source XP gem")
	s.result="win";var snap=s.snapshot();var routed=Y.split(p,snap,100)
	ck(routed.ok and routed.hero==80 and routed.yuan==30,"actual Yuan module source split 80/30")
	var a=p.duplicate(true);var control=p.duplicate(true)
	ck(compare(a,control,snap,8),"actual progression applies only +8 to hero after 80/30 division, Yuan and pets unchanged")
	s=Sim.new().setup(book);s.start(p,17)
	ck(s.enable_yuanying(p,source),"enable independent Yuan again")
	s.actor="hero1";s.pos=s.order.find("hero1")
	ck(s.switch_yuanying() and s.yuan_active=="yuan" and not s.units.hero1.has(XP.KEY),"actual replacement unit never inherits master's XP socket proof")
	s.result="win";snap=s.snapshot();routed=Y.split(p,snap,100)
	ck(routed.ok and routed.hero==10 and routed.yuan==100,"actual alternate Yuan-active split 10/100; hero has nonzero share")
	a=p.duplicate(true);control=p.duplicate(true)
	ck(compare(a,control,snap,0),"Yuan active still gives its genuine XP and sub hero share, no owner XP-stone multiplier")
	var nursery=profile()
	if not ck_profile(nursery):finish();return
	ck(B.change(nursery,true,func(_x):return {"ok":true}).ok and B.active(nursery),"actual breeder mode enabled without Yuan")
	s=Sim.new().setup(book);s.start(nursery,18);s.result="win";snap=s.snapshot()
	var before=nursery.duplicate(true);var total=B.divert(nursery,100,int(book.values.level_xp),true)
	var result=growth.claim_reward(nursery,snap,true)
	ck(total.ok and total.diverted and result.ok and result.xp==0 and result.get("socket_xp_bonus",-1)==0 and result.breeder_xp==100 and B.state(nursery)==total.state and nursery.xp==before.xp and nursery.level==before.level,"actual breeder receives only 100 base; XP gem cannot spill into training or hero")
	var std=before.duplicate(true);var plain=growth.claim_reward(std,snap,false)
	ck(plain.ok and plain.get("socket_xp_bonus",-1)==0 and plain.pet_xp_awarded==result.pet_xp_awarded and std.pets==nursery.pets,"actual same ordinary base pet participation unaffected by breeder or XP gemstone")
	await joint_bonuses()
	finish()
func joint_bonuses():
	# Explicit controlled profile for simultaneous independent reward routes.
	# Separate true natural Boss/medicine host proves how ordinary play earns it.
	var Potion=preload("res://game/double_experience_potion.gd")
	var Rest=preload("res://game/local_rest.gd")
	var potion=Potion.new();var rest=Rest.new()
	var p=profile();p.inventory[Potion.ID]=1
	var f=FileAccess.open(Rest.LOCAL,FileAccess.WRITE);f.store_string('{"rest_seconds":1}');f.close()
	if not ck(potion.prepare(source) and rest.prepare(source),"actual source potion and rest tables for controlled joint reward"):return
	var q=potion.use(p,Rest.now())
	if not ck(q.ok and not q.profile.inventory.has(Potion.ID),"actual source bottle transaction consumes isolated fixture item"):return
	p=q.profile;var t=Rest.now();var reserved=rest.reserve(p,t)
	if not ck(reserved.ok and rest.begin(reserved.profile,t,reserved.nonce),"actual independent timed rest receipt"):return
	var cutoff=Time.get_ticks_msec()+6000
	while (rest.elapsed()<1100 or Rest.now()<t+1) and Time.get_ticks_msec()<cutoff:await process_frame
	var finished=rest.finish(reserved.profile,Rest.now())
	if not ck(finished.ok,"actual timed rest finishes: "+str(finished.get("message",""))):return
	p=finished.profile;growth.load_birth_source(source)
	var s=Sim.new().setup(book);s.start(p,2026)
	var steps=0
	while s.result=="" and steps<700:
		if not s.auto_step().ok:break
		steps+=1
	if not ck(s.result=="win","real battle simulator victory, not a fabricated result"):return
	var old=p.duplicate(true);var reward=growth.claim_reward(p,s.snapshot(),true)
	ck(reward.ok and reward.xp==310 and int(reward.socket_xp_bonus)==10 and int(reward.rest_bonus_xp)==100 and p.gold==old.gold+int(book.values.reward_gold) and p.wins==old.wins+1,"actual configured 100 +100 potion +100 rest +10 gem, no multiplication")
	ck(p[Potion.KEY].bonus==100 and not p.inventory.has(Potion.ID) and XP.capture(p,book).raw_percent==10,"same source gem still equipped, actual bottle remains consumed")

func ck_profile(p:Dictionary)->bool:
	ck(not p.is_empty(),"actual source equipment +10% gem fixture")
	return not p.is_empty()
func finish():
	print("XP_GEM_JOINT_ROUTES ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
