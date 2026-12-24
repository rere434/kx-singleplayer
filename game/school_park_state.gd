extends RefCounted
## Actual local admission, deterministic encounter tickets, and persistent
## native-capture receipts. No generic reward, no automatic pet creation.
const R=preload("res://game/school_park_rules.gd")
const KEY=R.KEY
const Q={1:["3791","3831","3796"],2:["3792","3832","3797"],3:["3793","3833","3798"],4:["3794","3834","3799"],5:["3795","3835","3800"],6:["5536","5537","5538"]}
const AMAX=120000
static func n(x,lo:int=0,hi:int=R.Rest.MAX_TIME)->bool:return R.n(x,lo,hi)
static func blank_tutorial()->Dictionary:return {"phase":0,"uid":"","stamp":"","paid":{},"catch_base":0,"witness":""}
static func blank(p:Dictionary)->Dictionary:
	return {"v":1,"owner":R.Rest.owner(p),"school":R.school(p),"last":0,"day":-1,"visit":{},"history":{},"catches":{},"tutorial":blank_tutorial()}
static func day(t:int)->int:return floori(float(t)/86400.)
static func battle_seed(v:Dictionary,num:int)->int:return int(JSON.stringify([v.uid,v.domain,num,"local park seed"]).sha256_text().left(7).hex_to_int())+1
static func ticket(v:Dictionary,number:int,id:String,seed:int,found:bool)->String:return JSON.stringify([v.uid,v.domain,number,id,seed,found],"",true).sha256_text()
static func capture_receipt(v:Dictionary,s:int)->String:return "school-park:"+v.domain+":"+v.battle.ticket+":"+R.PARK[s][4]
static func expected_uid(owner:String,receipt:String,key:String,sid:String)->String:return "caught-"+JSON.stringify([owner,receipt,key,"local_school_park",sid]).sha256_text()
static func binding(v:Dictionary,s:int)->String:return JSON.stringify([v.ground,v.media,R.PARK[s][4],R.PARK[s][7]],"",true).sha256_text()
static func battle_valid(b,v:Dictionary)->bool:
	if not b is Dictionary:return false
	if int(v.battles)==0:return b.is_empty()
	if b.size()!=9 or not n(b.get("number"),int(v.battles),int(v.battles)) or not b.get("id") is String or b.id.is_empty() or b.id.length()>200 or not b.get("native") is bool or not n(b.get("at"),int(v.entered),R.Rest.MAX_TIME) or not n(b.get("seed"),battle_seed(v,int(b.number)),battle_seed(v,int(b.number))) or b.get("ticket")!=ticket(v,int(b.number),b.id,int(b.seed),b.native) or not n(b.get("attempts"),0,int(v.attempts)) or b.get("finished") not in ["","win","loss","left","abandoned"] or not b.get("caught") is String:return false
	if b.native:
		if int(v.seen)<1 or int(v.dry)!=0:return false
		if b.caught!="" and (not b.caught.begins_with("caught-") or not R.hex(b.caught.substr(7)) or int(b.attempts)<1 or int(v.successes)<1):return false
	else:
		if int(v.dry)<1 or int(b.attempts)!=0 or b.caught!="":return false
	return true
static func visit_valid(v,d:int,s:int,last:int,closed:bool)->bool:
	if not v is Dictionary or v.size()!=13 or not R.hex(v.get("uid")) or v.get("domain")!=R.park_domain(s) or not R.hex(v.get("ground")) or not R.hex(v.get("media")) or R.valid_policy(v.get("policy")).is_empty() or not n(v.get("entered"),1,last) or day(int(v.entered))!=d or not n(v.get("closed"),0,last) or (closed and int(v.closed)==0) or (int(v.closed)>0 and int(v.closed)<int(v.entered)):return false
	if not n(v.get("battles"),0,R.MAX_BATTLES) or not n(v.get("seen"),0,int(v.battles)) or not n(v.get("dry"),0,mini(R.PITY-1,int(v.battles)-int(v.seen))) or not n(v.get("attempts"),0,AMAX) or not n(v.get("successes"),0,mini(R.NATIVE_LIMIT+R.BLESSED_EXTRA,int(v.attempts))) or not battle_valid(v.get("battle"),v):return false
	if int(v.battles)==0 and (int(v.attempts)!=0 or int(v.successes)!=0):return false
	if int(v.battles)>0 and (int(v.battle.at)>last or day(int(v.battle.at))!=d or (int(v.closed)>0 and (v.battle.finished=="" or int(v.closed)<int(v.battle.at)))):return false
	return true
