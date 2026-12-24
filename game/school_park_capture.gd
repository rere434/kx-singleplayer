extends RefCounted
const R=preload("res://game/school_park_rules.gd")
const State=preload("res://game/school_park_state.gd")
const Cap=preload("res://game/capture_system.gd")
const Acq=preload("res://game/pet_acquisition.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const Ordinary=preload("res://game/ordinary_capture.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var cap=Cap.new()
var issuer=Acq.new()
var source=""
var sim
var profile={}
var model
var writer:Callable
var allow={}
var rng=RandomNumberGenerator.new()
var battle_id=""
var bound_ticket=""
var blessing={}
func setup(api,births,battle,p:Dictionary,sink:Callable)->bool:
	model=api;source=api.root;sim=battle;profile=p;writer=sink
	var d=State.state(p)
	if d.is_empty() or not State.active(p) or d.visit.battle.is_empty() or not d.visit.battle.native or d.visit.battle.id!=str(sim.battle_id) or not sink.is_valid() or births==null or births.root_path!=source:return false
	issuer.root_path=source;issuer.ledger=births;var spec=R.local_pet(int(d.school),d.visit.policy)
	battle_id=d.visit.battle.id;bound_ticket=d.visit.battle.ticket
	# Both actual same-type slots are eligible but a daily battle ticket can
	# create at most one unique individual.
	for id in ["enemy1","enemy2"]:
		var u=sim.units.get(id,{})
		if u.get("source_type")==spec.type_id and u.get("source_appearance")==spec.avatar and u.get("name")==spec.name:allow[id]=spec
	blessing=R.genuine_blessing(p,source,R.Rest.now());rng.seed=int(bound_ticket.left(15).hex_to_int())
	return not allow.is_empty()
func school_scope()->String:return bound_ticket
func quota_message()->String:return "后山实际每次尝试均保存；失败是否消耗每日额度由本机已冻结的捕获／尝试口径决定，无额外钱费。"
func condition()->String:
	if sim==null or sim.battle_id!=battle_id or sim.result!="" or sim.actor!="hero1" or int(sim.units.get("hero1",{}).get("hp",0))<=0:return "仅限本人实际后山捕捉战且主角行动。"
	var d=State.state(profile);var t=R.Rest.now()
	if d.is_empty() or not State.active(profile) or d.visit.get("battle",{}).get("ticket")!=bound_ticket:return "本人实际后山战票无效。"
	var b=blessing.duplicate(true)
	if b.get("active",false) and int(b.end)<=t:b={"ok":true,"active":false,"uid":"","end":0}
	var q=State.attempt_quote(profile,t,R.config(),battle_id,b)
	if not q.ok:return q.message
	# Capturing doesn't allocate a roster slot before releasing it.
	var space=cap.cage_room(profile)
	return "" if space.ok else str(space.message)
func choices()->Array:
	if condition()!="":return []
	var out=[]
	for id in allow:
		var u=sim.units.get(id,{});var x=allow[id]
		if u.get("side")=="enemy" and u.get("source_pet_id")=="" and int(u.get("hp",0))>0 and u.get("source_type")==x.type_id and u.get("source_appearance")==x.avatar and u.get("name")==x.name:out.append(id)
	return out
func ticket()->String:return bound_ticket+"/"+battle_id+"/"+str(sim.round_no)+"/"+str(sim.actor)+"/"+str(sim.pos)
func chance(u:Dictionary)->int:
	var d=State.state(profile);if d.is_empty():return 0
	var c=d.visit.policy
	return mini(10000,int(c.capture_base_bp)+int(c.capture_injury_bp)*(int(u.max_hp)-int(u.hp))/maxi(1,int(u.max_hp)))
# Existing ordinary officer bonus not generalized to an originally unverified
# park formula or new reward. The explicit local primary probability applies.
func assist_bp()->int:return 0
func attempt(id:String,mark:String)->Dictionary:
	var why=condition()
	if why!="":return Ordinary.no(why)
	if mark!=ticket() or not id in choices() or not writer.is_valid():return Ordinary.no("实际目标或行动票变化，未扣次数。")
	var d=State.state(profile);var t=R.Rest.now();var cfg=R.config()
	if not model.current(d.visit.domain) or not model.media_current() or model.visit_stamp()!=d.visit.ground or model.media.binding!=d.visit.media:return Ordinary.no("原地表/原多部件主体来源变化，保留敌体和日票。")
	blessing=R.genuine_blessing(profile,source,t);var q=State.attempt_quote(profile,t,cfg,battle_id,blessing)
	if not q.ok:return Ordinary.no(q.message)
	var slot=sim.order.find(id)
	if slot<0 or sim.order[sim.pos]!="hero1":return Ordinary.no("当前敌体未在有效行动。")
	var u:Dictionary=sim.units[id];var c=profile.duplicate(true)
	if not cap.attach_profile(c).ok:return Ordinary.no("实际牢笼记录异常。")
	var rr=rng.state;var success=bool(Ordinary.roll_capture(rng,chance(u),0).success);var key=""
	if success:
		var pet=allow[id].duplicate(true);var serial=int(c.capture.serial)
		# Index/UID are globally checked across actual ownership containers.
		if not State.n(serial,0,2147482800):rng.state=rr;return Ordinary.no("实际笼号到安全上限。")
		serial+=1;key="captured_"+str(serial)
		var uid=State.expected_uid(d.owner,q.receipt,key,pet.type_id)
		var conflict=Custody.conflict(c,key,uid,"cage",key)
		if conflict!="":rng.state=rr;return Ordinary.no(conflict)
		if not issuer.issue_school(c,pet,key,model,q):rng.state=rr;return Ordinary.no("新个体的确切原物种、原外观与一次战票未同时核实。")
		c.capture.cages[key]={"pet":pet,"battle_id":q.receipt};c.capture.serial=serial
		preload("res://game/pet_journal.gd").captured(c,sim.snapshot(),key,issuer.ledger)
	var staged=State.stage_attempt(profile,c,t,cfg,battle_id,blessing,q,key)
	if not staged.ok:rng.state=rr;return Ordinary.no(staged.message)
	var saved=writer.call(staged.profile)
	if not saved is Dictionary or saved.get("ok")!=true:rng.state=rr;return Ordinary.no("保存失败；原敌体、行动、笼位和每日额度保留，可重试。","disk")
	profile.assign(staged.profile)
	if success:
		sim.order.remove_at(slot);if slot<sim.pos:sim.pos-=1
		sim.units.erase(id)
	var e=[];sim._ev(e,"ordinary_catch" if success else "ordinary_escape","hero1",id,"capture");e[-1].name=u.name;e[-1].source_type=u.source_type
	sim.last_message=str(u.name)+("已实际入笼；不计击杀、不重复发宠。" if success else ("挣脱；实际尝试已保存，"+("扣一次每日尝试额度。" if q.mode=="attempt" else "未占成功捕获额度。")))
	sim._age(sim.units.hero1);sim._check_end();if sim.result=="":sim._advance(e)
	if sim.result!="":sim._ev(e,"end","","","")
	return {"ok":true,"code":"caught" if success else "miss","pet_id":key,"events":e,"result":sim.result,"message":sim.last_message}
