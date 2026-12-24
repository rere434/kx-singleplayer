extends SceneTree
## Pure isolated state-machine proof. Real prior characters/source are read
## only; authored route/media SHA and authored battle tickets deliberately
## exercise accounting, NOT genuine original map play or actual capture.
const S=preload("res://game/school_park_state.gd")
const R=preload("res://game/school_park_rules.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var checks=0
var errors=[]
const G="2222222222222222222222222222222222222222222222222222222222222222"
const M="4444444444444444444444444444444444444444444444444444444444444444"
var birth
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:errors.append(msg);printerr("PARK_FAIL ",msg)
	else:print("PARK_OK ",msg)
	return ok
func done():print("SCHOOL_PARK_STATE ",JSON.stringify({"checks":checks,"errors":errors,"authored_state_proof":true,"durable_player_writes":0}));quit(0 if errors.is_empty() else 1)
func enter(p:Dictionary,t:int,cfg:Dictionary)->Dictionary:return S.entry(p,G,M,t,cfg)
func begin(p:Dictionary,t:int,cfg:Dictionary,id:String)->Dictionary:
	var plan=S.plan(p,t,cfg)
	if not plan.ok:return plan
	return S.begin_battle(p,t,cfg,plan,id)
func capture(p:Dictionary,t:int,cfg:Dictionary,id:String,bless:Dictionary,success:bool)->Dictionary:
	var q=S.attempt_quote(p,t,cfg,id,bless);if not q.ok:return q
	var c=p.duplicate(true);var k=""
	if success:
		if not c.has("capture"):c.capture={"version":1,"serial":0,"cages":{}}
		var n=int(c.capture.serial)
		while true:
			n+=1;k="captured_"+str(n)
			if not c.capture.cages.has(k) and not c.pets.has(k):break
		var s=R.school(p);var pet=R.local_pet(s,cfg);var uid=S.expected_uid(R.Rest.owner(p),q.receipt,k,pet.type_id)
		var rng=RandomNumberGenerator.new();rng.seed=uid.trim_prefix("caught-").left(15).hex_to_int()
		if not birth.assign_new(pet,k,rng,uid):return R.no("real birth source not available for authored fixture")
		pet.birth6.acquired={"route":"local_school_park","type_id":pet.type_id,"monster_id":R.PARK[s][7],"avatar":pet.avatar,"receipt":q.receipt}
		c.capture.serial=n;c.capture.cages[k]={"pet":pet,"battle_id":q.receipt}
	return S.stage_attempt(p,c,t,cfg,id,bless,q,k)
func run():
	var a={};for arg in OS.get_cmdline_user_args():a[arg.get_slice("=",0)]=arg.get_slice("=",1)
	if not OS.get_environment("HOME").get_file().begins_with("kx-park-guard-") or not a.has("--source") or not a.has("--role") or not a.has("--bless"):quit(3);return
	var sha=FileAccess.get_sha256(a["--role"]);var bsha=FileAccess.get_sha256(a["--bless"]);var old=JSON.parse_string(FileAccess.get_file_as_string(a["--role"])).profile;var old_b=JSON.parse_string(FileAccess.get_file_as_string(a["--bless"])).profile
	var cfg=R.config();var t=2000000000;var none={"ok":true,"active":false,"uid":"","end":0}
	birth=Birth.new();if not ck(not cfg.is_empty() and R.school(old)==1 and old.level==44 and birth.open(a["--source"],"").ok,"actual meaningful prior school1 and source real native birth rows; configured local policy"):done();return
	ck(S.state(old).visit.is_empty() and not S.active(old) and not old.has(S.KEY),"old genuine account gets no admission/creatures retroactively")
	var p=old.duplicate(true);cfg.encounter_mode="local_fillers";cfg.native_bp=0
	var e=enter(p,t,cfg);if not ck(e.ok and Compare.same_data(p,old),"entry candidate only, original profile and assets untouched"):print(e);done();return
	p.assign(e.profile);ck(S.active(p) and S.allowed_world(p,"10142","pet-shu") and not S.allowed_world(p,"10254","pet-shu") and not S.allowed_world(p,"","pet-shu") and not enter(p,t,cfg).ok,"single actual day admission candidate, same-image holy grounds/blank domain forbidden")
	var first=S.plan(p,t,cfg);ck(first.ok and first==S.plan(p,t,cfg) and not first.native,"sequence/steps deterministically replay same before real battle commit")
	var edited=cfg.duplicate(true);edited.encounter_mode="native_only";edited.native_bp=10000;edited.quota_mode="attempt"
	ck(S.plan(p,t,edited)==first,"changed local probability and quota basis apply to next admission, not reset current sequence")
	for i in range(1,7):
		var next=S.plan(p,t+i,cfg);if not ck(next.ok and next.number==i and next.native==(i==6),"authored deterministic filler sequence %d, sixth guaranteed native"%i):done();return
		var b=S.begin_battle(p,t+i,cfg,next,"fixture-fight-"+str(i));if not ck(b.ok,"one authored actual-start ticket candidate %d"%i):print(b);done();return
		p.assign(b.profile)
		if i<6:ck(not S.attempt_quote(p,t+i,cfg,"fixture-fight-"+str(i),none).ok,"non-native cannot capture; no fake acquisition")
		# First two deliberately leave open (crash/reload); next battle still
		# counts them, not a new random sequence, then close lost/abandoned.
		if i>=3 and i<6:
			var f=S.finish(p,t+i,"fixture-fight-"+str(i),"loss");if f.ok:p.assign(f.profile)
	var d=S.state(p);ck(d.visit.battles==6 and d.visit.seen==1 and d.visit.dry==0 and int(d.visit.successes)==0 and S.plan(p,t+7,cfg).number==7,"failed/exited trigger history persists, no native reset abuse, no pet granted by seeing it")
	var miss=capture(p,t+7,cfg,"fixture-fight-6",none,false);if not ck(miss.ok and S.state(miss.profile).visit.attempts==1 and S.state(miss.profile).visit.successes==0,"actual rule fixture miss records physical attempt, no success quota debit"):print(miss);done();return
	ck(S.state(p).visit.attempts==0,"discard failed writer candidate keeps original attempts; no premature RNG eligibility mutation")
	p.assign(miss.profile);var c=capture(p,t+8,cfg,"fixture-fight-6",none,true)
	if not ck(c.ok,"authored ticket with genuine original species and genuine birth algorithm produces one in-memory capture candidate"):print(c);done();return
	p.assign(c.profile);d=S.state(p);var rec=d.catches["1"];var pet=p.capture.cages[rec.key].pet
	ck(d.visit.attempts==2 and d.visit.successes==1 and S.owns(p,pet,rec.key) and not capture(p,t+8,cfg,"fixture-fight-6",none,true).ok,"one success same battle, unique receipt/UID, duplicate candidate disallowed")
	var cold=JSON.parse_string(JSON.stringify(p));ck(not S.state(cold).is_empty() and S.owns(cold,cold.capture.cages[rec.key].pet,rec.key),"cold actual numeric JSON semantics and same birth receipt")
	var bad=cold.duplicate(true);bad[S.KEY].catches["1"].uid="caught-"+"9".repeat(64);ck(S.state(bad).is_empty(),"foreign body UID doesn't validate")
	bad=cold.duplicate(true);bad.erase(S.KEY);ck(S.state(bad).is_empty(),"orphan native capture without paid daily record not validated")
	bad=cold.duplicate(true);bad[S.KEY].visit.successes=2;ck(S.state(bad).is_empty(),"inflated capture count rejected")
	bad=cold.duplicate(true);bad[S.KEY].visit.dry=6;ck(S.state(bad).is_empty(),"pity counter tampering cannot add unknown battles")
	ck(not S.plan(p,t+86400,cfg).ok and not enter(p,t+86400,cfg).ok,"midnight does not accumulate active visit allowance; must explicitly leave")
	var ex=S.exit_(p,t+86400);if not ck(ex.ok,"explicit local return closes actual admission candidate even after day rolled"):print(ex);done();return
	p.assign(ex.profile);ck(not S.active(p) and not enter(p,t,cfg).ok,"no same-day/rollback re-entry")
	e=enter(p,t+86401,cfg);if not ck(e.ok and S.state(e.profile).history.size()==1 and S.state(e.profile).catches.size()==1,"next day real entry candidate retains old capture history/UID, no carryover"):print(e);done();return
	var attempt_cfg=R.config();attempt_cfg.quota_mode="attempt";attempt_cfg.encounter_mode="native_only"
	var ap=old.duplicate(true);ap.assign(enter(ap,t,attempt_cfg).profile);ap.assign(begin(ap,t+1,attempt_cfg,"fixture-attempt").profile)
	for i in 10:
		var r=capture(ap,t+2+i,attempt_cfg,"fixture-attempt",none,false)
		if not ck(r.ok,"authored actual failed attempt counted in explicit attempt-mode %d"%(i+1)):print(r);done();return
		ap.assign(r.profile)
	ck(S.state(ap).visit.attempts==10 and S.state(ap).visit.successes==0 and not S.attempt_quote(ap,t+15,attempt_cfg,"fixture-attempt",none).ok,"normal daily10 attempts when explicitly configured; no creature from failure")
	var reset=attempt_cfg.duplicate(true);reset.quota_mode="success"
	ck(not S.attempt_quote(ap,t+15,reset,"fixture-attempt",none).ok,"config toggle cannot refund already chosen daily attempt policy")
	# Genuine prior original blessing, time evaluated at its actual saved span,
	# not a fake boolean/status2 or fabricated wallet. State fixture remains isolated.
	var span=old_b[R.Practice.KEY];var bt=int(span.last)+1;var bb=R.genuine_blessing(old_b,a["--source"],bt);var expired=R.genuine_blessing(old_b,a["--source"],int(span.end))
	if not ck(bb.ok and bb.active and bb.uid==span.uid and expired.ok and not expired.active,"actual previously consumed original blessing receipt valid within its exact span, false when expired"):print(bb,expired);done();return
	var bp=old_b.duplicate(true);e=enter(bp,bt,attempt_cfg);if not ck(e.ok,"authored blessing account admission candidate, real identity unchanged"):done();return
	bp.assign(e.profile);bp.assign(begin(bp,bt,attempt_cfg,"fixture-blessed").profile)
	var fake={"ok":true,"active":true,"uid":"","end":0};ck(not S.attempt_quote(bp,bt,attempt_cfg,"fixture-blessed",fake).ok,"true flag without receipt is not an extra quota")
	for i in 15:
		var r=capture(bp,bt+i,attempt_cfg,"fixture-blessed",bb,false)
		if not ck(r.ok,"exact normal plus real historical blessing allowance fixture attempt %d"%(i+1)):print(r);done();return
		bp.assign(r.profile)
	ck(S.state(bp).visit.attempts==15 and not S.attempt_quote(bp,bt+15,attempt_cfg,"fixture-blessed",bb).ok,"ordinary10 + real blessing5, no 16th or phantom successes")
	ck(FileAccess.get_sha256(a["--role"])==sha and FileAccess.get_sha256(a["--bless"])==bsha,"prior actual character and blessing files byte-identical; no actual player capture or ledger write")
	done()