static func grant_id(owner:String,t:Dictionary,id:String)->String:return JSON.stringify([owner,t.uid,id,"school park tutorial"]).sha256_text()
static func tutorial_valid(t,owner:String,s:int,catches:Dictionary)->bool:
	if not t is Dictionary or t.size()!=6 or not n(t.get("phase"),0,6) or not t.get("paid") is Dictionary or not n(t.get("catch_base"),0,catches.size()) or not t.get("witness") is String:return false
	var phase=int(t.phase)
	if phase==0:return t.get("uid")=="" and t.get("stamp")=="" and t.paid.is_empty() and int(t.catch_base)==0 and t.witness==""
	# Two conflicting source endpoints deliberately do not support original awards.
	if s in [2,3] or not R.hex(t.get("uid")) or not R.hex(t.get("stamp")) or t.paid.size()!=(0 if phase<2 else (1 if phase<4 else (2 if phase<6 else 3))):return false
	if phase<3 and t.catch_base!=0:return false
	if phase<4 and t.witness!="":return false
	if phase>=4:
		var found=false
		for rec in catches.values():
			if rec.uid==t.witness and int(rec.seq)>int(t.catch_base):found=true
		if not found:return false
	for id in t.paid:
		var index=Q[s].find(id);var r=t.paid[id];var orig=3600 if index<2 else 1500;var gold=3000 if index==2 else 0
		if index<0 or index>=t.paid.size() or not r is Dictionary or r.size()!=8 or r.get("id")!=id or r.get("uid")!=grant_id(owner,t,id) or not n(r.get("original_xp"),orig,orig) or not n(r.get("original_gold"),gold,gold) or not n(r.get("xp_divisor"),1,100000) or not n(r.get("silver_divisor"),1,100000) or not n(r.get("xp"),0,floori(float(orig)/int(r.xp_divisor))) or not n(r.get("silver"),floori(float(gold)/int(r.silver_divisor)),floori(float(gold)/int(r.silver_divisor))):return false
	return true
static func capture_valid(rec,seq:int,v:Dictionary,d:int,s:int,owner:String,last:int)->bool:
	var q=R.PARK[s]
	if not rec is Dictionary or rec.size()!=22 or not n(rec.get("seq"),seq,seq) or not n(rec.get("day"),d,d) or rec.get("visit")!=v.uid or rec.get("domain")!=v.domain or rec.get("species")!=q[4] or rec.get("monster")!=q[7] or rec.get("variant")!="local_native_ordinary" or rec.get("proof")!=binding(v,s) or not n(rec.get("at"),int(v.entered),last) or day(int(rec.at))!=d or not n(rec.get("battle_no"),1,int(v.battles)) or not rec.get("battle_id") is String or rec.battle_id.is_empty() or rec.battle_id.length()>200:return false
	var t=ticket(v,int(rec.battle_no),rec.battle_id,battle_seed(v,int(rec.battle_no)),true)
	if rec.get("ticket")!=t or rec.get("receipt")!="school-park:"+v.domain+":"+t+":"+q[4] or not rec.get("key") is String or not rec.key.begins_with("captured_"):return false
	var k=rec.key.trim_prefix("captured_")
	if not k.is_valid_int() or str(int(k))!=k or not n(int(k),1,2147483000) or rec.get("uid")!=expected_uid(owner,rec.receipt,rec.key,q[4]) or rec.get("mode")!=v.policy.quota_mode or not n(rec.get("attempt_no"),1,int(v.attempts)) or not n(rec.get("success_no"),1,int(v.successes)) or not n(rec.get("normal"),int(v.policy.normal_limit),int(v.policy.normal_limit)) or not n(rec.get("extra"),0,int(v.policy.blessed_extra)) or int(rec.extra) not in [0,int(v.policy.blessed_extra)]:return false
	if int(rec.extra)>0:
		if not R.hex(rec.get("bless_uid")) or not n(rec.get("bless_end"),int(rec.at)+1,R.Rest.MAX_TIME):return false
	elif rec.get("bless_uid")!="" or rec.get("bless_end")!=0:return false
	var used=int(rec.success_no) if rec.mode=="success" else int(rec.attempt_no)
	return used<=int(rec.normal)+int(rec.extra)
