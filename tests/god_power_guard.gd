extends SceneTree
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const GP=preload("res://game/god_power.gd")
const Role=preload("res://game/role_creation.gd")
const Rise=preload("res://game/ascension_authority.gd")
const Thunder=preload("res://game/school_immortal_thunder.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
var passed=0
var failed=[]
func _initialize():call_deferred("run")
func ck(v:bool,msg:String)->bool:
	if v:passed+=1
	else:failed.append(msg);printerr("GOD_POWER_GUARD_FAIL ",msg)
	return v
func put(dict:Dictionary):
	var f=FileAccess.open(GP.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(dict));f.close()
func finish():
	print("GOD_POWER_GUARD ",JSON.stringify({"passed":passed,"failed":failed}));quit(0 if failed.is_empty() else 1)
func run():
	var src="";var path="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):path=a.trim_prefix("--profile=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var bytes=FileAccess.get_file_as_bytes(path);var obj=JSON.parse_string(bytes.get_string_from_utf8())
	if not ck(obj is Dictionary and obj.get("profile") is Dictionary,"actual M52 ascent cold file"):finish();return
	var p=obj.profile
	var a=GP.authority(p,src);var l=GP.ledger(p,a)
	if not ck(a.rank==11 and a.cap==1000 and a.raw_recovery==10 and l.gp==0 and not p.has(GP.KEY),"original real rank/cap no GP gift"):finish();return
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"load original school tree"):finish();return
	var m=b.combat_school_advanced[6]
	if not ck(m.rank_for(Thunder.ID).limit.get(Thunder.ID)==12,"actual all 12 original grades verified "+str(m.immortal.gap)):finish();return
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")))
	for tier in range(1,13):
		var r=m.rank_row(Thunder.ID,tier)
		ck(r.rank==tier and r.level==130 and r.cost==70 and r.gp_cost==300 and r.targets==2 and r.percent==Thunder.PCT[tier-1] and r.source_needgod==1 and r.required_god_rank==11 and r.source_contribution==(180 if tier==1 else 0),"original grade "+str(tier))
		ck(Thunder.exact_route(r.route_proof,fx.routes[Thunder.ID+":"+str(tier)]),"exact native FX route "+str(tier))
	ck(m.rank_row(Thunder.ID,13).is_empty(),"no fake XIII")
	# Explicitly detached copies for malformed/strict-policy tests; never save.
	var fake=p.duplicate(true);fake.erase(Rise.KEY)
	ck(GP.authority(fake,src).is_empty() and GP.authority(p,"/nonexistent").is_empty(),"mortal or wrong source has no GP")
	var invalid=p.duplicate(true);invalid[GP.KEY]=l.duplicate(true);invalid[GP.KEY].gp=1000
	ck(GP.ledger(invalid,a).is_empty(),"GP without earned balance rejected")
	invalid=p.duplicate(true);invalid[Rise.KEY].waves.pop_back()
	ck(GP.authority(invalid,src).is_empty(),"fake rank with fewer nine actual waves denied")
	# Real prerequisite payments in a never persisted detached model; actual
	# earned file starts with contribution6. No fake skill/credit stage.
	# The earlier equipment-seal ledger was minted by a real fresh role
	# before the JSON cold read. Normalize only validated identity numeric
	# representation, accepting the legacy float-format digest.
	var original_credit=Credit.ledger(p)
	ck(not original_credit.is_empty() and Credit.balance(original_credit)==6,"actual six ordinary tickets remain spendable across cold JSON")
	var old_fmt=p.duplicate(true);old_fmt[Credit.KEY].owner=Credit.legacy_ownership(p)
	ck(Credit.ledger(old_fmt)==original_credit and Credit.ledger(p)==original_credit,"same exact owner prior integer and prior float digest normalize")
	old_fmt[Credit.KEY].owner="wrong-owner"
	ck(Credit.ledger(old_fmt).is_empty(),"different owner still rejected, not migrated")
	var local=p.duplicate(true)
	for id in ["600008","600005","600007"]:
		var q=m.quote(local,id)
		if not ck(q.ok and m.commit(local,q.token,func(_x):return {"ok":true}).ok,"detached ordinary prerequisite paid "+id):finish();return
	ck(not m.quote(local,Thunder.ID).ok and Credit.balance(Credit.ledger(local))==6,"insufficient actual shared contribution despite original level/qualification")
	put({"needgod_mode":"historical_rank17"})
	ck(not GP.needgod(p,src) and not m.check(local,Thunder.ID).ok,"historical rank17 strict gate cannot be bypassed at actual rank11")
	put({"recovery_per_action":101})
	ck(GP.settings().is_empty() and GP.authority(p,src).is_empty(),"invalid configuration cannot silently award")
	put({"enabled":false})
	ck(not GP.needgod(p,src),"explicit disabled")
	put({})
	var s=Sim.new().setup(b);s.start(p,147)
	ck(s.god_context.is_empty() and not s.units.hero1.has("god_power"),"unbound arbitrary start including previews inert")
	if not ck(s.enable_yuanying(p,src) and s.enable_god_power(p,src) and s.units.hero1.god_power==0 and not s.yuan_reserve.has("god_power"),"explicit ordinary detached source match creates own body GP only"):finish();return
	var acted=0;var total=0;var oldbytes=FileAccess.get_file_as_bytes(path)
	for i in 600:
		if s.result!="":break
		var actor_=s.actor;var u=s.units[actor_];var target=s.targets("attack")
		var r=s.act("attack",target[0]) if not target.is_empty() else s.act("defend",actor_)
		if not r.ok:break
		var events=r.events.filter(func(e):return e.kind=="god_power_gain")
		if actor_=="hero1" and u.hp>0:
			acted+=1;total+=10
			ck(events.size()==1 and events[0].amount==10,"one actual own accepted action +10")
		else:ck(events.is_empty(),"other actor not awarded GP")
	var snap=s.snapshot()
	if not ck(s.result=="win" and snap.has(GP.RECEIPT) and snap[GP.RECEIPT].gain==total and snap[GP.RECEIPT].actions==acted,"actual detached winning simulator receipt"):finish();return
	# Candidate represents other ordinary rewards staged by existing reward
	# path. These are isolated receipt guards, not live save mutations.
	var candidate=p.duplicate(true);candidate.claimed.append(s.battle_id);candidate.wins+=1
	var old=candidate.duplicate(true)
	ck(GP.stage(p,candidate,snap,src,false).ok and candidate==old,"no ordinary authority no write")
	var absent=snap.duplicate(true);absent[GP.RECEIPT]={}
	ck(not GP.stage(p,candidate,absent,src,true).ok and candidate==old,"bound actual power missing reconciliation never silently skips")
	var bad=snap.duplicate(true);bad[GP.RECEIPT].after+=1
	ck(not GP.stage(p,candidate,bad,src,true).ok and candidate==old,"edited GP receipt rejects atomically")
	bad=snap.duplicate(true);bad[GP.RECEIPT].actions=0
	ck(not GP.stage(p,candidate,bad,src,true).ok and candidate==old,"unauthorized earned action count rejected")
	put({"recovery_per_action":5})
	ck(not GP.stage(p,candidate,snap,src,true).ok and candidate==old,"changing live GP rules breaks stale receipt")
	put({})
	var actual=GP.stage(p,candidate,snap,src,true)
	ck(actual.ok and actual.changed and GP.ledger(candidate,a).gp==total and not GP.stage(candidate,candidate,snap,src,true).ok,"same ordinary ticket staged exactly once")
	ck(FileAccess.get_file_as_bytes(path)==bytes and bytes==oldbytes,"original genuine M52 file remains exact bytes")
	finish()
