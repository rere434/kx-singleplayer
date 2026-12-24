extends RefCounted
## Shared source-backed divine-art roots. Grade values are the independently
## reviewed 5670 MagicExplain and official compendium rows; never infer a skill
## from an egg's name, filename, a similar model or merely a MagicType ID.
const Role=preload("res://game/role_creation.gd")
const J=preload("res://game/pet_journal.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const V="kx.pet-batch-divine/1"
const KEY="local_pet_batch_divine_v1"
const STATUS="pet_batch_divine_status_v1"
const FLOWER="6101365"
const WAVE="6101361"
const SWEEP="6101354"
const SHIELD="6101359"
const CLEANSE="6101380"
const WOUND="6101358"
const CRUSH="6101355"
const HOLY="6101367"
const TRIPLE="6101383"
const BITE="6101360"
const PUNCTURE="6101345"
const BREATH="6101373"
const LIGHTNING="6101371"
const PURIFY="6101349"
const HEAL_BOOST="6101352"
const DEF_BOOST="6101369"
const CRIT_BOOST="6101372"
const MANA_RESTORE="6101353"
const DAMAGE_BOOST="6101382"
const MANA_DRAIN="6101384"
const SUPPORT=[PURIFY,HEAL_BOOST,DEF_BOOST,CRIT_BOOST,MANA_RESTORE,DAMAGE_BOOST,MANA_DRAIN]
const BOOST=[HEAL_BOOST,DEF_BOOST,CRIT_BOOST,DAMAGE_BOOST]
const POSITIVE=[SHIELD,HEAL_BOOST,DEF_BOOST,CRIT_BOOST,DAMAGE_BOOST]
const STRIKES=[CRUSH,HOLY,TRIPLE,BITE,PUNCTURE,BREATH,LIGHTNING]
const IDS=[FLOWER,WAVE,SWEEP,SHIELD,CLEANSE,WOUND,CRUSH,HOLY,TRIPLE,BITE,PUNCTURE,BREATH,LIGHTNING,PURIFY,HEAL_BOOST,DEF_BOOST,CRIT_BOOST,MANA_RESTORE,DAMAGE_BOOST,MANA_DRAIN]
const DIRECT=[FLOWER,WAVE,SWEEP]
const DEFENSE=[CRUSH,HOLY]
const DOT=[BITE,PUNCTURE,BREATH]
const STATUS_IDS=[SHIELD,WOUND,CRUSH,HOLY,BITE,PUNCTURE,BREATH,HEAL_BOOST,DEF_BOOST,CRIT_BOOST,DAMAGE_BOOST]
const SOURCE_STATUS_IDS=[SHIELD,WOUND,CRUSH,HOLY,BITE,BREATH,MANA_DRAIN,HEAL_BOOST,DEF_BOOST,CRIT_BOOST,DAMAGE_BOOST]
const NEGATIVE=[WOUND,CRUSH,HOLY,BITE,PUNCTURE,BREATH]
const SPEC={
	"200710":[FLOWER,"花剑客","109","10200710",31,2],
	"401700":[WAVE,"海贼羊","412","10401700",33,2],
	"201100":[SWEEP,"金刚","105","10201100",19,2],
	"201700":[SWEEP,"金角","500","10201700",21,3],
	"100800":[SHIELD,"红刀","465","10100800",20,3],
	"403000":[CLEANSE,"小啵猴","501","10403000",38,2],
	"300200":[WOUND,"小恶魔","446","10300200",45,3],
	# Additional reviewed candidates. No acquisition is minted; locks remain explicit.
	"412100":[CRUSH,"招财猪","430","10412100",55,3,"33c0c72ff3dfdb4c67eecae49cab4296688e3b231a582b702b5e9b033117a765","eligible",0],
	"202100":[CRUSH,"兔斯基","630","10202100",63,3,"5fff69f7d0646748a11743f8d342df505b1496d78b8c49e6422a8f9ebe48b107","eligible",0],
	"404100":[CRUSH,"百雀灵","682","10404100",67,3,"7c1a864c215d7adc97ff120e12d667c73265badcf1fb02415fcc8d69e1473d9f","eligible",1],
	"413100":[CRUSH,"仙鹿","175","10413100",72,3,"13554f0a20a62a80ac2e769a543c5b44aa6dcf01b7dc971bf8990f38011419e2","bounds_conflict",1],
	"413200":[CRUSH,"魔法精灵鼠","178","10413200",74,3,"6b21aad142a76c8bcba83af5a13c0f341fbb36c6ee6c206d7925217b34c54bb4","bounds_conflict",1],
	"413300":[CRUSH,"灵狐","188","10413300",76,3,"58dad532d96a4a4ab9ba4a01cba1e57bb4945e6f0cc2c6446f1473f6077a658c","eligible",1],
	"101800":[CRUSH,"阿呆","419","10101800",78,3,"46f15cb390da724af981c17f453c89b3cad4b41f5f1eae8ab245ca105cd9b016","eligible",1],
	"311800":[CRUSH,"鬼王蝎","246","10311800",79,3,"46f15cb390da724af981c17f453c89b3cad4b41f5f1eae8ab245ca105cd9b016","eligible",1],
	"102000":[CRUSH,"美人鱼","252","10102000",85,3,"46f15cb390da724af981c17f453c89b3cad4b41f5f1eae8ab245ca105cd9b016","eligible",1],
	"413600":[CRUSH,"飞飞","264","10413600",86,3,"46f15cb390da724af981c17f453c89b3cad4b41f5f1eae8ab245ca105cd9b016","eligible",1],
	"312100":[CRUSH,"骨龙","265","10312100",87,3,"46f15cb390da724af981c17f453c89b3cad4b41f5f1eae8ab245ca105cd9b016","special_mount",1],
	"413900":[CRUSH,"松鼠","628","10413900",90,3,"46f15cb390da724af981c17f453c89b3cad4b41f5f1eae8ab245ca105cd9b016","eligible",1],
	"414000":[CRUSH,"乖乖兔","268","10414000",93,3,"46f15cb390da724af981c17f453c89b3cad4b41f5f1eae8ab245ca105cd9b016","eligible",1],
	"413700":[HOLY,"暖羊羊","266","10413700",88,3,"95681fa3aa91182c50333e5e896d7803f64206926301108486196518f4bc21f9","special_mount",1],
	"401900":[TRIPLE,"洛奇","450","10401900",36,2,"eff480db95d24521dcf45b1df4b5733868403b584daa3c5635fda8adb219b955","eligible",0],
	"200600":[TRIPLE,"炒王","114","10200600",60,2,"e8ee12ae24c3abdef0101887633476a5097e5b1b09e46281f768652947f38243","eligible",0],
	"200430":[TRIPLE,"斧王","113","10200430",61,2,"e8ee12ae24c3abdef0101887633476a5097e5b1b09e46281f768652947f38243","eligible",0],
	"201520":[TRIPLE,"矿工锤锤","473","10201520",62,2,"e8ee12ae24c3abdef0101887633476a5097e5b1b09e46281f768652947f38243","eligible",0],
	"100200":[BITE,"霸王鳄","408","10100200",12,2,"e8ee12ae24c3abdef0101887633476a5097e5b1b09e46281f768652947f38243","eligible",0],
	"402400":[PUNCTURE,"陆行龙","490","10402400",50,98,"385f3ba338f3435cf73f687f1b1a72705355638a5d3991df74798021e7c1d64d","eligible",0],
	"402200":[BREATH,"火麒麟","487","10402200",57,40,"55ed1c806e0789eda8ef975f2f338c755764c346dae02ec77f4ec323ed9715bc","eligible",0],
	"402300":[LIGHTNING,"奔云兽","488","10402300",53,35,"55ed1c806e0789eda8ef975f2f338c755764c346dae02ec77f4ec323ed9715bc","price_conflict",0],
	"111300":[PURIFY,"伏水麒麟","440","10111300",39,50,"183ec2c16c80bf6f8e35fb2ce4ca47b215111d1d46c65a158aef7a72935c5e8e","eligible",0],
	"211200":[HEAL_BOOST,"小天使","427","10211200",44,20,"3ee54ac3511903a0333134b29b78c301d782bfd5504dd53f9d348579a501f6b3","eligible",0],
	"201800":[DEF_BOOST,"灯神蓝波","448","10201800",46,10,"04bbe3cad6b259497c4e434d3e4028a064394ab225257ca6b39f25163fe11ea5","eligible",0],
	"403100":[CRIT_BOOST,"蝴蝶宠","468","10403100",40,10,"183ec2c16c80bf6f8e35fb2ce4ca47b215111d1d46c65a158aef7a72935c5e8e","eligible",0],
	"211700":[MANA_RESTORE,"诸葛亮","176","10211700",73,3,"c7add26be0454b76a62915bd9afd1692c34bb70a7fc99563925f7159dc23e08f","eligible",1],
	"202040":[DAMAGE_BOOST,"丹童子","495","10202040",59,2,"e8ee12ae24c3abdef0101887633476a5097e5b1b09e46281f768652947f38243","eligible",0],
	"300900":[MANA_DRAIN,"无常","138","10300900",43,2,"b880bb9d16e9f161048c7ac692b2c60d5df99b0eb810a443e091c4295de0022f","eligible",0],
	"301200":[MANA_DRAIN,"夜叉","454","10301200",10,2,"e8ee12ae24c3abdef0101887633476a5097e5b1b09e46281f768652947f38243","eligible",0]
}
const FACT={
	FLOWER:{"name":"花剑之舞","mp":[500,600,700,800,900,1000,1100,1200,1300],"pct":[50,53,56,59,63,67,71,75,80],"cap":[3,3,3,3,3,3,3,3,3],"groups":{"strIntoneEffect":"pet_fire","strAtkEffect":"hfol_chrose","strHitEffect":"MagicPet_shot_ac2"}},
	WAVE:{"name":"翻江倒海","mp":[650,750,850,950,1050,1150,1250,1350,1500],"pct":[25,26,27,28,29,31,33,36,40],"cap":[10,10,10,10,10,10,10,10,10],"groups":{"strIntoneEffect":"pet_fire","strAtkEffect":"Birth411","strHitEffect":"jumpbody_water"}},
	SWEEP:{"name":"狂扫八方","mp":[650,750,850,950,1050,1150,1300,1450,1600],"pct":[30,32,34,36,38,40,43,46,50],"cap":[6,6,6,6,6,6,6,6,6],"groups":{"strAtkEffect":"monster104_401","strGScreenEffect":"ElementAbsorb_destroy","strHitEffect":"Eud_Skill_61101401_Start"}},
	SHIELD:{"name":"坚不可摧","mp":[500,600,700,800,1000,1200,1400,1600,1800],"pct":[25,27,29,31,34,37,41,45,50],"cap":[1,1,1,1,1,1,1,1,1],"groups":{"strAtkEffect":"TJ-LiJing","strGScreenEffect":"Magic_200084_screen","strHitEffect":"skill233"}},
	CLEANSE:{"name":"琼浆玉露","mp":[900,950,1000,1050,1100,1150,1250,1350,1450],"pct":[50,60,70,60,70,80,70,85,80],"cap":[2,2,2,3,3,3,4,4,5],"groups":{"strAtkEffect":"magic_FZ_Discharge","strHitEffect":"magic_200012"}},
	WOUND:{"name":"鬼迷心窍","mp":[500,600,700,800,900,1000,1100,1200,1300],"pct":[25,28,32,32,36,40,40,45,50],"cap":[2,2,2,3,3,3,4,4,5],"groups":{"strAtkEffect":"mouse_magic","strGScreenEffect":"Magic_300010_screen_5","strHitEffect":"MagicPet_shot_ac2"}},
	CRUSH:{"name":"粉碎打击","mp":[900,950,1000,1050,1100,1150,1200,1250,1300],"pct":[135,137,139,142,145,148,152,156,160],"secondary":[20,21,22,23,24,25,26,28,30],"cap":[1,1,1,1,1,1,1,1,1],"groups":{"strAtkEffect":"eudemondao_04","strGScreenEffect":"Eud_407_1","strHitEffect":"3_420_320"}},
	HOLY:{"name":"神圣一击","mp":[900,950,1000,1050,1100,1150,1200,1250,1300],"pct":[138,140,142,145,148,151,155,160,165],"secondary":[20,21,22,23,24,25,26,28,30],"cap":[1,1,1,1,1,1,1,1,1],"groups":{"strAtkEffect":"eudemondao_04","strGScreenEffect":"Eud_407_1","strHitEffect":"3_420_320"}},
	TRIPLE:{"name":"三重连斩","mp":[500,550,600,650,700,750,800,850,900],"pct":[80,80,85,85,90,92,95,98,100],"secondary":[50,55,55,60,60,65,68,70,75],"cap":[1,1,1,1,1,1,1,1,1],"groups":{"strAtkEffect":"monster151_401","strHitEffect":"3_561_320"}},
	BITE:{"name":"绝命撕咬","mp":[900,950,1000,1050,1100,1150,1200,1250,1300],"pct":[120,122,124,127,129,132,135,140,145],"secondary":[15,16,17,18,19,20,21,23,25],"cap":[1,1,1,1,1,1,1,1,1],"groups":{"strAtkEffect":"monster408_403","strHitEffect":"5_561_320"}},
	PUNCTURE:{"name":"锥心刺骨","mp":[900,950,1000,1050,1100,1150,1200,1250,1300],"pct":[20,25,30,35,41,48,56,65,75],"secondary":[10,10,11,11,12,12,13,14,15],"cap":[1,1,1,1,1,1,1,1,1],"groups":{"strAtkEffect":"monster108_401","strGScreenEffect":"MagicPet_ram_ac","strHitEffect":"3_420_320"}},
	BREATH:{"name":"灼热吐息","mp":[900,950,1000,1050,1100,1150,1200,1250,1300],"pct":[100,105,110,115,120,125,130,135,140],"rear":[50,52,55,57,60,62,65,67,70],"secondary":[10,11,11,12,12,13,13,14,15],"cap":[2,2,2,2,2,2,2,2,2],"groups":{"strAtkEffect":"monster101_402","strHitEffect":"5_420_320"}},
	LIGHTNING:{"name":"闪电风暴","mp":[900,950,1000,1050,1100,1200,1300,1400,1500],"pct":[110,115,115,120,120,125,125,130,130],"secondary":[50,45,40,35,30,25,20,15,10],"cap":[2,2,3,3,4,3,4,4,5],"groups":{"strAtkEffect":"EvilCloud_disappear","strHitEffect":"Eud_442_1"}},
	PURIFY:{"name":"灵魂净化","mp":[800,900,1000,1100,1200,1300,1400,1500,1600],"pct":[40,43,46,49,53,57,61,65,70],"monster":[70,73,76,79,82,85,88,91,94],"cap":[3,3,3,4,4,4,5,5,5],"groups":{"strAtkEffect":"Castin_eff","strHitEffect":"Gettinhit"}},
	HEAL_BOOST:{"name":"佛光普照","mp":[500,600,700,800,900,1000,1100,1200,1300],"pct":[25,28,32,32,36,40,40,45,50],"cap":[2,2,2,3,3,3,4,4,5],"groups":{"strAtkEffect":"Magic_200100_role","strHitEffect":"Magic_200100_ap"}},
	DEF_BOOST:{"name":"神之庇护","mp":[500,600,700,800,900,1000,1100,1200,1300],"pct":[15,17,20,20,23,26,26,30,30],"cap":[2,2,2,3,3,3,4,4,5],"groups":{"strAtkEffect":"skill068","strHitEffect":"GetMp"}},
	CRIT_BOOST:{"name":"锐不可挡","mp":[500,600,700,800,900,1000,1100,1200,1300],"pct":[10,13,16,19,20,23,27,30,30],"cap":[2,2,2,2,3,3,3,3,4],"groups":{"strAtkEffect":"lineup2-goldring1","strHitEffect":"pet08"}},
	MANA_RESTORE:{"name":"凝神静心","mp":[2000,2200,2400,2600,2900,3200,3500,3800,4200],"pct":[1500,1700,1900,2100,2000,2300,2600,3000,3000],"cap":[3,3,3,3,4,4,4,4,5],"groups":{"strAtkEffect":"eud_eight_water","strHitEffect":"magic_6101353"}},
	DAMAGE_BOOST:{"name":"天罡秘诀","mp":[500,600,700,800,900,1000,1100,1200,1300],"pct":[10,11,12,12,14,16,16,18,20],"cap":[2,2,2,3,3,3,4,4,5],"groups":{"strAtkEffect":"GoldenRing_disappear","strHitEffect":"magic_200005"}},
	MANA_DRAIN:{"name":"法力削弱","mp":[900,950,1000,1050,1100,1200,1300,1400,1500],"pct":[700,800,900,1050,1200,1400,1700,2200,3000],"source_amount":[700,800,900,1050,1200,1350,1500,1700,2000],"cap":[1,1,1,1,1,1,1,1,1],"groups":{"strAtkEffect":"boss_come","strHitEffect":"beat_544"}}
}
static func policy_ok(c)->bool:
	return c is Dictionary and c.size() in [7,15,20] and c.get("schema")==V and c.get("adjacency") in ["nearest_euclidean","nearest_manhattan"] and c.get("cleanse_chance") in ["per_target","shared"] and c.get("refresh") in ["replace","keep_stronger"] and c.get("damage_scope") in ["direct_and_periodic","direct_only"] and c.get("heal_scope") in ["skills_and_regen","all_living_recovery"] and c.get("rounding") in ["nearest","floor"] and (c.size()==7 or strike_policy_ok(c)) and (c.size()!=20 or support_policy_ok(c))
static func strike_policy_ok(c)->bool:
	return c is Dictionary and c.size() in [15,20] and c.get("defense_stack") in ["strongest","multiplicative"] and c.get("triple_failure") in ["no_damage","ordinary_single"] and Role._exact_int(c.get("puncture_damage_pct"),1,200) and c.get("breath_mode") in ["one_rear","strict"] and c.get("bite_duration_mode") in ["compendium","client_status","strict"] and c.get("chain_cap") in ["total","additional"] and c.get("chain_requires_hit") is bool and c.get("dot_hp_basis") in ["current_maximum","cast_maximum"]
static func support_policy_ok(c)->bool:
	return c is Dictionary and c.size()==20 and c.get("purify_mode") in ["compendium","client_explain","strict"] and c.get("purify_chance") in ["per_target","shared"] and c.get("mana_drain_mode") in ["compendium","client_status","strict"] and c.get("heal_boost_scope") in ["skills_and_regen","all_living_recovery"] and c.get("direct_boost_scope") in ["all_direct","basic_only"]
static func runnable(id:String,rank_:int,p:Dictionary)->bool:
	if id in SUPPORT:return support_policy_ok(p) and not (id==PURIFY and rank_>=4 and p.purify_mode=="strict" or id==MANA_DRAIN and rank_>=6 and p.mana_drain_mode=="strict")
	return id not in STRIKES or strike_policy_ok(p) and not (id==BITE and rank_==5 and p.bite_duration_mode=="strict" or id==BREATH and rank_<=2 and p.breath_mode=="strict")
static func target_cap(r:Dictionary,p:Dictionary)->int:
	return 3 if r.id==PURIFY and p.get("purify_mode")!="client_explain" else int(r.targets)
static func mana_amount(r:Dictionary,p:Dictionary)->int:
	return int(r.source_mp_amount) if r.id==MANA_DRAIN and p.get("mana_drain_mode")=="client_status" else int(r.percent)
static func display_description(r:Dictionary,p:Dictionary)->String:
	if r.id==PURIFY:
		return "消耗%d点法力，有%d%%几率清除敌方%d个目标的可验证临时增益（对原怪%d%%）。目标数口径：%s；未证的先天及不可驱散账保留。"%[r.cost,r.percent,target_cap(r,p),r.monster_pct,{"compendium":"宝典","client_explain":"5670原说明","strict":"严格源"}.get(p.get("purify_mode"),"严格源")]
	if r.id==MANA_DRAIN:
		return "消耗%d点法力，使目标当前实际剩余法力减少至多%d。原说明%d / 原零回合状态%d；口径：%s。"%[r.cost,mana_amount(r,p),r.percent,r.source_mp_amount,{"compendium":"宝典/原说明","client_status":"5670原状态行","strict":"严格源"}.get(p.get("mana_drain_mode"),"严格源")]
	if r.id==MANA_RESTORE:return r.description+" 只给其他在场活队友，实际缺蓝封顶。"
	return str(r.description)
static func duration(id:String,n:int,policy:Dictionary={}) -> int:
	if id in [SHIELD,WOUND,CRUSH,HOLY,PUNCTURE,BREATH]+BOOST:return 2
	if id!=BITE:return 0
	if n<=4:return 2
	if n>=6:return 3
	return 2 if policy.get("bite_duration_mode")=="client_status" else 3
static func source_duration(id:String,n:int)->int:
	return 2 if id==BITE and n==5 else duration(id,n) if id in SOURCE_STATUS_IDS else 0
static func description(id:String,n:int)->String:
	var f=FACT[id];var mp=int(f.mp[n-1]);var pct=int(f.pct[n-1]);var cap=int(f.cap[n-1])
	match id:
		SWEEP:return "消耗%d点法力，对目标及其周围5个单位造成%d%%伤害。"%[mp,pct]
		SHIELD:return "消耗%d点法力，使己方目标在2回合内受到伤害减免%d%%。"%[mp,pct]
		CLEANSE:return "消耗%d点法力，有%d%%几率使己方%d个目标解除不良状态。"%[mp,pct,cap]
		WOUND:return "消耗%d点法力，使敌方%d个目标受到治疗效果降低%d%%，持续2回合。"%[mp,cap,pct]
		CRUSH,HOLY:return "消耗%d点法力，对目标造成%d%%的伤害，并减少其防御%d%%，持续2回合。"%[mp,pct,f.secondary[n-1]]
		TRIPLE:return "消耗%d点法力，有%d%%几率对目标连续攻击三次，每次造成%d%%伤害。"%[mp,f.secondary[n-1],pct]
		BITE:return "消耗%d点法力，对目标造成%d%%的伤害，并使目标流血，每回合造成伤害总值%d%%的伤害，持续%d回合。"%[mp,pct,f.secondary[n-1],duration(id,n)]
		PUNCTURE:return "消耗%d点法力，攻击时无视目标%d%%的防御,并每回合造成生命上限%d%%的伤害，持续2回合。"%[mp,pct,f.secondary[n-1]]
		BREATH:return "消耗%d点法力，对敌方前排1个单位造成%d%%伤害，后排1个单位造成%d%%伤害，并每回合造成生命上限%d%%的伤害，持续2回合。"%[mp,pct,f.rear[n-1],f.secondary[n-1]]
		LIGHTNING:return "消耗%d点法力，召唤闪电对目标造成%d%%伤害，并有50%%几率随机对其他敌人进行攻击，每次攻击伤害减少%d%%，最多可攻击%d次。"%[mp,pct,f.secondary[n-1],cap]
		PURIFY:return "消耗%d点法力，有%d%%几率清除敌方%d个目标的所有增益状态。（对怪%d%%几率）"%[mp,pct,cap,f.monster[n-1]]
		HEAL_BOOST:return "消耗%d点法力，使己方%d个目标受到治疗效果增加%d%%，持续2回合。"%[mp,cap,pct]
		DEF_BOOST:return "消耗%d点法力，为己方%d个单位增加%d%%防御，持续2回合。"%[mp,cap,pct]
		CRIT_BOOST:return "消耗%d点法力，为己方%d单位增加%d%%暴击几率，持续2回合。"%[mp,cap,pct]
		MANA_RESTORE:return "消耗%d点法力，使己方%d个队友回复%d点法力。"%[mp,cap,pct]
		DAMAGE_BOOST:return "消耗%d点法力，使己方%d个单位伤害增加%d%%，持续2回合。"%[mp,cap,pct]
		MANA_DRAIN:return "消耗%d点法力，使目标当前剩余法力值减少%d。"%[mp,pct]
		_:return "消耗%d点法力，对敌方%d个目标造成%d%%伤害。"%[mp,cap,pct]
static func actions(id:String)->Dictionary:
	var offensive=id in DIRECT
	var long_cast=id in [CRUSH,HOLY,BITE,PUNCTURE,HEAL_BOOST,MANA_RESTORE]
	return {"bHasIntone":"0","uIntoneAction":"901" if id in DEFENSE else "401","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"401" if offensive or id in DEFENSE else "901" if id in [BITE,PUNCTURE,HEAL_BOOST] else "612" if id==MANA_RESTORE else "950","uAtkDelay":"1000" if offensive else "1800" if long_cast else "0","bHasFly":"0","uFlyIndex":"0","bHasHit":"1","uHitAction":"320" if offensive or id in [CRUSH,HOLY,BITE] else "0","uHitCount":"1","uHitInterval":"800" if long_cast and id!=MANA_RESTORE else "0","bHasBack":"0","uBackAction":"0","uTimeDelayBeforeStart":"0","uNextDelay":"1000"}
static func route(id:String)->Dictionary:
	var groups=[]
	for field in N.E:
		if FACT[id].groups.has(field):groups.append({"field":field,"phase":N.E[field][0],"anchor":N.E[field][1],"name":str(FACT[id].groups[field]).to_lower()})
	return {"actions":actions(id),"groups":groups,"sounds":{}}
static func status_group(id:String)->String:
	return "beat_607s" if id==SHIELD else "eudskill_dead_cyc" if id==WOUND else "Magic_300081_cyc" if id in DEFENSE else "Eud_Skill_sy_2" if id==BITE else "windfire" if id==BREATH else "double_circle" if id==HEAL_BOOST else "magic608_2" if id==DEF_BOOST else "button_strike1" if id==CRIT_BOOST else "magic605_2" if id==DAMAGE_BOOST else "NULL"
static func row(id:String,n:int)->Dictionary:
	if id not in IDS or n<1 or n>9:return {}
	var f=FACT[id]
	var out={"id":id,"name":f.name,"rank":n,"level":n,"description":description(id,n),"cost":int(f.mp[n-1]),"percent":int(f.pct[n-1]),"targets":int(f.cap[n-1]),"target_kind":"ally" if id in POSITIVE+[CLEANSE,MANA_RESTORE] else "enemy","turns":duration(id,n),"hits":1,"kind":"owned_divine_batch","route_proof":route(id),"source_status_group":status_group(id),"source_event_group":"NULL","source_name_group":"MagicName_"+id}
	if id in STRIKES:
		out.merge({"secondary_pct":int(f.secondary[n-1]),"source_status_turns":source_duration(id,n),"source_add_group":"bloodknife" if id==BITE else "NULL"},true)
		if id==BREATH:out.rear_pct=int(f.rear[n-1]);out.guide_rear_count="unspecified" if n<=2 else "1"
	if id==PURIFY:out.monster_pct=int(f.monster[n-1]);out.guide_targets=3
	if id==MANA_DRAIN:out.source_mp_amount=int(f.source_amount[n-1]);out.guide_mp_amount=int(out.percent)
	if id==MANA_RESTORE:out.source_camera={"strCameraTrack_0":"Camera2","strCameraTrack_1":"NULL","strCameraTrack_2":"NULL","strCameraTrack_3":"EnterBattle"}
	return out
static func source_fields(id:String)->Dictionary:
	var out=actions(id)
	out.merge({"uSort":"1002","uSchoolMagic":"0","uTarget":"2" if id==SHIELD else "17" if id in [CLEANSE,DAMAGE_BOOST] else "5" if id in [HEAL_BOOST,DEF_BOOST,CRIT_BOOST,MANA_RESTORE] else "1" if id in [CRUSH,HOLY,TRIPLE,BITE,PUNCTURE,MANA_DRAIN] else "4","uArea":"10503" if id==SWEEP else "10103" if id==BREATH else "0","uBatTypeLimit":"1","strUsrOrPet":"E","nUsingType":"2" if id in POSITIVE+[CLEANSE,MANA_RESTORE] else "1","dwCostHp":"0","dwCostGp":"0","strNameEffect":"MagicName_"+id,"strEffectInFighter":"NULL"},true)
	for k in N.E:out[k]=FACT[id].groups.get(k,"NULL")
	for k in N.S.keys()+["strCameraTrack_0","strCameraTrack_1","strCameraTrack_2","strCameraTrack_3"]:out[k]="NULL"
	if id in SUPPORT:out.uHitScreen="2" if id in [HEAL_BOOST,MANA_RESTORE] else "0"
	if id==MANA_RESTORE:out.merge(row(id,1).source_camera,true)
	return out
static func status_valid(id:String,n:int,s:Dictionary)->bool:
	if id not in SOURCE_STATUS_IDS:return s.is_empty()
	var desc=""
	match id:
		SHIELD:desc="2回合内受到伤害减免%d%%。"%FACT[id].pct[n-1]
		WOUND:desc="治疗效果降低%d%%，持续2回合。"%FACT[id].pct[n-1]
		CRUSH,HOLY:desc="防御降低%d%%，持续2回合。"%FACT[id].secondary[n-1]
		BITE:desc="每回合扣除技能伤害的%d%%血量。"%FACT[id].secondary[n-1]
		BREATH:desc="每回合受到血量上限%d%%的伤害，持续2回合。"%FACT[id].secondary[n-1]
		HEAL_BOOST:desc="受到治疗效果增加%d%%。"%FACT[id].pct[n-1]
		DEF_BOOST:desc="增加%d%%防御，持续2回合。"%FACT[id].pct[n-1]
		CRIT_BOOST:desc="增加%d%%暴击率，持续2回合。"%FACT[id].pct[n-1]
		DAMAGE_BOOST:desc="增加%d%%伤害，持续2回合。"%FACT[id].pct[n-1]
		MANA_DRAIN:desc="当前剩余法力值减少%d。"%FACT[id].source_amount[n-1]
	var fields={"dwSkillID":id+str(n).pad_zeros(2),"strNameEffect":"NULL","strAddEffect":"bloodknife" if id==BITE else "NULL","strStatusEffect":status_group(id),"strEventEffect":"NULL","dwScreen":"0","dwCard":"0","eIsGoodStatus":"1" if id in POSITIVE else "0","bShow":"1" if id in [BITE,BREATH,DEF_BOOST,CRIT_BOOST,DAMAGE_BOOST] else "0","dwTurnAmount":str(source_duration(id,n)),"strStatusName":FACT[id].name,"strStatusDesc":desc}
	return fields.keys().all(func(k):return s.get(k)==fields[k])
static func actor_ok(u:Dictionary,r:Dictionary)->bool:
	var id=str(r.get("id",""));var n=r.get("rank")
	if id not in IDS or not Role._exact_int(n,1,9) or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or u.get("auto_template")!="hatched_catalog":return false
	var sid=u.get("source_type");var f=SPEC.get(sid,[])
	if f.is_empty() or f[0]!=id or u.get("source_appearance")!="monster_"+f[2] or not J.text_ok(u.get("birth_source_uid")) or not J.text_ok(u.get("source_pet_id")):return false
	return r.get("species_id")==sid and r.get("appearance")==u.source_appearance and r.get("source_pet_key")==u.source_pet_id and r.get("source_pet_uid")==u.birth_source_uid
static func row_ok(r:Dictionary)->bool:
	var id=str(r.get("id",""))
	if id not in IDS or not Role._exact_int(r.get("rank"),1,9) or not policy_ok(r.get("policy")) or not runnable(id,int(r.rank),r.policy):return false
	var q=row(id,int(r.rank))
	return q.keys().all(func(k):return r.get(k)==q[k])
static func identity(u:Dictionary)->Dictionary:
	return {"seat":str(u.get("id","")),"body":str(u.get("source_appearance","")),"type":str(u.get("source_type","")),"uid":str(u.get("birth_source_uid","")),"key":str(u.get("source_pet_id",""))}