static func state(p:Dictionary)->Dictionary:
	var s=R.school(p);var owner=R.Rest.owner(p)
	if not R.PARK.has(s) or owner=="" or R.Role.opening_mode(p)!="adventure":return {}
	if not p.has(KEY):
		for c in [p.get("pets",{}),p.get("capture",{}).get("cages",{}) if p.get("capture",{}) is Dictionary else {}]:
			if not c is Dictionary:return {}
			for v in c.values():
				if v is Dictionary and v.get("pet",v) is Dictionary and v.get("pet",v).get("origin")=="local_school_park":return {}
		return blank(p)
	var d=p[KEY]
	if not d is Dictionary or d.size()!=9 or not n(d.get("v"),1,1) or d.get("owner")!=owner or not n(d.get("school"),s,s) or not n(d.get("last")) or not n(d.get("day"),-1,50000) or not d.get("history") is Dictionary or d.history.size()>4096 or not d.get("catches") is Dictionary or d.catches.size()>R.MAX_CATCHES or not d.get("visit") is Dictionary:return {}
	if int(d.day)==-1:
		if not d.visit.is_empty() or not d.history.is_empty() or not d.catches.is_empty():return {}
	else:
		if not visit_valid(d.visit,int(d.day),s,int(d.last),false):return {}
	var by_visit={};var all={};var totals=0
	if not d.visit.is_empty():
		all[str(int(d.day))]=d.visit;by_visit[d.visit.uid]=true;totals=int(d.visit.successes)
	for k in d.history:
		if not k is String or not k.is_valid_int() or str(int(k))!=k or not n(int(k),0,int(d.day)-1) or not visit_valid(d.history[k],int(k),s,int(d.last),true) or by_visit.has(d.history[k].uid):return {}
		var v=d.history[k];all[k]=v;by_visit[v.uid]=true;totals+=int(v.successes)
	if totals!=d.catches.size():return {}
	var keys={};var uids={};var per={};var capture_tickets={};var last_attempt={};var seen_rec={}
	for i in range(1,d.catches.size()+1):
		var rec=d.catches.get(str(i),{})
		if not rec is Dictionary or not n(rec.get("day"),0,int(d.day)):return {}
		var v=all.get(str(int(rec.day)),{})
		if v.is_empty() or not capture_valid(rec,i,v,int(rec.day),s,owner,int(d.last)) or keys.has(rec.key) or uids.has(rec.uid) or capture_tickets.has(rec.ticket):return {}
		var prev=last_attempt.get(v.uid,0);var count=int(per.get(v.uid,0))+1
		if rec.attempt_no<=prev or rec.success_no!=count:return {}
		per[v.uid]=count;last_attempt[v.uid]=int(rec.attempt_no);keys[rec.key]=rec.uid;uids[rec.uid]=true;capture_tickets[rec.ticket]=true;seen_rec[rec.ticket]=rec
	for v in all.values():
		if int(per.get(v.uid,0))!=int(v.successes):return {}
		if not v.battle.is_empty() and v.battle.caught!="":
			var rec=seen_rec.get(v.battle.ticket,{})
			if rec.get("uid")!=v.battle.caught:return {}
	if not tutorial_valid(d.get("tutorial"),owner,s,d.catches):return {}
	# Existing native-school bodies in ordinary roster/cages must have their
	# actual same-owner record. A legitimately transferred or fused old body
	# may be absent; its history is retained without recreating the pet.
	for c in [p.get("pets",{}),p.get("capture",{}).get("cages",{}) if p.get("capture",{}) is Dictionary else {}]:
		if not c is Dictionary:return {}
		for key in c:
			var pet=c[key].get("pet",c[key]) if c[key] is Dictionary else {}
			if pet.get("origin")=="local_school_park" and (not keys.has(key) or pet.get("birth6",{}).get("uid")!=keys[key] or not pet_shape(pet,key,s)):return {}
	return d
