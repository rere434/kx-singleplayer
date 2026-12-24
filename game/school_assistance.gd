extends "res://game/trio_branch_lessons.gd"
## Original main-pet-assisted attack, own shadow strike, and actual
## ordinary victory passives. Never borrow a reserve/unverified pet.
const ShadowOffice=preload("res://game/wangyue_office_assist.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Role=preload("res://game/role_creation.gd")
const PASSIVE=["100708","600001","200082"]
const ACTIVE=["100007","600007","500052"]
const COURSES={1:["100708","100007"],6:["600001","600007"],5:["500052"]}
const FACT={
	"500052":{"name":"暗影噬魂","level":34,"mp":18,"page":1,"pos":5,"pre":"500011","t":"enemy","targets":2,"percent":30,"uTarget":"4","hits":"3","interval":"1800","tokens":["协助攻击2个敌人","攻击力只有原来的30%","10星可以攻击3个单位","80星7个"],"description":"本人支付18MP，仅当前实际在场主将协助攻击；每个目标承受该主将普通攻击30%，二起至七个依真实星级，三原拍不重复伤害。"},
	"100708":{"name":"天机心法","level":25,"mp":0,"page":1,"pos":6,"pre":"100001","t":"passive","targets":0,"percent":2,"uTarget":"10","using":"2","hits":"1","interval":"0","tokens":["被动技能","使用任意剑阵","战斗结束时额外获得2%的经验"],"description":"被动：本场实际施放剑阵后，普通胜利人物经验池额外增加2%。元婴/保育员依既有规则分配，只结算一次。"},
	"100007":{"name":"驭兽术","level":34,"mp":18,"page":1,"pos":5,"pre":"100708","t":"enemy","targets":2,"percent":30,"uTarget":"4","hits":"2","interval":"500","tokens":["召唤幻兽或婴儿一起进攻","攻击力只有原来的30%","10星可以攻击3个单位","80星7个"],"description":"主角支付18MP，当前确切在场主将协助攻击；各目标按主将普通攻击30%计算。目标数依据当前主将实际保存星级。"},
	"600001":{"name":"探云手","level":25,"mp":0,"page":1,"pos":2,"pre":"600005","t":"passive","targets":0,"percent":5,"uTarget":"1","using":"2","hits":"1","interval":"0","tokens":["被动技能","战斗结束时将额外获得5%的金币"],"description":"被动：实际普通胜利银两增加5%，不赋予新物品、不改变任务或演武奖励。"},
	"600007":{"name":"百影之刃","level":38,"mp":18,"page":1,"pos":11,"pre":"600005","t":"enemy","targets":2,"percent":25,"uTarget":"4","hits":"3","interval":"0","tokens":["造成25%伤害","攻击数量根据主将星级而定","10星可以攻击3个单位","80星7个"],"description":"主角支付18MP，自己攻击各目标25%；当场真实主将保存星级决定目标数，未确认主将时不施放。"}
}
const CONFIG="res://rules/school_assistance_policy.json"
const LOCAL="user://school_assistance.local.json"
const REWARD_KEY="school_reward_v1"
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.size()!=5 or p.get("schema")!="kx.school-assistance/1" or not p.get("fees") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="fees" and q.fees is Dictionary:
				for id in q.fees:
					if not FACT.has(id):return {}
					p.fees[id]=q.fees[id]
			elif k in ["enabled","base_targets","reward_rounding"]:p[k]=q[k]
			else:return {}
	if not p.get("enabled") is bool or not Base.uint(p.get("base_targets"),3) or p.base_targets<2 or p.get("reward_rounding") not in ["nearest","floor","ceil"] or p.fees.size()!=FACT.size():return {}
	for id in FACT:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p
func load_assistance(m)->Array:
	error="";status_files=[];status_stamps=[]
	var ids=COURSES.get(m.sid,[]);var proved=[];var errors=[]
	if ids.is_empty():return []
	var p=settings()
	if p.is_empty() or not p.enabled:fail("主将协同/战后被动配置关闭或无效。");return []
	var ready_ids=m.rows.keys()
	for id in ids:
		var fact=FACT[id]
		if not fact.pre in ready_ids:errors.append(id+" 原前置未核验");continue
		var r=load_entry(m,id,fact,p)
		if r.is_empty():errors.append(id+" "+error);continue
		# Passive source text describes victory, not the raw cast stub.
		if id in PASSIVE:
			r.erase("route_proof");r["passive"]=true;r["rounding"]=p.reward_rounding
		else:r["base_targets"]=2 if id=="500052" else int(p.base_targets)
		proved.append(r);ready_ids.append(id)
	error="；".join(errors);return proved

static func record_stars(active:Dictionary,u:Dictionary)->int:
	if active.is_empty() or active.get("deployed",false)!=true or str(active.get("id",""))=="" or active.get("type_id")!=u.get("source_type") or active.id!=u.get("source_pet_id") or str(u.get("source_appearance","")).is_empty() or u.get("auto_template")=="unknown_pet":return -1
	# Named legacy pairs can have no saved avatar; they are the two
	# already source-matched roster templates, not arbitrary fallback bodies.
	var look=str(active.get("avatar",""))
	if look=="":
		var known={"200110":"monster_101","311700":"monster_146"}
		if u.get("auto_template") not in ["pet1","pet2"] or known.get(active.type_id,"")!=u.source_appearance:return -1
	elif look!=u.source_appearance:return -1
	# Read the individual saved star record, not HP/ATK/quality guesses.
	return Star.effective(active)
static func record_uid(active:Dictionary)->String:
	var birth=active.get("birth6")
	return str(birth.uid) if birth is Dictionary and birth.get("schema")=="kx.pet-individual/1" and birth.get("type_id")==active.get("type_id") and birth.get("uid") is String and not birth.uid.is_empty() else ""
static func main_pet(sim)->Dictionary:
	var u=sim.units.get("pet1",{})
	return u if not u.is_empty() and u.hp>0 and u.side=="ally" and str(u.get("source_pet_id",""))!="" and int(u.get("assist_stars",-1))>=0 and str(u.get("source_appearance",""))!="" else {}
static func count(stars:int,base_:int)->int:
	if stars<0:return 0
	var n=base_
	for i in [[10,3],[20,4],[40,5],[60,6],[80,7]]:
		if stars>=i[0]:n=int(i[1])
	return n
static func variant(sim,row:Dictionary)->Dictionary:
	var r=row.duplicate(true);var pet=main_pet(sim)
	r.targets=count(int(pet.assist_stars),int(r.base_targets)) if not pet.is_empty() else 0
	r.description+=" 当前主将%s。" % ("无可核在场活体" if pet.is_empty() else "%s · %d本机星 · 最多%d目标"%[pet.name,pet.assist_stars,r.targets])
	var officer=ShadowOffice.verified_part(sim.units.get(sim.actor,{}),pet,str(r.get("id","")))
	if not officer.is_empty():r.description+=" 御战协攻+%.1f%%（%s）。"%[float(officer.assist_out_bp)/100.,"相对增幅" if officer.assist_mode=="relative" else ("百分比点" if officer.assist_mode=="additive" else "已关闭")]
	return r
static func cast(sim,e:Array,u:Dictionary,id:String,target:String,legal:Array,sk:Dictionary):
	var pet=main_pet(sim);if pet.is_empty():return
	var who=pet if id in ["100007","500052"] else u
	var picks=[target]
	for uid in legal:
		if uid!=target and picks.size()<int(sk.targets):picks.append(uid)
	# Annotate the real emitted cast so source display knows the precise
	# contributing body/contacts rather than any other concurrent damage.
	e[-1].main_pet_id=pet.id;e[-1].main_pet_key=pet.source_pet_id;e[-1].main_pet_uid=str(pet.get("assist_uid",""));e[-1].main_pet_appearance=str(pet.source_appearance);e[-1].main_pet_stars=int(pet.assist_stars);e[-1].target_count=picks.size()
	if id in ["100007","500052"]:e[-1].assist_actor=pet.id
	var officer=ShadowOffice.verified_part(u,pet,id)
	var cast_event:Dictionary=e[-1]
	if not officer.is_empty():
		cast_event.shadow_office={"role":"115","uid":officer.uid,"key":officer.key,"type":officer.type,"stars":officer.stars,"rank":officer.rank,"bp":officer.assist_out_bp,"mode":officer.assist_mode,"hits":[]}
	for uid in picks:
		var v=sim.units[uid]
		var raw=sim._damage(who,v,1.)
		var amount=ShadowOffice.damage(raw,int(sk.percent),officer)
		if not officer.is_empty():cast_event.shadow_office.hits.append({"target":uid,"raw_attack":raw,"base":maxi(1,roundi(raw*.01*int(sk.percent))),"boosted":amount})
		var first=e.size()
		sim._apply(e,who,v,id,amount)
		# This metadata accompanies the actual selected target's single real
		# damage/defeat receipt, not a second impact or synthetic event.
		if id=="500052":
			for index in range(first,e.size()):
				var hit=e[index]
				if hit.get("skill")==id and hit.get("actor")==pet.id and hit.get("target")==uid and hit.get("kind") in ["damage","defeat"]:
					hit.merge({"rank":int(sk.get("rank",1)),"source_id":pet.id,"source_body":pet.source_appearance,"source_pet_key":pet.source_pet_id,"source_pet_uid":str(pet.get("assist_uid","")),"target_body":v.source_appearance},true)
static func add_percent(amount:int,pct:int,mode:String)->int:
	var delta=float(amount)*pct*.01
	return floori(delta) if mode=="floor" else ceili(delta) if mode=="ceil" else roundi(delta)
static func healer_synergy_pct(stars:int)->int:
	return 100 if stars>=40 else (75 if stars>=20 else (50 if stars>=10 else 0))
static func healer_reward_synergy(p:Dictionary,res:Dictionary,book,ordinary:bool,earned:int,rounding:String)->Dictionary:
	var office=preload("res://game/pet_offices.gd")
	var config=office.cfg()
	if not ordinary or config.is_empty() or not config.enabled or not config.healer_passive_synergy or not res.has(office.XP_RECEIPT):return {"ok":true,"extra":0}
	# Source-backed start-of-battle receipt is validated again against current
	# real named owner, UID, level, effective stars, source and rule.
	var check=book.pet_offices.reward(p,res,ordinary,0,false)
	if not check.ok:return check
	var raw=res[office.XP_RECEIPT]
	if raw.get("schema")=="kx.civil-office-xp/2":
		for part in raw.parts:
			if part.role=="112":
				return {"ok":true,"extra":add_percent(earned,healer_synergy_pct(int(part.stars)),rounding)}
	return {"ok":true,"extra":0}
static func reward_adjustment(p:Dictionary,res:Dictionary,book,ordinary:bool)->Dictionary:
	var xp=int(book.values.reward_xp);var gold=int(book.values.reward_gold)
	var out={"ok":true,"xp":xp,"gold":gold,"bonus_xp":0,"bonus_gold":0,"bonus_skill":""}
	if not ordinary or not res.has(REWARD_KEY):return out
	var proof=res[REWARD_KEY]
	var r=Role.get_role(p)
	if not proof is Dictionary or proof.get("schema")!="kx.school-reward/1" or proof.get("battle_id")!=res.get("battle_id") or not proof.get("formation_used") is bool or proof.get("rounding") not in ["nearest","floor","ceil"] or proof.get("skill") not in PASSIVE or r.is_empty():return {"ok":false,"message":"门派战后被动战票不符；没有发奖。"}
	var expected=["schema","battle_id","skill","formation_used","rounding"]
	if proof.has("reward_rank"):
		if not Role._exact_int(proof.reward_rank,2,12):return {"ok":false,"message":"未知门派奖励阶位，未发普通奖。"}
		expected.append("reward_rank")
	if proof.has("money_skill"):expected.append_array(["money_skill","money_rank","money_rounding"])
	if proof.size()!=expected.size() or not expected.all(func(k):return proof.has(k)):return {"ok":false,"message":"门派奖励票字段不符，未发普通奖。"}
	var skill=str(proof.skill);var sid=int(r.school_id)
	var m=book.school_training if sid==2 else book.combat_school_advanced.get(sid)
	if m==null or not skill in m.granted(p) or (skill=="100708" and (sid!=1 or not proof.formation_used)) or (skill=="600001" and (sid!=6 or proof.formation_used)) or (skill=="200082" and (sid!=2 or proof.formation_used)):return {"ok":false,"message":"门派战后被动来源或实际剑阵使用记录不符；没有发奖。"}
	var row=m.current_row(p,skill)
	if int(row.get("rank",1))!=int(proof.get("reward_rank",1)):return {"ok":false,"message":"门派奖励实际阶位发生变化，未发普通奖。"}
	if row.get("rounding")!=proof.rounding:return {"ok":false,"message":"门派奖励规则在战斗途中变化；没有重复发奖。"}
	out.bonus_skill=skill
	if skill in ["100708","200082"]:
		out.bonus_xp=add_percent(xp,int(row.percent),proof.rounding)
		if skill=="200082":
			var plus=healer_reward_synergy(p,res,book,ordinary,out.bonus_xp,proof.rounding)
			if not plus.ok:return plus
			out.healer_synergy_xp=int(plus.extra)
			out.bonus_xp+=int(plus.extra)
		out.xp+=out.bonus_xp
	else:
		out.bonus_gold=add_percent(gold,int(row.percent),proof.rounding);out.gold+=out.bonus_gold
	if proof.has("money_skill"):
		if proof.skill!="100708" or sid!=1 or not proof.formation_used or proof.get("money_skill")!="100709" or not Role._exact_int(proof.get("money_rank"),1,12) or proof.get("money_rounding") not in ["nearest","floor","ceil"]:return {"ok":false,"message":"千金聚散真实剑阵战票不符，没有发奖。"}
		var money=m.current_row(p,"100709")
		if money.is_empty() or money.rank!=int(proof.money_rank) or money.rounding!=proof.money_rounding:return {"ok":false,"message":"千金聚散原阶或当前规则已不符，没有发奖。"}
		var raw=float(gold)*int(money.rate_permille)*.001
		out.bonus_gold=floori(raw) if proof.money_rounding=="floor" else ceili(raw) if proof.money_rounding=="ceil" else roundi(raw)
		out.gold+=out.bonus_gold;out.bonus_gold_skill="100709"
	return out
