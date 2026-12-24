extends RefCounted
## Recovery after an already saved genuine failed formal ascension.
## The original main character is an immutable sealed archive until a
## separately trained level-one body actually earns the configured threshold.
## No original online reincarnation or direct ascension claim.
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Authority=preload("res://game/ascension_authority.gd")
const FirstHeaven=preload("res://game/heaven_ascension_record.gd")
const Later=preload("res://game/heaven_progress_record.gd")
const Gold=preload("res://game/golden_progress_record.gd")
const Safe=preload("res://runtime/local_path.gd")
const Codec=preload("res://runtime/content_db.gd")
const Pool=preload("res://game/source_encounters.gd")
const Book=preload("res://rules/rule_book.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const KEY="local_rebirth_v1"
const BASE="res://rules/local_rebirth.json"
const OVER="user://local_rebirth.local.json"
const SCHEMA="kx.local-rebirth/1"
const KEYS={"earth":Authority.KEY,"heaven":FirstHeaven.KEY,"heaven_later":Later.CURRENT,"golden":Gold.CURRENT}
const TYPES=["earth","heaven","heaven_later","golden"]
const ENEMY_STATS=["hp","mp","atk","def","spd"]
const GROWTH_STATS=["hp","atk","def","spd"]
const MAX_HISTORY=100
const MAX_WINS=512
const MAX_TIME=4102444800
var root=""
var cfg={}
var active_ticket={}
var sim
var expected_foes=[]
var body_pins={}
var settled=false
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func valid_policy(p)->bool:
	if not p is Dictionary or p.size()!=15 or p.get("schema")!="kx.local-rebirth-policy/1" or not p.get("enabled") is bool or not p.get("allow_local") is bool or not Role._exact_int(p.get("target_level"),2,130) or not Role._exact_int(p.get("xp_per_level"),1,1000) or not Role._exact_int(p.get("xp_per_win"),1,10000):return false
	if (int(p.target_level)-1)*int(p.xp_per_level)>MAX_WINS*int(p.xp_per_win):return false
	for key in ENEMY_STATS:
		if not Role._exact_int(p.get("foe_"+key),1,100000):return false
	for key in GROWTH_STATS:
		if not Role._exact_int(p.get("hero_"+key+"_per_level"),0,100):return false
	return true
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not valid_policy(p):return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var add=JSON.parse_string(f.get_as_text())
		if not add is Dictionary:return {}
		for key in add:
			if not p.has(key) or key=="schema":return {}
			p[key]=add[key]
	return p if valid_policy(p) else {}
static func canonical(v):
	if v is Dictionary:
		var d={}
		for k in v:d[k]=canonical(v[k])
		return d
	if v is Array:
		var a=[]
		for e in v:a.append(canonical(e))
		return a
	if v is float and is_finite(v) and floor(v)==v and absf(v)<=9007199254740991.0:return int(v)
	return v
static func digest(v)->String:return JSON.stringify(canonical(v),"",true,true).sha256_text()
static func frozen_hash(p:Dictionary)->String:
	var copy=p.duplicate(true);copy.erase(KEY);return digest(copy)
static func locked(p:Dictionary)->bool:
	if not p.has(KEY):return false
	var q=p[KEY]
	return not q is Dictionary or not q.get("active") is Dictionary or not q.active.is_empty()
static func source_info(base:String,r:int)->Dictionary:
	var grade=Authority.row_grade(base,r)
	if grade.is_empty():return {}
	var god=Safe.file(base,"ini/GodLevelType.dat");var strres=Safe.file(base,"ini/StrRes.ini")
	if god=="" or strres=="" or FileAccess.get_size(god)>65536 or FileAccess.get_size(strres)>8*1024*1024:return {}
	var raw=FileAccess.get_file_as_bytes(god);var info=FileAccess.get_file_as_bytes(strres)
	var codec=Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var lines=codec._decode(raw,codec._utf8_probe(raw)).split("\n",false)
	if lines.is_empty() or not lines[0].contains("hinder_type realize_level"):return {}
	var line=[]
	for l in lines:
		var a=l.strip_edges().split("\t",true)
		if not a.is_empty() and a[0]==str(r):
			if not line.is_empty() or a.size()<20:return {}
			line=a
	if line.size()<20 or line[7]!="70" or FileAccess.get_sha256(god)!=grade.sha:return {}
	var texts=codec._decode(info,codec._utf8_probe(info))
	if not texts.contains("190234=") or not texts.contains("历练期间获得的一切（等级、装备、金钱、灵石、幻兽等等），均会失去") or not texts.contains("110099=您当前处于兵解转世状态") or not texts.contains("161041=") or not texts.contains("205647=您处于兵解状态，无法腾云驾雾") or not texts.contains("215081=兵解时无法进行传送"):return {}
	return {"grade":r,"rank_sha":grade.sha,"text_sha":FileAccess.get_sha256(strres),"realize_hint":int(line[7])}
static func failure(p:Dictionary,base:String="")->Dictionary:
	if Role.opening_mode(p)!="adventure" or Yuan.owner(p).is_empty() or Breeder.active(p):return no("仅实际正式本人，且不能在保育状态进入。")
	var first=Authority.status(p)
	if not first.ok:return first
	var kind="";var target=0;var old_rank=0;var rec={}
	if first.phase=="failed":
		kind="earth";target=11;rec=first.record
	else:
		var rank=Authority.effective_status(p,base)
		if not rank.ok:return no("没有真失败，或原仙阶来源不能核。")
		old_rank=int(rank.rank)
		if rank.get("heaven",{}).get("phase")=="failed":kind="heaven";target=21;rec=rank.heaven
		elif rank.get("heaven_stage",{}).get("phase")=="failed":kind="heaven_later";rec=rank.heaven_stage;target=int(rec.target)
		elif rank.get("golden_stage",{}).get("phase")=="failed":kind="golden";rec=rank.golden_stage;target=int(rec.target)
	if kind=="" or not KEYS.has(kind) or digest(p.get(KEYS[kind],{}))!=digest(rec) or rec.get("waves",[]).is_empty() or rec.waves.back().get("result")!="lose":return no("没有同一真实已保存正式天劫失败。未开战、无奖演武、成功或尚待保存都不适用。")
	var sat=Yuan.status(p)
	if not sat.ok or not sat.exists:return no("真实前世元婴身份不能核；不封存。")
	var proof=source_info(base,target) if base!="" else {}
	var sha=str(rec.get("source_sha",rec.get("rank_sha","")))
	if not Authority.valid_sha(sha) or base!="" and (proof.is_empty() or proof.rank_sha!=sha):return no("失败原仙阶资料版本或历练原证不符；保留原档。")
	return {"ok":true,"kind":kind,"key":KEYS[kind],"target":target,"old_rank":old_rank,"record":rec.duplicate(true),"uid":digest([kind,rec]),"source":proof}
static func advance(level:int,xp:int,policy:Dictionary)->Dictionary:
	if not valid_policy(policy) or level<1 or level>=int(policy.target_level) or xp<0 or xp>=int(policy.xp_per_level):return {}
	var cap=int(policy.target_level);var each=int(policy.xp_per_level);var gain=int(policy.xp_per_win);var combined=xp+gain
	@warning_ignore("integer_division")
	var up=mini(cap-level,combined/each)
	var after_level=level+up;var after_xp=0 if after_level==cap else combined-up*each
	return {"level":after_level,"xp":after_xp,"accepted":((after_level-level)*each+after_xp-xp)}
static func ticket(uid:String,r:Dictionary)->String:
	var bare=r.duplicate(true);bare.erase("ticket");return digest([uid,bare])
static func _failed_shape(a:Dictionary,owner:Dictionary)->bool:
	var rec=a.get("failed_record")
	if not rec is Dictionary or not KEYS.has(a.get("kind")) or a.get("key")!=KEYS[a.kind] or not Yuan.owner_matches(rec.get("owner"),owner) or rec.get("phase")!="failed" or not rec.get("waves") is Array or rec.waves.is_empty() or rec.waves.size()>9 or a.get("failure_uid")!=digest([a.kind,rec,int(a.serial)]):return false
	var source=a.get("source")
	if not source is Dictionary or source.size()!=4 or not Authority.valid_sha(source.get("rank_sha")) or not Authority.valid_sha(source.get("text_sha")) or source.get("realize_hint")!=70 or source.get("grade")!=a.get("target"):return false
	if source.rank_sha!=rec.get("source_sha",rec.get("rank_sha","")):return false
	if a.kind=="earth":
		if a.target!=11 or a.old_rank!=0 or rec.get("rank")!=0:return false
		for i in rec.waves.size():
			var w=rec.waves[i]
			if not w is Dictionary or w.size()!=5 or w.get("index")!=i+1 or w.get("enemy_count")!=Authority.slot_count(i) or w.get("lightning_pct")!=Authority.Source.LIGHTNING[i] or w.get("result")!=("lose" if i==rec.waves.size()-1 else "win") or not Role._exact_int(w.get("actual_lightning_loss"),0,4000000000):return false
	else:
		if rec.get("target")!=a.target or not rec.get("consumed") is bool or not rec.consumed or not rec.get("purchase") is Dictionary or not FirstHeaven.hash_ok(rec.purchase.get("uid")) or not rec.get("policy") is Dictionary or rec.policy.get("retry_on_defeat")!=false:return false
		if not (Gold.valid_policy(rec.policy) if a.kind=="golden" else FirstHeaven.valid_policy(rec.policy)):return false
		if (a.kind=="heaven" and (a.target!=21 or a.old_rank!=19)) or (a.kind=="heaven_later" and (not int(a.target) in range(22,30) or a.old_rank!=int(a.target)-1)) or (a.kind=="golden" and (not int(a.target) in range(31,37) or a.old_rank!=(29 if int(a.target)==31 else int(a.target)-1))):return false
		for i in rec.waves.size():
			if not FirstHeaven._wave(rec.waves[i],i,rec,i<rec.waves.size()-1,Gold.TICKET_PREFIX if a.kind=="golden" else "local-heaven/"):return false
	return true
static func _receipt_ok(r,active:Dictionary,seq:int,level:int,xp:int,last:int,seen:Dictionary)->bool:
	if not r is Dictionary or r.size()!=12 or r.get("seq")!=seq or not Role._exact_int(r.get("time"),maxi(last,int(active.started_at)),MAX_TIME) or not r.get("nonce") is String or not Authority.valid_sha(r.nonce) or r.get("ticket")!=ticket(active.failure_uid,r) or seen.has(r.ticket) or r.get("before_level")!=level or r.get("before_xp")!=xp or not Role._exact_int(r.get("rounds"),1,1000000) or not r.get("foes") is Array or r.foes.size()!=2 or r.get("result")!="win":return false
	var prog=advance(level,xp,active.policy)
	if prog.is_empty() or r.get("after_level")!=prog.level or r.get("after_xp")!=prog.xp or r.get("accepted")!=prog.accepted:return false
	var looks={}
	for i in 2:
		var f=r.foes[i]
		if not f is Dictionary or f.size()!=6 or not f.get("monster") is String or not f.monster.is_valid_int() or f.get("seat")!="enemy"+str(i+1) or not f.get("type") is String or not f.type.is_valid_int() or f.type.length()!=6 or not f.get("body") is String or not f.body.begins_with("monster_") or not f.body.trim_prefix("monster_").is_valid_int() or looks.has(f.body) or f.get("max_hp")!=int(active.policy.foe_hp) or f.get("hp")!=0:return false
		looks[f.body]=true
	seen[r.ticket]=true;return true
static func _valid_run(a,owner:Dictionary,completed:bool,uses:Dictionary,serial:int)->bool:
	if not a is Dictionary or a.size()!=(16 if completed else 15) or a.get("serial")!=serial or not KEYS.has(a.get("kind")) or not Role._exact_int(a.get("target"),11,36) or not Role._exact_int(a.get("old_rank"),0,35) or not Authority.valid_sha(a.get("frozen_sha")) or not valid_policy(a.get("policy")) or not a.policy.enabled or not a.policy.allow_local or not Role._exact_int(a.get("started_at"),1,MAX_TIME) or not a.get("battles") is Array or a.battles.size()>MAX_WINS or not Role._exact_int(a.get("level"),1,int(a.policy.target_level)) or not Role._exact_int(a.get("xp"),0,int(a.policy.xp_per_level)-1) or not _failed_shape(a,owner) or uses.has(a.failure_uid) or not Authority.valid_sha(a.get("before_body_sha")):return false
	uses[a.failure_uid]=true
	var lv=1;var xp=0;var last=int(a.started_at);var seen={}
	for i in a.battles.size():
		var r=a.battles[i]
		if not _receipt_ok(r,a,i+1,lv,xp,last,seen):return false
		lv=int(r.after_level);xp=int(r.after_xp);last=int(r.time)
	if lv!=int(a.level) or xp!=int(a.xp):return false
	if completed and (lv!=int(a.policy.target_level) or not Role._exact_int(a.get("restored_at"),last,MAX_TIME)):return false
	return true
static func status(p:Dictionary,base:String="")->Dictionary:
	if not p.has(KEY):return {"ok":true,"active":{},"history":[]}
	var q=p[KEY];var owner=Yuan.owner(p)
	if not q is Dictionary or q.size()!=4 or q.get("schema")!=SCHEMA or not Yuan.owner_matches(q.get("owner"),owner) or not q.get("active") is Dictionary or not q.get("history") is Array or q.history.size()>MAX_HISTORY or q.history.is_empty() and q.active.is_empty():return no("旧兵解记录或真实本人异常，保留原档。")
	var used={}
	for i in q.history.size():
		if not _valid_run(q.history[i],owner,true,used,i+1):return no("历史真实兵解阶段或独立胜票不符；不覆盖。")
	if not q.active.is_empty():
		var a=q.active;var f=failure(p,base)
		if not _valid_run(a,owner,false,used,q.history.size()+1) or not f.ok or digest([f.kind,f.record,int(a.serial)])!=a.failure_uid or a.frozen_sha!=frozen_hash(p) or a.before_body_sha!=digest([p.get("level"),p.get("xp"),p.get("created_role"),p.get("local_yuanying"),p.get("pets"),p.get("equipment_slots"),p.get("equipped")]) or (base!="" and digest(a.source)!=digest(f.source)):return no("前世真实失败、人物同UID或原资料已变化；暂不恢复、不覆盖。")
	return {"ok":true,"active":q.active.duplicate(true),"history":q.history.duplicate(true)}
static func begin_candidate(p:Dictionary,base:String)->Dictionary:
	var cfg_=settings();var st=status(p,base)
	if cfg_.is_empty() or not cfg_.enabled or not cfg_.allow_local:return no("严格默认未开放原完整兵解，只能明确允许本机独立恢复。")
	if not st.ok:return st
	if not st.active.is_empty() or st.history.size()>=MAX_HISTORY:return no("已有唯一当前真实兵解或历史上限，不再开启。")
	var f=failure(p,base)
	if not f.ok:return f
	var next_serial=st.history.size()+1
	var a={"serial":next_serial,"kind":f.kind,"key":f.key,"target":f.target,"old_rank":f.old_rank,"failed_record":f.record,"failure_uid":digest([f.kind,f.record,next_serial]),"source":f.source,"frozen_sha":frozen_hash(p),"before_body_sha":digest([p.get("level"),p.get("xp"),p.get("created_role"),p.get("local_yuanying"),p.get("pets"),p.get("equipment_slots"),p.get("equipped")]),"policy":cfg_.duplicate(true),"started_at":int(Time.get_unix_time_from_system()),"level":1,"xp":0,"battles":[]}
	var after=p.duplicate(true);after[KEY]={"schema":SCHEMA,"owner":Yuan.owner(p),"history":st.history,"active":a}
	return {"ok":true,"profile":after,"message":"保留现有前世档。仅使用本机临时1级历练体；元婴、旧装备、旧宠和已学技能暂不参与。"} if status(after,base).ok else no("独立真实兵解候选未校验，不写。")
static func temporary(p:Dictionary,a:Dictionary)->Dictionary:
	# Old archive is never supplied to the actual temporary battle. This
	# allows the validated underlying old rank to remain intact, unused.
	return {"version":p.get("version",1),"created_role":p.created_role.duplicate(true),"level":int(a.level),"xp":int(a.xp),"gold":0,"pets":{},"inventory":{},"wins":0,"claimed":[],"equipped":"","fusion_grass":0,"fusion_mode":"ordinary"}
func _body_pins(looks:Array)->Dictionary:
	var paths=["ini/monstertype.ini","ini/EudemonType.ini"]
	for look in looks:
		for leaf in ["1.c3","1.dds","100.c3","401.c3","320.c3","330.c3"]:paths.append("c3/monster/"+str(look)+"/"+leaf)
	var pins={}
	for rel in paths:
		var path=Safe.file(root,rel)
		if path=="" or FileAccess.get_size(path)<1:return {}
		var sha=FileAccess.get_sha256(path)
		if not Authority.valid_sha(sha):return {}
		pins[rel]=[path,FileAccess.get_size(path),sha]
	return pins
func begin_battle(base:String,book,p:Dictionary)->Dictionary:
	root=base;cfg=settings();var st=status(p,base)
	if not st.ok or st.active.is_empty() or cfg.is_empty() or not cfg.enabled or not cfg.allow_local or digest(cfg)!=digest(st.active.policy):return no("须同一真实已开启兵解、原资料、冻结本机政策；当前原档未改。")
	var a=st.active
	if int(a.level)>=int(cfg.target_level):return no("已真实完成历练门槛，只能返回确认恢复。")
	var pool=Pool.new();var prepared=pool.load_local(base)
	if not prepared.ok:return prepared
	var selected=[];var looks=[]
	for row in pool.options():
		if row.look in looks or row.get("second_look")!=row.look:continue
		looks.append(row.look);selected.append(row.type_id);pool.rows[row.type_id].practice_skill=""
		if selected.size()==2:break
	if selected.size()!=2:return no("缺实物原身体和动作；不借用其他原敌。")
	body_pins=_body_pins(looks)
	if body_pins.is_empty():return no("缺真实原身体/原外键指纹。")
	for slot in pool._cfg.slot_profiles:
		for k in ENEMY_STATS:slot[k]=int(cfg["foe_"+k])
	var modified=Book.new();book.snapshot_for_battle(modified)
	for u in modified.encounter.units:
		if u.id in ["hero1","hero2"]:
			u.skills=[];modified.encounter.player_auto[u.id]=["attack"]
			for k in GROWTH_STATS:u[k]=int(u[k])+(int(a.level)-1)*int(cfg["hero_"+k+"_per_level"])
	var r=pool.make_battle(modified,temporary(p,a),selected,int(Time.get_unix_time_from_system())%2000000000+int(a.battles.size()))
	if not r.ok:return r
	sim=r.sim;expected_foes=[];settled=false
	if sim.battle_id!="" or sim.units.has("pet1") or sim.units.has("pet2") or not sim.yuan_context.is_empty() or not sim.units.has("hero1") or sim.units.hero1.name!=p.created_role.name:return no("临时本人或旧强化隔离失败，停止。")
	for i in 2:
		var id="enemy"+str(i+1)
		if not sim.units.has(id):return no("已核原双敌未真实进入。")
		var u=sim.units[id]
		if u.source_type!=selected[i] or u.source_appearance!="monster_"+looks[i] or int(u.hp)!=int(cfg.foe_hp):return no("原双敌的明确身体与本机参数不相符。")
		expected_foes.append({"seat":id,"monster":pool.rows[selected[i]].monster_ids[0],"type":u.source_type,"body":u.source_appearance,"max_hp":int(u.max_hp),"hp":0})
	var t=int(Time.get_unix_time_from_system());var nonce=digest([Time.get_ticks_usec(),sim.get_instance_id(),a.failure_uid,a.battles.size()])
	active_ticket={"before_sha":digest(p),"nonce":nonce,"time":t,"seq":a.battles.size()+1}
	return {"ok":true,"sim":sim,"avatars":r.avatars,"level":int(a.level),"xp":int(a.xp)}
func win_candidate(p:Dictionary)->Dictionary:
	if settled or sim==null or sim.result!="win" or sim.battle_id!="" or active_ticket.is_empty() or active_ticket.before_sha!=digest(p) or digest(settings())!=digest(cfg):return no("只有当前实际赢的独立兵解战、同一原档和参数可以保存经验。")
	var st=status(p,root)
	if not st.ok or st.active.is_empty() or digest(st.active.policy)!=digest(cfg):return no("原档已改，实际历练经验未写。")
	var a=st.active;var foes=[]
	var looks=[]
	for f in expected_foes:looks.append(str(f.body).trim_prefix("monster_"))
	if body_pins.is_empty() or _body_pins(looks)!=body_pins:return no("真实原敌身体/外键改变；本场不写经验。")
	for f in expected_foes:
		var u=sim.units.get(f.seat,{})
		if u.is_empty() or u.source_type!=f.type or u.source_appearance!=f.body or int(u.max_hp)!=f.max_hp or u.hp!=0:return no("真实两敌并未都倒下，或原身份改变；不写经验。")
		foes.append(f.duplicate(true))
	if sim.units.values().filter(func(u):return u.side=="enemy").size()!=2:return no("实际敌数变了，不写。")
	var next=advance(int(a.level),int(a.xp),cfg)
	if next.is_empty():return no("已达真实本机门槛。")
	var now=int(Time.get_unix_time_from_system());var last=int(a.started_at) if a.battles.is_empty() else int(a.battles.back().time)
	if now<maxi(last,int(active_ticket.time)):return no("真实时钟倒退，不写经验。")
	if not active_ticket.has("won_at"):active_ticket.won_at=now
	var won=int(active_ticket.won_at)
	if now<won:return no("本次真实胜后时钟倒退，不写。")
	var receipt={"seq":active_ticket.seq,"nonce":active_ticket.nonce,"time":won,"before_level":int(a.level),"before_xp":int(a.xp),"after_level":next.level,"after_xp":next.xp,"accepted":next.accepted,"rounds":int(sim.round_no),"foes":foes,"result":"win"}
	receipt.ticket=ticket(a.failure_uid,receipt)
	a.battles.append(receipt);a.level=next.level;a.xp=next.xp
	var after=p.duplicate(true);after[KEY].active=a
	return {"ok":true,"profile":after,"message":"实际赢一场，临时历练经验+%d；%d级/%d级。前世不增加银两、普通胜或物资。"%[next.accepted,next.level,int(cfg.target_level)]} if status(after,root).ok else no("实际独立胜票未过核，不写。")
static func restore_candidate(p:Dictionary,base:String)->Dictionary:
	var st=status(p,base);var policy=settings()
	if not st.ok:return st
	var a=st.active
	if a.is_empty() or policy.is_empty() or not policy.enabled or not policy.allow_local or digest(policy)!=digest(a.policy) or int(a.level)!=int(a.policy.target_level):return no("只有真实已达到临时历练门槛、相同来源和冻结政策，才允许确认复原。")
	var now=int(Time.get_unix_time_from_system())
	if a.battles.is_empty() or now<int(a.battles.back().time):return no("缺真实胜利或时间倒退，不恢复。")
	var after=p.duplicate(true)
	# Do not mint an ascension. Keep the paid original token/owner/time/UID
	# on upper grades, erase only the original mortal failure gate after
	# archiving its full actual record. Prior true histories remain intact.
	if a.kind=="earth":after.erase(a.key)
	else:
		var prior=a.failed_record.duplicate(true);prior.phase="ready";prior.waves=[];after[a.key]=prior
	a.restored_at=now;after[KEY].history.append(a);after[KEY].active={}
	var authority=Authority.status(after) if a.kind=="earth" else Authority.effective_status(after,base)
	if not authority.ok or int(authority.rank)!=int(a.old_rank) or a.kind=="earth" and authority.phase!="mortal" or not status(after).ok:return no("前世真实身份及原资格校验失败；不恢复。")
	return {"ok":true,"profile":after,"message":"真实回复前世本人，此次旧败已归档；仅恢复可重试的前阶/原已付盘，不授升仙、点数、灵石或材料。"}

static func transition_ok(before:Dictionary,after:Dictionary,base:String)->bool:
	var old=status(before,base);var next=status(after,base);var cfg_=settings()
	if cfg_.is_empty() or not cfg_.enabled or not cfg_.allow_local or not old.ok or not next.ok:return false
	var policy=next.active.get("policy",{}) if locked(after) else old.active.get("policy",{})
	if digest(policy)!=digest(cfg_):return false
	if not locked(before) and locked(after):
		return not next.active.is_empty() and next.active.level==1 and next.active.xp==0 and next.active.battles.is_empty() and digest(old.history)==digest(next.history) and frozen_hash(before)==frozen_hash(after)
	if locked(before) and locked(after):
		if digest(old.history)!=digest(next.history) or frozen_hash(before)!=frozen_hash(after) or old.active.is_empty() or next.active.is_empty():return false
		var a=old.active.duplicate(true);var b=next.active.duplicate(true);var old_wins=a.battles;var new_wins=b.battles
		if new_wins.size()!=old_wins.size()+1 or digest(new_wins.slice(0,old_wins.size()))!=digest(old_wins):return false
		for k in ["level","xp","battles"]:a.erase(k);b.erase(k)
		return digest(a)==digest(b)
	if locked(before) and not locked(after):
		if old.active.is_empty() or int(old.active.level)!=int(old.active.policy.target_level) or next.history.size()!=old.history.size()+1 or digest(next.history.slice(0,old.history.size()))!=digest(old.history):return false
		var last=next.history.back().duplicate(true);last.erase("restored_at")
		if digest(last)!=digest(old.active):return false
		var expected=before.duplicate(true);expected.erase(KEY)
		if old.active.kind=="earth":expected.erase(old.active.key)
		else:
			var prior=old.active.failed_record.duplicate(true);prior.phase="ready";prior.waves=[];expected[old.active.key]=prior
		return digest(expected)==frozen_hash(after)
	return false