static func pet_shape(pet:Dictionary,key:String,s:int)->bool:
	if not R.PARK.has(s):return false
	var q=R.PARK[s];var b=pet.get("birth6",{});var a=b.get("acquired",{}) if b is Dictionary else {};var f=str(a.get("receipt","")).split(":",true)
	return pet.get("origin")=="local_school_park" and pet.get("type_id")==q[4] and pet.get("name")==q[5] and pet.get("avatar")=="monster_"+q[6] and pet.get("manifested_variant")=="local_native_ordinary" and a.get("route")=="local_school_park" and a.get("monster_id")==q[7] and a.get("type_id")==q[4] and a.get("avatar")==pet.avatar and f.size()==4 and f[0]=="school-park" and f[1]==q[1] and R.hex(f[2]) and f[3]==q[4] and str(b.get("uid","")).begins_with("caught-") and key.begins_with("captured_")
static func owns(p:Dictionary,pet:Dictionary,key:String)->bool:
	var d=state(p);if d.is_empty() or not pet_shape(pet,key,int(d.school)):return false
	for rec in d.catches.values():
		if rec.key==key:return rec.uid==pet.birth6.uid and rec.receipt==pet.birth6.acquired.receipt
	return false
static func active(p:Dictionary)->bool:
	if not p.has(KEY):return false
	var d=state(p)
	return d.is_empty() or (not d.visit.is_empty() and int(d.visit.closed)==0)
static func allowed_world(p:Dictionary,domain:String,map:String)->bool:
	var d=state(p)
	return not d.is_empty() and not d.visit.is_empty() and int(d.visit.closed)==0 and domain==d.visit.domain and map==R.PARK[int(d.school)][2]
static func entry(p:Dictionary,ground:String,media:String,t:int,cfg:Dictionary)->Dictionary:
	var d=state(p)
	if d.is_empty() or R.valid_policy(cfg).is_empty() or not cfg.get("enabled",false) or not cfg.get("local_visit_enabled",false) or not R.hex(ground) or not R.hex(media) or not n(p.get("level"),int(cfg.get("min_visit_level",301)),1000000) or not n(t,maxi(1,int(d.last)),R.Rest.MAX_TIME) or day(t)<=int(d.day) or active(p) or d.history.size()>=4096:return R.no("本人后山日票、原图/原生模型证据或等级条件未核；每日仅一次，不重开。")
	var c=p.duplicate(true);var v=d.duplicate(true)
	if int(v.day)>=0:v.history[str(int(v.day))]=v.visit
	v.day=day(t);v.last=t;v.visit={"uid":Crypto.new().generate_random_bytes(32).hex_encode(),"domain":R.park_domain(int(v.school)),"ground":ground,"media":media,"policy":R.valid_policy(cfg),"entered":t,"closed":0,"battles":0,"seen":0,"dry":0,"attempts":0,"successes":0,"battle":{}}
	c[KEY]=v
	return {"ok":true,"profile":c} if not state(c).is_empty() else R.no("后山入园候选账不守恒。")
static func exit_(p:Dictionary,t:int)->Dictionary:
	var d=state(p)
	if d.is_empty() or not active(p) or not n(t,maxi(1,int(d.last)),R.Rest.MAX_TIME):return R.no("后山返程资格/时间失效，原票保留。")
	var c=p.duplicate(true);var v=d.duplicate(true);v.last=t;v.visit.closed=t
	if not v.visit.battle.is_empty() and v.visit.battle.finished=="":v.visit.battle.finished="left"
	c[KEY]=v
	return {"ok":true,"profile":c} if not state(c).is_empty() else R.no("后山返程候选账不守恒。")
