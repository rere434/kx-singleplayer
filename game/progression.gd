extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
const XpDraught=preload("res://game/experience_draughts.gd")
## Save-compatible state. All decisions stay local, previews never mutate.
const Yuan=preload("res://game/yuan_ying.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Role=preload("res://game/role_creation.gd")
const Master=preload("res://game/pet_master.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Wear=preload("res://game/durability_smith.gd")
const Instance=preload("res://game/addition_state.gd")
const LocalStar=preload("res://game/local_star_assessment.gd")
const AltarFee=preload("res://game/altar_spirit_grass.gd")
const Grass=preload("res://game/fusion_grass.gd")
const Cultivation=preload("res://game/local_cultivation_rating.gd")
var book
var initials=preload("res://game/pet_birth_stats.gd").new()
var birth_codex="user://kx_codex/catalog.json"
func load_birth_source(source:String,codex_path:String="user://kx_codex/catalog.json")->Dictionary:
	birth_codex=codex_path;return initials.open(source,codex_path)
func new_account_births(p:Dictionary,source:String)->void:
	# Caller is RoleCreation.candidate only; never called by save loading.
	if initials.root_path!=source:load_birth_source(source,birth_codex)
	p.pet_individual_schema=initials.SCHEMA
	for seat in p.pets:initials.assign_new(p.pets[seat],str(seat))
var fusion_policy = preload("res://game/fusion_policy.gd").new()
var star_policy=LocalStar.new()
func setup(rules): book=rules; return self
func _pet(name_:String,type_id:String,lv:int,hp:int,atk:int,def:int,spd:int,deployed:bool)->Dictionary:
	return {"name":name_,"type_id":type_id,"level":lv,"xp":0,"attrs":{"hp":hp,"atk":atk,"def":def,"spd":spd},"deployed":deployed}
func _feed(mode: String="guide")->Dictionary:
	var lv := 1 if mode=="quick" else int(fusion_policy.cfg.get("local",{}).get("starter_aux_level",1))
	var p := _pet("火云老道·副宠","200110",lv,1060,216,84,138,false)
	p.total_stars=0
	return p
func new_profile(mode:String="guide",opening:String="experience")->Dictionary:
	# Trial samples, not the species' birth stats. Never called as a migration over an existing pet.
	var quick := mode=="quick"
	var local: Dictionary=fusion_policy.cfg.get("local",{})
	var roster:Dictionary={}
	# Start with an empty pet inventory for adventure (new candidate only).
	# The caller assigns the one verified school-native individual before saving.
	if opening=="experience":
		var lead := _pet("火云老道","200110",1 if quick else int(local.get("starter_main_level",1)),1020,196,88,138,true)
		lead.total_stars=0 if quick else int(local.get("starter_total_stars",0))
		var second := _pet("BOSS树妖","311700",1,1060,176,96,120,true)
		second.total_stars=0;roster={"pet1":lead,"pet2":second,"feed1":_feed(mode)}
	return {"version":1,"gold":0,"xp":0,"wins":0,"level":int(book.values.hero_initial_level),"inventory":{},"equipped":"","pets":roster,"claimed":[],
		"fusion_mode":mode,"fusion_grass":0 if quick or opening!="experience" else int(local.get("starter_grass",0))}
# New adventure-only gate. Never clamps or reduces an existing character/pet.
# Evaluate against the character level BEFORE adding this victory's hero XP.
func adventure_pet_xp_status(p:Dictionary,pet:Dictionary)->Dictionary:
	if Role.opening_mode(p)!="adventure":return {"active":false,"eligible":true}
	var stop=int(book.values.adventure_pet_xp_stop_lead)
	if not Role._exact_int(p.get("level"),1,100000) or not Role._exact_int(pet.get("level"),1,100000):return {"active":true,"eligible":false,"valid":false}
	var diff=int(pet.level)-int(p.level)
	return {"active":true,"eligible":diff<stop,"valid":true,"lead":diff,"stop":stop,"next_owner_level":maxi(1,int(pet.level)-stop+1)}
static func actual_pet_ids(p:Dictionary,res:Dictionary)->Array:
	var out=[]
	if not res.get("units") is Array:return out
	for u in res.units:
		if not u is Dictionary or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"]:continue
		var id=u.get("source_pet_id")
		if not id is String or not p.pets.has(id) or id in out:continue
		var pet=p.pets[id]
		# An adventure receipt must really be the same saved individual in a field seat.
		if pet.get("deployed",false)!=true or pet.get("type_id")!=u.get("source_type") or pet.get("avatar")!=u.get("source_appearance"):continue
		out.append(id)
	return out
func claim_reward(p:Dictionary,res:Dictionary,ordinary_breeder:bool=false,completed_at:int=-1)->Dictionary:
	if res.get("result")!="win" or str(res.get("battle_id","")).is_empty(): return {"ok":false,"message":"仅可领取已胜利的战斗奖励。"}
	var receipt=str(res.battle_id)
	if receipt.begins_with("local-bamboo-trial/"):return {"ok":false,"message":"竹境试炼战票不能兑换普通战利品。"}
	if receipt in p.claimed: return {"ok":false,"message":"本场奖励已发放。"}
	var v=book.values
	var potion=preload("res://game/double_experience_potion.gd").stage(p,initials.root_path,ordinary_breeder,completed_at)
	var draught=XpDraught.stage(p,res,initials.root_path,initials,ordinary_breeder,completed_at)
	var pet_pool=int(v.pet_xp)+floori(float(v.pet_xp)*int(potion.pet_pct)/100.)
	var adventure=Role.opening_mode(p)=="adventure"
	var divided={};var plain_divided={}
	var uses_relief=res.has("relief_participants")
	if uses_relief:
		if not res.relief_participants is Array:return {"ok":false,"message":"候补参战记录无效。"}
		divided=preload("res://game/pet_relief.gd").experience(p,res.relief_participants,pet_pool,int(v.adventure_pet_xp_stop_lead) if adventure else 5)
		if divided.is_empty():return {"ok":false,"message":"候补参战记录不符，没有发奖。"}
		if not draught.pets.is_empty():plain_divided=preload("res://game/pet_relief.gd").experience(p,res.relief_participants,int(v.pet_xp),int(v.adventure_pet_xp_stop_lead) if adventure else 5)
	var eligible_actual=[]
	var prior_gates={}
	var stopped={}
	if adventure:
		var actual=actual_pet_ids(p,res)
		eligible_actual=divided.keys() if uses_relief else actual
		# A relief rotation shares only the first seat's pool. A genuinely entered
		# independent second seat still has its own usual pool; a mere deployed flag doesn't.
		if uses_relief:
			for u in res.get("units",[]):
				if u is Dictionary and u.get("id")=="pet2" and u.get("source_pet_id") in actual and not u.source_pet_id in eligible_actual:eligible_actual.append(u.source_pet_id)
		for key in eligible_actual:prior_gates[key]=adventure_pet_xp_status(p,p.pets[key])
	var Soul=preload("res://game/shura_souls.gd")
	var soul=Soul.preview_reward(p,res,ordinary_breeder,book)
	if not soul.ok:return soul
	var award=preload("res://game/school_assistance.gd").reward_adjustment(p,res,book,ordinary_breeder)
	if not award.ok:return award
	var master_state=Master.state(p) if ordinary_breeder and p.has(Master.KEY) else {"active":false}
	if master_state.is_empty():return {"ok":false,"message":"养宠大师记录不完整，未发奖励。"}
	var mastering=master_state.active==true
	if mastering and Breeder.active(p):return {"ok":false,"message":"保育员与养宠大师不能同时专修。"}
	var master_gain={"xp":0,"overflow":0};var master_split={"sum":0,"portions":{},"uids":{},"percent":0}
	if mastering:
		master_gain=Master.training(p,initials.root_path,int(award.xp),int(v.level_xp))
		if not master_gain.ok:return master_gain
	var base_route=Yuan.split(p,res,int(award.xp),initials.root_path)
	if not base_route.ok:return base_route
	var apply_pool=not mastering and (not base_route.bound or potion.yuan) and (not Breeder.active(p) or potion.breeder)
	var potion_extra=floori(float(award.xp)*int(potion.hero_pct)/100.) if apply_pool else 0
	var xp_route=Yuan.split(p,res,int(award.xp)+potion_extra,initials.root_path)
	if not xp_route.ok:return xp_route
	var hero_draught=XpDraught.extra(int(base_route.hero),int(draught.hero)) if not mastering and (not Breeder.active(p) or draught.breeder) else 0
	var yuan_draught=XpDraught.extra(int(base_route.yuan),int(draught.yuan)) if base_route.bound else 0
	var training_award=Breeder.divert(p,int(award.xp)+potion_extra+(hero_draught if Breeder.active(p) else 0),int(v.level_xp),ordinary_breeder)
	if not training_award.ok:return training_award
	if xp_route.bound and (mastering or training_award.diverted):return {"ok":false,"message":"本场元婴与独立修行经验归属冲突，未发奖励。"}
	if not training_award.diverted:xp_route.hero+=hero_draught
	xp_route.yuan+=yuan_draught
	var owner_exclusive=mastering or training_award.diverted
	# Independent owner's gem and rest bonuses use the non-potion base share:
	# they never multiply the additional potion pool or each other.
	var xp_gem=preload("res://game/xp_gem_reward.gd").reward(p,book,res,int(base_route.hero),ordinary_breeder,owner_exclusive)
	if not xp_gem.ok:return xp_gem
	var rest_bonus=preload("res://game/local_rest.gd").stage_bonus(p,initials.root_path,ordinary_breeder,int(base_route.hero),owner_exclusive,xp_route.bound,completed_at)
	xp_route.hero+=rest_bonus+int(xp_gem.bonus)
	var bless_xp=preload("res://game/blessing_experience.gd").stage(p,initials.root_path,ordinary_breeder,int(base_route.hero),owner_exclusive,completed_at)
	xp_route.hero+=int(bless_xp.bless)+int(bless_xp.daily)
	var office_xp=book.pet_offices.reward(p,res,ordinary_breeder,int(base_route.hero),owner_exclusive)
	if not office_xp.ok:return office_xp
	xp_route.hero+=int(office_xp.bonus)
	if mastering:xp_route.hero=master_gain.overflow
	elif ordinary_breeder and adventure and p.has(Master.KEY) and not training_award.diverted and not xp_route.bound:
		var usual={}
		for k in eligible_actual:
			if not prior_gates.get(k,{}).get("eligible",false) or not p.pets.has(k):continue
			var pet=p.pets[k];var earned=int(divided.get(k,pet_pool))
			if not uses_relief:earned=int(v.pet_xp)+(pet_pool-int(v.pet_xp) if k in actual_pet_ids(p,res) else 0)
			if earned<=0:continue
			usual[k]=earned+XpDraught.extra(int(plain_divided.get(k,int(v.pet_xp))),int(draught.pets.get(k,0)))
		master_split=Master.share(p,initials.root_path,mini(int(base_route.hero),int(xp_route.hero)),eligible_actual,usual,initials,v,Master.verified_participants(res))
		if not master_split.ok:return master_split
		xp_route.hero-=int(master_split.sum)
	var body_plan={}
	if not training_award.diverted:
		var xp_preview=XPProgress.hero_preview(p,int(xp_route.hero),int(v.level_xp))
		if not xp_preview.ok:return xp_preview
		xp_route.hero=int(xp_preview.accepted)
		body_plan={"level":xp_preview.level,"xp":xp_preview.xp}
		if xp_route.bound:
			var candidate=p.duplicate(true)
			if not Yuan.apply(candidate,xp_route,int(v.level_xp),initials.root_path):return {"ok":false,"message":"独立人物、元婴经验目标未核；未发奖励。"}
			body_plan={"level":candidate.level,"xp":candidate.xp,"yuan":candidate[Yuan.KEY]}
			var previously=Yuan.status(p).data
			var reached=candidate[Yuan.KEY]
			xp_route.yuan=(int(reached.level)-int(previously.level))*int(previously.basis)+int(reached.xp)-int(previously.xp)
	if draught.has("ledger"):p[XpDraught.KEY]=draught.ledger
	if soul.added>0:p[Soul.KEY]=soul.ledger
	if mastering:p[Master.KEY]=master_gain.state
	p.claimed.append(receipt);p.wins+=1;p.gold+=int(award.gold)
	if training_award.diverted:p[Breeder.KEY]=training_award.state
	else:
		p.level=body_plan.level;p.xp=body_plan.xp
		if xp_route.bound:p[Yuan.KEY]=body_plan.yuan
	var journal_awards={};var pet_draught_awards={}
	var potion_participants=actual_pet_ids(p,res) if int(potion.pet_pct)>0 else []
	for key in p.pets:
		var pet=p.pets[key]
		var earned=int(divided.get(key,(pet_pool if key in potion_participants else int(v.pet_xp)) if pet.deployed else 0))
		if adventure:
			if key not in eligible_actual:continue
			var g:Dictionary=prior_gates[key]
			if not g.get("eligible",false):
				if g.get("valid",false):stopped[key]={"name":str(pet.get("name",key)),"lead":g.lead,"stop":g.stop,"owner_needed":g.next_owner_level}
				continue
			if uses_relief:earned=int(divided.get(key,pet_pool)) # only proven second seat can be outside divided
		if pet.get("origin")=="local_egg_hatch" and not divided.has(key):
			# The actually validated battle snapshot is required. An old deployed
			# flag with missing original art cannot silently earn XP.
			var units=res.get("units",[])
			if not units is Array or not units.any(func(u):return u is Dictionary and u.get("side")=="ally" and u.get("source_pet_id")==key and u.get("source_type")==pet.type_id and u.get("source_appearance")==pet.avatar):continue
		if earned<=0:continue
		var pet_extra=XpDraught.extra(int(plain_divided.get(key,int(v.pet_xp))),int(draught.pets.get(key,0)))
		var gained=preload("res://game/pet_leveling.gd").gain(pet,earned+pet_extra+int(master_split.portions.get(key,0)),v,p)
		if gained.ok:
			journal_awards[key]=int(gained.earned)
			if pet_extra>0:pet_draught_awards[key]=clampi(int(gained.earned)-earned,0,pet_extra)
	var item:String=v.reward_item
	p.inventory[item]=int(p.inventory.get(item,0))+1
	if Role.demo_pet_rewards(p) and v.reward_feed and not p.pets.has("feed1"):
		p.pets.feed1=_feed(str(p.get("fusion_mode","guide")))
		if p.get("pet_individual_schema")==initials.SCHEMA:initials.assign_new(p.pets.feed1,"feed1")
	if Role.demo_pet_rewards(p) and fusion_policy.error.is_empty() and p.get("fusion_mode", "guide")=="guide" and int(fusion_policy.cfg.local.reward_grass_per_win)>0:
		p.fusion_grass=int(p.get("fusion_grass",0))+int(fusion_policy.cfg.local.reward_grass_per_win)
	preload("res://game/pet_journal.gd").settled(p,res,initials,journal_awards)
	var hero_xp=0 if training_award.diverted else int(xp_route.hero)
	var exp_note="保育员经验 +%d（Lv.%d） · 角色经验 +0"%[training_award.xp,training_award.state.level] if training_award.diverted else "角色经验 +%d"%hero_xp
	var msg="银两 +%d · %s · 出阵位经验池%d · %s ×1"%[award.gold,exp_note,pet_pool,book.catalog.items[item].szName]
	if mastering:msg+=" · 养宠大师专修 +%d（Lv.%d）"%[master_gain.xp,master_gain.state.level]
	if master_split.has("warning"):msg+=" · "+str(master_split.warning)
	if master_split.sum>0:msg+=" · 人物经验中 %d 已分给实际出战幻兽（本机 %d%% 档）"%[master_split.sum,master_split.percent]
	if potion_extra>0 or int(potion.pet_pct)>0:msg+=" · 双倍药水人物池额外 +%d、幻兽池额外 +%d"%[potion_extra,pet_pool-int(v.pet_xp)]
	if hero_draught>0 or yuan_draught>0 or not pet_draught_awards.is_empty():
		var pot_notes=[]
		for key in pet_draught_awards:pot_notes.append(str(p.pets[key].name)+" +%d"%int(pet_draught_awards[key]))
		msg+=" · 经验丹额外结算：%s +%d、元婴 +%d%s"%["保育" if training_award.diverted else "人物",hero_draught,yuan_draught,"、"+"、".join(pot_notes) if not pot_notes.is_empty() else ""]
	if xp_gem.bonus>0:msg+=" · 经验宝石额外 +%d"%int(xp_gem.bonus)
	if rest_bonus>0:msg+=" · 精神焕发人物额外 +%d"%rest_bonus
	if int(bless_xp.bless)>0:msg+=" · 原祝福人物额外 +%d"%int(bless_xp.bless)
	if int(bless_xp.daily)>0:msg+=" · 今日祝福双倍额外 +%d"%int(bless_xp.daily)
	if int(office_xp.bonus)>0:msg+=" · 官职本人人物经验额外 +%d"%int(office_xp.bonus)
	if int(award.bonus_xp)>0:msg+=" · %s经验池额外 +%d"%["灵兽心诀" if award.bonus_skill=="200082" else "天机",int(award.bonus_xp)]
	if int(award.get("healer_synergy_xp",0))>0:msg+="（回春增益 +%d）"%int(award.healer_synergy_xp)
	if int(award.bonus_gold)>0:msg+=" · "+("千金聚散" if award.get("bonus_gold_skill")=="100709" else "探云手")+"额外银 +%d"%int(award.bonus_gold)
	if xp_route.bound:msg+=" · 元婴经验 +%d"%xp_route.yuan
	if int(soul.added)>0:msg+=" · 实际收魂 +%d"%int(soul.added)
	msg+=preload("res://game/equipment_seal_credit.gd").settle(p,ordinary_breeder,res)
	if ordinary_breeder:msg+=Wear.settled(p,book,res)
	if not stopped.is_empty():
		var notes=[]
		for g in stopped.values():notes.append("%s高于战前主人%d级，经验+0（需主人Lv.%d）"%[g.name,g.lead,g.owner_needed])
		msg+=" · "+"；".join(notes)
	var reward={"ok":true,"gold":int(award.gold),"xp":hero_xp,"socket_xp_bonus":xp_gem.bonus,"rest_bonus_xp":rest_bonus,"breeder_xp":int(training_award.get("xp",0)),"breeder_levels":int(training_award.get("levels",0)),"item_id":item,"pet_xp_awarded":journal_awards,"pet_xp_blocked":stopped,"message":msg}
	if mastering:reward.pet_master_xp=master_gain.xp
	if master_split.sum>0:reward.pet_master_transfer=master_split
	if xp_route.bound:reward.yuan_xp=xp_route.yuan
	if office_xp.bonus>0:reward.office_bonus_xp=int(office_xp.bonus)
	if soul.added>0:reward.shura_souls=int(soul.added)
	if int(award.get("healer_synergy_xp",0))>0:reward.healer_synergy_xp=int(award.healer_synergy_xp)
	if hero_draught>0 or yuan_draught>0 or not pet_draught_awards.is_empty():reward.experience_draught={"hero_pool":hero_draught if not training_award.diverted else 0,"yuan_pool":yuan_draught,"breeder_pool":hero_draught if training_award.diverted else 0,"pets":pet_draught_awards}
	return reward
func equip(p:Dictionary,item_id:String)->Dictionary:
	if not book.catalog.items.has(item_id) or not Gear.owned(p,item_id):return {"ok":false,"message":"背包没有已验证的这件装备。"}
	var item:Dictionary=book.catalog.items[item_id]
	if not Instance.usable(p,item_id,item):return {"ok":false,"message":"装备耐久为0或资料未核；须修复后才能佩戴。"}
	if int(p.get("level",0))<int(item.usRequiredLevel):return {"ok":false,"message":"需人物 Lv.%d，当前 Lv.%d。"%[int(item.usRequiredLevel),int(p.get("level",0))]}
	var slot=Gear.slot_for(item_id)
	if slot=="" or not Gear.change(p,slot,item_id):return {"ok":false,"message":"无法更新该部位，原档未改。"}
	return {"ok":true,"message":"第一主角已装备 "+str(item.szName)}
func unequip(p:Dictionary,slot:String)->Dictionary:
	if Gear.worn(p,slot)=="" or not Gear.change(p,slot,""):return {"ok":false,"message":"该部位未装备。"}
	return {"ok":true,"message":"已卸下，物品仍在背包。"}
func fusion_preview(p:Dictionary,main_id:String="pet1",selection:Variant="feed1",day:String="",star_choice:Variant=null,spirit:=false)->Dictionary:
	var r: Dictionary=fusion_policy.qualify(p,main_id,selection,day,initials.root_path)
	if spirit:
		if not r.ok and r.code=="blood_pact":return r # payment never overrides individual custody
		var quoted=AltarFee.quote(p,main_id,r,initials)
		if not quoted.ok:r.ok=false;r.code="altar_fee";r.message=quoted.message;return r
		r.ok=true;r.code="eligible";r.altar_spirit=quoted
	if not r.ok: return r
	var main:Dictionary=p.pets[main_id]
	var names:Array=[]
	if not main.get("attrs") is Dictionary:
		r.ok=false;r.code="attrs";r.message="缺少主宠面板，未消耗。";return r
	var pets:Array=[];var has_individual=p.has("pet_individual_schema") or main.has("birth6")
	for id in r.aux_ids:
		var sub:Dictionary=p.pets[id];pets.append(sub);has_individual=has_individual or sub.has("birth6")
	if has_individual:
		r.basis="individual6"
		if p.get("pet_individual_schema")!=initials.SCHEMA:r.ok=false;r.code="initials";r.message="新旧个体记录不能混用。";return r
		for k in ["hp","atk","def","spd"]:
			if not fusion_policy._valid_uint(main.attrs.get(k)):r.ok=false;r.code="attrs";r.message="当前战斗属性异常，未写档。";return r
		if not fusion_policy._valid_uint(main.get("birth_mana_gain",0)):r.ok=false;r.code="attrs";r.message="法力折算记录异常，未写档。";return r
		var preview:Dictionary=initials.preview(main,pets,book.values)
		if not preview.ok:r.ok=false;r.code="initials";r.message=preview.message;return r
		r.merge(preview,true);r.rate=book.values.fusion_rate;r.formula=book.values.fusion_formula
		r.will_consume=true if r.mode=="guide" else bool(book.values.fusion_consume)
		if r.total==0 and int(r.practice_gain)==0:r.ok=false;r.code="no_gain";r.message="无正差且无历练收益，不消耗。";return r
		r.message="可幻化：按同种个体当前六维初始比较。"
		if r.total==0:r.message+="仅增加历练。"
		if r.mode=="guide" and r.will_consume:
			r.local_star=star_policy.offer(p,main,initials.inspect(main),r.after,star_choice)
		if spirit:
			r.altar_spirit.effects=JSON.stringify([r.before,r.after,r.practice_gain,r.local_star.get("write",false),r.local_star.get("after",{})],"",true).sha256_text()
		return r
	r.basis="legacy_panel"
	var before:Dictionary=main.attrs.duplicate(true);var after:Dictionary=before.duplicate(true);var gains={};var total:=0
	for id in r.aux_ids:
		var sub:Dictionary=p.pets[id]
		if not sub.get("attrs") is Dictionary:
			r.ok=false;r.code="attrs";r.message="缺少副宠面板，未消耗。";return r
		names.append(str(sub.get("name",id)))
	for key in before:
		if not fusion_policy._valid_uint(before[key]):
			r.ok=false;r.code="attrs";r.message="主宠属性异常，未消耗。";return r
		# Local multi-aux approximation: strongest value per attribute. Never stack gains by changing slot order.
		var best:=int(before[key])
		for id in r.aux_ids:
			var v=p.pets[id].attrs.get(key)
			if not fusion_policy._valid_uint(v):
				r.ok=false;r.code="attrs";r.message="副宠缺少可比属性，未消耗。";return r
			best=maxi(best,int(v))
		var delta:=best-int(before[key])
		var raw:float=delta*book.values.fusion_rate
		if book.values.fusion_formula=="diminishing":raw/=1.0+delta/float(book.values.fusion_curve_scale)
		var g:=floori(raw)
		if book.values.fusion_rounding=="nearest":g=roundi(raw)
		if book.values.fusion_rounding=="ceil":g=ceili(raw)
		g=mini(g,delta);after[key]=int(before[key])+g;gains[key]=g;total+=g
	if total==0 and int(r.practice_gain)==0:
		r.ok=false;r.code="no_gain";r.message="没有可提升属性，不消耗副宠。";return r
	r.before=before;r.after=after;r.gains=gains;r.rate=book.values.fusion_rate;r.formula=book.values.fusion_formula
	r.will_consume=true if r.mode=="guide" else bool(book.values.fusion_consume)
	r.message="可幻化："+ "、".join(names)+" → "+str(main.get("name",main_id))
	if total==0:r.message+="；本次面板不涨，仅增加历练。"
	return r
func fuse(p:Dictionary,main_id:String="pet1",selection:Variant="feed1",day:String="",star_choice:Variant=null,review:Dictionary={})->Dictionary:
	var paid=not review.is_empty()
	var r:=fusion_preview(p,main_id,selection,day,star_choice,paid)
	if not r.ok:return r
	var g={}
	if r.mode=="guide":
		g=Grass.plan(p,initials.root_path,0 if paid else int(r.grass_cost),main_id,r.day,int(r.daily_used)+1,initials if r.get("basis")=="individual6" else null)
		if not g.ok:r.ok=false;r.code="grass";r.message=g.message;return r
	var charge={}
	if paid:
		# Re-open the actual individual birth source before this irreversible trade.
		var fresh=preload("res://game/pet_birth_stats.gd").new()
		if not fresh.open(initials.root_path,initials.codex_input).ok:r.ok=false;r.code="altar_source";r.message="出生资料无法重新核验。";return r
		for k in [main_id]+r.aux_ids:
			var v=fresh.inspect(p.pets[k])
			if not v.get("ok",false) or v.uid!=p.pets[k].birth6.uid or v.rule_fingerprint!=initials.inspect(p.pets[k]).get("rule_fingerprint"):r.ok=false;r.code="altar_source";r.message="个体出生来源已变。";return r
		charge=AltarFee.stage(p,r.altar_spirit,review)
		if not charge.ok:r.ok=false;r.code="altar_fee";r.message=charge.message;return r
	var accounting=r.duplicate(false)
	if paid:accounting.grass_cost=0 # no material spent; independent cultivation must not record one.
	var c=Cultivation.stage_fusion(p,main_id,accounting,g,initials)
	if not c.ok:r.ok=false;r.code="local_cultivation";r.message=c.message;return r
	var pet:Dictionary=p.pets[main_id]
	if r.get("basis")=="individual6":
		initials.apply_confirmed(pet,r)
		var earned:Dictionary=r.get("local_star",{})
		# Fusion itself is the only write. The caller's atomic save includes this record,
		# the exact consumed donor, inventory and all other deltas; previews are read-only.
		if earned.get("write",false):
			pet[LocalStar.RECORD]=earned.snapshot.duplicate(true)
			LocalStar.set_mode(p,true)
		elif r.mode=="guide" and r.total>0 and star_choice is bool and not star_choice and LocalStar.mode_enabled(p):
			# Stop future assessments without retracting any previously confirmed snapshot.
			LocalStar.set_mode(p,false)
	else:pet.attrs=r.after.duplicate(true)
	if r.mode=="guide":
		pet.fusion_practice=int(pet.get("fusion_practice",0))+int(r.practice_gain)
		pet.fusion_daily={"day":r.day,"used":int(r.daily_used)+1}
		Grass.apply(p,g);r.grass_real_used=int(g.real_used)
	if r.will_consume:
		for id in r.aux_ids:p.pets.erase(id)
	if paid:
		p[AltarFee.Key]=charge.record
		p["local_spirit_shop"]=charge.wallet
	if c.write:p[Cultivation.KEY]=c.ledger
	r.code="applied"
	r.message="幻化完成，主宠保留原等级。"+("已消耗%d只副宠。"%r.aux_ids.size() if r.will_consume else "体验规则保留副宠。")
	if paid:r.message+="历练 +%d；祭坛直接扣普通灵石10（%d→%d），没有购入或消耗实草。"%[r.practice_gain,r.altar_spirit.before,r.altar_spirit.after]
	elif r.mode=="guide":r.message+="历练 +%d，幻化草 −%d。"%[r.practice_gain,r.grass_cost]
	if r.get("local_star",{}).get("write",false):r.message+=" 本机初值评分已确认%d分（本次五项值增量贡献+%d分；新槽下次生效）。"%[r.local_star.after.score,r.local_star.delta]
	if c.write:r.message+=" 独立本机培养新消耗收据 +%d分（不改普通星）。"%c.points
	return r