static func plan(p:Dictionary,t:int,cfg:Dictionary)->Dictionary:
	var d=state(p)
	if d.is_empty() or not active(p) or not cfg.get("enabled",false) or not cfg.get("local_visit_enabled",false) or not n(t,maxi(1,int(d.last)),R.Rest.MAX_TIME) or day(t)!=int(d.day) or int(d.visit.battles)>=R.MAX_BATTLES:return R.no("后山访问关闭、跨日或本机记录到上限；请向护宠师返校。")
	var v=d.visit;var seq=int(v.battles)+1;var seed=battle_seed(v,seq);var rng=RandomNumberGenerator.new();rng.seed=seed
	var frozen=v.policy
	var found=frozen.encounter_mode=="native_only" or int(v.dry)>=R.PITY-1 or rng.randi_range(0,9999)<int(frozen.native_bp)
	return {"ok":true,"number":seq,"seed":seed,"native":found,"steps":rng.randi_range(int(frozen.walk_steps_min),int(frozen.walk_steps_max)),"visit":v.uid,"domain":v.domain,"ground":v.ground,"media":v.media}
static func begin_battle(p:Dictionary,t:int,cfg:Dictionary,expected:Dictionary,actual_id:String)->Dictionary:
	var q=plan(p,t,cfg)
	if not q.ok or q!=expected or actual_id=="" or actual_id.length()>200:return R.no("本机遭遇日票已变化；不重复抽取。")
	var c=p.duplicate(true);var d=state(c).duplicate(true);var v=d.visit;var tkt=ticket(v,int(q.number),actual_id,int(q.seed),q.native)
	v.battles=q.number;v.seen=int(v.seen)+(1 if q.native else 0);v.dry=0 if q.native else int(v.dry)+1
	v.battle={"number":q.number,"id":actual_id,"ticket":tkt,"at":t,"seed":q.seed,"native":q.native,"attempts":0,"caught":"","finished":""};d.last=t;c[KEY]=d
	return {"ok":true,"profile":c,"ticket":tkt,"native":q.native} if not state(c).is_empty() else R.no("已触发战／保底候选账无效。")
static func finish(p:Dictionary,t:int,battle:String,result:String)->Dictionary:
	var d=state(p)
	if d.is_empty() or not active(p) or d.visit.battle.is_empty() or d.visit.battle.id!=battle or result not in ["win","loss","left","abandoned"] or not n(t,maxi(1,int(d.last)),R.Rest.MAX_TIME):return R.no("后山战票已变化，未结算。")
	if d.visit.battle.finished!="":return {"ok":true,"profile":p.duplicate(true),"unchanged":true} if d.visit.battle.finished==result else R.no("后山这次战票已封。")
	var c=p.duplicate(true);var r=d.duplicate(true);r.visit.battle.finished=result;r.last=t;c[KEY]=r
	return {"ok":true,"profile":c}
static func attempt_quote(p:Dictionary,t:int,cfg:Dictionary,battle:String,bless:Dictionary)->Dictionary:
	var d=state(p)
	if d.is_empty() or not active(p) or not cfg.get("enabled",false) or not n(t,maxi(1,int(d.last)),R.Rest.MAX_TIME) or day(t)!=int(d.day) or d.visit.battle.is_empty() or d.visit.battle.id!=battle or d.visit.battle.finished!="" or not d.visit.battle.native or d.visit.battle.caught!="" or not bless.get("ok",false):return R.no("当前不是本人实际且未结束的后山原生遭遇，或原祝福来源未核。")
	if not bless.get("active") is bool:return R.no("无法核实原祝福状态。")
	var frozen=d.visit.policy;var extra=int(frozen.blessed_extra) if bless.active else 0
	if extra>0 and (not R.hex(bless.get("uid")) or not n(bless.get("end"),t+1,R.Rest.MAX_TIME)):return R.no("神之祝福真实有效证明不足。")
	var normal=int(frozen.normal_limit);var cap=normal+extra;var used=int(d.visit.successes if frozen.quota_mode=="success" else d.visit.attempts)
	if used>=cap or int(d.visit.attempts)>=AMAX or d.catches.size()>=R.MAX_CATCHES:return R.no("当日本机实际捕捉额度已用完（或本地收据容量满）。请走回护宠师。")
	return {"ok":true,"ticket":d.visit.battle.ticket,"receipt":capture_receipt(d.visit,int(d.school)),"mode":frozen.quota_mode,"limit":cap,"normal":normal,"extra":extra,"used":used,"bless_uid":str(bless.uid) if extra>0 else "","bless_end":int(bless.end) if extra>0 else 0,"seq":d.catches.size()+1,"time":t}
static func stage_attempt(before:Dictionary,candidate:Dictionary,t:int,cfg:Dictionary,battle:String,bless:Dictionary,quoted:Dictionary,captured_key:String="")->Dictionary:
	var q=attempt_quote(before,t,cfg,battle,bless);if not q.ok or q!=quoted:return R.no("实际捕捉票、次数或祝福变动，未计数。")
	var d=state(before).duplicate(true);var v=d.visit;var s=int(d.school);var passed=captured_key!=""
	# Failure may consume a legal attempt but cannot create any pet. Success is
	# bound to a candidate cage already built by the real acquisition issuer.
	if not candidate.get("capture",{}) is Dictionary or not candidate.get("capture",{}).get("cages",{}) is Dictionary:return R.no("实际牢笼候选记录异常。")
	var a=before.duplicate(true);var b=candidate.duplicate(true)
	for key in ["capture","local_pet_journal"]:a.erase(key);b.erase(key)
	if not preload("res://quests/bamboo_trial/trial.gd").same_data(a,b):return R.no("捕捉候选不得同时改变其他人物资产。")
	v.attempts=int(v.attempts)+1;v.battle.attempts=int(v.battle.attempts)+1;d.last=t
	var prior_cage=before.get("capture",{"version":1,"serial":0,"cages":{}});var now_cage=candidate.get("capture",{"version":1,"serial":0,"cages":{}})
	if now_cage.get("version")!=1 or prior_cage.get("version")!=1 or not n(now_cage.get("serial"),0,2147483000) or not n(prior_cage.get("serial"),0,2147483000):return R.no("牢笼序号无效。")
	if passed:
		var old_cages=now_cage.cages.duplicate(true);old_cages.erase(captured_key)
		if not preload("res://quests/bamboo_trial/trial.gd").same_data(old_cages,prior_cage.cages) or int(now_cage.serial)<=int(prior_cage.serial) or captured_key!="captured_"+str(int(now_cage.serial)):return R.no("只能一次新增一个真实笼位。")
		var cage=candidate.capture.cages.get(captured_key,{});var pet=cage.get("pet",{}) if cage is Dictionary else {};var uid=expected_uid(d.owner,q.receipt,captured_key,R.PARK[s][4])
		if not pet_shape(pet,captured_key,s) or pet.birth6.uid!=uid or pet.birth6.acquired.receipt!=q.receipt or cage.get("battle_id")!=q.receipt or before.get("capture",{}).get("cages",{}).has(captured_key) or before.pets.has(captured_key):return R.no("没有本人新真实出生/入笼收据；不记捕获。")
		v.successes=int(v.successes)+1;v.battle.caught=uid
		d.catches[str(q.seq)]={"seq":q.seq,"day":d.day,"visit":v.uid,"domain":v.domain,"species":R.PARK[s][4],"monster":R.PARK[s][7],"proof":binding(v,s),"at":t,"battle_no":v.battle.number,"battle_id":v.battle.id,"ticket":v.battle.ticket,"receipt":q.receipt,"key":captured_key,"uid":uid,"mode":q.mode,"attempt_no":v.attempts,"success_no":v.successes,"normal":q.normal,"extra":q.extra,"bless_uid":q.bless_uid,"bless_end":q.bless_end,"variant":"local_native_ordinary"}
	else:
		if not preload("res://quests/bamboo_trial/trial.gd").same_data(now_cage,prior_cage) or not preload("res://quests/bamboo_trial/trial.gd").same_data(before.get("local_pet_journal",{}),candidate.get("local_pet_journal",{})):return R.no("未成功时不得生成幻兽或修改名册。")
	var c=candidate.duplicate(true);c[KEY]=d
	return {"ok":true,"profile":c,"caught":passed} if not state(c).is_empty() else R.no("实际后山候选账、独立日次与出生/入笼未同时守恒。")
static func native_capture_after(d:Dictionary)->String:
	if d.is_empty() or int(d.tutorial.phase)<3:return ""
	for i in range(int(d.tutorial.catch_base)+1,d.catches.size()+1):return str(d.catches[str(i)].uid)
	return ""
